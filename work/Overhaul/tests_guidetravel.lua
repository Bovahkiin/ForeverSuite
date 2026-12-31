local G,M=FS.Guide,FS.modules.Map
local writes,clears,native=0,0
local function vec(x,y) return {GetXY=function() return x,y end} end
local function pin(map,x,y) return {uiMapID=map,position=vec(x,y)} end
local taxi={
    {nodeID=1,position=vec(.11,.2),name="West Camp, Zone",isUndiscovered=false,faction=0},
    {nodeID=2,position=vec(.88,.2),name="East Camp, Zone",isUndiscovered=false,faction=1},
}
C_Map={GetBestMapForUnit=function() return 12 end,GetPlayerMapPosition=function() return vec(.1,.2) end,
    GetMapWorldSize=function() return 4000,3000 end,GetMapInfo=function() return {name="Zone"} end,
    GetUserWaypoint=function() return native end,ClearUserWaypoint=function() native=nil; clears=clears+1 end,
    SetUserWaypoint=function(p) native=p; writes=writes+1 end}
UiMapPoint={CreateFromCoordinates=pin}
C_QuestLog={GetNumQuestLogEntries=function() return 0 end,
    GetNextWaypoint=function(id) if id==50 then return 12,.7,.5 end end}
C_TaxiMap={GetTaxiNodesForMap=function() return taxi end}
local function context() return {map=12,x=.1,y=.2,faction="Horde",db={}} end
local step={key="zone-east",title="East Camp",map=12,x=.9,y=.2,questID=50}
local function hint() return G:TravelHint(context(),step) end
GetBindLocation=function() return "East Camp" end
local count=0
C_Item=C_Item or {}
C_Item.GetItemCount=function(id) assert(id==6948); return count end
C_Item.GetItemCooldown=function() return 0,0,true end
assert(hint():find("West Camp to East Camp"))
taxi[2].isUndiscovered=true; assert(not hint():find("flight"))
taxi[2].isUndiscovered=false; taxi[2].faction=2; assert(not hint():find("flight"))
taxi[2].faction=1; count=1; assert(hint():find("Hearthstone"))
C_Item.GetItemCooldown=function() return GetTime(),120,true end
assert(hint():find("flight"))
CreateVector2D=vec
C_Map.GetWorldPosFromMapPos=function(map,p) return map,p end
step.map=15; assert(not hint():find("flight") and hint():find("90.0, 20.0",1,true))
step.map=12; step.x=.1; assert(hint():find("destination"))
step.x=.9
assert(not G:TravelHint(context(),{map=12,x=5,y=-1}))
assert(writes==0 and clears==0)
print("PASS: guide travel checks walking distance, flight discovery, faction, continent and hearth cooldown")

local ctx=context()
local compat=FS.Compatibility:Data()
FS.db.map.navigation=true; FS.db.map.nativeWaypoint=true; FS.db.map.autoQuest=false
M:NormalizeSettings()
compat.waypoints="TomTom"
assert(not G:Navigate(ctx,step,true) and not M.manualTarget and writes==0)
compat.waypoints="ForeverSuite"
FS.Extensions.queueActive=true; assert(not G:Navigate(ctx,step,true) and FS.Extensions.queueActive)
FS.Extensions.queueActive=false
TEST.combat=true; assert(not G:Navigate(ctx,step,true) and writes==0); TEST.combat=false
native=pin(12,.6,.7); assert(not G:Navigate(ctx,step,true) and writes==0 and clears==0)
native=nil; assert(G:Navigate(ctx,step,false) and writes==1 and M.manualTarget)
assert(G:Navigate(ctx,step,false) and writes==1)
local foreign=pin(12,.7,.8); native=foreign
assert(not G:Navigate(ctx,step,false) and native==foreign and clears==0 and writes==1)
native=nil; assert(G:Navigate(ctx,step,true) and writes==2)
M:SetNavigation({map=step.map,x=step.x,y=step.y,name="My pin"})
G:StopNavigation()
assert(M.manualTarget.name=="My pin" and native)
assert(not G:Navigate(ctx,step,true) and M.manualTarget.name=="My pin")
M:ClearNavigation(); assert(G:Navigate(ctx,step,true))
M:ClearNavigation()
assert(not G:Navigate(ctx,step,false) and not M.manualTarget)
assert(G:Navigate(ctx,{key="quest",questID=50,title="Quest"},false))
assert(M.manualTarget.x==.7 and M.manualTarget.y==.5)
G:StopNavigation(); assert(not M.manualTarget and not native)
FS.db.map.navigation=false; assert(not G:Navigate(ctx,step,true) and not FS.db.map.navigation)
print("PASS: guide navigation respects provider, combat, route queue, map pins, manual dismissals and quest fallback")

