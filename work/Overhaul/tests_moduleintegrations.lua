local c=FS.Compatibility
local installed={Auctionator=true,CraftJournal=true,RXPGuides=true,OpenMap=true}
C_AddOns.DoesAddOnExist=function(name) return installed[name]==true end
C_AddOns.IsAddOnLoaded=C_AddOns.DoesAddOnExist
C_AddOns.GetAddOnEnableState=function(name) return installed[name] and 2 or 0 end
local flags,writes=0,0
C_AddOns.EnableAddOn=function() flags=flags+1 end
C_AddOns.DisableAddOn=C_AddOns.EnableAddOn
OpenMapAPI={major=1, IsStitched=function() return false end}
local noop=function() end
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
local rxp={settings={profile={disableArrow=false}},arrowFrame=CreateFrame("Frame",nil,UIParent)}
rxp.arrowFrame.IsFeatureEnabled=function() return not rxp.settings.profile.disableArrow end
rxp.DrawArrow=function() writes=writes+1 end
LibStub=function() return {GetAddon=function(_,name) if name=="RXPGuides" then return rxp end end} end
local function report() return table.concat(FS:DiagnosticLines()," | ") end
FS.db.extras.nativeWindows=true
FS.db.map.navigation=true
local original=report()
assert(original:find("Auctionator") and original:find("Craft Journal") and original:find("OpenMap") and original:find("RestedXP"),original)
assert(writes==0 and flags==0)
FS.db.auctionHouse.customWindow=false; FS.db.professions.customRecipes=false
assert(not report():find("Auctionator") and not report():find("Craft Journal"))
FS.db.setup.completed=true
assert(FS:SetModuleEnabled("Map",false))
assert(not c:NeedsChoice("waypoints") and not report():find("RestedXP"))
assert(c:ApplyWaypoints("ForeverSuite",true))
assert(FS:IsModuleEnabled("Map") and FS.window.cards.Map.displayedEnabled)
assert(FS.modules.Map.events.events.QUEST_ACCEPTED)
assert(rxp.settings.profile.disableArrow and writes==1)
c:Show("waypoints",false)
local choices=c.window
assert(choices.rows[1]:GetText()=="ForeverSuite (selected)" and choices.rows[2]:GetText()=="RestedXP")
choices.rows[2]:Click()
assert(choices.rows[1]:GetText()=="ForeverSuite" and choices.rows[2]:GetText()=="RestedXP (selected)")
assert(choices.status:GetText():find("ForeverSuite",1,true))
assert(c:Data().waypoints=="ForeverSuite" and FS.db.map.navigation and rxp.settings.profile.disableArrow and writes==1)
choices.later:Click()
c:Scan(); c:Scan()
assert(writes==1)
assert(c:ApplyWaypoints("RXPGuides",true))
assert(not FS.db.map.navigation and not rxp.settings.profile.disableArrow and writes==2)
FS.Workspace:ChangeQuick(FS.Workspace.switches[3])
assert(c.category=="waypoints" and c.window:IsShown() and c.selected=="ForeverSuite")
assert(not FS.db.map.navigation and writes==2)
c.window.later:Click()
SlashCmdList.FOREVERSUITEBETA("waypoints")
assert(c.window:IsShown() and c.selected=="RXPGuides")
assert(choices.rows[1]:GetText()=="ForeverSuite" and choices.rows[2]:GetText()=="RestedXP (selected)")
assert(choices.status:GetText():find("RestedXP",1,true))
c.window.later:Click()
FS:SetModuleEnabled("Map",false)
rxp.settings.profile.disableArrow=true
c:Scan()
assert(writes==2 and rxp.settings.profile.disableArrow and flags==0)
FS:SetModuleEnabled("Map",true)
installed.RXPGuides=nil
c:Scan(); assert(FS.db.map.navigation)
FS.db.map.navigation=false; c:Scan()
assert(not FS.db.map.navigation and writes==2)
local world=CreateFrame("Frame","WorldMapFrame",UIParent)
WorldMapFrame=world
world:Hide(); FS.WindowManager:Install()
world:Show(); Drain()
assert(world:IsShown() and FS.window:IsShown())
FS.WindowManager:HideNativeWindows()
assert(world:IsShown())
print("PASS: optional integration hints and RestedXP handoff without repeated writes or changing addon flags")
