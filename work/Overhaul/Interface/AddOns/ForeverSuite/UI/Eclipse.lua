local _,FS=...
local E,W,T=FS.Eclipse,FS.Workspace,FS.Tools
local root="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\"
local white="Interface\\Buttons\\WHITE8X8"
local backdrop={bgFile=white,edgeFile=white,edgeSize=1}
local ink={.047,.048,.083}
local panel={.088,.092,.139}
local raised={.12,.122,.18}
local edge={.195,.199,.277}
local paper={.943,.94,.997}
local muted={.661,.666,.776}
local gold={.972,.795,.52}
local function accent() return FS.Themes:Palette().accent end
local function at(r,x,y,w,h)
    r:ClearAllPoints(); r:SetPoint("TOPLEFT",x,-y)
    if w then r:SetSize(w,h) end
    return r
end
local function tone(r,c) E:TintIcon(r,c,r.fsIconName) end
local function color(r,c) r:SetTextColor(c[1],c[2],c[3],1) end
local function skin(b,c,border)
    border=border or c
    b:SetBackdropColor(c[1],c[2],c[3],1)
    b:SetBackdropBorderColor(border[1],border[2],border[3],1)
end
local function font(t,size,face)
    t.fsFixedFont=true
    if t:SetFont(face or FS.font,size,"")==false then t:SetFont(_G.STANDARD_TEXT_FONT or FS.font,size,"") end
    t:SetJustifyH("LEFT"); t:SetJustifyV("MIDDLE")
    if t.SetMaxLines then t:SetMaxLines(1) end
end
local function text(p,value,x,y,w,h,size,c,face)
    local t=at(p:CreateFontString(nil,"OVERLAY","ForeverSuiteFontNormal"),x,y,w,h)
    font(t,size,face); color(t,c or paper); t:SetText(value)
    return t
end
local function rect(p,x,y,w,h,c)
    local t=at(p:CreateTexture(nil,"BACKGROUND",nil,2),x,y,w,h)
    t:SetColorTexture(c[1],c[2],c[3],1)
    return t
end
local function glyph(t,id,c)
    t.fsIconName=id
    t:SetTexture(root.."Icons\\"..id..".png")
    if c then tone(t,c) end
end
local function icon(p,id,x,y,size,c)
    local t=at(p:CreateTexture(nil,"ARTWORK"),x,y,size,size)
    glyph(t,id,c)
    return t
end
local function shell(parent,x,y,w,h,kind)
    local b=CreateFrame(kind or "Frame",nil,parent,"BackdropTemplate")
    b.fsThemeTransparent=true
    b:SetBackdrop(backdrop); skin(b,panel,edge)
    return at(b,x,y,w,h)
end
local function click(b,fn)
    b:EnableMouse(true)
    FS.Widgets:ClickOnce(b,fn,{noHighlight=true,noFlash=true})
end
local function paint(b)
    local c=accent()
    if b.primary then
        skin(b,b.hot and paper or c)
        color(b.label,ink)
        if b.glyph then b.glyph:SetVertexColor(1,1,1,1) end
    else
        local base=b.base or panel
        if b.selected then
            b:SetBackdropColor(.08+c[1]*.135,.08+c[2]*.135,.12+c[3]*.135,1)
            b:SetBackdropBorderColor(c[1],c[2],c[3],b.hot and .75 or .24)
        elseif b.flat then
            b:SetBackdropColor(raised[1],raised[2],raised[3],b.hot and 1 or 0)
            b:SetBackdropBorderColor(0,0,0,0)
        else skin(b,b.hot and raised or base,b.hot and c or edge) end
        if b.glyph then
            tone(b.glyph,b.favorite and gold or (b.hot or b.selected or b.lit) and c or muted)
            if b.favorite~=nil then
                b.glyph:SetDesaturated(not b.favorite)
                b.glyph:SetAlpha((b.favorite or b.hot) and 1 or .46)
            end
        end
        if b.label then color(b.label,b.selected and c or b.flat and not b.hot and muted or paper) end
    end
end
local function button(p,x,y,w,h,id,label,fn,tip,flat)
    local b=shell(p,x,y,w,h,"Button")
    b.flat=flat
    if id then
        local size=(id=="Chevron" or id=="Close") and 16 or 22
        b.glyph=icon(b,id,label and 11 or (w-size)/2,(h-size)/2,size,muted)
    end
    if label then
        local inset=id and 42 or 6
        b.label=text(b,label,inset,0,w-inset-6,h,14,paper,FS.boldFont)
        if not id then b.label:SetJustifyH("CENTER") end
    end
    click(b,fn)
    b:SetScript("OnEnter",function(self) self.hot=true; paint(self) end)
    b:SetScript("OnLeave",function(self) self.hot=nil; paint(self) end)
    b:SetScript("OnHide",function(self) self.hot=nil end)
    if tip then FS.HUD:SetHelp(b,tip) end
    paint(b)
    return b
end
local function switch(b,x,y)
    b.track,b.dot=E:SwitchParts(b)
    at(b.track,x,y)
end
local function checked(b,value)
    E:UpdateSwitch(b.track,b.dot,value)
end

