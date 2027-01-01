local Q=FS.modules.Quests
local db=Q:Data()
local list={{questID=31,title="First"},{questID=32,title="Second"}}
local reads,objectives,shared=0,0,0
local distance,have=100,0
C_QuestLog={
    GetNumQuestLogEntries=function() reads=reads+1; return #list end,
    GetInfo=function(i) return list[i] end,
    GetQuestObjectives=function()
        objectives=objectives+1
        return {{text=have.."/5",finished=have>=5,numRequired=5,numFulfilled=have}}
    end,
    GetDistanceSqToQuest=function(id) return id==31 and distance or 25 end,
    IsComplete=function() return have>=5 end,
}
db.tracker,db.nearby,db.minimap,db.worldMap=true,true,false,false
Q:SettingsChanged(); Drain()
local f=Q.tracker
local function fire(event) Q.events:GetScript("OnEvent")(Q.events,event) end
local function step()
    TEST.now=TEST.now+1
    Q.events:GetScript("OnUpdate")(Q.events,1)
end
assert(f.cards[1].row.id==32)
local before,details=reads,objectives
distance=4
step()
assert(reads==before and objectives==details and f.cards[1].row.id==31 and f.cards[1].distance:GetText()=="2y")
local party=Q.PartyChanges
Q.PartyChanges=function(self)
    assert(self.byID[31].details[1].have==have)
    shared=shared+1
    return party(self)
end
TEST.combat=true
for n=1,20 do fire("QUEST_LOG_UPDATE"); fire("QUEST_WATCH_UPDATE"); fire("QUEST_POI_UPDATE") end
have=3; step(); Drain()
assert(reads==before+1 and objectives==details+2 and shared==1)
assert(f.cards[1].lines[1].objective=="3/5")
TEST.combat=false
have=5; fire("QUEST_LOG_UPDATE"); fire("PLAYER_REGEN_ENABLED"); Drain()
assert(reads==before+2 and shared==2 and f.cards[1].row.complete)
Q.PartyChanges=party
print("PASS: quest tracker coalesces combat bursts, preserves party progress and reorders distances without rescanning objectives")

Q:ShowWindow(); before=reads
list[1].title="Updated"; fire("QUEST_LOG_UPDATE"); Drain()
assert(reads==before+1 and Q.window.cells[1].row.title=="Updated" and f.cards[1].row.title=="Updated")
step(); assert(reads==before+1)
list[1].title="Fallback"; TEST.now=TEST.now+16; step()
assert(reads==before+2 and f.cards[1].row.title=="Fallback" and Q.window.cells[1].row.title=="Fallback")
Q.window:Hide()
fire("QUEST_LOG_UPDATE"); FS:SetModuleEnabled("Quests",false)
before=reads; Drain()
assert(reads==before and not f:IsShown())
FS:SetModuleEnabled("Quests",true)
db.tracker=false; Q:SettingsChanged(); before=reads
assert(not Q.events:GetScript("OnUpdate") and not Q.events.events.QUEST_LOG_UPDATE)
assert(not f:GetScript("OnUpdate"))
fire("QUEST_LOG_UPDATE"); Drain(); TEST.now=TEST.now+16
assert(reads==before and not f:IsShown())
db.tracker=true; db.minimap=true; Q:SettingsChanged()
assert(Q.events:GetScript("OnUpdate") and Q.events.events.QUEST_LOG_UPDATE and f:GetScript("OnUpdate"))
list={}; fire("QUEST_LOG_UPDATE"); Drain()
assert(f.total==0 and not Q.minimapPinLayout and not Q.pinLocations and not f:GetScript("OnUpdate"))
print("PASS: one shared quest list refresh, stale data recovery, disabling during a pending update and empty log cleanup")

