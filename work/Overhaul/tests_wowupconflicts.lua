local c,P=FS.Compatibility,FS.GamePanels
local loaded={QuestieDB=true,StatLogic=true,Goldwright_Data=true,Masque=true,LiteMount=true,TellMeWhen=true,
    Questie=true,NQT=true,AllInOneForever=true,BetterVendorPrice=true,RatingBuster=true,HunterSuite=true,
    ["R-CombatMeter"]=true,VitalFrame=true}
local writes=0
C_AddOns.IsAddOnLoaded=function(name) return loaded[name]==true end
C_AddOns.DoesAddOnExist=C_AddOns.IsAddOnLoaded
C_AddOns.GetAddOnEnableState=function(name) return loaded[name] and 2 or 0 end
C_AddOns.EnableAddOn=function() writes=writes+1 end; C_AddOns.DisableAddOn=C_AddOns.EnableAddOn
FS.RequestReload=C_AddOns.EnableAddOn
FS.db.setup.completed=true
FS.db.extras.nativeWindows=true
local function choose(key,external)
    c:ShowConflicts(false,key)
    local f=c.conflictWindow
    assert(f:IsShown() and f.list[f.index].key==key,key)
    f.rows[external and 2 or 1]:Click()
    assert(f.apply:IsEnabled() and not f.needsConfirm,key)
    f.apply:Click()
    assert(c:Data().conflicts[key] and not c.conflictIndex[key].pending,key)
    assert(writes==0)
    return f
