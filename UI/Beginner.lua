local _, FS = ...
local B = {}
FS.Beginner = B
local H = FS.HUD

-- Account preferences belong to onboarding, outside profile snapshots.
FS.defaults.setup.tourDismissed = false
FS.defaults.setup.tourCompleted = false

B.help = {
    Bags = FS.L.M_BEGINNER_FIND_ITEMS_ORGANIZE_YOUR_BAGS_AND,
    Vendor = FS.L.M_BEGINNER_CHOOSE_HOW_TO_SELL_JUNK_AND,
    Gear = FS.L.M_BEGINNER_SEE_DAMAGED_EQUIPMENT_AND_GET_A,
    UnitFrames = FS.L.M_BEGINNER_SEE_YOUR_HEALTH_AND_POWER_YOUR,
    ActionBars = FS.L.M_BEGINNER_CHOOSE_HOW_YOUR_ACTION_BUTTONS_LOOK,
    Nameplates = FS.L.M_BEGINNER_CUSTOMIZE_HEALTH_BARS_HOSTILE_NPCS_ARE,
    Character = FS.L.M_BEGINNER_VIEW_EQUIPMENT_CHARACTER_STATS_YOUR_PET,
    Map = FS.L.M_BEGINNER_FIND_YOUR_WAY_WITH_A_QUEST,
    Quests = FS.L.M_BEGINNER_FOLLOW_QUEST_OBJECTIVES_AND_SUGGEST_A,
    Loot = FS.L.M_BEGINNER_LOOT_FASTER_AND_KEEP_TRACK_OF,
    LootFeed = FS.L.M_BEGINNER_SEE_ITEMS_MONEY_CURRENCY_REPUTATION_AND,
    Buffs = FS.L.M_BEGINNER_SEE_ACTIVE_BUFFS_AND_REMINDERS_FOR,
    Cooldowns = FS.L.M_BEGINNER_TRACK_WHEN_IMPORTANT_ABILITIES_ARE_READY,
    Combat = FS.L.M_BEGINNER_REVIEW_GROUP_DAMAGE_HEALING_AND_RECENT,
    Professions = FS.L.M_BEGINNER_FIND_RECIPES_AND_SEE_WHICH_MATERIALS,
    AuctionHouse = FS.L.M_BEGINNER_SCAN_AT_AN_AUCTIONEER_SEE_CACHED,
    Chat = FS.L.M_BEGINNER_MAKE_MESSAGES_EASIER_TO_READ_AND,
    Social = FS.L.M_BEGINNER_FIND_FRIENDS_AND_MANAGE_YOUR_CONTACTS,
    Guild = FS.L.M_BEGINNER_FIND_GUILD_MEMBERS_PLAN_EVENTS_TRACK,
    QoL = FS.L.M_BEGINNER_TRACK_LEVELING_PROGRESS_AND_CHOOSE_EVERYDAY,
    Bank = FS.L.M_BEGINNER_SEARCH_AND_ORGANIZE_ITEMS_WHILE_YOUR,
    Bindings = FS.L.M_BEGINNER_ASSIGN_KEYBOARD_SHORTCUTS_TO_ACTION_AND,
    Mail = FS.L.M_BEGINNER_COLLECT_MAIL_ATTACHMENTS_AND_MONEY_WITH,
    MinimapButtons = FS.L.M_BEGINNER_KEEP_SUPPORTED_MINIMAP_ADDON_BUTTONS_TOGETHER,
    GearAdvisor = FS.L.M_BEGINNER_SEE_WHICH_GEAR_IS_BETTER_FOR,
    TalentAdvisor = FS.L.M_BEGINNER_CHOOSE_A_TALENT_PLAN_SEE_YOUR,
}