local map=FS.modules.Map
local m=map:Data()
m.navigation=false; m.worldControls=false; m.worldRoute=false; m.worldPins=false; m.worldNodes="Off"
map:SettingsChanged()
db.tracker=false; db.minimap=false; db.worldMap=false
Q:SettingsChanged(); Drain()
assert(not Q.events:GetScript("OnUpdate") and not map.events:GetScript("OnUpdate"))
assert(not map.events.events.QUEST_LOG_UPDATE and not map.events.events.QUEST_ACCEPTED)
assert(not Q.events.events.QUEST_DETAIL and not Q.events.events.QUEST_PROGRESS)
db.accept=true; Q:SettingsChanged(); assert(Q.events.events.QUEST_DETAIL and not Q.events.events.QUEST_COMPLETE)
db.accept=false; db.turnIn=true; Q:SettingsChanged()
assert(not Q.events.events.QUEST_DETAIL and Q.events.events.QUEST_PROGRESS and Q.events.events.QUEST_COMPLETE)
Q:ShowWindow(); assert(Q.events.events.QUEST_LOG_UPDATE and Q.events:GetScript("OnUpdate"))
Q.window:Hide(); assert(not Q.events.events.QUEST_LOG_UPDATE and not Q.events:GetScript("OnUpdate"))
before=reads
m.navigation=true; m.autoQuest=false; map:SettingsChanged()
assert(reads==before and not map.events:GetScript("OnUpdate") and not map.events.events.QUEST_LOG_UPDATE)
map:SetNavigation({map=12,x=.2,y=.3,name="Manual"})
assert(map.events:GetScript("OnUpdate") and map.navigator:GetScript("OnUpdate") and reads==before)
map:ClearNavigation()
assert(not map.events:GetScript("OnUpdate") and not map.navigator:GetScript("OnUpdate"))
list={{questID=31,title="Shared log"}}
C_QuestLog.GetNextWaypoint=function() return 12,.2,.3 end
map.noNext=nil; m.autoQuest=true; db.tracker=true; map:SettingsChanged(); Q:SettingsChanged()
assert(map.events.events.QUEST_LOG_UPDATE and Q.events.events.QUEST_LOG_UPDATE)
before=reads
for i=1,12 do
    map.events:GetScript("OnEvent")(map.events,"QUEST_LOG_UPDATE")
    fire("QUEST_LOG_UPDATE")
end
list[1].title="Newest title"; Drain()
assert(reads==before+1 and f.cards[1].row.title=="Newest title" and map.destination.name=="Newest title")
db.minimap=true; Q:SettingsChanged()
list={}; fire("QUEST_LOG_UPDATE"); Drain()
assert(not f:GetScript("OnUpdate"))
list={{questID=31,title="Discovered by map"}}; before=reads
TEST.now=TEST.now+16; map:Tick(); step()
assert(reads==before+1 and f:GetScript("OnUpdate") and f.cards[1].row.title=="Discovered by map")
db.minimap=false
db.tracker=false; Q:SettingsChanged()
assert(not Q.events.events.QUEST_LOG_UPDATE and map.events.events.QUEST_LOG_UPDATE)
before=reads; list[1].title="Navigation only"
map.events:GetScript("OnEvent")(map.events,"QUEST_LOG_UPDATE"); Drain()
assert(reads==before+1 and map.destination.name=="Navigation only")
FS:SetModuleEnabled("Quests",false)
assert(not map.events.events.QUEST_ACCEPTED and not map.events.events.QUEST_LOG_UPDATE and not map.destination)
print("PASS: idle world features sleep, manual pins wake navigation and enabled quest waypoints share tracker snapshots")

