local H,S=FS.HUD,FS.HUDSamples
local restricted={}
issecretvalue=function(x) return x==restricted end
local lookups=0
GetSpellInfo=nil
C_Spell={
    GetSpellTexture=function(id)
        lookups=lookups+1
        if id==10 then return 134400,123456 end
        if id==11 then return restricted end
        if id==12 then error("spell unavailable") end
        if id==13 then return "Interface\\Icons\\INV_Misc_QuestionMark.blp" end
        if id>=14 then return 200000+id end
    end,
    GetSpellInfo=function(id)
        if id==13 then return {iconID=0,originalIconID=990013} end
    end,
}
assert(H:SpellTexture(116,870001)==870001)
assert(H:SpellTexture(116,"870002")==870002)
assert(H:SpellTexture(116,"Interface/Icons/Spell_Frost_Frostbolt02.blp")=="Interface\\Icons\\Spell_Frost_Frostbolt02.blp")
assert(not H:SpellTexture(116,restricted))
assert(not H:SpellTexture(restricted,nil,restricted))
assert(lookups==0)
assert(H:SpellTexture(10,0)==123456)
assert(H:SpellTexture(11)==nil and H:SpellTexture(12,nil,134400)==134400)
assert(H:SpellTexture(13,134400)==990013)
assert(H:SpellTexture(14,"Interface\\AddOns\\ForeverSuiteBeta\\spells.png")==200014)
assert(H:SpellTexture(15,-1)==200015 and H:SpellTexture(16,0/0)==200016)
assert(select("#",H:SpellTexture(nil,nil))==1)
local f=S:Create(UIParent,"BuffReminder",true)
S:Paint(f,FS.Themes:Palette())
assert(f.buffIcon.texture==201459 and not f.buffIcon.color)
local ids={100,78,772,1715,7384,7386,6552,5308,1680,12294,2687,6673}
for i,id in ipairs(ids) do assert(S:ActionIcon(i)==200000+id) end
local cooldowns=FS.modules.Cooldowns
local d=cooldowns:Data()
d.spells={[116]="General"}; d.knownOnly=false; d.showReady=true
C_Spell.GetSpellCooldown=function() return {startTime=GetTime(),duration=15,isEnabled=true,isOnGCD=false} end
C_Spell.GetSpellName=function(id) return "Spell "..id end
IsPlayerSpell=function(id) return id==116 end
cooldowns:ShowWindow()
local cell=cooldowns.window.cells[1]
local icon=cell.fsGameIcon
assert(icon and icon.texture==200116 and not icon.color)
d.strip=true; d.pins={116}
C_Spell.GetSpellCooldown=function(id) return {startTime=GetTime(),duration=id==116 and 15 or 0,isEnabled=true,isOnGCD=false} end
cooldowns:RefreshStrip()
assert(cooldowns.stripFrame.cells[1].icon.texture==200116)
cooldowns.rows={{text="No spell"}}
cooldowns:Render()
assert(not cell.fsGameIcon and not icon:IsShown())
d.spells={[1459]="General"}; cooldowns:Refresh()
assert(cell.fsGameIcon==icon and icon.texture==201459 and icon:IsShown())
cooldowns.window:Hide()
C_Spell=nil
GetSpellTexture=function(id) if id==100 then return 999001 end end
GetSpellInfo=function(id) if id==116 then return "Frostbolt",nil,999002 end end
assert(S:ActionIcon(1)==999001 and H:SpellTexture(116)==999002)
for i=2,12 do assert(S:ActionIcon(i):match("^Interface\\Icons\\")) end
print("PASS: native spell textures, overrides, safe paths, missing and protected values, preview art and legacy fallback")
