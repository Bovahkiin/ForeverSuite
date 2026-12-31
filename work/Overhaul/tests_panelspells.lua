local P=FS.GamePanels
local v=P.views.Spellbook
local reads,autocast,pet,moved=0,false,true,nil
Enum=Enum or {}; Enum.SpellBookSpellBank={Player=0,Pet=1}; Enum.SpellBookItemType={Spell=1,FutureSpell=2,Flyout=3,PetAction=4}
local secret={}
issecretvalue=function(x) return x==secret end
local slotReads,spellReads=0,0
C_Spell={GetSpellTexture=function(id)
    spellReads=spellReads+1
    if id==4008 then return 8908 end
    if id==3001 then return 8901 end
    if id==222 then return 8922 end
end}
C_SpellBook={
    GetNumSpellBookSkillLines=function() return 3 end,
    GetSpellBookSkillLineInfo=function(i)
        return {name="School "..i,iconID=i==2 and "Interface\\Icons\\Spell_Arcane_Blink" or 1234,
            itemIndexOffset=(i-1)*15,numSpellBookItems=15,shouldHide=i==3}
    end,
    HasPetSpells=function() return pet and 1 or 0 end,
    GetSpellBookItemInfo=function(i,bank)
        reads=reads+1
        if bank==1 then return {name="Claw",iconID=secret,actionID=8,spellID=222,itemType=4} end
        if i==30 then return {name=secret} end
        if i==29 then return {name="Portals",iconID=421,actionID=55,itemType=3} end
        local art=({[6]="Interface\\Icons\\Spell_Frost_Frostbolt02",[7]=0,[8]=secret,[9]=134400})[i] or 55
        return {name="Ability "..i,subName="Rank 1",actionID=4000+i,spellID=4000+i,
            itemType=i==3 and 2 or 1,iconID=art,isPassive=i==2,isOffSpec=i==4}
    end,
    GetSpellBookItemTexture=function(i,bank)
        slotReads=slotReads+1
        if bank==0 and i==7 then return 7807 end
        if bank==0 and i==8 then return secret end
    end,
    GetSpellBookItemDescription=function(i) return "Info "..i end,
    GetSpellBookItemLevelLearned=function(i) return i+1 end,
    GetSpellBookItemAutoCast=function() return true,autocast end,
    ToggleSpellBookItemAutoCast=function(i,bank) assert(bank==1 and i==1); autocast=not autocast end,
    GetSpellBookItemLink=function(i) return "spell:"..i end,
    IsSpellBookItemLowRank=function(i) return i==5 end,
    PickupSpellBookItem=function(i,bank) moved=bank..":"..i end,
}
GetFlyoutInfo=function() return "Portals",nil,2,true end
GetFlyoutSlotInfo=function(_,i) return 3000+i,0,i==1,"City portal" end
assert(P:Show("Spellbook"))
local c=v.catalog
assert(#v.pages==4 and #c.data==30 and c.selected.name=="Ability 1")
assert(v.tabs[2].image:GetTexture()==1234)
assert(v.tabs[3].image:GetTexture()=="Interface\\Icons\\Spell_Arcane_Blink")
assert(c.icon:GetTexture()==55 and c.buttons[1].icon:GetTexture()==55)
assert(c.buttons[6].icon:GetTexture()=="Interface\\Icons\\Spell_Frost_Frostbolt02")
assert(c.buttons[7].icon:GetTexture()==7807 and c.buttons[8].icon:GetTexture()==8908)
assert(c.buttons[9].icon:GetTexture()==134400)
local lookups=slotReads+spellReads
assert(c.secure:GetAttribute("type1")=="spell" and c.secure:GetAttribute("spell1")==4001)
assert(FS.Context.spellID==4001 and c.description:GetText():find("Info 1"))
local before=reads
C_SpellBook.GetSpellBookItemCooldown=function(i) if i==1 then return {startTime=2,duration=15,modRate=1} end end
v.events.scripts.OnEvent(v.events,"SPELL_UPDATE_COOLDOWN")
assert(c.buttons[1].spellCooldown:IsShown() and c.origin.spellCooldown.cooldownDuration==15 and reads==before)
C_SpellBook.GetSpellBookItemCooldown=function() return {startTime=secret,duration=secret} end
v.events.scripts.OnEvent(v.events,"SPELL_UPDATE_COOLDOWN")
assert(not c.buttons[1].spellCooldown:IsShown() and not c.origin.spellCooldown:IsShown() and reads==before)
assert(slotReads+spellReads==lookups)
c.buttons[2]:Click(); assert(c.selected.passive and not c.secure:IsShown() and not c.secure:GetAttribute("type1"))
c.buttons[3]:Click(); assert(c.selected.future and not c.selected.drag)
c.buttons[4]:Click(); assert(not c.secure:IsShown())
c.buttons[1].scripts.OnDragStart(c.buttons[1]); assert(moved=="0:1")
local n=reads
c.next:Click(); assert(c.selected.name=="Ability 13")
c.search:SetText("City"); c.search.scripts.OnTextChanged(c.search)
assert(c.selected.name=="City portal" and c.secure:GetAttribute("spell1")==3001 and reads==n)
assert(c.icon:GetTexture()==8901)
c.clear:Click(); c.filterButton:Click(); v.host.storageMenu.rows[4]:Click()
assert(#c.filtered==1 and c.selected.passive)
v:Select("pet")
assert(c.selected.name=="Claw" and c.secure:GetAttribute("spell1")==222)
assert(c.icon:GetTexture()==8922 and c.buttons[1].icon:GetTexture()==8922)
c.extra:Click(); assert(autocast and c.selected.autocast)
c.buttons[1]:Click("RightButton"); assert(not autocast)
TEST.combat=true; c.extra:Click(); assert(not autocast); TEST.combat=false
pet=false; v:Render(); assert(v.page.key=="all" and #v.pages==3)
local total=#TEST.frames
for i=1,4 do v:Select("line2"); v:Select("all") end
assert(#TEST.frames==total)
v:Close(); assert(not c.data and not c.selected and not c.secure:GetAttribute("spell1") and not v.events.events.SPELLS_CHANGED)
C_SpellBook=nil; GetNumSpellTabs=function() return 1 end
GetSpellTabInfo=function() return "Magic",123,0,1 end
GetSpellBookItemName=function() return "Arcane", "Rank 2" end
GetSpellBookItemInfo=function() return "SPELL",67 end
GetSpellBookItemTexture=function() return "Interface\\Icons\\Spell_Arcane_Blink" end
P:Show("Spellbook"); assert(c.selected.name=="Arcane" and c.secure:GetAttribute("spell1")==67)
assert(c.icon:GetTexture()=="Interface\\Icons\\Spell_Arcane_Blink")
print("PASS: spells, ranks, pets, secure actions, search, filters, flyouts, drag, pooling and classic fallbacks")
