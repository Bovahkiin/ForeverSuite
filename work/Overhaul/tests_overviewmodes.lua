local f,W=FS.window,FS.Workspace
local h=f.home
local function check(advanced,expectedPins)
    assert(f.section=="tools" and f.title:GetText()=="Overview" and h:IsShown())
    assert(f.basicMode:IsShown() and f.advancedMode:IsShown())
    assert(f.basicMode.selected==not advanced and f.advancedMode.selected==advanced)
    assert(h.session:IsShown()==advanced and h.quick:IsShown() and h.guide:IsShown() and h.theme:IsShown())
    assert(h.quick:GetWidth()==(advanced and 420 or 852))
    local switches,controls=0,{}
    for i,b in ipairs(h.buttons) do
        assert(b:IsShown()==(advanced or i<=3 or i==6),i)
        if b:IsShown() then
            switches=switches+1
            if not advanced then assert(b.summary:IsShown() and b.summary:GetText()~="") end
            if advanced and b.summary then assert(not b.summary:IsShown()) end
            assert(b.track:IsShown() and b.dot:IsShown())
            assert(b.track.layer=="ARTWORK" and b.dot.layer=="OVERLAY" and b.dot.sublevel>0)
            assert(b.dot.point[2]==b.track and (b.dot.point[4]==3 or b.dot.point[4]==18))
            assert(math.abs(b.track.color[1]-b.dot.color[1])>.3)
            local pos={b:GetPoint()}
            local x,y=pos[#pos-1],-pos[#pos]
            local right,bottom=x+b:GetWidth(),y+b:GetHeight()
            assert(x>=0 and y>=50 and right<=h.quick:GetWidth() and bottom<=h.quick:GetHeight())
            for _,r in ipairs(controls) do
                assert(x>=r.right or y>=r.bottom or right<=r.x or bottom<=r.y)
            end
            controls[#controls+1]={x=x,y=y,right=right,bottom=bottom}
        end
    end
    assert(switches==(advanced and 6 or 4))
    local count=0
    for _,b in ipairs(h.pins) do
        if b:IsShown() then
            assert(b.tool and FS.db.window.pinnedTools[b.tool.id])
            count=count+1
        else assert(not b.tool) end
    end
    assert(count==(advanced and expectedPins or math.min(4,expectedPins)))
    assert(h.allPins:IsShown()==(not advanced and expectedPins>4))
    assert(h.empty:IsShown()==(expectedPins==0))
    if not advanced then assert(f.scrollOffset==0 and f.scrollMaximum==0) end
end
local pins=FS.db.window.pinnedTools
local originalProfile=FS.db.profiles.current
local fpsCalls=0
GetFramerate=function() fpsCalls=fpsCalls+1; return 72 end
local tick=f:GetScript("OnUpdate")
FS:ShowWorkspacePage("tools")
check(false,4)
assert(h.play:IsShown() and not h.edit:IsShown())
for i,s in ipairs(W.switches) do
    local b=h.buttons[i]
    if b:IsShown() then
        local first=W:QuickValue(s)
        b:Click()
        assert(W:QuickValue(s)~=first,s.key)
        b:Click()
        assert(W:QuickValue(s)==first,s.key)
    end
end
local before=fpsCalls
FS:LayoutConfigText()
tick(f,3)
assert(fpsCalls==before,"hidden session still sampled FPS")
local undo=FS.Extensions.undo[1]
f.advancedMode:Click()
check(true,4)
assert(h.play:IsShown() and not h.edit:IsShown() and h.stats[1].value:GetText()=="72 FPS")
before=fpsCalls
tick(f,2.1)
assert(fpsCalls==before+1)
f.basicMode:Click()
check(false,4)
assert(FS.Extensions.undo[1]==undo and FS.db.profiles.current==originalProfile and FS.db.window.pinnedTools==pins)
for id in pairs(pins) do pins[id]=false end
FS:RefreshConfig()
check(false,0)
h.empty:Click()
assert(f.section=="library" and #f.library.matches==#W.tools)
for i=1,16 do pins[W.tools[i].id]=true end
for _,dim in ipairs({{1024,600},{1280,720},{1920,1080},{3440,1440}}) do
    UIParent:SetSize(unpack(dim))
    f.tabs.tools:Click()
    check(false,16)
    assert(h.allPins.label:GetText():find("16"))
    h.allPins:Click()
    assert(f.section=="library" and f.library.filters[2].selected and #f.library.matches==16 and f.scrollOffset==0)
    for _,tool in ipairs(f.library.matches) do assert(pins[tool.id]) end
end
f.tabs.tools:Click()
f.advancedMode:Click()
check(true,16)
assert(f.scrollMaximum>0)
FS:ScrollConfig(f.scrollMaximum)
f.tabs.profiles:Click()
f.basicMode:Click()
f.tabs.tools:Click()
check(false,16)
local frames=#TEST.frames
for i=1,4 do
    f.advancedMode:Click(); check(true,16)
    f.basicMode:Click(); check(false,16)
end
assert(#TEST.frames==frames and FS.db.window.pinnedTools==pins)
print("PASS: Overview modes, 4 switches, 6 switches, no hidden FPS reads, 0 to 16 pins, four viewports and frame reuse")

local function quick()
    SlashCmdList.FOREVERSUITEBETA("quick")
    check(true,16)
    assert(f.quickSettingsView and not FS.db.setup.advancedModules and f.scrollMaximum==f.scrollOffset)
end
quick()
f.tabs.modules:Click()
assert(f.basicMode.selected and not f.quickSettingsView)
f.tabs.tools:Click()
check(false,16)
quick()
f:Hide()
FS:ShowConfig()
check(false,16)
quick()
FS:SetModuleFilter("gear")
assert(f.section=="library" and f.basicMode.selected)
FS:ClearModuleFilter()
check(false,16)
quick()
f.basicMode:Click()
check(false,16)
quick()
f.advancedMode:Click()
assert(FS.db.setup.advancedModules and not f.quickSettingsView)
f.tabs.settings:Click()
assert(f.advancedMode.selected)
f.tabs.tools:Click()
f.basicMode:Click()
check(false,16)
local found=false
for _,hit in ipairs(FS.Beginner:Find("Quick Settings","Settings")) do
    if hit.text=="Quick Settings" then found=true; hit.run(); break end
end
assert(found)
check(true,16)
assert(not FS.db.setup.advancedModules)
h.theme:Click()
assert(f.embeddedPage==FS.themePicker and not f.quickSettingsView)
FS.themePicker.back:Click()
check(false,16)
TEST.combat=true
f.advancedMode:Click()
W:ShowQuickSettings()
TEST.combat=false
check(false,16)
print("PASS: temporary Quick Settings, search, close and reopen, explicit preference, theme return and combat guards")
