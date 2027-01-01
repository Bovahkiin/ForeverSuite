"""Control Center regression checks for the packaged stable in the Lua 5.1 simulator."""
from check_package import load_package

lua = load_package()
lua.execute(r"""
local FS=ForeverSuite
FS.events:GetScript("OnEvent")(FS.events,"PLAYER_LOGIN")
Drain()
local f=assert(FS.window,"no first run window")
assert(f:IsShown() and f.home:IsShown() and FS.db.setup.controlCenterIntroduced)
assert(f.section=="tools" and f.scrollMaximum==0)
assert(FS.version==packageVersion and FS.name=="ForeverSuite")
assert(FS.patchNotes[1].version==FS.version and #FS.patchNotes[1].lines>0)
assert(f.home.greeting:GetFont()==FS.displayFont)
assert(FS.font:find("ForeverSuite",1,true))
assert(FS.Themes:DisplayName(FS.db.appearance.theme)=="Eclipse")
assert(f.versionLabel:GetText()=="v"..packageVersion)
local function footer()
    local link=f.discord
    local anchor,parent,relative,x,y=link:GetPoint()
    assert(link:IsShown() and link:GetParent()==f and link.label:GetText()=="Join Discord")
    assert(anchor=="BOTTOMLEFT" and parent==f and relative=="BOTTOMLEFT" and y>=8)
    assert(x>=0 and x+link:GetWidth()<f.contentLeft)
    local last=f.quickLinks[#f.quickLinks]
    local profileTop=-select(3,f.current:GetPoint())
    assert(-select(3,last:GetPoint())+last:GetHeight()<profileTop)
    assert(profileTop+f.current:GetHeight()<f:GetHeight()-y-link:GetHeight())
end
local function page(key)
    f.tabs[key]:Click()
    assert(f.section==key and not f.embeddedPage,key)
    assert(f.tabs[key].selected,key)
    assert(f.home:IsShown()==(key=="tools"))
    assert(f.library:IsShown()==(key=="library"))
    assert(f.workspaceHost:IsShown()==(key=="widgets"))
    assert(f.profiles:IsShown()==(key=="profiles"))
    assert(f.preferences:IsShown()==(key=="settings"))
    assert(f.cards.Bags.card:IsShown()==(key=="modules" and f.cards.Bags.page==1))
end
for _,dim in ipairs({{1024,600},{1280,720},{1920,1080},{3440,1440}}) do
    UIParent:SetSize(unpack(dim))
    for _,key in ipairs({"tools","library","modules","widgets","settings","profiles"}) do
        page(key)
        footer()
        local scale=f:GetScale()
        assert(f:GetWidth()*scale<=dim[1]-31 and f:GetHeight()*scale<=dim[2]-31)
        assert(f.scrollOffset<=f.scrollMaximum)
        if key=="tools" then assert(f.scrollMaximum==0) end
    end
end
print("PASS: first login, six pages and four simulated viewport sizes")
page("library")
local lib=f.library
assert(lib.essentials.selected and f.basicMode.selected and #lib.matches<=10)
f.advancedMode:Click()
local total=#lib.matches
assert(total==#FS.Workspace.tools and total>50 and #lib.rows<=16)
do
    FS:ScrollConfig(f.scrollMaximum)
    local offset,profile=f.scrollOffset,FS.db.profiles.current
    footer()
    f.discord:Click()
    local dialog=f.discordPanel
    local input=dialog.address
    local url=FS.modules.Profiles.presetInvite
    assert(url:match("^https://discord%.gg/[%w%-]+$"))
    assert(dialog:IsShown() and dialog:GetParent()==f and dialog.events.PLAYER_REGEN_DISABLED)
    assert(input:HasFocus() and input:GetText()==url and input.highlighted[2]==#url)
    assert(input.fsEclipseRole=="input" and dialog.fsEclipseRole=="card")
    input:SetText("replacement")
    input:GetScript("OnTextChanged")(input,true)
    assert(input:GetText()==url)
    input:GetScript("OnEscapePressed")(input)
    assert(not dialog:IsShown() and not input:HasFocus() and not dialog.events.PLAYER_REGEN_DISABLED)
    input.HighlightText=false
    f.discord:Click()
    assert(dialog:IsShown() and input:HasFocus() and input:GetText()==url)
    input.HighlightText=nil
    dialog.close:Click()
    assert(not dialog:IsShown() and f.discordPanel==dialog and not input:HasFocus())
    assert(f.section=="library" and f.scrollOffset==offset and FS.db.profiles.current==profile)
    FS:ScrollConfig(0)
end
print("PASS: fixed Discord footer, invite selection, manual copy fallback and unchanged scroll and profile")
local function visible(y)
    FS:ScrollConfig(y)
    for i,tool in ipairs(lib.matches) do
        local top=68+math.floor((i-1)/2)*104
        if top+93>f.scrollOffset and top<f.scrollOffset+f.bodyScroll:GetHeight() then
            local row=lib.rows[(i-1)%16+1]
            assert(row and row:IsShown() and row.tool==tool)
        end
    end
end
local before=#TEST.frames
for y=0,f.scrollMaximum+62,62 do visible(y) end
for y=f.scrollMaximum,-62,-41 do visible(y) end
assert(#TEST.frames==before)
for _,b in ipairs(lib.filters) do b:Click();assert(#lib.matches>0 and b.selected) end
lib.filters[2]:Click()
local pinned=#lib.matches
assert(pinned>0)
local id=lib.rows[1].tool.id
assert(lib.rows[1].pin.glyph:GetAlpha()==1 and not lib.rows[1].pin.glyph.desaturated)
lib.rows[1].pin:Click()
assert(not FS.db.window.pinnedTools[id] and #lib.matches==pinned-1)
lib.filters[1]:Click()
assert(lib.rows[1].pin.glyph:GetAlpha()<.6 and lib.rows[1].pin.glyph.desaturated)
lib.rows[1].pin:Click()
assert(FS.db.window.pinnedTools[id])
assert(lib.rows[1].pin.glyph:GetAlpha()==1 and not lib.rows[1].pin.glyph.desaturated)
f.basicMode:Click()
page("tools")
assert(f.home.edit.glyph.color[1]==1 and f.home.edit.glyph.color[3]==1)
assert(f.home.pins[1].tool.id==id)
local function search(q)
    f.moduleSearch:SetText(q)
    f.moduleSearch:GetScript("OnTextChanged")(f.moduleSearch)
end
search("gear")
assert(f.section=="library" and #lib.matches>0 and #lib.matches<total)
search("XxNoToolWithThisName")
assert(#lib.matches==0 and lib.empty:IsShown() and lib.search:IsShown())
f.clearInput:Click()
assert(f.moduleQuery=="" and f.section=="tools")
page("modules")
search("dps")
assert(f.cards.Combat.card:IsShown() and not f.cards.Bags.card:IsShown())
f.moduleSearch:GetScript("OnEscapePressed")(f.moduleSearch)
local initial=FS:IsModuleEnabled("Bags")
f.cards.Bags.toggle:Click()
assert(FS:IsModuleEnabled("Bags")~=initial)
f.cards.Bags.toggle:Click()
assert(FS:IsModuleEnabled("Bags")==initial)
f.cards.Bags.card:Click()
assert(f.embeddedPage and not f.home:IsShown())
page("tools")
print("PASS: "..total.." tools, "..#lib.rows.." pooled cards, scrolling, filtering, pins, toggles and embedded navigation")
f.advancedMode:Click()
for i,b in ipairs(f.home.buttons) do
    assert(b:IsShown())
    local s=FS.Workspace.switches[i]
    local first=FS.Workspace:QuickValue(s)
    b:Click()
    assert(FS.Workspace:QuickValue(s)~=first,s.label)
    assert(b.track and b.dot and not b.mode)
    b:Click()
    assert(FS.Workspace:QuickValue(s)==first,s.label)
end
local toggle=f.home.buttons[6]
local perf=FS.db.dynamicPerformance
assert(perf.mode=="off" and perf.lastMode=="adaptive" and toggle.dot.point[4]==3)
perf.threshold=60
for _,id in ipairs({"raid","combat","adaptive"}) do
    FS.Performance:DynamicAction(1,{id=id})
    FS:RefreshConfig()
    assert(toggle.dot.point[4]==18 and perf.mode==id)
    toggle:Click()
    assert(toggle.dot.point[4]==3 and perf.mode=="off" and perf.lastMode==id)
    assert(not FS.Performance.dynamicEvents:GetScript("OnUpdate"))
    toggle:Click()
    assert(toggle.dot.point[4]==18 and perf.mode==id and perf.threshold==60)
end
toggle:Click()
print("PASS: matching performance switch, last mode, FPS threshold and off state")
f.home.theme:Click()
assert(f.embeddedPage==FS.themePicker)
for i,card in ipairs(FS.themePicker.cards) do
    card:Click()
    assert(FS.db.appearance.theme==card.themeName)
    footer()
    f.discord:Click()
    assert(f.discordPanel:IsShown() and f.discordPanel.address:GetText()==FS.modules.Profiles.presetInvite)
    f.discord:Click()
    assert(not f.discordPanel:IsShown())
    assert(card.title:GetText()==({"Eclipse","Solstice","Verdigris","Polaris","Moonstone"})[i])
    assert(f.home.greeting:GetFont()==FS.displayFont)
end
FS.themePicker.cards[1]:Click()
FS.themePicker.back:Click()
assert(not f.embeddedPage and f.home:IsShown())
local before=FS.db.window.widgets
assert(f.tabs.widgets.label:GetText()=="Dashboard" and f.home.details.label:GetText()=="Dashboard")
assert(f.home.session:IsShown())
f.home.details:Click()
assert(f.section=="widgets" and f.title:GetText()=="Dashboard")
f.basicMode:Click()
page("library")
SlashCmdList.FOREVERSUITE("dashboard")
assert(f.section=="widgets" and FS.db.window.widgets==before)
page("widgets")
local d=FS.Workspace.dashboard
assert(f.basicMode.selected and not d.edit:IsShown())
f.advancedMode:Click()
assert(d.edit:IsShown())
d.edit:Click();assert(d.editing);d.edit:Click()
f.basicMode:Click()
page("settings")
f.tour:Click()
assert(FS.Beginner.tourWindow:IsShown())
FS.Beginner.tourWindow:Hide()
page("tools")
f.discord:Click()
TEST.combat=true
f.discordPanel:GetScript("OnEvent")(f.discordPanel,"PLAYER_REGEN_DISABLED")
f.discord:Click()
assert(not f.discordPanel:IsShown() and not f.discordPanel.address:HasFocus())
local enabled=FS.db.minimap.show
f.home.buttons[1]:Click()
assert(FS.db.minimap.show==enabled)
f:GetScript("OnUpdate")(f,3)
for _,b in ipairs(f.home.pins) do b:Click(); assert(f:IsShown()) end
TEST.combat=false
f.advancedMode:Click()
for _,b in ipairs(f.quickLinks) do
    b:Click()
    FS:ShowWorkspacePage("tools")
end
f.basicMode:Click()
f.discord:Click()
f.close:Click()
assert(not f:IsShown() and not f.discordPanel.address:HasFocus())
FS.startupHandled=nil
FS:QueueStartup()
Drain()
assert(not f:IsShown(),"do not reopen the stable overview every login")
SlashCmdList.FOREVERSUITE("")
assert(f:IsShown() and not f.discordPanel:IsShown())
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}, " | "))
print("PASS: quick settings, themes, widget editing, tour, combat guard, quick links, second login and /fs")

local options=0
local function libraryCard(i,tool)
    FS:ShowWorkspacePage("allTools")
    FS:ScrollConfig(68+math.floor((i-1)/2)*104)
    local card=f.library.rows[(i-1)%16+1]
    assert(card.tool==tool and card:IsShown())
    return card
end
for i,tool in ipairs(FS.Workspace.tools) do
    local card=libraryCard(i,tool)
    if card.options:IsShown() then
        options=options+1; card.options:Click(); Drain()
    end
    libraryCard(i,tool):Click()
    if tool.view then
        local w=FS.modules.Workbench
        assert(w:Data().view==tool.view and w.window:IsShown(),tool.id)
    end
    Drain()
end
for _,name in ipairs(f.moduleOrder) do
    FS:ShowWorkspacePage("modules")
    f.cards[name].card:Click(); Drain()
end
page("settings")
f.advancedMode:Click()
for _,key in ipairs({"setup","layoutPresets","typography","conflicts","nextSteps","patchLog","recovery","credits","minimap","welcome"}) do
    FS:ShowWorkspacePage("settings")
    assert(f[key]:IsShown(),key)
    f[key]:Click(); Drain()
    if key=="layoutPresets" then assert(FS.Installer.draft.nativeLayout==false) end
    if key=="conflicts" then
        local choices=FS.Compatibility.conflictWindow
        assert(choices:IsShown() and choices.nav:IsShown() and choices.plates:IsShown())
        choices.nav:Click()
        assert(FS.Compatibility.window:IsShown() and FS.Compatibility.category=="waypoints")
    end
end
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}, " | "))
print("PASS: "..total.." tools, "..options.." tool settings and "..#f.moduleOrder.." module cards clicked without Lua errors")
""")
