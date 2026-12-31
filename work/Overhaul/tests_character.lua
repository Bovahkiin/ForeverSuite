local T=FS.Themes
local function matches(a,b) return a and b and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
TEST.equipment={[5]={id=6777,current=12,maximum=100}}
GetInventoryItemQuality=function(_,slot) if slot==5 then return 4 end end
GetItemQualityColor=function() return .61,.31,.89 end
GetInventoryItemCount=function(_,slot) return slot==5 and 3 or 1 end
GetInventoryItemCooldown=function(_,slot) if slot==5 then return 5,60 end end
FS.modules.Gear.data=FS.modules.Gear:Snapshot()
FS.modules.Gear.data.averageItemLevel=20
UnitLevel=function(unit) return unit=='pet' and 12 or 60 end
UnitClass=function() return "Hunter" end
local C=FS.modules.Character
CharacterFrame=CreateFrame('Frame',nil,UIParent); CharacterFrame:SetSize(700,550); CharacterFrame:SetPoint('CENTER',UIParent,'CENTER',0,0)
CharacterFrame.NineSlice=CreateFrame('Frame',nil,CharacterFrame)
for i,page in ipairs(C.pages) do _G[page.frame]=CreateFrame('Frame',page.frame,CharacterFrame) end
local opened={}
ToggleCharacter=function(page) opened[page]=(opened[page] or 0)+1; CharacterFrame.activeSubframe=page end
CharacterFrame:Hide(); C:InstallHooks(); C:Apply()
assert(not C:IsOpen() and C.root:GetParent()==UIParent)
C:ShowWindow(1); assert(C:IsOpen() and not CharacterFrame:IsShown())

assert(C.root:GetWidth()==780 and C.root:GetHeight()==592)
assert(C.root.scene.texture:match("Header.png") and C.root.rank.value:GetText()=="20.0")
assert(C.root.durability.value:GetText()=="12%" and C.root.durability.low)
assert(C.root.title:GetText()==UnitName("player") and C.root.level:GetText():find("Hunter"))
local b=C.slots[5]; assert(b.icon.texture==134400 and b.count:GetText()=="3" and b.wear:IsShown() and b.low and b.wear:GetWidth()==4)
assert(b:GetAttribute("type2")=="item" and b:GetAttribute("target-slot")==5)
assert(C.slots[1].icon.desaturated and not C.slots[1].wear:IsShown())
assert(b.cooldown:IsShown() and b.cooldown.cooldownDuration==60)
GetInventoryItemCooldown=nil; C.events.scripts.OnEvent(C.events,"BAG_UPDATE_COOLDOWN"); assert(not b.cooldown:IsShown())
local moved
PickupInventoryItem=function(slot) moved=slot end
b.scripts.OnReceiveDrag(b); assert(moved==5)
local itemLink,socket,handled=GetInventoryItemLink,nil,nil
GetInventoryItemLink=function(_,slot) if slot==5 then return "|Hitem:6777|h[Chest]|h" end end
ItemLocation={CreateFromEquipmentSlot=function(_,slot) return {slot=slot} end}
SocketInventoryItem=function(slot) socket=slot end
IsModifiedClick=function(action) return action=="EXPANDITEM" end
HandleModifiedItemClick=function(link,where) handled=where.slot; return true end
moved=nil; b:Click("RightButton")
assert(socket==5 and not moved and not handled and b:GetAttribute("shift-type2")=="none")
IsModifiedClick=function() return false end
b:Click("LeftButton"); assert(handled==5 and not moved)
GetInventoryItemLink=itemLink; HandleModifiedItemClick=nil
TEST.combat=true; moved=nil; b.scripts.OnReceiveDrag(b); assert(not moved); TEST.combat=false
assert(#C.tabs==6 and C.rows[1]:GetText()=="Health" and C.rows[1].number:GetText()=="100" and C.rowsPerPage==9)
assert(T:Set(T.names[2]))
local total=#TEST.frames
for i=1,4 do
    local pal=T:Palette(i)
    assert(T:Set(T.names[i]))
    assert(matches(C.character.orbit.color,pal.accent) and matches(b.tile.color,{.61,.31,.89}))
    assert(matches(C.slots[1].tile.color,pal.border) and matches(C.tabs[1].indicator.color,pal.accent))
end
assert(#TEST.frames==total)
for i,button in ipairs(C.tabs) do
    button:Click(); assert(next(opened)==nil and C.page==i and not CharacterFrame:IsShown())
    assert(button.indicator:IsShown() and button.fsEclipseSelected)
    if i>1 then
        local native=_G[C.pages[i].frame]
        assert(native:GetParent()==CharacterFrame and C.content:IsShown() and C.records.index==i)
    end
end
C.tabs[1]:Click(); assert(C.character:IsShown() and not C.content:IsShown() and not C.records.data)
C_EquipmentSet={GetEquipmentSetIDs=function() return {42} end,GetEquipmentSetInfo=function() return 'Dungeons',123,42,true end}
C.sideTabs[2]:Click(); C.rows[1]:Click()
assert(C.selectedSet==42 and C.equip:GetAttribute('equipmentset')=='Dungeons' and C.equip:IsShown() and not C.rows[1].number:IsShown())
C.sideTabs[3]:Click(); assert(not C.equip:IsShown() and C.rows[1].dot.texture:match('Crown.png'))
TEST.units.pet={name='Crab',health=120,maxHealth=150,power=60,maxPower=100}
UnitExists=function(unit) return TEST.units[unit]~=nil end
UnitName=function(unit) return TEST.units[unit] and TEST.units[unit].name or 'Player' end
HasPetUI=function() return UnitExists('pet'),true end
GetPetExperience=function() return 40,100 end
C:Apply(); C.sideTabs[4]:Click()
assert(C.model.unit=='pet' and C.petXP:IsShown() and C.petXP.value==40 and C.rows[1].number:GetText()=="Crab" and not b:IsShown())
TEST.combat=true; TEST.units.pet=nil
C.events.scripts.OnEvent(C.events,'UNIT_PET','player'); assert(C.sideMode==4 and not C.petXP:IsShown())
TEST.combat=false; C.events.scripts.OnEvent(C.events,'PLAYER_REGEN_ENABLED'); assert(C.sideMode==1 and C.model.unit=='player' and b:IsShown())
local w,h=UIParent:GetWidth(),UIParent:GetHeight()
UIParent:SetSize(710,450)
FS.db.typography.modules.Character={size=24,scale=1}; FS.Typography:Apply(); C:RefreshCharacter()
assert(C.side:GetWidth()>308 and C.rowsPerPage<9)
assert(C.root:GetHeight()*C.root:GetScale()<=450 and C.root:GetWidth()*C.root:GetScale()<=710)
UIParent:SetSize(w,h)
FS.db.typography.modules.Character=nil; FS.Typography:Apply()
TEST.combat=true; FS:SetModuleEnabled('Character',false); assert(C.pending and C.root:IsShown())
TEST.combat=false; C:Apply(); assert(not C.root:IsShown() and CharacterFrame.NineSlice:GetAlpha()==1 and PaperDollFrame:GetAlpha()==1 and CharacterFrame:GetWidth()==700 and CharacterFrame:GetScale()==1 and not CharacterFrame.fsFitScale)
FS:SetModuleEnabled('Character',true); assert(not C.root:IsShown()); C:ShowWindow(1); assert(C.root:IsShown())
print("PASS: character tabs, quality, durability, cooldowns, drag, sets, pet, font scaling, combat and restore")
