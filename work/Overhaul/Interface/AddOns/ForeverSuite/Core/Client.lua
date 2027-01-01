local _,FS=...
FS.client={unsupportedEvents={},frameEvents=setmetatable({},{__mode="k"})}

function FS:RefreshClient()
    local client=self.client
    if type(GetBuildInfo)=="function" then
        local ok,version,build,_,interface=pcall(GetBuildInfo)
        if ok then client.version=version; client.build=build; client.interface=interface end
    end
    client.isForever=type(client.interface)=="number" and math.floor(client.interface/100)==160
    return client
end

-- Forever shares modern UI APIs with other clients, but not every event.
-- Check each event individually so an unavailable optional event does not
-- prevent the rest of the module from registering its supported events.
function FS:RegisterClientEvent(frame,event)
    local reason
    if event=="COMBAT_LOG_EVENT_UNFILTERED" and C_DamageMeter and C_DamageMeter.GetCombatSessionFromType then
        reason="Restricted on clients with native damage meter"
    elseif C_EventUtils and type(C_EventUtils.IsEventValid)=="function" then
        local ok,valid=pcall(C_EventUtils.IsEventValid,event)
        if ok and not valid then reason="Not exposed by this client" end
    end
    if not reason then
        local ok,message=pcall(frame.RegisterEvent,frame,event)
        if ok and message~=false then
            self.client.unsupportedEvents[event]=nil
            local events=self.client.frameEvents[frame] or {}; self.client.frameEvents[frame]=events; events[event]=true
            return true
        end
        reason=ok and "Registration declined by client" or self:ErrorText(message)
    end
    self.client.unsupportedEvents[event]=reason
    return false
end

-- Used by frames whose subscriptions change with profile rules.
function FS:SetClientEventEnabled(frame,event,enabled)
    local registered=self.client.frameEvents[frame]
    if enabled then
        if not (registered and registered[event]) then self:RegisterClientEvent(frame,event) end
    elseif registered and registered[event] then
        frame:UnregisterEvent(event)
        registered[event]=nil
    end
end

-- Addon code is not always allowed to reload the interface directly. This asks through a
-- Blizzard confirmation, so the reload happens after the player clicks Reload.
-- Do not reassign the Blizzard-owned registry global. On WoW Forever that can
-- taint later-loaded Blizzard UI modules which register Escape handlers.
local staticPopupDialogs=_G.StaticPopupDialogs
if type(staticPopupDialogs)=="table" then
    staticPopupDialogs["FOREVERSUITE_RELOAD"]={
        text="ForeverSuite needs to reload the interface to finish. Reload now?",
        button1=YES, button2=NO, timeout=0, whileDead=true, hideOnEscape=true, preferredIndex=3,
        OnAccept=function() ReloadUI() end,
    }
end
-- The confirmation exists in the game client. Where it does not (test harness), reload directly.
function FS:RequestReload()
    local dialogs=_G.StaticPopupDialogs
    if type(_G.StaticPopup_Show)=="function" and type(dialogs)=="table" and dialogs["FOREVERSUITE_RELOAD"] then
        _G.StaticPopup_Show("FOREVERSUITE_RELOAD")
    else ReloadUI() end
end

