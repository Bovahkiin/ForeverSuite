local G,Q,C=FS.Guide,FS.modules.Quests,FS.Compatibility
local e=G.trackingEvents
local function event(key,...) if e.events[key] then e:GetScript("OnEvent")(e,key,...) end end
local ctx={db={auto={}},byID={}}
for i=1,20 do ctx.byID[i]={id=i,index=i,distance=i} end
local function track(id) G:UpdateTracking(ctx,{questID=id}) end
local watch,adds,removes,unsafe={[1]=0},0,0,0
local super,superWrites=0,0
local oldMap=FS.modules.Map.manualTarget
local oldLog,oldSuper,oldMax=C_QuestLog,C_SuperTrack,MAX_WATCHABLE_QUESTS
local oldRows,oldFocus=Q.rows,Q.focusID
local oldNearby,oldRoute=Q:Data().nearby,Q:Data().smartRoute
local oldState,oldOff=C.conflictIndex.tracker,C.featureOff.tracker
local oldEnabled,oldTracker=Q:Data().enabled,Q:Data().tracker
C_SuperTrack={GetSuperTrackedQuestID=function() return super end,
    SetSuperTrackedQuestID=function() superWrites=superWrites+1 end}
C_QuestLog={
    GetQuestWatchType=function(id) return watch[id] end,
    GetNumQuestWatches=function() local n=0; for _ in pairs(watch) do n=n+1 end; return n end,
    GetLogIndexForQuestID=function(id) return ctx.byID[id] and id end,
    AddQuestWatch=function(id)
        if TEST.combat or watch[id] then unsafe=unsafe+1 end
        adds=adds+1
        watch[id]=1
        event("QUEST_WATCH_LIST_CHANGED",id,true)
        track(id) -- synchronous re-entry must not add another watch
        return true
    end,
    RemoveQuestWatch=function(id)
        if TEST.combat or not watch[id] then unsafe=unsafe+1 end
        removes=removes+1
        watch[id]=nil
        event("QUEST_WATCH_LIST_CHANGED",id,false)
        track(id)
        return true
    end,
}
local auto=ctx.db.auto
track(2); assert(adds==0 and not e.events.QUEST_WATCH_LIST_CHANGED)
auto.track=true
track(1); assert(G:TrackedQuest()==1 and adds==0)
track(2); track(2)
assert(G:TrackedQuest()==2 and watch[1]==0 and adds==1 and removes==0)
Q.rows={ctx.byID[1],ctx.byID[2]}
Q:Data().nearby=true; Q:Data().smartRoute=false
assert(not Q.focusID and Q:TrackerRows()[1].id==2)
Q.focusID=1
assert(Q:TrackerRows()[1].id==1 and watch[1]==0)
Q.focusID=nil
super=1; assert(not G:TrackedQuest())
super=0; track(3)
assert(not watch[2] and watch[3] and adds==2 and removes==1)
watch[3]=nil; event("QUEST_WATCH_LIST_CHANGED",3,false)
track(3); track(2); track(3)
assert(not G:TrackedQuest() and not watch[3] and adds==3 and removes==2)
watch[3]=1; event("QUEST_WATCH_LIST_CHANGED",3,true)
track(4); assert(watch[3] and watch[4] and adds==4 and removes==2)
auto.paused=true; track(4)
assert(not watch[4] and not G:TrackedQuest() and not e.events.QUEST_WATCH_LIST_CHANGED)
auto.paused=nil
track(5); super=5; event("SUPER_TRACKING_CHANGED"); super=0
track(6); assert(watch[5] and watch[6])
Q.focusID=6; track(7); Q.focusID=nil
assert(watch[6] and watch[7])
watch[7]=0; G:StopTracking(); assert(watch[7]==0)
track(8); event("QUEST_WATCH_LIST_CHANGED")
G:StopTracking(); assert(watch[8])
assert(superWrites==0 and unsafe==0 and FS.modules.Map.manualTarget==oldMap)
print("PASS: guide watch ownership, manual untrack, ambiguous updates, focus, super-track and waypoint isolation")

local start=adds
track(99); G:UpdateTracking(ctx,{questID=9,later=true})
Q:Data().enabled=false; track(9); Q:Data().enabled=true
Q:Data().tracker=false; track(9); Q:Data().tracker=true
C.conflictIndex.tracker={pending=true}; track(9)
C.conflictIndex.tracker={paused=true}; track(9)
C.conflictIndex.tracker=nil; C.featureOff.tracker=true; track(9)
C.featureOff.tracker=nil
MAX_WATCHABLE_QUESTS=C_QuestLog.GetNumQuestWatches(); track(9); MAX_WATCHABLE_QUESTS=nil
local api=C_QuestLog
C_QuestLog=nil; track(9); C_QuestLog=api
local read=api.GetQuestWatchType
api.GetQuestWatchType=function() error("unavailable") end; track(9)
api.GetQuestWatchType=read
api.IsOnQuest=function() return false end; track(9); api.IsOnQuest=nil
TEST.combat=true; track(9); assert(adds==start)
TEST.combat=false; track(9); assert(watch[9])
TEST.combat=true; G:StopTracking(); G:StopTracking()
assert(watch[9] and not G:TrackedQuest() and e.events.PLAYER_REGEN_ENABLED)
TEST.combat=false; event("PLAYER_REGEN_ENABLED")
assert(not watch[9] and not e.events.PLAYER_REGEN_ENABLED and unsafe==0)
track(10); TEST.combat=true; G:StopTracking()
watch[10]=nil; event("QUEST_WATCH_LIST_CHANGED",10,false)
watch[10]=1; event("QUEST_WATCH_LIST_CHANGED",10,true)
TEST.combat=false; event("PLAYER_REGEN_ENABLED")
assert(watch[10] and not e.events.QUEST_WATCH_LIST_CHANGED)
local failed=0
api.AddQuestWatch=function() failed=failed+1; return false end
track(11); track(11); track(11)
assert(failed==1 and not G:TrackedQuest())
G:StopTracking()
print("PASS: guide tracking opt-in, disabled modules, conflicts, capacity, missing APIs, failed writes and combat cleanup")

local oldInstance,oldInfo=IsInInstance,GetInstanceInfo
local kind="none"
IsInInstance=function() return kind~="none",kind end
GetInstanceInfo=nil
assert(not G:LeftDungeon(ctx))
kind="raid"; assert(not G:LeftDungeon(ctx))
kind="none"; assert(not G:LeftDungeon(ctx))
kind="party"; assert(not G:LeftDungeon(ctx))
kind=nil; assert(not G:LeftDungeon(ctx))
kind="none"; assert(G:LeftDungeon(ctx) and not G:LeftDungeon(ctx))
kind="party"; assert(not G:LeftDungeon(ctx))
kind="pvp"; assert(not G:LeftDungeon(ctx))
kind="none"; assert(not G:LeftDungeon(ctx))
IsInInstance,GetInstanceInfo=oldInstance,oldInfo
C_QuestLog,C_SuperTrack,MAX_WATCHABLE_QUESTS=oldLog,oldSuper,oldMax
Q.rows,Q.focusID=oldRows,oldFocus
Q:Data().nearby=oldNearby; Q:Data().smartRoute=oldRoute
Q:Data().enabled=oldEnabled; Q:Data().tracker=oldTracker
C.conflictIndex.tracker,C.featureOff.tracker=oldState,oldOff
print("PASS: guide detects the first valid open-world update after a dungeon, ignoring loading screens, raids and PvP")