B.aliases = {
    Bags = FS.L.M_BEGINNER_BAGS_INVENTORY_ITEMS_MOVE_BAGS_REPOSITION,
    Map = FS.L.M_BEGINNER_ARROW_WAYPOINT_NAVIGATION_RESTORE_MISSING_ROUTE,
    UnitFrames = FS.L.M_BEGINNER_HEALTH_BAR_PLAYER_TARGET_PET_FEED,
    Chat = FS.L.M_BEGINNER_CHAT_MESSAGES_CHAT_WINDOW_READABLE_TEXT,
    ActionBars = FS.L.M_BEGINNER_BUTTONS_SPELLS_ACTION_BARS_ABILITIES,
    GearAdvisor = FS.L.M_BEGINNER_UPGRADE_EQUIPMENT_ADVICE_BETTER_WEAPON_ARMOR,
    TalentAdvisor = FS.L.M_BEGINNER_TALENTS_TALENT_BUILD_POINTS_LEVELING_SPEC,
    Mail = FS.L.M_BEGINNER_MAIL_POST_LETTERS_ATTACHMENTS_COLLECT_MONEY,
    MinimapButtons = FS.L.M_BEGINNER_MINIMAP_ADDON_BUTTONS_COLLECT_TRAY,
    Bindings = FS.L.M_BEGINNER_KEYS_KEYBOARD_SHORTCUTS_HOTKEYS,
}

local explicit = {
    Bags = {"showNewLoot", "showCooldowns", "showEmpty", "openAtMerchant"},
    Vendor = {"includeGray", "autoRepair", "report", "protectRare"},
    Gear = {"showButton", "warn", "warningPercent"},
    UnitFrames = {"showPet", "showFocus", "showParty", "showRaid"},
    ActionBars = {"mouseover", "fade", "menu"},
    Nameplates = {"enemies", "friendlyPlayers", "friendlyNPCs", "neutralColor"},
    Map = {"navigation", "minimapStyle", "coordinates", "autoQuest"},
    GearAdvisor = {"preset", "role", "tooltips", "minimum"},
    TalentAdvisor = {"goal", "library", "includeLayout"},
    LootFeed = {"items", "hideChat", "duration", "visible"},
}

function B:Title(name)
    local card = FS.window and FS.window.cards[name]
    return card and card.heading:GetText() or FS.modules[name].title or name
end

function B:Allowed()
    return FS.modules.Profiles:Allowed()
end

