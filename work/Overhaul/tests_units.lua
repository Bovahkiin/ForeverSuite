-- Run after ResetTest and opening the Control Center in the Lua simulator.
local U,T=FS.modules.UnitFrames,FS.Themes
local function matches(a,b)
    return a and b and a[1]==b[1] and a[2]==b[2] and a[3]==b[3]
end
local player,target=U.frames.player,U.frames.target
local cast,icon=target.cast,target.cast.spellIcon
for unit,id in pairs(U.unitGlyph) do
    local f=assert(U.frames[unit])
    assert(f.unitIcon.texture:find(id..".png",1,true))
    assert(f:GetAttribute("unit")==unit and f:GetAttribute("type1")=="target" and f:GetAttribute("type2")=="togglemenu")
    assert(f:GetWidth()==270 and f:GetHeight()==66)
    if unit~="targettarget" then
        local b=f.cast
        assert(b:GetHeight()==20 and b:GetWidth()==270 and b.point[3]=="BOTTOMLEFT" and b.point[5]==0)
    end
end
assert(not U.frames.party1.cast.timerChip and not U.frames.raid1.cast)
local function check(p)
    for unit in pairs(U.unitGlyph) do
        local f=U.frames[unit]
        assert(matches(f.backdropColor,p.surface) and matches(f.healthBG.color,p.button))
        assert(matches(f.unitRail.color,p.accent) and matches(f.unitIcon.color,p.accent))
        assert(matches(f.level.textColor,p.secondary))
        if f.cast then assert(matches(f.cast.barColor,p.accent)) end
    end
    assert(cast==target.cast and icon==cast.spellIcon)
end
local initial=T:Palette()
check(initial)
for i=0,4 do
    local p=T:Palette(i)
    U:RefreshHUDTheme(p); check(p)
end
local custom=FS.Community:Palette(FS.Community.catalog[1])
U:RefreshHUDTheme(custom); check(custom)
U:RefreshHUDTheme(initial)
player.scripts.OnEnter(player)
assert(GameTooltip.unit=="player" and matches(player.border,initial.accent))
player.scripts.OnLeave(player)
assert(matches(player.border,initial.border))
local oldCast,oldChannel,oldSecret=UnitCastingInfo,UnitChannelInfo,issecretvalue
local now,combat=TEST.now,TEST.combat
TEST.now,TEST.combat=1,true
UnitCastingInfo=function() return "Fireball",nil,135812,1000,4000,nil,nil,false end
U:RefreshCast("target")
assert(cast:IsShown() and cast.label:GetText()=="Fireball" and cast.timerChip:IsShown())
assert(icon:IsShown() and icon.texture==135812 and not cast.fallback)
TEST.now=2
cast.scripts.OnUpdate(cast)
assert(math.abs(cast.value-1/3)<.00001 and cast.time:GetText()=="2.0")
UnitCastingInfo=nil
UnitChannelInfo=function() return "Drain",nil,nil,1000,6000,nil,true end
U:RefreshCast("target")
assert(math.abs(cast.value-.8)<.00001 and cast.time:GetText()=="4.0")
assert(icon.texture==134400 and not cast.canInterrupt and matches(cast.barColor,initial.secondary))
local oldSpells=C_Spell
C_Spell={GetSpellTexture=function(id) assert(id==689); return 999689 end}
UnitChannelInfo=function() return "Drain",nil,nil,1000,6000,nil,true,689 end
U:RefreshCast("target")
assert(icon.texture==999689)
C_Spell=oldSpells
U:RefreshHUDTheme(custom)
assert(matches(cast.barColor,custom.secondary) and cast:IsShown() and cast.time:GetText()=="4.0")
U:RefreshHUDTheme(initial)
local marker={}
issecretvalue=function(v) return v==marker end
UnitCastingInfo=function() return "Mist",nil,marker,marker,marker,nil,nil,marker end
U:RefreshCast("target")
assert(cast.minimum==marker and cast.maximum==marker and not cast.timerChip:IsShown())
assert(not cast.canInterrupt and cast.time:GetText()=="" and icon.texture==134400)
UnitCastingInfo=nil; UnitChannelInfo=nil
U:RefreshCast("target")
assert(not cast:IsShown() and cast==target.cast and icon==cast.spellIcon)
TEST.now,TEST.combat=now,combat
UnitCastingInfo,UnitChannelInfo,issecretvalue=oldCast,oldChannel,oldSecret
assert(player==U.frames.player and player.combatBadge and player.rested)
local savedSpells=C_Spell
C_Spell={GetSpellTexture=function(id) assert(id==116); return 909116 end}
local studio=FS.HUDSamples:Create(UIParent,"Unit:target",true)
assert(studio.spell.texture==909116)
C_Spell={GetSpellTexture=function() return nil end}
assert(FS.HUDSamples:Create(UIParent,"Unit:target",true).spell.texture==135846)
C_Spell=savedSpells
print("PASS: main unit headers, palette changes, joined cast panels, channel timing, restricted values and reuse")
