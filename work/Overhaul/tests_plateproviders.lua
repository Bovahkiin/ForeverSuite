local C,N=FS.Compatibility,FS.modules.Nameplates
local flags,loaded={Platynator=false},{}
local writes,reloads,reads=0,0,0
local who=UnitName("player")
local function setFlag(name,character,value)
    assert(name=="Platynator" and character==who and flags[name]~=nil and not TEST.combat)
    writes=writes+1; flags[name]=value
end
C_AddOns=setmetatable({
    DoesAddOnExist=function(name) reads=reads+1; return flags[name]~=nil end,
    IsAddOnLoaded=function(name) return loaded[name]==true end,
    GetAddOnEnableState=function(name,character)
        assert(character==who)
        return flags[name] and 2 or 0
    end,
    GetAddOnDependencies=function() end,
    DisableAddOn=function(name,character) setFlag(name,character,false) end,
    EnableAddOn=function(name,character) setFlag(name,character,true) end,
},{__index=C_AddOns})
FS.RequestReload=function() reloads=reloads+1 end -- Simulate choosing Later.
local plate=CreateFrame("Frame",nil,UIParent)
local native=CreateFrame("Button",nil,plate)
plate.UnitFrame=native; native.unit="nameplate1"; native:SetAlpha(.7)
TEST.units.nameplate1=TEST.units.target
C_NamePlate={GetNamePlates=function() return {plate} end,GetNamePlateForUnit=function() return plate end}
FS.db.setup.completed=true
C:Data().nameplates=nil
C:SyncNameplates()
N:SettingsChanged()
local canvas=N.custom[plate].canvas
local function active(on)
    assert(FS:IsModuleEnabled("Nameplates")==on and N.active==on)
    assert(canvas:IsShown()==on and FS.window.cards.Nameplates.displayedEnabled==on)
    assert((not not N.events.events.UNIT_HEALTH)==on)
    assert((native:GetAlpha()==0)==on)
end
local function pick(name)
    for _,button in ipairs(C.window.rows) do
        if button:IsShown() and button:GetText():find(name,1,true) then button:Click(); return end
    end
    error("Provider not found: "..name)
end
active(true)
local start=reads
for i=1,100 do N:Update(plate,"nameplate1","UNIT_HEALTH") end
assert(reads==start)
-- Manual off is stable even if a stale external provider is no longer enabled.
C:Data().nameplates="Platynator"
FS:ConfigureModule("Nameplates")
local settings=N.settings
settings.enabled:Click(); active(false)
assert(native:GetAlpha()==.7 and C:Data().nameplates=="Blizzard")
C:Scan(); C:Scan(); active(false)
settings.enabled:Click(); active(true)
assert(writes==0 and reloads==0 and settings.enabled.fsEclipseOn)
settings.provider:Click()
assert(C.window:IsShown() and C.category=="nameplates" and C.selected=="ForeverSuite")
pick("Platynator")
assert(C.selected=="Platynator" and writes==0 and C.window.apply:GetText():find("reload"))
C.window.apply:Click(); active(false)
assert(writes==1 and flags.Platynator and C.plateReload and reloads==1)
assert(C:NameplateOwner()=="Blizzard" and C:NameplateChoice()=="Platynator")
assert(C:NameplateStatus():find("After /reload: Platynator",1,true))
-- A provider enabled for the next login never brings the FS2 layer back.
C:Scan(); active(false)
loaded.Platynator=true; C.events:GetScript("OnEvent")(C.events,"ADDON_LOADED","Platynator"); Drain()
assert(not C.plateReload and C:NameplateOwner()=="Platynator")
native:SetAlpha(.4)
FS.db.nameplates.enabled=true; N:SettingsChanged(); C:Scan()
active(false); assert(not C:NeedsChoice("nameplates") and native:GetAlpha()==.4)
-- The module toggle must ask before changing a different addon's flag.
FS:ShowConfig(); FS.window.cards.Nameplates.toggle:Click()
assert(C.window:IsShown() and C.selected=="ForeverSuite" and flags.Platynator and writes==1)
C.window.later:Click(); active(false)
assert(flags.Platynator and writes==1)
FS.Beginner:ShowModule("Nameplates")
assert(FS:SetModuleEnabled("Nameplates",true)==false)
assert(FS.window.embeddedPage==C.window and C.selected=="ForeverSuite")
C.window.apply:Click()
assert(not flags.Platynator and writes==2 and reloads==2 and C.plateReload)
assert(C:NameplateOwner()=="Platynator" and C:NameplateChoice()=="ForeverSuite")
assert(C:NameplateStatus():find("After /reload: ForeverSuite",1,true))
-- A profile with the FS2 layer off cannot override the pending handoff.
local P=FS.modules.Profiles
local other=P:Snapshot()
other.nameplates.enabled=false
assert(P:Load("Pending nameplate test",nil,other))
assert(C:NameplateChoice()=="ForeverSuite" and C:Data().nameplates=="ForeverSuite")
C:Scan(); N:SettingsChanged(); active(false)
assert(native:GetAlpha()==.4)
-- After an actual unload FS2 can acquire the same pooled frame safely.
loaded.Platynator=false; C:Scan(); active(true)
assert(not C.plateReload)
SlashCmdList.FOREVERSUITEBETA("nameplates")
pick("WoW (default)")
assert(not C.window.apply:GetText():find("reload"))
C.window.apply:Click(); active(false)
assert(writes==2 and reloads==2 and native:GetAlpha()==.4)
assert(FS:SetModuleEnabled("Nameplates",true)); active(true)
-- Undo the switch, then reconcile the saved preference as on the next login.
FS:ConfigureModule("Nameplates")
N.settings.enabled:Click(); active(false)
assert(FS.Extensions:Undo()); active(true)
assert(C:Data().nameplates=="ForeverSuite")
C:SyncNameplates(true); N:SettingsChanged(); active(true)
-- A late load cannot leave two sets of bars, even before the delayed scan.
TEST.combat=true
flags.Platynator=true; loaded.Platynator=true
C.events:GetScript("OnEvent")(C.events,"ADDON_LOADED","Platynator")
active(false)
assert(not C:ApplyNameplates("ForeverSuite") and flags.Platynator and writes==2)
TEST.combat=false; N.events:GetScript("OnEvent")(N.events,"PLAYER_REGEN_ENABLED")
active(false)
local saved=C:Data().nameplates
C_AddOns.DisableAddOn=function() error("declined") end
assert(not C:ApplyNameplates("ForeverSuite") and flags.Platynator)
assert(C:Data().nameplates==saved and writes==2 and reloads==2)
C_AddOns.GetAddOnEnableState=function() return nil end
assert(not C:ApplyNameplates("Blizzard") and flags.Platynator and C:Data().nameplates==saved)
active(false)
print("PASS: module toggle, WoW, Platynator, reload deferral, late load, combat, provider scan, failure and ownership")
