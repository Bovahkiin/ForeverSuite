local _,FS=...
local N={name="Nameplates",key="nameplates",custom={},nativeStates={}}; FS:RegisterModule(N.name,N)
local H,T=FS.HUD,FS.Tools
local threatLabels={[1]=FS.L.M_NAMEPLATES_THREAT_RISING,[2]=FS.L.M_NAMEPLATES_LOSING_THREAT,[3]=FS.L.M_NAMEPLATES_YOU_HAVE_AGGRO}
-- A pooled plate can acquire a different UnitFrame before the old child's
-- alpha becomes readable again. Track pending restoration by child.
local pending={}
local function restoreNative(native,state)
    state.hidden=false
    local alpha
    if not (native.IsForbidden and native:IsForbidden()) then alpha=native:GetAlpha() end
    if not T:Number(alpha) then pending[native]=state; return end
    pending[native]=nil
    if alpha==0 and state.alpha~=0 then native:SetAlpha(state.alpha) end
end
local function retryRestores()
    for native,state in pairs(pending) do restoreNative(native,state) end
end
function N:Release(saved)
    saved.canvas:Hide(); saved.canvas.fsQuestGUID=nil; saved.canvas.fsImportantCastKey=nil
    saved.unit=nil; saved.design=nil
    saved.canvas.fsDanger=nil; saved.canvas.fsFadeDesign=nil
    local state=self.nativeStates[saved.native]
    if state and (state.hidden or pending[saved.native]) then restoreNative(saved.native,state) end
end
function N:HideNative(native)
    local alpha=native:GetAlpha()
    if not T:Number(alpha) then return false end
    local state=self.nativeStates[native]
    if not state then
        state={}; self.nativeStates[native]=state
        hooksecurefunc(native,"SetAlpha",function(frame,value)
            if state.hidden and T:Number(value) and value~=0 and self.active and FS:IsModuleEnabled(self.name)
                and not (frame.IsForbidden and frame:IsForbidden()) then
                frame:SetAlpha(0)
            end
        end)
    end
    if not state.hidden and (not pending[native] or alpha~=0) then state.alpha=alpha end
    pending[native]=nil
    state.hidden=true
    if alpha~=0 then native:SetAlpha(0) end
    return true
end
function N:NormalizeSettings()
    local db=FS.db.nameplates
    db.scale=FS.modules.Vendor:ValidNumber(db.scale,0.6,1.4) or 1
    for _,key in ipairs({"enemies","friendlyPlayers","friendlyNPCs"}) do
        if type(db[key])~="boolean" then db[key]=key=="enemies" end
    end
    if self.NormalizeDesign then self:NormalizeDesign() end
    FS.db.layout.frames.NameplatePreview=nil
end
local function readVisibility(key)
    return T:Call(C_CVar and C_CVar.GetCVar or GetCVar,key)
end
local visibilityKeys={
    nameplateshowenemies={"nameplateShowEnemies","enemies"},
    nameplateshowfriendlyplayers={"nameplateShowFriendlyPlayers","friendlyPlayers"},
    nameplateshowfriendlynpcs={"nameplateShowFriendlyNPCs","friendlyNPCs"},
}
function N:Visible(unit)
    local enemy=UnitCanAttack("player",unit)
    if not H:Safe(enemy) then return true end
    if enemy then return FS.db.nameplates.enemies and readVisibility("nameplateShowEnemies")~="0" end
    if readVisibility("nameplateShowFriends")=="0" then return false end
    local player=UnitIsPlayer(unit)
    if not H:Safe(player) then return true end
    return player and FS.db.nameplates.friendlyPlayers or (not player and FS.db.nameplates.friendlyNPCs)
