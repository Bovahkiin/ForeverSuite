local P=FS.GamePanels
local secret={}
issecretvalue=function(value) return value==secret end
local categories={[1]="Head",[2]="Shoulder",[19]="Off-hand"}
local raised,owned,permanent,favorite=false,true,true,false
local reads,writes,loaded=0,0,false
local link="|cffe6cc80|Hitem:1988::::::::|h[Arcanist Crown]|h|r"
C_TransmogCollection={
    GetCategoryInfo=function(category) return categories[category] end,
    GetCategoryCollectedCount=function(category) return category==2 and 0 or 1 end,
    GetCategoryAppearances=function(category)
        reads=reads+1
        if category==19 then return {{visualID=400,isCollected=true}} end
        assert(category==1)
        return {
            {visualID=101,isCollected=false},
            {visualID=102,isCollected=true,isFavorite=favorite},
            {visualID=103,isCollected=true,isHideVisual=true},
            {visualID=102,isCollected=true},
            {visualID=104,isCollected=secret},
            {visualID=105,isCollected=true},
            {visualID=secret,isCollected=true},
        }
    end,
    GetAppearanceSources=function(visual,category)
        if visual==400 then return end
        if visual==105 then return {{sourceID=7,isCollected=false}} end
        if visual~=102 or category~=1 then raised=true; return end
        return {{sourceID=3,itemID=35,isCollected=false},{sourceID=4,itemID=1988,isCollected=owned},
            {sourceID=5,itemID=1988,isCollected=owned}}
    end,
    GetAllAppearanceSources=function(visual) if visual==400 then return {31} end end,
    GetSourceInfo=function(id) if id==31 then return {sourceID=id,isCollected=true,itemID=666} end end,
    GetAppearanceInfoBySource=function(id)
        return {sourceIsCollectedPermanent=permanent and id==5}
    end,
    GetAppearanceSourceInfo=function(id)
        if id==5 or id==4 then return {itemLink=link,icon=123} end
    end,
    GetIsAppearanceFavorite=function(id) return id==102 and favorite end,
    SetIsAppearanceFavorite=function(id,value)
        assert(id==102 and not TEST.combat); favorite=value; writes=writes+1
    end,
}
C_Item.GetItemInfo=function(id) if loaded and id==666 then return "Ritual Orb" end end
local list=P:WardrobeCategories()
assert(#list==2 and list[1].key==1 and list[2].key==19 and reads==0)
local page={category=1}
local rows=P:WardrobeRows(page)
assert(not raised and #rows==1 and reads==1)
local r=rows[1]
assert(r.sourceID==5 and r.icon==123 and r.itemID==1988 and r.link==link and r.name=="Arcanist Crown" and r.owned)
assert(r.run and not r.confirm)
TEST.combat=true; assert(r.run() and writes==0); TEST.combat=false
assert(not r.run() and favorite and writes==1)
assert(r.run() and writes==1)
r=P:WardrobeRows(page)[1]; assert(r.favorite and not r.run() and not favorite and writes==2)
r=P:WardrobeRows(page)[1]; permanent=false
assert(r.run() and writes==2)
r=P:WardrobeRows(page)[1]; assert(r.confirm and r.run()==r.confirm and writes==2)
owned=false; assert(r.run(true) and writes==2)
owned=true; assert(not r.run(true) and favorite and writes==3)
local waiting=P:WardrobeRows({category=19})[1]
assert(waiting.loading and waiting.itemID==666 and waiting.sourceID==31)
loaded=true; assert(P:WardrobeRows({category=19})[1].name=="Ritual Orb")
C_TransmogCollection=nil
assert(#P:WardrobeCategories()==0 and #P:WardrobeRows(page)==0)
local available,has,pending,valid=true,true,false,true
local creates,upgrades=0,0
C_HeirloomInfo={HeirloomsAvailable=function() return available end}
C_Heirloom={
    GetHeirloomItemIDs=function() return {50,51,50,secret} end,
    GetHeirloomInfo=function(id)
        return id==50 and "Legendary crown" or "Dagger","INVTYPE_HEAD",false,987,2,"Vendor",false,60,1,80
    end,
    GetHeirloomMaxUpgradeLevel=function() return 5 end,
    GetHeirloomLink=function() return link end,
    PlayerHasHeirloom=function(id) return has and id==50 end,
    CreateHeirloom=function(id) assert(id==50); creates=creates+1 end,
    IsPendingHeirloomUpgrade=function() return pending end,
    UpgradeHeirloom=function(id) assert(id==50); upgrades=upgrades+1 end,
    CanHeirloomUpgradeFromPending=function(id) return valid and id==50 end,
}
SpellCanTargetItemID=function() return pending end
available=false; assert(#P:HeirloomRows()==0)
available=true
local items=P:HeirloomRows()
assert(#items==2 and items[1].itemID==50 and not items[2].run and items[1].sub:find("2/5"))
local create=items[1].run
assert(not create() and creates==1)
has=false; assert(create() and creates==1)
has=true; pending=true; assert(create() and creates==1)
local upgrade=P:HeirloomRows()[1]
assert(upgrade.confirm and upgrade.run()==upgrade.confirm and upgrades==0)
valid=false; assert(upgrade.run(true) and upgrades==0)
valid=true; assert(not upgrade.run(true) and upgrades==1)
pending=false; assert(upgrade.run(true) and upgrades==1)
C_Heirloom.GetHeirloomItemIDs=nil
C_Heirloom.GetNumDisplayedHeirlooms=function() return 1 end
C_Heirloom.GetHeirloomItemIDFromDisplayedIndex=function() return 50 end
assert(#P:HeirloomRows()==1)
print("PASS: wardrobe filtering, owned appearance sources, conditional favorites, item cache, heirloom creation and upgrade guards")
