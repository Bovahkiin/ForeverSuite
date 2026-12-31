local P=FS.GamePanels
local view=P.views.Professions
local active,line=true,171
local tracked,favorite,toolRequired=false,false,false
local cast,picked,request,unlearn=0,nil,nil,nil
local ids,recipes={},{}
for i=1,18 do
    ids[i]=1000+i
    recipes[ids[i]]={name="Elixir "..i,icon=132798,learned=i~=18,numAvailable=8,relativeDifficulty=i%4}
end
Enum=Enum or {}; Enum.SpellBookSpellBank={Player=0}; Enum.TradeskillRecipeType={Enchant=5,Gathering=6,Salvage=7}
GetProfessions=function() return 7,nil,42 end
GetProfessionInfo=function(i)
    if i==7 then return "Alchemy",10,176,225,2,4,171,3,nil,nil,"Expert" end
    if i==42 then return "Cooking",18,63,75,1,7,185 end
end
StaticPopup_Show=function(name,profession,_,id) unlearn={name,profession,id} end
C_SpellBook={
    GetSpellBookItemInfo=function(i,b)
        assert(b==0)
        return {spellID=900+i,name="Skill "..i,iconID=40+i}
    end,
    PickupSpellBookItem=function(i) picked=i end,
}
local itemAvailable=40
C_Item=C_Item or {}
C_Item.GetItemCount=function() return itemAvailable end
C_Item.GetItemInfo=function(id) return "Test "..id,"|Hitem:"..id.."|h[Test]|h" end
C_Item.GetItemLocation=function(id) return {guid=id} end
C_Item.GetItemLink=function(loc) return loc.guid end
C_Item.GetItemID=function(loc) return loc.guid=="salvage" and 938 or 10 end
local function slot(required,id,qty,alt)
    local reagents={{itemID=id}}
    if alt then reagents[2]={itemID=alt} end
    return {quantityRequired=qty,required=required,reagents=reagents,dataSlotIndex=id}