end
function N:ApplyVisibility()
    local enabled=FS:IsModuleEnabled(self.name)
    if not enabled and not self.originalCVars then self.visibilityPending=false; return end
    if InCombatLockdown() then self.visibilityPending=true; return end
    local write=C_CVar and C_CVar.SetCVar or SetCVar
    if not write or not (C_CVar and C_CVar.GetCVar or GetCVar) then return end
    self.visibilityPending=false; self.applyingCVars=true
    -- Restore only values FS2 actually changed and still owns. A player or
    -- another addon may have changed a CVar while the handoff was deferred.
    if not enabled then
        for key,previous in pairs(self.originalCVars) do
            local current=readVisibility(key)
            if not FS.Compatibility.loadedPlates and current==self.appliedCVars[key] and current~=previous then
                T:Call(write,key,previous)
            end
        end
        self.originalCVars,self.appliedCVars=nil,nil
    else
        local db=FS.db.nameplates
        local values={nameplateShowEnemies=db.enemies,nameplateShowFriends=db.friendlyPlayers or db.friendlyNPCs,nameplateShowFriendlyPlayers=db.friendlyPlayers,nameplateShowFriendlyNPCs=db.friendlyNPCs}
        self.originalCVars=self.originalCVars or {}
        self.appliedCVars=self.appliedCVars or {}
        for key,show in pairs(values) do
            local current=readVisibility(key)
            local desired=show and "1" or "0"
            if current~=nil and current~=desired then
                if current~=self.appliedCVars[key] then self.originalCVars[key]=current end
                self.appliedCVars[key]=desired
                T:Call(write,key,desired)
            end
        end
    end
    self.applyingCVars=false
end
local syncPlateEvents
function N:RefreshPlates(event)
    if not self.active or not FS:IsModuleEnabled(self.name) then return end
    -- Saving or deleting an NPC design refreshes the plates directly,
    -- without running the module's SettingsChanged handler.
    if not event then syncPlateEvents(self) end
    if event=="QUEST_LOG_UPDATE" then return self:RefreshQuestMarkers() end
    local plates=FS.Tools:Call(C_NamePlate and C_NamePlate.GetNamePlates)
    if H:Safe(plates) and type(plates)=="table" then
        for _,plate in ipairs(plates) do self:Update(plate,nil,event) end
    end
end
local function flushPlates()
    local event=N.queuedPlateEvent
    N.plateRefreshQueued=false; N.queuedPlateEvent=nil
    N:RefreshPlates(event)
end
function N:QueuePlateRefresh(event)
    if not self.active then return end
    if self.plateRefreshQueued then
        -- A show or settings change must still run a full refresh.
        if self.queuedPlateEvent~=event then self.queuedPlateEvent=nil end
        return
    end
    self.plateRefreshQueued=true
    self.queuedPlateEvent=event
    C_Timer.After(0,flushPlates)
end
function N:CreateCanvas(parent,anchor)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate"); f.fsSecretAnchor=true; f.fsThemeTransparent=true; H:Skin(f,true)
    f.ignoreInLayout=true
    f:SetSize(190,22); f:SetPoint("CENTER",anchor or parent,"CENTER"); f:EnableMouse(false)
    f.health=CreateFrame("StatusBar",nil,f); f.health:SetSize(186,18); f.health:SetPoint("TOPLEFT",2,-2); f.health:SetStatusBarTexture(H.eclipseBar)
    f.name=H:Label(f,"",0,17,190); FS:ApplyFont(f.name,13,"OUTLINE"); f.name:SetJustifyH("CENTER")
    f.value=H:Label(f.health,"",4,-2,176); FS:ApplyFont(f.value,11,"OUTLINE"); f.value:SetJustifyH("RIGHT")
    f.level=H:Label(f,"",194,-3,28); FS:ApplyFont(f.level,12,"OUTLINE")
    f.threat=H:Label(f,"",0,32,190); FS:ApplyFont(f.threat,10,"OUTLINE"); f.threat:SetJustifyH("CENTER")
    FS.modules.UnitFrames:CreateCast(f); f.cast:SetSize(190,16); f.cast.label:SetWidth(180)
    if self.CreateExtras then self:CreateExtras(f) end
    return f
