local _,FS=...
local T,H,E=FS.Tools,FS.HUD,FS.Extensions

-- Short, task-specific copy shared by the directory and the live tool window.
T.moduleHelp={
    Map={summary=FS.L.M_TOOLHELP_SAVED_PINS_AND_NAVIGATION,input=FS.L.M_TOOLHELP_PIN_NAME,placeholder=FS.L.M_TOOLHELP_E_G_MEETING_POINT,
        empty=FS.L.M_TOOLHELP_NO_SAVED_PINS,hint=FS.L.M_TOOLHELP_SAVE_YOUR_CURRENT_LOCATION_TO_START},
    Quests={summary=FS.L.M_TOOLHELP_YOUR_ACTIVE_QUESTS,empty=FS.L.M_TOOLHELP_NO_QUESTS_TO_SHOW,hint=FS.L.M_TOOLHELP_ACCEPT_A_QUEST_OR_CLEAR_THE},
    Loot={summary=FS.L.M_TOOLHELP_RECENT_DROPS_AND_ACTIVE_LOOT_ROLLS,empty=FS.L.M_TOOLHELP_NO_LOOT_YET,hint=FS.L.M_TOOLHELP_LOOT_AN_ITEM_OR_OPEN_SETTINGS},
    LootFeed={summary=FS.L.M_TOOLHELP_YOUR_FEED_HISTORY_FOR_THIS_SESSION,empty=FS.L.M_TOOLHELP_NO_FEED_ENTRIES_YET,hint=FS.L.M_TOOLHELP_PREVIEW_THE_FEED_OR_LOOT_AN},
    Buffs={summary=FS.L.M_TOOLHELP_YOUR_BUFFS_AND_MISSING_BUFF_REMINDERS,input=FS.L.M_TOOLHELP_SPELL_ID,placeholder="e.g. 21562",
        empty=FS.L.M_TOOLHELP_NO_BUFFS_TO_SHOW,hint=FS.L.M_TOOLHELP_ADD_A_SPELL_ID_TO_TRACK},
    Cooldowns={summary=FS.L.M_TOOLHELP_TRACK_YOUR_IMPORTANT_ABILITIES,input=FS.L.M_TOOLHELP_SPELL_ID,placeholder=FS.L.M_TOOLHELP_ENTER_AN_ABILITY_S_SPELL_ID,
        empty=FS.L.M_TOOLHELP_NO_TRACKED_ABILITIES,hint=FS.L.M_TOOLHELP_ADD_A_SPELL_ID_BELOW_TO_2},
    Combat={summary=FS.L.M_TOOLHELP_DAMAGE_HEALING_AND_GROUP_PERFORMANCE,empty=FS.L.M_TOOLHELP_NO_COMBAT_DATA_YET,hint=FS.L.M_TOOLHELP_COMPLETE_A_FIGHT_TO_VIEW_THE},
    Professions={summary=FS.L.M_TOOLHELP_RECIPES_MATERIALS_AND_SKILL_UP_PLANS,input=FS.L.M_TOOLHELP_CRAFT_QUANTITY,placeholder="1",
        empty=FS.L.M_TOOLHELP_OPEN_A_PROFESSION,hint=FS.L.M_TOOLHELP_OPEN_A_LEARNED_PROFESSION_IN_THE},
    AuctionHouse={summary=FS.L.M_TOOLHELP_OBSERVED_PRICES_AND_YOUR_SHOPPING_LIST,input=FS.L.M_TOOLHELP_ITEM_ID_AND_QUANTITY,placeholder="e.g. 2589 20",
        empty=FS.L.M_TOOLHELP_NO_ITEMS_RECORDED,hint=FS.L.M_TOOLHELP_OPEN_AN_AUCTION_HOUSE_AND_CLICK},
    Social={summary=FS.L.M_TOOLHELP_FRIENDS_AND_CONTACTS,empty=FS.L.M_TOOLHELP_NO_FRIENDS_TO_SHOW,hint=FS.L.M_TOOLHELP_USE_CONTACTS_TO_OPEN_YOUR_FRIENDS},
    Guild={summary=FS.L.M_TOOLHELP_YOUR_GUILD_ROSTER_AND_EVENT_PLANNER,empty=FS.L.M_TOOLHELP_NO_GUILD_MEMBERS_TO_SHOW,hint=FS.L.M_TOOLHELP_JOIN_A_GUILD_OR_REFRESH_THE},
    QoL={summary=FS.L.M_TOOLHELP_LEVELING_PROGRESS_AND_QUICK_ACTIONS,input=FS.L.M_TOOLHELP_PLAYER_NAME,placeholder=FS.L.M_TOOLHELP_NAME_REALM,
        empty=FS.L.M_TOOLHELP_NO_LEVELING_DATA_YET,hint=FS.L.M_TOOLHELP_EARN_EXPERIENCE_TO_UPDATE_YOUR_SESSION},
    Bank={summary=FS.L.M_TOOLHELP_YOUR_BANK_INVENTORY,empty=FS.L.M_TOOLHELP_VISIT_A_BANKER,hint=FS.L.M_TOOLHELP_OPEN_YOUR_BANK_TO_VIEW_OR},
    Bindings={summary=FS.L.M_TOOLHELP_SELECT_AN_ACTION_THEN_PRESS_BIND,empty=FS.L.M_TOOLHELP_NO_MATCHING_ACTIONS,hint=FS.L.M_TOOLHELP_TRY_A_BAR_NAME_OR_CLEAR},
    Mail={summary=FS.L.M_TOOLHELP_YOUR_MAILBOX,empty=FS.L.M_TOOLHELP_VISIT_A_MAILBOX,hint=FS.L.M_TOOLHELP_OPEN_A_MAILBOX_TO_READ_MAIL},
    MinimapButtons={summary=FS.L.M_TOOLHELP_MANAGE_YOUR_MINIMAP_ADDON_BUTTONS,empty=FS.L.M_TOOLHELP_NO_ADDON_BUTTONS_FOUND,hint=FS.L.M_TOOLHELP_ENABLE_AN_ADDON_WITH_A_MINIMAP},
    GearAdvisor={summary=FS.L.M_TOOLHELP_COMPARE_GEAR_FOR_YOUR_CLASS_AND,empty=FS.L.M_TOOLHELP_NO_GEAR_TO_COMPARE,hint=FS.L.M_TOOLHELP_CHECK_YOUR_BAGS_OR_OPEN_THE},
}

