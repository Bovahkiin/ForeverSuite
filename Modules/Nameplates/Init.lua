local _,FS=...
local N={name="Nameplates",key="nameplates",custom={},nativeStates={}}; FS:RegisterModule(N.name,N)
local H=FS.HUD
local threatLabels={[1]=FS.L.M_NAMEPLATES_THREAT_RISING,[2]=FS.L.M_NAMEPLATES_LOSING_THREAT,[3]=FS.L.M_NAMEPLATES_YOU_HAVE_AGGRO}
function N:Release(saved)
    saved.canvas:Hide(); saved.canvas.fsQuestGUID=nil; saved.canvas.fsImportantCastKey=nil
    saved.unit=nil; saved.design=nil
    saved.canvas.fsDanger=nil; saved.canvas.fsFadeDesign=nil
    local state=self.nativeStates[saved.native]
    if state and state.hidden then
        state.hidden=false
        if not (saved.native.IsForbidden and saved.native:IsForbidden()) then saved.native:SetAlpha(state.alpha) end
    end
end
function N:HideNative(native)
    local state=self.nativeStates[native]
    if not state then
        state={alpha=native:GetAlpha()}; self.nativeStates[native]=state
        hooksecurefunc(native,"SetAlpha",function(frame)
            if state.hidden and not state.setting then state.setting=true; frame:SetAlpha(0); state.setting=false end
        end)
    end
    state.hidden=true; local alpha=native:GetAlpha(); if H:Safe(alpha) and alpha~=0 then native:SetAlpha(0) end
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
function N:Visible(unit)
    local enemy=UnitCanAttack("player",unit)
    if not H:Safe(enemy) then return true end
    if enemy then return FS.db.nameplates.enemies and (not GetCVar or GetCVar("nameplateShowEnemies")~="0") end
    if GetCVar and GetCVar("nameplateShowFriends")=="0" then return false end
    local player=UnitIsPlayer(unit)
    if not H:Safe(player) then return true end
    return player and FS.db.nameplates.friendlyPlayers or (not player and FS.db.nameplates.friendlyNPCs)
end
function N:ApplyVisibility()
    if InCombatLockdown() then self.visibilityPending=true; return end
    if not GetCVar or not SetCVar then return end
    self.visibilityPending=false; self.applyingCVars=true
    local db=FS.db.nameplates
    local values={nameplateShowEnemies=db.enemies,nameplateShowFriends=db.friendlyPlayers or db.friendlyNPCs,nameplateShowFriendlyPlayers=db.friendlyPlayers,nameplateShowFriendlyNPCs=db.friendlyNPCs}
    self.originalCVars=self.originalCVars or {}
    for key,enabled in pairs(values) do
        local current=GetCVar(key)
        if current~=nil then
            if self.originalCVars[key]==nil then self.originalCVars[key]=current end
            local desired=FS:IsModuleEnabled(self.name) and (enabled and "1" or "0") or self.originalCVars[key]
            if current~=desired then SetCVar(key,desired) end
        end
    end
    self.applyingCVars=false
end
function N:RefreshPlates(event)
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
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate"); f.fsSecretAnchor=true; H:Skin(f,true)
    f.ignoreInLayout=true
    f:SetSize(190,22); f:SetPoint("CENTER",anchor or parent,"CENTER"); f:EnableMouse(false)
    f.health=CreateFrame("StatusBar",nil,f); f.health:SetSize(186,18); f.health:SetPoint("TOPLEFT",2,-2); f.health:SetStatusBarTexture(H.texture)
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
        cell.icon=cell:CreateTexture(nil,"ARTWORK"); cell.icon:SetAllPoints(); cell.cooldown=CreateFrame("Cooldown",nil,cell,"CooldownFrameTemplate")
        cell.cooldown:SetAllPoints(); cell.cooldown:EnableMouse(false); cell:Hide(); f.auras[i]=cell
        if db then self:StyleAura(f,db,i,cell) end
    end
end
function N:LayoutCanvas(f,anchor,design)
    if f.fsAnchor~=anchor then f:ClearAllPoints(); f:SetPoint("CENTER",anchor,"CENTER",0,0); f.fsAnchor=anchor end
    if self.StyleCanvas then self:StyleCanvas(f,design or self:Design()) else f:SetScale(FS.db.nameplates.scale) end
end
local function refreshHealth(self,f,unit,db)
    local health,maximum=UnitHealth(unit),UnitHealthMax(unit)
    f.health:SetMinMaxValues(0,maximum); f.health:SetValue(health)
    f.value:SetText(self:HealthText(health,maximum,db))
    if f.fsExecute or db.executeAt>0 then self:Execute(f,db,health,maximum) end
