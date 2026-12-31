local P=FS.GamePanels
local groups,pvp=P.views.Groups,P.views.Battlegrounds
local queries,told,invited,cleared,active,delisted=0,nil,nil,0,nil,0
local role={tank=true,dps=false,healer=false}
local result={searchResultID=71,partyGUID="A",name="Casual",leaderName="Alpha",numMembers=1,activityIDs={24},comment="Start at the gate"}
IsInGroup=function() return false end
C_LFGInfo={CanPlayerUseGroupFinder=function() return true end,CanPlayerUsePVP=function() return true end}
C_LFGListRoles={GetRoles=function() return role end, SetRoles=function(r) role=r; return true end}
C_PartyInfo={InviteUnit=function(name) invited=name end}
ChatFrameUtil={SendTell=function(name) told=name end}
C_LFGList={
    GetAvailableCategories=function() return {2} end,
    GetLfgCategoryInfo=function(id) assert(id==2); return {name="Dungeons"} end,
    GetAvailableActivities=function(id) assert(id==2); return {24} end,
    GetActivityInfoTable=function(id) assert(id==24); return {fullName="Keep",categoryID=2,maxNumPlayers=5} end,
    Search=function(id,_,_,_,_,_,activities) assert(id==2 and #activities==1 and activities[1]==24); queries=queries+1 end,
    GetFilteredSearchResults=function() return 1,{71} end,
    GetSearchResultInfo=function(id) assert(id==71); return result end,
    GetActiveEntryInfo=function() return active end,
    ClearCreationTextFields=function() cleared=cleared+1 end,
    CreateListing=function(args) assert(#args.activityIDs==1 and args.activityIDs[1]==24); active=args; return true end,
    RemoveListing=function() active=nil; delisted=delisted+1 end,
}
assert(P:Show("Groups"))
local c=groups.catalog
local function event(view,name)
    view.events.scripts.OnEvent(view.events,name); Drain()
end
assert(c.selected.name=="Dungeons")
c.main:Click(); assert(groups.page.key=="activities" and c.selected.name=="Keep")
c.extra:Click(); assert(groups.page.key=="results" and queries==1 and groups.finder.pending and #c.data==0)
event(groups,"LFG_LIST_SEARCH_RESULTS_RECEIVED")
assert(c.selected.name=="Alpha" and c.description:GetText():find("Start at"))
c.extra:Click(); assert(told=="Alpha")
c.main:Click(); assert(c.confirm and not invited)
result.partyGUID="B"; c.main:Click(); assert(not invited)
c.main:Click(); c.main:Click(); assert(invited=="Alpha")
c.refresh:Click(); assert(queries==2); event(groups,"LFG_LIST_SEARCH_FAILED"); assert(not c.selected)
c.refresh:Click(); event(groups,"LFG_LIST_SEARCH_RESULTS_RECEIVED"); assert(c.selected.name=="Alpha")
groups:Select("roles"); c.main:Click(); assert(role.tank and c.message:GetText():find("at least"))
c.buttons[2]:Click(); c.main:Click(); assert(role.tank and role.healer)
groups:Select("activities"); c.main:Click(); c.extra:Click(); assert(not active and cleared==0)
c.main:Click(); c.main:Click(); assert(cleared==1 and active and groups.page.key=="listing")
c.main:Click(); active.comment="Replaced"; c.main:Click(); assert(active and delisted==0)
c.main:Click(); c.main:Click(); assert(not active and delisted==1)
groups:Close(); assert(not groups.finder and not c.selected and not groups.events.events.LFG_LIST_SEARCH_RESULTS_RECEIVED)
C_LFGList=nil; assert(not P:Enabled("Groups"))

local map={name="Valley",gameType="Capture",battlegroundID=39,canEnter=true,maxPlayers=20}
local queued,port,state=nil,nil,"none"
C_PvP={
    GetBattlegroundInfo=function(i) if i==1 then return map end end,
    JoinBattlefield=function(id) queued=id end,
    GetScoreInfo=function() return {name="Scout",damageDone=4001,healingDone=41,death=0,className="Mage"} end,
}
GetNumBattlegroundTypes=function() return 1 end
GetMaxBattlefieldID=function() return 2 end
GetBattlefieldStatus=function(i) if i==1 then return state,map.name,0,false,false,"bg" end return "none" end
GetNumBattlefieldScores=function() return 1 end
GetBattlefieldTimeWaited=function() return 95000 end
GetBattlefieldEstimatedWaitTime=function() return 190000 end
GetBattlefieldPortExpiration=function() return 32000 end
AcceptBattlefieldPort=function(id,yes) assert(id==1); port=yes end
local tick,canceled
C_Timer.NewTicker=function(_,fn) tick=fn; return {Cancel=function() canceled=true end} end
assert(P:Show("Battlegrounds"))
local b=pvp.catalog
assert(b.selected.name=="Valley")
map.battlegroundID=49; b.main:Click(); assert(not queued)
TEST.combat=true; b.main:Click(); TEST.combat=false; assert(not queued)
b.main:Click(); assert(queued==49)
state="queued"; pvp:Select("queues")
assert(b.description:GetText():find("1:35") and b.description:GetText():find("3:10"))
b.main:Click(); tick(); assert(b.confirm and port==nil)
state="confirm"; b.main:Click(); assert(port==nil and b.description:GetText():find("0:32"))
b.main:Click(); assert(port==1)
state="queued"; event(pvp,"UPDATE_BATTLEFIELD_STATUS")
b.main:Click(); b.main:Click(); assert(port==false)
state="active"; event(pvp,"UPDATE_BATTLEFIELD_STATUS")
b.main:Click(); assert(pvp.page.key=="score" and canceled and b.description:GetText():find("4001"))
pvp:Close(); assert(not pvp.queueTicker and not b.data and not pvp.events.events.UPDATE_BATTLEFIELD_STATUS)
print("PASS: group activities, asynchronous results, roles, listing, contact and invite validation, PvP queue IDs, status, match acceptance and scores")