end
function N:CreateAuras(f,count,db)
    f.auras=f.auras or {}
    for i=#f.auras+1,count or 8 do
        local cell=CreateFrame("Frame",nil,f,"BackdropTemplate"); H:Skin(cell,true); cell:EnableMouse(false)
        cell:SetSize(17,17); cell:SetPoint("TOPLEFT",(i-1)*20,-45)
        cell.icon=cell:CreateTexture(nil,"ARTWORK"); cell.icon:SetPoint("TOPLEFT",1,-1); cell.icon:SetPoint("BOTTOMRIGHT",-1,1)
        cell.icon:SetTexCoord(.07,.93,.07,.93)
        cell.cooldown=CreateFrame("Cooldown",nil,cell,"CooldownFrameTemplate")
        cell.cooldown:SetAllPoints(cell.icon); cell.cooldown:EnableMouse(false); cell:Hide(); f.auras[i]=cell
        if db then self:StyleAura(f,db,i,cell) end
    end
end
function N:LayoutCanvas(f,anchor,design)
    if f.fsAnchor~=anchor then f:ClearAllPoints(); f:SetPoint("CENTER",anchor,"CENTER",0,0); f.fsAnchor=anchor end
    if self.StyleCanvas then self:StyleCanvas(f,design or self:Design()) else f:SetScale(FS.db.nameplates.scale) end
end
local function refreshHealth(self,f,unit,db,force)
    local health,maximum=UnitHealth(unit),UnitHealthMax(unit)
    -- Health and maximum events can describe the same change. Never compare
    -- or cache restricted values, and repaint recycled or restyled plates.
    local public=H:Safe(health) and H:Safe(maximum) and type(health)=="number" and type(maximum)=="number"
    if force or not public or f.fsHealthMax~=maximum then
        f.health:SetMinMaxValues(0,maximum)
    elseif f.fsHealth==health then return end
    f.fsHealth=public and health or nil
    f.fsHealthMax=public and maximum or nil
    f.health:SetValue(health)
    if db.showHealth then f.value:SetText(self:HealthText(health,maximum,db)) end
    if f.fsExecute or db.executeAt>0 then self:Execute(f,db,health,maximum) end
end
local function refreshCast(self,f,unit,db)
    f.cast.fsShowTime=db.castTime
    if db.showCast then FS.modules.UnitFrames:RefreshCast(unit,f) end
    self:CastAppearance(f,unit,db)
    if f.fsEnemy and (db.smartFade or db.smartCasts~="Standard") then self:HighlightCast(f,db,f.fsImportantCastKey~=nil) end
end
local function refreshThreat(self,f,unit,db,force)
    local threat=UnitThreatSituation and UnitThreatSituation("player",unit)
    if not H:Safe(threat) then threat=nil end
    if force or threat~=f.fsThreat then
        f.fsThreat=threat
        f.threat:SetText(threatLabels[threat] or "")
        if f.fsEnemy and db.smartThreat~="Standard" and threat and threat>0 then
            f.threat:SetTextColor(self:PlateColor(f,unit,threat,db))
        else f.threat:SetTextColor(1,threat==3 and .3 or .75,.2) end
        if not force then
            if db.threatColors or db.smartThreat~="Standard" then f.health:SetStatusBarColor(self:PlateColor(f,unit,threat,db)) end
            if db.smartFade then self:SmartAlpha(f,db) end
        end
    end
end
local function refreshSelection(self,f,unit,db,force)
    local target=UnitIsUnit and UnitIsUnit(unit,"target")
    local selected=H:Safe(target) and target==true
    local hasTarget=UnitExists("target") and true or false
    if force or selected~=f.fsSelected or hasTarget~=f.fsHasTarget then
        f.fsSelected,f.fsHasTarget=selected,hasTarget
        self:Paint(f,unit,selected,f.fsThreat,db,hasTarget)
        if not force then
            if selected then FS.modules.Cooldowns:ShowInterrupt(f.cast)
            elseif f.cast.kick then f.cast.kick:Hide() end
        end
    end