function B:Window(key, title)
    local f = self[key]
    if not f then
        f = CreateFrame("Frame", "ForeverSuiteBeginner" .. key, UIParent, "BackdropTemplate")
        self[key] = f
        f.fsBeginnerKey = key
        H:Skin(f)
        f:SetSize(892, 520)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f.title = H:Label(f, title, 24, -18, 844)
        f.description = H:Label(f, "", 24, -56, 844)
        f.back = H:Button(f, FS.L.M_BEGINNER_BACK_TO_CONTROL_CENTER, 24, -460, 344, function()
            FS:ClearEmbedded(true)
        end)
        f.rows = {}
        UISpecialFrames[#UISpecialFrames + 1] = f:GetName()
        f:Hide()
    end
    f.title:SetText(title)
    return f
end

local sectionByKey = {
    moduleWindow = "modules", moduleReset = "modules", directoryWindow = "modules",
    searchWindow = "settings", recoveryWindow = "settings", petHelp = "settings",
    characterOverview = "tools", toolSettings = "tools",
}

function B:Present(f, entries, description)
    if not self:Allowed() then return false end
    local section = sectionByKey[f.fsBeginnerKey] or (FS.window and FS.window.workspacePage) or "modules"
    f.fsFontModule=f.owner or "Core"
    FS:FontTree(f)
    f:SetWidth(892)
    f.description:SetText(description)
    local y = 18 + H:TextHeight(f.title, 844, 2) + 14
    f.description:ClearAllPoints()
    f.description:SetPoint("TOPLEFT", 24, -y)
    y = y + H:TextHeight(f.description, 844, 6) + 18
    if f.search then
        f.search:SetWidth(844)
        f.search:ClearAllPoints(); f.search:SetPoint("TOPLEFT",24,-y)
        local _,size=f.search:GetFont(); f.search:SetHeight(math.max(30,(size or 14)+12))
        y=y+f.search:GetHeight()+14
    end
    for index, entry in ipairs(entries) do
        if not f.rows[index] then
            f.rows[index] = H:Button(f, "", 24, 0, 844, function() end)
        end
        local row = f.rows[index]
        row:SetWidth(844)
        row:SetText(entry.text)
        FS.Widgets:ClickOnce(row, function() FS:SettingAction(entry.run) end)
        row:SetEnabled(entry.enabled ~= false)
        H:SetHelp(row,entry.help)
        row:ClearAllPoints()
        row:SetPoint("TOPLEFT", 24, -y)
        row:Show()
        local color = FS.moduleCardColors[f.owner] or {.12, .72, .86}
        FS.Themes:Paint(row,"SetBackdropBorderColor",color[1],color[2],color[3],1,.6)
        y = y + H:FitButton(row, 3, 34) + 10
    end
    for index = #entries + 1, #f.rows do f.rows[index]:Hide() end
    f.back:ClearAllPoints()
    f.back:SetPoint("TOPLEFT", 24, -y - 10)
    f:SetHeight(y + H:FitButton(f.back, 2) + 32)
    FS.settingsScreen=f
    GameTooltip:Hide()
    FS:ShowEmbedded(f, section)
    return true
end

function B:Options(name)
    local available, byKey = {}, {}
    for _, row in ipairs(FS.Extensions:SettingsIndex()) do
        if row.owner == name and row.key ~= "" and row.key ~= "enabled" then
            local value = row.ref[row.key]
            if type(value) == "boolean" or row.option.values or row.option.min then
                available[#available + 1] = row
                byKey[row.key] = row
            end
        end
    end
    local result, added = {}, {}
    for _, key in ipairs(explicit[name] or {}) do
        if byKey[key] then result[#result + 1] = byKey[key]; added[key] = true end
    end
    for _, row in ipairs(available) do
        if #result >= 4 then break end
        if not added[row.key] then result[#result + 1] = row; added[row.key] = true end
    end
    return result
end

function B:ChangeOption(row)
    if not self:Allowed() then return false end
    local option, current = row.option, row.ref[row.key]
    if option.values then
        local index = 1
        for i, value in ipairs(option.values) do
            if current == value then index = i % #option.values + 1; break end
        end
        row.ref[row.key] = option.values[index]
    elseif option.min then
        local value = current + (option.step or 1)
        row.ref[row.key] = value > option.max and option.min or value
    else row.ref[row.key] = not current end
    local module = FS.modules[row.owner]
    if module.SettingsChanged then module:SettingsChanged()
    elseif row.owner == "Bags" then module:NormalizeSettings(); module:Refresh() end
    FS.modules.Profiles:PersistCurrent()
    FS:RefreshConfig()
    return true
end

function B:ShowModule(name)
    if not FS.modules[name] or not self:Allowed() then return false end
    FS:CreateConfigWindow()
    local f = self:Window("moduleWindow", self:Title(name) .. FS.L.M_BEGINNER_SETTINGS)
    f.owner = name
    local enabled = FS:IsModuleEnabled(name)
    local entries = {{text = FS.L.M_BEGINNER_MODULE .. (enabled and "enabled" or "disabled"), run = function()
        if not self:Allowed() then return end
        FS:SetModuleEnabled(name, not FS:IsModuleEnabled(name))
        FS.modules.Profiles:PersistCurrent()
        self:ShowModule(name)
    end}}
    for _, row in ipairs(self:Options(name)) do
        local value = row.ref[row.key]
        if type(value) == "boolean" then value = value and FS.L.WORD_ON or FS.L.WORD_OFF end
        entries[#entries + 1] = {text = row.label .. ": " .. tostring(value), help=self:OptionHelp(name,row.key,row.option), run = function()
            if self:ChangeOption(row) then self:ShowModule(name) end
        end}
    end
    entries[#entries + 1] = {text = FS.L.M_BEGINNER_MORE_OPTIONS, run = function() FS:ConfigureModule(name) end}
    entries[#entries + 1] = {text = FS.L.M_BEGINNER_TEXT_AND_FONTS_FOR_THIS_MODULE, run = function()
        FS.Typography.scope = name
        FS.Typography:Show()
    end}
    local module=FS.modules[name]
    if module.ShowWindow then
        entries[#entries + 1] = {text = FS.L.M_BEGINNER_OPEN .. self:Title(name), enabled = enabled, run = function() module:ShowWindow() end}
    end
    if name == "ActionBars" then
        entries[#entries + 1] = {text = FS.L.M_BEGINNER_MOVE_GAME_ACTION_BARS, run = function() FS.modules.ActionBars:OpenNativeLayout() end}
    elseif name == "Map" or name == "Nameplates" then
        entries[#entries + 1] = {text = FS.L.M_BEGINNER_CHOOSE_WHICH_ADDON_MANAGES_THIS, run = function()
            FS.Compatibility:Show(name == "Map" and "waypoints" or "nameplates")
        end}
    end
    if self:CanResetModule(name) then
        entries[#entries+1]={text=FS.L.M_BEGINNER_RESET..self:Title(name),run=function() self:ConfirmModuleReset(name) end}
    end
    local status = enabled and FS.L.M_BEGINNER_CHANGES_ARE_SAVED_AUTOMATICALLY or FS.L.M_BEGINNER_ENABLE_THIS_MODULE_TO_SEE_ITS
    if name == "Nameplates" then status = status .. FS.L.M_BEGINNER_SWITCHING_TO_ANOTHER_NAMEPLATE_ADDON_REQUIRES end
    return self:Present(f, entries, (self.help[name] or self:Title(name)) .. "\n" .. status)
end

function B:SearchText(name)
    return (self.help[name] or "") .. " " .. (self.aliases[name] or "")
end

B.tasks = {
    {text = FS.L.M_BEGINNER_MAKE_TEXT_LARGER_CHANGE_FONTS, words = FS.L.M_BEGINNER_FONT_FONTS_TEXT_SIZE_BIGGER_LARGER, run = function() FS.Typography.scope="All modules"; FS.Typography:Show() end},
    {text = FS.L.M_BEGINNER_BRING_THE_QUEST_ARROW_BACK, words = FS.L.M_BEGINNER_ARROW_MISSING_LOST_WAYPOINT_RESTORE, run = function() B:RestoreWaypoint() end},
    {text = FS.L.M_BEGINNER_MOVE_BAGS_CHAT_OR_ANOTHER_FRAME, words = FS.L.M_BEGINNER_BAGS_MOVE_CHAT_REPOSITION_POSITION, run = function() FS.Layout:Start() end},
    {text = FS.L.M_BEGINNER_PET_FEEDING_AND_HAPPINESS, words = FS.L.M_BEGINNER_PET_FEED_FEEDING_HAPPY_HAPPINESS, run = function() B:ShowPetHelp() end},
    {text = FS.L.M_BEGINNER_REPAIR_MY_INTERFACE_LAYOUT, words = FS.L.M_BEGINNER_HELP_REPAIR_RECOVERY_INTERFACE_LAYOUT_MISPLACED, run = function() B:ShowRecovery() end},
    {text = FS.L.M_BEGINNER_CHOOSE_WAYPOINT_OR_NAMEPLATE_ADDONS, words = FS.L.M_BEGINNER_RESTEDXP_ZYGOR_PLATER_PLATYNATOR_ADDONS_COMPATIBIL, run = function() FS.Compatibility:Show() end},
}

function B:Matches(text, query)
    text = text:lower()
    for token in query:lower():gmatch("%S+") do
        if not text:find(token, 1, true) then return false end
    end
    return true
end

function B:Find(query)
    local results = {}
    for _, task in ipairs(self.tasks) do
        if self:Matches(task.text .. " " .. task.words, query) then results[#results + 1] = task end
    end
    for _, row in ipairs(FS.Extensions:SettingsIndex()) do
        if self:Matches(row.text, query) then
            local result = {text = row.text, row = row}
            result.run = function()
                if row.owner == "Typography" then FS.Typography.scope="All modules"; FS.Typography:Show()
                elseif row.owner == "Workbench" then FS.modules.Workbench:Choose("Maintenance")
                else
                    FS:ConfigureModule(row.owner)
                    local panel = FS.modules[row.owner].settings
                    if row.owner == "Bags" or row.owner == "Vendor" then panel = FS.window.settings end
                    if panel and row.key ~= "" and FS.modules[row.owner].options then
                        for index, option in ipairs(FS.modules[row.owner].options) do
                            if option.key == row.key and panel.optionPages then panel.optionsPage = math.floor((index - 1) / 12) + 1 end
                        end
                        FS.modules[row.owner]:RefreshSettings()
                        FS:BindSettings(panel, row.owner)
                    end
                end
            end
            results[#results + 1] = result
        end
    end
    return results
end

function B:Search(query, page)
    if not self:Allowed() then return false end
    query = type(query) == "string" and query:match("^%s*(.-)%s*$") or ""
    local f = self:Window("searchWindow", FS.L.M_BEGINNER_FIND_AN_OPTION)
    if not f.search then
        f.search=FS.Tools:Edit(f,24,0,712)
        f.search:SetMaxLetters(80)
        if f.search.SetInstructionText then f.search:SetInstructionText(FS.L.M_BEGINNER_SEARCH_SETTINGS) end
        f.search:SetScript("OnTextChanged",function(input,user)
            if user then self:Search(input:GetText()) end
        end)
    end
    if not f.search:HasFocus() and f.search:GetText()~=query then f.search:SetText(query) end
    local results = self:Find(query)
    local pages = math.max(1, math.ceil(#results / 7))
    page = math.max(1, math.min(pages, page or 1))
    local entries = {}
    for index = (page - 1) * 7 + 1, math.min(page * 7, #results) do entries[#entries + 1] = results[index] end
    if pages > 1 then
        entries[#entries + 1] = {text = FS.L.M_BEGINNER_PREVIOUS_RESULTS, enabled = page > 1, run = function() self:Search(query, page - 1) end}
        entries[#entries + 1] = {text = FS.L.M_BEGINNER_NEXT_RESULTS, enabled = page < pages, run = function() self:Search(query, page + 1) end}
    end
    return self:Present(f, entries, #results .. FS.L.M_BEGINNER_RESULTS_FOR .. query .. FS.L.M_BEGINNER_PAGE .. page .. " / " .. pages .. ".\n" ..
        (#results == 0 and FS.L.M_BEGINNER_TRY_TEXT_SIZE_RESTORE_WAYPOINT_FEED or FS.L.M_BEGINNER_CHOOSE_A_RESULT_TO_OPEN_THE))
end

function B:RestoreWaypoint()
    if not self:Allowed() then return false end
    local selected=FS.Compatibility:Data().waypoints
    if selected and selected~="ForeverSuite" then FS.Compatibility:Show("waypoints"); return false end
    FS.db.map.navigation = true
    FS:SetModuleEnabled("Map", true)
    local map = FS.modules.Map
    map.suppressedQuest=nil
    map.noNext=nil
    map.finishedQuest=nil
    map.explicitNavigation=true
    map:UpdateNavigation()
    FS.modules.Profiles:PersistCurrent()
    FS:Print(FS.L.M_BEGINNER_NAVIGATION_ENABLED_SELECT_A_TRACKED_QUEST)
    FS:ConfigureModule("Map")
    return true
end

function B:ShowPetHelp()
    local f = self:Window("petHelp", FS.L.M_BEGINNER_PET_FEEDING_AND_HAPPINESS)
    self:Present(f, {{text = FS.L.M_BEGINNER_PET_FRAME_SETTINGS, run = function() self:ShowModule("UnitFrames") end}},
        FS.L.M_BEGINNER_SELECT_FEED_PET_THEN_CLICK_SUITABLE)
end

function B:Recover(action)
    if not self:Allowed() then return false end
    local layout = FS.Layout
    if layout.active then layout:Stop() end
    if action == "visible" then
        layout:Collect()
        for id in pairs(FS.db.layout.frames) do layout:ConstrainSaved(id) end
        layout:ApplyAll()
    elseif action == "undo" then
        if not FS.Extensions:Undo() then return false end
    else return false end
    FS.modules.Profiles:PersistCurrent()
    FS:Print(FS.L.M_BEGINNER_LAYOUT_SAVED_TO_PROFILE .. FS.db.profiles.current .. ".")
    FS:ShowConfig()
    return true
end

function B:ShowRecovery()
    local f = self:Window("recoveryWindow", FS.L.M_BEGINNER_HELP_WITH_MY_INTERFACE)
    return self:Present(f, {
        {text = FS.L.M_BEGINNER_BRING_SAVED_FRAMES_BACK_ON_SCREEN, run = function() self:Recover("visible") end},
        {text = FS.L.M_BEGINNER_PREVIEW_THE_RECOMMENDED_LAYOUT, run = function()
            if FS.Installer:Show() then
                FS.Installer.draft.layout="Layout 1"
                FS.Installer.step=5
                FS.Installer:Refresh()
            end
        end},
        {text = FS.L.M_BEGINNER_UNDO_THE_LAST_ADDON_SETTINGS_CHANGE, run = function() self:Recover("undo") end},
        {text = FS.L.M_BEGINNER_MOVE_OR_RESTORE_ONE_FRAME, run = function() FS.Layout:Start() end},
    }, FS.L.M_BEGINNER_CHOOSE_A_REPAIR_PREVIEW_THE_RECOMMENDED)
end

function B:ShowWelcome()
    if not self:Allowed() then return false end
    local f=self.welcomeWindow
    if not f then
        f=CreateFrame("Frame","ForeverSuiteWelcome",UIParent,"BackdropTemplate")
        self.welcomeWindow=f
        H:Skin(f); f:SetWidth(620); f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
        local logo=f:CreateTexture(nil,"ARTWORK")
        logo:SetTexture(FS.logo); logo:SetSize(230,60); logo:SetPoint("TOPLEFT",20,-12)
        f.heading=H:Label(f,FS.L.M_BEGINNER_WELCOME_TO_FOREVERSUITE,24,-84,572)
        f.description=H:Label(f,FS.L.M_BEGINNER_TAKE_A_SHORT_TOUR_OF_THE,24,0,572)
        f.start=H:Button(f,FS.L.M_BEGINNER_START_FOREVERSUITE_TOUR,24,0,276,function()
            if self:ShowTour(1) then self.firstRunTour=true end
        end)
        f.skip=H:Button(f,FS.L.M_BEGINNER_SKIP_FOREVERSUITE_TOUR,320,0,276,function()
            if self:Allowed() and FS.Installer:Show() then FS.db.setup.tourDismissed=true end
        end)
    end
    FS:FontTree(f)
    local y=84+H:TextHeight(f.heading,572,2)+12
    f.description:ClearAllPoints(); f.description:SetPoint("TOPLEFT",24,-y)
    y=y+H:TextHeight(f.description,572,3)+18
    local buttonHeight=0
    for i,b in ipairs({f.start,f.skip}) do
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",i==1 and 24 or 320,-y)
        buttonHeight=math.max(buttonHeight,H:FitButton(b,2,36))
    end
    f:SetHeight(y+buttonHeight+24)
    f:SetScale(math.min(1,(UIParent:GetWidth()-32)/620,(UIParent:GetHeight()-32)/f:GetHeight()))
    FS:CloseOtherWindows(f); f:Show()
    return true
end

local tour = {
    {title = FS.L.M_BEGINNER_1_4_FIND_TOOLS, text = FS.L.M_BEGINNER_ALL_TOOLS_ARE_LISTED_TOGETHER_WITH, section = "tools", target = "moduleSearch"},
    {title = FS.L.M_BEGINNER_2_4_SETTINGS, text = FS.L.M_BEGINNER_SETTINGS_HAS_ITS_OWN_SCROLLABLE_SECTION, section = "settings", nav = "settings"},
    {title = FS.L.M_BEGINNER_3_4_MODULES, text = FS.L.M_BEGINNER_BROWSE_ALL_FEATURE_CARDS_IN_THIS, section = "modules", nav = "modules"},
    {title = FS.L.M_BEGINNER_4_4_PROFILES_AND_SHORTCUTS, text = FS.L.M_BEGINNER_PROFILES_SAVE_AND_SWITCH_NAMED_SETUPS, section = "profiles", nav = "profiles"},
}

function B:ShowTour(index)
    if not self:Allowed() then return false end
    local firstRun=self.firstRunTour
    FS:ShowConfig()
    self.firstRunTour=firstRun
    index = math.max(1, math.min(#tour, index or 1))
    local step=tour[index]
    FS:ShowWorkspacePage(step.section or "tools")
    local f = self.tourWindow
    if not f then
        f = CreateFrame("Frame", "ForeverSuiteQuickTour", UIParent, "BackdropTemplate")
        self.tourWindow = f
        H:Skin(f)
        f:SetSize(620, 230)
        -- Keep the tour above the dashboard and its scroll content.
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f.heading = H:Label(f, "", 20, -18, 580)
        f.text = H:Label(f, "", 20, -54, 580)
        f.skip = H:Button(f, FS.L.M_BEGINNER_SKIP, 20, -150, 170, function() self:EndTour(false) end)
        f.dismiss = H:Button(f, FS.L.M_BEGINNER_DO_NOT_SHOW_AGAIN, 210, -150, 200, function() self:EndTour(true) end)
        f.next = H:Button(f, FS.L.M_BEGINNER_NEXT, 430, -150, 170, function()
            if self.tourStep == #tour then FS.db.setup.tourCompleted = true; self:EndTour(false)
            else self:ShowTour(self.tourStep + 1) end
        end)
        f.highlight=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        f.highlight:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=4})
        f.highlight:SetBackdropBorderColor(1,.82,.23,1)
        f.highlight:EnableMouse(false)
        f.highlight:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(f.highlight:GetFrameLevel()+1)
        f:SetScript("OnHide",function() f.highlight:Hide(); self.firstRunTour=nil end)
        FS.window:HookScript("OnHide",function() f:Hide() end)
        f:Hide()
        UISpecialFrames[#UISpecialFrames + 1] = f:GetName()
    end
    self.tourStep = index
    f.heading:SetText(step.title)
    f.text:SetText(step.text)
    local y = 18 + H:TextHeight(f.heading, 580, 2) + 12
    f.text:ClearAllPoints(); f.text:SetPoint("TOPLEFT", 20, -y)
    y = y + H:TextHeight(f.text, 580, 6) + 16
    local height = 0
    for i, button in ipairs({f.skip, f.dismiss, f.next}) do
        button:ClearAllPoints(); button:SetPoint("TOPLEFT", ({20, 210, 430})[i], -y)
        height = math.max(height, H:FitButton(button, 3))
    end
    f.next:SetText(index == #tour and FS.L.M_BEGINNER_FINISH_TOUR or FS.L.WORD_NEXT)
    f:SetHeight(y + height + 20)
    f:SetScale(math.min(1, (UIParent:GetWidth() - 32) / 620, (UIParent:GetHeight() - 32) / f:GetHeight()))
    f:ClearAllPoints(); f:SetPoint("CENTER")
    local target=step.nav and FS.window.tabs[step.nav] or FS.window[step.target]
    if target then
        f.highlight:ClearAllPoints()
        f.highlight:SetPoint("TOPLEFT",target,"TOPLEFT",-6,6)
        f.highlight:SetPoint("BOTTOMRIGHT",target,"BOTTOMRIGHT",6,-6)
        f.highlight:Show()
        f:ClearAllPoints()
        if step.above then
            f:SetPoint("BOTTOM",target,"TOP",0,18)
        else
            f:SetPoint("TOP",target,"BOTTOM",0,-18)
        end
    end
    f:Show()
    return true
end

function B:EndTour(dismiss)
    local firstRun=self.firstRunTour
    if dismiss or firstRun and not FS.db.setup.tourCompleted then FS.db.setup.tourDismissed = true end
    if self.tourWindow then self.tourWindow:Hide() end
    if firstRun and FS.Installer:NeedsSetup() then FS.Installer:Show() end
end
