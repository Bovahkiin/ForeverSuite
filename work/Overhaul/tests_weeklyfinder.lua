local G,slash=FS.Guide,SlashCmdList.FOREVERSUITEBETA
local function dispatch(f,...) f:GetScript("OnEvent")(f,...) end
local function event(...) dispatch(G.events,...); Drain() end
local function step(id,chapter)
    for _,c in ipairs(G.ctx.chapters) do
        if c.id==(chapter or "weekly") then
            for _,s in ipairs(c.steps) do
                if s.questID==id or s.key==id then return s end
            end
        end
    end
end
local function pin(id,x,y,extra)
    local v={questID=id,x=x,y=y,isQuestStart=true,inProgress=false}
    for key,value in pairs(extra or {}) do v[key]=value end
    return v
end
local now=1800000000
local day,week=now+3600,now+90000
GetServerTime=function() return now end
C_DateAndTime={
    GetSecondsUntilDailyReset=function() return day-now end,
    GetSecondsUntilWeeklyReset=function() return week-now end,
}
UnitLevel=function() return 60 end
UnitGUID=function(unit) if unit=="npc" then return "Creature-0-0-0-0-1-ABC" end end
UnitName=function(unit) return unit=="npc" and "Camp scout" or "Test" end
C_Map={
    GetBestMapForUnit=function() return 1413 end,
    GetPlayerMapPosition=function() return {x=.414,y=.528} end,
    GetMapInfo=function(id) return {mapID=id,name="Map "..id} end,
    GetMapChildrenInfo=function() return {{mapID=1413},{mapID=1434},{mapID=1446}} end,
}
local log,pins,lines={},{},{}
C_QuestLog={
    GetNumQuestLogEntries=function() return #log end,GetInfo=function(i) return log[i] end,
    GetQuestsOnMap=function(id) return pins[id] end,
    GetTitleForQuestID=function(id) return "Title "..id end,
    IsQuestFlaggedCompleted=function(id) return id==71006 end,
    IsQuestDisabledForSession=function(id) return id==71007 end,
    IsOnQuest=function(id) return id==71008 end,
}
C_QuestLine={GetAvailableQuestLines=function(map) return lines[map] end}
local offers={{questID=71001,title="Daily",frequency=1},{questID=71002,title="Weekly",frequency=2}}
C_GossipInfo={GetAvailableQuests=function() return offers end}
dispatch(G.offerEvents,"GOSSIP_SHOW")
assert(not G.active and not G.catalog and ForeverSuiteBetaGuideDB.dailyPickups[71002].weekly)
local f=slash("weekly"); Drain()
assert(G.ctx.chapter.id=="weekly" and not next(G.ctx.log))
assert(G.ctx.weeklyCount==1 and G.ctx.pickupCount==1)
assert(step(71001,"daily").pickup and not step(71001) and not step(71002,"daily"))
assert(step(71002).pickup and step(71002).approx and step(71002).detail:find("Camp scout"))
assert(step("demand") and step("honor") and not step(96075) and not step(96912))
assert(f.pickups:IsShown() and f.rescan:IsEnabled())
f.pickups:Click()
assert(G.weeklyOnly and not G.pickupsOnly and #G.ctx.steps==1 and G.ctx.steps[1].questID==71002)
f.pickups:Click()
assert(not G.weeklyOnly and step("honor") and step("demand"))
print("PASS: empty log, mixed NPC offers before opening the guide, weekly pickup filter and unconfirmed rotations")

-- A known weekly can have a plain start pin. Neither objectives nor unrelated
-- normal quests are evidence of an available weekly.
pins[1413]={pin(71002,.30,.40),pin(71003,.10,.80,{isDaily=true}),pin(71004,.20,.20),
    pin(96076,.40,.50,{isQuestStart=false}),pin(96087,.21,.33,{inProgress=true}),
    pin(96088,.81,.19,{isHidden=true}),pin(71006,.30,.40,{frequency=2}),
    pin(71007,.30,.40,{frequency=2}),pin(71008,.30,.40,{frequency=2})}
pins[1434]={pin(96075,.28,.75,{isDaily=true}),pin(71002,.70,.80,{mapID=1413})}
lines[1413]={pin(71002,.36,.48,{startMapID=1413,questName="Local weekly"})}
lines[1446]={pin(96912,.52,.27,{startMapID=1446})}
event("QUEST_POI_UPDATE")
assert(G.ctx.weeklyCount==3 and G.ctx.pickupCount==2 and step(71003,"daily").pickup)
assert(step(96075).map==1434 and step(96912).map==1446 and not step("demand") and not step("honor"))
for _,id in ipairs({71003,71004,96076,96087,96088,71006,71007,71008}) do assert(not step(id),id) end
event("GOSSIP_SHOW")
local localOffer=step(71002)
assert(localOffer.map==1413 and localOffer.x==.36 and localOffer.y==.48 and not localOffer.approx)
assert(localOffer.detail:find("Camp scout") and not step(96075,"daily") and not step(96912,"daily"))
print("PASS: weekly quest starts, blocked quests, exact zone coordinates preferred over duplicate pins and NPC estimates")

-- A daily reset must leave the NPC's weekly offer intact even if its pin disappears.
now=day+1; day=day+86400
pins[1413]={}; pins[1434]={pin(96075,.28,.75)}; lines[1413]={}
G:Refresh(); Drain()
assert(G.ctx.weeklyCount==3 and step(71002).pickup and G.ctx.pickupCount==0)
assert(step(71001,"known").unverified and not step(71002,"known"))
log={{questID=96075,title="Contract"}}
f.pickups:Click(); assert(G.weeklyOnly)
event("QUEST_ACCEPTED",1,96075)
assert(not G.weeklyOnly)
assert(step(96075).row and G.ctx.weeklyCount==2)
f.pickups:Click(); assert(not step(96075) and step(96912).pickup)
f.pickups:Click()
log={}; event("QUEST_TURNED_IN",96075)
pins[1434]={pin(96076,.28,.75)}
event("QUEST_POI_UPDATE")
assert(step(96075).done and not step(96076) and not G.db.turned[96075])
event("QUEST_TURNED_IN",96912)
lines[1446]={pin(96913,.52,.27)}
event("QUEST_POI_UPDATE")
assert(step(96912).done and step(96913).pickup and G.ctx.weeklyCount==2)
print("PASS: independent daily reset, active and completed weekly filtering, one dungeon contract and PvP catch-up")

-- Learn a new weekly from the log. Only a later start marker confirms an offer.
log={{questID=71005,title="New weekly",frequency=2}}
event("QUEST_LOG_UPDATE")
assert(step(71005).row and G.db.dailyPickups[71005].weekly)
log={}; event("QUEST_REMOVED",71005)
assert(not step(71005))
pins[1413]={pin(71005,.53,.49),pin(71009,.30,.40,{frequency=2}),pin(71010,.32,.50,{isWeekly=true})}
event("QUEST_POI_UPDATE")
assert(step(71005).pickup and step(71005).x==.53 and not step(71005,"daily"))
assert(step(71009).pickup and step(71010).pickup)
now=week+1; week=week+604800; day=day+86400
pins,lines={},{}
G:Refresh(); Drain()
assert(G.ctx.weeklyCount==0 and not step(71002) and not step(71005))
assert(step(71002,"knownWeekly").unverified and step(71005,"knownWeekly").unverified)
assert(not step(71002,"known") and step("demand") and step("honor"))
pins[1434]={pin(96076,.28,.75)}; pins[1446]={pin(96912,.52,.27)}
event("QUEST_POI_UPDATE")
assert(step(96076).pickup and not step(96912) and G.ctx.weeklyCount==1)
offers={{questID=71002,title="Weekly",frequency=2}}
event("GOSSIP_SHOW")
assert(step(71002).pickup and not step(71002,"knownWeekly"))
G:Close()
dispatch(G.offerEvents,"QUEST_TURNED_IN",71002)
slash("weeklies"); Drain()
assert(G.ctx.chapter.id=="weekly" and step(71002).done and G.ctx.weeklyCount==1)
-- If different maps report competing rotations, wait for the actual NPC.
pins[1434]={pin(96087,.28,.75),pin(96088,.28,.75)}
event("QUEST_POI_UPDATE")
assert(step("demand") and not step(96087) and not step(96088))
offers={{questID=96088,title="Titan Relics",frequency=0}}
event("GOSSIP_SHOW")
assert(step(96088).pickup and not step(96087) and not step("demand"))
G:Close()
print("PASS: learned weekly classification, stale locations, new rotation, saved PvP stage and closed-guide turn-ins")
