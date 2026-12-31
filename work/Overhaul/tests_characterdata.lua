local C=FS.modules.Character
local secret={}
issecretvalue=function(n) return n==secret end
UnitHealthMax=function() return 1234 end
UnitPowerMax=function() return 180 end
UnitDefenseSkill=function() return 292,8 end
UnitResistance=function(unit,school)
    assert(unit=="player")
    return 17,22,school+20,5
end
UnitAttackPower=function() return 125,14,-4 end
UnitAttackSpeed=function() return 2,1.5,2.4 end
UnitDamage=function() return 40.1,59.9,14,16 end
UnitRangedDamage=function() return 2.8,100,140 end
IsRangedWeapon=function() return true end
UnitRangedAttackPower=function() return 200,10,-7 end
GetSpellBonusDamage=function(school) return school*10 end
GetSpellCritChance=function(school) return 7.5+school end
GetSpellBonusHealing=function() return 130 end
GetManaRegen=function() return 10.1,2.9 end
local function stats()
    local map={}
    for _,row in ipairs(C:Stats()) do
        assert(row.text and row.amount and row.name)
        assert(not map[row.name],row.name)
        map[row.name]=row.amount
    end
    return map
end
local s=stats()
assert(s.Health=="1234" and s.Defense=="300" and s["Fire resist"]=="22" and s["Arcane resist"]=="26")
assert(s["Attack power"]=="135" and s["Main hand"]=="40 - 60" and s["Main hand DPS"]=="25.0")
assert(s["Off hand DPS"]=="10.0" and s["Ranged speed"]=="2.40s" and s["Ranged power"]=="203")
assert(s["Holy spell"]=="+20 / 9.5%" and s["Arcane spell"]=="+70 / 14.5%")
assert(s["Bonus healing"]=="130" and s["Mana / 5s"]=="50" and s["Casting / 5s"]=="14")
C:ShowWindow(1)
assert(C:IsOpen() and C.rows[1]:GetText()=="Health")
local layout=C.LayoutText
C.LayoutText=function() error("numeric change triggered a full layout") end
UnitHealthMax=function() return 4321 end
C:RefreshCharacter("UNIT_MAXHEALTH")
assert(C.rows[1].number:GetText()=="4321")
C.LayoutText=layout
C.next:Click()
assert(C.listPage==2 and C.rows[1]:GetText()==C:Stats()[C.rowsPerPage+1].name)
C.prev:Click(); assert(C.listPage==1)
C.root:Hide()
UnitAttackPower=function() return 120,secret,0 end
UnitDefenseSkill=function() return 0/0 end
UnitResistance=function() error("unavailable") end
UnitAttackSpeed=function() return 2 end
IsRangedWeapon=function() return false end
UnitPowerMax=function() return 0 end
s=stats()
assert(not s["Attack power"] and not s.Defense and not s["Fire resist"] and not s["Off hand"])
assert(not s["Ranged speed"] and not s["Holy spell"] and s["Main hand DPS"]=="25.0")

UnitName=function() return "Vale" end
GetNumTitles=function() return 5 end
IsTitleKnown=function(i) return i~=5 end
GetTitleName=function(i)
    if i==1 then return " The Great %s ",true end
    if i==2 then return secret,true end
    if i==3 then return "Archivist",true end
    if i==4 then return "NPC",false end
    return "Unknown"
end
local titles=C:Titles()
assert(#titles==3 and titles[1].id==-1 and titles[2].id==3 and titles[3].text=="The Great Vale")
assert(#C:Titles(" gReAt ")==1 and #C:Titles("[")==0 and #C:Titles("missing")==0)
local deleted
C_EquipmentSet={
    GetEquipmentSetIDs=function() return {32,secret} end,
    GetEquipmentSetInfo=function() return "Dungeon",42,32,true end,
    DeleteEquipmentSet=function(id) deleted=id end
}
assert(#C:EquipmentSets()==1)
local view=setmetatable({page=3,root=CreateFrame("Frame",nil,UIParent)},{__index=C})
view.root.title=view.root:CreateFontString()
view.root.level=view.root:CreateFontString()
local layouts=0
function view:LayoutText() layouts=layouts+1 end
local function unexpected() error("hidden gear work") end
view.RefreshPetView=unexpected; view.RefreshSockets=unexpected; view.RefreshCooldowns=unexpected; view.Stats=unexpected
view.root:Hide(); view:RefreshCharacter(); assert(layouts==0)
view.root:Show(); view:RefreshCharacter(); assert(layouts==1 and view.root.title:GetText()=="Vale")
view.selectedSet=32; view.selectedSetName="Dungeon"; view.delete=CreateFrame("Button",nil,view.root)
view:DeleteSet(); assert(not deleted and view.confirmAction==32)
C_EquipmentSet.GetEquipmentSetInfo=function() return "New set",42,32,false end
view:DeleteSet(); assert(not deleted and not view.confirmAction and not view.selectedSet)
view.selectedSet=32; view.selectedSetName="New set"; view:DeleteSet(); view:DeleteSet()
assert(deleted==32)

local selectedTitle
SetCurrentTitle=function(id) selectedTitle=id end
GetCurrentTitle=function() return selectedTitle or 0 end
C:ShowWindow(1)
assert(C:IsOpen() and C.rows[1]:GetText()=="Health")
C.sideTabs[2]:Click(); C.rows[1]:Click()
assert(C.selectedSet==32 and C.equip:GetAttribute('equipmentset')=="New set")
C.sideTabs[3]:Click(); assert(C.titleSearch:IsShown())
local titlesFn=C.Titles
C.Titles=function() error("damage update queried all titles") end
C:RefreshCharacter("UNIT_DAMAGE")
C.Titles=titlesFn
C.titleSearch:SetText("great"); C.titleSearch.scripts.OnTextChanged(C.titleSearch)
assert(C.listPage==1 and C.rows[1]:GetText()=="The Great Vale" and not C.rows[2]:IsShown())
C.rows[1]:Click(); assert(selectedTitle==1)
C.titleSearch:SetText("["); C.titleSearch.scripts.OnTextChanged(C.titleSearch)
assert(not C.rows[1]:IsShown() and C.sideHeading:GetText()=="No matching titles.")
C.titleSearch:SetText(""); C.titleSearch.scripts.OnTextChanged(C.titleSearch)
C.rows[1]:Click(); assert(selectedTitle==-1)
C.sideTabs[1]:Click(); assert(not C.titleSearch:IsShown())
for index=2,6 do C:SelectPage(index); assert(C.page==index and C.root.title:GetText()=="Vale") end
C:SelectPage(1); assert(C.rows[1]:GetText()=="Health")
C.root:Hide()
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {},' | '))
print('PASS: standalone character stats, filtering, title selection and equipment sets')
