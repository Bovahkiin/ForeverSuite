local _, FS = ...
local H = FS.HUD
local W = {}
FS.Workspace = W

-- Each shortcut opens the same live window or Workbench view used elsewhere.
local shortcuts = {
    {"bags", "Bags", FS.L.M_WORKSPACE_OPEN_BAGS},
    {"map", "Map", FS.L.M_WORKSPACE_OPEN_MAP_TOOLS},
    {"gear", "GearAdvisor", FS.L.M_WORKSPACE_OPEN_GEAR_ADVISOR},
    {"talents", "TalentAdvisor", FS.L.M_WORKSPACE_OPEN_TALENT_ADVISOR, FS.L.M_WORKSPACE_CHOOSE_BUILDS_PLAN_YOUR_NEXT_TALENT, function() FS.modules.TalentAdvisor:ShowWindow() end,"Talents"},
    {"mail", "Mail", FS.L.M_WORKSPACE_OPEN_MAIL_TOOLS},
    {"vendor", "Vendor", FS.L.M_WORKSPACE_REVIEW_VENDOR_ITEMS},
    {"quests", "Quests", FS.L.M_WORKSPACE_OPEN_QUEST_LOG},
    {"character", "Character", FS.L.M_WORKSPACE_OPEN_CHARACTER_INFO, FS.L.M_WORKSPACE_VIEW_EQUIPMENT_STATS_REPUTATION_AND_SKILLS,
        function()
            if not CharacterFrame or InCombatLockdown() then return end
            FS:CloseOtherWindows(CharacterFrame)
            if ShowUIPanel then ShowUIPanel(CharacterFrame) else CharacterFrame:Show() end
        end},
    {"overview", nil, FS.L.M_WORKSPACE_CHARACTER_OVERVIEW, FS.L.M_WORKSPACE_SEE_YOUR_LEVEL_GOLD_PROFESSIONS_EQUIPMENT,
        function() FS.Beginner:ShowCharacterOverview() end, "Character"},
    {"journal", nil, FS.L.M_WORKSPACE_DUNGEON_RAID_JOURNAL, FS.L.M_WORKSPACE_BROWSE_DUNGEONS_BOSSES_AND_LOOT_FOR, "Dungeon & Raid Journal", "Guide"},
    {"prep", nil, FS.L.M_WORKSPACE_DUNGEON_PREPARATION, FS.L.M_WORKSPACE_BUILD_A_CHECKLIST_FOR_YOUR_NEXT, "Dungeon preparation", "Guide"},
    {"routes", "Map", FS.L.M_WORKSPACE_ROUTE_LIBRARY, FS.L.M_WORKSPACE_BROWSE_SAVE_AND_FOLLOW_ROUTES_FOR, "Route Library"},
    {"waypoints", "Map", FS.L.M_WORKSPACE_WAYPOINT_QUEUE, FS.L.M_WORKSPACE_ADD_REORDER_AND_FOLLOW_SAVED_DESTINATIONS, "Waypoint queue"},
    {"gathering", "Map", FS.L.M_WORKSPACE_GATHERING_RUNS, FS.L.M_WORKSPACE_RECORD_A_GATHERING_RUN_AND_REVIEW, "Gathering runs"},
    {"rares", "Map", FS.L.M_WORKSPACE_RARE_SIGHTINGS, FS.L.M_WORKSPACE_REVIEW_OBSERVED_RARE_CREATURES_AND_THEIR, "Rare sightings"},
    {"runNotes", nil, FS.L.M_WORKSPACE_RUN_NOTES, FS.L.M_WORKSPACE_KEEP_NOTES_FROM_YOUR_DUNGEON_AND, "Run Notes", "Guide"},
    {"bis", "GearAdvisor", "Best in slot", "Plan two personal sets and compare stats, caps and set bonuses.", "Best in slot"},
    {"recap", "Combat", "Death Recap", "Review the last fatal hit, damage and observed healing.", "Death Recap"},
    {"smartTooltips", "QoL", "Smart Tooltips", "Choose saved alt quantities, crafting uses and wishlist matches for item tooltips.", "Smart Tooltips", "Bags"},
    {"progress", "Workbench", "Dungeon Progress Tracker", "Review dungeon visits, defeated bosses and remaining wishlist drops.", "Dungeon Progress Tracker", "Guide"},
    {"inventory", "Bags", "Inventory Intelligence", "Review duplicates, stack space, spare gear and material values.", "Inventory Intelligence"},
    {"assistant", "Workbench", "Raid & Dungeon Assistant", "Check quests, buffs, durability and boss drops for your current instance.", "Raid & Dungeon Assistant", "Guide"},
    {"farming", "GearAdvisor", "Smart Farming", "Find wishlist drops, lockouts, entrances and other upgrades.", "Smart Farming"},
    {"planner", "GearAdvisor", FS.L.M_WORKSPACE_GEAR_PLANNER, FS.L.M_WORKSPACE_COMPARE_EQUIPMENT_BY_SLOT_CLASS_LEVEL, "Gear Planner"},
    {"wishlist", "GearAdvisor", FS.L.M_WORKSPACE_GEAR_WISHLIST, FS.L.M_WORKSPACE_TRACK_EQUIPMENT_YOU_RE_LOOKING_FOR, "Gear Wishlist"},
    {"recipes", "Professions", FS.L.M_WORKSPACE_BROWSE_RECIPES},
    {"trainers", "Professions", FS.L.M_WORKSPACE_TRAINER_PREVIEW, FS.L.M_WORKSPACE_CHECK_KNOWN_TRAINERS_AND_THE_RECIPES, "Trainer preview"},
    {"stock", nil, FS.L.M_WORKSPACE_ALT_TRACKER, FS.L.M_WORKSPACE_REVIEW_SAVED_GEAR_PROFESSIONS_REPUTATIONS_ACHIEVEM, "Alt Tracker", "Character"},
    {"reputation", nil, FS.L.M_WORKSPACE_REPUTATION_TRACKER, FS.L.M_WORKSPACE_TRACK_FACTION_STANDINGS_WATCHED_PROGRESS_AND, "Reputation Tracker", "Character"},
    {"challenges", nil, FS.L.M_WORKSPACE_LEGACY_CHALLENGES, FS.L.M_WORKSPACE_TRACK_FOREVER_LEGACY_CHALLENGES_AND_ACHIEVEMENTS, "Legacy Challenges", "Guide"},
    {"checklists", "Bags", FS.L.M_WORKSPACE_ITEM_CHECKLISTS, FS.L.M_WORKSPACE_MAKE_A_CHECKLIST_AND_TRACK_THE, "Item checklists"},
    {"buyback", "Vendor", FS.L.M_WORKSPACE_BUYBACK, FS.L.M_WORKSPACE_REVIEW_ITEMS_YOU_CAN_BUY_BACK, "Buyback"},
    {"loot", "Loot", FS.L.M_WORKSPACE_LOOT_SESSION, FS.L.M_WORKSPACE_REVIEW_RECENT_DROPS_AND_THE_VALUE, "Loot session"},
    {"lootFeed", "LootFeed", FS.L.M_WORKSPACE_LOOT_FEED, FS.L.M_WORKSPACE_SEE_LOOT_CURRENCY_REPUTATION_AND_SKILL,function() FS.modules.LootFeed:Preview() end,"Loot"},
    {"dungeonLoot", "LootFeed", FS.L.M_WORKSPACE_DUNGEON_LOOT, FS.L.M_WORKSPACE_REVIEW_PERSONAL_DROPS_LOOTED_MONEY_AND,function() FS.modules.LootFeed:ShowRuns() end,"Loot"},
    {"chat", "Chat", FS.L.M_WORKSPACE_CHAT_HISTORY, FS.L.M_WORKSPACE_LOOK_UP_MESSAGES_IF_YOU_HAVE, "Chat history"},
    {"keywords", "Chat", FS.L.M_WORKSPACE_CHAT_KEYWORDS, FS.L.M_WORKSPACE_MANAGE_THE_WORDS_THAT_HIGHLIGHT_MATCHING, "Chat keywords"},
    {"guildTools", "Guild", FS.L.M_WORKSPACE_GUILD_TOOLS, FS.L.M_WORKSPACE_PLAN_EVENTS_RECORD_ATTENDANCE_AND_CHECK, "Guild Tools"},
    {"guildSharing", nil, FS.L.M_WORKSPACE_GUILD_PROFILES, FS.L.M_WORKSPACE_CHOOSE_WHICH_SETTINGS_TO_SHARE_AND, function() FS.Community:ShowGuild() end,"Guild"},
    {"themeEditor", nil, "Theme Editor", "Preview colors, backgrounds, fonts and borders for this profile.", function() FS.ThemeEditor:Show() end,"Guide"},
    {"themeGallery", nil, FS.L.M_WORKSPACE_COMMUNITY_THEMES, FS.L.M_WORKSPACE_BROWSE_PREVIEW_AND_SHARE_COLOR_PALETTES, function() FS.Community:ShowThemes() end,"Guide"},
    {"guildNotes", "Guild", FS.L.M_WORKSPACE_GUILD_NOTES, FS.L.M_WORKSPACE_KEEP_PRIVATE_NOTES_ABOUT_YOUR_GUILD, "Guild notes"},
    {"groups", "Social", FS.L.M_WORKSPACE_RECENT_GROUPS, FS.L.M_WORKSPACE_REVIEW_GROUP_MEMBERS_RECORDED_WHEN_GROUP, "Recent groups"},
    {"leveling", "QoL", FS.L.M_WORKSPACE_LEVELING_SESSION, FS.L.M_WORKSPACE_TRACK_YOUR_EXPERIENCE_GAINS_AND_TIME, "Leveling session"},
    {"alerts", nil, FS.L.M_WORKSPACE_ALERTS, FS.L.M_WORKSPACE_CHOOSE_WHEN_FOREVERSUITE_SHOWS_ITS_ALERTS, "Alerts", "Help"},
    {"Combat", "Combat", FS.L.M_WORKSPACE_OPEN_COMBAT},
    {"history", "Combat", FS.L.M_WORKSPACE_COMBAT_HISTORY, FS.L.M_WORKSPACE_REVIEW_RECENT_FIGHTS_AND_COMPARE_ATTEMPTS, function() FS.modules.Combat:ShowHistory() end,"Combat"},
    {"smartVisibility", "Workbench", FS:OptionText("Smart Visibility"), FS.L.VIS_SUMMARY, "Smart Visibility", "Guide"},
    {"dynamicPerformance", "Workbench", FS:OptionText("Dynamic Performance"), FS.L.DYN_SUMMARY, "Dynamic Performance", "Help"},
    {"memory", "Workbench", "Module Memory Inspector", "Inspect module data and shared Lua heap changes during calls.", "Module Memory Inspector", "Help"},
    {"performance", nil, FS.L.M_WORKSPACE_PERFORMANCE, FS.L.M_WORKSPACE_CAPTURE_ADDON_METRICS_AND_TIME_MODULE, "Performance", "Help"},
    {"statistics", "Workbench", FS.L.M_WORKSPACE_STATISTICS_DASHBOARD, FS.L.M_WORKSPACE_COMPARE_ACTIVITY_BY_CHARACTER_AND_DAY, "Statistics Dashboard", "Statistics"},
    {"afk", nil, "AFK Mode", "Show a quiet clock and location while away, manually or automatically.", function() FS.AFK:Settings() end, "QoL"},
    {"backups", nil, "Profile Backup Manager", "Create, compare, restore or delete profile backups.", "Profile Backup Manager", "Help"},
    {"notifications", nil, FS.L.M_WORKSPACE_NOTIFICATION_CENTER, FS.L.M_WORKSPACE_REVIEW_RECENT_FOREVERSUITE_NOTIFICATIONS, "Notification Center", "Help"},
    {"recommendations", "Professions", FS.L.M_WORKSPACE_PROFESSION_RECOMMENDATIONS, FS.L.M_WORKSPACE_READ_SKILL_UP_AND_GATHERING_SUGGESTIONS, "Profession recommendations"},
}

