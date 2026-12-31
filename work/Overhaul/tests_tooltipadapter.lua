local C=FS.Compatibility
local resolve=C.featureSwitches
local ratings=resolve.ratings.RatingBuster
local prices=resolve.prices.AuctionDB
local meter=resolve.meter["R-CombatMeter"]
local function check(d,scope,ref,key,off,reload)
    assert(d.scope==scope and d.reload==reload and #d.fields==1)
    local f=d.fields[1]
    assert(f.ref==ref and f.key==key and f.off==off)
    return d
end
local function unavailable(resolver)
    local d,why=resolver()
    assert(d==nil and type(why)=="string" and #why>0)
end
local cleared=0
local global={calcDiff=true,calcSum=true}
RatingBuster={db={global=global,profile={showRatings=true}},ClearCache=function(self)
    assert(self==RatingBuster)
    cleared=cleared+1
end}
local d=check(ratings(),"account",global,"calcDiff",false,false)
assert(global.calcDiff and cleared==0)
global.calcDiff=false; assert(d.after(true) and cleared==1)
global.calcDiff=true; assert(d.after(false) and cleared==2)
assert(global.calcSum and RatingBuster.db.profile.showRatings)
RatingBuster.ClearCache=nil
check(ratings(),"account",global,"calcDiff",false,true)
global.calcDiff="yes"; unavailable(ratings)
RatingBuster=nil; unavailable(ratings)

local settings={tooltip=true,autoScan=true}
AuctionDBForeverSaved={settings=settings}
AuctionDB={db=settings}
check(prices(),"account",settings,"tooltip",false,false)
assert(settings.tooltip and settings.autoScan)
AuctionDB.db={tooltip=true}
unavailable(prices)
AuctionDB.db=settings; settings.tooltip=nil
unavailable(prices)
assert(settings.tooltip==nil and settings.autoScan)

local raid={hidden=false,windows={{rows=4}}}
local solo={windows={{rows=8}}}
local original=UnitFullName
UnitFullName=function() return "Lyra","MoonRealm" end
local key="Lyra - MoonRealm"
RCombatMeterProfiles={active={[key]="Raid"},profiles={Raid=raid,Solo=solo}}
d=check(meter(),"profile",raid,"hidden",true,true)
assert(d.identity=="Raid" and raid.hidden==false)
RCombatMeterProfiles.active[key]="Solo"
d=check(meter(),"profile",solo,"hidden",true,true)
assert(d.identity=="Solo" and d.fields[1].allowNil and solo.hidden==nil)
assert(raid.hidden==false and raid.windows[1].rows==4)
solo.windows={}; unavailable(meter)
RCombatMeterProfiles.active[key]="Missing"; unavailable(meter)
UnitFullName=original
print("PASS: verified RatingBuster, AHDB and R-CombatMeter scopes, profile selection, cache refresh and unsupported settings")
