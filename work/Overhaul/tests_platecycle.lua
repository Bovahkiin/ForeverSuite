local N,db=FS.modules.Nameplates,FS.db.nameplates
local function fire(event,unit) N.events:GetScript("OnEvent")(N.events,event,unit) end
local function toggle(on)
    FS:SetModuleEnabled("Nameplates",on)
    assert(FS:IsModuleEnabled("Nameplates")==on)
end
local plate=CreateFrame("Frame",nil,UIParent)
local function child(alpha)
    local f=CreateFrame("Button",nil,plate)
    f.unit="nameplate1"; f:SetAlpha(alpha); plate.UnitFrame=f
    return f
end
local native=child(.7)
local scans,writes=0,0
local vars={nameplateShowEnemies="0",nameplateShowFriends="1",nameplateShowFriendlyPlayers="1",nameplateShowFriendlyNPCs="1"}
GetCVar=function(key) return vars[key] end
SetCVar=function(key,value)
    assert(not TEST.combat and vars[key]~=value)
    writes=writes+1; vars[key]=value
    fire("CVAR_UPDATE",key)
end
TEST.units.nameplate1=TEST.units.target
C_NamePlate={GetNamePlates=function() scans=scans+1; return {plate} end,
    GetNamePlateForUnit=function() return plate end}
db.enemies,db.friendlyPlayers,db.friendlyNPCs=true,false,false
N:SettingsChanged()
local canvas=N.custom[plate].canvas
assert(canvas:IsShown() and native:GetAlpha()==0 and writes==4)
native:SetAlpha(1); assert(native:GetAlpha()==0)
-- A delayed event from FS2's write cannot claim the setting for the player.
fire("CVAR_UPDATE","nameplateshowenemies")
N:QueuePlateRefresh()
toggle(false)
assert(not canvas:IsShown() and native:GetAlpha()==.7)
assert(vars.nameplateShowEnemies=="0" and vars.nameplateShowFriends=="1" and writes==8)
assert(not N.events.events.UNIT_HEALTH and not N.events.events.CVAR_UPDATE)
local idle=scans
native:SetAlpha(.4)
plate:Hide(); plate:Show(); Drain()
fire("CVAR_UPDATE","nameplateShowEnemies")
fire("NAME_PLATE_UNIT_ADDED","nameplate1")
fire("PLAYER_ENTERING_WORLD"); fire("PLAYER_REGEN_ENABLED")
assert(scans==idle and writes==8 and db.enemies and not canvas:IsShown() and native:GetAlpha()==.4)

-- A fresh ownership period starts with the player's current settings.
vars.nameplateShowFriendlyNPCs="0"
toggle(true)
assert(N.events.events.UNIT_HEALTH and N.custom[plate].canvas==canvas and canvas:IsShown())
assert(native:GetAlpha()==0 and writes==11)
plate:Hide(); assert(native:GetAlpha()==.4)
plate:Show(); Drain(); assert(native:GetAlpha()==0 and canvas:IsShown())
TEST.combat=true
toggle(false)
assert(not canvas:IsShown() and native:GetAlpha()==.4 and writes==11)
assert(N.events.events.PLAYER_REGEN_ENABLED)
-- Another provider changed this setting before deferred cleanup.
vars.nameplateShowFriends="1"
TEST.combat=false; fire("PLAYER_REGEN_ENABLED")
assert(vars.nameplateShowFriendlyNPCs=="0" and vars.nameplateShowFriends=="1" and writes==13)
assert(not next(N.events.events))
TEST.combat=true; toggle(true)
fire("NAME_PLATE_UNIT_ADDED","nameplate1")
assert(native:GetAlpha()==.4 and not canvas:IsShown() and writes==13)
TEST.combat=false; fire("PLAYER_REGEN_ENABLED")
assert(native:GetAlpha()==0 and canvas:IsShown())

-- A forbidden child may be detached before it becomes accessible again.
native.IsForbidden=function() return true end
local replacement=child(.6)
N:Update(plate,"nameplate1")
assert(replacement:GetAlpha()==0 and N.custom[plate].canvas==canvas)
native.IsForbidden=nil
fire("PLAYER_REGEN_ENABLED")
assert(native:GetAlpha()==.4 and replacement:GetAlpha()==0)
local marker={}
local oldSecret,oldAlpha=issecretvalue,replacement.GetAlpha
issecretvalue=function(value) return value==marker end
replacement.GetAlpha=function() return marker end
toggle(false)
assert(not canvas:IsShown())
assert(N.events.events.PLAYER_REGEN_ENABLED)
replacement.GetAlpha,issecretvalue=oldAlpha,oldSecret
fire("PLAYER_REGEN_ENABLED")
assert(replacement:GetAlpha()==.6 and not next(N.events.events))
replacement:SetAlpha(.8); fire("PLAYER_REGEN_ENABLED")
assert(replacement:GetAlpha()==.8)
-- The current CVar API also works on clients without legacy globals.
C_CVar={GetCVar=GetCVar,SetCVar=SetCVar}
GetCVar,SetCVar=nil,nil
toggle(true)
assert(canvas:IsShown() and vars.nameplateShowEnemies=="1")
vars.nameplateShowFriendlyPlayers="1";fire("CVAR_UPDATE","nameplateshowfriendlyplayers")
vars.nameplateShowFriendlyNPCs="1";fire("CVAR_UPDATE","nameplateShowFriendlyNpcs")
assert(db.friendlyPlayers and db.friendlyNPCs)
vars.nameplateShowEnemies="0";fire("CVAR_UPDATE","nameplateShowEnemies"); Drain()
assert(not db.enemies and not canvas:IsShown())
toggle(false)
assert(vars.nameplateShowFriendlyPlayers=="1" and vars.nameplateShowFriendlyNPCs=="1")
assert(vars.nameplateShowEnemies=="0" and replacement:GetAlpha()==.8)
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: nameplate ownership, inactive hooks, pooled children, combat deferral, CVar and alpha restoration")
