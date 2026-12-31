local c,P=FS.Compatibility,FS.GamePanels
local loaded={Auctionator=true,CraftJournal=true,OpenMap=true,["DBM-Core"]=true,GSE=true,Ronin=true,ForeverFishing=true}
local writes,requests=0,0
C_AddOns.DoesAddOnExist=function(name) return loaded[name]==true end
C_AddOns.IsAddOnLoaded=C_AddOns.DoesAddOnExist
C_AddOns.GetAddOnEnableState=function(name) return loaded[name] and 2 or 0 end
C_AddOns.DisableAddOn=function() writes=writes+1 end; C_AddOns.EnableAddOn=C_AddOns.DisableAddOn
FS.RequestReload=function() requests=requests+1 end
FS.db.setup.completed=true
FS.db.extras.nativeWindows=true
local noop=function() end
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
OpenMapAPI={major=1, IsStitched=function() return false end}
C_Map=C_Map or {}; C_Map.GetMapInfo=noop; C_Map.GetBestMapForUnit=function()return 12 end
C_Map.GetMapArtLayers=noop; C_Map.GetMapArtLayerTextures=noop
GetBindingKey=function(command) if command=="TOGGLEWORLDMAP" then return "M" end end
SetOverrideBindingClick=noop; ClearOverrideBindings=noop
local ff={db={},fast=true,changes=0}
function ff:IsFastNativeAutoLootEnabled() return self.fast end
function ff:SetFastNativeAutoLoot(enabled) self.changes=self.changes+1; self.fast=enabled end
ForeverFishing=ff
local fishing=true
IsFishingLoot=function() return fishing end
local function fire(event,id)
    c.events:GetScript("OnEvent")(c.events,event,id); Drain()
end
local function review(key)
    local f=c.conflictWindow
    assert(f and f:IsShown() and f.list[f.index].key==key,key)
    return f
end
TEST.combat=true
fire("ADDON_LOADED","Auctionator")
assert(not c.conflictWindow)
TEST.combat=false; fire("PLAYER_REGEN_ENABLED")
assert(not c.conflictWindow and c.waiting)
FS.window:Hide(); c.events.scripts.OnUpdate(c.events,1.3)
local f=review("auction")
assert(f.automatic and #f.list==3 and not f.apply:IsEnabled())
assert(P:Enabled("Auction") and P:UsesCustomRecipes() and not P:Enabled("WorldMap"))
f.next:Click(); review("craft"); f.previous:Click()
f.rows[2]:Click()
assert(P:Enabled("Auction") and not c:Data().conflicts.auction)
TEST.combat=true; f.apply:Click(); assert(P:Enabled("Auction")); TEST.combat=false
f.apply:Click()
review("craft")
assert(not P:Enabled("Auction") and FS:IsModuleEnabled("AuctionHouse") and FS.db.auctionHouse.customWindow)
assert(c:Data().conflicts.auction=="Auctionator")
f.rows[2]:Click(); f.apply:Click()
review("world"); assert(not P:UsesCustomRecipes() and P:Enabled("Professions"))
f.rows[1]:Click(); f.apply:Click()
assert(not f:IsShown() and FS.Layout:IsExternallyManaged("WorldMapFrame") and P:Enabled("WorldMap"))
assert(P.keys.M=="TOGGLEWORLDMAP")
assert(not P:Replaces(CreateFrame("Frame",nil,UIParent),"WorldMapFrame"))
c:Scan(); assert(not f:IsShown())
local options=c:Data().conflicts
assert(options.world=="ForeverSuite" and options.craft=="CraftJournal")
assert(FS.modules.Profiles:Save("Other settings")); assert(FS.modules.Profiles:Load("Other settings"))
assert(not P:UsesCustomRecipes() and not P:Enabled("Auction"))
local who=UnitName; UnitName=function(unit) if unit=="player" then return "Other" end return who(unit) end
c:SyncConflicts()
assert(P:UsesCustomRecipes() and P:Enabled("Auction") and not P:Enabled("WorldMap"))
UnitName=who; c:SyncConflicts()
assert(not P:UsesCustomRecipes() and not P:Enabled("Auction") and P:Enabled("WorldMap"))
FS:ShowWorkspacePage("settings")
FS.window.conflicts:Click()
review("auction"); assert(not f.automatic)
f.rows[1]:Click(); f.apply:Click(); assert(P:Enabled("Auction"))
f.next:Click(); f.next:Click(); review("world")
f.rows[2]:Click(); f.apply:Click()
assert(not P:Enabled("WorldMap") and not c.fsWorldMap)
assert(not P.keys.M)
f.later:Click()
FS:ConfigureModule("Professions")
local recipes=FS.modules.Professions.settings.customRecipes
assert(not recipes.fsEclipseOn)
recipes:Click(); assert(P:UsesCustomRecipes() and recipes.fsEclipseOn)
recipes:Click(); assert(not P:UsesCustomRecipes())
FS.window:Hide()
loaded.CraftJournal=nil; c:SyncConflicts()
assert(P:UsesCustomRecipes())
loaded.CraftJournal=true; fire("ADDON_LOADED","CraftJournal")
assert(not P:UsesCustomRecipes() and not f:IsShown())
assert(writes==0 and requests==0 and ff.changes==0)
-- Fishing conflicts require both enabled features, never the mere presence of the addon.
FS.db.loot.fast=true
c:Scan(); review("fishing"); assert(#f.list==1)
local slots=0; GetNumLootItems=function() return 2 end; LootSlot=function() slots=slots+1 end
FS.modules.Loot:Event("LOOT_OPENED"); assert(slots==0)
fishing=false; FS.modules.Loot:Event("LOOT_OPENED"); assert(slots==2)
fishing=true
f.rows[1]:Click(); f.apply:Click(); assert(f.confirm and ff.changes==0 and f.status:GetText():find("ALL characters"))
f.apply:Click(); assert(ff.fast==false and ff.changes==1 and not f:IsShown())
FS.modules.Loot:Event("LOOT_OPENED"); assert(slots==4)
ff.fast=true; c:Scan(); review("fishing")
f.rows[2]:Click(); f.apply:Click()
assert(ff.changes==1 and not f:IsShown())
FS.modules.Loot:Event("LOOT_OPENED"); assert(slots==4)
assert(writes==0 and requests==0)
print("PASS: automatic conflict queue, combat, character and profile isolation, Auctionator, Craft Journal, OpenMap and fishing")