end
local noop=function() end
Questie={db={profile={trackerEnabled=false}}}
AutoTrackDB={enabled=false,questHUDEnabled=true}
AllInOneForeverDB={settings={}}
AllInOne={modules={questtracker={enabled=false},buttonbag={enabled=false}}}
HunterSuiteDB={profile={shotTimer={enabled=true}}}
UnitXPMax=function() return 1000 end
UnitXP=function() return 300 end
local vital={xpFill="0",reputation=true}
VitalFrameDB={profiles={Default={bars={enabled=vital}}}}
local who=c:Character()
RCombatMeterProfiles={active={[who]="raid"},profiles={raid={hidden=true}}}
C_DamageMeter={}
FS.db.combat.swingTimer=true; FS.db.combat.swingRanged=true
c:SyncConflicts(); assert(#c.conflicts==0)
-- Load-on-demand, combat and inactive options do not activate a tracker.
FS.window:Hide(); TEST.combat=true
Questie.db.profile.trackerEnabled=true
c.events:GetScript("OnEvent")(c.events,"ADDON_LOADED","Questie"); Drain()
assert(not c.conflictWindow)
TEST.combat=false; c.events:GetScript("OnEvent")(c.events,"PLAYER_REGEN_ENABLED"); Drain()
local f=assert(c.conflictWindow)
assert(f.automatic and f:IsShown() and #f.list==1 and f.list[1].key=="tracker")
assert(f.rows[2]:GetText()=="Questie")
f.rows[2]:Click(); f.apply:Click()
local Q=FS.modules.Quests
assert(not f:IsShown() and not Q:TrackerEnabled() and FS.db.quests.tracker and FS.db.quests.minimap)
assert(FS:IsModuleEnabled("Quests") and not FS.Workspace:QuickValue(FS.Workspace.switches[2]))
assert(Questie.db.profile.trackerEnabled and not Q.tracker:IsShown())
Questie.db.profile.trackerEnabled=false; c:SyncConflicts()
assert(Q:TrackerEnabled() and not c.conflictIndex.tracker)
Questie.db.profile.trackerEnabled=true; c:SyncConflicts()
assert(not Q:TrackerEnabled())
AutoTrackDB.enabled=true; AllInOne.modules.questtracker.enabled=true; c:SyncConflicts()
local r=c.conflictIndex.tracker
assert(#r.addons==3 and r.pending)
AutoTrackDB.enabled=false
assert(not c:ApplyConflict(r,r.alternative) and writes==0)
AutoTrackDB.enabled=true
choose("tracker",true)
assert(not Q:TrackerEnabled() and c:ModuleConflict("Quests").key=="tracker")
-- A missing Questie profile identity and unverified AIO settings cannot be changed.
f.rows[1]:Click(); assert(not f.apply:IsEnabled() and not Q:TrackerEnabled())
assert(AutoTrackDB.questHUDEnabled and Questie.db.profile.trackerEnabled)
AutoTrackDB.enabled=false; Questie.db.profile.trackerEnabled=false; AllInOne.modules.questtracker.enabled=false
c:SyncConflicts(); assert(Q:TrackerEnabled())
FS.db.quests.tracker=false; c:SyncConflicts(); assert(not c.conflictIndex.tracker)
FS.db.quests.tracker=true
print("PASS: active Questie, NQT and AllInOne trackers, optional subfeatures, stale lists and combat")
-- Several addons can share a single native window. Preserve the old saved IDs.
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
C_QuestLog={GetInfo=noop,GetNumQuestLogEntries=function() return 0 end,GetQuestWatchType=noop,AddQuestWatch=noop,RemoveQuestWatch=noop}
GetBindingKey=function(command) if command=="TOGGLEQUESTLOG" then return "L" end end
local priority
SetOverrideBindingClick=function(_,high,key) if key=="L" then priority=high end end
ClearOverrideBindings=noop
shupaz_ForeverQuestLog={Toggle=noop}
loaded.shupaz_ForeverQuestLog=true
loaded.AuctionDB=true; loaded.Goldwright=true; loaded.ForeverProfessionPlanner=true
AuctionDBForeverSaved={settings={tooltip=false}}
FS.db.auctionHouse.tooltips=true
c:SyncConflicts()
assert(c.conflictIndex.auction.pending and c.conflictIndex.craft.pending and not c.conflictIndex.prices)
assert(c.conflictIndex.auction.other=="WoW + AHDB, Goldwright")
choose("auction",true); choose("craft",true)
assert(not P:Enabled("Auction") and not P:UsesCustomRecipes())
loaded.Auctionator=true; loaded.CraftJournal=true; c:SyncConflicts()
assert(not P:Enabled("Auction") and not P:UsesCustomRecipes() and not c.conflictIndex.auction.pending)
assert(c.conflictIndex.auction.other=="WoW + Auctionator, AHDB, Goldwright")
P:Sync(); assert(P.keys.L=="TOGGLEQUESTLOG" and priority==false)
choose("questlog",true); assert(not P.keys.L and not P:Enabled("QuestLog") and Q:TrackerEnabled())
choose("questlog",false); assert(P.keys.L=="TOGGLEQUESTLOG" and P:Enabled("QuestLog") and priority==true)
loaded.shupaz_ForeverQuestLog=nil; c:SyncConflicts(); assert(priority==false)
print("PASS: shared auction and profession windows, saved preferences and shupaz quest key handoff")
AuctionDBForeverSaved.settings.tooltip=true
FS.db.gearAdvisor.ratingChanges=true
FS.db.qol.stackPrices=true; FS.db.qol.altItems=true
AllInOneForeverDB.settings.tooltipCounts=true
local n=0
local tt={AddLine=function() n=n+1 end,GetItem=function() return "item","item:123" end}
local stack={price=25,count=2,maxStack=10}
FS.modules.QoL:StackPrices(tt,stack); assert(n==1)
choose("stack",true)
FS.modules.QoL:StackPrices(tt,stack); assert(n==1 and FS.db.qol.stackPrices)
choose("counts",true); assert(c.featureOff.counts and FS.db.qol.altItems)
choose("ratings",true)
local G=FS.modules.GearAdvisor
local stats
G.Compare=function(_,_,include) stats=include; return {score=10} end
G.Weights=function() return {},"Test" end
G.Indicator=function() return "+","Test",1,1,1 end
G.SetWarning=noop; G.RatingLines=function() error("rating leak") end
G:Tooltip(tt); assert(stats==false and n>1 and FS.db.gearAdvisor.ratingChanges)
local A=FS.modules.AuctionHouse
choose("prices",true); assert(not P:Enabled("Auction") and c.featureOff.prices)
FS.db.auctionHouse.disenchant=true
A.IsEnchanter=function() return true end
A.Prices=function() return {[123]={price=10}} end
A.DisenchantValue=function(_,_,prices) assert(type(prices)=="table"); return 10,10,nil,1 end
local before=n
A:PriceTooltip(tt); assert(n==before+3)
RatingBuster={db={profile={showRatings=false},global={calcDiff=false,calcSum=false}}}
AuctionDBForeverSaved.settings.tooltip=false
c:SyncConflicts()
assert(not c.featureOff.prices and not c.featureOff.ratings and not P:Enabled("Auction"))
print("PASS: WowUp tooltip choices preserve Gear Advisor scores and disenchant estimates")
UnitClass=function() return "Hunter","HUNTER" end
vital.xpFill="1"; RCombatMeterProfiles.profiles.raid.hidden=false
local combat=FS.modules.Combat
choose("ranged",true)
assert(not combat:UseRangedTimer() and not combat:TriggerSwing("ranged",2) and combat:SwingEnabled())
choose("meter",true)
assert(not FS.Style.meterActive and not FS.Layout:CanPosition("DamageMeter:1") and FS.db.combat.report)
choose("experience",true)
assert(FS:IsModuleEnabled("ActionBars") and not FS.WindowManager.experience:IsShown())
HunterSuiteDB.profile.shotTimer.enabled=false; vital.xpFill=false; RCombatMeterProfiles.profiles.raid.hidden=true
c:SyncConflicts()
assert(combat:UseRangedTimer() and FS.Style.meterActive and FS.WindowManager.experience:IsShown())
print("PASS: HunterSuite, Vital Frame and R-CombatMeter hand back individual bars without disabling modules")
AllInOneForeverDB.settings.replaceBank=true; AllInOneForeverDB.settings.replaceBags=true
AllInOne.modules.buttonbag.enabled=true
choose("storage",true); assert(not FS.modules.Bank:UseCustomBank() and FS.db.bank.customGuildWindow)
choose("inventory",true); assert(not FS:IsModuleEnabled("Bags") and FS:IsModuleEnabled("Bank"))
assert(not c.conflictIndex.stack and not c.featureOff.stack)
choose("tray",true); assert(not FS:IsModuleEnabled("MinimapButtons"))
FS:SetModuleEnabled("Bags",true); assert(f.list[f.index].key=="inventory")
loaded.AllInOneForever=nil; c:SyncConflicts()
assert(FS:IsModuleEnabled("Bags") and FS.modules.Bank:UseCustomBank() and FS:IsModuleEnabled("MinimapButtons"))
assert(c.conflictIndex.stack and c.featureOff.stack)
assert(not c.featureOff.counts and writes==0)
print("PASS: AllInOne modules yield individually, retain guild bank and restore when unavailable")
loaded.Murgle=true
MurgleDB={lootVendors={fastLoot=true,sellJunk=true,autoRepair=true},automation={autoQuest=true,autoTurnIn=true}}
FS.db.vendor.autoRepair=false; FS.db.vendor.mode="manual"
FS.db.loot.fast=false
c:SyncConflicts()
for _,key in ipairs({"fast","junk","repair","accept","turnin"}) do assert(not c.conflictIndex[key],key) end
FS.db.vendor.autoRepair=true; FS.db.vendor.mode="auto"; FS.db.vendor.includeGray=true
FS.db.loot.fast=true; FS.db.quests.accept=true; FS.db.quests.turnIn=true
local calls={sell=0,repair=0,quest=0,loot=0}
local V=FS.modules.Vendor
V.StartSelling=function(_,_,cb) calls.sell=calls.sell+1; cb() end
V.TryRepair=function() calls.repair=calls.repair+1 end
GetNumLootItems=function() return 1 end
LootSlot=function() calls.loot=calls.loot+1 end
AcceptQuest=function() calls.quest=calls.quest+1 end
GetQuestReward=AcceptQuest; CompleteQuest=AcceptQuest
IsQuestCompletable=function() return true end
GetNumQuestChoices=function() return 0 end
local function testActions()
    Q:Event("QUEST_DETAIL"); Q:Event("QUEST_PROGRESS"); Q:Event("QUEST_COMPLETE")
    FS.modules.Loot:Event("LOOT_OPENED")
    V:StartVisitAutomation()
end
choose("junk",true); choose("accept",true)
testActions()
assert(calls.sell==0 and calls.repair==1 and calls.quest==2 and calls.loot==1)
choose("turnin",true); choose("repair",true); choose("fast",true)
testActions()
assert(calls.sell==0 and calls.repair==1 and calls.quest==2 and calls.loot==1)
assert(FS.db.vendor.autoRepair and FS.db.loot.fast and FS.db.quests.turnIn)
c:ShowConflicts(false,"repair"); f.rows[1]:Click(); f.apply:Click()
assert(f.confirm and c.featureOff.repair and f.status:GetText():find("ALL characters") and MurgleDB.lootVendors.autoRepair)
f.later:Click()
loaded.AllInOneForever=true
AllInOne.modules={questauto={enabled=true,db={accept=true,turnin=false}},junk={enabled=true},
    repair={enabled=true},loot={enabled=true,db={fast=true}}}
c:SyncConflicts()
assert(c.conflictIndex.accept.pending and #c.conflictIndex.accept.loaded==2 and not c.conflictIndex.turnin.pending)
assert(c.featureOff.fast and c.featureOff.junk and c.featureOff.repair)
AllInOne.modules.loot.db.fast=false; MurgleDB.lootVendors.fastLoot=false
loaded.Murgle=nil; AllInOne.modules.repair.enabled=false; AllInOne.modules.junk.enabled=false
AllInOne.modules.questauto.enabled=false
c:SyncConflicts(); testActions()
assert(calls.sell==1 and calls.repair==2 and calls.quest==5 and calls.loot==2 and writes==0)
loaded.Baganator=true; c:Data().conflicts.bags="Baganator"; c:SyncConflicts()
assert(not c.conflictIndex.inventory and not c.conflictIndex.storage and not c.conflictIndex.stack)
assert(not FS:IsModuleEnabled("Bags") and not FS:IsModuleEnabled("Bank"))
loaded.Baganator=nil; c:SyncConflicts()
assert(c.conflictIndex.inventory and c.conflictIndex.storage and not c.conflictIndex.stack)
print("PASS: Murgle and AllInOne automation handoff, separate actions, inactive options and confirmations")
