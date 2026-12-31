local P=FS.GamePanels
local v=P.views.Collections
local id,star,mounted,picked,allow=83,false,false,nil,true
local new=true
C_MountJournal={
    GetMountIDs=function() return {40,83} end,
    GetMountInfoByID=function(m)
        return "Mount "..m,100+m,333,m==83 and mounted,true,0,star,false,nil,false,m==83,m
    end,
    GetMountInfoExtraByID=function() return 55,"Fast","Vendor" end,
    GetNumDisplayedMounts=function() return 2 end,
    GetDisplayedMountID=function(i) return i==2 and id or 40 end,
    GetIsFavorite=function(index) assert(index==2); return star,allow end,
    SetIsFavorite=function(index,b) assert(index==2); star=b end,
    Pickup=function(index) picked=index end,
    SummonByID=function(m) assert(m==83); mounted=true end,
    Dismiss=function() mounted=false end,
}
local active,fav=false,false
C_PetJournal={
    GetNumPets=function() return 1,2 end,
    GetPetInfoByIndex=function() return "GUID",13,true,"Cat",5,fav,false,"Kitten",110 end,
    GetOwnedPetIDs=function() return {"GUID","GUID2"} end,
    GetPetInfoByPetID=function(k) return k=="GUID" and 13 or 14,nil,5,nil,nil,44,fav,"Swan",111,nil,nil,"Docks","Hello!" end,
    PetIsFavorite=function() return fav end, SetFavorite=function(k,b) assert(k=="GUID"); fav=b==1 end,
    IsCurrentlySummoned=function() return active end,
    SummonPetByGUID=function(k) active=k=="GUID" end,
    DismissSummonedPet=function() active=false end,
}
local ready=false
local loads=0
C_ToyBox={
    GetNumFilteredToys=function() return 2 end,
    ForceToyRefilter=function() loads=loads+1 end,
    GetToyFromIndex=function(i) return 700+i end,
    GetToyInfo=function(i) if i==701 or ready then return i,"Toy "..i,115,false,i==701 and new end end,
    PickupToyBoxItem=function(i) picked=i end,
}
C_ToyBoxInfo={ClearFanfare=function(m) assert(m==701); new=false end}
PlayerHasToy=function(m) return m==701 end
local categories={"Head","Chest"}
local favAppearance=false
C_TransmogCollection={
    GetCategoryInfo=function(i) return categories[i] end,
    GetCategoryAppearances=function(i) return {{visualID=40+i,isCollected=true,isFavorite=favAppearance}} end,
    GetAppearanceSources=function(i) return {{sourceID=i+1,name="Name "..i,isCollected=true}} end,
    GetIsAppearanceFavorite=function() return favAppearance end,
    SetIsAppearanceFavorite=function(i,newValue) assert(i==42); favAppearance=newValue end,
}
C_HeirloomInfo={HeirloomsAvailable=function() return false end}
P:Show("Collections")
local c=v.catalog
assert(#v.pages==4 and v.page.key=="mounts" and c.selected.mount==83 and c.selected.displayID==55)
c.main:Click(); assert(mounted and c.main:GetText()=="Dismount"); c.main:Click(); assert(not mounted)
c.origin.scripts.OnDragStart(c.origin); assert(picked==2)
assert(not c.buttons[1].star:IsShown())
c.extra:Click(); assert(star and c.buttons[1].star:IsShown())
id=9; c.extra:Click(); assert(star and c.feedback)
id=83; allow=false; c.extra:Click(); assert(star)
v:Select("pets"); assert(#c.data==2 and c.selected.name=="Cat" and c.selected.displayID==44)
c.main:Click(); assert(active); c.main:Click(); assert(not active)
c.extra:Click(); assert(fav)
v:Select("toys"); assert(new and not c.secure:IsShown() and c.main:GetText()=="Unwrap")
c.main:Click(); assert(not new and c.secure:GetAttribute("type1")=="toy" and c.secure:GetAttribute("toy1")==701)
assert(v.loading[702] and loads==1)
ready=true
v.events.scripts.OnEvent(v.events,"GET_ITEM_INFO_RECEIVED",702); Drain(); assert(not v.loading and loads==1)
c.buttons[2]:Click(); assert(not c.secure:IsShown() and not c.secure:GetAttribute("toy1"))
v:Select("appearances"); assert(c.categoryButton:IsShown() and c.selected.sourceID==42)
c.categoryButton:Click(); c.categories.cells[2]:Click(); assert(c.selected.sourceID==43)
c.main:Click(); assert(c.confirm and not favAppearance); c.extra:Click(); assert(not c.confirm and not favAppearance)
c.main:Click(); c.main:Click(); assert(favAppearance)
v:Close(); assert(not c.selected and not c.data and not c.origin.entry)
print("PASS: mounts, favorites, companions, toys, fanfare, missing data, appearance preview, confirmations and cleanup")
