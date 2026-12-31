local FS=ForeverSuiteBeta
local G=assert(FS.Guide)
local api={C_DateAndTime,C_QuestLog,C_Reputation,C_Item,GetServerTime,GetQuestResetTime}
local catalog,cache=G.catalog,G.cache
G.catalog,G.cache=nil,nil
local now=1700000000
local day,week=now+180,now+172800
GetServerTime=function() return now end
C_DateAndTime={
    GetSecondsUntilDailyReset=function() return day-now end,
    GetSecondsUntilWeeklyReset=function() return week-now end,
}
local flags,reps,inventory={},{},{}
C_QuestLog={
    IsQuestFlaggedCompleted=function(id) return flags[id] end,
    GetInfo=function(i) return {frequency=1,questID=i==1 and 111 or 222} end,
}
C_Reputation={
    GetFactionDataByID=function(id) return reps[id] end,
    GetNumFactions=function() return 1 end,
    GetFactionDataByIndex=function() return reps[999] end,
}
C_Item={GetItemCount=function(id,bank)
    if not bank then return inventory[id] or 0 end
    return 1000
end}
local function context(level,side)
    return {level=level,faction=side,mode="speed",log={},byID={},checked={},db={turned={}}}
end
local function rows(ctx,...)
    ctx.log={...}
    ctx.byID={}
    for _,q in ipairs(ctx.log) do ctx.byID[q.id]=q end
end
local function chapter(list,id)
    for _,c in ipairs(list) do if c.id==id then return c end end
end
local function step(c,key)
    for _,s in ipairs(c.steps) do if s.key==key then return s end end