local symbols={
    Bags="Bag", Vendor="Tag", Gear="Torso", UnitFrames="Heart", ActionBars="Grid", Nameplates="Bars",
    Character="User", Map="Map", Quests="Scroll", Loot="Loot", LootFeed="Star", Buffs="Sparkles",
    clock="Clock", addonlist="Layers", Stock="Layers", Cooldowns="Clock", Combat="Crossed", Professions="Hammer", AuctionHouse="Scales", Chat="Chat",
    Social="Users", Guild="Flag", QoL="Bolt", Bank="Chest", Bindings="Keyboard", Mail="Mail",
    MinimapButtons="Compass", GearAdvisor="Advisor", TalentAdvisor="Tree",
    Spells="Book", Talents="Tree", Collections="Layers", Guide="Compass",
    Achievements="Medal", Calendar="Clock", Groups="Users", PVP="Crossed", Menu="Sliders",
    recap="Skull", bis="Torso", inventory="Bag", smartTooltips="Search", gathering="Potion",
    waypoints="Pin", routes="Compass", rares="Tracking", recipes="Scroll", trainers="User",
    dungeonLoot="Chest", history="Scroll", wishlist="Star", reputation="Medal",
    checklists="Check", leveling="Arrow", challenges="Crown", buyback="Coin", keywords="Search",
    guildNotes="Scroll", guildTools="Flag", recommendations="Wand",
    assistant="Sword", journal="Book", prep="Check", progress="Chart", themeEditor="Palette",
    themeGallery="Palette", notifications="Bell", stock="Users", alerts="Bell", performance="Activity",
    dynamicPerformance="Activity", statistics="Chart", overview="User", memory="Layers", backups="Reset",
    smartVisibility="Eye", groups="Users", afk="Moon", runNotes="Book", guildSharing="Link",
}
function E:ModuleIcon(name) return symbols[name] or "Sparkles" end
local function symbol(tool) return symbols[tool.id] or symbols[tool.owner] or symbols[tool.icon] or "Sparkles" end

function E:ModuleCard(parent,data,index)
    local name=data.name
    local b=shell(parent,0,0,420,90,"Button")
    local card={card=b,page=1,position=index-1}
    card.icon=icon(b,symbols[name] or "Grid",12,13,33,accent())
    card.heading=text(b,data.title,56,11,286,24,16,paper,FS.boldFont)
    card.detail=text(b,data.detail,56,38,343,39,13,muted)
    if name=="Nameplates" then card.plateDescription=data.detail end
    if FS.Compatibility.conflictModules[name] then card.feature=name; card.originalDetail=data.detail end
    if card.detail.SetMaxLines then card.detail:SetMaxLines(2) end
    click(b,function() FS.Beginner:ShowModule(name) end)
    b:SetScript("OnEnter",function() card.hovered=true; FS:PaintModuleCard(name) end)
    b:SetScript("OnLeave",function() card.hovered=false; FS:PaintModuleCard(name) end)
    FS.HUD:SetHelp(b,(FS.Beginner.help[name] or data.detail).."\nClick to customize this module.")
    local toggle=at(CreateFrame("Button",nil,b),359,4,54,38)
    card.toggle=toggle; switch(toggle,10,10)
    click(toggle,function()
        if not FS.Beginner:Allowed() then return end
        if FS:SettingAction(FS.SetModuleEnabled,FS,name,not FS:IsModuleEnabled(name))==false then return end
        FS.modules.Profiles:PersistCurrent()
    end)
    FS.HUD:SetHelp(toggle,"Turn "..data.title.." on or off. Your settings are kept.")
    return card
end
function E:PaintCard(c,enabled)
    c.displayedEnabled=enabled
    if c.plateDescription then
        local systems=FS.Compatibility
        c.detail:SetText((systems.plateReload or systems.loadedPlates) and systems:NameplateStatus() or c.plateDescription)
    elseif c.feature then
        c.detail:SetText(FS.Compatibility:ModuleConflictStatus(c.feature) or c.originalDetail)
    end
    skin(c.card,c.hovered and raised or panel,c.hovered and accent() or edge)
    tone(c.icon,enabled and accent() or muted)
    c.icon:SetDesaturated(not enabled); c.icon:SetAlpha(enabled and 1 or .6)
    color(c.heading,enabled and paper or muted)
    checked(c.toggle,enabled)
end
function E:Preference(parent,label,read,write)
    local b=button(parent,0,0,276,42,nil,nil,function()
        if not FS.Beginner:Allowed() then return end
        FS:SettingAction(write,not read())
        FS.modules.Profiles:PersistCurrent()
        FS:RefreshConfig()
    end)
    b.label=text(b,label,15,0,205,42,14,paper,FS.boldFont)
    b.read=read
    switch(b,225,12)
    return b
end
local function show(b,x,y,w,h)
    at(b,x,y,w,h); b:Show()
    if b.fsLabel then
        b.fsLabel:SetSize(w-14,h-4)
        if b.fsLabel.SetMaxLines then b.fsLabel:SetMaxLines(2) end
    end
end
function E:Modules(f)
    local detail=FS.db.setup.advancedModules==true and "All settings" or "Essential settings"
    f.modulesHeading:SetText(tostring(f.filteredCount).." modules  ·  "..detail)
    show(f.modulesHeading,24,16,534,36)
    show(f.clearModuleSearch,576,16,118,36)
    show(f.moduleFilterButton,704,16,172,36)
    for _,c in pairs(f.cards) do
        if c.page==1 then
            local i=c.position
            at(c.card,24+i%2*432,68+math.floor(i/2)*100)
            c.card:Show()
        else c.card:Hide() end
    end
    local y=68+math.max(1,math.ceil(f.filteredCount/2))*100
    if f.filteredCount==0 then show(f.emptyModules,24,76,852,60) end
    show(f.disableAll,24,y+12,272,42)
    return y+70
