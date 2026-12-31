local _,FS=...
local C={nameplates={},waypoints={},snoozed={}}; FS.Compatibility=C
FS.defaults.compatibility={characters={}}
local function call(fn,...) if type(fn)=="function" then local ok,a,b,c=pcall(fn,...); if ok then return a,b,c end end end
function C:Character()
    return (call(UnitName,"player") or "Player").." - "..(call(GetRealmName) or "Realm")
end
function C:Data()
    local all=FS.db.compatibility.characters; local key=self:Character()
    if type(all[key])~="table" then all[key]={seen={}} end
    local data=all[key]; if type(data.seen)~="table" then data.seen={} end
    for _,category in ipairs({"waypoints","nameplates"}) do
        local builtin=data[category]=="ForeverSuite" or category=="nameplates" and data[category]=="Blizzard"
        if data[category] and not builtin and not self:Known(category,data[category]) then data[category]=nil end
        if type(data.seen[category])~="table" then data.seen[category]={} end
    end
    return data
end
function C:Installed(name)
    if C_AddOns and C_AddOns.DoesAddOnExist then return call(C_AddOns.DoesAddOnExist,name)==true end
    return C_AddOns and call(C_AddOns.GetAddOnInfo,name)~=nil or false
end
function C:Loaded(name) return C_AddOns and call(C_AddOns.IsAddOnLoaded,name)==true or false end
-- A character name can refer to a different realm. Prefer the actual player
-- GUID, never the nil/empty/"0" target that changes every character.
function C:AddonCharacter()
    local who=FS.Tools:Text(call(UnitGUID,"player"))
    if who=="" or who=="0" then who=FS.Tools:Text(call(UnitName,"player")) end
    if who~="" and who~="0" then return who end
end
function C:EnableState(name,who)
    who=who or self:AddonCharacter()
    if not who or who=="" or who=="0" or not C_AddOns then return end
    local read=C_AddOns.GetAddOnEnableState
    local state=call(read,name,who)
    if state==nil then
        -- Clients without support for GUIDs can still query by player name.
        local character=FS.Tools:Text(call(UnitName,"player"))
        if character~="" and character~="0" and character~=who then state=call(read,name,character) end
    end
    if state==0 or state==2 then return state==2 end
    -- Some (1) is an account-wide answer, not evidence for this character.
    -- Flag writes must fail closed if the existing state cannot be verified.
    return nil,state==1
end
function C:Enabled(name)
    local on,mixed=self:EnableState(name)
    if on~=nil then return on end
    return not mixed and self:Loaded(name)
end
function C:Known(category,id)
    for _,p in ipairs(self[category]) do if p.id==id then return p end end
