-- A roster burst may wait for the next frame. Health, power, roles and
-- group transitions cannot wait, and no stale sweep can repaint old units.
Drain()
local U=FS.modules.UnitFrames
local raid,role=true,"DAMAGER"
function IsInRaid() return raid end
function GetNumGroupMembers() return raid and 40 or 5 end
function UnitGroupRolesAssigned() return role end
for i=1,40 do
    local unit={name="Ally "..i,player=true,class="MAGE",health=815,maxHealth=1000,power=700,maxPower=1000}
    TEST.units["raid"..i]=unit
    if i<=4 then TEST.units["party"..i]=unit end
end
local db=FS.db.unitFrames
db.showParty=true; db.showRaid=true; db.autoRaidSize=true
U:SettingsChanged()
Drain()
local function event(key,unit) U.events.scripts.OnEvent(U.events,key,unit) end
local orig,count=U.RefreshUnit,0
U.RefreshUnit=function(self,unit,key,...)
    if key=="GROUP_ROSTER_UPDATE" and unit:match("^raid") then count=count+1 end
    return orig(self,unit,key,...)
end
local f=U.frames.raid1
TEST.combat=true
for _=1,25 do event("GROUP_ROSTER_UPDATE") end
assert(count==0)
TEST.units.raid1.health=512
TEST.units.raid1.power=430
event("UNIT_HEALTH","raid1")
event("UNIT_POWER_UPDATE","raid1")
assert(f.health.value==512 and f.power.value==430)
role="HEALER"
event("PLAYER_ROLES_ASSIGNED")
assert(f.groupRoleArt=="Plus")
TEST.units.raid1.name="Newest"
Drain()
assert(count==40 and f.name:GetText():find("Newest",1,true))
event("GROUP_ROSTER_UPDATE")
raid=false
event("GROUP_ROSTER_UPDATE")
assert(U.frames.party1.unitReady and not f.unitReady)
Drain()
assert(count==40 and not f.unitReady and not U.rosterFlush)
TEST.combat=false
event("PLAYER_REGEN_ENABLED")
raid=true
event("GROUP_ROSTER_UPDATE")
Drain()
count=0
event("GROUP_ROSTER_UPDATE")
assert(U.rosterFlush)
FS:SetModuleEnabled("UnitFrames",false)
Drain()
assert(not U.active and not U.rosterFlush and count==0)
FS:SetModuleEnabled("UnitFrames",true)
Drain()
assert(U.active and count==0 and f:GetAttribute("unit")=="raid1")
print("PASS: one visual sweep per raid burst with immediate health, power, roles and group transitions")
