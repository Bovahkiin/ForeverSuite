local A,U=FS.modules.ActionBars,FS.modules.UnitFrames
local B,C,D=FS.modules.Buffs,FS.modules.Combat,FS.modules.Cooldowns
local function toggle(module,on)
    FS:SetModuleEnabled(module.name,on)
    assert(FS:IsModuleEnabled(module.name)==on,module.name)
end
local function regen(module)
    module.events:GetScript("OnEvent")(module.events,"PLAYER_REGEN_ENABLED")
end
local function enabled(module,event,on)
    assert((not not module.events.events[event])==on,module.name.." "..event)
end
-- Another addon owns its bar and controls a native action through its own
-- secure click handler and attributes. FS2 must leave all of them intact.
local gse=CreateFrame("Frame","GSEActionBar1",UIParent)
local click=function() end
gse:SetAlpha(.57)
ActionButton1:SetAttribute("type","click")
ActionButton1:SetAttribute("clickbutton",gse)
ActionButton1:SetScript("OnClick",click)
BagsBar=CreateFrame("Frame",nil,UIParent)
BagsBar:SetScale(.84)
local divider=CreateFrame("Frame",nil,BagsBar)
BagsBar.HorizontalDividersPool={EnumerateActive=function()
    local d=divider; return function() local old=d; d=nil; return old end
end}
function BagsBar:UpdateDividers() divider:SetAlpha(.43) end
local extra=CreateFrame("Button",nil,MainActionBar)
extra.icon=extra:CreateTexture()
extra.icon:SetPoint("TOPLEFT",extra,"TOPLEFT",5,-2)
extra.icon:SetTexCoord(.15,.83,.15,.83)
MainActionBar.actionButtons[#MainActionBar.actionButtons+1]=extra
A:SettingsChanged()
local pooled=A.buttons[extra]
table.remove(MainActionBar.actionButtons)
BagsBar:UpdateDividers()
toggle(A,false); Drain()
assert(not next(A.events.events))
assert(not pooled.slot:IsShown() and extra.icon.coords[1]==.15)
assert(not A.decorationDriver:IsShown() and not A.events:GetScript("OnUpdate"))
assert(divider:GetAlpha()==.43 and BagsBar:GetScale()==.84)
local icon=ActionButton1.icon
icon:SetTexCoord(.13,.88,.13,.88)
BagsBar:SetScale(.68)
for i=1,2 do
    A:SettingsChanged(); FS.Style:Bars(); BagsBar:UpdateDividers(); Drain()
    assert(divider:GetAlpha()==.43 and BagsBar:GetScale()==.68 and icon.coords[1]==.13)
    toggle(A,true)
    enabled(A,"ADDON_LOADED",true)
    assert(divider:GetAlpha()==0 and icon.coords[1]==.07)
    TEST.combat=true; toggle(A,false); assert(A.pending)
    TEST.combat=false; regen(A)
    assert(not next(A.events.events))
    assert(divider:GetAlpha()==.43 and BagsBar:GetScale()==.68 and icon.coords[1]==.13)
    assert(gse:GetAlpha()==.57 and ActionButton1:GetAttribute("type")=="click")
    assert(ActionButton1:GetAttribute("clickbutton")==gse and ActionButton1:GetScript("OnClick")==click)
end
local K=FS.modules.Bindings
toggle(K,true); assert(K:OpenQuickBindings())
local keyOverlay=assert(K.quick.buttons[ActionButton1])
keyOverlay:Click(); assert(K.capturing)
toggle(K,false); assert(not K.quick:IsShown() and not K.capturing and not K:OpenQuickBindings())
toggle(K,true); assert(K:OpenQuickBindings()); K.quick:Hide()
-- Disabled frames neither consume unit updates nor override later native changes.
toggle(U,false)
PartyFrame=CreateFrame("Button",nil,UIParent)
FS.db.unitFrames.showParty=true
for i=1,2 do
    PlayerFrame:SetAlpha(.62); PlayerFrame:EnableMouse(false); PartyFrame:SetAlpha(.48)
    U:SettingsChanged(); enabled(U,"UNIT_HEALTH",false); enabled(U,"GROUP_ROSTER_UPDATE",false)
    assert(PlayerFrame:GetAlpha()==.62 and not PlayerFrame:IsMouseEnabled() and PartyFrame:GetAlpha()==.48)
    toggle(U,true); enabled(U,"UNIT_HEALTH",true); enabled(U,"GROUP_ROSTER_UPDATE",true)
    assert(PlayerFrame:GetAlpha()==0 and PartyFrame:GetAlpha()==0)
    PlayerFrame:SetAlpha(.72); assert(PlayerFrame:GetAlpha()==0)
    TEST.combat=true; toggle(U,false); assert(U.pending and PlayerFrame:GetAlpha()==0)
    TEST.combat=false; regen(U); enabled(U,"UNIT_HEALTH",false)
    assert(not next(U.events.events))
    assert(PlayerFrame:GetAlpha()==.72 and not PlayerFrame:IsMouseEnabled() and PartyFrame:GetAlpha()==.48)
    assert(not U.totTicker:IsShown() and not U.frames.player.watched)
end
-- Release meter ownership once. The next cycle must use the current setting.
toggle(C,false)
local meter,writes="0",0
C_DamageMeter={}
C_CVar={GetCVar=function(k) if k=="damageMeterEnabled" then return meter end end,
    SetCVar=function(k,v) if k=="damageMeterEnabled" then assert(not TEST.combat); meter=v; writes=writes+1 end end}
C:Data().report=true; C:Data().swingTimer=true
toggle(C,true); assert(meter=="1" and writes==1 and C.swingListening)
TEST.combat=true; toggle(C,false); assert(writes==1)
TEST.combat=false; regen(C)
assert(meter=="0" and writes==2 and not C.swingListening and not C.swingFrame:IsShown())
meter="1"; C:SettingsChanged(); toggle(C,true); toggle(C,false)
assert(meter=="1" and writes==2)
B:Data().reminders={[123456]=true}
toggle(B,true); assert(B.reminder and B.reminder:IsShown())
toggle(B,false); B:UpdateReminder(); Drain(); enabled(B,"UNIT_AURA",false)
assert(not B.reminder:IsShown())
toggle(B,true); enabled(B,"UNIT_AURA",true)
local strip=D:CreateStrip()
strip:SetScript("OnUpdate",function() end); strip:Show()
toggle(D,false); enabled(D,"SPELL_UPDATE_COOLDOWN",false)
assert(not strip:IsShown() and not strip:GetScript("OnUpdate"))
D:Data().seeded=false
D:Data().spells={[6552]="General"}
IsLoggedIn=function() return true end
UnitClass=function() return "Warrior","WARRIOR" end
IsSpellKnown=function(id) return id==6552 or id==871 end
toggle(D,true); enabled(D,"SPELL_UPDATE_COOLDOWN",false)
assert(D:Data().spells[6552]=="General" and D:Data().spells[871]=="Defensive")
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}, " | "))
print("PASS: repeated bars, unit frames, combat, buffs and cooldown switches, secure clicks, pooled buttons and native ownership")

