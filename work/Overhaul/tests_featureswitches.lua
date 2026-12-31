local c=FS.Compatibility
local live={Questie=true,NQT=true}
local enabled={BetterVendorPrice=true}
local flagWrites,reloads=0,0
C_AddOns.IsAddOnLoaded=function(name) return live[name]==true end
C_AddOns.DoesAddOnExist=function(name) return live[name] or enabled[name]~=nil end
C_AddOns.GetAddOnEnableState=function(name) return (enabled[name]==true or enabled[name]==nil and live[name]) and 2 or 0 end
C_AddOns.GetNumAddOns=function() return 1 end
C_AddOns.GetAddOnInfo=function() return "BetterVendorPrice","","",true,nil,"INSECURE" end
C_AddOns.GetAddOnDependencies=function() end
local function flag(name,who,value)
    assert(name=="BetterVendorPrice" and who==UnitName("player") and not TEST.combat)
    enabled[name]=value; flagWrites=flagWrites+1
end
C_AddOns.EnableAddOn=function(n,w) flag(n,w,true) end
C_AddOns.DisableAddOn=function(n,w) flag(n,w,false) end
FS.RequestReload=function() reloads=reloads+1 end
local function review(key,index)
    c:ShowConflicts(false,key)
    local f=c.conflictWindow
    assert(f.list[f.index].key==key,key)
    f.rows[index]:Click(); assert(f.apply:IsEnabled(),f.status:GetText())
    f.apply:Click(); assert(f.confirm and f.review and #f.review.steps>0,key)
    return f
end
local function reloaded()
    c.featureReload={}; c:SyncConflicts()
end
FS.db.setup.completed=true
local old={trackerEnabled=true,mapIcons=true}
Questie={db={keys={profile="Leveling"},profile=old}}
AutoTrackDB={enabled=true,questHUDEnabled=true}
c:Data().conflicts={tracker="ForeverSuite"}
c:SyncConflicts(); assert(c.conflictIndex.tracker.pending and old.trackerEnabled)
local f=review("tracker",1)
assert(f.status:GetText():find("Leveling") and f.status:GetText():find("ALL characters") and old.trackerEnabled)
Questie.db.keys.profile="Dungeon"; f.apply:Click()
assert(not f.confirm and old.trackerEnabled and AutoTrackDB.questHUDEnabled and reloads==0)
Questie.db.keys.profile="Leveling"
f=review("tracker",1)
TEST.combat=true; f.apply:Click(); TEST.combat=false
assert(old.trackerEnabled and AutoTrackDB.questHUDEnabled and reloads==0)
f.apply:Click()
assert(not old.trackerEnabled and old.mapIcons and not AutoTrackDB.questHUDEnabled and AutoTrackDB.enabled)
assert(reloads==1 and not FS.modules.Quests:TrackerEnabled() and c.conflictIndex.tracker.reload)
reloaded()
assert(FS.modules.Quests:TrackerEnabled() and not c:PendingConflict() and c.conflictIndex.tracker.owned.Questie)
Questie.db.keys.profile="Other"; Questie.db.profile={trackerEnabled=false}
c:SyncConflicts(); assert(not c.conflictIndex.tracker.owned.Questie)
Questie.db.keys.profile="Leveling"; Questie.db.profile=old
f=review("tracker",2); assert(f.status:GetText():find("Restore")); f.apply:Click()
assert(old.trackerEnabled and AutoTrackDB.questHUDEnabled and reloads==2)
reloaded()
assert(not FS.modules.Quests:TrackerEnabled() and not c:PendingConflict() and flagWrites==0)
print("PASS: verified Questie and NQT switches, profile changes, combat lock, reload and restore")
live.Questie=nil; live.NQT=nil
local a={fast=true,bopSolo=true,enabled=true}
local m={fastLoot=true,autoRepair=true}
local settings={modules={loot=a}}
AllInOneForeverDB={settings=settings}
AllInOne={settings=settings,modules={loot={enabled=true,db=a}}}
MurgleDB={lootVendors=m}
Murgle={LootVendors={ApplyAll=function() return m.fastLoot end}}
live.AllInOneForever=true;live.Murgle=true
FS.db.loot.fast=true
f=review("fast",1); f.apply:Click()
assert(a.fast and m.fastLoot and not c:Data().conflicts.fast and not f.confirm)
Murgle.LootVendors.ApplyAll=function() return true end
f=review("fast",1); f.apply:Click()
assert(not a.fast and not m.fastLoot and a.bopSolo and a.enabled and m.autoRepair and not c.featureOff.fast)
assert(c:Data().conflicts.fast=="ForeverSuite" and not c:PendingConflict() and reloads==2)
f=review("fast",2); f.apply:Click()
assert(a.fast and m.fastLoot and c.featureOff.fast and reloads==2)
print("PASS: multiple addon handoff rolls back failed refreshes and preserves unrelated options")
live.RatingBuster=true
local rb={calcDiff=true,calcSum=true}
RatingBuster={db={global=rb},ClearCache=function() end}
FS.db.gearAdvisor.ratingChanges=true
f=review("ratings",1)
RatingBuster.db.global={calcDiff=true,calcSum=true}; f.apply:Click()
assert(rb.calcDiff and RatingBuster.db.global.calcDiff and not f.confirm)
RatingBuster.db.global=rb
f=review("ratings",1); f.apply:Click()
assert(not rb.calcDiff and rb.calcSum and not c:PendingConflict())
FS.db.gearAdvisor.ratingChanges=false; c:SyncConflicts()
assert(c.conflictIndex.ratings.restoreOnly)
f=review("ratings",2); f.apply:Click()
assert(rb.calcDiff and not FS.db.gearAdvisor.ratingChanges and flagWrites==0)
print("PASS: external table replacement invalidates confirmation, restore possible after disabling FS2 setting")
live.BetterVendorPrice=true; FS.db.qol.stackPrices=true
f=review("stack",1)
assert(flagWrites==0 and f.status:GetText():find("ENTIRE"))
f.apply:Click(); assert(flagWrites==1 and not enabled.BetterVendorPrice and c.featureOff.stack)
live.BetterVendorPrice=nil; reloaded()
assert(c.conflictIndex.stack and not c.featureOff.stack)
f=review("stack",2); f.apply:Click()
assert(flagWrites==2 and enabled.BetterVendorPrice and reloads==4)
live.BetterVendorPrice=true; reloaded()
assert(c.featureOff.stack and not c:PendingConflict())
print("PASS: explicit character-only Better Vendor Price exception, reload and re-enable")
