local G=FS.Guide
local slash=SlashCmdList.FOREVERSUITEBETA
local function dispatch(f,...) f:GetScript("OnEvent")(f,...) end
local function event(...) dispatch(G.events,...) end
local function lookup(id,chapter)
    for _,s in ipairs((chapter or G.ctx.chapter).steps) do if s.questID==id then return s end end
end
local function chapter(id)
    for _,c in ipairs(G.ctx.chapters) do if c.id==id then return c end end
end
local day=6300
GetServerTime=function() return 1800000000 end
C_DateAndTime={GetSecondsUntilDailyReset=function() return day end,GetSecondsUntilWeeklyReset=function() return 172800 end}
local quests,complete,disabled,onQuest={}, {}, {}, {}
local requests,selected,lines,tries,late,notify={},0,{},0,nil,false
local function marker(id,x,y,extra)
    local v={questID=id,x=x,y=y,isDaily=true,isQuestStart=true,inProgress=false}
    for k,item in pairs(extra or {}) do v[k]=item end
    return v
end
C_Map={
    GetBestMapForUnit=function() return 1413 end,
    GetPlayerMapPosition=function() return {x=.414,y=.528} end,
    GetMapInfo=function(id) return {mapID=id,name=id==1413 and "The Barrens" or "Map "..id} end,
    GetMapChildrenInfo=function(_,kind,recurse)
        assert(kind==3 and recurse)
        return {{mapID=1413},{mapID=1429},{mapID=2482},{mapID=1413}}
    end,
}
local pins={[1413]={marker(601,.3,.2),marker(602,.3,.3,{isDaily=false}),marker(603,.4,.4,{isQuestStart=false}),
    marker(604,.2,.1,{inProgress=true}),marker(605,.1,.1),marker(606,.1,.1),marker(607,.1,.1),
    marker(96088,.5,.5),marker(96918,.6,.6),marker(94212,.6,.6),marker(608,.5,.4,{isHidden=true})}}
