local G=ForeverSuiteBeta.Guide
local session=G.db
local previous,previousWeekly=G.RememberDaily,G.RememberWeekly
local calls,weeklies,positions,actions={},{},0,0
function G:RememberDaily(id,offer)
    calls[#calls+1]={id=id,offer=offer}
end
function G:RememberWeekly(id,offer)
    weeklies[#weeklies+1]={id=id,offer=offer}
end
local function noAction() actions=actions+1 end
local guid="Creature-0-0-0-0-1-ABC"
UnitGUID=function(unit) assert(unit=="npc"); return guid end
UnitName=function(unit) assert(unit=="npc"); return "Quartermaster" end
Enum={QuestFrequency={Daily=1,Weekly=2,ResetByScheduler=3}}
C_Map={
    GetBestMapForUnit=function(unit) assert(unit=="player"); return 1413 end,
    GetPlayerMapPosition=function(id,unit)
        assert(id==1413 and unit=="player"); positions=positions+1
        return {GetXY=function() return .41,.52 end}
    end,
}
C_QuestLog={GetTitleForQuestID=function(id) return "Quest "..id end}
local secret={}
issecretvalue=function(value) return value==secret end
local offers={
    {questID=112,title="First",frequency=1},
    {questID=113,title="Weekly",frequency=2},
    {questID=114,title="Scheduled",frequency=3},
    {questID=115,title="Daily Delivery",frequency=0,repeatable=true},
    {questID=116,title="No flag",repeatable=true},
    {questID=112,title="Duplicate",frequency=1},
    {questID=113,title="Weekly duplicate",frequency=2},
    {questID=117,title="Second",frequency=1,isTrivial=true},
    {questID=0,frequency=1},{questID=1.5,frequency=1},secret,
    {questID=secret,frequency=1},{questID=118,frequency=secret},
}
C_GossipInfo={GetAvailableQuests=function() return offers end,SelectAvailableQuest=noAction,GetActiveQuests=noAction}
AcceptQuest=noAction; SelectAvailableQuest=noAction
assert(G:ObserveOffer("GOSSIP_SHOW")==3 and #calls==2 and #weeklies==1 and positions==1)
assert(calls[1].id==112 and calls[2].id==117 and calls[1].offer.title=="First" and calls[2].offer.title=="Second")
assert(weeklies[1].id==113 and weeklies[1].offer.title=="Weekly")
for _,row in ipairs({calls[1],calls[2],weeklies[1]}) do
    local v=row.offer
    assert(v.map==1413 and v.x==.41 and v.y==.52 and v.approx and v.source=="npc" and v.npc=="Quartermaster")
end
offers={{questID=119,title=secret,frequency=1}}
assert(G:ObserveOffer("GOSSIP_OPTIONS_REFRESHED")==1 and calls[3].offer.title=="Quest 119")
offers={{questID=120,title="Only weekly",frequency=2}}
assert(G:ObserveOffer("GOSSIP_SHOW")==1 and weeklies[2].id==120 and positions==3)
C_GossipInfo.GetAvailableQuests=function() error("unavailable") end
assert(G:ObserveOffer("GOSSIP_SHOW")==0)
print("PASS: daily and weekly offers deduplicated per conversation, no action and one approximate location per batch")

GetNumAvailableQuests=function() return 3 end
GetAvailableQuestInfo=function(i) return false,i==1 and 2 or 1,false,false,200+i end
GetAvailableTitle=function(i) return "Local "..i end
assert(G:ObserveOffer("QUEST_GREETING")==3)
assert(weeklies[3].id==201 and weeklies[3].offer.title=="Local 1")
assert(calls[4].id==202 and calls[4].offer.title=="Local 2" and calls[5].id==203)
GetNumAvailableQuests=function() return 99999 end
assert(G:ObserveOffer("QUEST_GREETING")==0)
GetQuestID=function() return 401 end
GetTitleText=function() return "Direct" end
QuestIsDaily=function() return 1 end
assert(G:ObserveOffer("QUEST_DETAIL",0)==1 and calls[6].id==401 and calls[6].offer.title=="Direct")
assert(G:ObserveOffer("QUEST_DETAIL",52)==0 and G:ObserveOffer("QUEST_DETAIL",secret)==0)
guid="Player-1"
assert(G:ObserveOffer("QUEST_DETAIL")==0)
guid=nil
assert(G:ObserveOffer("QUEST_DETAIL")==0)
guid="Creature-9"
QuestIsFromAreaTrigger=function() return true end
assert(G:ObserveOffer("QUEST_DETAIL")==0)
QuestIsFromAreaTrigger=nil; QuestIsWeekly=function() return true end
GetQuestID=function() return 402 end
assert(G:ObserveOffer("QUEST_DETAIL")==1 and weeklies[4].id==402 and #calls==6)
QuestIsWeekly=function() return 1 end; QuestIsDaily=nil
assert(G:ObserveOffer("QUEST_DETAIL",52)==0 and G:ObserveOffer("QUEST_DETAIL")==1 and weeklies[5].id==402)
QuestIsWeekly=nil; QuestIsDaily=function() return false end
assert(G:ObserveOffer("QUEST_DETAIL")==0)
QuestIsDaily=function() return true end
C_Map=nil
assert(G:ObserveOffer("QUEST_DETAIL")==1 and calls[7].offer.npc=="Quartermaster" and not calls[7].offer.map)
assert(G:ObserveOffer("QUEST_COMPLETE")==0 and #calls==7 and #weeklies==5 and actions==0 and G.db==session)
G.RememberDaily,G.RememberWeekly=previous,previousWeekly
print("PASS: greeting and direct offers, weekly precedence, missing map, protected values, item and remote offers excluded")
