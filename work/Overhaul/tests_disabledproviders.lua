local C=FS.Compatibility
local guid,name="Player-9999-00000001",UnitName("player")
local oldAPI,oldGUID,oldLib=C_AddOns,UnitGUID,LibStub
local states={RXPGuides=0,Platynator=0,TomTom=0}
local live={}
local writes,draws=0,0
UnitGUID=function(unit) assert(unit=="player"); return guid end
local function flag(id,who,value)
    assert(who==guid and id=="Platynator")
    writes=writes+1; states[id]=value
end
C_AddOns=setmetatable({
    DoesAddOnExist=function(id) return states[id]~=nil end,
    IsAddOnLoaded=function(id) return live[id]==true end,
    GetAddOnEnableState=function(id,who)
        if who==name then return 2 end -- Same name on another realm.
        if who==guid then return states[id] or 0 end
        return 1 -- Enabled for some other characters.
    end,
    GetAddOnDependencies=function() end,
    DisableAddOn=function(id,who) flag(id,who,0) end,
    EnableAddOn=function(id,who) flag(id,who,2) end,
},{__index=oldAPI})
FS.db.setup.completed=true
FS.window:Hide()
LibStub=nil
assert(C:AddonCharacter()==guid and C:EnableState("RXPGuides")==false)
C:Scan()
assert(not C.window and not C:NeedsChoice("nameplates") and not C:NeedsChoice("waypoints"))
assert(FS:IsModuleEnabled("Nameplates") and #C:Candidates("waypoints")==1)
assert(#C:Candidates("nameplates",true)==2)
assert(C:Candidates("nameplates")[2].label=="Platynator (disabled)")
assert(C:ApplyWaypoints("ForeverSuite",true) and FS.db.map.navigation and writes==0)
local read=C_AddOns.GetAddOnEnableState
C_AddOns.GetAddOnEnableState=function() return 1 end
live.RXPGuides=true; live.Platynator=true
assert(C:EnableState("RXPGuides")==nil and not C:Enabled("RXPGuides"))
assert(not C:NeedsChoice("waypoints") and not C:NeedsChoice("nameplates"))
assert(not C:ApplyNameplates("Platynator") and writes==0)
C_AddOns.GetAddOnEnableState=function(id,who) if who==name then return states[id] end end
assert(C:EnableState("RXPGuides")==false)
C_AddOns.GetAddOnEnableState=read
-- A loaded but switched-off nameplate addon must not open another prompt.
-- Leave its frames alone until the client actually unloads it.
C:SyncNameplates()
assert(C.plateReload and C:NameplateOwner()=="Platynator" and not C:NeedsChoice("nameplates"))
live.Platynator=false
C:SyncNameplates()
assert(not C.plateReload and FS:IsModuleEnabled("Nameplates"))
local function preview(id,reload)
    local ok,message,pending=C:ApplyNameplates(id,true)
    assert(ok and not message and pending==reload and writes==0 and not C:Data().nameplates)
end
preview("ForeverSuite",false); preview("Platynator",true)
C_AddOns.GetAddOnDependencies=function() return "Missing" end
assert(not C:ApplyNameplates("Platynator",true) and writes==0 and not C:Data().nameplates)
C_AddOns.GetAddOnDependencies=function() end
assert(C:ApplyNameplates("Platynator") and writes==1 and states.Platynator==2)
assert(C:ApplyNameplates("ForeverSuite") and writes==2 and states.Platynator==0)
print("PASS: per-character GUID, mixed enable states, manual reactivation and no false conflicts before or after reload")

-- A stale dialog, a pending load or an incomplete third-party addon must
-- never stop the player from selecting the built-in arrow.
C:Data().waypoints=nil
states.RXPGuides=2
C:Scan()
local f=assert(C.window)
assert(f:IsShown() and f.automatic and C.category=="waypoints")
f.rows[2]:Click(); f.apply:Click()
assert(f:IsShown() and f.status:GetText():find("RestedXP is not ready",1,true))
f.rows[1]:Click(); f.apply:Click()
assert(not f:IsShown() and C:Data().waypoints=="ForeverSuite" and FS.db.map.navigation)
local rxp={settings={profile={disableArrow=false}},arrowFrame=CreateFrame("Frame",nil,UIParent)}
rxp.DrawArrow=function() draws=draws+1 end
LibStub=function() return {GetAddon=function(_,id) if id=="RXPGuides" then return rxp end end} end
C:Scan(); C:Scan()
assert(draws==1 and rxp.settings.profile.disableArrow and writes==2)
C:Data().waypoints=nil
assert(not C:NeedsChoice("waypoints")) -- The other arrow itself is off.
rxp.settings.profile.disableArrow=false
C:Scan(); assert(f:IsShown())
states.RXPGuides=0
C:Scan(); assert(not f:IsShown() and not C:NeedsChoice("waypoints"))
assert(C:ApplyWaypoints("ForeverSuite",true) and draws==1 and not rxp.settings.profile.disableArrow)
states.RXPGuides=2; live.RXPGuides=false
assert(#C:Candidates("waypoints")==1 and not C:ApplyWaypoints("RXPGuides",true))
assert(C:ApplyWaypoints("ForeverSuite",true) and draws==1 and writes==2)
C_AddOns,UnitGUID,LibStub=oldAPI,oldGUID,oldLib
print("PASS: only the selected arrow must be ready, a late provider reconciles once, disabled guides are untouched")