-- A closed spell list with no pins or interrupt icon needs no spell updates.
local d=D:Data()
d.strip=true; d.interruptReady=false; D:SettingsChanged()
enabled(D,"SPELL_UPDATE_COOLDOWN",false)
D:ShowWindow(); enabled(D,"SPELL_UPDATE_COOLDOWN",true); enabled(D,"SPELL_UPDATE_USABLE",false)
D.window:Hide(); enabled(D,"SPELL_UPDATE_COOLDOWN",false)
D.selected={id=6552}; D.actions[4].run(D)
enabled(D,"SPELL_UPDATE_COOLDOWN",true); enabled(D,"SPELL_UPDATE_USABLE",false)
D.actions[4].run(D); enabled(D,"SPELL_UPDATE_COOLDOWN",false)
d.interruptReady=true; D:SettingsChanged()
enabled(D,"SPELL_UPDATE_USABLE",true); enabled(D,"SPELL_UPDATE_CHARGES",true)
d.interruptReady=false; D:SettingsChanged()
enabled(D,"SPELL_UPDATE_USABLE",false); enabled(D,"SPELLS_CHANGED",false)

local b=B:Data()
b.showReminder=false; b.styleAuras=false; b.reminderGroup="Group"; B:SettingsChanged()
enabled(B,"GROUP_ROSTER_UPDATE",false); enabled(B,"UNIT_AURA",false)
B:ShowWindow(); enabled(B,"UNIT_AURA",true)
B.window:Hide(); enabled(B,"UNIT_AURA",false)
b.showReminder=true; b.reminders={}; B:SettingsChanged()
enabled(B,"GROUP_ROSTER_UPDATE",false)
B.actions[1].run(B,"123")
enabled(B,"GROUP_ROSTER_UPDATE",true); enabled(B,"UNIT_AURA",true)
B.selected={id=123}; B.actions[2].run(B)
enabled(B,"GROUP_ROSTER_UPDATE",false); enabled(B,"UNIT_AURA",false)
b.styleAuras=true; B:SettingsChanged(); enabled(B,"UNIT_AURA",true)

