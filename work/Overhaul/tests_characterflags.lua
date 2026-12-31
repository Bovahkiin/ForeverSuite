local C,M=FS.Compatibility,FS.modules.MinimapButtons
local list={"Auctionator","CraftJournal","OpenMap","RXPGuides","MBB","Panel"}
local guid="Player-001-00000001"
local character=guid
local on={Panel=true}
local loaded={}
for _,name in ipairs(list) do loaded[name]=true end
local writes,requests=0,0
UnitGUID=function(unit) if unit=="player" then return character end end
local api=C_AddOns
api.GetNumAddOns=function() return #list end
api.GetAddOnInfo=function(i) return list[i],list[i],"",true,"","INSECURE" end
api.DoesAddOnExist=function(id) return loaded[id] end
api.IsAddOnLoaded=api.DoesAddOnExist
api.GetAddOnDependencies=function(id) if id=="Panel" then return "MBB" end end
api.GetAddOnEnableState=function(id,target)
    if target~=guid then return 1 end
    return on[id] and 2 or 0
end
local function flag(id,target,value)
    assert(target==guid and id=="MBB")
    writes=writes+1
    on[id]=value
end
api.DisableAddOn=function(id,target) flag(id,target,false) end
api.EnableAddOn=function(id,target) flag(id,target,true) end
FS.RequestReload=function() requests=requests+1 end
FS.db.setup.completed=true
FS.db.extras.nativeWindows=true
FS.db.map.navigation=true
local function noop() end
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
OpenMapAPI={major=1,IsStitched=function() return false end}
local rxp={settings={profile={disableArrow=false}},arrowFrame=CreateFrame("Frame",nil,UIParent),DrawArrow=noop}
LibStub=function() return {GetAddon=function(_,name) if name=="RXPGuides" then return rxp end end} end
local function hints()
    local lines={}
    FS:AddonNotes(lines)
    return table.concat(lines," | ")
end
local notes=hints()
for _,label in ipairs({"Auctionator","Craft Journal","OpenMap","RestedXP"}) do
    assert(not notes:find(label,1,true),notes)
end
local owner,waiting=M:OtherCollector()
assert(not owner and waiting)
M:Event("PLAYER_ENTERING_WORLD"); Drain()
assert(not M.conflict and not C.conflictWindow and writes==0 and requests==0)
M:ToggleTray()
assert(requests==1 and not C.conflictWindow and writes==0)
print("PASS: disabled addons with live frames give no conflict hints or second minimap prompt before reload")

-- A character-specific target is used for both reads and writes. The
-- confirmation displays the player name and refuses a stale confirmation.
AddonList=CreateFrame("Frame","AddonList",UIParent)
AddonList:Hide(); FS.WindowManager:Install()
AddonList:Show(); Drain()
local v=FS.GamePanels.views.AddonManager
local catalog=v.catalog
catalog.search:SetText("MBB"); catalog.search.scripts.OnTextChanged(catalog.search)
local item=catalog.selected
assert(item.key=="MBB" and item.action=="Enable" and item.confirm:find(UnitName("player"),1,true))
assert(not item.confirm:find(guid,1,true))
character="Player-001-00000002"
assert(item.run():find("unavailable") and writes==0)
character=guid
assert(item.run():find("Saved") and on.MBB and writes==1)
assert(C:ChangeAddonFlags({MBB=false,Panel=false},true))
local ok,why=C:ChangeAddonFlags({MBB=false},true)
assert(not ok and why:find("Panel") and writes==1 and on.Panel and on.MBB)
FS:ShowConfig(); Drain()
M:ToggleTray()
local f=C.conflictWindow
assert(f:IsShown() and f.list[f.index].key=="buttons" and writes==1)
f.rows[1]:Click(); f.apply:Click()
assert(f.confirm and writes==1)
f.apply:Click()
assert(writes==1 and f.status:GetText():find("Panel"))
on.Panel=false
assert(C:ChangeAddonFlags({MBB=false},true) and on.MBB and writes==1)
assert(C:ChangeAddonFlags({MBB=false}) and not on.MBB and writes==2)
print("PASS: per-character addon manager, wizard dependency checks without writes and shared minimap confirmation")