-- All eight Mining stops share a single player position and zone projection.
do
    local prof=FS.modules.Professions
    local positions,measurements,icons,zooms=0,0,0,0
    m.worldNodes="Mining"; m.minimapRoute=true; m.worldRoute=false
    Minimap:Show(); Minimap:SetSize(200,200)
    CreateVector2D=nil
    C_Minimap=nil
    C_Map={GetMapWorldSize=function() measurements=measurements+1; return 1000,1000 end}
    Minimap.GetZoom=function(self) assert(self==Minimap); zooms=zooms+1; return 5 end
    map.Position=function() positions=positions+1; return 1429,.39,.52 end
    local icon=prof.GatheringIcon
    prof.GatheringIcon=function(...) icons=icons+1; return icon(...) end
    for i=1,100 do map:UpdateMinimapOverlay() end
    assert(positions==100 and measurements<=100 and icons==1 and zooms==100)
    assert(map.minimapNodeFrames[1]:IsShown() and #prof:GatheringNodesForMap(1429,"Mining")==8)
    prof.knownGathering={Mining={}}
    assert(#prof:GatheringNodesForMap(1429,"Auto")==8)
    prof.knownGathering={Herbalism={}}
    assert(prof:GatheringNodesForMap(1429,"Auto")[1].profession=="Herbalism")
    print("PASS: gathering projection batches map reads, honors minimap zoom and updates learned profession filters")
end

do
    local direct,localCalls,pois,positions=0,0,0,0
    local points,destination,localX={}
    C_QuestLog.GetNextWaypoint=function(id)
        direct=direct+1
        if id==destination then return 1413,.7,.8 end
    end
    C_QuestLog.GetNextWaypointForMap=function(id,zone)
        assert(zone==1429)
        localCalls=localCalls+1
        if id==20 then return localX,.6 end
    end
    C_QuestLog.GetQuestsOnMap=function(zone)
        assert(zone==1429)
        pois=pois+1
        return points
    end
    map.Position=function() positions=positions+1; return 1429,.3,.4 end
    FS:SetModuleEnabled("Quests",true)
    db.smartRoute=false
    m.navigation,m.autoQuest,m.autoNext=true,true,true
    map.manualTarget,map.questID,map.suppressedQuest,map.noNext=nil,nil,nil,nil
    have=0; list={}
    for i=1,20 do list[i]={questID=i,title="Quest "..i} end
    Q:Build()
    direct,localCalls,pois,positions=0,0,0,0
    assert(not map:ResolveNavigation(true))
    assert(direct==20 and localCalls==20 and pois==1 and positions==1)
    -- Rebuilding a smart route already reads the map for the minimap.
    db.smartRoute=true
    Q.routePlan,Q.pinLocations=nil,nil
    Q.MapSize=function() return 1200,960 end
    direct,localCalls,pois,positions=0,0,0,0
    assert(not map:ResolveNavigation(true))
    assert(direct==20 and localCalls==20 and pois==1 and positions==1)
    -- The smart route must not hide a new cross-zone destination behind a
    -- cached minimap miss, including on a full rebuild.
    destination=20
    assert(map:ResolveNavigation(true).map==1413 and map.questID==20)
    map.questID,Q.routePlan,Q.pinLocations=nil,nil,nil
    direct,localCalls,pois,positions=0,0,0,0
    assert(map:ResolveNavigation(true).map==1413 and map.questID==20)
    assert(direct==20 and localCalls==19 and pois==1 and positions==1)
    db.smartRoute=false
    map.questID,destination=nil,nil
    -- New data must win immediately without rebuilding the quest log.
    points={{questID=20,x=-1,y=.1},{questID=20,x=.2,y=.3},{questID=20,x=.4,y=.5}}
    local p=map:ResolveNavigation(true)
    assert(p.questID==20 and p.x==.2 and p.name=="Quest 20" and pois==2)
    localX=.5
    assert(map:ResolveNavigation(true).x==.5 and pois==2)
    db.smartRoute=true
    Q.routePlan={map=1429,targets={[20]={x=.6,y=.9}}}
    assert(map:ResolveNavigation(true).x==.6)
    destination=20
    local previous=positions
    assert(map:ResolveNavigation(true).map==1413 and positions==previous)
    map.manualTarget={map=14,x=.1,y=.1}
    previous=direct
    assert(map:ResolveNavigation(true)==map.manualTarget and direct==previous)
    print("PASS: 20 unresolved quests use 41 waypoint and POI reads, with fresh data and unchanged target priority")
end