T.viewHelp={
    Settings={summary=FS.L.M_TOOLHELP_FIND_AND_CHANGE_INDIVIDUAL_OPTIONS,empty=FS.L.M_TOOLHELP_NO_MATCHING_SETTINGS,hint=FS.L.M_TOOLHELP_TRY_A_MODULE_NAME,select={1,2,3}},
    Favorites={summary=FS.L.M_TOOLHELP_YOUR_SAVED_SETTING_SHORTCUTS,empty=FS.L.M_TOOLHELP_NO_FAVORITE_SETTINGS,hint=FS.L.M_TOOLHELP_FIND_AN_OPTION_IN_SETTINGS_AND,select={1,2,3}},
    Profiles={summary=FS.L.M_TOOLHELP_IMPORT_EXPORT_AND_COMPARE_SETUPS,input=FS.L.M_TOOLHELP_PROFILE_NAME,placeholder=FS.L.M_TOOLHELP_IMPORTED_PROFILE,select={1,2,3}},
    ["Next steps"]={summary=FS.L.M_TOOLHELP_CONTINUE_YOUR_SAVED_PLANS,empty=FS.L.M_TOOLHELP_YOU_RE_ALL_CAUGHT_UP,hint=FS.L.M_TOOLHELP_ADD_A_GEAR_GOAL_CRAFT_PLAN,select={1,2,4}},
    ["Run Notes"]={summary=FS.L.M_TOOLHELP_YOUR_PRIVATE_BOSS_REMINDERS,empty=FS.L.M_TOOLHELP_NO_RUN_NOTES_YET,hint=FS.L.M_TOOLHELP_ADD_A_BOSS_NAME_AND_A,startLabel=FS.L.M_TOOLHELP_ADD_YOUR_FIRST_NOTE,
        start=function(m) m:Perform(1,""); end,select={2,3}},
    ["Gear Planner"]={summary=FS.L.M_TOOLHELP_FIND_GEAR_BY_SLOT_AND_LEVEL,empty=FS.L.M_TOOLHELP_NO_MATCHING_EQUIPMENT,hint=FS.L.M_TOOLHELP_CHANGE_THE_LEVEL_OR_CLEAR_YOUR,select={1,3}},
    ["Gear Wishlist"]={summary=FS.L.M_TOOLHELP_EQUIPMENT_YOU_WANT_TO_COLLECT,empty=FS.L.M_TOOLHELP_YOUR_WISHLIST_IS_EMPTY,hint=FS.L.M_TOOLHELP_ADD_A_GOAL_OR_BROWSE_THE,
        startLabel=FS.L.M_TOOLHELP_ADD_A_GEAR_GOAL,start=function(m) m:Perform(1,"") end,select={2,3}},
    ["Dungeon & Raid Journal"]={summary=FS.L.M_TOOLHELP_DUNGEONS_BOSSES_AND_OBSERVED_LOOT,empty=FS.L.M_TOOLHELP_NO_INSTANCES_AVAILABLE,hint=FS.L.M_TOOLHELP_TRY_ANOTHER_FILTER_OR_CLEAR_THE,select={1}},
    ["Dungeon preparation"]={summary=FS.L.M_TOOLHELP_CHECK_YOUR_GEAR_AND_SUPPLIES_BEFORE,input=FS.L.M_TOOLHELP_ACTIVITY_NAME,placeholder=FS.L.M_TOOLHELP_E_G_RAGEFIRE_CHASM,
        empty=FS.L.M_TOOLHELP_PREPARE_YOUR_FIRST_RUN,hint=FS.L.M_TOOLHELP_ENTER_A_DUNGEON_OR_RAID_NAME},
    ["Trainer preview"]={summary=FS.L.M_TOOLHELP_REVIEW_AVAILABLE_TRAINING,empty=FS.L.M_TOOLHELP_VISIT_A_TRAINER,hint=FS.L.M_TOOLHELP_OPEN_A_TRAINER_TO_SEE_AVAILABLE},
    ["Alt Tracker"]={summary=FS.L.M_TOOLHELP_YOUR_CHARACTERS_WITH_THEIR_GEAR_PROFESSIONS,empty=FS.L.M_TOOLHELP_NO_CHARACTERS_YET,hint=FS.L.M_TOOLHELP_LOG_IN_ON_A_CHARACTER_OR,
        startLabel=FS.L.M_TOOLHELP_RECORD_THIS_CHARACTER,start=function(m) m:Perform(1,""); m:Refresh() end,select={2,3}},
    ["Reputation Tracker"]={summary=FS.L.M_TOOLHELP_FACTION_STANDINGS_WATCHED_PROGRESS_AND_SAVED,empty=FS.L.M_TOOLHELP_NO_REPUTATIONS_TO_SHOW,hint=FS.L.M_TOOLHELP_CLICK_RECORD_SNAPSHOT_TO_SAVE_YOUR,
        startLabel=FS.L.M_TOOLHELP_RECORD_SNAPSHOT,start=function(m) m:Perform(1,""); m:Refresh() end},
    ["Legacy Challenges"]={summary=FS.L.M_TOOLHELP_TRACK_FOREVER_LEGACY_CHALLENGES_AND_ACHIEVEMENTS,empty=FS.L.M_TOOLHELP_NO_ACHIEVEMENTS_TO_SHOW,hint=FS.L.M_TOOLHELP_SWITCH_THE_FILTER_CLEAR_SEARCH_OR,
        select={3}},
    ["Layout presets"]={summary=FS.L.M_TOOLHELP_SAVE_YOUR_CURRENT_INTERFACE_ARRANGEMENT,input=FS.L.M_TOOLHELP_PRESET_NAME,placeholder=FS.L.M_TOOLHELP_E_G_FARMING,
        empty=FS.L.M_TOOLHELP_NO_SAVED_LAYOUTS,hint=FS.L.M_TOOLHELP_ENTER_A_NAME_TO_SAVE_YOUR,select={2,3}},
    Accessibility={summary=FS.L.M_TOOLHELP_TEXT_SIZE_AND_READABLE_COLORS,select={1}},
    Alerts={summary=FS.L.M_TOOLHELP_SOUNDS_POPUPS_AND_NOTIFICATION_HISTORY,select={1,2,3,4}},
    ["Rare sightings"]={summary=FS.L.M_TOOLHELP_RARES_AND_ELITES_YOU_ENCOUNTER,empty=FS.L.M_TOOLHELP_NO_SIGHTINGS_YET,hint=FS.L.M_TOOLHELP_ENABLE_TRACKING_THEN_TARGET_OR_MOUSE,
        startLabel=FS.L.M_TOOLHELP_TRACKING_SETTINGS,start=function(m) m:ShowViewSettings("Rare sightings") end,select={3}},
    ["Notification Center"]={summary="Browse recent alerts or group this session by category. Search includes details.",select={3},empty=FS.L.M_TOOLHELP_NO_NOTIFICATIONS_YET,hint=FS.L.M_TOOLHELP_NEW_NOTIFICATIONS_APPEAR_HERE_DURING_THIS},
    ["NPC rules"]={summary=FS.L.M_TOOLHELP_NAMEPLATE_DESIGNS_FOR_SPECIFIC_NPCS,input=FS.L.M_TOOLHELP_NPC_ID_OR_USE_YOUR_TARGET,placeholder=FS.L.M_TOOLHELP_TARGET_AN_NPC_OR_ENTER_ITS,
        empty=FS.L.M_TOOLHELP_NO_SAVED_NPC_RULES,hint=FS.L.M_TOOLHELP_TARGET_AN_NPC_THEN_SAVE_YOUR,select={2,3}},
    ["Important casts"]={summary=FS.L.M_TOOLHELP_HIGHLIGHT_SPELLS_YOU_WANT_TO_NOTICE,input=FS.L.M_TOOLHELP_SPELL_ID,placeholder=FS.L.M_TOOLHELP_ENTER_A_SPELL_ID,
        empty=FS.L.M_TOOLHELP_NO_HIGHLIGHTED_SPELLS,hint=FS.L.M_TOOLHELP_ADD_A_SPELL_ID_BELOW_TO,select={3}},
    ["Chat keywords"]={summary=FS.L.M_TOOLHELP_HIGHLIGHT_WORDS_IN_CHAT,input=FS.L.M_TOOLHELP_KEYWORD,placeholder=FS.L.M_TOOLHELP_E_G_YOUR_CHARACTER_NAME,
        empty=FS.L.M_TOOLHELP_NO_KEYWORDS_YET,hint=FS.L.M_TOOLHELP_ENTER_A_WORD_BELOW_TO_HIGHLIGHT,select={3}},
    ["Chat history"]={summary=FS.L.M_TOOLHELP_OPTIONAL_MESSAGE_CAPTURE_FOR_THIS_SESSION},
    ["Guild notes"]={summary=FS.L.M_TOOLHELP_PRIVATE_NOTES_AND_FAVORITE_GUILD_MEMBERS,input=FS.L.M_TOOLHELP_PRIVATE_NOTE,placeholder=FS.L.M_TOOLHELP_SELECT_A_MEMBER_THEN_WRITE_A,select={1,2,3}},
    ["Guild Tools"]={summary=FS.L.M_TOOLHELP_LOCAL_GUILD_EVENTS_ATTENDANCE_AND_RAID,empty=FS.L.M_TOOLHELP_NO_ENTRIES_YET,hint=FS.L.M_TOOLHELP_USE_THE_ACTIONS_BELOW_EVENT_TIMES},
    ["Recent groups"]={summary=FS.L.M_TOOLHELP_PEOPLE_YOU_VE_PLAYED_WITH,empty=FS.L.M_TOOLHELP_NO_RECENT_GROUP_MEMBERS,hint=FS.L.M_TOOLHELP_START_TRACKING_TO_RECORD_YOUR_PARTY,select={3}},
    ["Item checklists"]={summary=FS.L.M_TOOLHELP_TRACK_THE_ITEMS_YOU_STILL_NEED,empty=FS.L.M_TOOLHELP_NO_CHECKLIST_ITEMS,
        hint=FS.L.M_TOOLHELP_ADD_AN_ITEM_AND_THE_QUANTITY,startLabel=FS.L.M_TOOLHELP_ADD_A_CHECKLIST_ITEM,start=function(m) m:Perform(1,"") end,select={2,3}},
    Buyback={summary=FS.L.M_TOOLHELP_RECOVER_ITEMS_FROM_THE_CURRENT_MERCHANT,empty=FS.L.M_TOOLHELP_NO_BUYBACK_ITEMS,hint=FS.L.M_TOOLHELP_VISIT_THE_MERCHANT_WHERE_YOU_SOLD,select={1}},
    ["Loot session"]={summary=FS.L.M_TOOLHELP_YOUR_LOOT_FROM_THIS_PLAY_SESSION},
    ["Gathering runs"]={summary=FS.L.M_TOOLHELP_RECORD_LOOT_WHILE_FOLLOWING_A_ROUTE,empty=FS.L.M_TOOLHELP_CHOOSE_A_ROUTE_FIRST,hint=FS.L.M_TOOLHELP_CREATE_OR_IMPORT_A_ROUTE_IN,
        startLabel=FS.L.M_TOOLHELP_OPEN_ROUTE_LIBRARY,start=function(m) m:Choose("Route Library") end,select={1,3}},
    ["Profession recommendations"]={summary=FS.L.M_TOOLHELP_PICK_A_PROFESSION_GUIDE,select={1}},
    ["Route Library"]={summary=FS.L.M_TOOLHELP_SAVE_IMPORT_AND_MANAGE_ROUTES,input=FS.L.M_TOOLHELP_ROUTE_NAME,placeholder=FS.L.M_TOOLHELP_E_G_DUROTAR_COPPER,select={2,3}},
    ["Waypoint queue"]={summary=FS.L.M_TOOLHELP_FOLLOW_YOUR_SAVED_STOPS_IN_ORDER,empty=FS.L.M_TOOLHELP_NO_STOPS_IN_YOUR_QUEUE,hint=FS.L.M_TOOLHELP_SAVE_A_LOCATION_PIN_THEN_ADD,
        startLabel=FS.L.M_TOOLHELP_SAVE_A_LOCATION_PIN,start=function() FS:OpenModule("Map") end,select={2}},
    ["Leveling session"]={summary=FS.L.M_TOOLHELP_EXPERIENCE_GAINS_AND_TIME_TO_LEVEL},
    Maintenance={summary=FS.L.M_TOOLHELP_TROUBLESHOOTING_AND_RECENT_LAYOUT_CHANGES},
    [FS.ProfileBackups.view]={summary="Keep the last five restore points across profiles. Compare settings before restoring.",empty="No matching restore points",hint="Create a backup of the active profile or clear the search.",select={2,3,4}},
    [FS.DeathRecap.view]={summary="Your last death. Optional tracking keeps up to 64 player events from the final 10 seconds.",empty="No readable events",hint="Check your filter or enable tracking before a fight. Some combat values are restricted.",select={1}},
    [FS.InventoryReview.view]={summary="Bag review only. Filter findings or refresh the snapshot. No items are moved or sold.",empty="No matching findings",hint="Cycle the filter or refresh once item data is available.",select={1,2}},
    [FS.InstanceAssistant.view]={summary="Check this raid or dungeon. Use On entry for one local chat summary.",empty="No entries to show",hint="Enter a dungeon or raid and refresh to check your character.",select={1}},
    ["Best in slot"]={summary="Pin a target per slot. Compare A and B against your equipment.",select={1}},
    [FS.SmartTooltips.view]={summary="Select the extra item tooltip lines to show outside combat.",select={1}},
    [FS.DungeonProgress.view]={summary="Recorded dungeon visits, boss kills and outstanding Gear Wishlist goals.",empty="No matches yet",hint="Clear the search or visit a dungeon with Dungeon summaries enabled.",select={1}},
    ["Smart Farming"]={summary="Find bosses for wishlist items and your active set.",empty="No matching drops.",hint="Add items in Gear Wishlist or Best in slot, or clear search."},
    ["Smart Visibility"]={summary=FS.L.VIS_SUMMARY,select={1,2,3}},
    ["Dynamic Performance"]={summary=FS.L.DYN_SUMMARY,select={1}},
    [FS.MemoryInspector.view]={summary="Heap changes estimate shared Lua activity during calls. Retained memory per module is unavailable.",empty="No matching module samples",hint="Scan data, run a measurement or clear the search.",select={4}},
    Performance={summary=FS.L.M_TOOLHELP_ADDON_SNAPSHOTS_AND_OPTIONAL_30_SECOND,empty=FS.L.M_TOOLHELP_NO_MEASUREMENTS_YET,hint=FS.L.M_TOOLHELP_CAPTURE_A_SNAPSHOT_OR_START_A},
    ["Statistics Dashboard"]={summary=FS.L.M_TOOLHELP_CHOOSE_A_METRIC_TO_COMPARE_CHARACTERS,empty=FS.L.M_TOOLHELP_NO_RECORDED_ACTIVITY,hint=FS.L.M_TOOLHELP_TRY_A_DIFFERENT_PERIOD_DAILY_TOTALS},
}