-- Prints a short report for support: version, client, enabled modules and recent errors.
-- Copy the lines from the chat window and send them to the support channel.
-- Inspect only loaded integrations on demand. A shared window is a reason
-- to offer a handoff, not evidence that either addon has failed.
function FS:AddonNotes(lines)
    local c=self.Compatibility
    if not self.db or not c then return end
    local function add(s) lines[#lines+1]=s end
    for _,r in ipairs(c.conflicts or {}) do
        if r.group.exclusive and (r.pending or r.blocked or r.reload) then
            add(r.group.title.." | "..(c:ModuleConflictStatus(r.group.modules[1]) or "Review with /fs conflicts."))
        elseif r.key=="fishing" and r.pending then
            add("Forever Fishing handles catches. Choose a provider with /fs conflicts.")
        elseif r.group.feature and (r.pending or r.paused) then
            add(r.group.title.." | "..r.names..(r.paused and " (FS2 paused)" or " | Review with /fs conflicts."))
        elseif r.group.option and r.pending and (#r.loaded>1 or r.loaded[1]~=r.group.addons[1]) then
            add(r.group.title.." | "..r.other.." is available via /fs conflicts.")
        end
    end
    if c.loadedPlates or c.plateReload then add("Nameplates | "..c:NameplateStatus()) end
    if self.GamePanels:Enabled("Auction") and c:Loaded("Auctionator") and c:Enabled("Auctionator") then
        add("Auctionator | To see its tabs, turn off 'Use FS2 auction window' in Auction House.")
    end
    if self.GamePanels:UsesCustomRecipes() and c:Loaded("CraftJournal") and c:Enabled("CraftJournal") then
        add("Craft Journal | To see its controls, turn off 'Use FS2 crafting window' in Professions.")
    end
    if self:IsModuleEnabled("Map") then
        if self.Layout:IsExternallyManaged("WorldMapFrame") and c:Enabled("OpenMap") then
            add(c.fsWorldMap and "FS2 opens the map shortcut. OpenMap manages the WoW map." or "OpenMap manages the world map. Change the shortcut with /fs conflicts.")
        end
        for _,entry in ipairs(c:Candidates("waypoints")) do
            local p=entry.provider
            if self.db.map.navigation and p and entry.active and c:Ready(p) and self.Tools:Call(p.enabled) then
                add(p.label.." and FS2 navigation are both on. Choose one arrow with /fs waypoints.")
            end
        end
    end
end
-- A plugin or a failed migration can put arbitrary player data in an error.
-- Leave full messages in /fs errors. Only share the category and public context.
local function reportError(entry)
    if type(entry)~="string" or (issecretvalue and issecretvalue(entry)) then return "Restricted error" end
    local action=entry:match("^(ADDON_ACTION_BLOCKED) | ") or entry:match("^(ADDON_ACTION_FORBIDDEN) | ")
    if action then
        -- Only export structured addon/API identifiers. Arguments and arbitrary
        -- text stay in the local error viewer.
        local addon,api,combat=entry:match("^[%u_]+ | ([%w_.%-]+) | ([%w_.:]+) | combat=(%a+)$")
        if addon and (combat=="true" or combat=="false" or combat=="nil") then
            return (action.." | "..addon.." | "..api.." | combat="..combat):sub(1,200)
        end
        return action.." | See /fs errors locally."
    end
    local category=entry:match("^(INIT_ERROR | [%w_ %-]+) | ")
        or entry:match("^(PLUGIN_ERROR) | ") or entry:match("^([%w ]+ upgrade to version %d+) ")
    return (category or "Runtime error").." | See /fs errors locally."
end
function FS:DiagnosticLines()
    local lines={"ForeverSuite diagnostics"}
    local function add(text) lines[#lines+1]=text end
    add("Version "..tostring(self.version).." | Settings "..tostring(self.db and self.db.schemaVersion).." | Language "..tostring(self.db and self.db.language))
    local client=self:RefreshClient()
    add("Client "..tostring(client.version or "unknown").." | Build "..tostring(client.build or "unknown").." | Interface "..tostring(client.interface or "unknown"))
    local enabled,disabled={},{}
    for name in self:EachModule() do if self:IsModuleEnabled(name) then enabled[#enabled+1]=name else disabled[#disabled+1]=name end end
    add("Enabled modules: "..(#enabled>0 and table.concat(enabled,", ") or "none"))
    if #disabled>0 then add("Disabled modules: "..table.concat(disabled,", ")) end
    self:AddonNotes(lines)
    if self.migrationFailure then add("Upgrade failed: "..tostring(self.migrationFailure.label).." version "..tostring(self.migrationFailure.version)) end
    local errors=self.runtimeErrors or {}
    if #errors==0 then add("Recent errors: none") else
        add("Recent errors: "..#errors)
        for i=math.max(1,#errors-4),#errors do add("  "..reportError(errors[i])) end
    end
    return lines
end
-- Shows the report in a window with the text selected, so it can be copied with Ctrl+C.
function FS:ShowDiagnostics()
    local H=FS.HUD
    local lines=self:DiagnosticLines()
    local f=self.diagWindow
    if not f then
        f=CreateFrame("Frame","ForeverSuiteDiagnostics",UIParent,"BackdropTemplate")
        FS.Eclipse:Surface(f,"window")
        f:SetSize(640,436); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
        f:EnableMouse(true); f:SetClampedToScreen(true)
        local icon=FS.Eclipse:Icon(f,"Activity",23); icon:SetPoint("TOPLEFT",22,-19)
        f.title=H:Label(f,"Diagnostics",56,-20,516)
        f.title.fsFace=FS.boldFont; FS:ApplyFont(f.title,18)
        f.close=FS.Eclipse:Close(f)
        f.hint=H:Label(f,"Select the text with Ctrl+A and copy it with Ctrl+C.",22,-58,596)
        f.hint:SetTextColor(.69,.7,.8)
        local panel=CreateFrame("Frame",nil,f,"BackdropTemplate")
        panel:SetPoint("TOPLEFT",22,-89); panel:SetSize(596,325); panel:SetClipsChildren(true)
        f.scroll=FS.Tools:ScrollFrame(panel); f.scroll:SetSize(568,309); f.scroll:SetPoint("TOPLEFT",8,-8)
        f.scroll:SetClipsChildren(true)
        f.box=CreateFrame("EditBox",nil,f.scroll)
        f.box:SetMultiLine(true); f.box:SetAutoFocus(false)
        FS:ApplyFont(f.box,13); f.box:SetWidth(562); f.box:SetHeight(309)
        f.scroll:SetScrollChild(f.box)
        f.box:SetScript("OnEscapePressed",function() f:Hide() end)
        UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteDiagnostics"
        self.diagWindow=f
    end
    f.box:SetText(table.concat(lines,"\n"))
    f.box:SetHeight(math.max(309,H:TextHeight(f.box,562,math.max(1,#lines)*16)))
    f:SetScale(math.min(1,(UIParent:GetWidth()-32)/640,(UIParent:GetHeight()-32)/436))
    f.box:HighlightText(); FS.Tools:SyncTextScroll(f.scroll,0,f.box)
    if not InCombatLockdown() then f.box:SetFocus() end
    f:Show()
    self:Print("Diagnostics window opened. Copy the text from there.")
end
function FS:ClientStatusLines()
    local client=self:RefreshClient()
    local lines={
        "v"..self.version.." | Client "..tostring(client.version or "unknown").." | Build "..tostring(client.build or "unknown").." | Interface "..tostring(client.interface or "unknown"),
        client.isForever and "WoW Forever detected." or "This release targets WoW Forever, Interface 16001.",
    }
    local names={}; for event in pairs(client.unsupportedEvents) do names[#names+1]=event end; table.sort(names)
    lines[#lines+1]=#names==0 and "All requested client events registered." or "Unavailable client events: "..table.concat(names,", ")
    local missing={}; for _,entry in ipairs(self:ClientCapabilities()) do if not entry.available then missing[#missing+1]=entry.label end end
    if #missing>0 then lines[#lines+1]='Unavailable client APIs: '..table.concat(missing,', ') end
    self:AddonNotes(lines)
    return lines
end
function FS:PrintClientStatus()
    for _,line in ipairs(self:ClientStatusLines()) do self:Print(line) end
end
function FS:SupportReport()
    local lines=self:ClientStatusLines()
    local names={}
    for name in pairs(self.modules) do names[#names+1]=name end
    table.sort(names)
    lines[#lines+1]=""
    lines[#lines+1]="Modules"
    for _,name in ipairs(names) do
        lines[#lines+1]=name..": "..(self:IsModuleEnabled(name) and "Enabled" or "Disabled")
    end
    lines[#lines+1]=""
    lines[#lines+1]="Navigation and nameplate providers enabled"
    if self.db and self.Compatibility then
        for _,category in ipairs({"waypoints","nameplates"}) do
            local active={}
            for _,provider in ipairs(self.Compatibility:Candidates(category)) do
                if provider.active then active[#active+1]=provider.label end
            end
            lines[#lines+1]=category..": "..(#active>0 and table.concat(active,", ") or "None")
        end
    else
        lines[#lines+1]="unavailable before initialization"
    end
    local errors=self.runtimeErrors or {}
    lines[#lines+1]=""
    lines[#lines+1]="Recent errors and blocked addon actions"
    if #errors==0 then lines[#lines+1]="None recorded this session." end
    for _,entry in ipairs(errors) do lines[#lines+1]=reportError(entry) end
    return table.concat(lines,"\n")
end
function FS:ClientCapabilities()
    local function fn(value) return type(value)=='function' end
    return {
        {label='Inventory',available=C_Container and fn(C_Container.GetContainerItemInfo)},
        {label='Item information',available=C_Item and fn(C_Item.GetItemInfo)},
        {label='Map position',available=C_Map and fn(C_Map.GetPlayerMapPosition)},
        {label='Nameplates',available=C_NamePlate and fn(C_NamePlate.GetNamePlateForUnit)},
        {label='Recipes',available=(C_TradeSkillUI and (fn(C_TradeSkillUI.GetAllRecipeIDs) or fn(C_TradeSkillUI.GetFilteredRecipeIDs))) or fn(GetNumTradeSkills)},
        {label='Chat filters',available=(ChatFrameUtil and fn(ChatFrameUtil.AddMessageEventFilter) and fn(ChatFrameUtil.RemoveMessageEventFilter)) or (fn(ChatFrame_AddMessageEventFilter) and fn(ChatFrame_RemoveMessageEventFilter))},
        {label='Audio alerts',available=fn(PlaySound)},
        {label='Buyback',available=fn(BuybackItem) and fn(GetNumBuybackItems)},
    }
end