C:Data().report=false
toggle(C,true)
assert(C.swingListening)
enabled(C,"ENCOUNTER_START",false); enabled(C,"DAMAGE_METER_COMBAT_SESSION_UPDATED",false)
enabled(C,"COMBAT_LOG_EVENT_UNFILTERED",false)
C:Data().report=true; C:Data().historyLimit=10; C:SettingsChanged()
enabled(C,"ENCOUNTER_START",true)
C:Data().historyLimit=0; C:SettingsChanged(); enabled(C,"ENCOUNTER_START",false)
print("PASS: inactive cooldown, aura, combat and history listeners sleep independently and wake with their feature")

local db=FS.db.unitFrames
db.showPet=false; db.showFocus=false; db.showTargetTarget=false; db.showParty=false; db.showRaid=false
TEST.combat=true; toggle(U,true); enabled(U,"PLAYER_REGEN_ENABLED",true)
TEST.combat=false; regen(U); enabled(U,"UNIT_HEALTH",true)
local extras={"UNIT_PET","UNIT_HAPPINESS","PET_UI_UPDATE","PLAYER_FOCUS_CHANGED","UNIT_TARGET","GROUP_ROSTER_UPDATE","PLAYER_ROLES_ASSIGNED"}
for _,event in ipairs(extras) do enabled(U,event,false) end
db.showPet=true; db.showFocus=true; db.showTargetTarget=true; db.showParty=true
U:SettingsChanged()
for _,event in ipairs(extras) do enabled(U,event,true) end
TEST.combat=true; toggle(A,true); enabled(A,"PLAYER_REGEN_ENABLED",true)
TEST.combat=false; regen(A); enabled(A,"PLAYER_REGEN_DISABLED",true)
print("PASS: optional unit events follow the active layout, deferred unit and bar reactivation survives combat")

local N,plates=FS.modules.Nameplates,FS.db.nameplates
plates.showCast=false; plates.showQuest=false; plates.debuffs=false
toggle(N,true); N:SettingsChanged()
local signals={"UNIT_SPELLCAST_START","UNIT_SPELLCAST_CHANNEL_STOP","QUEST_LOG_UPDATE","UNIT_AURA"}
for _,event in ipairs(signals) do enabled(N,event,false) end
local rules=FS.Extensions:Data().npcRules
rules[123]={showCast=true,showQuest=true,debuffs=true}; N:SettingsChanged()
for _,event in ipairs(signals) do enabled(N,event,true) end
rules[123]=nil; N:SettingsChanged()
for _,event in ipairs(signals) do enabled(N,event,false) end
plates.showCast=true; plates.showQuest=true; plates.debuffs=true; N:SettingsChanged()
for _,event in ipairs(signals) do enabled(N,event,true) end
toggle(N,false); assert(not next(N.events.events))
print("PASS: no cast, quest and aura signals for inactive plate features, NPC rules remain supported")
