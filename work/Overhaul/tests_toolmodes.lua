local f,B,W,P=FS.window,FS.Beginner,FS.modules.Workbench,FS.modules.Profiles
local lib=f.library
local function mode(advanced)
    assert(f.basicMode:IsShown() and f.advancedMode:IsShown())
    assert(f.basicMode.selected==not advanced and f.advancedMode.selected==advanced)
    assert((FS.db.setup.advancedModules==true)==advanced)
end
local function settings(advanced)
    mode(advanced)
    assert(f.preferences:IsShown() and not lib:IsShown())
    for _,key in ipairs({"minimap","welcome","gameWindows","appearance","layoutPresets","recovery","setup","tour","conflicts"}) do
        assert(f[key]:IsShown(),key)
    end
    for _,key in ipairs({"typography","tools","favorites","nextSteps","patchLog","credits","undo","reload","reset"}) do
        assert(f[key]:IsShown()==advanced,key)
    end
    for i,heading in ipairs(f.preferences.headings) do
        assert(heading:IsShown()==(advanced or i==1 or i==3))
        assert(f.preferences.glyphs[i]:IsShown()==heading:IsShown())
    end
end
local function library(advanced)
    mode(advanced)
    assert(lib:IsShown() and not f.preferences:IsShown() and not f.reset:IsShown())
    for i,b in ipairs(lib.filters) do assert(b:IsShown()==(advanced or i<=2)) end
    assert(lib.essentials:IsShown())
end
local function all()
    assert(#lib.matches==#FS.Workspace.tools and lib.filters[1].selected)
end
local function limited()
    assert(lib.essentials.selected and #lib.matches<=10 and #lib.matches>=8 and f.scrollMaximum==0)
end
local function find(id)
    for i,tool in ipairs(lib.matches) do
        if tool.id==id then
            FS:ScrollConfig(68+math.floor((i-1)/2)*104)
            local card=lib.rows[(i-1)%16+1]
            assert(card.tool==tool and card:IsShown())
            return card
        end
    end
    error(id)
end
f.tabs.library:Click()
library(false); limited()
lib.filters[2]:Click()
for _,tool in ipairs(lib.matches) do assert(FS.db.window.pinnedTools[tool.id]) end
FS:SetModuleFilter("waypoint queue")
assert(find("waypoints").options:IsShown())
FS:ClearModuleFilter()
assert(lib.filters[2].selected)
lib.filters[1]:Click()
library(false); all()
local c=find("keywords")
local offset=f.scrollOffset
assert(offset>0)
c.options:Click()
assert(f.embeddedPage==B.toolSettings and B.toolSettings.toolView=="Chat keywords" and f.tabs.library.selected)
B.toolSettings.back:Click()
assert(f.scrollOffset==offset)
library(false); all()
f.tabs.settings:Click()
settings(false)
TEST.combat=true
f.advancedMode:Click()
TEST.combat=false
settings(false)
f.advancedMode:Click()
settings(true)
f.tabs.library:Click()
library(true); all()
lib.filters[5]:Click()
assert(lib.filters[5].selected)
FS:SetModuleFilter("fps")
assert(find("dynamicPerformance"))
FS:ClearModuleFilter()
assert(lib.filters[5].selected)
f.basicMode:Click()
library(false); limited()
f.tabs.tools:Click()
mode(false)
f.home.browse:Click()
library(false); all()
f.tabs.modules:Click()
mode(false)
f.advancedMode:Click()
f.tabs.settings:Click()
settings(true)
f.basicMode:Click()
settings(false)
f.tabs.profiles:Click()
mode(false)
f.tabs.library:Click()
library(false); limited()
print("PASS: library selection, scroll return, full search, category filters, shared mode and nine essential settings")

local function controls(page)
    local n,values=0,0
    local names={}
    for i,row in ipairs(page.rows) do
        if row:IsShown() then
            assert(i==n+1 and row:GetText()~="" and row.action)
            n=n+1
            names[row:GetText()]=true
            if row.fsEclipseSwitch or row.value and row.value:IsShown() then values=values+1 end
        else assert(not row.action) end
    end
    assert(n>0 and f.scrollMaximum==0)
    return n,values,names
end
local function view(key,advanced)
    local p=f.embeddedPage
    mode(advanced)
    assert(p==B.toolSettings and p.toolView==key and p.advanced==advanced and f.tabs.library.selected,key)
    return controls(p)
end
local nviews=0
local function forms()
    local count=0
    for key in pairs(FS.Tools.viewSettings) do
        assert(W:ShowViewSettings(key))
        local countBasic,values,names=view(key,false)
        assert(values<=4,key)
        f.advancedMode:Click()
        local countAdvanced,_,more=view(key,true)
        assert(countAdvanced>countBasic,key)
        for label in pairs(names) do assert(more[label],key.." "..label) end
        f.basicMode:Click()
        assert(view(key,false)==countBasic)
        count=count+1
    end
    return count
end
local initial=next(FS.db.extras.alerts)
local undo=FS.Extensions.undo[1]
nviews=forms()
local frames=#TEST.frames
assert(nviews==22 and forms()==nviews and #TEST.frames==frames)
assert(FS.Extensions.undo[1]==undo and next(FS.db.extras.alerts)==initial)
local function state(row)
    if row.fsEclipseSwitch then return row.fsEclipseOn end
    if row.value and row.value:IsShown() then return row.value:GetText() end
end
local clicked=0
for _,advanced in ipairs({false,true}) do
    if advanced then f.advancedMode:Click() end
    for key in pairs(FS.Tools.viewSettings) do
        assert(W:ShowViewSettings(key))
        view(key,advanced)
        for _,r in ipairs(B.toolSettings.rows) do
            local old=state(r)
            if r:IsShown() and old~=nil then
                r:Click()
                assert(state(r)~=old,key.." "..r:GetText())
                for _=1,100 do
                    if state(r)==old then break end
                    r:Click()
                end
                assert(state(r)==old,key.." "..r:GetText())
                clicked=clicked+1
            end
        end
    end
end
assert(clicked==113)
W:ShowViewSettings("Alerts","Waypoint arrival")
f.basicMode:Click()
assert(B.toolSettings.toolCategory=="Waypoint arrival")
B.toolSettings.rows[1]:Click()
local category=B.toolSettings.toolCategory
assert(category~="Waypoint arrival")
f.advancedMode:Click()
assert(B.toolSettings.toolCategory==category)
W:ShowViewSettings("Chat history")
local previous=FS.db.extras
local saved=previous.captureChat
local target=P:Snapshot()
target.extras.captureChat=not saved
assert(P:Load("Travel","automatic",target))
view("Chat history",true)
local row=B.toolSettings.rows[1]
assert(state(row)==not saved)
row:Click()
assert(FS.db.extras.captureChat==saved and previous.captureChat==saved)
FS.AFK:Settings()
local afk=B.afkSettings
assert(afk==f.embeddedPage and controls(afk)==3)
f.basicMode:Click()
assert(afk==f.embeddedPage and controls(afk)==2)
local old=FS.db.qol.afkMode
afk.rows[1]:Click()
assert(FS.db.qol.afkMode==not old and afk.rows[1].fsEclipseOn==not old)
afk.rows[1]:Click()
assert(FS.db.qol.afkMode==old)
f.advancedMode:Click()
afk.rows[3]:Click()
assert(f.embeddedPage.fsSettingsName=="QoL" and f.advancedBar.owner=="QoL")
print("PASS: 22 tool forms, "..clicked.." setting clicks, category retention, profile rebinding, frame reuse and AFK settings")