end
local ctx=context(9,"Horde")
local chapters=G:DailyChapters(ctx)
assert(#chapters==2 and step(chapters[1],"supplies") and step(chapters[2],"preview"))
local tomorrow,sunday=G:DailyResetKey(),G:WeeklyResetKey()
now=now+11
assert(tomorrow==G:DailyResetKey() and sunday==G:WeeklyResetKey())
ctx.level=60
rows(ctx,{id=111,index=1,title="Live",details={{have=2,need=5,text="2 / 5"}}},
    {id=222,index=3,title="Turn in",frequency=1,complete=true},
    {id=333,index=2,title="Wrong index"},{id=444,title="Ordinary",frequency=0},
    {id=555,title="Scheduled",frequency=3},{id=666,title="Weekly",frequency=2},
    {id=96087,title="Contract",frequency=0})
G:DailyEvent(ctx,"PLAYER_ENTERING_WORLD")
chapters=G:DailyChapters(ctx)
local daily,weekly=chapters[1],chapters[2]
assert(#daily.steps==2 and daily.steps[1].questID==222 and daily.steps[1].done==false)
assert(daily.steps[2].ratio==.4 and daily.steps[2].progress=="2 / 5")
assert(step(weekly,"quest666") and step(weekly,"quest96087").detail:find("Gandling"))
assert(not step(weekly,"demand") and step(weekly,"honor"))
-- The same event can also win the race against the removal of its log row.
assert(G:DailyEvent(ctx,"QUEST_TURNED_IN",666))
assert(step(G:DailyChapters(ctx)[2],"quest666").done)
-- The turn-in event usually fires when the row has already left the log.
rows(ctx)
assert(G:DailyEvent(ctx,"QUEST_TURNED_IN",222))
assert(G:DailyEvent(ctx,"QUEST_TURNED_IN",96087))
assert(not G:DailyEvent(ctx,"QUEST_TURNED_IN",444))
chapters=G:DailyChapters(ctx)
assert(#chapters[1].steps==1 and step(chapters[1],"quest222").done)
assert(step(chapters[2],"quest96087").done and not step(chapters[2],"demand"))
local alt=context(60,"Horde")
assert(not step(G:DailyChapters(alt)[1],"quest222"))
rows(alt,{id=96912,title="PvP",complete=true},{id=96088,title="Relics",complete=true})
weekly=G:DailyChapters(alt)[2]
assert(step(weekly,"quest96912").map==1446 and step(weekly,"quest96088").map==1434)
assert(not step(weekly,"demand") and not step(weekly,"honor"))
now=day+1
day=day+86400
chapters=G:DailyChapters(ctx)
assert(not step(chapters[1],"quest222") and step(chapters[2],"quest96087").done)
assert(tomorrow~=G:DailyResetKey() and sunday==G:WeeklyResetKey())
week=week+604800
weekly=G:DailyChapters(ctx)[2]
assert(step(weekly,"demand") and not step(weekly,"quest96087"))
flags[96075]=true
assert(step(G:DailyChapters(ctx)[2],"demand").done)
flags[96075]=nil
local dates=C_DateAndTime
C_DateAndTime,GetQuestResetTime=nil,nil
assert(G:DailyResetKey()=="unknown" and G:WeeklyResetKey()=="unknown")
assert(G:DailyEvent(ctx,"QUEST_TURNED_IN",96088))
assert(not ctx.db.weeklyHistory.done[96088])
C_DateAndTime=dates

-- Optional future catalog entries must pass the full eligibility check.
local originalIDs,originalInfo,originalAvailable=G.DailyIDs,G.QuestInfo,G.Available
G.DailyIDs=function() return {801,802,803} end
G.QuestInfo=function(_,id) return {title="Test "..id,daily=id~=803,map=1453,x=.2,y=.3} end
G.Available=function(_,_,id) return id~=802 end
daily=G:DailyChapters(ctx)[1]
assert(#daily.steps==1 and daily.steps[1].questID==801 and daily.steps[1].map==1453)
G.DailyIDs,G.QuestInfo,G.Available=originalIDs,originalInfo,originalAvailable

-- Live standings can cross negative thresholds. Reputation routes must be
-- faction-specific, gated by level, and usable with no catalog installed.
reps[576]={reaction=3,currentReactionThreshold=-3000,nextReactionThreshold=0,currentStanding=-750,name="Local Timbermaw",isWatched=true}
reps[2587]={reaction=5,currentReactionThreshold=3000,nextReactionThreshold=9000,currentStanding=3100,name="Local Trade"}
reps[999]={reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=9500,name="Other",factionID=999}
chapters=G:ReputationChapters(ctx)
assert(chapters[1].id=="rep576" and chapters[1].title=="Local Timbermaw")
assert(chapters[1].steps[1].ratio==.75 and chapters[1].subtitle:find("2250"))
assert(chapter(chapters,"standings").steps[1].title=="Other")
assert(chapter(chapters,"rep2587") and not chapter(chapters,"rep2586"))
assert(step(chapter(chapters,"rep2587"),"receipts") and step(G:DailyChapters(ctx)[1],"receipts"))
assert(step(chapter(chapters,"rep76"),"quest7826").map==1454)
assert(not step(chapter(chapters,"rep76"),"quest7824"))
assert(step(chapter(chapters,"rep529"),"quest5405").map==1420)
local low=context(8,"Alliance")
chapters=G:ReputationChapters(low)
assert(chapter(chapters,"rep2586") and not chapter(chapters,"rep2587"))
assert(step(chapter(chapters,"rep72"),"preview") and not step(chapter(chapters,"rep72"),"quest7791"))
local advanced=context(60,"Alliance")
inventory[2592]=30
chapters=G:ReputationChapters(advanced)
assert(step(chapter(chapters,"rep72"),"quest7791").ratio==.5)
assert(step(chapter(chapters,"rep2586"),"quest98247").map==1433)
for _,id in ipairs({7791,7793,7794,7795,5401,8460,8461,8464,98247,100360}) do flags[id]=true end
advanced.checked={}
inventory[14047],inventory[21377],inventory[12843]=28,3,1
chapters=G:ReputationChapters(advanced)
assert(step(chapter(chapters,"rep72"),"cloth").ratio==1)
assert(step(chapter(chapters,"rep576"),"feathers").ratio==.6)
assert(step(chapter(chapters,"rep529"),"corruptor").ratio==1)
assert(step(chapter(chapters,"rep2586"),"quest100362"))
rows(advanced,{id=8462,title="Go north",complete=true})
local turn=step(chapter(G:ReputationChapters(advanced),"rep576"),"quest8462")
assert(turn.map==1448 and turn.y==.081 and not turn.done)
reps[576].reaction=8
chapters=G:ReputationChapters(advanced)
for _,s in ipairs(chapter(chapters,"rep576").steps) do assert(s.done) end
C_Reputation=nil
assert(chapter(G:ReputationChapters(context(60,nil)),"rep529"))
C_DateAndTime,C_QuestLog,C_Reputation,C_Item,GetServerTime,GetQuestResetTime=unpack(api,1,6)
G.catalog,G.cache=catalog,cache
