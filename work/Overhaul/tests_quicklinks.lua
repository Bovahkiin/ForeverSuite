local f,W,G=FS.window,FS.Workspace,FS.Guide
local links=f.quickLinks
local slots={unpack(links)}
local basic={"Layout presets","Guide planner","Quest log","Gear check","Online presets"}
local advanced={"Layout Studio","Theme Editor","Raid assistant","Performance","Online presets"}
local icons={"Layout","Compass","Scroll","Shield","Link"}
local advancedIcons={"Layout","Palette","Sword","Activity","Link"}
local tips={}
local function check(full)
    local names,art=full and advanced or basic,full and advancedIcons or icons
    assert(#links==5 and f.quickLinks==links)
    local last=444
    for i,b in ipairs(links) do
        assert(b==slots[i] and b:IsShown() and b.label:GetText()==names[i],names[i])
        assert(b.glyph.fsIconName==art[i] and b.fsHelp and b.fsHelpHooked)
        if not full then tips[i]=b.fsHelp else assert((b.fsHelp==tips[i])==(i==5)) end
        local pos={b:GetPoint()}
        local x,y=pos[#pos-1],-pos[#pos]
        assert(x>=0 and x+b:GetWidth()<=215 and y>=last)
        last=y+b:GetHeight()
    end
    assert(last<677)
end
local function home()
    FS:ShowWorkspacePage("tools")
    assert(f:IsShown() and f.home:IsShown())
end
home(); check(false)
for _,key in ipairs({"library","modules","widgets","profiles","settings","tools"}) do
    f.tabs[key]:Click(); check(false)
    f.advancedMode:Click(); check(true)
    f.basicMode:Click(); check(false)
end
local count=#TEST.frames
for i=1,10 do f.advancedMode:Click(); f.basicMode:Click() end
assert(#TEST.frames==count)
W:ShowQuickSettings(); check(true)
assert(not FS.db.setup.advancedModules)
f.tabs.modules:Click(); check(false)
FS:ConfigureModule("Chat"); check(true)
assert(not FS.db.setup.advancedModules)
home(); check(false)
for _,mode in ipairs({f.advancedMode,f.basicMode}) do
    mode:Click()
    TEST.combat=true
    for _,b in ipairs(links) do b:Click() end
    TEST.combat=false
    assert(f:IsShown() and f.section=="tools" and not f.embeddedPage and not G.active and not FS.Layout.active)
end
print("PASS: Quick Links follow six pages and temporary modes, reuse five buttons and guard combat")

links[1]:Click()
local installer=FS.Installer
assert(installer.layoutOnly and installer.window:IsShown() and not installer.draft.nativeLayout)
installer.window:Hide(); home()
local level=12
UnitLevel=function() return level end
links[2]:Click(); Drain()
assert(G.planner:IsShown() and G.ctx.tab=="level" and f:IsShown() and f.embeddedPage==G.planner)
assert(G.planner:GetWidth()*G.planner:GetScale()<=f.contentWidth+.01)
local chapter=G.ctx.chapter.id
level=60; home(); assert(G.active and G.card:IsShown() and G.planner:GetParent()==UIParent)
links[2]:Click(); Drain()
assert(G.planner:IsShown() and G.ctx.tab=="level")
level=12; home(); links[2]:Click(); Drain()
assert(G.ctx.chapter.id==chapter)
G:Close(); level=60; home(); links[2]:Click(); Drain()
assert(G.planner:IsShown() and G.ctx.chapter.id=="weekly")
G:Close(); home()
links[3]:Click()
assert(FS.modules.Quests.window:IsShown() and f:IsShown() and f.embeddedPage==FS.modules.Quests.window)
home()
local advisor=FS.modules.GearAdvisor
FS:SetModuleEnabled("GearAdvisor",false)
local old=advisor:Data().view
links[4]:Click()
assert(f.embeddedPage and FS.Beginner:ModeContext(f)=="GearAdvisor" and advisor:Data().view==old)
FS:SetModuleEnabled("GearAdvisor",true); home()
links[4]:Click()
assert(advisor:Data().view=="Gear check" and advisor.window:IsShown() and f:IsShown() and f.embeddedPage==advisor.window)
home(); check(false)
print("PASS: Basic Quick Links open layout previews, active or level-based planners, quests and gear with disabled module handling")

local profiles=FS.modules.Profiles
links[5]:Click()
local p=profiles.panel
assert(f.section=="profiles" and p:IsShown() and p.url==profiles.presetDirectory)
p.edit:SetText("unfinished preset")
for _,mode in ipairs({f.advancedMode,f.basicMode}) do
    mode:Click(); links[5]:Click()
    assert(p:IsShown() and p.edit:GetText()=="unfinished preset" and p.url==profiles.presetDirectory)
end
home(); f.advancedMode:Click(); check(true)
links[1]:Click(); assert(FS.Layout.active); FS.Layout:Stop()
home(); links[2]:Click(); assert(f.embeddedPage==FS.ThemeEditor.panel); check(true)
home(); links[3]:Click(); assert(FS.modules.Workbench:Data().view=="Raid & Dungeon Assistant")
assert(f:IsShown() and f.embeddedPage==FS.modules.Workbench.window)
home(); links[4]:Click(); assert(FS.modules.Workbench:Data().view=="Performance")
assert(f:IsShown() and f.embeddedPage==FS.modules.Workbench.window)
home(); links[5]:Click(); check(true)
assert(f.section=="profiles" and p:IsShown() and p.url==profiles.presetDirectory)
f:Hide(); FS:ShowConfig(); check(true)
print("PASS: Advanced Quick Links open all editors and tools, Online presets preserves drafts across switches and repeated clicks")
