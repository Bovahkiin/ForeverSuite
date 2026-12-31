local _, FS = ...
local H = FS.HUD
local W = {}
FS.Workspace = W

function W:OpenPanel(name)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    local inCenter=FS.window and FS.window:IsShown()
    if FS.GamePanels:Show(name,nil,inCenter) then return true end
    if FS.db.extras.nativeWindows==false then
        FS:ShowGameWindowSettings()
        FS:Print("Enable FS2 game windows in Settings to use "..name..".")
    else
        local view=FS.GamePanels.views[name]
        if not view or view.def.available and not view.def.available() then
            FS:Print(name.." is unavailable on this client.")
            return
        end
        if inCenter and (name=="WorldMap" and FS.Layout:IsExternallyManaged("WorldMapFrame") or name=="QuestLog" and FS.Compatibility.featureOff.questlog) then
            FS.Beginner:ShowModule(name=="WorldMap" and "Map" or "Quests")
            FS:Print(view.def.title.." is managed by another addon. Check Addon conflicts to change it.")
            return
        end
        if name=="WorldMap" and FS.Layout:IsExternallyManaged("WorldMapFrame") then
            if _G.ToggleWorldMap then _G.ToggleWorldMap() else FS:Print("Your map is managed by OpenMap.") end
            return
        end
        if view.def.ready and not view.def.ready() then
            if not inCenter and name=="WorldMap" and _G.ToggleWorldMap then _G.ToggleWorldMap()
            else FS:Print(view.def.title.." is not ready yet.") end
            return
        end
        if view and view.def.owner then FS.Beginner:ShowModule(view.def.owner) end
        if name=="Guild" and FS:IsModuleEnabled(name) then
            FS:Print("Enable "..FS.L.M_GUILD_STYLE_GUILD_COMMUNITIES.." to use the guild roster.")
        end
    end
end

function W:OpenTool(tool)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    if tool.owner and not FS:IsModuleEnabled(tool.owner) then return FS.Beginner:ShowModule(tool.owner) end
    if tool.view and not FS:IsModuleEnabled("Workbench") then return FS.Beginner:ShowModule("Workbench") end
    return tool.open()
end

-- One set of routes for the library, module actions and both searches.
-- The route planner is a page. Only the compact card belongs on the HUD.
function W:OpenGuide(key,compact)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    local guide
    if key=="daily" or key=="weekly" then guide=FS.Guide:OpenActivities(key,compact)
    else guide=FS.Guide:Open(key,compact==true) end
    if guide and FS.window and FS.window:IsShown() then
        if compact then FS.window:Hide()
        else FS:ShowToolPage(guide,"Guide planner") end
    end
    return guide
end
W.guides={
    {key="level",text="Leveling Guide",icon="Guide",help="Follow a level 1–60 route, prepare for dungeons or explore.",
        words="level route leveling levelling planner speed dungeon explore"},
    {key="daily",text="Daily Guide",icon="Quests",help="Find daily pickups and track active quests until reset.",
        words="daily dailies reset repeatable quests"},
    {key="weekly",text="Weekly Guide",icon="Calendar",help="Find weekly pickups, NPCs and the current rotation.",
        words="weekly weeklies quests reset in demand field of honor"},
    {key="rep",text="Reputation Guide",icon="Character",help="Find faction objectives, supplies and turn-ins.",
        words="rep reputation faction standing exalted"},
}
local guideByID={}
local toolWords={
    performance="fps lag frames per second",dynamicPerformance="fps lag raid performance mode",
    memory="memory ram allocations",history="combat log dps history",recap="death log",
    inventory="bags duplicates",questlog="quest log tracker",
}
for _,guide in ipairs(W.guides) do
    guide.id=guide.key.."Guide"
    guide.run=function() return W:OpenGuide(guide.key) end
    guideByID[guide.id]=guide
end

