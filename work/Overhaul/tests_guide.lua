local G,slash=FS.Guide,SlashCmdList.FOREVERSUITEBETA
assert(not G.active and not G.events and not G.catalog and not ForeverSuiteBetaGuideCatalog and not ForeverSuiteBetaGuideDB)
local loads,ticks,stopped=0,0,false
C_AddOns.LoadAddOn=function(name)
    if name=="ForeverSuiteBeta_GuideData" then loads=loads+1; LoadGuidePack(); return true end
end
local tick
C_Timer.NewTicker=function(seconds,callback)
    assert(seconds>=1); ticks=ticks+1; tick=callback
    return {Cancel=function() stopped=true end}
end
local level=14
UnitLevel=function() return level end
UnitClass=function() return "Hunter","HUNTER",3 end
UnitRace=function() return "Tauren","Tauren",6 end
UnitFactionGroup=function() return "Horde" end
local log={{questID=869,title="Raptor Thieves",level=13}}
local reads,cap,reset=0,20,6000
GetServerTime=function() return 100000 end
C_DateAndTime={GetSecondsUntilDailyReset=function() return reset end,GetSecondsUntilWeeklyReset=function() return 30000 end}
C_QuestLog={
    GetNumQuestLogEntries=function() reads=reads+1; return #log end,
    GetInfo=function(i) return log[i] end,
    GetQuestObjectives=function() return {{text="Raptor Head: 2 / 12",numFulfilled=2,numRequired=12}} end,
    GetMaxNumQuestsCanAccept=function() return cap end,
    GetNextWaypoint=function(id) if id==869 and not log[1].isComplete then return 1413,.53,.324 end end,
    IsQuestFlaggedCompleted=function() return false end,
}
local x,y=.52,.32
C_Map={GetBestMapForUnit=function() return 1413 end,GetPlayerMapPosition=function() return {x=x,y=y} end,
    GetMapInfo=function() return {name="The Barrens"} end,GetMapWorldSize=function() return 10000,7000 end,
    GetMapArtLayers=function() return {{layerWidth=512,layerHeight=256,tileWidth=256,tileHeight=256}} end,
    GetMapArtLayerTextures=function() return {1081,1082} end}
local function event(name,...)
    G.events:GetScript("OnEvent")(G.events,name,...)
end
local function index(id)
    for i,s in ipairs(G.ctx.steps) do if s.questID==id then return i,s end end