G:StopGroup()
local sent,updates,registrations={},0,0
local original=G.QueueUpdate
G.QueueUpdate=function() updates=updates+1 end
local raid,instance=false,false
IsInRaid=function() return raid end
LE_PARTY_CATEGORY_INSTANCE=2
IsInGroup=function(category) return category==2 and instance end
TEST.units.party1={name="Iris"}
UnitFullName=function(unit) return UnitName(unit),"Test Realm" end
UnitIsGroupLeader=function(unit) return unit=="party1" end
local tag="FS2Guide1"
C_ChatInfo={RegisterAddonMessagePrefix=function(p) assert(p==tag); registrations=registrations+1; return 0 end,
    SendAddonMessage=function(p,body,channel,target)
        assert(not TEST.combat and ctx.db.share and p==tag and #body<=130)
        if body=="H" then assert(channel=="PARTY" and not target)
        else assert(channel=="WHISPER" and target=="Iris-TestRealm" and not body:find("East")) end
        sent[#sent+1]=body; return 0
    end}
ctx.byID={[50]={details={{have=2,need=4}}}}
local list={step,step,{questID=99}}
local function update() G:UpdateGroup(ctx,list) end
local e=G.groupEvents
local function event(key,...) e:GetScript("OnEvent")(e,key,...) end
local function receive(body,sender,channel)
    event("CHAT_MSG_ADDON",tag,body,channel or "WHISPER",sender or "Iris-TestRealm")
end
update(); assert(#sent==0 and registrations==0)
ctx.db.share=true
raid=true; update(); assert(#sent==0)
raid=false; instance=true; update(); assert(#sent==0)
instance=false; update(); update()
assert(registrations==1 and #sent==1 and sent[1]=="H")
receive("H","Other-TestRealm","PARTY")
receive("D50:50=10",nil,"PARTY")
receive("D50:50=101"); receive("D50:50=10,50=60"); receive("D50:50=2,|cffFF0000")
assert(updates==0 and #sent==1 and not G:GroupHint(ctx,step))
receive("H",nil,"PARTY"); receive("H",nil,"PARTY")
assert(#sent==2 and sent[2]=="D0:50=50")
receive("D50:50=20")
local text,boost=G:GroupHint(ctx,step)
assert(text:find("Help party") and boost==15 and updates==1 and #sent==2)
TEST.now=TEST.now+1
receive("D0:50=90")
text,boost=G:GroupHint(ctx,step)
assert(text:find("Catch up") and boost>0 and boost<15 and updates==2)
assert(not G:GroupHint(ctx,{questID=99}))
TEST.combat=true; update(); receive("H",nil,"PARTY")
assert(#sent==2 and not G:GroupHint(ctx,step))
TEST.combat=false
TEST.now=TEST.now+4
ctx.byID[50].complete=true; update()
assert(#sent==3 and sent[3]=="D0:50=100")
ctx.byID[50].complete=false; update(); assert(#sent==3)
ctx.db.share=false; update(); Drain()
assert(#sent==3 and not e.events.CHAT_MSG_ADDON and not G:GroupHint(ctx,step))
ctx.db.share=true; update(); receive("D50:50=25")
assert(G:GroupHint(ctx,step))
TEST.now=TEST.now+80; assert(not G:GroupHint(ctx,step))
event("GROUP_ROSTER_UPDATE")
assert(not G:GroupHint(ctx,step))
G:StopGroup(); G.QueueUpdate=original
print("PASS: guide sharing requires consent and membership, sends bounded private progress, expires and helps party catch up")