local function canOpen(tool)
    return not tool.owner or FS:IsModuleEnabled(tool.owner)
end

function W:Build(frame)
    local host = CreateFrame("Frame", nil, frame.bodyContent)
    host:SetPoint("TOPLEFT"); host:EnableMouse(false)
    host:SetSize(frame.contentWidth, 1)
    self.host = host; frame.workspaceHost=host
    self:BuildQuickSettings(host)
    self:BuildDashboard(host)
    frame.profiles:SetParent(frame.bodyContent)
    self.heading = FS.Widgets:Label(host, "ForeverSuiteFontLarge")
    self.heading:SetJustifyH("LEFT")
    self.note = H:Label(host, "", 24, 0, 650)
    self.browse = H:Button(host, "Global Search", 666, -16, 210, function()
        FS.Beginner:Search(frame.moduleQuery)
    end)
    self.back = H:Button(host, FS.L.M_WORKSPACE_BACK_TO_HOME, 24, -18, 196, function()
        FS:ShowWorkspacePage("home")
    end)
    self.profiles = H:Button(host, FS.L.M_WORKSPACE_MANAGE_PROFILES, 24, 0, 223, function()
        FS.modules.Workbench:Choose("Profiles")
    end)
    self.resumeHeading = FS.Widgets:Label(host, "ForeverSuiteFontLarge")
    self.resumeHeading:SetJustifyH("LEFT")
    self.resumeHeading:SetText(FS.L.M_WORKSPACE_CONTINUE_PLAYING)
    self.resume = {}
    for i=1,3 do
        local button=H:Button(host,"",24,0,286,function(clicked)
            if clicked.resumeAction and not InCombatLockdown() then clicked.resumeAction() end
        end)
        button.fsLabel:SetJustifyH("LEFT")
        self.resume[i]=button
    end
    self.rows, self.tools = {}, {}
    local owners = {}
    local function add(id, owner, action, summary, run, icon)
        local title = owner and type(run)~="string" and id~="history" and id~="dungeonLoot" and FS.Beginner:Title(owner) or action
        local description = summary or FS.Beginner.help[owner] or FS.modules[owner].description
        local tool = {id=id, owner=owner, title=title, action=action, description=description, icon=icon or owner,
            view=type(run)=="string" and run or nil}
        tool.searchText = table.concat({owner or "", title, action, description, owner and FS.Beginner:SearchText(owner) or ""}, " ")
        if type(run)=="string" then tool.open=function() FS.modules.Workbench:Choose(run) end
        elseif run then tool.open=run
        else tool.open=function() FS:OpenModule(owner) end end
        self.tools[#self.tools+1]=tool
        if owner then owners[owner]=true end
    end
    for _, shortcut in ipairs(shortcuts) do add(unpack(shortcut,1,6)) end
    for _,tool in ipairs(FS.Plugins.tools) do self.tools[#self.tools+1]=tool end
    for _, name in ipairs(frame.moduleOrder) do
        if not owners[name] and FS.modules[name].ShowWindow then
            add(name, name, FS.L.M_WORKSPACE_OPEN..FS.Beginner:Title(name))
        end
    end
end

function W:CreateRow()
    local row = CreateFrame("Frame", nil, self.host, "BackdropTemplate")
    H:Skin(row)
    row.rail=row:CreateTexture(nil,"ARTWORK"); row.rail:SetWidth(3)
    row.rail:SetPoint("TOPLEFT",0,-7); row.rail:SetPoint("BOTTOMLEFT",0,7)
    row.iconWell=row:CreateTexture(nil,"BACKGROUND",nil,2); row.iconWell:SetSize(42,42); row.iconWell:SetPoint("TOPLEFT",8,-8)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(34,34)
    row.icon:SetPoint("TOPLEFT",12,-12)
    row.title = H:Label(row, "", 56, -12, 350)
    row.summary = H:Label(row, "", 56, 0, 350)
    row.open = H:Button(row, "", 12, 0, 172, function()
        if canOpen(row.tool) then row.tool.open() end
    end)
    row.settings = H:Button(row, FS.L.M_WORKSPACE_SETTINGS, 0, 0, 104, function()
        if row.tool.view then FS.modules.Workbench:ShowViewSettings(row.tool.view)
        else FS.Beginner:ShowModule(row.tool.owner) end
    end)
    row.pin = H:Button(row, "", 0, 0, 82, function()
        local pins = FS.db.window.pinnedTools
        pins[row.tool.id] = not pins[row.tool.id]
        FS.modules.Profiles:PersistCurrent()
        FS:LayoutConfigText()
    end)
    return row
end

local function at(region, x, y)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT",x,-y)
end

function W:LayoutRow(index, tool, isHome, x, y)
    local row = self.rows[index]
    if not row then row=self:CreateRow(); self.rows[index]=row end
    row.tool=tool
    local color=FS.moduleCardColors[tool.owner] or {FS.Themes:Accent()}
    local paper=FS.Themes:Current()==10
    if FS.NativeWindows then FS.NativeWindows:Surface(row,true) end
    row.rail:SetColorTexture(color[1],color[2],color[3],canOpen(tool) and .95 or .3)
    row.iconWell:SetColorTexture(color[1],color[2],color[3],.09)
    row.summary:SetTextColor(paper and .25 or .63,paper and .22 or .71,paper and .18 or .79,1)
    FS.Themes:Paint(row.open,"SetBackdropBorderColor",color[1],color[2],color[3],.85,.65)
    FS:SetMenuIcon(row.icon, tool.icon or "Category")
    row.title:SetText(tool.title)
    row.summary:SetText(tool.description)
    row.summary:SetShown(not isHome)
    H:SetHelp(row.open,isHome and tool.description or nil)
    local width = isHome and 430 or 852
    local copyWidth = isHome and 355 or 407
    local titleHeight = H:TextHeight(row.title,copyWidth,2)
    at(row.summary,56,15+titleHeight)
    local summaryHeight = isHome and 0 or H:TextHeight(row.summary,copyWidth,2)
    local buttonY = isHome and math.max(49,17+titleHeight) or 12
    row.open:SetText(canOpen(tool) and tool.action or FS.L.M_WORKSPACE_MODULE_DISABLED)
    row.open:SetEnabled(canOpen(tool))
    row.pin:SetText(FS.db.window.pinnedTools[tool.id] and "Unpin" or "Pin")
    row.settings:SetShown(tool.view and FS.Tools.viewSettings[tool.view]~=nil or not tool.view and tool.owner~=nil)
    local buttonHeight = 0
    for _, button in ipairs({row.open,row.settings,row.pin}) do
        buttonHeight=math.max(buttonHeight,H:FitButton(button,3))
    end
    local buttonX = isHome and 12 or 467
    for i,button in ipairs({row.open,row.settings,row.pin}) do
        at(button,buttonX+({0,180,292})[i],buttonY)
        button:SetHeight(buttonHeight)
    end
    local height=math.max(74,buttonY+buttonHeight+12,25+titleHeight+summaryHeight)
    row:SetSize(width,height)
    at(row,x,y)
    row:Show()
    return height
end

function W:ResumeEntries()
    local entries={}
    local tools,extras=FS.Tools,FS.Extensions:Data()
    local function add(label,detail,action)
        entries[#entries+1]={label=label,detail=detail,action=action}
    end
    local workbenchEnabled=FS:IsModuleEnabled("Workbench")
    if workbenchEnabled and FS:IsModuleEnabled("Map") and #extras.waypointQueue>0 then
        local stop=extras.waypointQueue[1]
        local title=FS.Extensions.queueActive and FS.L.M_WORKSPACE_ACTIVE_ROUTE or "Waypoint queue"
        local count=#extras.waypointQueue
        add(title,(FS.L.M_WORKSPACE_S_D_S_LEFT):format(stop.name,count,count==1 and "stop" or "stops"),
            function() FS.modules.Workbench:Choose("Waypoint queue") end)
    end
    local talents=FS.modules.TalentAdvisor
    if FS:IsModuleEnabled("TalentAdvisor") and not talents.draft then
        local data=talents:Data()
        if data.selected~="" or data.activeBundle~="" then
            local plan=talents:Selected()
            local name=plan and tools:Text(plan.name) or ""
            if name~="" then add(FS.L.M_WORKSPACE_TALENT_BUILD,name,function() talents:ShowWindow() end) end
        end
    end
    if workbenchEnabled and FS:IsModuleEnabled("AuctionHouse") and next(FS.modules.AuctionHouse:Data().shopping) then
        add(FS.L.M_WORKSPACE_SHOPPING_GOALS,FS.L.M_WORKSPACE_REVIEW_THE_ITEMS_ON_YOUR_LIST,
            function() FS.modules.Workbench:Choose("Next steps",nil,"[Shopping]") end)
    end
    return entries
end

function W:LayoutResume(isHome,y)
    local entries=isHome and self:ResumeEntries() or {}
    for i,button in ipairs(self.resume) do
        local entry=entries[i]
        button.resumeAction=entry and entry.action
        button:SetShown(entry~=nil)
    end
    self.resumeHeading:SetShown(#entries>0)
    if #entries==0 then return y end
    at(self.resumeHeading,24,y)
    y=y+H:TextHeight(self.resumeHeading,600,1)+8
    local height=0
    for i,entry in ipairs(entries) do
        local button=self.resume[i]
        button:SetText(entry.label.."\n"..entry.detail)
        H:SetHelp(button,entry.label..": "..entry.detail)
        at(button,24+(i-1)*288,y)
        height=math.max(height,H:FitButton(button,3))
    end
    for i=1,#entries do self.resume[i]:SetHeight(height) end
    return y+height+14
end

function W:Layout(frame, page)
    local show=page=="tools" or page=="allTools" or page=="all"
    self.host:SetShown(show)
    if not show then self.host:SetHeight(1); return 0 end
    self.profiles:SetShown(false); self.browse:SetShown(false); self.back:SetShown(false)
    self.heading:SetText(FS.L.M_WORKSPACE_TOOLS)
    local query=frame.moduleQuery
    local y=self:LayoutQuickSettings(query=="",18)
    y=self:LayoutDashboard(query=="",y)
    y=self:LayoutResume(query=="",y)
    local heading=H:TextHeight(self.heading,610,2)
    if query~="" then
        self.browse:Show()
        at(self.browse,666,y)
        heading=math.max(heading,H:FitButton(self.browse,2))
    end
    at(self.heading,24,y); y=y+heading+8
    local matches={}
    for order,tool in ipairs(self.tools) do
        if FS.Beginner:Matches(tool.searchText,query) then
            matches[#matches+1]={tool=tool,order=order,pinned=FS.db.window.pinnedTools[tool.id]==true}
        end
    end
    table.sort(matches,function(a,b)
        if a.pinned~=b.pinned then return a.pinned end
        return a.order<b.order
    end)
    self.note:SetShown(true)
    self.note:SetText(#matches==0 and FS.L.M_WORKSPACE_NO_TOOLS_MATCH_THIS_SEARCH_CLEAR
        or query~="" and FS.L.M_WORKSPACE_FILTERED_TOOLS_MODULE_CARDS_AND_SETTINGS
        or FS.L.M_WORKSPACE_PINNED_TOOLS_APPEAR_FIRST_CLICK_A)
    at(self.note,24,y); y=y+H:TextHeight(self.note,820,2)+14
    for index,entry in ipairs(matches) do
        y=y+self:LayoutRow(index,entry.tool,false,24,y)+12
    end
    for i=#matches+1,#self.rows do self.rows[i]:Hide() end
    local bottom=y+12; self.host:SetHeight(bottom)
    return bottom
end
