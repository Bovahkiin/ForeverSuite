-- TEST: Suggested route groups shared unfinished objectives, respects priority and caches route calculations
ResetTest()
local FS=ForeverSuite; local Q,M=FS.modules.Quests,FS.modules.Map
local old={C_QuestLog,C_Map,M.FocusNavigation}
local x,done=.1,false
local coords={[1]=.20,[2]=.22,[3]=.27,[4]=.53,[5]=.32}
C_Map={GetBestMapForUnit=function() return 7 end,
    GetMapWorldSize=function() return 1000,800 end,
    GetPlayerMapPosition=function() return {GetXY=function() return x,.5 end} end}
C_QuestLog={GetNumQuestLogEntries=function() return 6 end,
    GetInfo=function(i) return {title='Quest '..i,questID=i} end,
    IsComplete=function(id) return id==5 end,
    GetDistanceSqToQuest=function(id) return id==6 and 100 or ((coords[id]-x)*1000)^2 end,
    GetQuestObjectives=function(id)
        local text=id==1 and 'Wolf pelts: 1/5' or id==3 and 'Wolf pelts: 3/8' or 'Goal '..id
        return {{text=text,type='item',finished=id==3 and done}}
    end,
    GetNextWaypoint=function(id) return id==6 and 8 or 7,coords[id] or .1,.5 end}