end
function C:Register(category,provider)
    assert((category=="waypoints" or category=="nameplates") and type(provider.id)=="string")
    assert(not self:Known(category,provider.id)); self[category][#self[category]+1]=provider
end
function C:Candidates(category,activeOnly)
    local plates=category=="nameplates"
    local out={{id="ForeverSuite",label=plates and "ForeverSuite 2.0" or "ForeverSuite",
        active=category=="waypoints" and FS:IsModuleEnabled("Map") and FS.db.map.navigation or plates and FS:IsModuleEnabled("Nameplates")}}
    for _,p in ipairs(self[category]) do
        local installed,active,loaded=false,false,false
        for _,name in ipairs(p.addons) do
            if self:Installed(name) then
                installed=true
                local running=self:Loaded(name)
                active=active or (plates or running) and self:Enabled(name)
                loaded=loaded or running
            end
        end
        if installed and (active or plates and not activeOnly) then
            local label=p.label..(active and "" or " (disabled)")
            out[#out+1]={id=p.id,label=label,active=active,loaded=loaded,provider=p}
        end
    end
    if category=="nameplates" and C_AddOns and C_AddOns.GetAddOnDependencies then
        local dependencies={}
        for _,p in ipairs(out) do if p.provider and p.active then for _,name in ipairs(p.provider.addons) do
            if self:Installed(name) then
                local deps={pcall(C_AddOns.GetAddOnDependencies,name)}
                if deps[1] then for i=2,#deps do if type(deps[i])=="string" then dependencies[deps[i]]=true end end end
            end
        end end end
        for _,p in ipairs(out) do if p.provider and p.active then
            local independent=false
            for _,name in ipairs(p.provider.addons) do if self:Enabled(name) and not dependencies[name] then independent=true end end
            if not independent then p.active=false; p.dependency=true end
        end end
    end
    if plates then out[#out+1]={id="Blizzard",label="WoW (default)",active=self:NameplateOwner()=="Blizzard"} end
    return out
end
function C:Ready(provider) return provider and call(provider.ready)==true end
local function rxp()
    if not LibStub then return end
    local ok,ace=pcall(function() return LibStub("AceAddon-3.0",true) end)
    local addon=ok and ace and call(ace.GetAddon,ace,"RXPGuides",true)
    if addon and addon.settings and type(addon.settings.profile)=="table" then return addon end
end
C:Register("waypoints",{id="RXPGuides",label="RestedXP",addons={"RXPGuides"},
    ready=function() local addon=rxp(); return addon~=nil and type(addon.DrawArrow)=="function" and addon.arrowFrame~=nil end,
    enabled=function() local addon=rxp(); return addon and not addon.settings.profile.disableArrow end,
    set=function(enabled)
        local addon=rxp(); if not addon then return false end
        addon.settings.profile.disableArrow=not enabled
        local frame=addon.arrowFrame
        if frame and not (frame.IsProtected and frame:IsProtected()) then
            if not enabled then frame:Hide()
            elseif frame.IsFeatureEnabled then frame:SetShown(frame.IsFeatureEnabled()) end
        end
        call(addon.DrawArrow,frame); return true
    end})
C:Register("waypoints",{id="Zygor",label="Zygor",addons={"ZygorGuidesViewer","ZygorGuidesViewerClassic"},
    ready=function() local z=ZygorGuidesViewer; return z and z.db and type(z.db.profile)=="table" and type(z.db.profile.arrowshow)=="boolean" and z.Pointer and type(z.Pointer.UpdateArrowVisibility)=="function" end,
    enabled=function() return ZygorGuidesViewer.db.profile.arrowshow~=false end,
    set=function(enabled)
        local z=ZygorGuidesViewer
        if not C:Known("waypoints","Zygor").ready() then return false end
        z.db.profile.arrowshow=enabled; z.Pointer:UpdateArrowVisibility(); return true
    end})
C:Register("waypoints",{id="TomTom",label="TomTom",addons={"TomTom"},
    ready=function() return TomTom and TomTom.db and type(TomTom.db.profile)=="table" and type(TomTom.db.profile.arrow)=="table" and type(TomTom.db.profile.arrow.enable)=="boolean" and type(TomTom.ShowHideCrazyArrow)=="function" end,
    enabled=function() return TomTom.db.profile.arrow.enable~=false end,
    set=function(enabled)
        if not C:Known("waypoints","TomTom").ready() then return false end
        TomTom.db.profile.arrow.enable=enabled; TomTom:ShowHideCrazyArrow(); return true
    end})
for _,p in ipairs({
    {id="Plater",label="Plater",addons={"Plater"}},
    {id="Platynator",label="Platynator",addons={"Platynator"}},
    {id="Kui",label="Kui Nameplates",addons={"Kui_Nameplates","Kui_Nameplates_Core"},enableAll=true},
    {id="ThreatPlates",label="Threat Plates",addons={"TidyPlates_ThreatPlates","ThreatPlates"}},
    {id="TidyPlates",label="Tidy Plates",addons={"TidyPlates"}},
    {id="NeatPlates",label="NeatPlates",addons={"NeatPlates"}},
}) do C:Register("nameplates",p) end
local function plateLabel(id)
    if id=="ForeverSuite" then return "ForeverSuite 2.0" end
    if id=="Blizzard" then return "WoW" end
    local p=C:Known("nameplates",id)
    return p and p.label or id
end
-- The installed addon list is only checked on lifecycle events and explicit
-- choices, never on a health, cast or aura update.
function C:NameplateOwner()
    return self.loadedPlates or (FS:IsModuleEnabled("Nameplates") and "ForeverSuite" or "Blizzard")
end
function C:NameplateChoice()
    if self.enabledPlates then return self.enabledPlates end
    if self.loadedPlates then
        -- A profile switch before the reload cannot cancel an explicit handoff.
        local saved=self:Data().nameplates
        if saved=="ForeverSuite" or saved=="Blizzard" then return saved end
    end
    return FS.db.nameplates.enabled~=false and "ForeverSuite" or "Blizzard"
end
function C:NameplateStatus()
    local current=plateLabel(self:NameplateOwner())
    if self.plateReload then
        return "Active now: "..current..". After /reload: "..plateLabel(self:NameplateChoice()).."."
    end
    if self.loadedPlates then return current.." controls nameplates. Choose a provider to switch to FS2." end
    return "Active now: "..current..". Switch between FS2 and WoW without reloading."
end
function C:SyncNameplates(startup,applying)
    local module=FS.modules.Nameplates
    if not module or not FS.db then return end
    local before=FS:IsModuleEnabled("Nameplates")
    local loaded,enabled,pending
    for _,p in ipairs(self:Candidates("nameplates")) do
        if p.provider then
            if p.active then enabled=enabled or p.id end
            if p.loaded and not p.dependency then loaded=loaded or p.id end
            if not p.dependency and p.active~=p.loaded then pending=true end
        end
    end
    if startup or (self.loadedPlates and not loaded and not enabled) then
        -- Profiles are account-wide, while addon enablement is per character.
        -- Reconcile once at login. Later scans must not undo a manual toggle.
        local preferred=self:Data().nameplates
        if preferred then FS.db.nameplates.enabled=preferred=="ForeverSuite" end
    end
    local changed=self.loadedPlates~=loaded or self.enabledPlates~=enabled or self.plateReload~=pending
    self.loadedPlates,self.enabledPlates,self.plateReload=loaded,enabled,pending
    module.providerBlocked=loaded~=nil or enabled~=nil
    if not startup and not applying and changed and module.events then
        if before~=FS:IsModuleEnabled("Nameplates") then module:SettingsChanged() else module:RefreshSettings() end
        FS:PaintModuleCard("Nameplates")
    end
end
function C:RememberLocalNameplates()
    if not FS.initialized or FS.databaseReadOnly or FS.modules.Nameplates.providerBlocked then return end
    -- Undo and profile loads restore module settings without calling the toggle.
    -- Keep an existing built-in choice in sync, leaving external choices alone.
    local data=self:Data()
    if data.nameplates=="ForeverSuite" or data.nameplates=="Blizzard" then
        data.nameplates=self:NameplateChoice()
    end
end
function C:RequestNameplateToggle(enabled)
    if FS.databaseReadOnly then return false end
    self:SyncNameplates()
    if FS.modules.Nameplates.providerBlocked then
        -- Never disable an unrelated addon from a generic module toggle.
        if enabled then self:Show("nameplates",false,"ForeverSuite"); return false end
    else
        self:Data().nameplates=enabled and "ForeverSuite" or "Blizzard"
    end
    return true
end
function C:MarkSeen(category)
    local seen={}; for _,p in ipairs(self:Candidates(category)) do seen[p.id]=true end
    self:Data().seen[category]=seen; self.snoozed[category]=nil
end
-- A manual request to turn the FS2 arrow on must not be silently undone
-- by a stored choice for RestedXP (or draw the two arrows together).
function C:RequestWaypointToggle()
    if FS.db.map.navigation then return true end
    local saved=self:Data().waypoints
    for _,p in ipairs(self:Candidates("waypoints")) do
        if p.provider and (p.id==saved or self:Ready(p.provider) and call(p.provider.enabled)) then
            self:Show("waypoints",false,"ForeverSuite")
            return false
        end
    end
    return true
end
-- Setup can check the entire arrow handoff before committing a layout.
function C:WaypointChoices(id)
    local choices={}
    local found=false
    for _,p in ipairs(self:Candidates("waypoints")) do
        -- An unrelated addon may still be loading. Only the chosen arrow
        -- needs to be ready. Scan will reconcile late loaders once available.
        if not p.provider or self:Ready(p.provider) then
            choices[#choices+1]=p
            if p.id==id then found=true end
        elseif p.id==id then
            return nil,p.label.." is not ready. Try again after it finishes loading."
        end
    end
    if not found then return nil,"This waypoint addon is unavailable. Choose another option." end
    return choices
end
function C:ApplyWaypoints(id,remember,fallback)
    if InCombatLockdown() then return false,"Leave combat to change navigation systems." end
    if FS.databaseReadOnly then return false,"Saved settings are read-only." end
    local choices,reason=self:WaypointChoices(id)
    if not choices then return false,reason end
    local changed={}
    for _,p in ipairs(choices) do
        local enabled=p.provider and call(p.provider.enabled)==true
        if p.provider and enabled~=(p.id==id) then
            changed[#changed+1]={provider=p.provider,enabled=enabled}
            local ok,result=pcall(p.provider.set,p.id==id)
            if not ok or result==false then
                for i=#changed,1,-1 do pcall(changed[i].provider.set,changed[i].enabled) end
                return false,"Could not change "..p.label.." navigation. The previous choice was kept."
            end
        end
    end
    local wasEnabled=FS.db.map.navigation
    if id~="ForeverSuite" then FS.db.map.navigation=false
    elseif remember or fallback then FS.db.map.navigation=true end
    if id=="ForeverSuite" and remember and not FS:IsModuleEnabled("Map") then
        FS:SetModuleEnabled("Map",true)
    elseif wasEnabled~=FS.db.map.navigation or remember then
        FS.modules.Map:UpdateNavigation()
        FS.modules.Map:RefreshSettings()
    end
    if remember then
        self.waypointFallback=nil
        self:Data().waypoints=id; self:MarkSeen("waypoints")
        FS.modules.Profiles:PersistCurrent()
        FS:RefreshConfig()
    end
    return true
end
function C:ApplyNameplates(id,checkOnly)
    if InCombatLockdown() then return false,"Leave combat to change nameplate systems." end
    if FS.databaseReadOnly then return false,"Saved settings are read-only. Update ForeverSuite before changing nameplate systems." end
    local builtin=id=="ForeverSuite" or id=="Blizzard"
    local selected=not builtin and self:Known("nameplates",id)
    if not builtin and not selected then return false,"Unknown nameplate system." end
    local allow={}; local selectedAddon
    if selected then
        for _,name in ipairs(selected.addons) do if self:Installed(name) then
            if selected.enableAll then allow[name]=true end
            if not selectedAddon or self:Enabled(name) then selectedAddon=name end
        end end
        if not selectedAddon then return false,"This nameplate addon is no longer installed." end
        allow[selectedAddon]=true
        local function dependencies(name,depth)
            if depth>12 then return false end
            if not C_AddOns.GetAddOnDependencies then return true end
            local result={pcall(C_AddOns.GetAddOnDependencies,name)}
            if not result[1] then return false end
            for i=2,#result do
                local dep=result[i]
                if type(dep)=="string" and not dep:match("^Blizzard_") and not allow[dep] then
                    if not self:Installed(dep) then return false end
                    allow[dep]=true
                    if not dependencies(dep,depth+1) then return false end
                end
            end
            return true
        end
        for _,name in ipairs(selected.addons) do
            if allow[name] and not dependencies(name,0) then return false,"Check the required addons for "..selected.label.."." end
        end
    end
    local character=self:AddonCharacter()
    if not character then return false,"Your character is not ready yet." end
    local plan,previous={},{ }
    for _,p in ipairs(self.nameplates) do for _,name in ipairs(p.addons) do
        if self:Installed(name) then plan[name]=allow[name]==true end
    end end
    for name in pairs(allow) do if not name:match("^Blizzard_") then plan[name]=true end end
    if next(plan) and not (C_AddOns and C_AddOns.EnableAddOn and C_AddOns.DisableAddOn and C_AddOns.GetAddOnEnableState) then
        return false,"This client cannot switch addon enablement."
    end
    local function read(name) return self:EnableState(name,character) end
    for name in pairs(plan) do
        previous[name]=read(name)
        if previous[name]==nil then return false,"Could not check the current status of "..name.."." end
    end
    -- Setup validates the exact same dependencies and character flags before
    -- committing a layout. Reload depends on what is still in memory now.
    if checkOnly then
        for name,want in pairs(plan) do
            if self:Loaded(name)~=want then return true,nil,true end
        end
        return true,nil,false
    end
    local changes={}
    for name,enabled in pairs(plan) do
        if previous[name]~=enabled then
            local fn=enabled and C_AddOns.EnableAddOn or C_AddOns.DisableAddOn
            changes[#changes+1]=name
            local ok=pcall(fn,name,character)
            if not ok or read(name)~=enabled then
                local restored=true
                for i=#changes,1,-1 do
                    local key=changes[i]
                    local value=previous[key]
                    if read(key)~=value then pcall(value and C_AddOns.EnableAddOn or C_AddOns.DisableAddOn,key,character) end
                    if read(key)~=value then restored=false end
                end
                self:SyncNameplates()
                if not restored then return false,"Could not restore every addon. Check the AddOns list before reloading." end
                return false,"Could not switch nameplates. The previous choice was kept."
            end
        end
    end
    local data=self:Data()
    data.nameplates=id
    -- Setup can offer to restore addons we actually switched off. Merely
    -- installing a disabled addon must never put it in the wizard.
    for _,name in ipairs(changes) do
        if type(data.pausedAddons)~="table" then data.pausedAddons={} end
        data.pausedAddons[name]=not plan[name] or nil
    end
    self:SyncNameplates(false,true)
    self:MarkSeen("nameplates")
    FS:CommitModuleEnabled("Nameplates",id=="ForeverSuite")
    FS.modules.Profiles:PersistCurrent()
    return true,nil,self.plateReload==true
end
local function pendingProviders(self,category)
    if self.snoozed[category]==true or category=="waypoints" and not FS:IsModuleEnabled("Map") then return end
    local data=self:Data(); local seen=data.seen[category]; local external={}
    local pending=false
    for _,p in ipairs(self:Candidates(category)) do
        if p.provider and p.active and p.loaded and not p.dependency and
            (category~="waypoints" or not self:Ready(p.provider) or call(p.provider.enabled)~=false) then
            external[#external+1]=p.id
            if not data[category] or not seen[p.id] then pending=true end
        end
    end
    if pending or category=="nameplates" and (#external>1 or #external>0 and (data.nameplates=="ForeverSuite" or data.nameplates=="Blizzard")) then
        return self:Character().."|"..(data[category] or "").."|"..table.concat(external,"|")
    end
end
function C:NeedsChoice(category,automatic)
    local signature=pendingProviders(self,category)
    -- The guide still checks ownership before starting a second arrow.
    return signature~=nil and (not automatic or self.snoozed[category]~=signature)
end
function C:DeferCurrentChoices()
    -- A quick start can occur before the delayed login scan. Inspect current
    -- conflicts without applying preferences or writing any saved decisions.
    self:SyncConflicts()
    for _,category in ipairs({"waypoints","nameplates"}) do
        local signature=pendingProviders(self,category)
        if signature then self.snoozed[category]=signature end
    end
    for _,r in ipairs(self.conflicts or {}) do
        if r.pending then self.deferredConflicts[r.key]=r.signature end
    end
    self.waiting=false
    self:SyncWaiter()
end
function C:BlockedByUI()
    -- ForeverSuite opens Overview on first login. The setup wizard is optional.
    return not FS.db.setup.controlCenterIntroduced and FS.Installer:NeedsSetup()
        or FS.Installer.window and FS.Installer.window:IsShown()
        or FS.window and FS.window:IsShown() or FS.aboutWindow and FS.aboutWindow:IsShown()
        or FS.settingsScreen and FS.settingsScreen:IsShown()
        or FS.GamePanels.active or FS.Layout.active or FS.modules.Vendor.busy
        or FS.Typography.window and FS.Typography.window:IsShown()
end
function C:Scan()
    if not FS.initialized or InCombatLockdown() then return end
    self.waiting=false
    local data=self:Data()
    if data.waypoints and FS:IsModuleEnabled("Map") then
        local p=self:Known("waypoints",data.waypoints)
        if data.waypoints=="ForeverSuite" and FS.db.map.navigation then self:ApplyWaypoints(data.waypoints,false)
        elseif p then
            local available=false
            for _,name in ipairs(p.addons) do
                if self:Loaded(name) and self:Enabled(name) then available=true; break end
            end
            if not available then
                -- Fall back once. Repeated scans must respect the local off switch.
                if self.waypointFallback~=p.id and self:ApplyWaypoints("ForeverSuite",false,true) then self.waypointFallback=p.id end
            elseif self:Ready(p) then self.waypointFallback=nil; self:ApplyWaypoints(data.waypoints,false) end
        end
    end
    self:SyncNameplates()
    self:SyncConflicts()
    -- AddOns can change while the automatic prompt is open. Do not leave a
    -- stale question asking the user to switch a now-disabled provider.
    if self.window and self.window:IsShown() and self.window.automatic and not self:NeedsChoice(self.category,true) then
        self.applying=true; self.window:Hide(); self.applying=false
    end
    local popup=self.conflictWindow
    if popup and popup:IsShown() and popup.automatic then
        for _,row in ipairs(popup.list) do
            local current=self.conflictIndex[row.key]
            if not current or not current.pending or current.signature~=row.signature then
                popup.switching=true; popup:Hide(); popup.switching=nil
                break
            end
        end
    end
    if self.window and self.window:IsShown() or self.conflictWindow and self.conflictWindow:IsShown() then
        self:SyncWaiter(); return
    end
    if self:BlockedByUI() then
        self.waiting=self:NeedsChoice("waypoints",true) or self:NeedsChoice("nameplates",true) or self:PendingConflict()~=nil
        if self.SyncWaiter then self:SyncWaiter() end
        return
    end
    if self.SyncWaiter then self:SyncWaiter() end
    for _,category in ipairs({"waypoints","nameplates"}) do if self:NeedsChoice(category,true) then self:Show(category,true); return end end
    if self:PendingConflict() then self:ShowConflicts(true) end
end
-- The checkmark, highlight and label always describe the same choice.
-- Loaded addons and changes waiting for a reload belong in the status text.
function C:StyleProviderChoice(row,title,selected)
    row:SetText(title..(selected and " (selected)" or ""))
    FS.Eclipse:StyleButton(row,selected and "Check" or "Chevron")
    FS.Eclipse:Selected(row,selected)
end
function C:Show(category,automatic,proposed)
    if InCombatLockdown() then FS:Print("Leave combat to choose addon systems."); return end
    self.category=category or self.category or "waypoints"
    if not self.window then
        local H=FS.HUD; local f=CreateFrame("Frame","ForeverSuiteAddonChoices",UIParent,"BackdropTemplate"); self.window=f
        FS.Eclipse:Surface(f,"window"); f:SetPoint("CENTER"); f:SetSize(660,440); f:SetFrameStrata("DIALOG"); f:EnableMouse(true); f:SetClampedToScreen(true)
        local icon=FS.Eclipse:Icon(f,"Layers",22); icon:SetPoint("TOPLEFT",24,-18)
        f.title=H:Label(f,"Other addons",58,-18,810)
        f.title.fsFace=FS.boldFont; FS:ApplyFont(f.title,19)
        f.nav=H:Button(f,"Waypoints",24,-55,300,function() self:Show("waypoints",f.automatic) end)
        f.plates=H:Button(f,"Nameplates",338,-55,300,function() self:Show("nameplates",f.automatic) end)
        f.help=H:Label(f,"",24,-102,844); f.rows={}
        f.status=H:Label(f,"",24,-280,844)
        f.apply=H:Button(f,"Apply",24,-365,300,function()
            local ok,message,reload
            if self.category=="waypoints" then ok,message=self:ApplyWaypoints(self.selected,true)
            else ok,message,reload=self:ApplyNameplates(self.selected) end
            if not ok then f.status:SetText(message); return end
            FS.Extensions.skipUndo=true
            self.applying=true
            if f.fsEmbeddedInConfig then FS:ClearEmbedded(true) else pcall(f.Hide,f) end
            self.applying=false
            if reload then FS:RequestReload() else self:Scan() end
        end)
        f.later=H:Button(f,"Choose later",338,-365,300,function()
            self.snoozed[self.category]=true
            if f.automatic then f:Hide(); self:Scan()
            elseif f.fsEmbeddedInConfig then FS:ClearEmbedded(true)
            else f:Hide(); FS:ShowConfig() end
        end)
        FS.Eclipse:StyleButton(f.nav,"Compass"); FS.Eclipse:StyleButton(f.plates,"Target")
        FS.Eclipse:StyleButton(f.apply,"Check"); FS.Eclipse:StyleButton(f.later,"Home")
        f.help:SetTextColor(.69,.7,.8); f.status:SetTextColor(.69,.7,.8)
        UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteAddonChoices"
        f:SetScript("OnHide",function()
            if not self.applying then self.snoozed[self.category]=true; self:QueueConflictScan() end
        end)
    end
    local f=self.window; f.automatic=automatic==true
    local plates=self.category=="nameplates"
    if plates then self:SyncNameplates() end
    self.selected=proposed or (plates and self:NameplateChoice()) or self:Data()[self.category] or "ForeverSuite"
    local embedded=not f.automatic
    local panelWidth=embedded and 892 or 660
    local textWidth=embedded and 844 or 616
    local halfWidth=embedded and 414 or 300
    local rightX=embedded and 454 or 338
    f:SetWidth(panelWidth)
    local candidates=self:Candidates(self.category,f.automatic)
    local found,savedLabel=false,nil
    local saved=self:Data()[self.category]
    local loaded,enabled={},{}
    for _,p in ipairs(candidates) do
        if p.id==self.selected then found=true end
        if p.id==saved then savedLabel=p.label end
        if plates and p.provider and not p.dependency then
            if p.loaded then loaded[#loaded+1]=p.label end
            if p.active then enabled[#enabled+1]=p.label end
        end
    end
    if not found then self.selected="ForeverSuite" end
    f.help:SetText(plates and "Choose who draws nameplates for this character. Applying disables the other listed nameplate addons. Your designs are kept. Changing an external addon requires a UI reload." or "Choose one destination arrow for this character. ForeverSuite follows tracked quests, RestedXP and Zygor follow guide steps, and TomTom uses saved destinations. Applying turns off the other arrows and keeps the addons available.")
    FS.Eclipse:Selected(f.nav,self.category=="waypoints"); FS.Eclipse:Selected(f.plates,self.category=="nameplates")
    local y=18+FS.HUD:TextHeight(f.title,textWidth-34,2)+18
    for i,b in ipairs({f.nav,f.plates}) do b:SetWidth(halfWidth); b:ClearAllPoints(); b:SetPoint("TOPLEFT",i==1 and 24 or rightX,-y); FS.HUD:FitButton(b,2,32) end
    y=y+math.max(f.nav:GetHeight(),f.plates:GetHeight())+16
    f.help:ClearAllPoints(); f.help:SetPoint("TOPLEFT",24,-y)
    y=y+FS.HUD:TextHeight(f.help,textWidth,5)+18
    local function labels()
        local reload=false
        for i,p in ipairs(candidates) do
            local selected=self.selected==p.id
            if plates and p.provider and not p.dependency and p.loaded~=selected then reload=true end
            self:StyleProviderChoice(f.rows[i],p.label,selected)
        end
        f.apply:SetText(plates and (reload and "Apply and reload UI" or "Apply nameplates") or "Apply waypoint choice")
        if plates then
            if #loaded>1 or #enabled>1 then
                local now=#loaded>0 and table.concat(loaded,", ") or plateLabel(self:NameplateOwner())
                local after=#enabled>0 and table.concat(enabled,", ") or plateLabel(self:NameplateChoice())
                local pending=self.plateReload and (" After /reload the game will use "..after..".") or ""
                f.status:SetText("Currently loaded · "..now.."."..pending.." Apply to keep one provider.")
            else
                f.status:SetText(self:NameplateStatus())
            end
        else
            local savedText=savedLabel and ("Your saved choice is "..savedLabel..". ") or ""
            f.status:SetText(savedText.."Nothing changes until you click Apply waypoint choice.")
        end
    end
    for i,p in ipairs(candidates) do
        if not f.rows[i] then f.rows[i]=FS.HUD:Button(f,"",24,0,textWidth,function() end) end
        local row=f.rows[i]; row:SetWidth(textWidth); FS.Widgets:ClickOnce(row,function() self.selected=p.id; labels() end)
        row:SetText(p.label.." (selected)")
        FS.Eclipse:StyleButton(row,"Chevron")
        row:ClearAllPoints(); row:SetPoint("TOPLEFT",24,-y); row:Show(); FS.HUD:FitButton(row,2,40); y=y+row:GetHeight()+8
    end
    for i=#candidates+1,#f.rows do f.rows[i]:Hide() end
    labels()
    f.status:ClearAllPoints(); f.status:SetPoint("TOPLEFT",24,-y); y=y+FS.HUD:TextHeight(f.status,textWidth,4)+16
    f.later:SetText(automatic and "Choose later" or "Back to Control Center")
    for i,b in ipairs({f.apply,f.later}) do b:SetWidth(halfWidth); b:ClearAllPoints(); b:SetPoint("TOPLEFT",i==1 and 24 or rightX,-y); FS.HUD:FitButton(b,3,32) end
    f:SetHeight(y+math.max(f.apply:GetHeight(),f.later:GetHeight())+22)
    if embedded then
        FS:ShowEmbedded(f,"settings")
    else
        f.fsEmbeddedInConfig=false
        if f:GetParent()~=UIParent then f:SetParent(UIParent) end
        FS.Eclipse:Surface(f,"window")
        f:ClearAllPoints(); f:SetPoint("CENTER")
        f:SetScale(math.min(1,(UIParent:GetWidth()-24)/panelWidth,(UIParent:GetHeight()-24)/f:GetHeight()))
        f:Show()
    end
end
function C:SyncWaiter()
    if not self.events then return end
    if self.waiting then
        if not self.events:GetScript("OnUpdate") then
            local elapsed=0
            self.events:SetScript("OnUpdate",function(_,dt)
                elapsed=elapsed+dt; if elapsed<1 then return end; elapsed=0
                if self.waiting and not InCombatLockdown() and not self:BlockedByUI() then self:Scan() end
            end)
        end
    else
        self.events:SetScript("OnUpdate",nil)
    end
end
function C:Initialize()
    if self.events then return end
    self.events=CreateFrame("Frame")
    local function queue(_,event,addon)
        if event=="ADDON_LOADED" then
            -- An external addon may load after FS2, even before the delayed
            -- scan or during combat. Release immediately on that event.
            for _,p in ipairs(self.nameplates) do
                for _,name in ipairs(p.addons) do
                    if name==addon then self:SyncNameplates() end
                end
            end
        end
        self:QueueConflictScan()
    end
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","ADDON_LOADED","PLAYER_REGEN_ENABLED"}) do FS:RegisterClientEvent(self.events,event) end
    self.events:SetScript("OnEvent",queue); queue()
    self:SyncWaiter()
end