end

local function openById(id)
    local tool=W.byID[id]
    if tool then return W:OpenTool(tool) end
end
local nav={
    {"tools","Home","Overview"},{"library","Grid","Tool library"},{"modules","Layers","Modules"},
    {"widgets","Chart","Dashboard"},{"profiles","Users","Profiles"},{"settings","Sliders","Settings"},
}
local function guideChoice()
    if FS.Guide.active and FS.Guide.ctx then return nil,"Resume guide" end
    local level=T:Call(UnitLevel,"player")
    if T:Number(level) and level>=60 then return "weekly","Weekly guide" end
    return "level","Leveling guide"
end
local function editLayout() FS.Layout:Start() end
local function openPlanner()
    local key=guideChoice()
    return W:OpenGuide(key,false)
end
local function gearCheck()
    if FS:IsModuleEnabled("GearAdvisor") then FS.modules.GearAdvisor:ChooseAdvisorView("Gear check") end
    return openById("gear")
end
local function onlinePresets()
    local profiles,f=FS.modules.Profiles,FS.window
    if not profiles:Allowed() then return end
    -- Clicking the same shortcut again should not erase a pasted preset.
    local p=profiles.panel
    if f.section~="profiles" or f.embeddedPage or not p or not p:IsShown() or p.mode~="import" or not p.url then
        FS:ShowWorkspacePage("profiles")
        profiles:ShowInlineImport(true)
    end
    FS:ScrollConfig(0)
end
local presets={icon="Link",label="Online presets",open=onlinePresets,
    help="Find presets on the community Discord and preview a code before importing it."}
local basicLinks={
    {icon="Layout",label="Layout presets",open=function() FS.Installer:ShowLayouts() end,
        help="Preview a ready-made layout before applying it."},
    {icon="Compass",label="Guide planner",open=openPlanner,
        help="Continue your route or open the leveling guide. At level 60, start with weekly quests."},
    {icon="Scroll",label="Quest log",open=function() openById(W.byID.questlog and "questlog" or "quests") end,
        help="Read quest objectives and choose what to track."},
    {icon="Shield",label="Gear check",open=gearCheck,
        help="Check your equipped gear before heading out."},
    presets,
}
local advancedLinks={
    {icon="Layout",label="Layout Studio",open=editLayout,help="Move and align individual interface elements."},
    {icon="Palette",label="Theme Editor",open=function() FS.ThemeEditor:Show() end,help="Customize your interface colors."},
    {icon="Sword",label="Raid assistant",open=function() openById("assistant") end,help="Open the Raid & Dungeon Assistant."},
    {icon="Activity",label="Performance",open=function() openById("performance") end,help="Inspect frame rate and memory usage."},
    presets,
}
local function activateLink(b)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    GameTooltip:Hide()
    return b.link.open()
end
local function updateLinks(f,advanced)
    -- Follow temporary views from search too. Pages without a switch use the saved mode.
    if advanced==nil then advanced=FS.db.setup.advancedModules==true end
    local links=advanced and advancedLinks or basicLinks
    if f.linkSet==links then return end
    for i,item in ipairs(links) do
        local b=f.quickLinks[i]
        if b.link~=item then
            b.link=item
            b.label:SetText(item.label)
            glyph(b.glyph,item.icon)
            FS.HUD:SetHelp(b,item.help)
            paint(b)
        end
    end
    f.linkSet=links
