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
    Combat = "damage meter dps hps healing",
    Quests = "quest tracker objectives questlog",
    LootFeed = "loot notifications loot in combat",
    Vendor = "sell greys gray items junk repair",
}

-- Basic is an allow-list. A new advanced option must never appear here just
-- because its internal key happens to sort before an everyday setting.
local basicOptions = {
    Bags = {"showNewLoot", "showCooldowns", "showEmpty", "openAtMerchant"},
    Vendor = {"showPanel", "confirmRepair", "report"},
    Gear = {"showButton", "warn"},
    UnitFrames = {"showPet", "showFocus", "showParty", "showRaid"},
    ActionBars = {"menu", "mouseover", "fade"},
    Nameplates = {"enemies", "friendlyPlayers", "friendlyNPCs", "showCast"},
    Character = {},
    Map = {"navigation", "minimapStyle", "trail", "autoQuest"},
    Quests = {"tracker", "minimap", "worldMap", "nearby"},
    Loot = {"showRolls", "showRollTime", "showHistory", "newestFirst"},
    LootFeed = {"items", "money", "showInCombat", "visible"},
    Buffs = {"showBuffs", "showDebuffs", "showDuration", "showEnchants"},
    Cooldowns = {"strip", "showReady", "showCharges", "knownOnly"},
    Combat = {"metric", "session", "showRates", "swingTimer"},
    Professions = {"craftableOnly", "showCounts", "missingOnly", "sort"},
    AuctionHouse = {"tooltips", "countBank", "showDates", "sort"},
    Chat = {"fontSize", "timestamps", "fade", "styleTabs"},
    Social = {"onlineOnly", "onlineFirst", "showLevel", "showZone"},
    Guild = {"onlineOnly", "showRank", "showLevel", "showZone"},
    QoL = {"showXP", "showRested", "showToNext", "showQuestTip"},
    Bank = {"showEmpty", "customWindow", "customGuildWindow"},
    Bindings = {},
    Mail = {"showExpiry", "sort", "styleWindow"},
    MinimapButtons = {"showNames", "columns", "iconSize"},
    GearAdvisor = {"role", "tooltips", "ratingChanges", "showAll"},
    TalentAdvisor = {"goal", "library", "nativeHighlights"},
}

function B:Title(name)
    local card = FS.window and FS.window.cards[name]
    return card and card.heading:GetText() or FS.modules[name].title or name
end

function B:Allowed()
    return FS.modules.Profiles:Allowed()
end

local sectionByKey = {
    moduleWindow = "modules", moduleReset = "modules", directoryWindow = "modules",
    searchWindow = "settings", recoveryWindow = "settings", petHelp = "settings",
    characterOverview = "tools", toolSettings = "library", afkSettings = "library",
}
local pageSymbols = {
    directoryWindow="Layers", searchWindow="Search", recoveryWindow="Reset",
    moduleReset="Reset", petHelp="Help", characterOverview="User", toolSettings="Sliders",
}
local function position(r,x,y)
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT",x,-y)
end
local function symbol(t,name)
    t:SetTexture("Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"..name..".png")
    FS.Eclipse:TintIcon(t,FS.Themes:Palette().accent,name)
end