end
function N:Update(plate,unit,event)
    if not plate then return end
    local saved=self.custom[plate]
    local native=self.active and FS:IsModuleEnabled(self.name) and not (plate.IsForbidden and plate:IsForbidden()) and plate.UnitFrame
    if not native or (native.IsForbidden and native:IsForbidden()) then
        if saved then self:Release(saved) end
        return
    end
    -- Resolve aliases only after checking forbidden frames. Preserve the real
    -- nameplate token for removal, and fall back to Blizzard for restricted IDs.
    if H:Safe(unit) and (not unit or unit=="target" or unit=="focus") then
        local token=plate.namePlateUnitToken
        if H:Safe(token) and not token then token=native.unit end
        if H:Safe(token) and not token then token=native.displayedUnit end
        if not H:Safe(token) or not unit or (type(token)=="string" and token:match("^nameplate%d+$")) then unit=token end
    end
    if not H:Safe(unit) or type(unit)~="string" or not UnitExists(unit) then
        if saved then self:Release(saved) end
        return
    end
    local anchor=(native.HealthBarsContainer and native.HealthBarsContainer.healthBar) or native.healthBar or native
    if not saved then
        saved={canvas=self:CreateCanvas(plate,anchor),native=native}; self.custom[plate]=saved
        plate:HookScript("OnShow",function()
            local state=pending[saved.native]
            if state then restoreNative(saved.native,state) end
            if self.active then self:QueuePlateRefresh() end
        end)
        plate:HookScript("OnHide",function() if saved.unit then self:Release(saved) end end)
    elseif saved.native~=native then
        self:Release(saved); saved.native=native
    end
    local f=saved.canvas
    local db=self.UnitDesign and self:UnitDesign(unit) or self:Design()
    local auraAccess=true
    if db.debuffs and C_Secrets and C_Secrets.ShouldAurasBeSecret then
        auraAccess=FS.Tools:Call(C_Secrets.ShouldAurasBeSecret)==false
    end
    -- Recycled or hidden plates and changes in aura access need a full refresh.
    if event and saved.unit==unit and f.fsAnchor==anchor and f:IsShown()
        and saved.auraAccess==auraAccess and saved.design==db then
        if event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" then
            return refreshHealth(self,f,unit,db)
        elseif event=="UNIT_THREAT_SITUATION_UPDATE" then
            refreshThreat(self,f,unit,db,false)
            return
        elseif event=="PLAYER_TARGET_CHANGED" and unit:match("^nameplate%d+$") then
            refreshSelection(self,f,unit,db,false)
            return
        elseif event=="UNIT_AURA" then
            return self:RefreshAuras(f,unit,db,auraAccess)
        elseif event:match("^UNIT_SPELLCAST_") then
            return refreshCast(self,f,unit,db)
        end
    end
    saved.unit,saved.auraAccess,saved.design=unit,auraAccess,db
    if not self:HideNative(native) then self:Release(saved); return end
    self:LayoutCanvas(f,anchor,db)
    if not self:Visible(unit) then f:Hide(); return end
    f.fsRank=(db.showRank or db.smartFade) and self:PlateRank(unit) or nil
    self:PrepareSmart(f,unit,db)
    f.name:SetText(UnitName(unit))
    refreshThreat(self,f,unit,db,true)
    refreshHealth(self,f,unit,db,true)
    local level=UnitLevel and UnitLevel(unit)
    f.level:SetText(H:Safe(level) and type(level)=="number" and (level<0 and "??" or tostring(level)) or "")
    refreshSelection(self,f,unit,db,true)
    refreshCast(self,f,unit,db)
    if event=="NAME_PLATE_UNIT_ADDED" then f.fsQuestGUID=nil end
    if self.UpdateQuestMarker then self:UpdateQuestMarker(f,unit,db) end
    self:RefreshAuras(f,unit,db,auraAccess)
    f:Show()
