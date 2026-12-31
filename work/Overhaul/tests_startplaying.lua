local f,B,W,G=FS.window,FS.Beginner,FS.Workspace,FS.Guide
local level=12
UnitLevel=function() return level end
local function home()
    FS:ShowWorkspacePage("tools")
    assert(f:IsShown() and f.home:IsShown())
end
local pins=FS.db.window.pinnedTools
local current,theme=FS.db.profiles.current,FS.db.appearance.theme
local enabled={}
for _,key in ipairs(f.moduleOrder) do enabled[key]=FS:IsModuleEnabled(key) end
home()
assert(f.home.play:IsShown() and not f.home.edit:IsShown())
assert(f.home.guide.label:GetText()=="Leveling guide")
TEST.combat=true; f.home.play:Click(); f.home.guide:Click()
assert(f:IsShown() and not G.active and FS.Installer:NeedsSetup())
TEST.combat=false
f.home.play:Click(); Drain()
assert(not f:IsShown() and not G.active and FS.db.setup.dismissed and not FS.db.setup.completed)
assert(FS.db.window.pinnedTools==pins and FS.db.profiles.current==current and FS.db.appearance.theme==theme)
for name,state in pairs(enabled) do assert(FS:IsModuleEnabled(name)==state,name) end
home(); assert(not f.home.play:IsShown() and f.home.edit:IsShown())
f.home.guide:Click(); Drain()
assert(not f:IsShown() and G.card:IsShown() and G.ctx.tab=="level")
local chapter=G.ctx.chapter.id
level=60; home(); assert(f.home.guide.label:GetText()=="Resume guide")
level=12
f.home.guide:Click(); Drain()
assert(not f:IsShown() and G.ctx.chapter.id==chapter)
G:Close()
level=60; home(); assert(f.home.guide.label:GetText()=="Weekly guide")
f.home.guide:Click(); Drain()
assert(G.card:IsShown() and G.ctx.chapter.id=="weekly" and G.card.title:GetText()=="Weekly Guide")
G:Close()
print("PASS: one-click start preserves existing choices and routes to leveling, the active guide or weekly activities")

for _,value in ipairs({12,60}) do
    level=value; home(); f.home.essentials:Click()
    local lib=f.library
    assert(f.libraryFilter=="Essentials" and #lib.matches<=10 and #lib.matches>=8 and f.scrollMaximum==0)
    assert(lib.matches[1].id==(value==60 and "weeklyGuide" or "levelGuide"))
    assert(lib.essentials.selected)
    lib.filters[1]:Click()
    assert(#lib.matches==#W.tools)
end
local world={}
f.advancedMode:Click()
assert(f.library.filters[5]:IsShown())
f.library.filters[5]:Click()
for _,tool in ipairs(f.library.matches) do world[tool.id]=true end
for _,g in ipairs(W.guides) do
    assert(world[g.id] and W.byID[g.id].open==g.run)
    local matches=B:Find(g.text,"All")
    local found=0
    for _,r in ipairs(matches) do if r.text==g.text then found=found+1 end end
    assert(found==1,g.id)
    g.run(); Drain()
    assert(G.planner:IsShown() and f:IsShown() and f.embeddedPage==G.planner)
    assert(G.planner:GetParent()==f.bodyContent and G.planner:GetWidth()*G.planner:GetScale()<=f.contentWidth+.01)
    assert((G.ctx.tab=="daily" and G.ctx.chapter.id or G.ctx.tab)==g.key)
    G:Close()
    assert(not f.embeddedPage and not G.active and G.planner:GetParent()==UIParent)
    home()
end
local function search(text)
    FS:SetModuleFilter(text)
    local set={}
    for _,tool in ipairs(f.library.matches) do set[tool.id]=true end
    return set
end
assert(search("weeklies").weeklyGuide and search("field of honor").weeklyGuide)
assert(search("fps").dynamicPerformance and search("dps").Combat and search("quest tracker").quests)
local arrows=search("arrow")
assert(arrows.map and not arrows.gathering and not arrows.rares)
FS:ClearModuleFilter()
FS:ShowWorkspacePage("library")
f.basicMode:Click()
local function hasRow(query,filter,owner,key)
    for _,entry in ipairs(B:Find(query,filter)) do
        if entry.row and entry.row.owner==owner and entry.row.key==key then return true end
    end
end
assert(not hasRow("bags","All","Bags","height"))
assert(hasRow("bags height","All","Bags","height") and hasRow("bags","Settings","Bags","height"))
print("PASS: essentials fit without scrolling, all guides in World, plain-language search and specific settings retained")

for _,group in ipairs({{"Bags","Bank","Vendor"},{"Map","MinimapButtons","Quests"},{"Loot","LootFeed"},
    {"Gear","GearAdvisor","TalentAdvisor"},{"UnitFrames","Nameplates","Buffs"},
    {"ActionBars","Bindings","Cooldowns"},{"Chat","Social","Guild"}}) do
    B:ShowModule(group[1])
    local page=B.moduleWindow
    for i,name in ipairs(group) do
        local tab=page.related[i]
        assert(tab:IsShown() and tab:GetText()==B:Title(name))
        tab:Click()
        assert(page.owner==name and tab.fsEclipseSelected and FS:IsModuleEnabled(name)==enabled[name],name)
    end
end
B:ShowModule("Character")
for _,tab in ipairs(B.moduleWindow.related) do assert(not tab:IsShown()) end
home()
FS:SetModuleEnabled("Quests",false)
home()
assert(f.home.buttons[2].setup:IsShown())
f.home.buttons[2]:Click()
assert(f.embeddedPage==B.moduleWindow and B.moduleWindow.owner=="Quests" and not FS:IsModuleEnabled("Quests"))
for i=1,16 do pins[W.tools[i].id]=true end
W:ShowQuickSettings()
assert(f.section=="tools" and f.scrollMaximum>0 and f.scrollOffset==f.scrollMaximum)
print("PASS: related settings preserve independent switches, inactive shortcuts lead to setup, quick settings visible with many pins")
