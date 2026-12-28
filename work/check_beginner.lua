-- TEST: Unchanged quest tracker content updates distance without rebuilding text and geometry
ResetTest(); local FS=ForeverSuite; local Q,H=FS.modules.Quests,FS.HUD
Q.rows={{id=987,title='Collect supplies',complete=false,objectives={'0 / 5'},details={{text='0 / 5',have=0,need=5}},distance=80}}
Q:UpdateTracker(true)
local fit=H.FitButton; local calls=0
H.FitButton=function(self,...) calls=calls+1; return fit(self,...) end
for i=1,10 do Q:UpdateTracker(true) end
assert(calls==0)
Q.rows[1].distance=40; Q:UpdateTracker(true)
assert(Q.tracker.cards[1].distance:GetText()=='40y' and calls==0)
Q.rows[1].details[1].text='1 / 5'; Q.rows[1].details[1].have=1; Q:UpdateTracker(true)
assert(calls>0)
H.FitButton=fit

-- TEST: Every tool view has a compact summary and opens only its own relevant settings
ResetTest(); local FS=ForeverSuite; FS:ShowWorkspacePage('home')
local W,T=FS.modules.Workbench,FS.Tools
W.prepActivity=nil; W.journalInstance=nil
for _,view in ipairs(W.views) do
    W:Choose(view)
    local f=W.window; local help=assert(T.viewHelp[view],view)
    assert(f.heading:GetText()==(view=="Alt Tracker" and "Alt Manager" or view) and f.summary:GetText()==help.summary,view)
    assert(f.inputLabel:IsShown()==f.input:IsShown(),view)
    if T.viewSettings[view] then
        assert(f.toolSettings:IsShown(),view)
        assert(W:ShowViewSettings(view),view)
        assert(FS.Beginner.toolSettings.title:GetText()==view..' settings',view)
        assert(not W.window:IsShown() and (not FS.Beginner.moduleWindow or not FS.Beginner.moduleWindow:IsShown()),view)
    else assert(not f.toolSettings:IsShown(),view) end
end

-- TEST: Empty tools offer a working next step and disable selection-only operations
ResetTest(); local FS=ForeverSuite; local W=FS.modules.Workbench
FS:ShowConfig(); FS.db.extras.runNotes={}; W:Choose('Run Notes')
local f=W.window
assert(f.emptyTitle:IsShown() and f.emptyTitle:GetText()=='No run notes yet')
assert(f.emptyAction:IsShown() and not f.actionButtons[2]:IsEnabled() and not f.actionButtons[3]:IsEnabled())
assert(not f.input:IsShown() and not f.previous:IsShown() and not f.next:IsShown() and f:GetHeight()<600)
f.emptyAction:Click(); assert(FS.Extensions.form:IsShown())
FS.Extensions.form.cancel:Click()
FS.db.extras.waypointQueue={}; FS.db.map.pins={}; W:Choose('Waypoint queue')
assert(f.emptyAction:GetText()=='Save a location pin' and not f.actionButtons[1]:IsEnabled())
f.emptyAction:Click()
assert(FS.modules.Map.window:IsShown() and not W.window:IsShown())
assert(FS.modules.Map.window.inputLabel:GetText()=='Pin name')

-- TEST: Tool shortcuts open view-specific preferences and filtering clears stale selections
ResetTest(); local FS=ForeverSuite; local W=FS.modules.Workbench
FS:ShowWorkspacePage('allTools')
for _,row in ipairs(FS.Workspace.rows) do
    if row:IsShown() and row.tool.id=='rares' then row.settings:Click(); break end
end
assert(FS.Beginner.toolSettings.title:GetText()=='Rare sightings settings')
assert(not FS.modules.Map.settings or not FS.modules.Map.settings:IsShown())
local before=FS.db.extras.discovery.enabled
FS.Beginner.toolSettings.rows[1]:Click()
assert(FS.db.extras.discovery.enabled~=before and FS.db.map.enabled)
local C=FS.modules.Cooldowns
C:ShowWindow(); C.window.input:SetText('123')
C.window.input.scripts.OnTextChanged(C.window.input)
assert(C.window.actionButtons[1]:IsEnabled())
C.window.actionButtons[1]:Click()
C.window.cells[1]:Click(); assert(C.selected and C.window.actionButtons[3]:IsEnabled())
C.window.search:SetText('no-such-spell'); C.window.search.scripts.OnTextChanged(C.window.search)
assert(not C.selected and not C.window.actionButtons[3]:IsEnabled())

