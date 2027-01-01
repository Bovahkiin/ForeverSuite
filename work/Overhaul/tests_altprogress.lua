local A,G,H,W=FS.Alts,FS.Guide,FS.Hub,FS.modules.Workbench
local now=1800000000
local day,week=now+300,now+86400
time=function() return now end
GetServerTime=time
GetQuestResetTime=nil
C_DateAndTime={
    GetSecondsUntilDailyReset=function() return day-now end,
    GetSecondsUntilWeeklyReset=function() return week-now end,
}
UnitName=function() return "Here" end
GetNormalizedRealmName=function() return "Realm" end
ForeverSuiteGuideDB={}
local db=G:Settings()
assert(H:RecordIdentity())
local rec=H:Characters()["Here-Realm"]
local function status()
    local rows=W:AltTrackerRows()
    for _,row in ipairs(rows) do
        if row.record==rec then return row.detailLine end
    end
    error("Missing alt row")
end
assert(status():find("Daily turn-ins | unknown",1,true))
local ctx={db=db,byID={[90001]={title="Private quest",frequency=1}}}
assert(G:DailyEvent(ctx,"QUEST_TURNED_IN",90001))
assert(rec.dailyTurnIns.count==1 and rec.dailyTurnIns.reset==G:DailyResetKey())
assert(status():find("Daily turn-ins | 1 confirmed",1,true))
assert(not status():find("Private quest",1,true))
local original=rec.dailyTurnIns
now=now+10
assert(G:DailyEvent(ctx,"QUEST_TURNED_IN",90001))
assert(rec.dailyTurnIns==original and original.time==now-10)
-- With the guide closed the passive observer uses the same completion path.
G.offerEvents:GetScript("OnEvent")(G.offerEvents,"QUEST_TURNED_IN",96088)
assert(status():find("Weekly turn-ins | 1 confirmed",1,true))
local weekly=rec.weeklyTurnIns
for _,entry in ipairs({original,weekly}) do
    for key in pairs(entry) do assert(key=="time" or key=="count" or key=="reset") end
end
local profiles=FS.modules.Profiles
for _,code in ipairs({profiles:Export(),profiles:ExportCommunity("Test","","",FS.version)}) do
    assert(not code:find("Private quest",1,true) and not code:find("dailyTurnIns",1,true))
    assert(not code:find("weeklyTurnIns",1,true))
end
print("PASS: Alt Manager shows unique confirmed daily and weekly counts without sharing quest data or refreshing old timestamps")

local dates=C_DateAndTime
C_DateAndTime=nil
A:RefreshCurrent()
assert(status():find("Daily turn-ins | unknown",1,true) and status():find("Weekly turn-ins | unknown",1,true))
assert(rec.dailyTurnIns==original and rec.weeklyTurnIns==weekly)
C_DateAndTime=dates
now=day+1
day=day+86400
assert(status():find("Daily turn-ins | unknown",1,true) and status():find("Weekly turn-ins | 1 confirmed",1,true))
H.locked=true
assert(G:DailyEvent(ctx,"QUEST_TURNED_IN",90001))
assert(rec.dailyTurnIns==original)
H.locked=false
FS.databaseReadOnly=true
A:RefreshCurrent()
assert(rec.dailyTurnIns==original)
FS.databaseReadOnly=false
TEST.combat=true
A:RefreshCurrent()
assert(rec.dailyTurnIns==original)
TEST.combat=false
db.schemaVersion=99
A:RefreshCurrent()
assert(rec.dailyTurnIns==original and db.schemaVersion==99)
db.schemaVersion=nil
G.readOnly=true
A:RefreshCurrent()
assert(rec.dailyTurnIns==original)
G.readOnly=nil
A:RefreshCurrent()
assert(rec.dailyTurnIns~=original and rec.dailyTurnIns.reset==G:DailyResetKey())
local confirmed=rec.dailyTurnIns
local scratch={db={},byID={[12345]={title="Private other",frequency=1}}}
assert(G:DailyEvent(scratch,"QUEST_TURNED_IN",12345))
assert(rec.dailyTurnIns==confirmed)
now=week+1
week=week+604800
assert(status():find("Weekly turn-ins | unknown",1,true))
print("PASS: distinct daily and weekly reset boundaries, missing clock, combat, read-only data and isolated guide contexts")