-- Basic exposes the choices needed to use each tool. Advanced also opens
-- the owning module, even when the tool itself has only one setting.
T.viewSettings={
    ["Best in slot"]={owner="GearAdvisor",keys={"role","talentBuild"},more={"preset"}},
    [FS.DungeonProgress.view]={owner="LootFeed",keys={"dungeonRuns"}},
    [FS.SmartTooltips.view]={owner="QoL",keys={"altItems","craftUses","wishlistItems"}},
    ["Smart Farming"]={owner="GearAdvisor",keys={"role","minimum"},more={"preset"}},
    ["Gear Planner"]={owner="GearAdvisor",keys={"role","showAll"},more={"preset","minimum"}},
    ["Gear Wishlist"]={owner="GearAdvisor",alert="Wishlist acquired"},
    ["Run Notes"]={alert="Run note"},
    ["Rare sightings"]={owner="Map",alert="Rare or elite",extra="discovery"},
    ["Waypoint queue"]={owner="Map",keys={"navigation","trail"},more={"arrival","nativeWaypoint"},alert="Waypoint arrival"},
    ["Route Library"]={owner="Map",keys={"navigation","worldRoute"},more={"worldPins","arrival"}},
    ["Gathering runs"]={owner="Map",keys={"navigation","trail"},more={"arrival"}},
    ["Dungeon preparation"]={owner="Gear",preparation=true},
    ["Chat keywords"]={owner="Chat",extra="keywords",alert="Keyword"},
    ["Chat history"]={owner="Chat",extra="chat"},
    ["Guild notes"]={owner="Guild",extra="guild"},
    ["Recent groups"]={owner="Social",extra="groups"},
    ["Loot session"]={owner="Loot",keys={"recordHistory","showTime"},more={"historyLimit"}},
    ["Leveling session"]={owner="QoL",keys={"showXP","showToNext","showRested"},alert="Level up",advancedAlert=true},
    ["NPC rules"]={owner="Nameplates",designer=true},
    ["Important casts"]={owner="Nameplates",alert="Important cast"},
    Alerts={alert=true},
    Accessibility={fonts=true},
}

