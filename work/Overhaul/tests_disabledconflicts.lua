local C=FS.Compatibility
local names={"Auctionator","AuctionDB","Baganator","Bagnon","Questie","BetterVendorPrice","ForeverFishing","Dependent"}
local flags,running,writes={},{},0
for _,name in ipairs(names) do flags[name]=0; running[name]=true end
local function write() writes=writes+1 end
local function noop() end
C_AddOns.GetNumAddOns=function() return #names end
C_AddOns.GetAddOnInfo=function(i) return names[i],names[i],"",true,nil,"INSECURE" end
C_AddOns.DoesAddOnExist=function(name) return flags[name]~=nil end
C_AddOns.IsAddOnLoaded=function(name) return running[name]==true end
C_AddOns.GetAddOnEnableState=function(name) return flags[name] or 0 end
C_AddOns.EnableAddOn=write; C_AddOns.DisableAddOn=write
C_AddOns.GetAddOnDependencies=function(name) if name=="Dependent" then return "Baganator" end end
FS.RequestReload=write
FS.db.setup.completed=true
FS.db.extras.nativeWindows=true
FS.db.auctionHouse.customWindow=true; FS.db.auctionHouse.tooltips=true
FS.db.quests.tracker=true; FS.db.qol.stackPrices=true; FS.db.loot.fast=true
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
Questie={db={keys={profile="Leveling"},profile={trackerEnabled=true}}}
AuctionDBForeverSaved={settings={tooltip=true}}
IsFishingLoot=noop
ForeverFishing={db={},IsFastNativeAutoLootEnabled=function() return true end,SetFastNativeAutoLoot=write}
local data=C:Data()
data.conflicts={auction="Auctionator",bags="Bagnon",tracker="Questie"}
-- An addon may be installed, still in memory or enabled on other characters.
-- Do not apply a stale external preference to any of these.
running.Bagnon=nil
flags.AuctionDB=1
C:SyncConflicts()
assert(#C.conflicts==0 and not C:PendingConflict() and not C:ToggleWindowOption("AuctionHouse","customWindow"))
assert(FS.GamePanels:Enabled("Auction") and FS:IsModuleEnabled("Bags") and FS.modules.Quests:TrackerEnabled())
C:ShowConflicts(false)
assert(#C.conflictWindow.list==0 and writes==0)
flags.AuctionDB=2; flags.Baganator=2
C:SyncConflicts()
local idx=C.conflictIndex
assert(idx.auction.other=="WoW + AHDB" and idx.auction.active=="AuctionDB" and idx.prices)
assert(#idx.bags.addons==1 and idx.bags.addons[1]=="Baganator" and idx.bags.pending)
assert(C:ValidateConflict(idx.auction,"ForeverSuite"))
flags.AuctionDB=0
assert(not C:ApplyConflict(idx.auction,"ForeverSuite") and data.conflicts.auction=="Auctionator")
assert(C:ValidateConflict(idx.bags,"ForeverSuite"))
flags.Dependent=2
local ok,why=C:ValidateConflict(idx.bags,"ForeverSuite")
assert(not ok and why:find("Dependent") and writes==0 and not data.pausedAddons)
flags.Dependent=0; flags.Baganator=0
C:SyncConflicts()
assert(#C.conflicts==0 and not C:PendingConflict())
print("PASS: disabled addons stay out of automatic and manual conflicts, mixed lists, preferences and stale confirmations")

-- A projected module can add or remove a choice without waking any module
-- or updating either side's options. Validate the original review at Finish.
flags.Questie=2; flags.BetterVendorPrice=2; flags.ForeverFishing=2
FS.db.quests.enabled=false
C:SyncConflicts()
assert(not C.conflictIndex.tracker and C.conflictIndex.stack and C.conflictIndex.fishing)
local draft={Quests=true,Bags=false}
local _,projected=C:SetupConflicts(draft)
assert(projected.tracker and not projected.stack and not FS.db.quests.enabled and not C.conflictIndex.tracker)
local r=projected.tracker
local plan=assert(C:FeaturePlan(r,"ForeverSuite"))
assert(C:ValidateConflict(r,"ForeverSuite",plan,draft))
assert(not C:ValidateConflict(r,"ForeverSuite",nil,draft))
assert(not C:ValidateConflict(r,"ForeverSuite",plan))
Questie.db.keys.profile="Raid"
assert(not C:ValidateConflict(r,"ForeverSuite",plan,draft))
assert(Questie.db.profile.trackerEnabled and data.conflicts.tracker=="Questie")
local stack=C.conflictIndex.stack
assert(C:ValidateConflict(stack,"ForeverSuite",C:FeaturePlan(stack,"ForeverSuite")))
assert(C:ValidateConflict(projected.fishing,"ForeverSuite"))
assert(not data.pausedFeatures and not next(C.featureReload) and writes==0)
print("PASS: projected conflicts, character flags, feature scope and fishing preflight remain read-only")

-- A login warning can already be visible when the AddOns list changes.
FS:ClearEmbedded(true); FS.window:Hide()
flags.Questie=0; flags.BetterVendorPrice=0; flags.ForeverFishing=0
flags.Auctionator=2; data.conflicts.auction=nil
C:Scan()
local popup=C.conflictWindow
assert(popup:IsShown() and popup.automatic and popup.list[1].key=="auction")
flags.Auctionator=0
C:Scan()
assert(not popup:IsShown() and not C:PendingConflict() and not data.conflicts.auction and writes==0)
print("PASS: a pending Auctionator prompt closes when the player disables it before reloading")