end
local function page(f)
    local p=CreateFrame("Frame",nil,f.bodyContent)
    at(p,0,0,900,1)
    f.bodyNodes[#f.bodyNodes+1]=p
    return p
end
-- Keep the invite local. The player chooses when to copy and open it.
local function showDiscord(f)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    GameTooltip:Hide()
    local box=f.discordPanel
    if not box then
        box=CreateFrame("Frame",nil,f,"BackdropTemplate")
        f.discordPanel=box
        box:Hide()
        box:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",224,8)
        box:SetSize(366,82)
        box:SetFrameLevel(f:GetFrameLevel()+80)
        box:EnableMouse(true)
        E:Surface(box,"card")
        text(box,FS:Tr("CC_DISCORD_COPY"),14,6,304,26,14,paper,FS.boldFont)
        local function close() box:Hide() end
        box.close=button(box,328,4,32,30,"Close",nil,close,FS:Tr("TEXT_CLOSE"),true)
        local field=T:Edit(box,12,-39,342)
        box.address=field
        local invite=FS.modules.Profiles.presetInvite
        field:SetMaxLetters(#invite)
        field:SetText(invite)
        field:SetScript("OnTextChanged",function(self,byUser)
            if byUser then
                self:SetText(invite)
                if self.HighlightText then self:HighlightText() end
            end
        end)
        field:SetScript("OnEscapePressed",close)
        field:SetScript("OnEnterPressed",close)
        box:SetScript("OnEvent",close)
        box:SetScript("OnHide",function(self)
            self:UnregisterEvent("PLAYER_REGEN_DISABLED")
            field:ClearFocus()
        end)
        f:HookScript("OnHide",close)
    elseif box:IsShown() then
        box:Hide()
        return
    end
    box:Show()
    box:RegisterEvent("PLAYER_REGEN_DISABLED")
    box.address:SetFocus()
    if box.address.HighlightText then box.address:HighlightText() end
end

function E:Build(f)
    f.eclipse=true
    f.rail=rect(f,1,1,214,758,{.061,.062,.1})
    rect(f,215,1,1,758,edge)
    rect(f,216,70,923,1,edge)
    f.logo=icon(f,"Icon",13,11,56)
    text(f,"ForeverSuite",72,17,142,24,16,paper,FS.displayFont)
    f.versionLabel=text(f,"v"..FS.version,74,41,134,17,10,gold,FS.boldFont)
    text(f,"WORKSPACE",26,96,164,18,11,muted,FS.boldFont)
    f.tabs={}
    for i,entry in ipairs(nav) do
        local key=entry[1]
        local b=button(f,12,126+(i-1)*43,191,38,entry[2],entry[3],function() FS:ShowWorkspacePage(key) end,nil,true)
        f.tabs[key]=b
        b.indicator=rect(b,0,9,3,20,accent())
    end
    f.tabs.home=f.tabs.tools
    rect(f,24,404,166,1,edge)
    text(f,"QUICK LINKS",26,426,166,18,11,muted,FS.boldFont)
    f.quickLinks={}
    for i,item in ipairs(basicLinks) do
        local b=button(f,12,454+(i-1)*40,191,36,item.icon,item.label,activateLink,item.help,true)
        b.link=item
        f.quickLinks[i]=b
    end
    f.linkSet=basicLinks
    rect(f,24,656,166,1,edge)
    f.current=button(f,12,662,191,54,"User",nil,function() FS:ShowWorkspacePage("profiles") end,"Switch or manage profiles",true)
    at(f.current.glyph,11,14,26,26)
    text(f.current,"ACTIVE PROFILE",47,6,132,16,10,muted,FS.boldFont)
    f.current.name=text(f.current,"",47,23,126,23,14,paper,FS.boldFont)
    icon(f.current,"Chevron",170,21,12,muted)
    f.discord=button(f,12,720,191,32,"Link",FS:Tr("CC_DISCORD"),function() showDiscord(f) end,FS:Tr("CC_DISCORD_HELP"),true)
    f.discord:ClearAllPoints()
    f.discord:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",12,8)
    f.title=text(f,"Control Center",240,16,360,38,23,paper,FS.boldFont)
    -- Keep both modes within reach while a long form is scrolled.
    f.basicMode=button(f,395,16,104,38,nil,"Basic",function() FS.Beginner:ChooseMode(false) end,
        "Show everyday tools and settings across the Control Center.")
    f.advancedMode=button(f,505,16,132,38,nil,"Advanced",function() FS.Beginner:ChooseMode(true) end,
        "Show all settings, widget editing and profile management across the Control Center.")
    local search=at(f.moduleSearch,658,16,350,38)
    search:SetBackdrop(backdrop); search:SetTextInsets(42,36,0,0)
    icon(search,"Search",11,8,22,muted)
    at(f.searchHint,42,0,276,38); font(f.searchHint,13); color(f.searchHint,muted)
    f.clearInput=button(f,973,19,32,32,"Close",nil,function() FS:ClearModuleFilter() end,"Clear search",true)
    f.clearInput:SetFrameLevel(search:GetFrameLevel()+2)
    f.bell=button(f,1021,16,40,38,"Bell",nil,function() openById("notifications") end,"Notifications",true)
    rect(f,1073,24,1,22,edge)
    f.close=button(f,1085,16,38,38,"Close",nil,function() f:Hide() end,"Close",true)
    f.home=page(f); f.library=page(f); f.preferences=page(f)
    self:BuildHome(f)
    self:BuildLibrary(f)
    self:BuildSettings(f)
    f:SetScript("OnUpdate",function(_,dt)
        if f.draggingCenter then FS:FitDockedTool(f.embeddedPage) end
        if f.embeddedPage or (f.section~="widgets" and (f.section~="tools" or not f.home.session:IsShown())) then return end
        f.elapsed=(f.elapsed or 0)+dt
        if f.elapsed<2 then return end
        f.elapsed=0
        if InCombatLockdown() then return end
        if f.section=="widgets" then W:RefreshDashboard() else E:Session(f) end
    end)
end
function E:Paint(f)
    local palette=FS.Themes:Palette()
    ink,panel,raised,edge=palette.surface,palette.card,palette.selected,palette.border
    local sidebar=palette.sidebar
    f.rail:SetColorTexture(sidebar[1],sidebar[2],sidebar[3],1)
    local opacity=FS.Themes.editor and FS.Themes.editor.opacity or 100
    skin(f,ink,edge)
    f:SetBackdropColor(ink[1],ink[2],ink[3],opacity/100)
    skin(f.home.quick,panel,edge)
    skin(f.home.session,panel,edge)
    paint(f.home.empty)
    paint(f.library.search)
    skin(f.moduleSearch,panel,edge)
    for _,b in ipairs(f.quickLinks) do paint(b) end
    paint(f.current); paint(f.discord); paint(f.close); paint(f.bell)
    if f.discordPanel then paint(f.discordPanel.close) end
end
function E:Header(f,section)
    if f.discordPanel and f.discordPanel:IsShown() and f.section~=section then f.discordPanel:Hide() end
    local active=f.embeddedSection or section
    f.section=section
    f.title:SetText("Control Center")
    for _,entry in ipairs(nav) do
        local key=entry[1]
        local b=f.tabs[key]
        b.selected=active==key; b.indicator:SetShown(b.selected)
        b.indicator:SetColorTexture(FS.Themes:Accent())
        if b.selected then f.title:SetText(entry[3]) end
        paint(b)
    end
    local name,advanced=FS.Beginner:ModeContext(f)
    updateLinks(f,advanced)
    f.title:SetWidth(advanced~=nil and 149 or 360)
    f.basicMode:SetShown(advanced~=nil); f.advancedMode:SetShown(advanced~=nil)
    if advanced~=nil then
        f.basicMode.selected=not advanced; f.advancedMode.selected=advanced
        paint(f.basicMode); paint(f.advancedMode)
    end
    f.searchHint:SetText(section=="modules" and "Filter modules and settings" or "Search tools or press Enter for all results")
    f.searchHint:SetShown(f.moduleSearch:GetText()=="")
    f.clearInput:SetShown(f.moduleSearch:GetText()~="")
    f.current.name:SetText(FS.db.profiles.current or "Default")
    return name,advanced
end

local function tiles(parent,x,y,w,h,heading)
    local box=shell(parent,x,y,w,h)
    text(box,heading,18,11,w-125,28,17,paper,FS.boldFont)
    box.divider=rect(box,18,49,w-36,1,edge)
    return box
end
local function library()
    FS:ShowWorkspacePage("allTools")
end
local function essentials()
    FS:ShowWorkspacePage("essentials")
end
local function startPlaying(f)
    if InCombatLockdown() then return end
    if FS.Installer:NeedsSetup() and not FS.databaseReadOnly then
        FS.Compatibility:DeferCurrentChoices()
        local setup=FS.db.setup
        setup.dismissed,setup.welcomePending,setup.controlCenterIntroduced=true,false,true
        FS.db.patchLog.lastSeenVersion=FS.version
    end
    f:Hide()
end
local status={
    {"Activity","Frame rate","performance"},
    {"Shield","Durability","gear"},
    {"Coin","Gold","statistics"},
    {"Layers","Active modules",false},
}
function E:BuildHome(f)
    local h=f.home
    local hero=shell(h,24,14,852,211)
    local scene=at(hero:CreateTexture(nil,"BACKGROUND",nil,3),1,1,850,209)
    scene:SetTexture(root.."Header.png")
    -- Center the observatory and preserve the eclipse's circular silhouette.
    scene:SetTexCoord(.002,.998,.118,.608)
    icon(hero,"Sparkles",25,23,17,gold)
    h.eyebrow=text(hero,"",50,22,385,19,11,gold,FS.boldFont)
    h.greeting=text(hero,"",25,48,414,46,30,paper,FS.displayFont)
    h.location=text(hero,"",27,99,376,25,14,paper)
    h.play=button(hero,26,148,140,38,"Check","Play now",function() startPlaying(f) end,
        "Keep your current settings and play. Review addon choices later in Settings. Type /fs to return.")
    h.play.primary=true
    h.edit=button(hero,26,148,140,38,"Layout","Edit layout",editLayout)
    f.move=h.edit
    h.edit.primary=true
    h.guide=button(hero,176,148,166,38,"Compass","Leveling guide",function()
        if InCombatLockdown() then return end
        local key=guideChoice()
        if W:OpenGuide(key,true) then startPlaying(f) end
    end,"Play with a small guide card. Open the planner on the card to choose a different route.")
    h.theme=button(hero,352,148,118,38,"Palette","Themes",function() FS:ShowThemePicker() end)
    text(h,"Pinned tools",24,243,430,33,18,paper,FS.boldFont)
    h.allPins=button(h,428,242,164,34,"Layers","All pinned",function()
        FS:ShowWorkspacePage("pinnedTools")
    end,"Show all your pinned tools in the library.",true)
    h.essentials=button(h,601,242,139,34,"Star","Essentials",essentials,"Open a short list of everyday tools for your level.",true)
    h.browse=button(h,742,242,134,34,"Grid","All tools",library,"Browse and pin tools",true)
    h.empty=button(h,24,287,852,71,"Plus","Pin your first tool from the library",library)
    h.pins={}
    h.quick=tiles(h,24,380,420,264,"Quick settings")
    h.quick.column=rect(h.quick,426,65,1,167,edge)
    h.quick.middle=rect(h.quick,18,148,816,1,edge)
    h.more=button(h.quick,310,9,97,32,"Sliders","More",function() FS:ShowWorkspacePage("settings") end,nil,true)
    h.buttons={}
    for i,setting in ipairs(W.switches) do
        local y=56+(i-1)*33
        local b=button(h.quick,9,y,402,32,nil,nil,function()
            if setting.owner and not FS:IsModuleEnabled(setting.owner) then
                FS.Beginner:ShowModule(setting.owner)
            else W:ChangeQuick(setting) end
        end,setting.help,true)
        b.title=text(b,setting.label,10,0,226,32,14,paper)
        if setting.basic then
            b.summary=text(b,setting.basic,10,33,380,38,13,muted)
            if b.summary.SetMaxLines then b.summary:SetMaxLines(2) end
        end
        b.setup=text(b,"Set up",261,0,75,32,12,gold,FS.boldFont)
        b.setup:SetJustifyH("RIGHT")
        switch(b,355,7)
        h.buttons[i]=b
    end
    h.session=tiles(h,456,380,420,264,"Your session")
    h.details=button(h.session,265,9,141,32,"Chart","Dashboard",function() FS:ShowWorkspacePage("widgets") end,nil,true)
    h.stats={}
    for i,spec in ipairs(status) do
        local b=button(h.session,9,57+(i-1)*49,402,45,spec[1],spec[2],function()
            if spec[3] then openById(spec[3]) else FS:ShowWorkspacePage("modules") end
        end,nil,true)
        b.lit=true; b.value=text(b,"",218,0,171,45,15,paper,FS.boldFont)
        b.value:SetJustifyH("RIGHT")
        h.stats[i]=b
    end
end
function E:Session(f)
    local stats=f.home.stats
    local fps=T:Call(GetFramerate)
    stats[1].value:SetText(T:Number(fps) and ("%.0f FPS"):format(fps) or "—")
    local gear=FS.modules.Gear.data
    local percent=FS:IsModuleEnabled("Gear") and gear and gear.percent
    stats[2].value:SetText(T:Number(percent) and ("%.0f%%"):format(percent) or "—")
    local money=T:Call(GetMoney)
    stats[3].value:SetText(T:Number(money) and ("%d g"):format(math.floor(money/10000)) or "—")
end
local function refreshQuick(b,s,advanced)
    local enabled=not s.owner or FS:IsModuleEnabled(s.owner)
    b:SetEnabled(not FS.databaseReadOnly)
    b.setup:SetShown(not enabled)
    b:SetAlpha(enabled and 1 or .78)
    local value=W:QuickValue(s)
    local help=s.help
    if s.key=="mode" then
        local d=FS.db.dynamicPerformance
        local mode=value and d.mode or d.lastMode or "adaptive"
        local detail=FS:Tr("DYN_"..mode)..(mode=="adaptive" and " · "..d.threshold.." FPS" or "")
        help=(value and "On · " or "Enable ")..detail.."\n"..FS:Tr("DYN_HELP_"..mode).."\n"..help
    end
    if not enabled then help="Open "..FS.Beginner:Title(s.owner).." settings to enable this feature." end
    if not advanced then b.summary:SetText(enabled and s.basic or help) end
    FS.HUD:SetHelp(b,help)
    checked(b,enabled and value)
end
function E:LayoutQuickSettings(h,advanced)
    local q=h.quick
    -- Both layouts use the same switches, callbacks and provider checks.
    if q.advanced~=advanced then
        q.advanced=advanced
        h.session:SetShown(advanced)
        q:SetSize(advanced and 420 or 852,advanced and 264 or 248)
        q.divider:SetWidth(q:GetWidth()-36)
        q.column:SetShown(not advanced); q.middle:SetShown(not advanced)
        at(h.more,advanced and 310 or 718,9,advanced and 97 or 121,32)
        h.more.label:SetWidth(h.more:GetWidth()-48)
        h.more.label:SetText(advanced and "More" or "Settings")
        local slot=0
        for i,b in ipairs(h.buttons) do
            b:SetShown(advanced or b.summary~=nil)
            if b.summary then b.summary:SetShown(not advanced) end
            if advanced then
                at(b,9,56+(i-1)*33,402,32)
                at(b.title,10,0); at(b.setup,261,0); at(b.track,355,7)
            elseif b.summary then
                at(b,9+slot%2*432,57+math.floor(slot/2)*96,402,82)
                at(b.title,10,5); at(b.setup,261,5); at(b.track,355,12)
                slot=slot+1
            end
        end
    end
    for i,b in ipairs(h.buttons) do
        if b:IsShown() then refreshQuick(b,W.switches[i],advanced) end
    end
end
function E:Home(f,advanced)
    local h=f.home
    local name=T:Text(T:Call(UnitName,"player"))
    if h.greetingName~=name then
        h.greetingName=name
        local greeting=h.greeting
        font(greeting,30,FS.displayFont)
        greeting:SetText(name=="" and "Welcome" or "Welcome, "..name)
        local width=greeting.GetUnboundedStringWidth and greeting:GetUnboundedStringWidth()
        if width and width>greeting:GetWidth() then
            font(greeting,math.max(18,math.floor(30*greeting:GetWidth()/width)),FS.displayFont)
        end
    end
    local zone=T:Text(T:Call(GetZoneText))
    local class=T:Text(T:Call(UnitClass,"player"))
    local level=T:Call(UnitLevel,"player")
    local location=(T:Number(level) and "Level "..level.." " or "")..class
    h.location:SetText(location..(zone~="" and "   /   "..zone or ""))
    local starting=FS.Installer:NeedsSetup()
    h.eyebrow:SetText(starting and "READY TO PLAY    /    TYPE /fs TO RETURN" or "FOREVERSUITE   /   2.0")
    h.play:SetShown(starting); h.edit:SetShown(not starting)
    local _,guideName=guideChoice()
    h.guide.label:SetText(guideName)
    paint(h.play); paint(h.guide); paint(h.essentials)
    paint(h.edit); paint(h.theme); paint(h.more); paint(h.details); paint(h.browse)
    local n,total=0,0
    for _,tool in ipairs(W.tools) do
        local pinned=FS.db.window.pinnedTools[tool.id]
        if pinned then total=total+1 end
        if pinned and (advanced or n<4) then
            n=n+1
            local b=h.pins[n]
            if not b then
                b=button(h,0,0,204,71,"Grid",nil,function(self) if self.tool then W:OpenTool(self.tool) end end)
                b.lit=true; at(b.glyph,11,19,33,33)
                b.label=text(b,"",52,4,140,63,14,paper,FS.boldFont)
                if b.label.SetMaxLines then b.label:SetMaxLines(2) end
                h.pins[n]=b
            end
            b.tool=tool; b.label:SetText(tool.title)
            glyph(b.glyph,symbol(tool)); paint(b)
            FS.HUD:SetHelp(b,tool.description)
            at(b,24+(n-1)%4*216,287+math.floor((n-1)/4)*82)
            b:Show()
        end
    end
    h.empty:SetShown(n==0)
    h.allPins:SetShown(total>n)
    if total>n then
        h.allPins.label:SetText("All pinned · "..total)
        paint(h.allPins)
    end
    for i=n+1,#h.pins do h.pins[i]:Hide(); h.pins[i].tool=nil end
    local top=380+math.max(0,math.ceil(n/4)-1)*82
    at(h.quick,24,top)
    self:LayoutQuickSettings(h,advanced)
    if advanced then
        at(h.session,456,top)
        local count=0
        for _,key in ipairs(f.moduleOrder) do if FS:IsModuleEnabled(key) then count=count+1 end end
        for _,b in ipairs(h.stats) do paint(b) end
        h.stats[4].value:SetText(count.." / "..#f.moduleOrder)
        self:Session(f)
    end
    local bottom=top+h.quick:GetHeight()
    h:SetHeight(bottom); h:Show()
    return bottom
end

local filters={"All","Pinned","Combat","Gear","World","Social","System"}
local basics={"quests","map","bags","vendor","gear","talents","spellbook","character"}
local categories={
    Combat="Combat history recap assistant prep journal progress talents runNotes spellbook talenttree Nameplates Buffs Cooldowns guidebook pvp",
    Gear="gear bis planner wishlist inventory bags vendor loot lootFeed dungeonLoot checklists buyback character mail Gear AuctionHouse Bank overview",
    World="map quests levelGuide dailyGuide weeklyGuide repGuide routes waypoints gathering rares farming recipes trainers leveling reputation challenges recommendations professionbook collections worldmap questlog",
    Social="stock chat keywords guildTools guildSharing guildNotes groups roster contacts channels groupfinder calendar",
}
local category={}
for group,ids in pairs(categories) do
    for id in ids:gmatch("%S+") do category[id]=group end
end
function E:BuildLibrary(f)
    local lib=f.library
    lib.filters={}
    for i,key in ipairs(filters) do
        lib.filters[i]=button(lib,24+(i-1)*106,16,98,36,nil,key,function()
            if f.moduleQuery~="" then f.searchFilter=key else f.libraryFilter=key end
            f.scrollOffset=0
            FS:LayoutConfigText()
        end)
    end
    lib.essentials=button(lib,766,16,110,36,nil,"Essentials",essentials,"Everyday tools for your level.")
    lib.empty=text(lib,"",24,96,852,48,16,muted)
    lib.empty:SetJustifyH("CENTER")
    lib.search=button(lib,348,155,204,40,"Search","Global Search",function() FS.Beginner:Search(f.moduleQuery) end)
    lib.rows={}; lib.matches={}
end
local function togglePin(id)
    if FS.databaseReadOnly then return end
    local pins=FS.db.window.pinnedTools
    pins[id]=not pins[id]
    FS.modules.Profiles:PersistCurrent()
    FS:LayoutConfigText()
end
local function row(lib)
    local b=button(lib,0,0,420,93,"Grid",nil,function(self) W:OpenTool(self.tool) end)
    b.lit=true; at(b.glyph,12,13,33,33)
    b.label=text(b,"",56,10,274,24,15,paper,FS.boldFont)
    b.summary=text(b,"",56,36,345,44,13,muted)
    if b.summary.SetMaxLines then b.summary:SetMaxLines(2) end
    b.options=button(b,339,5,34,32,"Settings",nil,function()
        if b.tool.view then FS.modules.Workbench:ShowViewSettings(b.tool.view)
        else FS.Beginner:ShowModule(b.tool.owner) end
    end,"Tool settings",true)
    b.pin=button(b,376,5,34,32,"Star",nil,function() FS:SettingAction(togglePin,b.tool.id) end,nil,true)
    return b
end
function E:Library(f)
    local lib=f.library
    local n=0
    local advanced=FS.db.setup.advancedModules==true
    -- Search covers the full catalog without replacing the filter underneath.
    local chosen=f.moduleQuery~="" and (f.searchFilter or "All") or f.libraryFilter or (advanced and "All" or "Essentials")
    if lib.advanced~=advanced then
        lib.advanced=advanced
        local function place(b,x,width)
            at(b,x,16,width,36)
            b.label:SetWidth(width-12)
        end
        for i,b in ipairs(lib.filters) do
            b:SetShown(advanced or i<=2)
            if advanced then place(b,24+(i-1)*106,98) end
        end
        if advanced then place(lib.essentials,766,110)
        else
            place(lib.essentials,24,276)
            place(lib.filters[2],312,276)
            place(lib.filters[1],600,276)
        end
    end
    for i,b in ipairs(lib.filters) do
        b.selected=filters[i]==chosen
        if b:IsShown() then paint(b) end
    end
    lib.essentials.selected=chosen=="Essentials"; paint(lib.essentials)
    if lib.essentials.selected then
        local level=T:Call(UnitLevel,"player")
        local capped=T:Number(level) and level>=60
        local function include(id)
            local tool=W.byID[id]
            if tool then n=n+1; lib.matches[n]=tool end
        end
        include(capped and "weeklyGuide" or "levelGuide")
        include(capped and "dailyGuide" or W.byID.questlog and "questlog" or "repGuide")
        for _,id in ipairs(basics) do include(id) end
    else
        for _,tool in ipairs(W.tools) do
            local pinned=FS.db.window.pinnedTools[tool.id]
            local group=category[tool.id] or "System"
            if (chosen=="All" or chosen=="Pinned" and pinned or group==chosen)
                and (f.moduleQuery=="" or FS.Beginner:Matches(tool.searchText or tool.title,f.moduleQuery)) then
                n=n+1
                lib.matches[n]=tool
            end
        end
    end
    for i=n+1,#lib.matches do lib.matches[i]=nil end
    lib.first=nil
    local all=advanced and "All" or "All tools"
    lib.filters[1].label:SetText(chosen=="All" and (all.." · "..n) or all)
    lib.empty:SetText(chosen=="Pinned" and f.moduleQuery=="" and "Select the star on any tool to pin it here and on Overview." or "No tools found. Search across settings, items and presets.")
    lib.empty:SetShown(n==0); lib.search:SetShown(n==0)
    local bottom=math.max(215,68+math.ceil(n/2)*104)
    lib:SetHeight(bottom); lib:Show()
    return bottom
end
-- The 672-unit viewport can show at most eight rows of two cards.
-- Keep a circular pool so scrolling a single row updates two buttons only.
function E:ScrollLibrary(f,offset)
    local lib=f.library
    local first=math.max(0,math.floor((offset-68)/104))*2+1
    if lib.first==first then return end
    local refresh=not lib.first
    lib.first=first
    for n=first,first+15 do
        local slot=(n-1)%16+1
        local tool=lib.matches[n]
        if not tool then
            if lib.rows[slot] then lib.rows[slot]:Hide(); lib.rows[slot].tool=nil end
        elseif refresh or not lib.rows[slot] or lib.rows[slot].tool~=tool then
            local b=lib.rows[slot] or row(lib)
            lib.rows[slot]=b; b.tool=tool
            local pinned=FS.db.window.pinnedTools[tool.id]
            b.label:SetText(tool.title)
            local disabled=tool.owner and not FS:IsModuleEnabled(tool.owner)
                or tool.view and not FS:IsModuleEnabled("Workbench")
                or tool.panel and not FS.GamePanels:Enabled(tool.panel)
            b.summary:SetText(disabled and "Disabled. Click to open settings." or tool.description)
            FS.HUD:SetHelp(b,tool.description)
            b.pin.favorite=not not pinned
            FS.HUD:SetHelp(b.pin,pinned and "Unpin from Overview" or "Pin to Overview")
            b.options:SetShown(tool.view and FS.Tools.viewSettings[tool.view]~=nil or not tool.view and tool.owner~=nil)
            glyph(b.glyph,symbol(tool)); paint(b); paint(b.pin); paint(b.options)
            at(b,24+(n-1)%2*432,68+math.floor((n-1)/2)*104)
            b:Show()
        end
    end
end
local groups={
    {"Appearance & layout","appearance","typography","layoutPresets"},
    {"Tools & shortcuts","tools","favorites","nextSteps"},
    {"Setup & support","setup","tour","conflicts","recovery","patchLog","credits"},
    {"Maintenance","undo","reload","reset"},
}
local basicGroups={
    [1]={"Appearance & layout","appearance","layoutPresets","recovery"},
    [3]={"Setup & support","setup","tour","conflicts"},
}
function E:BuildSettings(f)
    local p=f.preferences
    local icons={"Palette","Grid","Book","Reset"}
    p.headings={}; p.glyphs={}
    for i,g in ipairs(groups) do
        p.headings[i]=text(p,g[1],52,0,812,28,17,paper,FS.boldFont)
        p.glyphs[i]=icon(p,icons[i],24,0,18,accent())
    end
    FS.HUD:SetHelp(f.appearance,"Choose a color theme for this profile.")
    FS.HUD:SetHelp(f.layoutPresets,"Preview and apply a ready-made layout.")
    FS.HUD:SetHelp(f.recovery,"Find a missing window or restore its position.")
    FS.HUD:SetHelp(f.setup,"Review the guided setup for your interface.")
    FS.HUD:SetHelp(f.tour,"Take a short tour of the Control Center.")
end
function E:Settings(f)
    local p=f.preferences
    for i,b in ipairs({f.minimap,f.welcome,f.gameWindows}) do
        show(b,24+(i-1)*288,12,276,42)
        checked(b,b.read()); paint(b)
    end
    local y=86
    local advanced=FS.db.setup.advancedModules==true
    -- Switching modes does not change pages, so explicitly remove the old rows.
    if p.advanced~=advanced then
        p.advanced=advanced
        for _,group in ipairs(groups) do
            for j=2,#group do f[group[j]]:Hide() end
        end
    end
    local active=advanced and groups or basicGroups
    for i=1,#groups do
        local g=active[i]
        p.headings[i]:SetShown(g~=nil); p.glyphs[i]:SetShown(g~=nil)
        if g then
            at(p.headings[i],52,y); at(p.glyphs[i],24,y+5); tone(p.glyphs[i],accent())
            y=y+43
            for j=2,#g do
                show(f[g[j]],24+((j-2)%3)*288,y+math.floor((j-2)/3)*62,276,50)
            end
            y=y+math.ceil((#g-1)/3)*62+12
        end
    end
    p:SetHeight(y); p:Show()
    return y
end