function FS.modules.Workbench:ShowViewSettings(view,category,advanced)
    local spec=T.viewSettings[view]
    local B=FS.Beginner
    if not spec or not B:Allowed() then return false end
    if advanced==nil then advanced=FS.db.setup.advancedModules==true end
    local entries={}
    local function refresh() self:ShowViewSettings(view,category,advanced) end
    local function action(icon,text,run)
        entries[#entries+1]={group="actions",icon=icon,text=text,run=run}
    end
    local function add(label,ref,key,values,changed,alert)
        local toggle,caption
        if values then caption=FS:OptionText(ref[key]) else toggle=not not ref[key] end
        entries[#entries+1]={group="options",text=label,toggle=toggle,value=caption,run=function()
            if not B:Allowed() then return end
            -- Untouched alert categories share defaults. Only allocate a
            -- profile-specific table when the user edits one of its fields.
            local target=alert and E:AlertOptions(category,true) or ref
            if values then
                local index=1
                for i,value in ipairs(values) do if value==target[key] then index=i%#values+1; break end end
                target[key]=values[index]
            else target[key]=not target[key] end
            if changed then changed() end
            FS.modules.Profiles:PersistCurrent()
            refresh()
        end}
    end
    if spec.keys then
        local module=FS.modules[spec.owner]
        local options={}
        for _,option in ipairs(module.options) do options[option.key]=option end
        local function include(keys)
            for _,key in ipairs(keys) do
                local option=options[key]
                if option then
                    local row={owner=spec.owner,key=key,ref=module:Data(),option=option,label=option.label}
                    entries[#entries+1]=B.OptionEntry(row,refresh)
                end
            end
        end
        include(spec.keys)
        if advanced and spec.more then include(spec.more) end
    end
    local extra=E:Data()
    if spec.extra=="discovery" then
        add(FS.L.M_TOOLHELP_TRACK_RARES,extra.discovery,"enabled",nil,function() E:SyncDiscovery() end)
        add(FS.L.M_TOOLHELP_INCLUDE_ELITES,extra.discovery,"elites")
        if advanced then add(FS.L.M_TOOLHELP_SHOW_PORTRAIT,extra.discovery,"portrait") end
    elseif spec.extra=="keywords" then
        add(FS.L.M_TOOLHELP_HIGHLIGHT_KEYWORDS,extra,"keywordsEnabled",nil,function() E:UpdateFilters() end)
    elseif spec.extra=="chat" then
        add(FS.L.M_TOOLHELP_CAPTURE_THIS_SESSION,extra,"captureChat",nil,function() E:UpdateFilters() end)
    elseif spec.extra=="guild" then
        add(FS.L.M_TOOLHELP_SHOW_PRIVATE_NOTES,extra,"showPrivateNotes")
    elseif spec.extra=="groups" then
        add(FS.L.M_TOOLHELP_REMEMBER_GROUP_MEMBERS,extra,"trackGroups",nil,function() E:GroupChanged() end)
    end
    if spec.alert==true then
        local categories=E.alertCategories
        local index=1
        for i,name in ipairs(categories) do if name==category then index=i; break end end
        category=categories[index]
        entries[#entries+1]={group="options",text="Notification type",value=category,
            help=FS.L.M_TOOLHELP_CHOOSE_A_NOTIFICATION_TYPE,run=function()
                self:ShowViewSettings(view,categories[index%#categories+1],advanced)
            end}
    else
        -- A selected row in other tools can contain an item or player name.
        -- It must never become a notification category.
        category=spec.alert
    end
    local showAlert=category and (advanced or not spec.advancedAlert)
    if showAlert then
        local alert=E:AlertOptions(category)
        add("Sound",alert,"sound",{"Silent","Bell","Ready","Warning"},nil,true)
        add(FS.L.M_TOOLHELP_SHOW_POPUP,alert,"popup",nil,nil,true)
        if advanced then
            add("Channel",alert,"channel",{"SFX","Master","Dialog"},nil,true)
            add(FS.L.M_TOOLHELP_KEEP_HISTORY,alert,"history",nil,nil,true)
        end
    end
    local function open()
        if not B:Allowed() then return end
        if not FS:IsModuleEnabled("Workbench") then B:ShowModule("Workbench"); return end
        self:Choose(view)
        return true
    end
    if spec.preparation and self.prepActivity then
        action("Target",FS.L.M_TOOLHELP_EDIT_TARGETS_FOR..self.prepActivity,function()
            if open() and self.prepActivity then self:Perform(2,"") end
        end)
    elseif spec.fonts then
        action("Book",FS.L.M_TOOLHELP_TEXT_FONTS,function() FS.Typography.scope="All modules"; FS.Typography:Show() end)
        if advanced then action("Palette","Theme Editor",function() FS.ThemeEditor:Show() end) end
    elseif spec.designer then
        action("Palette",FS.L.M_TOOLHELP_OPEN_NAMEPLATE_DESIGNER,function() FS.modules.Nameplates:ShowWindow() end)
    end
    action("Arrow",spec.preparation and not self.prepActivity and FS.L.M_TOOLHELP_CHOOSE_AN_ACTIVITY or FS.L.M_TOOLHELP_OPEN..view,open)
    if advanced and spec.owner then
        action("Sliders",B:Title(spec.owner)..FS.L.M_TOOLHELP_SETTINGS,function() B:ShowModule(spec.owner,true) end)
    end
    local f=B:Window("toolSettings",view..FS.L.M_TOOLHELP_SETTINGS)
    f.toolView,f.toolCategory,f.advanced=view,category,advanced
    local help=T.viewHelp[view]
    local detail=showAlert and spec.alert~=true and category or FS.L.M_TOOLHELP_CHANGES_SAVE_AUTOMATICALLY
    return B:Present(f,entries,help and help.summary and help.summary.."\n"..detail or detail)
end

local gatherHelp={summary="Gather routes · Select a route to preview it. Search by zone or material, or filter by profession.",select={2,3}}
function T:GetToolHelp(module)
    if module.name=="Workbench" and module:Data().view=="Route Library" and module.gatherFilter then return gatherHelp end
    if module.name=="GearAdvisor" and module:Data().view=="Gear check" then return module.checkHelp end
    if module.name=="LootFeed" and module.runsView then return module.runHelp end
    if module.name=="Combat" and module.historyView then return module.historyHelp end
    return (module.name=="Workbench" and self.viewHelp[module:Data().view]) or self.moduleHelp[module.name] or {}
end

local function positiveID(text)
    local id=tonumber(text)
    return T:Number(id) and id>0 and id%1==0
end

local moduleActions={
    Map=function(m,i,text) return i==1 or i==4 or (m.selected and m.selected.pin~=nil) end,
    Buffs=function(m,i,text) return i==1 and positiveID(text) or i==2 and m.selected and m:Data().reminders[m.selected.id]~=nil end,
    Cooldowns=function(m,i,text) return i==1 and positiveID(text) or i~=1 and m.selected~=nil end,
    Social=function(m,i) return i~=1 or m.selected and m.selected.name~=nil end,
    Guild=function(m,i) return i~=1 or m.selected and m.selected.name~=nil end,
    MinimapButtons=function(m,i) return i~=2 or m.selected~=nil end,
    Bindings=function(m,i) return i==3 or m.selected~=nil end,
    QoL=function(m,i,text) return i~=1 or text:find("%S")~=nil and not InCombatLockdown() end,
    AuctionHouse=function(m,i,text)
        if i==1 then
            local id,count=text:match("^(%d+)%s*(%d*)$")
            return positiveID(id) and (count=="" or tonumber(count)>0 and tonumber(count)<=100000)
        end
        if i==2 then return m.selected and m:Data().shopping[m.selected.id]~=nil end
        if i==3 then return m.open==true end
        return m.open and m.selected~=nil
    end,
    Mail=function(m,i)
        return (i==3 and m.collecting) or (i~=3 and m.atMailbox and not m.collecting
            and (i==2 and (m.window.visibleRows or 0)>0 or m.selected~=nil))
    end,
    Loot=function(m,i)
        local row=m.selected
        if not row or not row.roll or not m.rolls[row.roll] then return false end
        return i==3 or i==1 and row.need or i==2 and row.greed
    end,
    GearAdvisor=function(m,i,text) return i~=2 or m:Data().view=="Weights" and m.selected and m.selected.stat and T:Number(tonumber(text)) end,
    Professions=function(m,i)
        if i==1 then return m.materials or m.levelRoute~=nil end
        if i==2 then return m.selected~=nil or m.planRecipe~=nil or m.levelRoute~=nil end
        if i==3 then return m.planRecipe~=nil or m.levelRoute~=nil end
        return true
    end,
}

function FS.modules.Workbench:ActionAvailable(index)
    local view,r=self:Data().view,self.selected
    if view==FS.DungeonProgress.view and index==2 then return self.progressKey~=nil or r~=nil end
    if view=="Smart Farming" then return r~=nil or self.farmInstance~=nil and index==4 end
    if view=="Guild Tools" then return FS.GuildTools:Available(self,index,r) end
    local text=self.window and self.window.input:GetText():match("^%s*(.-)%s*$") or ""
    local data=E:Data()
    if view=="Dungeon preparation" then return self.prepActivity~=nil or index==1 and (text~="" or r~=nil) end
    if view=="Profiles" then
        if index==4 then return true end
        if index==1 then return r and (r.kind=="export" or r.kind=="import" or r.kind=="profile" or r.kind=="backup") end
        if index==2 then return r and (r.kind=="profile" or r.kind=="backup") end
        return r and (r.kind=="profile" or r.kind=="assignment")
    end
    if view=="Next steps" then
        if index==1 then return r and (r.module~=nil or r.view~=nil) end
        if index==2 or index==4 then return r and r.goal~=nil end
    end
    if view=="Dungeon & Raid Journal" and index==2 then return self.journalInstance~=nil or r and r.instance~=nil end
    if view=="Waypoint queue" then
        if index==1 then
            if r and r.kind=="pin" then return not E.gathering and #data.waypointQueue<50 end
            return #data.waypointQueue>0
        end
        if index==2 then return not E.gathering and r and r.kind=="queue" and r.index>1 end
        if index==3 then return not E.gathering and ((r and r.kind=="queue") or E.queueActive or FS.modules.Map.destination~=nil) end
    elseif view=="Gathering runs" then
        if index==1 then return not E.gathering and r and r.kind=="gathering-route" end
        if index==2 then return E.gathering~=nil end
        if index==3 then return r and r.run~=nil end
    elseif view=="Route Library" then
        if self.gatherFilter then
            return index==1 or index==4 or r and r.kind=="gather-preset" and not E.gathering
        end
        if index==1 then return text~="" and #data.waypointQueue>0 end
        if index==2 then return r and (r.kind=="route" or r.kind=="route-recommendations") end
        if index==3 then return r and (r.name~=nil or r.kind=="route-import" or r.kind=="route-gathering" or r.kind=="route-waypoints") end
        if index==4 then return true end
    elseif view=="Trainer preview" then
        if index==2 then return not self.training and #self.rows>0 end
        if index==3 then return self.training~=nil end
    elseif view=="Chat history" then
        if index>1 then return #E.chat>0 end
    elseif view=="Rare sightings" then return index~=3 or r and r.sighting~=nil
    elseif view=="Notification Center" then return index~=2 or #E.notifications>0
    elseif view=="Buyback" then return index~=1 or FS.modules.Vendor.merchantOpen and r~=nil
    elseif view=="NPC rules" and index==1 then return positiveID(text) or E:NPCID("target")~=nil
    elseif view=="Important casts" and index==1 then return positiveID(text)
    elseif view=="Chat keywords" and index==1 then return #text>=2 and #text<=64
    elseif view=="Layout presets" and index==1 then return text~=""
    elseif view=="Settings" or view=="Favorites" then
        if index==2 then return r and (type(r.ref[r.key])=="boolean" or r.option.values~=nil or r.option.min~=nil) end
    end
    return true
end

function FS.modules.Workbench:UpdateActionLabels()
    local view,r=self:Data().view,self.selected
    local buttons=self.window.actionButtons
    if view==FS.InstanceAssistant.view then
        buttons[1]:SetText(r and r.upgrade and "Pin to BiS" or "Open")
    elseif view=="Gear Planner" then
        buttons[4]:SetText(r and "Pin to BiS" or FS.L.WORD_GEAR_ADVISOR)
    elseif view=="Guild Tools" and self.guildPage=="preview" then
        buttons[1]:SetText(FS:Tr(self.window.search:GetText()=="" and "GUILD_CONFIRM" or "GUILD_CLEAR_SEARCH"))
    elseif view=="Waypoint queue" then
        buttons[1]:SetText(r and r.kind=="pin" and FS.L.M_TOOLHELP_ADD_STOP or FS.L.M_TOOLHELP_START_ROUTE)
        buttons[3]:SetText(r and r.kind=="queue" and FS.L.M_TOOLHELP_REMOVE_STOP or FS.L.M_TOOLHELP_STOP_NAVIGATION)
    elseif view=="Dungeon preparation" and not self.prepActivity then
        buttons[1]:SetText(self.window.input:GetText()~="" and FS.L.M_TOOLHELP_CREATE_OPEN_ACTIVITY or FS.L.M_TOOLHELP_OPEN_ACTIVITY)
    elseif view=="Route Library" and not self.gatherFilter then
        buttons[2]:SetText(r and r.kind=="route-recommendations" and FS.L.M_TOOLHELP_BROWSE_GUIDES or FS.L.M_TOOLHELP_LOAD_ROUTE)
        buttons[3]:SetText(r and r.name and FS.L.M_TOOLHELP_SHARE_ROUTE or r and r.kind=="route-gathering" and FS.L.WORD_GATHERING_RUNS or FS.L.M_TOOLHELP_IMPORT_ROUTE)
        buttons[4]:SetText(r and r.name and FS.L.M_WORKBENCH_MANAGE_ROUTE_2 or "Gather routes")
    end
end

local function brief(value)
    value=T:Text(value):gsub("\n+"," ")
    if #value<=112 then return value end
    return (value:sub(1,109):match("^(.*)%s") or value:sub(1,109)).."..."
end

function T:UpdateToolControls(module,count,pages)
    local f=module.window
    if not f or not f:IsShown() or f.fsChangingView then return end
    local help=self:GetToolHelp(module)
    if module.name=="Workbench" then FS.Statistics:Paint(module) end
    if module.UpdateActionLabels then module:UpdateActionLabels() end
    f.heading:SetText(module.name=="Workbench" and FS:OptionText(module:Data().view) or module.title)
    f.summary:SetText(help.summary or module.title)
    H:SetHelp(f.summary,module.description)
    local status=module.noticeUntil and GetTime()<module.noticeUntil and module.notice or module.status
    f.status:SetText(brief(status))
    H:SetHelp(f.status,status)
    local input=help.input
    local placeholder=help.placeholder
    if module.name=="Workbench" and module:Data().view=="Dungeon preparation" and module.prepActivity then input=nil end
    if module.name=="GearAdvisor" then input=module:Data().view=="Weights" and FS.L.M_TOOLHELP_STAT_WEIGHT or nil end
    if module.name=="Professions" and module.recipeView==5 then input=FS.L.M_TOOLHELP_SKILL_RANGE; placeholder="e.g. 75 150" end
    f.input:SetShown(input~=nil)
    f.inputLabel:SetShown(input~=nil)
    f.inputLabel:SetText(input or "")
    f.inputHint:SetText(placeholder or "")
    f.inputHint:SetShown(f.input:GetText()=="")
    f.searchHint:SetShown(f.search:GetText()=="")
    if count then
        local empty=count==0
        f.emptyTitle:SetShown(empty); f.emptyText:SetShown(empty)
        f.emptyAction:SetShown(empty and help.start~=nil and f.search:GetText()=="")
        f.emptyTitle:SetText(f.search:GetText()~="" and FS.L.M_TOOLHELP_NO_MATCHES or help.empty or FS.L.M_TOOLHELP_NOTHING_HERE_YET)
        f.emptyText:SetText(f.search:GetText()~="" and FS.L.M_TOOLHELP_TRY_ANOTHER_SEARCH_OR_CLEAR_THE or help.hint or FS.L.M_TOOLHELP_USE_AN_ACTION_BELOW_TO_GET)
        f.emptyAction:SetText(help.startLabel or FS.L.M_TOOLHELP_GET_STARTED)
        f.previous:SetEnabled((module.page or 1)>1)
        f.next:SetEnabled((module.page or 1)<pages)
        f.previous:SetShown(pages>1); f.next:SetShown(pages>1); f.pageLabel:SetShown(pages>1)
    end
    for i,button in ipairs(f.actionButtons) do
        local available=true
        for _,index in ipairs(help.select or {}) do if index==i and not module.selected then available=false end end
        if module.ActionAvailable then available=available and module:ActionAvailable(i) end
        if moduleActions[module.name] then available=available and moduleActions[module.name](module,i,f.input:GetText()) end
        button:SetEnabled(not not available)
        H:SetHelp(button,available and button:GetText() or FS.L.M_TOOLHELP_SELECT_AN_ENTRY_FIRST_OR_COMPLETE)
    end
    f.toolSettings:SetShown(module.name~="Workbench" or self.viewSettings[module:Data().view]~=nil)
end
