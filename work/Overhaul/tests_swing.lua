local C,T=FS.modules.Combat,FS.Themes
local oldTexture,textureReads=GetInventoryItemTexture,0
GetInventoryItemTexture=function(unit,slot)
    assert(unit=="player")
    textureReads=textureReads+1
    return 80000+slot
end
local locations={[101]="INVTYPE_WEAPON",[102]="INVTYPE_WEAPONOFFHAND",[103]="INVTYPE_SHIELD",[104]="INVTYPE_RANGEDRIGHT"}
C_Item=C_Item or {}
function C_Item.GetItemInfoInstant(id) return id,"Weapon","Weapon",locations[id],100,2 end
local mainSpeed,offSpeed=2,1.5
function UnitAttackSpeed() return mainSpeed,offSpeed end
function UnitRangedDamage() return 2.8 end
local function event(key,...) C.swingEvents.scripts.OnEvent(C.swingEvents,key,...) end
local db=C:Data()
db.swingTimer=true; db.swingRanged=true
C:UpdateSwingTimer()
local f=C.swingFrame
local m,o,r=f.mainBar,f.offBar,f.rangedBar
TEST.equipment={[16]={id=101},[17]={id=103},[18]={id=104}}
local function color(actual,expected)
    return actual[1]==expected[1] and actual[2]==expected[2] and actual[3]==expected[3]
