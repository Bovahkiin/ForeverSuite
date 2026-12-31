local P=FS.GamePanels
local view=P.views.Stable
local function route(event)
    P.serviceEvents.scripts.OnEvent(P.serviceEvents,event)
    Drain()
end
local function refresh(event)
    view.events.scripts.OnEvent(view.events,event)
    Drain()
end
PetStableFrame=CreateFrame("Frame",nil,UIParent)
PetStableFrame:Hide(); PetStableFrame:SetAlpha(.8); PetStableFrame:EnableMouse(true)
Constants=Constants or {}
Constants.PetConsts={MAX_STABLE_SLOTS=2,MAX_SUMMONABLE_HUNTER_PETS=1,NUM_PET_SLOTS_HUNTER=3}
local slots,price,present,money=1,50000,true,65000
local function pet(id,name,family)
    return {name=name,petNumber=id,familyName=family,level=31,loyaltyName="Faithful",displayID=900+id,
        icon=123,happinessLevel=3,experience=123,experienceNeeded=450,petAbilities={32,34}}
end
local pets={pet(11,"Rook","Owl"),pet(12,"Scout","Wolf")}
local swaps,bought=0,0
GetMoney=function() return money end
C_StableInfo={
    IsAtStableMaster=function() return present end,
    GetNumStableSlots=function() return slots end,
    GetNextStableSlotCost=function() return price end,
    GetStablePetInfo=function(i) return pets[i] end,
    GetStablePetFoodTypes=function() return {"Meat","Fish"} end,
    SetPetSlot=function(a,b)
        assert(not TEST.combat and present and a~=b and pets[a] and b<=slots+1)
        swaps=swaps+1
        pets[a],pets[b]=pets[b],pets[a]
    end,
    BuyStableSlot=function() bought=bought+1 end,
}
assert(P:Enabled("Stable") and not P:Show("Stable"))
PetStableFrame:Show(); route("PET_STABLE_SHOW")
assert(P.active==view and PetStableFrame:IsShown() and PetStableFrame:GetAlpha()==0 and not PetStableFrame:IsMouseEnabled())
local s=view.stable
assert(view.page.key=="active" and s.title:GetText()=="Rook")
assert(s.detail:GetText():find("Meat, Fish") and s.detail:GetText():find("Happy") and s.xp:GetText():find("123 / 450"))
assert(s.actions[1].to==2 and s.actions[2].buy and #s.actions==2)
s.actions[1]:Click(); assert(s.pending and swaps==0 and s.status:GetText():find("Scout"))
s.cancel:Click(); assert(not s.pending and swaps==0)
s.actions[1]:Click()
-- A new pet in the same slot can even have the same name.
pets[2]=pet(55,"Scout","Wolf"); s.confirm:Click(); assert(swaps==0 and not s.pending)
s.actions[1]:Click(); TEST.combat=true; s.confirm:Click(); TEST.combat=false; assert(swaps==0)
s.confirm:Click(); assert(swaps==1 and pets[1].petNumber==55 and s.title:GetText()=="Scout")
view:Select("slot1"); assert(s.title:GetText()=="Rook")
s.actions[1]:Click(); view:Select("slot2"); assert(not s.pending and s.actions[1].buy)
s.actions[1]:Click(); price=60000; s.confirm:Click(); assert(bought==0 and not s.pending)
s.actions[1]:Click(); money=5000; s.confirm:Click(); assert(bought==0 and not s.actions[1]:IsEnabled())
money=70000; refresh("PLAYER_MONEY")
s.actions[1]:Click(); assert(s.status:GetText():find("6g"))
s.confirm:Click(); s.confirm:Click(); assert(bought==1 and s.busy)
money=10000; view:Render(); assert(s.busy and not s.actions[1]:IsShown())
slots=2; refresh("PET_STABLE_UPDATE")
assert(not s.busy and not s.actions[1].buy and not s.actions[2].buy)
-- Move a pet into an empty slot and take it out again.
s.actions[1]:Click(); s.confirm:Click(); assert(swaps==2 and not pets[1] and pets[3].name=="Scout")
s.actions[1]:Click(); s.confirm:Click(); assert(swaps==3 and pets[1].name=="Scout" and not pets[3])
local frames=#TEST.frames
for i=1,5 do view:Select("active"); view:Select("slot1"); view:Select("slot2") end
assert(#TEST.frames==frames)
s.actions[1]:Click(); present=false; s.confirm:Click()
assert(swaps==3 and not view:IsShown() and PetStableFrame:GetAlpha()==.8 and PetStableFrame:IsMouseEnabled())
PetStableFrame:Hide(); route("PET_STABLE_CLOSED")
present=true; PetStableFrame:Show(); route("PET_STABLE_SHOW"); assert(view:IsShown())
s.actions[1]:Click(); route("PET_STABLE_CLOSED")
assert(not view:IsShown() and not view.stableState and not s.pending and not s.busy and not P.service)
PetStableFrame:Hide()
Constants.PetConsts.MAX_STABLE_SLOTS=200; assert(not P:Enabled("Stable"))
Constants.PetConsts.MAX_STABLE_SLOTS=2; slots=0; price=500; pets={}
PetStableFrame:Show(); route("PET_STABLE_SHOW")
assert(s.actions[1].buy and not s.actions[2]:IsShown() and s.title:GetText()=="Empty slot")
s.actions[1]:Click(); assert(s.pending and s.status:GetText():find("slot 1"))
s.confirm:Click(); assert(s.busy and bought==2)
slots=1; refresh("PET_STABLE_UPDATE"); assert(not s.busy and bought==2)
view:Close(); assert(not PetStableFrame:IsShown() and not P.service)
C_StableInfo.BuyStableSlot=nil
PetStableFrame:Show(); route("PET_STABLE_SHOW")
assert(not view:IsShown() and PetStableFrame:GetAlpha()==.8)
C_StableInfo=nil; assert(not P:Enabled("Stable"))
print("PASS: Forever stable, pet details, swaps, empty slots, changing identities, price and money checks, repeated clicks, cleanup and native fallback")