end
local targets={"enchantee"}
C_TradeSkillUI={
    GetChildProfessionInfo=function() return {professionID=0} end,
    GetBaseProfessionInfo=function() return {professionID=active and line or 0,professionName="Alchemy",skillLevel=176,maxSkillLevel=225} end,
    CanTradeSkillShowCraftingUI=function(id) return id==905 end,
    GetAllRecipeIDs=function() return ids end,
    GetRecipeInfo=function(id) return recipes[id] end,
    GetRecipeRequirements=function() return {{name="Alchemy kit",met=not toolRequired}} end,
    IsRecipeTracked=function(id,recraft) return tracked==id and not recraft end,
    SetRecipeTracked=function(id,value,recraft) assert(not recraft); tracked=value and id end,
    IsRecipeFavorite=function(id) return favorite==id end,
    SetRecipeFavorite=function(id,value) favorite=value and id end,
    GetRecipeSchematic=function(id)
        local slots={slot(true,10,2)}
        if id==1002 then
            slots[1]=slot(true,10,2,20); slots[2]=slot(false,30,1)
        elseif id==1003 then
            for i=2,8 do slots[i]=slot(true,30+i,1) end
        end
        return {recipeType=id==1004 and 5 or id==1005 and 7 or 1,quantityMin=2,outputItemID=300,reagentSlotSchematics=slots}
    end,
    GetEnchantItems=function() return targets end,
    GetSalvagableItemIDs=function() return {938} end,
    GetCraftingTargetItems=function() return {{itemGUID="salvage"}} end,
    CraftEnchant=function(id,n,reagents,loc) cast=cast+1; request={id,n,reagents,loc} end,
    CraftRecipe=function(id,n,reagents) cast=cast+1; request={id,n,reagents} end,
}
assert(P:Show("Professions","book"))
local book=view.book
assert(book.rows[2].name:GetText()=="Cooking" and not book.rows[3]:IsShown())
assert(book.spells[1].current and not book.spells[1]:GetAttribute("type"))
assert(book.spells[2]:GetAttribute("spell")==906 and book.spells[2]:GetAttribute("type")=="spell")
book.spells[2].scripts.OnDragStart(book.spells[2]); assert(picked==6)
book.abandon:Click()
assert(unlearn[1]=="UNLEARN_SKILL" and unlearn[2]=="Alchemy" and unlearn[3]==171)
book.rows[2]:Click(); assert(not book.abandon:IsShown() and book.spells[1]:GetAttribute("spell")==908)
view:Select("recipes")
local f=view.recipes
assert(f and f.selected.id==1001 and #f.filtered==17)
assert(f.materials[1].name:GetText()=="Test 10" and f.craft:IsEnabled())
f.more:Click(); f.craft:Click(); assert(cast==1 and request[1]==1001 and request[2]==2)
f.track:Click(); f.star:Click(); Drain()
assert(tracked==1001 and favorite==1001 and f.tracked and f.favorite)
toolRequired=true; f.craft:Click()
assert(cast==1 and f.status:GetText():find("Alchemy kit"))
toolRequired=false
f.max:Click(); assert(f.amount:GetText()=="8")
itemAvailable=0; f.craft:Click(); assert(cast==1)
itemAvailable=40; line=186; f.craft:Click(); line=171; assert(cast==1)
itemAvailable=5
f.rows[2]:Click(); assert(not f.craft:IsEnabled())
f.materials[1]:Click(); f.materials[1]:Click(); f.materials[2]:Click(); f.craft:Click()
assert(cast==2 and #request[3]==2 and request[3][1].reagent.itemID==20 and request[3][1].quantity==2)
f.max:Click(); assert(f.amount:GetText()=="2" and f.craft:IsEnabled())
f.less:Click()
local planner,shopping=FS.modules.Professions,FS.modules.AuctionHouse:Data().shopping
itemAvailable=0; f.more:Click(); f.shopping:Click()
assert(not shopping[10] and shopping[20]==4 and shopping[30]==2)
assert(#planner.materials==2 and planner.materials[1].id==20 and planner.materials[2].id==30)
f.materials[2]:Click()
local previous=planner.planRecipe
planner:OnSelect(previous,3,true)
assert(#planner.materials==2 and planner.materials[2].id==30 and planner.materials[2].required==3)
f.plan:Click()
assert(#planner.materials==1 and planner.materials[1].id==20 and planner.materials[1].required==4)
planner.window:Hide(); Drain()
itemAvailable=40
C_TradeSkillUI.GetRecipeCooldown=function() return 30,nil,3,5 end
f.rows[3]:Click(); assert(f.nextMat:IsShown()); f.nextMat:Click()
f.max:Click(); assert(f.amount:GetText()=="3" and f.craft:IsEnabled())
C_TradeSkillUI.GetRecipeCooldown=nil
assert(f.materials[2].name:GetText()=="Test 38" and not f.materials[3]:IsShown())
f.rows[4]:Click(); assert(f.targetButton:IsShown() and not f.craft:IsEnabled())
f.targetButton:Click(); f.craft:Click()
assert(cast==3 and request[4].guid=="enchantee")
targets={}; f.craft:Click(); assert(cast==3)
local salvaged
C_TradeSkillUI.CraftSalvage=function(id,n,loc) assert(id==1005 and n==1); salvaged=loc.guid end
C_Item.GetItemLocation=function(id) return {guid=id,IsBagAndSlot=function() return true end} end
f.rows[5]:Click(); f.targetButton:Click(); f.craft:Click()
assert(not salvaged and f.craft:GetText()=="Confirm salvage")
f.craft:Click(); assert(salvaged=="salvage")
f.next:Click(); assert(f.page==2 and f.selected.id==1009)
local function search(text)
    f.search:SetText(text); f.search.scripts.OnTextChanged(f.search)
end
search("elixir 18"); assert(not f.selected)
f.filter:Click(); f.filter:Click(); f.filter:Click(); assert(f.selected.id==1018 and not f.craft:IsEnabled())
search("%["); assert(not f.selected and f.empty:IsShown())
search("elIXIr 15"); assert(f.selected.id==1015)
local frames=#TEST.frames
for i=1,6 do view:Select("book"); view:Select("recipes") end
assert(#TEST.frames==frames and f.selected.id==1015)
f.amount:SetText("0"); f.craft:Click(); assert(cast==3)
f.amount:SetText("1"); TEST.combat=true; f.craft:Click(); TEST.combat=false; assert(cast==3)
f.plan:Click(); assert(FS.modules.Professions.planRecipe.id==1015 and FS.modules.Professions.materials[1].id==10)
assert(view:IsShown())
FS.modules.Professions.window:Hide(); Drain()
active=false; view:Refresh(); Drain(); assert(view.page.key=="book" and #view.pages==1)
active=true; view.events.scripts.OnEvent(view.events,"TRADE_SKILL_LIST_UPDATE")
assert(view.page.key=="recipes" and f.selected.id==1001)
view:Close(); assert(not f.data and not f.filtered and not f.selected)
C_TradeSkillUI=nil
local smith="Copper axe"
GetNumTradeSkills=function() return 1 end
GetTradeSkillLine=function() return "Blacksmithing",32,75 end
GetTradeSkillInfo=function() return smith,"optimal",3 end
DoTradeSkill=function(index,n) cast=cast+1; request={index,n} end
P:Show("Professions","recipes"); f.more:Click(); f.craft:Click()
assert(cast==4 and request[1]==1 and request[2]==2)
smith="Changed"; f.craft:Click(); assert(cast==4)
GetNumTradeSkills=nil; GetNumCrafts=function() return 1 end
GetCraftInfo=function() return "Enchant gloves",nil,"easy",1 end
DoCraft=function(index) cast=cast+1; request={index} end
view:Select("recipes"); f.craft:Click()
assert(cast==5 and request[1]==1)
view:Close()
print("PASS: standalone professions, secure skills, recipes, reagents, choices, quantities, stale targets, planning and legacy casts")