-- Each shortcut opens the same live window or Workbench view used elsewhere.
local shortcuts = {
    {"bags", "Bags", FS.L.M_WORKSPACE_OPEN_BAGS},
    {"map", "Map", FS.L.M_WORKSPACE_OPEN_MAP_TOOLS},
    {"gear", "GearAdvisor", FS.L.M_WORKSPACE_OPEN_GEAR_ADVISOR},
    {"talents", "TalentAdvisor", FS.L.M_WORKSPACE_OPEN_TALENT_ADVISOR, FS.L.M_WORKSPACE_CHOOSE_BUILDS_PLAN_YOUR_NEXT_TALENT, function() FS.modules.TalentAdvisor:ShowWindow() end,"Talents"},
    {"mail", "Mail", FS.L.M_WORKSPACE_OPEN_MAIL_TOOLS},
    {"vendor", "Vendor", FS.L.M_WORKSPACE_REVIEW_VENDOR_ITEMS},
    {"quests", "Quests", FS.L.M_WORKSPACE_OPEN_QUEST_LOG},
    {"character", "Character", FS.L.M_WORKSPACE_OPEN_CHARACTER_INFO, FS.L.M_WORKSPACE_VIEW_EQUIPMENT_STATS_REPUTATION_AND_SKILLS},
    {"clock",nil,"Clock & alarms","Check the time, time a run or set a session alarm.",nil,"Cooldowns","Clock"},
    {"addonlist",nil,"AddOn Manager","Review installed addons and manage this character's choices.",nil,"Stock","AddonManager"},
    {"worldmap",nil,"World Map","Explore zones, quests, landmarks and your saved destinations.",nil,"Map","WorldMap"},
    {"questlog",nil,"Quest Log","Read objectives, track and share quests or show their location.",nil,"Quests","QuestLog"},
    {"channels",nil,"Chat Channels","Browse chat channels, check members and join or leave a channel.",nil,"Chat","Channels"},
    {"contacts",nil,"Contacts","Find friends, manage contacts or look for other players.",nil,"Social","Contacts"},
    {"achievements",nil,"Achievements","Review completed achievements and progress toward your next goal.",nil,"Achievements","Achievements"},
    {"guidebook",nil,"Adventure Guide","Browse dungeons, raids, bosses and their loot.",nil,"Guide","Journal"},
    {"calendar",nil,"Calendar","Browse the calendar and manage invitations.",nil,"Calendar","Calendar"},
    {"macros",nil,"Macros","Find and edit account-wide or character macros.",nil,"Bindings","Macros"},
    {"groupfinder",nil,"Group Finder","Search for players and groups.",nil,"Groups","Groups"},
    {"pvp",nil,"Battlegrounds","Check available battlegrounds and queues.",nil,"PVP","Battlegrounds"},
    {"gamemenu",nil,"Game Menu","Open game settings, controls and session options.",nil,"Menu","GameMenu"},
    {"spellbook",nil,"Spellbook","Search spells, inspect ranks and drag abilities to your bars.",nil,"Spells","Spellbook"},
    {"talenttree",nil,"Talent trees","Review and spend points for your specialization.",nil,"Talents","Talents"},
    {"professionbook",nil,"Profession book","Open your professions and craft from known recipes.",nil,"Professions","Professions"},
    {"collections",nil,"Collections","Browse mounts, companions, toys and appearances.",nil,"Collections","Collections"},
    {"roster",nil,"Guild roster","View your guild, ranks and activity.",nil,"Guild","Guild"},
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
    {"lootFeed", "LootFeed", FS.L.M_WORKSPACE_LOOT_FEED, FS.L.M_WORKSPACE_SEE_LOOT_CURRENCY_REPUTATION_AND_SKILL,nil,"Loot"},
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

function W:Build(frame)
    local host = CreateFrame("Frame", nil, frame.bodyContent)
    host:SetPoint("TOPLEFT"); host:EnableMouse(false)
    host:SetSize(frame.contentWidth, 1)
    self.host = host; frame.workspaceHost=host
    self:BuildDashboard(host)
    frame.profiles:SetParent(frame.bodyContent)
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
    self.byID={}
    local function add(id, owner, action, summary, run, icon, panel)
        local view=panel and FS.GamePanels.views[panel]
        if panel and (not view or view.def.available and not view.def.available()) then return end
        local title = owner and type(run)~="string" and id~="history" and id~="dungeonLoot" and FS.Beginner:Title(owner) or action
        local description = summary or FS.Beginner.help[owner] or FS.modules[owner].description
        local tool = {id=id, owner=owner, title=title, action=action, description=description, icon=icon or owner,
            panel=panel,view=type(run)=="string" and run or nil}
        local guide=guideByID[id]
        -- A subview such as Rare sightings should not inherit every Map option.
        local keywords=guide and guide.words or owner and not tool.view and FS.Beginner.aliases[owner] or ""
        tool.searchText=table.concat({title,action,description,keywords,toolWords[id] or "",panel or ""}," "):lower()
        tool.guide=guide
        if panel then tool.open=function() W:OpenPanel(panel) end
        elseif type(run)=="string" then tool.open=function() FS.modules.Workbench:Choose(run) end
        elseif run then tool.open=run
        else tool.open=function() FS:OpenModule(owner) end end
        self.tools[#self.tools+1]=tool
        if owner then owners[owner]=true end
    end
    for _,shortcut in ipairs(shortcuts) do
        add(unpack(shortcut,1,7))
        if shortcut[1]=="quests" then
            for _,g in ipairs(self.guides) do add(g.id,nil,g.text,g.help,g.run,g.icon) end
        end
    end
    for _,tool in ipairs(FS.Plugins.tools) do self.tools[#self.tools+1]=tool end
    for _, name in ipairs(frame.moduleOrder) do
        if not owners[name] and FS.modules[name].ShowWindow then
            add(name, name, FS.L.M_WORKSPACE_OPEN..FS.Beginner:Title(name))
        end
    end
    for _,tool in ipairs(self.tools) do if tool.id then self.byID[tool.id]=tool end end
end

local function at(region, x, y)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT",x,-y)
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

function W:ShowWidgets()
    self.host:Show()
    local y=self:LayoutDashboard(true,18)
    y=self:LayoutResume(true,y+12)
    self.host:SetHeight(y)
    return y
end