complete[605]=true; disabled[606]=true; onQuest[607]=true
C_QuestLog={
    GetNumQuestLogEntries=function() return #quests end,GetInfo=function(i) return quests[i] end,
    IsQuestFlaggedCompleted=function(id) return complete[id]==true end,
    IsQuestDisabledForSession=function(id) return disabled[id]==true end,
    IsOnQuest=function(id) return onQuest[id]==true end,
    GetQuestsOnMap=function(id) return pins[id] end,
    GetTitleForQuestID=function(id) if id==701 then return late end; return "Title "..id end,
    RequestLoadQuestByID=function(id)
        if id==701 then
            C_Timer.After(.2,function() late="Loaded title"; event("QUEST_DATA_LOAD_RESULT",701,true) end)
        end
    end,
    SetMapForQuestPOIs=function() selected=selected+1 end,
}
C_TaskQuest={GetQuestsOnMap=function(id)
    if id==1429 then return {marker(701,.18,.36),marker(601,.75,.93,{mapID=1413})} end
end}
lines[1413]={marker(601,.4,.55,{isQuestStart=false,questName="Local offer",startMapID=1413})}
C_QuestLine={
    GetAvailableQuestLines=function(id) return lines[id] or {} end,
    GetForceVisibleQuests=function(id) return id==2482 and {704} or {} end,
    GetQuestLineInfo=function(id,map) return marker(id,.11,.14,{questName="Force visible",startMapID=map}) end,
    RequestQuestLinesForMap=function(id)
        tries=tries+1
        requests[id]=(requests[id] or 0)+1
        if id==1429 then C_Timer.After(.05,function()
            lines[id]={marker(702,.66,.55,{questName="Async offer",startMapID=1429})}
            event("QUESTLINE_UPDATE",false)
        end) end
        if notify then event("QUESTLINE_UPDATE",true) end
    end,
}
local npc=805
UnitGUID=function(unit) if unit=="npc" then return "Creature-0-0-0-0-1-ABC" end end
UnitName=function(unit) if unit=="npc" then return "Camp scout" end; return "Test" end
C_GossipInfo={GetAvailableQuests=function() return {{questID=npc,title="Camp offer",frequency=1}} end}
assert(not G.active and not G.catalog)
dispatch(G.offerEvents,"GOSSIP_SHOW")
assert(not G.active and not G.catalog and ForeverSuiteBetaGuideDB.dailyPickups[805].approx)
local f=slash("daily")
assert(G.dailyScan and tries==1 and not G.dailyScan.finished)
assert(lookup(601).map==1413 and lookup(601).x==.4)
assert(lookup(805).detail:find("Camp scout") and lookup(805).progress:find("~"))
TEST.combat=true; Drain(); assert(tries==1)
TEST.combat=false; event("PLAYER_REGEN_ENABLED"); Drain()
assert(G.dailyScan.finished and requests[1413]==1 and requests[1429]==1 and requests[2482]==1)
assert(G.ctx.pickupCount==5 and #G.ctx.steps==5 and not next(G.ctx.log))
for _,id in ipairs({602,603,604,605,606,607,608,96088,96918,94212}) do assert(not lookup(id),id) end
assert(lookup(601).title=="Local offer" and lookup(601).x==.4 and lookup(601).map==1413)
assert(lookup(701).title=="Loaded title" and lookup(702).map==1429 and lookup(704).map==2482 and selected==0)
assert(f.pickups:IsShown() and f.rescan:IsEnabled())
npc=601; event("GOSSIP_SHOW"); Drain()
assert(lookup(601).x==.4 and not lookup(601).progress:find("~") and lookup(601).detail:find("Camp scout"))
print("PASS: daily offers outside the log from zone maps, async quest lines, forced pins, tasks and NPCs with exact marker priority")
quests={{questID=601,title="Local offer"}}
event("QUEST_ACCEPTED",601); Drain()
assert(lookup(601).row and G.ctx.pickupCount==4 and lookup(601).note:find("Pickup"))
f.pickups:Click(); assert(G.pickupsOnly and not lookup(601) and #G.ctx.steps==4)
f.pickups:Click(); assert(not G.pickupsOnly and lookup(601).row)
quests={}; event("QUEST_TURNED_IN",601); Drain()
assert(lookup(601).done and G.ctx.pickupCount==4 and not G.db.turned[601])
-- A daily on last reset's map is not evidence that it is available now.
day=day+86400; pins={}; lines={}; C_TaskQuest=nil; C_QuestLine=nil
G:Refresh(); Drain()
assert(not lookup(601) and not lookup(805) and G.ctx.pickupCount==0)
local old=chapter("known")
assert(old and lookup(805,old).unverified and lookup(601,old).unverified)
npc=805; event("GOSSIP_SHOW"); Drain()
assert(lookup(805) and not lookup(805).unverified and not lookup(805,chapter("known")))
G:Close()
dispatch(G.offerEvents,"QUEST_TURNED_IN",805)
slash("daily"); Drain()
assert(lookup(805).done and G.ctx.pickupCount==0)
print("PASS: daily pickup filtering, NPC before guide startup, acceptance, turn-in while closed, reset and previously seen separation")
pins[1413]={marker(900,.1,.6)}
event("QUEST_POI_UPDATE"); Drain()
assert(lookup(900).map==1413)
pins[1413]={}; event("QUEST_POI_UPDATE"); Drain()
assert(not lookup(900) and lookup(900,chapter("known")).unverified)
notify=true
C_QuestLine={GetAvailableQuestLines=function() return {} end,
    RequestQuestLinesForMap=function() tries=tries+1; event("QUESTLINE_UPDATE",true) end}
local before=tries
f.rescan:Click(); Drain()
assert(G.dailyScan.finished and tries-before<=2*#G.dailyScan.ids)
f.rescan:Click(); before=tries; slash("rep"); Drain(); assert(not G.dailyScan and tries==before)
slash("daily"); before=tries; slash("guide off"); Drain(); assert(tries==before and not G.dailyScan)
print("PASS: live map invalidation, bounded refresh, combat pause, no map selection, scan cancellation on close and tab switches")
pins[1413]={{questID=901,x=.3,y=.2,isQuestStart=true,frequency=1},
    {questID=902,x=.1,y=.2,isQuestStart=false,frequency=1}}
C_QuestLine=nil
slash("daily"); Drain()
assert(lookup(901) and lookup(901).pickup and not lookup(902))
G:Close()
print("PASS: explicit daily frequency on a start pin works without the legacy daily flag")