end
local function refreshCast(self,f,unit,db)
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
    if not plate or (plate.IsForbidden and plate:IsForbidden()) then return end
    local native=plate.UnitFrame
    if not native or (native.IsForbidden and native:IsForbidden()) then return end
    local saved=self.custom[plate]
    if not FS:IsModuleEnabled(self.name) then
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
        plate:HookScript("OnShow",function() self:QueuePlateRefresh() end)
        plate:HookScript("OnHide",function() saved.canvas:Hide() end)
    elseif saved.native~=native then
        self:Release(saved); saved.native=native
    end
    local f=saved.canvas
    local db=self.UnitDesign and self:UnitDesign(unit) or self:Design()
    local auraAccess=true
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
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
    self:HideNative(native); self:LayoutCanvas(f,anchor,db)
    if not self:Visible(unit) then f:Hide(); return end
    self:PrepareSmart(f,unit,db)
    f.name:SetText(UnitName(unit))
    refreshThreat(self,f,unit,db,true)
    refreshHealth(self,f,unit,db)
    local level=UnitLevel and UnitLevel(unit)
    f.level:SetText(H:Safe(level) and type(level)=="number" and (level<0 and "??" or tostring(level)) or "")
    refreshSelection(self,f,unit,db,true)
    refreshCast(self,f,unit,db)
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
    for i=1,ranked and #ranked or (readAuras and db.auraCount or 0) do
        local aura=ranked and ranked[i].aura or self:ReadAura(readAuras,unit,i,filter)
        if type(aura)~="table" or not H:Safe(aura.icon) then break end
        if not f.auras or not f.auras[i] then self:CreateAuras(f,i,db) end
        local cell=f.auras[i]
        cell.rule=ranked and ranked[i].reason or nil
        cell.icon:SetTexture(aura.icon); if not cell:IsShown() then cell:Show() end
        local d,e=aura.duration,aura.expirationTime
        if db.auraCountdown and H:Safe(d) and H:Safe(e) and type(d)=="number" and type(e)=="number" and d>0 then
            if cell.duration~=d or cell.expiration~=e then
                cell.cooldown:SetCooldown(e-d,d); cell.duration,cell.expiration=d,e
            end
            if not cell.cooldown:IsShown() then cell.cooldown:Show() end
        else cell.cooldown:Hide(); cell.duration,cell.expiration=nil,nil end
        shown=i
    end
    for i=shown+1,f.visibleAuras or 0 do
        local cell=f.auras[i]
        cell:Hide(); cell.cooldown:Hide(); cell.rule=nil
        cell.duration,cell.expiration=nil,nil
    end
    if ranked then self:ReleaseAuraRanks() end
    f.visibleAuras=shown
end
function N:SettingsChanged()
    self:NormalizeSettings(); self:ApplyVisibility()
    if InCombatLockdown() then
        self.appearancePending=true; self:RefreshSettings()
        if not FS:IsModuleEnabled(self.name) then for _,saved in pairs(self.custom) do self:Release(saved) end end
        return
    end
    self.appearancePending=false; self.combatDesign=nil; self.appliedDesign=self:CopyDesign(FS.db.nameplates)
    self:RefreshSettings()
    self:RefreshPlates()
    if self.UpdatePreview then self:UpdatePreview() end
    if not FS:IsModuleEnabled(self.name) then
        for _,saved in pairs(self.custom) do
            self:Release(saved)
        end
    end
end
function N:Initialize()
    self.events=CreateFrame("Frame")
    FS:RegisterClientEvent(self.events,"QUEST_LOG_UPDATE")
    FS:RegisterClientEvent(self.events,"UNIT_LEVEL")
    FS:RegisterClientEvent(self.events,"PLAYER_FOCUS_CHANGED")
    FS:RegisterClientEvent(self.events,"PLAYER_ROLES_ASSIGNED")
    FS:RegisterClientEvent(self.events,"UNIT_THREAT_SITUATION_UPDATE"); FS:RegisterClientEvent(self.events,"UNIT_THREAT_LIST_UPDATE")
    for _,e in ipairs({"CVAR_UPDATE","SPELLS_CHANGED","NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_NAME_UPDATE","UNIT_FACTION","UNIT_AURA","UNIT_SPELLCAST_INTERRUPTIBLE","UNIT_SPELLCAST_NOT_INTERRUPTIBLE","UNIT_SPELLCAST_START","UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE","UNIT_SPELLCAST_CHANNEL_STOP","PLAYER_TARGET_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"}) do FS:RegisterClientEvent(self.events,e) end
    self.events:SetScript("OnEvent",function(_,event,unit)
        if event=="SPELLS_CHANGED" then
            FS.modules.UnitFrames:InvalidateDispels()
            if FS:IsModuleEnabled(self.name) and self:Design().auraPriority~="Off" then self:QueuePlateRefresh() end
        elseif event=="QUEST_LOG_UPDATE" then
            self.questRevision=(self.questRevision or 0)+1; self.questObjectives=nil
            if FS:IsModuleEnabled(self.name) then self:QueuePlateRefresh() end
        elseif event=="CVAR_UPDATE" then
            local name=type(unit)=="string" and unit:lower() or ""
            if not self.applyingCVars and name:find("nameplate",1,true) then
                if name=="nameplateshowenemies" and GetCVar then FS.db.nameplates.enemies=GetCVar("nameplateShowEnemies")=="1" end
                for key in pairs(self.originalCVars or {}) do
                    if key:lower()==name and GetCVar then self.originalCVars[key]=GetCVar(key) end
                end
                self:RefreshSettings(); self:QueuePlateRefresh()
            end
        elseif event=="PLAYER_ENTERING_WORLD" then self:SettingsChanged()
        elseif event=="PLAYER_REGEN_ENABLED" then
            if self.visibilityPending or self.appearancePending then self:SettingsChanged() else self:RefreshPlates() end
        elseif not FS:IsModuleEnabled(self.name) then return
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