end
local function pick(id) G:Select((assert(index(id)))) end
TEST.combat=true; slash("guide"); assert(not G.active and loads==0)
TEST.combat=false
local f=slash("guide")
assert(loads==1 and G.active and G.catalog and f:IsShown() and G.ctx.chapter.id=="crossroads")
assert(#f.map.tiles==2 and f.map.loaded==1413 and not G.db.share and not G.db.autoPin)
-- The pointer can already be on a route pin when Essentials opens the guide.
-- WoW Forever rejects a boolean in the alpha slot of GameTooltip:SetText.
do
    local old,owner,line,shown=GameTooltip
    GameTooltip={
        SetOwner=function(_,b) owner=b end,
        IsOwned=function(_,b) return owner==b end,
        ClearLines=function() line=nil end,
        AddLine=function(_,s,r,g,b,wrap)
            assert(type(s)=="string" and r==1 and g==1 and b==1 and wrap==true)
            line=s
        end,
        Show=function() shown=true end, Hide=function() shown=false end,
    }
    local pin=f.map.dots[1]
    pin:GetScript("OnEnter")(pin)
    assert(shown and owner==pin and line==G.ctx.steps[pin.index].title)
    pin:GetScript("OnLeave")(pin)
    assert(not shown)
    f.resume:GetScript("OnEnter")(f.resume)
    assert(shown and owner==f.resume and line:find("Recheck"))
    GameTooltip=old
    print("PASS: guide pin and action help use wrapped tooltip lines with the correct arguments")
end
assert(not G.guidePin and not G.groupEvents.db and ticks==1)
pick(869)
assert(G.ctx.step.x==.53 and G.ctx.step.ratio==2/12 and G.ctx.step.row and not G.ctx.step.finished)
f.compact:Click()
local a=G.card
assert(a:IsShown() and not f:IsShown() and G.ctx.step.questID==869 and FS.Layout.targets.GuideCard.frame==a)
a.later:Click()
assert(G.ctx.step.questID~=869 and G.ctx.deferred==1)
a.back:Click(); assert(G.ctx.step.questID==869 and G.ctx.deferred==0)
local before=reads
for i=1,20 do event("QUEST_LOG_UPDATE") end
assert(reads==before)
Drain()
assert(reads==before+1)
TEST.combat=true; event("PLAYER_REGEN_DISABLED"); tick()
assert(not a.body:IsShown() and a:GetHeight()==60)
event("QUEST_LOG_UPDATE"); Drain(); assert(reads==before+1)
TEST.combat=false; event("PLAYER_REGEN_ENABLED"); Drain()
assert(a:GetHeight()==375 and a.body:IsShown() and reads==before+2)
log[1].isComplete=true
event("QUEST_WATCH_UPDATE"); Drain()
assert(G.ctx.step.action=="Turn in" and not G.db.turned[869] and not G.ctx.step.finished)
log={}; event("QUEST_REMOVED",869); Drain()
local _,offered=index(869)
assert(offered and offered.action=="Accept" and not G.db.turned[869])
log={{questID=869,title="Raptor Thieves",isComplete=true}}
event("QUEST_LOG_UPDATE"); Drain()
log={}; event("QUEST_TURNED_IN",869); Drain()
assert(not index(869) and G.db.turned[869])
a.planner:Click()
assert(f:IsShown() and not a:IsShown() and ticks==1)
f.modes[2]:Click(); level=20; event("PLAYER_LEVEL_UP"); Drain()
assert(G.ctx.mode=="dungeon" and G.ctx.chapter.id=="wailing")
local found=false
for _,s in ipairs(G.ctx.steps) do
    if s.kind=="dungeon" then found=true; break end
    assert(s.prep)
end
assert(found)
f.modes[3]:Click(); assert(G.ctx.mode=="explore")
f.modes[1]:Click(); level=14; event("PLAYER_LEVEL_UP"); Drain()
G:SetChapter(14)
assert(G.ctx.step.key=="preview" and G.ctx.chapter.max==60)
f.auto:Click(); assert(G.ctx.chapter.id=="crossroads")
f.leftPager.next:Click(); assert(f.chapters[1].index==7)
f.leftPager.prev:Click(); assert(f.chapters[1].index==1)
f.reset:Click(); assert(f.confirm:IsShown())
G:Reset(); f.confirm:Hide(); assert(G.db.turned[869])
print("PASS: live guide is lazy, persists choices, distinguishes abandonment and turn-in, defers combat and coalesces events")

log={{questID=390001,title="Daily test",frequency=1},{questID=96088,title="In Demand",frequency=2}}
slash("daily")
assert(G.ctx.step.questID==390001 and G.ctx.chapter.id=="daily")
G:Advance(true); assert(G.ctx.deferred==1)
G:SetChapter(2); assert(G.ctx.chapter.id=="weekly" and G.ctx.step.questID==96088)
G:Advance(true); assert(G.ctx.deferred==1)
reset=reset+86400; G:SetChapter(1)
assert(G.ctx.deferred==0 and G.ctx.step.questID==390001)
G:SetChapter(2); assert(G.ctx.deferred==1)
G:SetChapter(1)
table.remove(log,1); event("QUEST_TURNED_IN",390001); Drain()
assert(G.ctx.finished==1 and not G.db.turned[390001])
reset=reset+86400; G:Refresh(); assert(G.ctx.finished==0)
slash("rep"); assert(G.ctx.tab=="rep" and #G.ctx.chapters>=4)
f.chapters[2]:Click(); local rep=G.ctx.chapter.id
f.compact:Click()
slash("guide"); assert(G.db.tab=="level")
slash("step"); assert(G.card:IsShown())
slash("reputation"); assert(G.ctx.chapter.id==rep)
G:QueueUpdate(); local n=reads
f:Hide(); Drain()
assert(not G.active and not G.db.open and stopped and not G.ctx and not G.cache and reads==n)
assert(not next(FS.client.frameEvents[G.events]))
G.db.open=true
IsLoggedIn=function() return true end
G:Initialize(); assert(G.active and G.ctx.chapter.id==rep and loads==1)
slash("guide off"); assert(not G.active)
print("PASS: daily and weekly rollover, reputation resume, close cleanup, per-character login restoration")

log={{questID=869,title="Raptor Thieves",isComplete=true}}
cap=1; slash("guide")
assert(G.ctx.full and G.ctx.step.row and G.ctx.step.row.complete)
G:Close()
_G.ForeverSuiteBetaGuideCatalog=nil; G.catalog=nil; C_AddOns.LoadAddOn=nil
level=1; log={}
slash("guide"); assert(not G.catalog and G.ctx.step and G.ctx.chapter.id=="mulgore")
G:Close()
print("PASS: full quest log, optional pack unavailable and level-one fallback")
