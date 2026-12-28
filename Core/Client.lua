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
        if ok then
            self.client.unsupportedEvents[event]=nil
            local events=self.client.frameEvents[frame] or {}; self.client.frameEvents[frame]=events; events[event]=true
            return true
        end
        reason=tostring(message)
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
-- Builds the support report as plain lines.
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
    if self.migrationFailure then add("Upgrade failed: "..tostring(self.migrationFailure.label).." version "..tostring(self.migrationFailure.version)) end
    local errors=self.runtimeErrors or {}
    if #errors==0 then add("Recent errors: none") else
        add("Recent errors: "..#errors)
        for i=math.max(1,#errors-4),#errors do add("  "..tostring(errors[i]):sub(1,200)) end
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
        H:Skin(f); f:SetSize(560,360); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG")
        f:EnableMouse(true); f:SetClampedToScreen(true)
        f.title=H:Label(f,"Diagnostics: click the text, press Ctrl+A then Ctrl+C",16,-14,520)
        f.box=CreateFrame("EditBox",nil,f); f.box:SetMultiLine(true); f.box:SetAutoFocus(false)
        f.box:SetFontObject(GameFontHighlightSmall); f.box:SetWidth(520); f.box:SetPoint("TOPLEFT",16,-44)
        f.box:SetScript("OnEscapePressed",function() f:Hide() end)
        f.close=H:Button(f,"Close",16,-322,120,function() f:Hide() end)
        UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteDiagnostics"
        self.diagWindow=f
    end
    f.box:SetText(table.concat(lines,"\n")); f.box:HighlightText()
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
    if C_AddOns and type(C_AddOns.IsAddOnLoaded)=="function" then
        for _,entry in ipairs({{"Baganator","Bags"},{"Chattynator","Chat"},{"Platynator","Nameplates"}}) do
            local ok,loaded=pcall(C_AddOns.IsAddOnLoaded,entry[1])
            if ok and loaded and self.db and self:IsModuleEnabled(entry[2]) then
                lines[#lines+1]=entry[1].." and ForeverSuite "..entry[2].." both manage the same UI. Choose one in the addon list or Control Center."
            end
        end
    end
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
    lines[#lines+1]="Recent blocked or forbidden addon actions"
    if #errors==0 then lines[#lines+1]="None recorded this session." end
    for _,entry in ipairs(errors) do lines[#lines+1]=entry end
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