end
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
assert(not C:TriggerSwing("off")) -- a shield is not a weapon
TEST.equipment[16]=nil
assert(not C:TriggerSwing("main"))
TEST.equipment[16]={id=101}; TEST.equipment[17]={id=102}
assert(not f:IsShown())
local count=#TEST.frames
TEST.combat=true
event("PLAYER_SWING",2000,0)
assert(f:IsShown() and f:GetHeight()==22 and m.card:IsShown() and m.range==2)
assert(m.timer:GetText()=="2.0s" and not o.card:IsShown() and not r.card:IsShown())
event("PLAYER_SWING",1.5,1)
assert(f:GetHeight()==44 and o.card:IsShown() and o.card.point[5]==m.card.point[5]-22)
assert(m.glyph.texture==80016 and o.glyph.texture==80017 and o.glyph.coords[1]==.07)
local reads=textureReads
for _=1,10 do event("PLAYER_SWING",2000,0); C:TickSwingTimer() end
assert(textureReads==reads)
assert(color(m.barColor,T:Palette().accent) and color(o.barColor,T:Palette().secondary))
assert(m.label:GetText()==FS.L.M_COMBAT_MAIN_HAND and o.label:GetText()==FS:Tr("SWING_OFF"))
TEST.now=TEST.now+.5
f:GetScript("OnUpdate")(f,.5)
assert(m.timer:GetText()=="1.5s" and o.timer:GetText()=="1.0s" and math.abs(m.value-.5)<1e-6)
mainSpeed=1
event("UNIT_ATTACK_SPEED","player")
assert(m.range==1 and math.abs(m.value-.25)<1e-6)
event("PLAYER_SWING",0,0)
assert(not m.card:IsShown() and o.card:IsShown() and f:GetHeight()==22 and o.card.point[5]==-1)
event("PLAYER_SWING",2800,2)
assert(r.glyph.texture==80018)
assert(r.card:IsShown() and not o.card:IsShown() and not m.card:IsShown() and r.row==0)
assert(r.timer:GetText()=="2.8s" and r.label:GetText()==FS:Tr("SWING_RANGED"))
event("PLAYER_EQUIPMENT_CHANGED",18)
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
db.swingRanged=false
assert(not C:TriggerSwing("ranged"))
db.swingRanged=true
assert(C:TriggerSwing("ranged"))
TEST.now=TEST.now+3
C:TickSwingTimer()
assert(not f:IsShown() and not f:GetScript("OnUpdate") and #TEST.frames==count)
TEST.combat=false

-- The editor and thumbnails share the live renderer and do not start an attack.
local sample=CreateFrame("Frame",nil,UIParent)
sample:SetSize(240,66)
C:DrawSwingSamples(sample,false)
assert(sample.mainBar.glyph.texture:match("INV_Sword_04$"))
assert(sample.offBar.glyph.texture:match("INV_Weapon_ShortBlade_15$"))
assert(sample.rangedBar.glyph.texture:match("INV_Weapon_Bow_07$"))
assert(sample.mainBar.palette==T:Palette(false))
local first=sample.mainBar
local frames=#TEST.frames
for i=1,#T.names do
    C:DrawSwingSamples(sample,i)
    assert(first==sample.mainBar and color(first.barColor,T:Palette(i).accent))
    assert(color(sample.offBar.barColor,T:Palette(i).secondary))
end
local spec=FS.Community.catalog[1]
local p=FS.Community:Palette(spec)
C:DrawSwingSamples(sample,p)
assert(#TEST.frames==frames and first.palette==p and first.timer:GetText()=="0.8s")
assert(not f:IsShown() and not sample:GetScript("OnUpdate"))
assert(T:Set(spec.base,spec))
C:SetSwingPreview(true)
assert(f:IsShown() and f:GetHeight()==66 and not f:GetScript("OnUpdate"))
assert(color(m.barColor,p.accent) and color(o.barColor,p.secondary))
assert(m.timer:GetText()==first.timer:GetText() and r.row==2 and f.rangedEnd==0)
event("PLAYER_REGEN_ENABLED")
assert(f:IsShown() and m.timer:GetText()=="0.8s")
C:SetSwingPreview(false)
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
assert(C:TriggerSwing("main",2))
local finish=f.mainEnd
C:SetSwingPreview(true)
TEST.now=TEST.now+.5
C:SetSwingPreview(false)
assert(f.mainEnd==finish and m.range==2 and m.timer:GetText()=="1.5s" and f:GetScript("OnUpdate"))
assert(m.glyph.texture==80016 and not m.glyph.color)
assert(f:GetHeight()==22 and m.card:IsShown() and not r.card:IsShown())
assert(C:TriggerSwing("ranged"))
C:SetSwingPreview(true)
db.swingRanged=false; C:UpdateSwingTimer()
assert(f:IsShown() and r.timer:GetText()=="1.6s")
C:SetSwingPreview(false)
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
db.swingTimer=false; C:UpdateSwingTimer()
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
-- Native timers can be replaced during a UI rebuild or edited while disabled.
local oldNative=SwingTimerFrame
local native=CreateFrame("Frame",nil,UIParent)
SwingTimerFrame=native; native:SetAlpha(.7); native:EnableMouse(true)
db.swingTimer=true; C:UpdateSwingTimer()
assert(native:GetAlpha()==0 and not native:IsMouseEnabled())
SwingTimerFrame=nil
db.swingTimer=false; C:UpdateSwingTimer()
assert(native:GetAlpha()==.7 and native:IsMouseEnabled())
SwingTimerFrame=native; native:SetAlpha(.4)
C:UpdateSwingTimer(); assert(native:GetAlpha()==.4)
db.swingTimer=true; C:UpdateSwingTimer(); assert(native:GetAlpha()==0)
db.swingTimer=false; C:UpdateSwingTimer(); assert(native:GetAlpha()==.4)
SwingTimerFrame=oldNative
local oldSecret,hidden=issecretvalue,{}
issecretvalue=function(value) return value==hidden end
GetInventoryItemTexture=function() return hidden end
db.swingTimer=true; C:UpdateSwingTimer()
assert(C:TriggerSwing("main",2) and m.glyph.texture==100)
GetInventoryItemTexture=function() return 90016 end
event("PLAYER_EQUIPMENT_CHANGED",16)
assert(C:TriggerSwing("main",2) and m.glyph.texture==90016)
db.swingTimer=false; C:UpdateSwingTimer()
GetInventoryItemTexture,issecretvalue=oldTexture,oldSecret
print("PASS: weapon-specific swings, compact rows, themed samples, clock and preview isolation")
local layout=FS.LayoutPresets:CreatePreview(UIParent)
local visual=layout.parts.SwingTimer.frame.visual
for i=1,4 do
    FS.LayoutPresets:Preview(layout,"Minimal",i)
    assert(visual.art.mainBar.palette==T:Palette(i) and visual.art.rangedBar.row==2)
    assert(visual:GetHeight()==66 and visual:GetWidth()==240)
end
print("PASS: weapon timer samples in layout presets")