Q.focusID=nil; Q.trackerPage=1; Q:SettingsChanged()
assert(not Q:Data().smartRoute and Q.tracker.cards[1].row.id==6)
Q.tracker.route:Click()
local a=Q:TrackerRows()
assert(Q:Data().smartRoute and a[1].id==1 and a[2].id==3 and a[3].id==2 and a[6].id==6)
assert(Q:RouteReason(a[2]):find('Shares',1,true) and Q.tracker.cards[2].heading:GetText()=='2. Quest 3')
local plan=Q.routePlan; x=.11; Q:UpdateTracker(); assert(Q.routePlan==plan)
done=true; Q:UpdateTracker(); assert(Q.routePlan~=plan and Q:TrackerRows()[2].id==2)
plan=Q.routePlan; TEST.combat=true; x=.51; Q:UpdateTracker(); assert(Q.routePlan==plan)
TEST.combat=false; Q:UpdateTracker(); assert(Q:TrackerRows()[1].id==4)
M.FocusNavigation=function() end
Q.trackerPage=2; Q:Track(Q.byID[3]); assert(Q:TrackerRows()[1].id==3 and Q.trackerPage==1)
Q:Data().hideComplete=true; assert(#Q:TrackerRows()==5)
Q:ShowWindow(); assert(Q.window.cells[1].row.id==3 and Q.window.cells[6].row.id==5 and Q.rows[1].id==1)
Q.window.actionButtons[3]:Click(); assert(Q.focusID==nil and Q:TrackerRows()[1].id==4)
C_Map=nil; Q:UpdateTracker(); assert(Q:TrackerRows()[1].id==6 and not Q.routePlan)
Q.window.actionButtons[2]:Click(); assert(not Q:Data().smartRoute)
Q.window:Hide(); C_QuestLog,C_Map,M.FocusNavigation=unpack(old,1,3)
Q:SettingsChanged()

-- TEST: Multiple quest locations choose a single nearby stop, retain map-specific waypoints and avoid combat scans
ResetTest()
local FS=ForeverSuite; local Q,M=FS.modules.Quests,FS.modules.Map
local old={C_QuestLog,C_Map,issecretvalue}
local protected={}; issecretvalue=function(v) return v==protected end
local calls=0
C_Map={GetBestMapForUnit=function() return 7 end,
    GetMapWorldSize=function() return 1000,800 end,
    GetPlayerMapPosition=function() return {GetXY=function() return .1,.5 end} end}
C_QuestLog={GetNumQuestLogEntries=function() return 2 end,
    GetInfo=function(i) return {title='Quest '..i,questID=i} end,
    GetQuestsOnMap=function() calls=calls+1; return {protected,{questID=1,x=.9,y=.5},{questID=1,x=.15,y=.5}} end,
    GetNextWaypointForMap=function(id,map) if id==2 and map==7 then return .2,.5 end end}
Q:Data().minimap=false; Q:Data().worldMap=false; Q:Data().smartRoute=true; Q.focusID=1
Q:SettingsChanged()
local rows=Q:TrackerRows(); assert(#rows==2 and rows[1].id==1 and Q.routePlan.rank[2]==2)
local p=M:QuestDestination(rows[1]); assert(p.x==.15 and p.map==7)
assert(M:QuestDestination(rows[2]).x==.2)
local count=calls; TEST.combat=true
for i=1,20 do Q:TrackerRows() end
assert(calls==count); TEST.combat=false
C_QuestLog,C_Map,issecretvalue=unpack(old,1,3)
Q.focusID=nil; Q:Data().smartRoute=false; Q:SettingsChanged()

-- TEST: Dashboard supports per-profile reordering, drag and drop, widget visibility, search, reset and combat guards
ResetTest(); local FS=ForeverSuite; local P,W=FS.modules.Profiles,FS.Workspace
FS:ShowWorkspacePage('home'); FS:ClearModuleFilter(); local d=W.dashboard; local c=d.cards
assert(d:IsShown() and d.profile==FS.db.window)
assert(c.character.index==1 and c.quests.index==2 and c.gear.index==3)
d.edit:Click(); assert(d.editing and c.performance.add:IsShown())
c.performance.add:Click(); assert(c.performance.index==4 and not c.performance.add:IsShown())
c.performance.earlier:Click(); assert(c.performance.index==3 and c.gear.index==4)
for _,card in pairs(c) do card.IsMouseOver=function(b) return b==c.character end end
c.gear.scripts.OnDragStart(c.gear); assert(d.drag==c.gear)
c.gear.scripts.OnDragStop(c.gear)
assert(not d.drag and c.gear.index==1 and c.character.index==2)
for _,card in pairs(c) do card.IsMouseOver=nil end
c.quests.hide:Click()
local saved='gear,character,performance'
assert(FS.db.window.widgets==saved and FS.db.profiles.saved.Default.window.widgets==saved)
TEST.combat=true; c.gear.hide:Click(); assert(FS.db.window.widgets==saved); TEST.combat=false
assert(P:Save('Other dashboard'))
d.reset:Click(); assert(FS.db.window.widgets==FS.defaults.window.widgets)
assert(P:Load('Default')); assert(FS.db.window.widgets==saved and c.performance.index==3 and not d.editing)
FS:SetModuleFilter('waypoint'); assert(not d:IsShown())
FS:ClearModuleFilter(); assert(d:IsShown() and c.performance:IsShown() and not c.quests:IsShown())
c.performance:Click(); assert(FS.modules.Workbench:Data().view=='Performance' and FS.modules.Workbench.window:IsShown())
FS.modules.Workbench.window:Hide(); FS:ShowWorkspacePage('home')
FS:SetModuleEnabled('GearAdvisor',false); assert(not c.gear:IsEnabled())
d.edit:Click(); assert(c.gear.hide:IsShown()); c.gear.hide:Click(); assert(not c.gear:IsShown())
d.edit:Click(); FS:SetModuleEnabled('GearAdvisor',true); FS.window:Hide()

-- TEST: Dashboard all ten widgets and their editing controls fit in the scrollable workspace with large fonts
ResetTest(); local FS=ForeverSuite
local w,h=UIParent:GetWidth(),UIParent:GetHeight()
FS:ShowWorkspacePage('home')
local d=FS.Workspace.dashboard
FS.db.window.widgets='unknown,gear,gear,quests,loot,combat,performance,map,bags,talents,character,statistics'
d.edit:Click()
for _,width in ipairs({640,1280,1920}) do
    UIParent:SetSize(width,width*9/16)
    for _,size in ipairs({12,18,24}) do
        FS.db.typography.global.size=size; FS.Typography:Apply(); FS:LayoutConfigText()
        local count=0; local controls={}
        for _,card in pairs(d.cards) do
            assert(card:IsShown() and not card.add:IsShown())
            count=count+1
            for _,b in ipairs({card,card.earlier,card.later,card.hide}) do
                local x,y=b.point[2],-b.point[3]
                assert(x>=0 and x+b:GetWidth()<=d:GetWidth() and y+b:GetHeight()<=d:GetHeight())
                for _,prev in ipairs(controls) do
                    assert(x+b:GetWidth()<=prev.x or x>=prev.r or y+b:GetHeight()<=prev.y or y>=prev.b)
                end
                controls[#controls+1]={x=x,y=y,r=x+b:GetWidth(),b=y+b:GetHeight()}
            end
        end
        assert(count==10 and -FS.Workspace.heading.point[3]>-d.point[3]+d:GetHeight())
    end
end
d.reset:Click(); d.edit:Click()
UIParent:SetSize(w,h); FS.db.typography.global.size=0; FS.Typography:Apply(); FS.window:Hide()