end
function N:RefreshAuras(f,unit,db,auraAccess)
    local filter=db.auraType=="Buffs" and "HELPFUL" or "HARMFUL"
    if db.onlyMine then filter=filter.."|PLAYER" end
    local readAuras=auraAccess and db.debuffs and C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    local shown=0
    local ranked=readAuras and db.auraPriority~="Off" and self:PrioritizeAuras(readAuras,unit,filter,db)
    -- The limit counts visible cells. A missing or restricted texture in
    -- the first slot must not hide a later public effect on a single-slot bar.
    for i=1,ranked and #ranked or (readAuras and 40 or 0) do
        if shown>=db.auraCount then break end
        local aura=ranked and ranked[i].aura or self:ReadAura(readAuras,unit,i,filter)
        if aura==nil then break end
        local icon=ranked and ranked[i].icon or (type(aura)=="table" and H:SpellTexture(aura.spellId,aura.icon))
        if icon then
            shown=shown+1
            if not f.auras or not f.auras[shown] then self:CreateAuras(f,shown,db) end
            local cell=f.auras[shown]
            cell.rule=ranked and ranked[i].reason or nil
            if cell.liveIcon~=icon then cell.icon:SetTexture(icon); cell.liveIcon=icon end
            if not cell:IsShown() then cell:Show() end
            local d,e=aura.duration,aura.expirationTime
            if db.auraCountdown and H:Safe(d) and H:Safe(e) and type(d)=="number" and type(e)=="number" and d>0 then
                if cell.duration~=d or cell.expiration~=e then
                    cell.cooldown:SetCooldown(e-d,d); cell.duration,cell.expiration=d,e
                end
                if not cell.cooldown:IsShown() then cell.cooldown:Show() end
            else cell.cooldown:Hide(); cell.duration,cell.expiration=nil,nil end
        end
    end
    for i=shown+1,f.visibleAuras or 0 do
        local cell=f.auras[i]
        cell:Hide(); cell.cooldown:Hide(); cell.rule=nil; cell.liveIcon=nil
        cell.duration,cell.expiration=nil,nil
    end
    if ranked then self:ReleaseAuraRanks() end
    f.visibleAuras=shown
end
local plateEvents={
    "QUEST_LOG_UPDATE","UNIT_LEVEL","UNIT_CLASSIFICATION_CHANGED","INSTANCE_ENCOUNTER_ENGAGE_UNIT",
    "PLAYER_FOCUS_CHANGED","PLAYER_ROLES_ASSIGNED","UNIT_THREAT_SITUATION_UPDATE","UNIT_THREAT_LIST_UPDATE",
    "CVAR_UPDATE","SPELLS_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","UNIT_HEALTH","UNIT_MAXHEALTH",
    "UNIT_NAME_UPDATE","UNIT_FACTION","UNIT_AURA","UNIT_SPELLCAST_INTERRUPTIBLE","UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "UNIT_SPELLCAST_START","UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE","UNIT_SPELLCAST_CHANNEL_STOP","PLAYER_TARGET_CHANGED",
}
local function syncRestoreEvents(self)
    -- If a forbidden native child could not be restored yet, retain only
    -- the two retry hooks until its alpha becomes readable again.
    local listen=self.active or self.visibilityPending or self.appearancePending or next(pending)~=nil
    FS:SetClientEventEnabled(self.events,"PLAYER_ENTERING_WORLD",listen)
    FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",listen)
end
syncPlateEvents=function(self)
    if not self.events then return end
    syncRestoreEvents(self)
    local db=self:Design()
    local quest,auras,casts=db.showQuest,db.debuffs,db.showCast
    if self.active and not (quest and auras and casts) then
        for _,rule in pairs(FS.Extensions:Data().npcRules) do
            if type(rule)=="table" then
                quest=quest or rule.showQuest==true
                auras=auras or rule.debuffs==true
                casts=casts or rule.showCast==true
                if quest and auras and casts then break end
            end
        end
    end
    quest=self.active and quest
    if self.questListening~=quest then
        self.questListening=quest
        self.questRevision=(self.questRevision or 0)+1
        self.questObjectives,self.questTitles=nil,nil
    end
    for _,event in ipairs(plateEvents) do
        local enabled=self.active
        if event=="QUEST_LOG_UPDATE" then enabled=quest
        elseif event=="UNIT_AURA" then enabled=enabled and auras
        elseif event:sub(1,15)=="UNIT_SPELLCAST_" then enabled=enabled and casts end
        FS:SetClientEventEnabled(self.events,event,enabled)
    end
end
function N:SettingsChanged()
    self:NormalizeSettings()
    FS.Compatibility:RememberLocalNameplates()
    local enabled,combat=FS:IsModuleEnabled(self.name),InCombatLockdown()
    -- Release immediately, including plates no longer returned by GetNamePlates.
    -- Acquiring plates or writing visibility settings waits until combat ends.
    local active=enabled and (not combat or self.active==true)
    if active~=self.active then
        self.active=active
        self.bossUnits,self.questObjectives,self.questTitles=nil,nil,nil
        if active then FS.modules.UnitFrames:InvalidateDispels()
        else
            for _,saved in pairs(self.custom) do self:Release(saved) end
        end
    end
    if not combat then retryRestores() end
    self:ApplyVisibility()
    self.appearancePending=enabled and combat
    if not self.appearancePending then
        self.combatDesign=nil
        if active then self.appliedDesign=self:CopyDesign(FS.db.nameplates) end
    end
    self:RefreshSettings()
    if active and not combat then self:RefreshPlates() else syncPlateEvents(self) end
