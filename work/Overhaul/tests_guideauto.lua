local G,slash=FS.Guide,SlashCmdList.FOREVERSUITEBETA
local kind,level="none",14
IsInInstance=function() return kind~="none",kind end
UnitLevel=function() return level end
UnitRace=function() return "Tauren","Tauren",6 end
UnitClass=function() return "Hunter","HUNTER",3 end
UnitFactionGroup=function() return "Horde" end
local log={}
local count=0
C_QuestLog={GetNumQuestLogEntries=function() return #log,count end,GetInfo=function(i) return log[i] end,
    IsQuestFlaggedCompleted=function() return false end,GetMaxNumQuestsCanAccept=function() return 20 end,
    GetNextWaypointForMap=function(id,map) if id==869 and map==1413 then return .44,.29 end end}
C_Map={GetBestMapForUnit=function() return 1413 end,GetPlayerMapPosition=function() return {x=.510,y=.34} end}
local function event(key,id)
    G.events:GetScript("OnEvent")(G.events,key,id); Drain()
end
local function index(id)
    for i,s in ipairs(G.ctx.steps) do if s.questID==id then return i,s end end
end
local f=slash("automation")
local auto=G.db.auto
assert(f:IsShown() and auto.arrive and auto.chains and auto.focus and auto.carry)
for _,key in ipairs({"gossip","turnin","accept","chapter","pin","track","resume","compact"}) do
    assert(f.rows[key] and not auto[key])
end
f.rows.resume:Click()
f.rows.accept.check:Click()
assert(auto.resume and auto.accept and not auto.turnin)
f.pause:Click(); assert(auto.paused and not G:Auto("arrive") and G:OwnsDialogue("QUEST_DETAIL"))
local q=FS.modules.Quests
local accepted=0
AcceptQuest=function() accepted=accepted+1 end
q:Data().accept=true
q:Event("QUEST_DETAIL"); event("QUEST_DETAIL"); assert(accepted==0)
f.pause:Click(); f.rows.accept:Click()
q:Event("QUEST_DETAIL"); assert(accepted==1)
q:Data().accept=false; f.back:Click()
assert(not f:IsShown() and G.planner:IsShown())
slash("guide pause"); assert(auto.paused)
slash("guide resume"); assert(not auto.paused)
print("PASS: guide-only switches, pause and single ownership of configured NPC actions")
G:Reset()
local first=G.ctx.step.uid
G:Select(2); local second=G.ctx.step.uid
G:Select(3); G:Back(); assert(G.ctx.step.uid==second)
G:Back(); assert(G.ctx.step.uid==first and #G.db.history.speed==0)
G:Select((assert(index(869))))
G:Advance(true); assert(G.ctx.deferred==1)
log={{questID=869,title="Raptor Thieves",level=13}}
event("QUEST_ACCEPTED",869)
assert(G.ctx.step.questID==869 and G.ctx.deferred==0 and G.ctx.step.x==.44)
G:Advance(true); log[1].isComplete=true
event("QUEST_WATCH_UPDATE",869)
local _,s=index(869)
assert(not s.later and s.action=="Turn in")
G:SetChapter(1); assert(G.ctx.pinned)
kind="party"; event("PLAYER_ENTERING_WORLD"); assert(G.ctx.pinned)
level=20; kind="none"; event("PLAYER_ENTERING_WORLD")
assert(not G.ctx.pinned and G.ctx.chapter.min<=level and G.ctx.chapter.max>=level and index(869))
count=20; event("QUEST_LOG_UPDATE"); assert(G.ctx.full)
print("PASS: Back history, deferred quest transitions, live waypoints, dungeon catch-up and hidden log capacity")
log={}; count=0; level=2
UnitRace=function() return "Human","Human",1 end
UnitFactionGroup=function() return "Alliance" end
event("PLAYER_ENTERING_WORLD")
assert(G:Prerequisite(G.ctx,7)==783)
G.db.turned[783]=true; G:Refresh()
assert(not G:Prerequisite(G.ctx,7) and G:Available(G.ctx,7))
local old=G.QuestInfo
G.QuestInfo=function(self,id)
    if id==900000 or id==900001 then
        return {level=1,min=1,max=0,races=0,classes=0,requires=0,untilDone=0,blockedBy=0,all=id==900000 and "900001" or "900000",any="",exclude=""}
    end
    return old(self,id)
end
assert(G:Prerequisite(G.ctx,900000)==nil)
G.QuestInfo=old
G:Close()
assert(not G:OwnsDialogue("QUEST_DETAIL"))
print("PASS: recovery of missing quest prerequisites and bounded cycle handling")