function B:Window(key, title)
    local f = self[key]
    if not f then
        f = CreateFrame("Frame", "ForeverSuiteBeginner" .. key, UIParent, "BackdropTemplate")
        self[key] = f
        f.fsBeginnerKey = key
        f.fsThemeTransparent=true
        f:SetSize(900, 520)
        f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f.symbol=f:CreateTexture(nil,"ARTWORK")
        f.symbol:SetSize(26,26); position(f.symbol,24,21)
        f.title = H:Label(f, title, 64, -20, 556,"ForeverSuiteFontLarge")
        f.description = H:Label(f, "", 24, -62, 852,"ForeverSuiteFontNormal")
        f.description:SetTextColor(.69,.7,.8)
        f.back = H:Button(f, FS.L.M_BEGINNER_BACK_TO_CONTROL_CENTER, 632, -16, 244, function()
            FS:ClearEmbedded(true)
        end)
        f.rows = {}
        UISpecialFrames[#UISpecialFrames + 1] = f:GetName()
        f:Hide()
    end
    f.title:SetText(title)
    return f
end

local function activate(row)
    if row.action then FS:SettingAction(row.action) end
end
local function makeEntry(f)
    local row=CreateFrame("Button",nil,f,"BackdropTemplate")
    row:EnableMouse(true)
    row:SetSize(852,44)
    FS.Eclipse:StyleButton(row)
    FS.Widgets:ClickOnce(row,activate,{noHighlight=true,noFlash=true})
    row.caption=H:Label(row,"",16,0,500,"ForeverSuiteFontNormal")
    row.caption.fsFace=FS.boldFont; FS:ApplyFont(row.caption,14)
    row:SetFontString(row.caption)
    row.symbol=row:CreateTexture(nil,"ARTWORK")
    row.symbol:SetSize(18,18); row.symbol:SetPoint("LEFT",16,0)
    return row
end

-- Keep actions, switches and values in distinct columns, including large text.
local function renderEntry(row,entry,width)
    local hasValue=entry.value~=nil and entry.toggle==nil
    local hasIcon=entry.icon~=nil
    local left=hasIcon and 46 or 16
    local right=entry.toggle~=nil and 62 or hasValue and math.floor(width*.33)+18 or 43
    local copyWidth=width-left-right
    row:SetWidth(width)
    row.action=entry.run
    row:SetEnabled(entry.enabled~=false)
    row:SetAlpha(entry.enabled==false and .68 or 1)
    H:SetHelp(row,entry.help)
    FS.Eclipse:Toggle(row,entry.toggle)
    row.symbol:SetShown(hasIcon)
    if hasIcon then symbol(row.symbol,entry.icon) end
    if row.value then row.value:Hide() end
    if row.arrow then row.arrow:Hide() end
    local minHeight=44
    if hasValue then
        if not row.value then
            row.value=H:Label(row,"",0,0,180,"ForeverSuiteFontNormal")
            row.value:ClearAllPoints(); row.value:SetPoint("RIGHT",-16,0)
            row.value:SetJustifyH("RIGHT")
        end
        row.value:SetText(tostring(entry.value))
        row.value:SetTextColor(FS.Themes:Accent())
        minHeight=math.max(minHeight,H:TextHeight(row.value,right-20,3)+18)
        row.value:Show()
    elseif entry.toggle==nil and entry.run and entry.enabled~=false then
        if not row.arrow then
            row.arrow=row:CreateTexture(nil,"ARTWORK")
            row.arrow:SetSize(15,15); row.arrow:SetPoint("RIGHT",-16,0)
        end
        symbol(row.arrow,"Chevron"); row.arrow:Show()
    end
    row:SetText(entry.text)
    row.caption:SetTextColor(.94,.93,1)
    local body=H:TextHeight(row.caption,copyWidth,3)
    if entry.sub and entry.sub~="" then
        if not row.sub then
            row.sub=H:Label(row,"",0,0,copyWidth)
            row.sub:SetTextColor(.69,.7,.8)
        end
        row.sub:SetText(entry.sub)
        position(row.sub,left,body+14)
        body=body+4+H:TextHeight(row.sub,copyWidth,3)
        row.sub:Show()
        position(row.caption,left,10)
    else
        if row.sub then row.sub:Hide() end
        row.caption:ClearAllPoints(); row.caption:SetPoint("LEFT",left,0)
    end
    row.caption:SetJustifyH("LEFT")
    row:SetHeight(math.max(minHeight,body+20))
    row:Show()
    return row:GetHeight()
end

function B:Present(f, entries, description)
    if not self:Allowed() then return false end
    local key=f.fsBeginnerKey
    local form=key=="moduleWindow" or key=="toolSettings" or key=="afkSettings"
    local section = sectionByKey[key] or (FS.window and FS.window.workspacePage) or "modules"
    f.fsFontModule=f.owner or "Core"
    FS:FontTree(f)
    if form then
        f.title.fsFace=FS.boldFont; FS:ApplyFont(f.title,19)
        FS:ApplyFont(f.description,14)
        FS.Eclipse:StyleButton(f.back,"Home")
    end
    symbol(f.symbol,f.owner and FS.Eclipse:ModuleIcon(f.owner) or pageSymbols[key] or "Sliders")
    f.description:SetText(description)
    local y = 16+math.max(H:TextHeight(f.title,556,2)+4,H:FitButton(f.back,2,36))+14
    position(f.description,24,y)
    y = y + H:TextHeight(f.description, 852, 6) + 18
    if f.search then
        f.search:SetWidth(852)
        position(f.search,24,y)
        local _,size=f.search:GetFont(); f.search:SetHeight(math.max(38,(size or 14)+12))
        y=y+f.search:GetHeight()+14
    end
    if f.LayoutFilters then y=f:LayoutFilters(y) end
    local i=1
    while i<=#entries do
        local entry=entries[i]
        -- Pair controls of the same kind. Keep a single action full width.
        local paired=form and entry.group and entries[i+1] and entry.group==entries[i+1].group
        local count=paired and 2 or 1
        local height=0
        if form and i>1 and entry.group~=entries[i-1].group then y=y+10 end
        for n=i,i+count-1 do
            local row=f.rows[n] or makeEntry(f)
            f.rows[n]=row
            position(row,24+(n-i)*432,y)
            height=math.max(height,renderEntry(row,entries[n],paired and 420 or 852))
        end
        for n=i,i+count-1 do f.rows[n]:SetHeight(height) end
        y=y+height+9
        i=i+count
    end
    for index=#entries+1,#f.rows do
        local row=f.rows[index]
        row.action=nil; row:Hide()
    end
    f:SetHeight(y+16)
    FS.settingsScreen=f
    GameTooltip:Hide()
    -- Updating search results must not hide the focused edit box between keystrokes.
    if FS.window and FS.window.embeddedPage==f and FS.window:IsShown() and f:IsShown() then
        FS:LayoutConfigText()
        if f.search then FS:ScrollConfig(0) end
    else FS:ShowEmbedded(f, section) end
    return true
end

function B:Options(name)
    local byKey = {}
    for _, row in ipairs(FS.Extensions:SettingsIndex(name)) do
        if row.owner == name and row.key ~= "" and row.key ~= "enabled" then
            local value = row.ref[row.key]
            if type(value) == "boolean" or row.option.values or row.option.min then
                byKey[row.key] = row
            end
        end
    end
    local result = {}
    for _, key in ipairs(basicOptions[name] or {}) do
        if byKey[key] then result[#result + 1] = byKey[key] end
    end
    return result
end

function B:ChangeOption(row)
    if not self:Allowed() then return false end
    if row.owner=="Map" and row.key=="navigation" and not FS.Compatibility:RequestWaypointToggle() then return false end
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
    elseif not FS.Compatibility:ToggleWindowOption(row.owner,row.key) then row.ref[row.key] = not current end
    local module = FS.modules[row.owner]
    if module.SettingsChanged then module:SettingsChanged() end
    FS.modules.Profiles:PersistCurrent()
    FS:RefreshConfig()
    return true
end

-- Keep related controls in one place without tying their enable flags,
-- per-character providers or profile settings together.
local related={}
for _,group in ipairs({
    {"Bags","Bank","Vendor"}, {"Map","MinimapButtons","Quests"},
    {"Loot","LootFeed"}, {"Gear","GearAdvisor","TalentAdvisor"},
    {"UnitFrames","Nameplates","Buffs"}, {"ActionBars","Bindings","Cooldowns"},
    {"Chat","Social","Guild"},
}) do
    for _,key in ipairs(group) do related[key]=group end
end
local function moduleTabs(f,y)
    local group=related[f.owner]
    local count=group and #group or 0
    if not f.related then f.related={} end
    for i=count+1,#f.related do f.related[i]:Hide() end
    if count==0 then return y end
    local width,height=864/count,36
    for i,key in ipairs(group) do
        local b=f.related[i]
        if not b then
            b=H:Button(f,"",0,0,width-12,function(btn)
                if btn.moduleKey~=f.owner then B:ShowModule(btn.moduleKey,f.advanced==true) end
            end)
            f.related[i]=b
        end
        b.moduleKey=key
        b:SetWidth(width-12); position(b,24+(i-1)*width,y)
        b:SetText(B:Title(key))
        FS.Eclipse:StyleButton(b,FS.Eclipse:ModuleIcon(key))
        FS.Eclipse:Selected(b,key==f.owner)
        height=math.max(height,H:FitButton(b,2,36))
        b:Show()
    end
    for i=1,count do f.related[i]:SetHeight(height) end
    return y+height+14
end
-- The preference is account-wide, like the tour. Deep links from search can
-- open a specific advanced control without changing the player's default.
function B:ModeContext(center)
    local page=center.embeddedPage
    if not page then
        -- All six navigation pages share the saved choice. A direct link
        -- to Quick Settings can show the full list for this visit only.
        local quick=center.section=="tools" and center.quickSettingsView
        return nil,quick==true or FS.db.setup.advancedModules==true
    end
    if page==self.toolSettings or page==self.afkSettings then return nil,page.advanced==true end
    local name=page==self.moduleWindow and page.owner or page.fsSettingsName
    if name and basicOptions[name] then return name,page~=self.moduleWindow end
end
function B:RefreshOpenSettings(center,advanced)
    local page=center.embeddedPage
    if not page then return end
    local name,current=self:ModeContext(center)
    if advanced==nil then advanced=current end
    if name then return self:ShowModule(name,advanced) end
    if page==self.toolSettings then
        return FS.modules.Workbench:ShowViewSettings(page.toolView,page.toolCategory,advanced)
    end
    if page==self.afkSettings then return FS.AFK:Settings(advanced) end
end
function B:ChooseMode(advanced)
    if not self:Allowed() then return end
    local center=FS.window
    local _,current=self:ModeContext(center)
    if current==nil then return end
    center.quickSettingsView=nil
    -- Keep the existing saved preference. Filters belong to the current view.
    if (FS.db.setup.advancedModules==true)~=advanced then
        center.libraryFilter=nil
        center.searchFilter=nil
        center.libraryReturnOffset=nil
        center.sectionScrollOffsets.tools=nil
        center.sectionScrollOffsets.library=nil
        center.sectionScrollOffsets.widgets=nil
        center.sectionScrollOffsets.profiles=nil
    end
    FS.db.setup.advancedModules=advanced
    if current~=advanced then
        if center.embeddedPage then return self:RefreshOpenSettings(center,advanced) end
        if center.section~="modules" then center.scrollOffset=0 end
    end
    FS:LayoutConfigText()
end

local function enableEntry(name,advanced)
    return {text="Enable "..B:Title(name),icon="Layers",toggle=FS:IsModuleEnabled(name),run=function()
        if not B:Allowed() then return end
        if FS:SetModuleEnabled(name,not FS:IsModuleEnabled(name))==false then return end
        FS.modules.Profiles:PersistCurrent()
        if advanced then FS:LayoutConfigText() else B:ShowModule(name,false) end
    end}
end
local simpleLabels={
    Bags={openAtMerchant=FS.L.M_BAGS_OPEN_BAGS_AT_MERCHANTS},
    Vendor={showPanel=FS.L.M_BAGS_SHOW_VENDOR_WINDOW,confirmRepair=FS.L.M_BAGS_CONFIRM_EXPENSIVE_REPAIRS},
}
function B.OptionEntry(row,after)
    local value=FS.Compatibility:WindowOption(row.owner,row.key,row.ref[row.key])
    local label=simpleLabels[row.owner] and simpleLabels[row.owner][row.key] or row.label
    local item={text=label,group="options",help=B:OptionHelp(row.owner,row.key,row.option),run=function()
        local panel=FS.window.embeddedPage
        if B:ChangeOption(row) and FS.window.embeddedPage==panel then after() end
    end}
    if type(value)=="boolean" then item.toggle=value
    else item.value=row.option.format and row.option.format(value) or FS:OptionText(tostring(value)) end
    return item
end
local function action(entries,text,icon,run,enabled)
    entries[#entries+1]={text=text,icon=icon,group="actions",run=run,enabled=enabled}
end
local function openModule(entries,name)
    local module=FS.modules[name]
    if not module.ShowWindow then return end
    action(entries,module.openLabel or FS.L.M_BEGINNER_OPEN..B:Title(name),"Arrow",function()
        if not B:Allowed() or not FS:IsModuleEnabled(name) then return end
        if module.settingsAction then module:settingsAction() else module:ShowWindow() end
    end,FS:IsModuleEnabled(name))
end
local function extraActions(entries,name,advanced)
    if name=="Bindings" then
        action(entries,FS.L.M_ACTIONBARS_QUICK_KEYBIND_MODE,"Keyboard",function()
            FS.modules.Bindings:OpenQuickBindings()
        end,FS:IsModuleEnabled(name))
    elseif name=="Map" or name=="Nameplates" and not advanced then
        action(entries,FS.L.M_BEGINNER_CHOOSE_WHICH_ADDON_MANAGES_THIS,"Settings",function()
            FS.Compatibility:Show(name=="Map" and "waypoints" or "nameplates")
        end)
    elseif name=="Quests" and not advanced then
        action(entries,"Open guides","Compass",function() FS.Workspace:OpenGuide(nil) end)
    elseif name=="Quests" then
        for _,guide in ipairs(FS.Workspace.guides) do
            action(entries,guide.text,FS.Eclipse:ModuleIcon(guide.icon),guide.run)
        end
    end
    local group=FS.Compatibility:ModuleConflict(name)
    if group and (advanced or FS.Compatibility:ModuleConflictStatus(name)) then
        action(entries,"Addon conflicts","Layers",function() FS.Compatibility:ShowConflicts(false,group.key) end)
    end
end

function B:ShowModule(name,advanced)
    if not FS.modules[name] or not self:Allowed() then return false end
    if name=="Profiles" then return FS:ShowWorkspacePage("profiles") end
    if advanced==nil then advanced=FS.db.setup.advancedModules==true end
    if advanced and basicOptions[name] then return FS:ConfigureModule(name) end
    FS:CreateConfigWindow()
    local f=self:Window("moduleWindow",self:Title(name)..FS.L.M_BEGINNER_SETTINGS)
    f.owner=name
    f.LayoutFilters=moduleTabs
    local enabled=FS:IsModuleEnabled(name)
    local entries={enableEntry(name,false)}
    local function refresh() self:ShowModule(name,false) end
    for _,row in ipairs(self:Options(name)) do entries[#entries+1]=B.OptionEntry(row,refresh) end
    if name~="Nameplates" then openModule(entries,name) end
    if name=="Character" then
        action(entries,FS.L.M_CHARACTER_MOVE_FRAMES,"Layout",function() FS.Layout:Start() end,enabled)
    elseif name=="ActionBars" then
        action(entries,FS.L.M_BEGINNER_MOVE_GAME_ACTION_BARS,"Layout",function() FS.modules.ActionBars:OpenNativeLayout() end,enabled)
    elseif not basicOptions[name] then
        action(entries,FS.L.M_BEGINNER_MORE_OPTIONS,"Sliders",function() FS:ConfigureModule(name) end)
    end
    extraActions(entries,name,false)
    local status=enabled and FS.L.M_BEGINNER_CHANGES_ARE_SAVED_AUTOMATICALLY or FS.L.M_BEGINNER_ENABLE_THIS_MODULE_TO_SEE_ITS
    status=FS.Compatibility:ModuleConflictStatus(name) or status
    if name=="Nameplates" then status=FS.Compatibility:NameplateStatus() end
    return self:Present(f,entries,(self.help[name] or self:Title(name)).."\n"..status)
end

-- Some tools store their switches outside the module's own options array.
-- Keep these alongside the full forms, using the same profile references.
local extraKeys={
    Chat={captureChat=true,keywordsEnabled=true}, Social={trackGroups=true},
    Guild={showPrivateNotes=true}, Combat={recapTracking=true},
}
local function extraEntries(name)
    local entries={}
    local wanted=extraKeys[name]
    if wanted then
        for _,row in ipairs(FS.Extensions:SettingsIndex(name)) do
            if wanted[row.key] then
                entries[#entries+1]=B.OptionEntry(row,function()
                    if name=="Social" then FS.Extensions:GroupChanged() end
                    FS.window.advancedBar.entries=nil
                    FS:LayoutConfigText()
                end)
            end
        end
    end
    if name=="Bags" or name=="Gear" or name=="Vendor" then openModule(entries,name) end
    extraActions(entries,name,true)
    action(entries,FS.L.M_BEGINNER_TEXT_AND_FONTS_FOR_THIS_MODULE,"Book",function()
        FS.Typography.scope=name
        FS.Typography:Show()
    end)
    if B:CanResetModule(name) then
        action(entries,FS.L.M_BEGINNER_RESET..B:Title(name),"Reset",function() B:ConfirmModuleReset(name,true) end)
    end
    return entries
end

-- The same tab strip and enable switch follow the heading on both kinds
-- of form. Keep them out of automatic control discovery in ThemeSettings.
function B:AdvancedTop(page,y)
    local center=FS.window
    if not center or center.embeddedPage~=page then return y end
    local name=page.fsSettingsName
    if not basicOptions[name] then return y end
    local bar=center.advancedBar
    if not bar then
        bar=CreateFrame("Frame",nil,center.bodyContent)
        center.advancedBar=bar
        bar.advanced=true
        bar.toggle=makeEntry(bar)
        bar.footer=CreateFrame("Frame",nil,center.bodyContent)
        bar.footer.rows={}
    end
    if bar.owner~=name or bar.page~=page then
        bar.owner,bar.page=name,page
        bar.enable=enableEntry(name,true)
        bar.entries=nil
    end
    position(bar,0,4+y)
    local height=moduleTabs(bar,0)
    bar.toggle:SetShown(name~="Nameplates")
    if name~="Nameplates" then
        bar.enable.toggle=FS:IsModuleEnabled(name)
        position(bar.toggle,24,height)
        height=height+renderEntry(bar.toggle,bar.enable,852)+14
    end
    bar:SetFrameLevel(page:GetFrameLevel()+1)
    bar:SetSize(900,height); bar:Show()
    return y+height
end
function B:AdvancedBottom(center,name,page)
    local bar=center.advancedBar
    if not bar then return end
    if not name or bar.page~=page or bar.owner~=name then
        if bar.page then
            bar:Hide(); bar.footer:Hide()
            bar.page,bar.db,bar.entries=nil,nil,nil
            for _,row in ipairs(bar.footer.rows) do row.action=nil end
        end
        return
    end
    local enabled=FS:IsModuleEnabled(name)
    if not bar.entries or bar.enabled~=enabled or bar.db~=FS.db then
        bar.entries=extraEntries(name)
        bar.enabled,bar.db=enabled,FS.db
    end
    if name~="Nameplates" then FS.Eclipse:Toggle(bar.toggle,enabled) end
    local footer=bar.footer
    local bottom=4+page:GetHeight()
    position(footer,0,bottom)
    local height=4
    local entries=bar.entries
    for i=1,#entries,2 do
        local pairHeight=0
        for j=i,math.min(i+1,#entries) do
            local row=footer.rows[j] or makeEntry(footer)
            footer.rows[j]=row
            position(row,24+(j-i)*432,height)
            pairHeight=math.max(pairHeight,renderEntry(row,entries[j],entries[i+1] and 420 or 852))
        end
        for j=i,math.min(i+1,#entries) do footer.rows[j]:SetHeight(pairHeight) end
        height=height+pairHeight+9
    end
    for i=#entries+1,#footer.rows do footer.rows[i].action=nil; footer.rows[i]:Hide() end
    footer:SetSize(900,height); footer:Show()
    return bottom+height+12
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
    {text = "Addon conflicts", words = "other addons compatibility overlap choose provider conflicts", run = function() FS.Compatibility:ShowConflicts(false) end},
    {text = "Advanced tools", words = "more tools workbench",run = function() FS.modules.Workbench:ShowWindow() end},
    {text = "Module directory", words = "what's included list features",run = function() B:ShowDirectory(false) end},
    {text = FS.L.M_BEGINNER_CHOOSE_WAYPOINT_OR_NAMEPLATE_ADDONS, words = FS.L.M_BEGINNER_RESTEDXP_ZYGOR_PLATER_PLATYNATOR_ADDONS_COMPATIBIL, run = function() FS.Compatibility:Show() end},
}
for _,guide in ipairs(FS.Workspace.guides) do B.tasks[#B.tasks+1]=guide end

function B:Matches(text, query)
    text = text:lower()
    for token in query:lower():gmatch("%S+") do
        if not text:find(token, 1, true) then return false end
    end
    return true
end

function B:FindSettings(query,settings)
    local results = {}
    for _, task in ipairs(self.tasks) do
        if self:Matches(task.text .. " " .. task.words, query) then results[#results + 1] = task end
    end
    for _, row in ipairs(settings or FS.Extensions:SettingsIndex()) do
        if self:Matches(row.text, query) then
            local result = {text = row.text, row = row}
            result.run = function()
                if row.owner == "Typography" then FS.Typography.scope="All modules"; FS.Typography:Show()
                elseif row.id == "Workbench:nativeWindows" then FS:ShowGameWindowSettings()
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
        FS.Eclipse:Surface(f,"window"); f:SetWidth(620); f:SetPoint("CENTER")
        f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
        local logo=f:CreateTexture(nil,"ARTWORK")
        logo:SetTexture(FS.logo); logo:SetSize(230,60); logo:SetPoint("TOPLEFT",20,-12)
        f.heading=H:Label(f,FS.L.M_BEGINNER_WELCOME_TO_FOREVERSUITE,24,-84,572,"ForeverSuiteFontLarge")
        f.description=H:Label(f,FS.L.M_BEGINNER_TAKE_A_SHORT_TOUR_OF_THE,24,0,572)
        f.start=H:Button(f,FS.L.M_BEGINNER_START_FOREVERSUITE_TOUR,24,0,276,function()
            if self:ShowTour(1) then self.firstRunTour=true end
        end)
        f.skip=H:Button(f,FS.L.M_BEGINNER_SKIP_FOREVERSUITE_TOUR,320,0,276,function()
            if self:Allowed() and FS.Installer:Show() then FS.db.setup.tourDismissed=true end
        end)
    end
    FS.Eclipse:Selected(f.start,true)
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
        FS.Eclipse:Surface(f,"window")
        f:SetSize(620, 230)
        -- Keep the tour above the dashboard and its scroll content.
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f.heading = H:Label(f, "", 20, -18, 580, "ForeverSuiteFontLarge")
        f.text = H:Label(f, "", 20, -54, 580)
        f.skip = H:Button(f, FS.L.M_BEGINNER_SKIP, 20, -150, 170, function() self:EndTour(false) end)
        f.dismiss = H:Button(f, FS.L.M_BEGINNER_DO_NOT_SHOW_AGAIN, 210, -150, 200, function() self:EndTour(true) end)
        f.next = H:Button(f, FS.L.M_BEGINNER_NEXT, 430, -150, 170, function()
            if self.tourStep == #tour then FS.db.setup.tourCompleted = true; self:EndTour(false)
            else self:ShowTour(self.tourStep + 1) end
        end)
        f.highlight=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
        f.highlight:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=2})
        f.highlight:EnableMouse(false)
        f.highlight:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetFrameLevel(f.highlight:GetFrameLevel()+1)
        f:SetScript("OnHide",function() f.highlight:Hide(); self.firstRunTour=nil end)
        FS.window:HookScript("OnHide",function() f:Hide() end)
        f:Hide()
        UISpecialFrames[#UISpecialFrames + 1] = f:GetName()
    end
    FS.Eclipse:Selected(f.next,true)
    f.highlight:SetBackdropBorderColor(FS.Themes:Accent())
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