end
function N:Initialize()
    self.events=CreateFrame("Frame")
    self.active=nil
    self.events:SetScript("OnEvent",function(_,event,unit)
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
            retryRestores()
            if event=="PLAYER_ENTERING_WORLD" then self.bossUnits=nil end
            if self.visibilityPending or self.appearancePending or event=="PLAYER_ENTERING_WORLD" and self.active then
                self:SettingsChanged()
            elseif self.active then self:RefreshPlates()
            else syncRestoreEvents(self) end
        elseif not self.active or not FS:IsModuleEnabled(self.name) then return
        elseif event=="SPELLS_CHANGED" then
            FS.modules.UnitFrames:InvalidateDispels()
            if self:Design().auraPriority~="Off" then self:QueuePlateRefresh() end
        elseif event=="QUEST_LOG_UPDATE" then
            self.questRevision=(self.questRevision or 0)+1
            self.questObjectives,self.questTitles=nil,nil
            self:QueuePlateRefresh(event)
        elseif event=="CVAR_UPDATE" then
            local name=H:Safe(unit) and type(unit)=="string" and unit:lower() or ""
            if not self.applyingCVars and name:find("nameplate",1,true) then
                -- Delayed echoes of our own writes must not replace the original
                -- values. A manual change relinquishes ownership of that CVar.
                for key,value in pairs(self.appliedCVars or {}) do
                    if key:lower()==name then
                        if readVisibility(key)==value then return end
                        self.originalCVars[key],self.appliedCVars[key]=nil,nil
                        break
                    end
                end
                local setting=visibilityKeys[name]
                if setting then
                    local v=readVisibility(setting[1])
                    if v=="0" or v=="1" then FS.db.nameplates[setting[2]]=v=="1" end
                end
                self:RefreshSettings(); self:QueuePlateRefresh()
            end
        elseif event=="INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
            self.bossUnits=nil
            self:QueuePlateRefresh()
        elseif event=="PLAYER_TARGET_CHANGED" then self:RefreshPlates(event)
        elseif event=="PLAYER_FOCUS_CHANGED" then self:FocusPriority()
        elseif event=="PLAYER_ROLES_ASSIGNED" then
            for _,saved in pairs(self.custom) do
                local db=saved.design
                if db and (db.smartThreat=="Auto" or db.smartFade and db.smartThreat=="Standard") then
                    self:QueuePlateRefresh(); break
                end
            end
        elseif event=="UNIT_THREAT_SITUATION_UPDATE" or event=="UNIT_THREAT_LIST_UPDATE" then
            if H:Safe(unit) and type(unit)=="string" and (unit=="target" or unit=="focus" or unit:match("^nameplate%d+$")) then
                self:Update(FS.Tools:Call(C_NamePlate and C_NamePlate.GetNamePlateForUnit,unit),unit,"UNIT_THREAT_SITUATION_UPDATE")
            else
                self:QueuePlateRefresh("UNIT_THREAT_SITUATION_UPDATE")
            end
        elseif event=="NAME_PLATE_UNIT_REMOVED" then
            if H:Safe(unit) and type(unit)=="string" then
                for _,saved in pairs(self.custom) do if saved.unit==unit then self:Release(saved) end end
            end
        elseif H:Safe(unit) and type(unit)=="string" then
            -- UNIT_* also fires for targettarget/pettarget. Those tokens are
            -- rejected by GetNamePlateForUnit; only resolve documented units.
            if unit=="target" or unit=="focus" or unit:match("^nameplate%d+$") then
                self:Update(FS.Tools:Call(C_NamePlate and C_NamePlate.GetNamePlateForUnit,unit),unit,event)
            end
        end
    end)
    self:SettingsChanged()
end