-- TEST: Hidden native windows stay unskinned until shown and idle discovery skips their children
ResetTest(); local FS=ForeverSuite; local old=SpellBookFrame
local frame=CreateFrame('Frame','SpellBookFrame',UIParent); frame:Hide()
for i=1,40 do CreateFrame('Button',nil,frame) end
local before=#TEST.frames
FS.NativeWindows:Refresh()
assert(#TEST.frames==before and not FS.NativeWindows.windows[frame])
local visited=0; local children=frame.GetChildren
frame.GetChildren=function(...) visited=visited+1; return children(...) end
FS.Style:Discover(); FS.Style:Discover()
assert(visited==0 and not FS.Typography.events:GetScript('OnUpdate'))
frame:Show(); assert(FS.NativeWindows.windows[frame])
frame:Hide(); SpellBookFrame=old

-- TEST: Workspace separates opening tools from settings and saves directory pins per profile
ResetTest(); local FS=ForeverSuite; FS:ShowWorkspacePage('home')
local W,f,P=FS.Workspace,FS.window,FS.modules.Profiles
assert(f.author:GetText()=='Made by DeluxiZ' and f.title:GetText()=='Control Center')
assert(f.tabs.profiles:IsShown() and f.tabs.settings:IsShown() and f.tabs.modules:IsShown())
assert(W.rows[1].tool.id=='bags' and W.rows[1].open:GetText()=='Open Bags')
W.rows[1].open:Click(); assert(FS.modules.Bags.window:IsShown() and not f:IsShown())
FS:ShowConfig(); assert(f.workspacePage=='tools')
local function find(id)
    for _,row in ipairs(W.rows) do if row:IsShown() and row.tool.id==id then return row end end
end
local vendor=assert(find('vendor'))
assert(vendor.summary:GetText():find('junk',1,true) and vendor.pin:GetText()=='Pin')
vendor.pin:Click(); vendor=assert(find('vendor')) -- pinned tools move to the top
assert(vendor.pin:GetText()=='Unpin' and FS.db.profiles.saved.Default.window.pinnedTools.vendor)
assert(find('vendor'))
find('vendor').settings:Click(); assert(FS.Beginner.moduleWindow:IsShown() and f:IsShown() and f.embeddedPage==FS.Beginner.moduleWindow)
FS.Beginner.moduleWindow.back:Click(); assert(f.workspacePage=='tools' and find('vendor'))
assert(P:Save('Alternate workspace')); find('vendor').pin:Click(); assert(find('vendor').pin:GetText()=='Pin')
assert(P:Load('Default') and find('vendor').pin:GetText()=='Unpin')
f.moduleSearch:SetText('waypoint'); f.moduleSearch.scripts.OnTextChanged(f.moduleSearch)
assert(f.workspacePage=='tools' and find('waypoints') and not find('vendor'))
f.tabs.modules:Click(); FS:ClearModuleFilter(); FS:SetModuleEnabled('Bags',false)
assert(f.cards.Bags.toggle:IsShown() and f.cards.Bags.toggle:GetText()=='Disabled')
f.tabs.home:Click(); assert(find('bags') and not find('bags').open:IsEnabled())

-- TEST: Continue playing opens real plans and compact pins keep their help without extra text
ResetTest(); local FS=ForeverSuite; local W=FS.Workspace; local tools=FS.modules.Workbench
local A=FS.modules.TalentAdvisor
FS:ShowWorkspacePage('home'); assert(not W.resumeHeading:IsShown())
assert(W.rows[1].summary:IsShown() and W.rows[1].summary:GetText()==W.rows[1].tool.description)
FS.db.extras.waypointQueue={{map=12,x=.5,y=.5,name='Camp'}}
FS.db.auctionHouse.shopping[123]=2
local selected=A.Selected
A.Selected=function() return {name='My leveling build'} end
FS.db.talentAdvisor.selected='test-plan'
FS:RefreshConfig()
assert(W.resumeHeading:IsShown() and W.resume[1]:GetText():find('Camp',1,true))
assert(W.resume[2]:GetText():find('My leveling build',1,true) and W.resume[3]:IsShown())
W.resume[1]:Click(); assert(tools:Data().view=='Waypoint queue' and tools.window:IsShown())
FS:ShowWorkspacePage('home'); W.resume[3]:Click()
assert(tools:Data().view=='Next steps' and tools.window.search:GetText()=='[Shopping]')
tools:Choose('Next steps'); assert(tools.window.search:GetText()=='')
FS.db.map.enabled=false; FS.db.talentAdvisor.enabled=false; FS:ShowWorkspacePage('home')
assert(W.resume[1]:GetText():find('Shopping goals',1,true) and not W.resume[2]:IsShown())
A.Selected=selected

-- TEST: Performance captures report real available metrics and discard old session samples
ResetTest(); local FS=ForeverSuite; local P=FS.Performance
local profiler,oldEnum=C_AddOnProfiler,Enum
local refresh,memory,fps=UpdateAddOnMemoryUsage,GetAddOnMemoryUsage,GetFramerate
local reads=0; P.samples={}
Enum={AddOnProfilerMetric={RecentAverageTime=1,PeakTime=2}}
C_AddOnProfiler={GetAddOnMetric=function(name,metric) assert(name=='ForeverSuite'); return metric/2 end}
UpdateAddOnMemoryUsage=function() reads=reads+1 end
GetAddOnMemoryUsage=function(name) assert(name=='ForeverSuite'); return 4096 end
GetFramerate=function() return 75 end
SlashCmdList.FOREVERSUITE('perf Login')
assert(P.samples[1].average==.5 and P.samples[1].peak==1 and P.samples[1].memory==4 and P.samples[1].fps==75)
for i=1,6 do SlashCmdList.FOREVERSUITE('perf Dungeon '..i) end
assert(#P.samples==6 and P.samples[6].label=='Dungeon 1' and reads==7)
SlashCmdList.FOREVERSUITE('perf'); assert(reads==7)
C_AddOnProfiler=nil; UpdateAddOnMemoryUsage=function() error('unavailable') end; GetFramerate=nil
SlashCmdList.FOREVERSUITE('perf Fallback')
assert(P:Describe(P.samples[1]):find('unavailable',1,true) and P.samples[1].memory==nil)
P.samples={}; C_AddOnProfiler=profiler; Enum=oldEnum
UpdateAddOnMemoryUsage,GetAddOnMemoryUsage,GetFramerate=refresh,memory,fps

-- TEST: The wizard stages theme, frame layout, storage layout and play style
ResetTest(); local FS=ForeverSuite; local I=FS.Installer
FS.db.layout.frames.Clock={x=40,y=350,scale=1.2}; FS.db.appearance.theme='Emerald Dream'
I:Show(); local f=I.window
assert(I.step==2 and I:StepIndex()==1)
f.choices[2]:Click(); f.next:Click()
assert(I.step==5 and I:StepIndex()==2)
f.choices[2]:Click(); f.next:Click()
assert(I.step==7 and I:StepIndex()==3 and f.storagePreview:IsShown())
f.choices[4]:Click(); assert(I.draft.storage=='Ledger' and FS.db.bags.storageLayout=='Satchels')
f.next:Click()
assert(I.step==4 and I:StepIndex()==4)
f.choices[3]:Click(); f.next:Click()
assert(I.step==8 and I:StepIndex()==5)
assert(f.choices[1]:IsShown() and f.choices[2]:IsShown())
assert(f.choices[1]:GetText():find('Waypoint:',1,true) and f.choices[2]:GetText():find('Nameplates:',1,true))
f.next:Click()
assert(I.step==6 and I:StepIndex()==6 and f.next:GetText()=='Apply & finish')
local summary=f.description:GetText()
assert(summary:find('Theme: Void Forge',1,true) and summary:find('Layout: Standard',1,true)
    and summary:find('Bags & bank: Ledger',1,true) and summary:find('Profile: PvP',1,true))
assert(FS.db.appearance.theme=='Emerald Dream' and FS.db.layout.frames.Clock.x==40 and FS:IsModuleEnabled('Quests'))
f.previous:Click(); assert(I.step==8); f.previous:Click(); assert(I.step==4); f.previous:Click(); assert(I.step==7)
f.previous:Click(); assert(I.step==5); f.previous:Click(); assert(I.step==2)
f.recommended:Click(); assert(I.step==6 and I.draft.layout=='Layout 1' and I.draft.preference=='Casual')
I:Dismiss(); assert(not FS.db.setup.completed and FS.db.appearance.theme=='Emerald Dream')
assert(FS.db.bags.storageLayout=='Satchels')

-- TEST: Finishing recommended setup applies profile and text then opens a dismissible four tip tour
ResetTest(); local FS=ForeverSuite; local I=FS.Installer
I:Show(); I:Recommended(); I.draft.nativeLayout=false; I:Refresh(); I.window.next:Click()
assert(FS.db.setup.completed and not I.window:IsShown() and FS.db.typography.global.size==14)
assert(FS.db.profiles.saved[FS.db.profiles.current].typography.global.size==14)
assert(FS.Beginner.tourWindow:IsShown() and FS.Beginner.tourStep==1)
local tour=FS.Beginner.tourWindow
assert(tour.frameStrata=='FULLSCREEN_DIALOG' and tour.highlight.frameStrata==tour.frameStrata)
assert(tour:GetFrameLevel()>tour.highlight:GetFrameLevel() and not FS.Themes.frames[tour.highlight])
assert(tour.point[1]=='TOP' and tour.point[2]==FS.window.moduleSearch and tour.highlight.point[2]==FS.window.moduleSearch)
for step,page in ipairs({'settings','modules','profiles'}) do
    tour.next:Click(); assert(FS.Beginner.tourStep==step+1 and FS.window.workspacePage==page)
    assert(tour.point[2]==FS.window.tabs[page] and tour.highlight.point[2]==FS.window.tabs[page])
end
FS.Beginner.tourWindow.next:Click(); assert(FS.db.setup.tourCompleted and not FS.Beginner.tourWindow:IsShown())
FS.Beginner:ShowTour(); FS.window:Hide(); assert(not tour:IsShown() and not tour.highlight:IsShown())
FS.Beginner:ShowTour(); FS.Beginner.tourWindow.dismiss:Click(); assert(FS.db.setup.tourDismissed)
I:Show(); I.draft.layout='Keep current'; I.step=3; assert(I:Apply()); assert(not FS.Beginner.tourWindow:IsShown())

-- TEST: Every setup layout theme and text page previews the same neutral player target pet chat and quest layout
ResetTest(); local FS=ForeverSuite; local I=FS.Installer; I:Show()
for _,step in ipairs({2,5,3,6}) do
 I.step=step; I:Refresh(); assert(I.window.layoutPreview:IsShown() and not I.window.design:IsShown())
 for _,id in ipairs({'Unit:player','Unit:target','Unit:pet','ChatFrame1','QuestTracker'}) do assert(I.window.layoutPreview.parts[id].frame:IsShown()) end
end
I.step=2; I:Refresh()
for index,choice in ipairs(I.themeChoices) do
 I.window.choices[index]:Click()
 local idx=FS.Themes:Index(choice[2])
 if idx then
  assert(FS.Themes.frames[I.window.layoutPreview].parts[1].texture==FS.Themes:Asset(idx,'Panel'))
 else
  assert(not FS.Themes.frames[I.window.layoutPreview].parts[1]:IsShown())
 end
 assert(FS.db.appearance.theme=='Celestial Titan')
end
I.step=3; I:Refresh(); I.window.choices[4]:Click(); assert(I.window.layoutPreview.parts['Unit:player'].frame.label.font[2]==13 and not I.window.themeSample:IsShown())
I:Dismiss()

-- TEST: Module cards open independent basic screens with real options and automatic saving
ResetTest(); local FS=ForeverSuite; FS:ShowConfig(); local B=FS.Beginner
FS.window.cards.GearAdvisor.card:Click()
assert(B.moduleWindow:IsShown() and B.moduleWindow:GetParent()==FS.window.bodyContent and FS.window:IsShown() and FS.window.embeddedPage==B.moduleWindow)
assert(B.moduleWindow.description:GetText():find('better for your class',1,true))
local rows=B:Options('GearAdvisor'); local before=rows[1].ref[rows[1].key]
B.moduleWindow.rows[2]:Click(); assert(rows[1].ref[rows[1].key]~=before)
assert(FS.db.profiles.saved[FS.db.profiles.current].gearAdvisor.preset==FS.db.gearAdvisor.preset)
B.moduleWindow.rows[1]:Click(); assert(not FS:IsModuleEnabled('GearAdvisor') and B.moduleWindow.rows[1]:GetText()=='Module disabled')
B.moduleWindow.back:Click(); assert(FS.window:IsShown() and not B.moduleWindow:IsShown())

-- TEST: All dashboard modules have a beginner explanation and no more than four quick settings
ResetTest(); local FS=ForeverSuite; FS:ShowConfig(); local B=FS.Beginner
for _,name in ipairs(FS.window.moduleOrder) do
 assert(B.help[name],name); assert(B:ShowModule(name)); assert(#B:Options(name)<=4)
 assert(B.moduleWindow:IsShown() and FS.window:IsShown() and FS.window.embeddedPage==B.moduleWindow)
 assert(FS.window:GetHeight()*FS.window:GetScale()<=UIParent:GetHeight()-30)
 B.moduleWindow.back:Click()
end

-- TEST: More options and all custom forms are standalone screens with a working Control Center return
ResetTest(); local FS=ForeverSuite; FS:ShowConfig(); local B=FS.Beginner
for _,name in ipairs(FS.window.moduleOrder) do
 assert(B:ShowModule(name))
 FindButton(B.moduleWindow,'More options'):Click()
 local module=FS.modules[name]
 local panel=(name=='Bags' or name=='Vendor') and FS.window.settings or module.settings
 assert(panel and panel:IsShown() and panel:GetParent()==FS.window.bodyContent,name)
 assert(FS.window:IsShown() and FS.window.embeddedPage==panel and not B.moduleWindow:IsShown() and FS.settingsScreen==panel,name)
 local back=panel.back or panel.fsForm and panel.fsForm.back
 assert(back,name); back:Click(); assert(FS.window:IsShown() and not panel:IsShown(),name)
end

-- TEST: Plain language search finds text sizing pet feeding lost arrows moving bags and exact options
ResetTest(); local FS=ForeverSuite; FS:ShowConfig(); local B=FS.Beginner
for _,query in ipairs({'text size','restore waypoint','feed pet','move bags','minimap style'}) do
 local rows=B:Find(query); assert(#rows>0,query); assert(type(rows[1].run)=='function')
end
FS.window.moduleSearch:SetText('text size'); FS.window.moduleSearch.scripts.OnTextChanged(FS.window.moduleSearch); FS.window.moduleSearch.scripts.OnEnterPressed(FS.window.moduleSearch)
assert(B.searchWindow:IsShown() and FS.window:IsShown() and FS.window.embeddedPage==B.searchWindow); B.searchWindow.rows[1]:Click(); assert(FS.Typography.window:IsShown() and FS.window.embeddedPage==FS.Typography.window)
B:Search('minimap style'); B.searchWindow.rows[1]:Click(); assert(FS.modules.Map.settings:IsShown())
assert(FS.modules.Map.settings:GetParent()==FS.window.bodyContent and FS.window:IsShown() and FS.window.embeddedPage==FS.modules.Map.settings)

-- TEST: Move Frames selects a handle and centers aligns or restores only that selected frame
ResetTest(); local FS=ForeverSuite; local L=FS.Layout; FS:ShowConfig(); L:Start()
L:Select('Unit:pet'); assert(L.selected=='Unit:pet' and L.overlay.center:IsEnabled())
local playerBefore=L:Placements()['Unit:player']; assert(L:AlignSelected('center'))
assert(L:Placements()['Unit:pet'].x==0 and L:Placements()['Unit:player']==playerBefore)
assert(L:AlignSelected('below')); assert(L:Placements()['Unit:pet'].y<400)
assert(L:AlignSelected('restore') and L:Placements()['Unit:pet']==nil)
L:Select('Unit:player'); assert(not L:AlignSelected('below'))
assert(L:SaveChanges(false)); assert(FS.db.profiles.saved[FS.db.profiles.current].layout.frames['Unit:pet']==nil)
L:Stop()

-- TEST: Move Frames aligns to a chosen reference without moving it or saving the preview
ResetTest(); local FS=ForeverSuite; local L=FS.Layout
local function frame(id,x,y,w,scale)
    local f=CreateFrame('Frame',nil,UIParent); f:SetSize(w,40); f:SetScale(scale)
    f:SetPoint('CENTER',UIParent,'CENTER')
    f.GetCenter=function() return x/scale,y/scale end
    f.GetEffectiveScale=function(self) return self:GetScale()*UIParent:GetEffectiveScale() end
    L:Register(id,f,id)
    return f
end
local first=frame('AlignSelectedTest',400,250,120,1.2)
local second=frame('AlignReferenceTest',600,350,80,.8)
L:Start()
local selected=L.handles.AlignSelectedTest
local reference=L.handles.AlignReferenceTest
assert(not L.overlay.sameHeight:IsEnabled())
selected:GetScript('OnMouseDown')(selected,'LeftButton')
reference:GetScript('OnMouseDown')(reference,'RightButton')
assert(L.overlay.sameHeight:IsEnabled() and L.overlay.leftEdges:IsEnabled())
L.overlay.sameHeight:Click()
local pos=L:Placements().AlignSelectedTest
assert(math.abs(pos.y-350)<.01 and math.abs(pos.x-(400-UIParent:GetWidth()/2))<.01)
L.overlay.leftEdges:Click()
pos=L:Placements().AlignSelectedTest
assert(math.abs(pos.x-(640-UIParent:GetWidth()/2))<.01 and math.abs(pos.y-250)<.01)
assert(not L:Placements().AlignReferenceTest and not FS.db.layout.frames.AlignSelectedTest)
selected:GetScript('OnMouseDown')(selected,'RightButton')
assert(not L.overlay.sameHeight:IsEnabled() and not L:AlignSelected('left'))
L.overlay.close:Click()
assert(first:GetPoint()=='CENTER' and select(3,first:GetPoint())=='CENTER')
assert(select(3,second:GetPoint())=='CENTER' and not FS.db.layout.frames.AlignSelectedTest)
for _,id in ipairs({'AlignSelectedTest','AlignReferenceTest'}) do L.targets[id]=nil; L.handles[id]=nil end

-- TEST: Recovery constrains saved frames preserves unrelated settings and commits repaired positions
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner; FS:ShowConfig(); FS.Layout:Collect()
FS.db.layout.frames['Unit:player']={x=9000,y=9000,scale=1}
FS.db.typography.global.size=19; local preset=FS.db.appearance.theme
assert(FS:SettingAction(function() return B:Recover('visible') end))
assert(FS.db.layout.frames['Unit:player'].x<UIParent:GetWidth()/2)
assert(FS.db.layout.frames['Unit:player'].y<=UIParent:GetHeight())
assert(FS.db.typography.global.size==19 and FS.db.appearance.theme==preset)
assert(FS.db.profiles.saved[FS.db.profiles.current].layout.frames['Unit:player'].x==FS.db.layout.frames['Unit:player'].x)
assert(FS.Extensions:Undo()); assert(FS.db.layout.frames['Unit:player'].x==9000)

-- TEST: Recovery search respects external navigation choices and resumes suppressed ForeverSuite quests
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner; local M=FS.modules.Map
M.suppressedQuest=123; M.noNext=true; M.finishedQuest=456
assert(B:RestoreWaypoint()); assert(M.suppressedQuest==nil and M.noNext==nil and M.finishedQuest==nil)
local show=FS.Compatibility.Show; local chosen
FS.Compatibility.Show=function(self,category) chosen=category end
local data=FS.Compatibility:Data(); data.waypoints='RXPGuides'
assert(not B:RestoreWaypoint() and chosen=='waypoints')
FS.Compatibility.Show=show

-- TEST: Beginner actions guard combat and vendor work while large text keeps every screen inside the viewport
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner; FS:ShowConfig()
TEST.combat=true; assert(not B:ShowModule('Chat') and not B:Recover('visible') and not B:RestoreWaypoint()); TEST.combat=false
FS.modules.Vendor.busy=true; assert(not B:ShowRecovery()); FS.modules.Vendor.busy=false
local w,h=UIParent:GetWidth(),UIParent:GetHeight(); UIParent:SetSize(800,600)
FS.db.typography.global.size=24; FS.db.typography.global.scale=1.5; FS.Typography:Apply()
for _,show in ipairs({function() B:ShowModule('Map') end,function() B:Search('feed pet') end,function() B:ShowRecovery() end}) do
 show()
 local f=B.moduleWindow:IsShown() and B.moduleWindow or B.searchWindow:IsShown() and B.searchWindow or B.recoveryWindow
 assert(f and FS.window:IsShown() and FS.window.embeddedPage==f and FS.window:GetHeight()*FS.window:GetScale()<=568 and FS.window:GetWidth()*FS.window:GetScale()<=768)
end
UIParent:SetSize(w,h)

-- TEST: Other addons explains the active provider and replaces the module settings screen
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner; local C=FS.Compatibility
C:Data().waypoints='ForeverSuite'; B:ShowModule('Map'); C:Show('waypoints')
assert(C.window:IsShown() and not B.moduleWindow:IsShown() and FS.window:IsShown() and FS.window.embeddedPage==C.window)
assert(C.window.help:GetText():find('RestedXP',1,true) and C.window.rows[1]:GetText():find('saved choice',1,true))
C.window.later:Click(); assert(not C.window:IsShown() and FS.window:IsShown())

-- TEST: Onboarding PvP and custom selections apply only staged modules and standalone layouts keep the active theme
ResetTest(); local FS=ForeverSuite; local I=FS.Installer
I:Show(); local f=I.window; f.next:Click(); f.choices[3]:Click(); f.next:Click()
assert(I.step==7); f.choices[2]:Click(); f.next:Click()
f.choices[3]:Click()
assert(I.draft.preference=='PvP' and I.draft.modules.Buffs and I.draft.modules.Cooldowns and I.draft.modules.Nameplates and not I.draft.modules.Quests)
assert(FS:IsModuleEnabled('Quests'))
f.choices[4]:Click(); f.choices[7]:Click()
assert(I.draft.preference=='Custom' and I.draft.modules.Quests)
f.choices[3]:Click(); f.next:Click(); assert(I.step==8)
I.draft.nativeLayout=false; f.next:Click(); assert(I.step==6); f.next:Click()
assert(FS.db.setup.completed and FS.db.layout.preset=='Advanced' and not FS:IsModuleEnabled('Quests'))
assert(FS.db.bags.storageLayout=='Field Kit' and FS.db.profiles.saved[FS.db.profiles.current].bags.storageLayout=='Field Kit')
local theme=FS.db.appearance.theme
I:ShowLayouts(); assert(I.layoutOnly and f.next:GetText()=='Apply layout')
f.choices[5]:Click(); f.next:Click(); assert(FS.db.layout.preset=='Questing' and FS.db.appearance.theme==theme and not FS:IsModuleEnabled('Quests'))
assert(FS.db.bags.storageLayout=='Field Kit')

-- TEST: Module directory describes all paged modules and dashboard toggles the actual saved state
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner
FS:ShowConfig(); FS.window.included:Click()
local f=B.directoryWindow
assert(f:IsShown() and FS.window:IsShown() and FS.window.embeddedPage==f and f.title:GetText()=="What's Included?")
assert(f.rows[1]:GetText():find('Bags & Stock  |  Enabled',1,true) and f.rows[1]:GetText():find('favorites',1,true))
f.rows[8]:Click()
assert(f.rows[1]:GetText():find('Map',1,true))
f.rows[1]:Click(); assert(B.moduleWindow:IsShown() and not f:IsShown())
FS:ShowConfig(); FS.window.modulesPage:Click()
f.rows[1]:Click(); assert(not FS:IsModuleEnabled('Bags') and f.rows[1]:GetText():find('Disabled',1,true))
assert(FS.db.profiles.saved[FS.db.profiles.current].bags.enabled==false)
f.rows[1]:Click(); assert(FS:IsModuleEnabled('Bags'))

-- TEST: Config search updates while typing and reset only changes confirmed module settings
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner; B:Search('')
local f=B.searchWindow
f.search:SetText('chat timestamp'); f.search.scripts.OnTextChanged(f.search,true)
assert(f.rows[1]:GetText():lower():find('timestamp',1,true))
FS.db.chat.timestamps=not FS.defaults.chat.timestamps
FS.db.actionBars.fade=50; FS.db.extras.guildNotes.friend='Keep this'; FS.db.chat.enabled=false
assert(B:ConfirmModuleReset('Chat')); B.moduleReset.rows[2]:Click(); assert(FS.db.chat.timestamps~=FS.defaults.chat.timestamps)
B:ConfirmModuleReset('Chat'); B.moduleReset.rows[1]:Click()
assert(FS.db.chat.timestamps==FS.defaults.chat.timestamps and FS.db.actionBars.fade==50 and not FS:IsModuleEnabled('Chat'))
assert(FS.db.extras.guildNotes.friend=='Keep this')
B:ShowModule('ActionBars')
local help=B.moduleWindow.rows[2]
help.scripts.OnEnter(help); assert(GameTooltip.lines[#GameTooltip.lines]:find('pointer',1,true))
help.scripts.OnLeave(help)
assert(B:ResetModule('ActionBars') and FS.db.actionBars.fade==100)

-- TEST: Character overview uses actual equipped item level and Forever profession skill lines
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner
local old={GetAverageItemLevel,GetGuildInfo,GetProfessions,Enum,C_SkillInfo,C_TradeSkillUI}
GetAverageItemLevel=function() return 50,25.5 end
GetGuildInfo=function(unit) assert(unit=='player'); return 'Example Guild' end
GetProfessions=nil; Enum={Profession={Blacksmithing=1,FirstAid=0}}
C_TradeSkillUI={GetProfessionSkillLineID=function(id) return id==1 and 164 or 129 end}
C_SkillInfo={GetSkillLineInfoByID=function(id)
 if id==164 then return {name='Blacksmithing',rank=18,maxRank=75} end
 return {name='First Aid',rank=0,maxRank=75}
end}
FS:ShowConfig(); FS.window.characterOverview:Click()
local f=B.characterOverview
assert(f:IsShown() and FS.window:IsShown() and FS.window.embeddedPage==f)
assert(f.rows[3]:GetText()=='Gold: 100g 0s 0c')
assert(f.rows[4]:GetText()=='Professions: Blacksmithing 18/75')
assert(f.rows[5]:GetText()=='Equipped Item Level: 25.5' and f.rows[6]:GetText()=='Guild: Example Guild')
GetAverageItemLevel,GetGuildInfo,GetProfessions,Enum,C_SkillInfo,C_TradeSkillUI=unpack(old,1,6)

-- TEST: Minimap right-click lists seven shortcuts and Layouts opens the expanded preset picker
ResetTest(); local FS=ForeverSuite; local old=MenuUtil; local menu,owner={},nil
MenuUtil={CreateContextMenu=function(source,build)
 owner=source
 build(source,{CreateButton=function(_,name,run) menu[#menu+1]={name,run} end})
end}
FS:CreateMinimapButton()
local b=FS.minimapButton
b.scripts.OnClick(b,'RightButton')
assert(owner==b and #menu==7)
assert(menu[1][1]=='Config' and menu[2][1]=='Profiles' and menu[3][1]=='Themes' and menu[4][1]=='Layouts' and menu[5][1]=='Modules' and menu[6][1]=='Notifications' and menu[7][1]=='Reload UI')
menu[4][2](); assert(FS.Installer.layoutOnly and FS.LayoutPresets:Valid('Immersive'))
  FS.Installer:Dismiss(); menu[5][2](); assert(FS.window:IsShown() and FS.window.workspacePage=='modules')
local reloads=TEST.reloads or 0; menu[7][2](); assert(TEST.reloads==reloads+1)
MenuUtil=old

-- TEST: Action bar visibility is reversible and quick bind keeps native clicks and saves the selected key
ResetTest(); local FS=ForeverSuite; local A=FS.modules.ActionBars; local B=FS.modules.Bindings
local base=MainActionBar:GetAlpha(); local hovered=false
local oldMouse=MainActionBar.IsMouseOver
MainActionBar.IsMouseOver=function() return hovered end
FS.db.actionBars.fade=50; A:SettingsChanged()
assert(math.abs(MainActionBar:GetAlpha()-base*.5)<.001)
FS.db.actionBars.mouseover=true; A:UpdateVisibilityDriver(); assert(MainActionBar:GetAlpha()==0)
hovered=true; A:RefreshBarVisibility(); assert(MainActionBar:GetAlpha()==base)
hovered=false; TEST.combat=true; A:RefreshBarVisibility(); assert(MainActionBar:GetAlpha()==base); TEST.combat=false
local button=CreateFrame('Button','ActionButton12',MainActionBar); button:Show()
local clicks=0; button:SetScript('OnClick',function() clicks=clicks+1 end)
local old=ActionButton12; ActionButton12=button
A:SkinButton(button,true,MainActionBar)
local oldSet,oldSave,oldGet=SetBinding,SaveBindings,GetBindingKey
local binding,save; SetBinding=function(key,command) binding={key,command}; return true end
SaveBindings=function(set) save=set end; GetBindingKey=function(command) if binding and command==binding[2] then return binding[1] end end
assert(B:OpenQuickBindings() and MainActionBar:GetAlpha()==base)
local f=B.quick; f.buttons[button]:Click(); assert(B.capturing=='ACTIONBUTTON12' and clicks==0)
f.scripts.OnKeyDown(f,'F8'); assert(binding[1]=='F8' and binding[2]=='ACTIONBUTTON12' and save and not B.capturing)
assert(f.buttons[button].key:GetText()=='F8')
f.buttons[button]:Click(); f.scripts.OnKeyDown(f,'ESCAPE'); assert(not B.capturing and f:IsShown())
TEST.combat=true; A.events.scripts.OnEvent(A.events,'PLAYER_REGEN_DISABLED'); assert(not f:IsShown() and not B.capturing)
TEST.combat=false; FS.db.actionBars.mouseover=false; FS.db.actionBars.fade=100; A:UpdateVisibilityDriver()
assert(MainActionBar:GetAlpha()==base); button:Click(); assert(clicks==1)
f.buttons[button]:Hide(); A.buttons[button]=nil; f.buttons[button]=nil; button:Hide()
MainActionBar.IsMouseOver=oldMouse; ActionButton12=old; SetBinding,SaveBindings,GetBindingKey=oldSet,oldSave,oldGet

-- TEST: Gear Planner text help uses client-compatible hover frames and survives reopening
ResetTest(); local FS=ForeverSuite; FS.Extensions:Normalize()
local W,H=FS.modules.Workbench,FS.HUD
W:Choose('Gear Planner'); local f=W.window
assert(f.heading:GetText()=='Gear Planner' and f.actionButtons[1]:GetText()=='Item details')
assert(f.visibleRows~=nil and f:GetHeight()>=320)
assert(f.summary.HookScript==nil and f.summary.SetScript==nil)
local hover=assert(f.summary.fsHelpFrame)
assert(hover:GetParent()==f and hover.allPoints[1]==f.summary)
H:SetHelp(f.summary,'Updated planner help')
assert(f.summary.fsHelpFrame==hover)
hover.scripts.OnEnter(hover)
assert(GameTooltip.lines[#GameTooltip.lines]=='Updated planner help')
hover.scripts.OnLeave(hover); assert(not GameTooltip:IsShown())
f.summary:Hide(); assert(not hover:IsShown())
f.summary:Show(); assert(hover:IsShown())
f.summary:SetShown(false); assert(not hover:IsShown())
f.summary:SetShown(true); assert(hover:IsShown())
f:Hide(); assert(not hover:IsShown())
W:Choose('Gear Planner'); assert(hover:IsShown() and f.summary.fsHelpFrame==hover)
local button=f.close; H:SetHelp(button,'Close the planner')
assert(button.fsHelpFrame==nil and button.fsHelp=='Close the planner')

-- TEST: Route Library recovers from a failed planner and leaves focused route input stable
ResetTest(); local FS=ForeverSuite; local E,W=FS.Extensions,FS.modules.Workbench
E:Normalize(); W:Choose('Settings')
local f,G=W.window,FS.modules.GearAdvisor
local oldRows,oldLevel=G.PlannerRows,UnitLevel; UnitLevel=function() return 11 end
local attempts=0
G.PlannerRows=function() attempts=attempts+1; error('Simulated gear source failure') end
local oldSearch,oldInput=f.search.SetText,f.input.SetText
local function changed(field,set,text)
    set(field,text); local callback=field:GetScript('OnTextChanged'); if callback then callback(field,false) end
end
f.search.SetText=function(field,text) changed(field,oldSearch,text) end
f.input.SetText=function(field,text) changed(field,oldInput,text) end
assert(not pcall(function() W:Choose('Gear Planner') end) and attempts==1)
G:QueuePlannerRefresh(W); assert(G.plannerRefresh)
W:Choose('Route Library')
Drain(); assert(not G.plannerRefresh)
assert(attempts==1 and W:Data().view=='Route Library' and f.input:IsShown())
assert(f.heading:GetText()=='Route Library' and f.actionButtons[1]:GetText()=='Save queue')
G.PlannerRows=oldRows; UnitLevel=oldLevel
E:Data().waypointQueue={{map=12,x=.2,y=.3,name='Route stop'}}
W:Refresh()
local build=W.Build; local builds=0
W.Build=function(self) builds=builds+1; return build(self) end
f.input:SetFocus()
for _,name in ipairs({'D','Du','Durotar copper'}) do
    f.input:SetText(name)
    for i=1,20 do W.ticker(W.events,.1) end
    assert(f.input:IsShown() and f.input:HasFocus() and f.input:GetText()==name)
end
assert(builds==0 and f.actionButtons[1]:IsEnabled())
f.input:ClearFocus(); f.actionButtons[1]:Click()
assert(E:Data().routes['Durotar copper'][1].name=='Route stop')
assert(builds==1 and f.input:IsShown())
f:Hide(); assert(W.events:GetScript('OnUpdate')==nil)
W.Build=build; f.search.SetText=oldSearch; f.input.SetText=oldInput

-- TEST: Buttons run once whether the client sends the press, the release or both
ResetTest(); local FS=ForeverSuite; local H=FS.HUD; local host=CreateFrame('Frame',nil,UIParent); local count=0
local b=H:Button(host,'Test',0,0,100,function() count=count+1 end)
local click=b:GetScript('OnClick')
click(b,'LeftButton',true); click(b,'LeftButton',false); assert(count==1)   -- both edges: one action
click(b,'LeftButton',true); assert(count==2)                                -- press only (release lost)
click(b,'LeftButton',false); assert(count==2)                               -- its late release is ignored
b:Click(); assert(count==3)                                                 -- programmatic click
local W=FS.Widgets; local plain=0
local wb=W:Button(host,'Plain',80,function() plain=plain+1 end); local wc=wb:GetScript('OnClick')
wc(wb,'LeftButton',true); wc(wb,'LeftButton',false); assert(plain==1)

-- TEST: A client that does not say which edge a click is still runs the action once
ResetTest(); local FS=ForeverSuite; local host=CreateFrame('Frame',nil,UIParent); local count=0
local b=FS.HUD:Button(host,'Edge',0,0,100,function() count=count+1 end); local click=b:GetScript('OnClick')
local oldDown=IsMouseButtonDown
IsMouseButtonDown=function() return true end;  click(b,'LeftButton'); assert(count==1)   -- press, no edge given
IsMouseButtonDown=function() return false end; click(b,'LeftButton'); assert(count==1)   -- its release is ignored
click(b,'LeftButton'); assert(count==2)                                                    -- a release alone still counts
IsMouseButtonDown=oldDown

-- TEST: Beginner settings rows and re-bound HUD buttons run once on press+release and reset state on hide
ResetTest(); local FS=ForeverSuite; local B=FS.Beginner
local hits=0
local f=B:Window('moduleWindow','ForeverSuiteModuleSettings','Test'); f.owner='Bags'
B:Present(f,{{text='Toggle',run=function() hits=hits+1 end}},'Sub')
local row=f.rows[1]; local click=row:GetScript('OnClick')
click(row,'LeftButton',true); click(row,'LeftButton',false); assert(hits==1)
click(row,'LeftButton',true); row:Hide(); row:Show()
click(row,'LeftButton',false); assert(hits==3)
local oldDown=IsMouseButtonDown; IsMouseButtonDown=function() return true end
click(); assert(hits==4) -- programmatic call without control arg does not poison pressed state
IsMouseButtonDown=function() return false end
click(row,'LeftButton',false); assert(hits==5)
IsMouseButtonDown=oldDown; f:Hide()

-- TEST: Audit hardening preserves read-only DB, nil-holed SettingAction returns, escape rejection and combat safety
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Profiles
local a,b=FS:SettingAction(function() return nil,'kept-error' end)
assert(a==nil and b=='kept-error')
local badCode=FS.Extensions:Encode({format=1,preset={name='Bad|Ticon|t',description='',author='',version=''},settings=P:Snapshot()})
assert(not P:PreviewCommunityImport(badCode))
local preserved=ForeverSuiteDB; FS.databaseReadOnly=true
FS:ResetDatabase(); assert(ForeverSuiteDB==preserved)
FS.databaseReadOnly=nil
local raidFrame=FS.modules.UnitFrames.frames.raid1
assert(raidFrame and raidFrame.powerValue and not raidFrame.powerValue:IsShown())
local Bind=FS.modules.Bindings; local propCalls=0
local fakeQuick=CreateFrame('Frame',nil,UIParent)
fakeQuick.SetPropagateKeyboardInput=function(_,v) if v then propCalls=propCalls+1 end end
local oldQuick=Bind.quick; Bind.quick=fakeQuick; TEST.combat=true
Bind:StopCapture(); assert(propCalls==0)
TEST.combat=false; Bind:Event('PLAYER_REGEN_ENABLED'); assert(propCalls==1)
Bind.quick=oldQuick; fakeQuick:Hide()

-- TEST: Rested indicator uses a theme-styled icon and party frames show tank, healer and DPS role icons
ResetTest(); local FS=ForeverSuite; local U=FS.modules.UnitFrames
local oldResting,oldRole,oldPlayer=IsResting,UnitGroupRolesAssigned,TEST.units.player
TEST.units.player={name='Hero',player=true,class='WARRIOR',health=100,maxHealth=100,power=50,maxPower=100}
TEST.units.party1={name='Tanky',player=true,class='PALADIN',health=100,maxHealth=100,power=50,maxPower=100}
TEST.units.party2={name='Healy',player=true,class='PRIEST',health=100,maxHealth=100,power=50,maxPower=100}
TEST.units.party3={name='Dpsy',player=true,class='MAGE',health=100,maxHealth=100,power=50,maxPower=100}
TEST.units.party4={name='Unset',player=true,class='ROGUE',health=100,maxHealth=100,power=50,maxPower=100}
U:SettingsChanged()
if U.groups and U.groups.party then U.groups.party:Show() end
for i=1,4 do U.frames['party'..i]:Show() end
IsResting=function() return true end; U:RefreshUnit('player')
local pf=U.frames.player; assert(pf.rested and pf.rested.icon and pf.rested:IsShown() and pf.rested.icon.texture=='Interface\\AddOns\\ForeverSuite\\Assets\\ZZZicon.png')
IsResting=function() return false end; U:RefreshUnit('player'); assert(not pf.rested:IsShown())
local roles={party1='TANK',party2='HEALER',party3='DAMAGER',party4='NONE'}
UnitGroupRolesAssigned=function(u) return roles[u] or 'NONE' end
U.events.scripts.OnEvent(U.events,'PLAYER_ROLES_ASSIGNED')
assert(U.frames.party1.roleIcon:IsShown() and U.frames.party2.roleIcon:IsShown() and U.frames.party3.roleIcon:IsShown() and not U.frames.party4.roleIcon:IsShown())
assert(U.frames.party1.name.point[4]==38 and U.frames.party3.name.point[4]==38 and U.frames.party4.name.point[4]==22)
roles.party1='NONE'; U.events.scripts.OnEvent(U.events,'PLAYER_ROLES_ASSIGNED')
assert(not U.frames.party1.roleIcon:IsShown() and U.frames.party1.name.point[4]==22)
IsResting,UnitGroupRolesAssigned,TEST.units.player=oldResting,oldRole,oldPlayer
TEST.units.party1,TEST.units.party2,TEST.units.party3,TEST.units.party4=nil,nil,nil,nil

-- TEST: Guild bank Deposit materials uses the same button, skips bound/reagents/totems and checks tab permissions
ResetTest(); local FS=ForeverSuite; local B=FS.modules.Bags; local K=FS.modules.Bank
local oldGuildFrame,oldTab,oldTabInfo,oldUse,oldMerchant,oldGetInfo=GuildBankFrame,GetCurrentGuildBankTab,GetGuildBankTabInfo,C_Container.UseContainerItem,MerchantFrame,C_Item.GetItemInfo
MerchantFrame:Hide(); GuildBankFrame=CreateFrame('Frame',nil,UIParent); GuildBankFrame:Show()
local used={}; C_Container.UseContainerItem=function(bag,slot) used[#used+1]=bag..':'..slot end
local items={
    [9101]={name='Copper Ore',classID=7,quality=1,price=10},
    [9102]={name='Bound Ore',classID=7,quality=1,price=10},
    [9103]={name='Ankh',classID=5,quality=1,price=10},
    [9104]={name='Earth Totem',classID=7,quality=1,price=10},
    [9105]={name='Quest Dust',classID=7,quality=1,price=10},
}
for id,d in pairs(items) do TEST.data[id]=d end
C_Item.GetItemInfo=function(ref)
    local id=tonumber(ref) or tonumber(tostring(ref):match('item:(%d+)'))
    local d=items[id]
    if d then return d.name,'item:'..id,d.quality,1,1,'Type','Sub',20,'',134400,d.price,d.classID,0 end
    return oldGetInfo(ref)
end
AddItem(1,9101,10); AddItem(2,9102,5); AddItem(3,9103,2); AddItem(4,9104,1); AddItem(5,9105,1)
TEST.bags[0][2].isBound=true; TEST.bags[0][5].quest=true
K:Event('GUILDBANKFRAME_OPENED')
assert(K.guildOpen and B.window and B.window:IsShown() and B.window.depositMaterials:IsShown())
GetCurrentGuildBankTab=function() return 1 end
GetGuildBankTabInfo=function() return 'Tab',0,true,false end
local moved,msg=B:DepositMaterials(); assert(moved==0 and msg:find('cannot deposit',1,true) and #used==0)
GetGuildBankTabInfo=function() return 'Tab',0,true,true end
moved,msg=B:DepositMaterials(); assert(moved==1 and #used==1 and used[1]=='0:1' and msg:find('guild bank',1,true))
K:Event('GUILDBANKFRAME_CLOSED'); assert(not K.guildOpen and not B.window:IsShown())
GuildBankFrame,GetCurrentGuildBankTab,GetGuildBankTabInfo,C_Container.UseContainerItem,MerchantFrame,C_Item.GetItemInfo=oldGuildFrame,oldTab,oldTabInfo,oldUse,oldMerchant,oldGetInfo

-- TEST: Compact auction price cache stores single signed numbers and serves LootFeed, Professions and Tooltips
ResetTest(); local FS=ForeverSuite; local A=FS.modules.AuctionHouse; local P=FS.modules.Professions; local F=FS.modules.LootFeed
A:StoreScan({[701]=120,[702]=-550},12345)
assert(type(A:Prices()[701])=='number' and A:Prices()[701]==120)
assert(type(A:Prices()[702])=='number' and A:Prices()[702]==-550)
assert(A:ScanTime()==12345 and A.PriceOf(A:Prices()[701])==120 and A.KindOf(A:Prices()[701])=='per item')
assert(A.PriceOf(A:Prices()[702])==550 and A.KindOf(A:Prices()[702])=='lowest listing')
assert(P:UnitPrice(A:Prices(),701)==120 and P:UnitPrice(A:Prices(),702)==nil)
FS.db.lootFeed.prices='ForeverSuite AH'
local val,src=F:ItemValue({id=701,link='item:701'}); assert(val==120 and src=='AH')
local val2=F:ItemValue({id=702,link='item:702'}); assert(val2==nil)

-- TEST: Compact raid frames apply compact style, hide power text and display tank, healer and DPS role icons
ResetTest(); local FS=ForeverSuite; local U=FS.modules.UnitFrames
local oldRole=UnitGroupRolesAssigned
U.groups.raid:Show()
for i=1,4 do
    local u='raid'..i
    TEST.units[u]={name='Raider'..i,class='PRIEST',health=80,maxHealth=100,power=50,maxPower=100}
    U.frames[u]:Show()
end
local roles={raid1='TANK',raid2='HEALER',raid3='DAMAGER',raid4='NONE'}
UnitGroupRolesAssigned=function(u) return roles[u] or 'NONE' end
U.events.scripts.OnEvent(U.events,'PLAYER_ROLES_ASSIGNED')
assert(U.frames.raid1.compact and U.frames.raid1.raid)
assert(U.frames.raid1.percent:IsShown() and U.frames.raid1.percent.text=='80')
assert(U.frames.raid1.value:IsShown() and not U.frames.raid1.powerValue:IsShown())
assert(U.frames.raid1.roleIcon:IsShown() and U.frames.raid2.roleIcon:IsShown() and U.frames.raid3.roleIcon:IsShown() and not U.frames.raid4.roleIcon:IsShown())
assert(U.frames.raid1.name.point[4]==17 and U.frames.raid3.name.point[4]==17 and U.frames.raid4.name.point[4]==4)
roles.raid1='NONE'; U.events.scripts.OnEvent(U.events,'PLAYER_ROLES_ASSIGNED')
assert(not U.frames.raid1.roleIcon:IsShown() and U.frames.raid1.name.point[4]==4)
UnitGroupRolesAssigned=oldRole
for i=1,4 do TEST.units['raid'..i]=nil; U.frames['raid'..i]:Hide() end
U.groups.raid:Hide()

-- TEST: Bags storage layouts Vault, Field Kit, Quartermaster, Ledger and Satchels render cleanly without retired bank copy
ResetTest(); local FS=ForeverSuite; local B=FS.modules.Bags
local oldGetInfo=C_Item.GetItemInfo
local bagItems={
    [9201]={name='Iron Sword',classID=2,quality=2,price=50},
    [9202]={name='Healing Potion',classID=0,quality=1,price=10},
    [9203]={name='Silk Cloth',classID=7,quality=1,price=15},
}
for id,d in pairs(bagItems) do TEST.data[id]=d end
C_Item.GetItemInfo=function(ref)
    local id=tonumber(ref) or tonumber(tostring(ref):match('item:(%d+)'))
    local d=bagItems[id]
    if d then return d.name,'item:'..id,d.quality,1,1,'Type','Sub',20,'',134400,d.price,d.classID,0 end
    return oldGetInfo(ref)
end
AddItem(1,9201,1); AddItem(2,9202,5); AddItem(3,9203,10)
assert(not B.storageDescriptions.Quartermaster:lower():find('bank',1,true))
assert(not B.storageDescriptions.Satchels:lower():find('bank',1,true))
B:ShowWindow()
local preview=B:CreateStoragePreview(UIParent)
for _,name in ipairs({'Vault','Field Kit','Quartermaster','Ledger','Satchels'}) do
    assert(B:SetStorageLayout(name,'bags'))
    assert(B:StorageLayout()==name)
    if name=='Field Kit' then assert(B:StorageWidth()<=560)
    elseif name=='Quartermaster' then assert(B:StorageWidth()<=620)
    else assert(B:StorageWidth()==(FS.db.bags.width or 820)) end
    B:PreviewStorage(preview,name)
    for _,lbl in ipairs(preview.labels) do
        if lbl:IsShown() then assert(not (lbl.text or ''):lower():find('bank',1,true)) end
    end
end
B:SetStorageLayout('Satchels','bags')
B.satchelCollapsed=B.satchelCollapsed or {}
B.satchelCollapsed[0]=true; B:Refresh()
B.satchelCollapsed[0]=nil; B:Refresh()
preview:Hide(); B.window:Hide()
C_Item.GetItemInfo=oldGetInfo

-- TEST: Performance pass reuses nav vectors, caches unchanged quest pin locations, skips hidden bag refresh and keeps NavigateAction side-effect free
ResetTest(); local FS=ForeverSuite; local M=FS.modules.Map; local Q=FS.modules.Quests; local B=FS.modules.Bags; local E=FS.Extensions
local oldCreateVec,oldCMap,oldPos,oldCQuestLog,oldTime=CreateVector2D,C_Map,M.Position,C_QuestLog,GetTime
local created=0
CreateVector2D=function(x,y)
    created=created+1
    return {x=x,y=y,SetXY=function(self,nx,ny) self.x,self.y=nx,ny end,GetXY=function(self) return self.x,self.y end}
end
C_Map={GetWorldPosFromMapPos=function(map,vec) return 1,{GetXY=function() return vec.y*1000,vec.x*1000 end} end}
M.Position=function() return 1411,0.5,0.5 end
M.posVec,M.targetVec=nil,nil
local e1,n1=M:NavigationVector({map=1411,x=0.6,y=0.5})
local e2,n2=M:NavigationVector({map=1411,x=0.7,y=0.5})
assert(e1 and e2 and created==2 and M.posVec and M.targetVec)
M.posVec,M.targetVec=nil,nil
local now=100; GetTime=function() return now end
Q.byID={[5001]={id=5001,title='Wolf Hunt',complete=false,details={{kind='monster'}},objectives={'0/5 Wolves'}}}
Q.rows={Q.byID[5001]}
C_QuestLog={GetQuestsOnMap=function() return {{questID=5001,x=0.4,y=0.6}} end}
Q.pinLocations=nil
local loc1=Q:CachedPinLocations('world',1411)
now=105
local loc2=Q:CachedPinLocations('world',1411)
assert(loc1==loc2)
Q.byID[5001]={id=5001,title='Wolf Hunt',complete=true,details={{kind='monster'}},objectives={'5/5 Wolves'}}
now=110
local loc3=Q:CachedPinLocations('world',1411)
assert(loc3~=loc1)
local refreshCalls=0
local oldRefresh=B.Refresh
B.Refresh=function(self,...) refreshCalls=refreshCalls+1; return oldRefresh(self,...) end
if B.window then B.window:Hide() end
B.events.scripts.OnEvent(B.events,'BAG_UPDATE_DELAYED')
assert(refreshCalls==0)
B.Refresh=oldRefresh
E.undo={}
local a,b,c=FS:NavigateAction(function() return 'ok',nil,42 end)
assert(a=='ok' and b==nil and c==42 and #E.undo==0)
CreateVector2D,C_Map,M.Position,C_QuestLog,GetTime=oldCreateVec,oldCMap,oldPos,oldCQuestLog,oldTime

-- TEST: Reputation Tracker displays live standings, filters, records snapshots and switches to alt snapshots
ResetTest(); local FS=ForeverSuite; local W=FS.Extensions.workbench; local E=FS.Extensions
local oldCReputation,oldNumFactions,oldFactionInfo,oldWatched=C_Reputation,GetNumFactions,GetFactionInfo,GetWatchedFactionInfo
local factions={
    {name='Classic',isHeader=true},
    {name='Stormwind',standingID=8,barMin=42000,barMax=42000,barValue=42000,isWatched=false,factionID=72},
    {name='Argent Dawn',standingID=6,barMin=9000,barMax=21000,barValue=15000,isWatched=true,factionID=529},
}
C_Reputation=nil
GetNumFactions=function() return #factions end
GetFactionInfo=function(i)
    local f=factions[i]
    return f.name,'',f.standingID,f.barMin or 0,f.barMax or 0,f.barValue or 0,false,false,f.isHeader,false,false,f.isWatched,false,f.factionID
end
GetWatchedFactionInfo=function() return 'Argent Dawn',6,9000,21000,15000,529 end
W.repFilter='All'; W.repChar=nil; W:Choose('Reputation Tracker')
assert(#W.rows==2 and W.rows[1].text:find('Argent Dawn',1,true) and W.rows[1].text:find('[Watched]',1,true))
W:Perform(2); W:Refresh(); assert(W.repFilter=='Watched' and #W.rows==1 and W.rows[1].text:find('Argent Dawn',1,true))
W:Perform(2); W:Refresh(); assert(W.repFilter=='Exalted' and #W.rows==1 and W.rows[1].text:find('Stormwind',1,true))
W:Perform(2); W:Refresh(); assert(W.repFilter=='In progress' and #W.rows==1 and W.rows[1].text:find('Argent Dawn',1,true))
W:Perform(2); W:Refresh(); assert(W.repFilter=='All' and #W.rows==2)
W:Perform(1); W:Refresh()
local key=E:CharacterKey()
assert(FS.Hub:Characters()[key] and FS.Hub:Characters()[key].reputations and #FS.Hub:Characters()[key].reputations.items==2)
FS.Hub:Characters()['Alt-Realm']={name='Alt',realm='Realm',reputations={time=100,items={{id=509,name='Cenarion Circle',standing=7,value=12000,max=21000,watched=false}}}}
W:Perform(3); W:Refresh()
assert(W.repChar~=nil)
local foundAlt=false
for _=1,3 do
    if W.repChar=='Alt-Realm' then foundAlt=true; break end
    W:Perform(3); W:Refresh()
end
assert(foundAlt and #W.rows==1 and W.rows[1].text:find('Cenarion Circle',1,true))
FS.Hub:Characters()['Alt-Realm']=nil; W.repChar=nil; W.repFilter='All'; W.window:Hide()
C_Reputation,GetNumFactions,GetFactionInfo,GetWatchedFactionInfo=oldCReputation,oldNumFactions,oldFactionInfo,oldWatched

-- TEST: Legacy Challenges tracker filters achievements, formats criteria progress, opens details and records DataHub summaries
ResetTest(); local FS=ForeverSuite; local W=FS.Extensions.workbench; local E=FS.Extensions
local oldCatList,oldCatInfo,oldCatNum,oldAchInfo,oldNumCrit,oldCritInfo=GetCategoryList,GetCategoryInfo,GetCategoryNumAchievements,GetAchievementInfo,GetAchievementNumCriteria,GetAchievementCriteriaInfo
GetCategoryList=function() return {10,20} end
GetCategoryInfo=function(id) return id==10 and 'Legacy Challenges' or 'Exploration',-1,0 end
GetCategoryNumAchievements=function(id) return id==10 and 2 or 1 end
GetAchievementInfo=function(cat,idx)
    if cat==10 and idx==1 then return 101,'Iron Challenge',25,false,nil,nil,nil,'Reach level 60 without dying.',0,0,'',false,false end
    if cat==10 and idx==2 then return 102,'Dungeon Master',10,true,12,20,26,'Clear classic dungeons.',0,0,'',false,false end
    return 201,'Explore Elwynn',10,true,12,19,26,'Discover Elwynn Forest.',0,0,'',false,false
end
GetAchievementNumCriteria=function(id) return id==101 and 2 or 0 end
GetAchievementCriteriaInfo=function(id,i) return 'Step '..i,0,i==1,i==1 and 1 or 0,1,'',0,0,'',0 end
W.achFilter='All'; W:Choose('Legacy Challenges')
assert(#W.rows==3)
assert(W.rows[1].text:find('Iron Challenge',1,true) and W.rows[1].text:find('[1/2]',1,true))
W:Perform(2); W:Refresh(); assert(W.achFilter=='Legacy' and #W.rows==2)
W:Perform(2); W:Refresh(); assert(W.achFilter=='In progress' and #W.rows==1 and W.rows[1].item.id==101)
W.selected=W.rows[1]; W:Perform(3)
assert(E.dialog and E.dialog:IsShown() and E.dialog.edit:GetText():find('1 / 2 criteria complete',1,true))
E.dialog:Hide()
W:Perform(2); W:Refresh(); assert(W.achFilter=='Completed' and #W.rows==2)
local criteriaCalls=0
GetAchievementNumCriteria=function() criteriaCalls=criteriaCalls+1; return 0 end
local summary=E:ObservedAchievements(true)
assert(summary.total==3 and summary.completed==2 and summary.points==20 and not summary.items and criteriaCalls==0)
W:Perform(1); W:Refresh()
local key=E:CharacterKey()
assert(FS.Hub:Characters()[key] and FS.Hub:Characters()[key].achievements and FS.Hub:Characters()[key].achievements.completed==2 and FS.Hub:Characters()[key].achievements.points==20)
W.achFilter='All'; W.window:Hide()
GetCategoryList,GetCategoryInfo,GetCategoryNumAchievements,GetAchievementInfo,GetAchievementNumCriteria,GetAchievementCriteriaInfo=oldCatList,oldCatInfo,oldCatNum,oldAchInfo,oldNumCrit,oldCritInfo

-- TEST: Localisation foundation registers locales with enUS fallback, formats Tr and detects GetLocale
ResetTest(); local FS=ForeverSuite
local oldGetLocale=GetLocale
FS:RegisterLocale('deDE',{CC_SETUP='Einrichtung',TEXT_BACK='Zurueck',CC_SEARCH_MATCH='Treffer: %d'})
FS.db.language='deDE'; FS:SelectLocale()
assert(FS:Tr('CC_SETUP')=='Einrichtung')
assert(FS:Tr('CC_CREDITS')=='Credits')
assert(FS:Tr('CC_SEARCH_MATCH',7)=='Treffer: 7')
assert(FS.Text.back=='Zurueck')
GetLocale=function() return 'deDE' end
FS.db.language='frFR'; FS:SelectLocale()
assert(FS.L==FS.locales.deDE)
GetLocale=function() return 'enUS' end
FS.locales.deDE=nil; FS.db.language='enUS'; FS:SelectLocale()
assert(FS:Tr('CC_SETUP')=='Setup' and FS.Text.back=='Back to Control Center')
GetLocale=oldGetLocale

-- TEST: Profiles exports UI layout and settings inline with visual layout preview, placeholder input and no double titles
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Profiles; local E=FS.Extensions; local I=FS.Installer
FS:ShowWorkspacePage('profiles')
local bar=P.bar
assert(bar and bar:IsShown() and not bar.heading:IsShown() and bar.export and bar.import and bar.library)
assert(bar.nameHint and bar.nameHint:IsShown() and bar.nameHint:GetText()=='Type profile name')
FS:ShowWorkspacePage('settings')
assert(FS.window.settingsHeading:IsShown() and FS.window.settingsHeading:GetText()=='General Settings' and not FS.window.general:IsShown())
FS:ShowWorkspacePage('profiles')
FS.db.layout.frames['Unit:player']={x=125,y=345,scale=1.1}
FS.db.gear.warn=false
FS.db.legacyRetired={stale=true}
bar.name:SetText('My Raid UI')
bar.export:Click()
local panel=P.panel
assert(panel and panel:IsShown() and panel.mode=='export' and FS.window:IsShown() and not (E.form and E.form:IsShown()) and not (E.dialog and E.dialog:IsShown()))
assert(panel.controls:GetFrameLevel()>panel.edit:GetFrameLevel() and panel.preview:GetFrameLevel()>panel.edit:GetFrameLevel())
local exported=panel.edit:GetText()
FS.db.legacyRetired=nil
assert(type(exported)=='string' and exported:sub(1,4)=='FS1:')
local previewSettings,previewPreset=assert(P:PreviewCommunityImport('\n  '..exported..' \r\n'))
assert(previewPreset.name=='My Raid UI' and previewSettings.layout.frames['Unit:player'].x==125 and previewSettings.legacyRetired==nil)
panel.close:Click()
assert(not panel:IsShown() and FS.window:IsShown() and FS.window.workspacePage=='profiles')
-- Change layout & setting, then import inline right inside Profiles with visual layout preview and Select all
FS.db.layout.frames['Unit:player']={x=0,y=224,scale=1}
FS.db.gear.warn=true
bar.import:Click()
assert(panel:IsShown() and panel.mode=='import' and FS.window:IsShown())
panel.edit:SetText('  '..exported..'\n')
panel.preview:Click()
assert(panel.candidate and #panel.candidate.sections>=2 and panel.selectAll:IsShown())
assert(panel.layoutPreview and panel.layoutPreview:IsShown() and panel.layoutPreview.parts['Unit:player'].frame:IsShown())
-- Unchanged phantom OnTextChanged must not clear the previewed candidate
panel.edit:GetScript('OnTextChanged')()
assert(panel.candidate~=nil)
assert(not panel.apply:IsEnabled())
panel.selectAll:Click()
assert(panel.apply:IsEnabled() and panel.selectAll:GetText()=='Clear all')
panel.apply:Click()
assert(not panel:IsShown() and FS.db.profiles.current=='My Raid UI' and FS.db.gear.warn==false and FS.db.layout.frames['Unit:player'].x==125 and FS.db.layout.frames['Unit:player'].y==345)
assert(FS.window:IsShown() and FS.window.workspacePage=='profiles')
-- Verify the same exported string also works in Setup -> Import community preset with visual layout preview
FS.db.layout.frames['Unit:player']={x=0,y=224,scale=1}
FS.db.gear.warn=true
I:Show(); I.step=6; I:Refresh()
I.window.importPreset:Click()
assert(E.dialog and E.dialog:IsShown())
E.dialog.edit:SetText(exported)
E.dialog.preview:Click()
assert(E.dialog.layoutPreview and E.dialog.layoutPreview:IsShown())
E.dialog.selectAll:Click()
E.dialog.apply:Click()
assert(FS.db.gear.warn==false and FS.db.layout.frames['Unit:player'].x==125 and FS.db.layout.frames['Unit:player'].y==345 and I.window:IsShown() and I.step==6)
I.window:Hide()
-- Verify Profiles module settings panel also exposes Export, Import and placeholder input
FS:ConfigureModule('Profiles')
assert(P.settings and P.settings:IsShown() and P.settings.export and P.settings.import and P.settings.nameHint)
P.settings:Hide()

-- TEST: Online presets prepare searchable Discord posts and only import reviewed HUD sections
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Profiles; local E=FS.Extensions
FS:ShowWorkspacePage('profiles')
local bar=P.bar
bar.name:SetText('Private profile')
bar.browse:Click()
local p=P.panel
assert(p.mode=='import' and p.share:IsShown() and p.address:IsShown() and p.selectAddress:IsShown())
assert(p.address:GetText()==P.presetDirectory and p.url=='https://discord.com/channels/1571494973394649169/1585879031465910394')
assert(p.selectInvite:IsShown() and p.selectInvite.point[2]>=p.selectAddress.point[2]+p.selectAddress:GetWidth())
p.selectInvite:Click(); assert(p.address:GetText()=='https://discord.gg/wmBcax2bvJ')
p.selectAddress:Click(); assert(p.address:GetText()==P.presetDirectory)
assert(p.title:GetText():find('Discord',1,true) and p.status:GetText():find('ForeverSuitePreset',1,true))
assert(p.publicName:GetText()=='' and not P:PreparePublicPreset('Bad|name','1'))
assert(not P:PreparePublicPreset('Good','') and not P:PreparePublicPreset('Good','1&body=hidden'))
assert(not P:PreparePublicPreset('@everyone','1') and not P:PreparePublicPreset('Bad`name','1'))
FS.db.layout.frames['Unit:player']={x=120,y=320,scale=1.1,note='Private note'}
FS.db.layout.frames['Private tool']={x=45,y=60,scale=1}
FS.db.extras.guildNotes={friend='Private contact'}
FS.db.appearance.theme='Legacy'
p.publicName:SetText('Raid & Heal #2'); p.publicVersion:SetText('1.2-beta')
p.share:Click()
assert(p.mode=='export' and not p.share:IsShown() and not p.apply:IsShown())
assert(p.url==P.presetDirectory and p.status:GetText()==FS:Tr('PRESET_POST_HELP'))
p.selectInvite:Click(); assert(p.address:GetText()==P.presetInvite)
p.selectAddress:Click(); assert(p.address:GetText()==p.url)
p.preview:Click()
local post=p.edit:GetText()
local code=assert(post:match('^ForeverSuitePreset `Raid & Heal #2 v1%.2%-beta`\n```text\n(FS1:.-)\n```$'))
assert(not code:find('Private',1,true) and not code:find('guildNotes',1,true))
local settings,meta=P:PreviewCommunityImport(code)
assert(meta.version=='1.2-beta' and meta.name=='Raid & Heal #2' and settings.layout.frames['Unit:player'].x==120)
assert(not settings.extras and not settings.vendor and not settings.profiles)
local nextVersion=assert(P:PreparePublicPreset(meta.name,'1.3'))
FS.db.layout.frames['Unit:player'].x=5
FS.db.layout.frames['Private tool'].x=80
FS.db.appearance.theme='Celestial Titan'
bar.browse:Click()
p.edit:SetText((post:gsub('Raid','Fake',1))); p.preview:Click()
assert(not p.candidate and not p.apply:IsEnabled() and p.status:GetText()==FS:Tr('PRESET_TITLE_MISMATCH'))
p.edit:SetText(post..'\n'..post); p.preview:Click()
assert(not p.candidate and not p.apply:IsEnabled())
p.edit:SetText('```text\n'..code..'\n```'); p.preview:Click()
assert(p.candidate and p.pastedCode==code)
p.edit:SetText('ForeverSuitePreset Raid & Heal #2 v1.2-beta\n'..code); p.preview:Click()
assert(p.candidate and p.pastedCode==code)
p.edit:SetText(code); p.preview:Click()
assert(p.candidate and #p.candidate.sections==2 and p.status:GetText():find('v1.2-beta',1,true))
assert(p.layoutPreview:IsShown() and not p.apply:IsEnabled() and not next(p.candidate.selected))
p.edit:SetText(code..'X'); p.edit:GetScript('OnTextChanged')()
assert(not p.candidate and not p.apply:IsEnabled())
p.edit:SetText('  '..post:gsub('\n','\r\n')..'\n'); p.preview:Click()
assert(p.pastedCode==code and p.lastText==p.edit:GetText())
assert(p.candidate.sections[2].key=='layout')
p.reviewButtons[3]:Click(); p.reviewButtons[2]:Click()
assert(p.candidate.selected.layout and not p.candidate.selected.appearance)
FS.db.layout.frames['Private tool'].x=92
FS.db.layout.previousNative={name='Local backup'}
p.apply:Click()
assert(FS.db.profiles.current==meta.name and FS.db.appearance.theme=='Celestial Titan')
assert(FS.db.layout.frames['Unit:player'].x==120 and FS.db.layout.frames['Private tool'].x==92)
assert(FS.db.layout.previousNative.name=='Local backup')
assert(#FS.db.profiles.backups>0 and #P:CommunityPresetNames()==1)
assert(P:CommunityPresetNames()[1].preset.code==code)
assert(P:SaveCommunityPreset(nextVersion) and #P:CommunityPresetNames()==2)
bar.import:Click()
assert(not p.address:IsShown() and not p.share:IsShown() and not p.selectInvite:IsShown() and not p.url)
p.close:Click()

-- TEST: Public HUD codes move the first meter and preserve additional windows and old preset imports
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Profiles
local f=FS.db.layout.frames
f['DamageMeter:1']={x=630,y=126,scale=.75}; f['DamageMeter:2']={x=0,y=400,scale=1}
f.Chat={x=-596,y=120,scale=.875}; f.MainMenu={x=555,y=26,scale=.75}; f.BagsBar={x=190,y=26,scale=.75}
local code=assert(P:PreparePublicPreset('Docked','1.1'))
local data=assert(P:PreviewCommunityImport(code)); local imported=data.layout.frames
assert(imported['DamageMeter:1'].x==630 and not imported['DamageMeter:2'])
assert(imported.Chat.x<0 and imported.MainMenu.x>0 and imported.BagsBar.x<imported.MainMenu.x)
local preview=FS.LayoutPresets:CreatePreview(UIParent); preview:Show()
assert(FS.LayoutPresets:PreviewSettings(preview,data))
local parts=preview.parts
assert(parts.DamageMeterSessionWindow1.frame.point[4]>parts.ChatFrame1.frame.point[4])
assert(parts.DamageMeterSessionWindow1.frame.point[5]>parts.MainMenu.frame.point[5])
imported['DamageMeter:1']=nil
local merged=P:MergePublicLayout(data.layout,FS.db.layout)
assert(merged.frames['DamageMeter:1'].y==126 and merged.frames['DamageMeter:2'].y==400)

-- TEST: Online presets keep long Discord attachments intact and searchable
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Profiles
FS:ShowWorkspacePage('profiles'); P.bar.browse:Click()
local p=P.panel
for id in ('Unit:player Unit:target Unit:targettarget Unit:focus Unit:pet UnitGroup:party UnitGroup:raid MainActionBar MainMenuBar MultiBarBottomLeft MultiBarBottomRight MultiBarLeft MultiBarRight StanceBar PetActionBar BagsBar Minimap MainMenu Chat Clock ExperienceBar AddonButtons QuestTracker BuffReminder SwingTimer Waypoint LootFeed GearButton'):gmatch('%S+') do
    FS.db.layout.frames[id]={x=-123.456789012345,y=654.321098765432,scale=1.23456789012345}
end
p.publicName:SetText('Large raid HUD'); p.publicVersion:SetText('2.0'); p.share:Click()
local post=p.edit:GetText()
assert(#post>2000 and p.status:GetText()==FS:Tr('PRESET_FILE_HELP'))
assert(p.status:GetText():find('ForeverSuitePreset',1,true) and p.status:GetText():find('.txt',1,true))
FS.db.layout.frames.Chat=nil
P.bar.browse:Click(); p.edit:SetText(post); p.preview:Click()
assert(p.candidate and p.candidate.incoming.layout.frames.Chat.scale==1.23456789012345)
p.close:Click()

-- TEST: Online import fails closed on non-public, malformed or extended presets
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Profiles; local E=FS.Extensions
local code=assert(P:PreparePublicPreset('Raid','1.0'))
local full=assert(P:ExportCommunity('Full','','','1.0'))
assert(not P:ReviewAnyImport(full,true) and not P:ReviewAnyImport(P:Export(),true))
local data=E:Decode(code)
data.settings.vendor={autoRepair=true}
local extended=E:Encode(data)
assert(not P:ReviewAnyImport(extended,true) and not P:ReviewAnyImport(extended) and not P:PreviewImport(extended))
data.settings.vendor=nil
data.hidden='unexpected'
assert(not P:ReviewAnyImport(E:Encode(data),true))
data.hidden=nil
data.settings.layout.frames.Chat={x=0,y=20,scale=5}
assert(not P:ReviewAnyImport(E:Encode(data),true))
data.settings.layout.frames.Chat=nil
data.preset.version={}
assert(not P:ReviewAnyImport(E:Encode(data),true))
data.preset.version=''
assert(not P:ReviewAnyImport(E:Encode(data),true))
TEST.combat=true; assert(not P:PreparePublicPreset('Locked','2.0')); TEST.combat=false

-- TEST: Talent Advisor automatically applies Icy Veins build stat priorities to Gear Advisor without overwriting Custom scales
ResetTest(); local FS=ForeverSuite; local A=FS.modules.TalentAdvisor; local G=FS.modules.GearAdvisor
local oldClass=UnitClass
UnitClass=function() return 'Warrior','WARRIOR' end
A.catalog=nil; A.draft=nil; A.gearWeights=nil; A.gearPlan=nil
local c=assert(A:Catalog())
assert(c.version:match('^%d+%-%x+$') and c.checked>='2026-12-25')
local protection={}
for _,b in ipairs(c.builds) do
    if b.name:match('^Protection ') then protection[b.goal]=c.nodes[b.order[51]].name end
end
assert(protection.Leveling=='Piercing Howl' and protection.Raids=='Improved Heroic Strike')
local arms
for _,b in ipairs(c.builds) do if b.name=='Arms PvE' then arms=b; break end end
assert(arms and type(arms.priority)=='table' and #arms.priority>=4)
G:Data().preset='Auto'; G:Data().talentBuild=false
assert(A:Select(arms.id))
assert(G:Data().talentBuild==true)
local weights,label=G:Weights()
assert(label:find('Arms PvE',1,true) and label:find('Icy Veins',1,true))
assert(weights.Dps>weights.HitRating and weights.HitRating>weights.ExpertiseRating and weights.ExpertiseRating>weights.CritRating and weights.CritRating>weights.Strength)
G:Data().view='Class guide'; G:Build()
assert(G.rows[1].text:find('Arms PvE',1,true) and G.rows[2].text:find('Icy Veins stat priority',1,true))
-- Custom scale stays protected when selecting another build
G:Data().preset='Custom'; G:Data().weights={Strength=99}
assert(A:Select(c.builds[1].id))
local customWeights=G:Weights()
assert(G:Data().preset=='Custom' and customWeights.Strength==99)
UnitClass=oldClass; A.catalog=nil; A.gearWeights=nil

-- TEST: Training a gathering profession prompts to load a gathering route and displays gathering nodes on the World Map
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Professions; local M=FS.modules.Map; local E=FS.Extensions
local oldObs,oldMap,oldPos,oldFaction=E.ObservedProfessions,WorldMapFrame,M.Position,UnitFactionGroup
local profs={}
E.ObservedProfessions=function() return profs end
UnitFactionGroup=function() return 'Alliance' end
M.Position=function() return 1429,0.45,0.55 end
-- Initial login snapshot must not pop up
P.knownGathering=nil; P:SyncKnownGathering(false)
assert(not P.gatheringPrompt or not P.gatheringPrompt:IsShown())
-- Training Mining triggers the prompt
profs={{name='Mining',skill=1,maximum=75}}
P:SyncKnownGathering(true)
local prompt=P.gatheringPrompt
assert(prompt and prompt:IsShown() and prompt.heading:GetText():find('Mining',1,true))
-- Load route & show nodes
prompt.loadBtn:Click()
assert(not prompt:IsShown() and M:Data().worldNodes=='Mining')
assert(#E:Data().waypointQueue>=6 and E:Data().routes['Mining - Elwynn Forest'])
-- Verify World Map renders gathering node pins for Mining on Elwynn Forest (1429)
local world=CreateFrame('Frame','TestGatherWorldMap',UIParent); world:SetSize(800,600); world:Show()
world.GetMapID=function() return 1429 end
local canvas=CreateFrame('Frame',nil,world); canvas:SetSize(600,400); world.GetCanvas=function() return canvas end
WorldMapFrame=world
M:UpdatePins()
assert(M.nodeFrames[1] and M.nodeFrames[1]:IsShown() and M.nodeFrames[1].node.profession=='Mining')
assert(M.worldControls and M.worldControls.nodes:GetText()=='Nodes: Mining')
-- Training Herbalism and clicking Show nodes on map updates nodes without replacing waypoint queue
local queueCount=#E:Data().waypointQueue
profs={{name='Mining',skill=1,maximum=75},{name='Herbalism',skill=1,maximum=75}}
P:SyncKnownGathering(true)
assert(prompt:IsShown() and prompt.heading:GetText():find('Herbalism',1,true))
prompt.nodesBtn:Click()
assert(not prompt:IsShown() and M:Data().worldNodes=='Herbalism' and #E:Data().waypointQueue==queueCount)
assert(M.nodeFrames[1]:IsShown() and M.nodeFrames[1].node.profession=='Herbalism')
world:Hide(); M.worldControls=nil; M:Data().worldNodes='Off'
E.ObservedProfessions,WorldMapFrame,M.Position,UnitFactionGroup=oldObs,oldMap,oldPos,oldFaction

-- TEST: Unit frames display health percentages and totals inside health bars and Mana/Energy/Rage totals inside power bars
ResetTest(); local FS=ForeverSuite; local U=FS.modules.UnitFrames
local oldPowerType,oldPower,oldPowerMax=UnitPowerType,UnitPower,UnitPowerMax
local powerKind,powerCur,powerCap='MANA',8200,10000
UnitPowerType=function() return 0,powerKind end
UnitPower=function() return powerCur end
UnitPowerMax=function() return powerCap end
TEST.units.player.health,TEST.units.player.maxHealth=9400,10000
TEST.units.target.exists,TEST.units.target.health,TEST.units.target.maxHealth=true,48200,48200
TEST.units.pet={exists=true,name='Wolf',health=750,maxHealth=1000,power=60,maxPower=100,level=14}
U:SettingsChanged()
local pf,tf,petf=U.frames.player,U.frames.target,U.frames.pet
assert(pf.value:GetParent()==pf.health and pf.value:GetText()=='9.4K | 94%' and pf.level.point[1]=='TOPRIGHT')
assert(pf.powerValue:GetParent()==pf.power and pf.powerValue:GetText()=='8.2K / 10.0K')
assert(tf.value:GetParent()==tf.health and tf.value:GetText()=='48.2K | 100%' and tf.level.point[1]=='TOPRIGHT' and not tf.portrait:IsShown())
assert(tf.powerValue:GetParent()==tf.power and tf.powerValue:GetText()=='8.2K / 10.0K')
assert(petf and not petf.portrait:IsShown() and petf.level.point[1]=='TOPRIGHT' and petf.value:GetText()=='750 | 75%')
assert(math.abs(petf:GetScale()/pf:GetScale()-.75)<.0001)
powerKind,powerCur,powerCap='ENERGY',85,100; U:RefreshUnit('player')
assert(pf.powerValue:GetText()=='85 / 100')
powerKind,powerCur,powerCap='RAGE',64,100; U:RefreshUnit('player')
assert(pf.powerValue:GetText()=='64 / 100')
TEST.units.pet=nil
UnitPowerType,UnitPower,UnitPowerMax=oldPowerType,oldPower,oldPowerMax

-- TEST: On-demand gathering database loads from ForeverSuite_ProfessionData and World Map Zone route loads zone presets
ResetTest(); local FS=ForeverSuite; local P=FS.modules.Professions; local M=FS.modules.Map; local E=FS.Extensions
local oldAddOns,oldWorld,oldObs=C_AddOns,WorldMapFrame,E.ObservedProfessions
FS.ProfessionCatalog=nil; FS.GatheringCatalog=nil; P.professionCatalogAttempted=nil
local loaded=0
C_AddOns={LoadAddOn=function(name) assert(name=='ForeverSuite_ProfessionData'); LoadProfessionCatalogFixture(); loaded=loaded+1; return true end}
E.ObservedProfessions=function() return {} end
local routes,fromCatalog=P:LoadGatheringCatalog()
assert(loaded==1 and fromCatalog and FS.GatheringCatalog and #routes.Mining>=25 and #routes.Herbalism>=25 and #routes.Skinning>=20 and #routes.Fishing>=18)
assert(P:BestGatheringRoute("Mining",250,1447).map~=1447)
assert(P:BestGatheringRoute("Mining",275,1447).map==1447)
assert(P:BestGatheringRoute("Herbalism",245,1449).map~=1449)
assert(P:BestGatheringRoute("Herbalism",260,1449).map==1449)
for profession,list in pairs(routes) do
    for skill=1,300 do
        local route=P:BestGatheringRoute(profession,skill)
        assert(route and route.min<=skill)
    end
    for _,route in ipairs(list) do
        assert(route.map>0 and route.min<route.max and #route.stops>1)
        for _,pt in ipairs(route.stops) do assert(pt[1]>0 and pt[1]<1 and pt[2]>0 and pt[2]<1) end
    end
end
local world=CreateFrame('Frame','TestZoneRouteMap',UIParent); world:SetSize(800,600); world:Show()
world.GetMapID=function() return 1446 end
local canvas=CreateFrame('Frame',nil,world); canvas:SetSize(600,400); world.GetCanvas=function() return canvas end
WorldMapFrame=world
M:UpdatePins()
assert(M.worldControls and M.worldControls.zoneRoute and M.worldControls.zoneRoute:GetText()=='Zone route')
M.worldControls.zoneRoute:Click()
assert(M:Data().worldNodes=='Mining' and M:Data().worldRoute and E:Data().routes['Mining - Tanaris'] and #E:Data().waypointQueue>=5)
assert(M.nodeFrames[1] and M.nodeFrames[1].icon and M.nodeFrames[1].icon:GetTexture():find('INV_Ore_Mithril',1,true))
assert(M.routeLineHost and M.routeLineHost:IsShown() and #M.routeLines==#E:Data().waypointQueue and M.routeLines[1].line:IsShown())
M:Data().worldNodes='Auto'
M.worldControls.zoneRoute:Click()
assert(M:Data().worldNodes=='Herbalism' and E:Data().routes['Herbalism - Tanaris'])
assert(M.nodeFrames[1].icon:GetTexture():find('INV_Misc_Herb_19',1,true))
assert(M.routeLineHost:IsShown() and #M.routeLines>=#E:Data().waypointQueue)
-- Verify Minimap overlay draws clipped route lines & node icons and toggles cleanly via Minimap button
local oldPos,oldVec,oldMini=M.Position,M.NavigationVector,C_Minimap
M.Position=function() return 1446,0.45,0.35 end
M.NavigationVector=function(_,pt) return (pt.x-0.45)*500,(0.35-pt.y)*500 end
C_Minimap={GetViewRadius=function() return 200 end}
Minimap:SetSize(140,140); Minimap:Show()
M:Data().minimapRoute=true; M:UpdateMinimapOverlay()
assert(M.worldControls.minimap and M.worldControls.minimap:GetText()=='Minimap: On')
assert(M.minimapNodeFrames and M.minimapNodeFrames[1] and M.minimapNodeFrames[1]:IsShown())
assert(M.minimapLineHost and M.minimapLineHost:IsShown() and M.minimapRouteLines[1] and M.minimapRouteLines[1].line:IsShown())
M.worldControls.minimap:Click()
assert(not M:Data().minimapRoute and M.worldControls.minimap:GetText()=='Minimap: Off')
assert(not M.minimapNodeFrames[1]:IsShown() and not M.minimapLineHost:IsShown())
M:Data().minimapRoute=true
M.Position,M.NavigationVector,C_Minimap=oldPos,oldVec,oldMini
world:Hide(); M.worldControls=nil; M:Data().worldNodes='Off'
C_AddOns,WorldMapFrame,E.ObservedProfessions=oldAddOns,oldWorld,oldObs

-- TEST: Experience Bar tracks XP/hr and ETA across level-ups and switches to watched Reputation at max level
ResetTest(); local FS=ForeverSuite; local W=FS.WindowManager
local oldXP,oldMax,oldLvl,oldTime,oldWatch=UnitXP,UnitXPMax,UnitLevel,GetTime,GetWatchedFactionInfo
local curXP,curMax,curLvl,nowT=200,1000,10,1000
UnitXP=function() return curXP end; UnitXPMax=function() return curMax end; UnitLevel=function() return curLvl end
GetTime=function() return nowT end; GetWatchedFactionInfo=function() return nil end
W.xpSession=nil; W:UpdateExperience()
assert(W.experience:IsShown() and not W.experience.tooltipRate)
nowT=1360; curXP=500; W:UpdateExperience()
assert(W.experience.tooltipRate and W.experience.tooltipRate:find('+300 XP',1,true) and W.experience.tooltipRate:find('3,000 XP/hr',1,true))
-- Level-up rollover adds remaining XP from previous level plus overflow cleanly
nowT=1720; curLvl=11; curXP=200; curMax=2000; W:UpdateExperience(11)
assert(W.experience.tooltipRate and W.experience.tooltipRate:find('+1,000 XP',1,true))
-- Max level with watched reputation renders faction progress on the bar
curXP,curMax=0,0
GetWatchedFactionInfo=function() return 'Argent Dawn',6,9000,21000,15000 end
W:UpdateExperience()
assert(W.experience:IsShown() and W.experience.mode=='reputation')
assert(W.experience.text:GetText()=='Argent Dawn — Honored  |  6,000 / 12,000 (50%)')
-- Max level with no watched faction hides the bar
GetWatchedFactionInfo=function() return nil end
W:UpdateExperience()
assert(not W.experience:IsShown())
UnitXP,UnitXPMax,UnitLevel,GetTime,GetWatchedFactionInfo=oldXP,oldMax,oldLvl,oldTime,oldWatch

-- TEST: Target-of-Target compact frame and Player in-combat crossed-swords badge update cleanly
ResetTest(); local FS=ForeverSuite; local U=FS.modules.UnitFrames
local oldCombat=UnitAffectingCombat
local inCombat=false
UnitAffectingCombat=function() return inCombat end
TEST.units.target.exists=true
TEST.units.targettarget={exists=true,name='Tanky',health=900,maxHealth=1000,power=50,maxPower=100,level=60}
U:SettingsChanged()
local pf,tf,tot=U.frames.player,U.frames.target,U.frames.targettarget
assert(tot and tot:IsShown() and tot.name:GetText()=='Tanky' and tot.value:GetText()=='900 | 90%')
assert(math.abs(tot:GetScale()/tf:GetScale()-.75)<.0001)
assert(pf.combatBadge and not pf.combatBadge:IsShown())
inCombat=true; U:RefreshUnit('player')
assert(pf.combatBadge:IsShown() and (not pf.rested or not pf.rested:IsShown()))
inCombat=false; U:RefreshUnit('player')
assert(not pf.combatBadge:IsShown())
TEST.units.targettarget=nil; UnitAffectingCombat=oldCombat

-- TEST: Embedded Control Center Theme Picker applies themes live and Move Frames Mirror aligns Player and Target
ResetTest(); local FS=ForeverSuite; local L=FS.Layout
FS:ShowConfig()
FS.window.appearance:Click()
assert(FS.window:IsShown() and FS.window.embeddedPage==FS.themePicker and FS.themePicker:IsShown())
assert(#FS.themePicker.cards==5)
FS.themePicker.cards[2]:Click()
assert(FS.db.appearance.theme=='Void Forge' and FS.themePicker.cards[2].status:GetText()=='Active theme')
FS.themePicker.cards[1]:Click()
assert(FS.db.appearance.theme=='Celestial Titan')
FS:ClearEmbedded(true); FS.window:Hide()
L:Start()
L:Select('Unit:player')
assert(L.overlay.mirror and L.overlay.mirror:IsEnabled())
L.draft['Unit:player']={x=-320,y=280,scale=1.1}; L:ConstrainSaved('Unit:player'); L:Apply('Unit:player')
assert(L:AlignSelected('mirror'))
assert(math.abs(L.draft['Unit:target'].x-320)<1 and math.abs(L.draft['Unit:target'].y-280)<1 and math.abs(L.draft['Unit:target'].scale-1.1)<.01)
L:Stop()

-- TEST: Optional Weapon Swing Timer stays hidden by default, suppresses Blizzard swing timer, and tracks Main Hand and Ranged swings when enabled
ResetTest(); local FS=ForeverSuite; local C=FS.modules.Combat
local oldSpeed,oldRanged,oldTime,oldGetCVar,oldSetCVar,oldNativeSwing=UnitAttackSpeed,UnitRangedDamage,GetTime,GetCVar,SetCVar,SwingTimerFrame
local oldInstant=C_Item.GetItemInfoInstant
TEST.equipment={[16]={id=10},[18]={id=11}}
C_Item.GetItemInfoInstant=function(id) return id,nil,nil,id==10 and 'INVTYPE_WEAPON' or 'INVTYPE_RANGED',nil,2 end
local nowS=500; local cvars={showSwingTimer='1',swingTimerEnabled='1'}
GetTime=function() return nowS end
UnitAttackSpeed=function() return 2.6 end
UnitRangedDamage=function() return 3.0 end
GetCVar=function(k) return cvars[k] end
SetCVar=function(k,v) cvars[k]=tostring(v) end
local nativeSwing=CreateFrame('Frame','SwingTimerFrame',UIParent); nativeSwing:SetAlpha(1); SwingTimerFrame=nativeSwing
assert(not C.swingEvents.events or not C.swingEvents.events.COMBAT_LOG_EVENT_UNFILTERED or C:CombatLogAllowed())
assert(not C:Data().swingTimer and not C:SwingEnabled())
C:Data().swingTimer=true; C:SettingsChanged()
assert(C:SwingEnabled() and C.swingFrame and not C.swingFrame:IsShown())
assert(cvars.showSwingTimer=='0' and cvars.swingTimerEnabled=='0' and nativeSwing:GetAlpha()==0)
assert(C:TriggerSwing('main') and C.swingFrame:IsShown() and C.swingFrame.mainBar.timer:GetText()=='2.6')
nowS=501.3; C:TickSwingTimer(); assert(C.swingFrame.mainBar.timer:GetText()=='1.3')
assert(C:TriggerSwing('ranged') and C.swingFrame.rangedBar:IsShown() and C.swingFrame.rangedBar.timer:GetText()=='3.0')
nowS=502.6; C:TickSwingTimer()
assert(not C.swingFrame.mainBar:IsShown() and C.swingFrame.rangedBar.timer:GetText()=='1.7')
nowS=505.0; C:TickSwingTimer()
assert(not C.swingFrame:IsShown() and not C.swingFrame:GetScript('OnUpdate'))
C.swingEvents:GetScript('OnEvent')(C.swingEvents,'PLAYER_ENTER_COMBAT')
assert(C.autoAttacking and C.swingFrame:IsShown())
C.swingEvents:GetScript('OnEvent')(C.swingEvents,'PLAYER_LEAVE_COMBAT')
assert(not C.autoAttacking)
C.swingEvents:GetScript('OnEvent')(C.swingEvents,'START_AUTOREPEAT_SPELL')
assert(C.autoRepeating and C.swingFrame:IsShown() and C.swingFrame.rangedBar:IsShown())
nowS=508.1; C:TickSwingTimer()
assert(C.swingFrame.rangedBar.timer:GetText()=='3.0')
C.swingEvents:GetScript('OnEvent')(C.swingEvents,'STOP_AUTOREPEAT_SPELL')
assert(not C.autoRepeating)
C:Data().swingTimer=false; C:SettingsChanged()
assert(cvars.showSwingTimer=='1' and cvars.swingTimerEnabled=='1' and nativeSwing:GetAlpha()==1)
SwingTimerFrame=oldNativeSwing; C_Item.GetItemInfoInstant=oldInstant
UnitAttackSpeed,UnitRangedDamage,GetTime,GetCVar,SetCVar=oldSpeed,oldRanged,oldTime,oldGetCVar,oldSetCVar
