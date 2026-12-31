local P=FS.GamePanels
local registrar,petition=P.views.Registrar,P.views.Petition
local function native()
    local f=CreateFrame("Frame",nil,UIParent); f:Hide(); f:SetAlpha(.87); f:EnableMouse(true)
    return f
end
GuildRegistrarFrame,PetitionFrame=native(),native()
local cost,money,rep=1000,1500,nil
GameLimitedMode_IsActive=function() return false end
C_Reputation={GetGuildFactionData=function() return rep end}
GetGuildCharterCost=function() return cost end
GetMoney=function() return money end
local bought,submitted,signed,offered=nil,0,0,0
BuyGuildCharter=function(name) bought=name end
TurnInGuildCharter=function() submitted=submitted+1 end
local guild,owner,kind,can="Silverleaf",false,"guild",true
GetPetitionInfo=function() return kind,guild,"",9,"Lyra",owner,5 end
GetNumPetitionNames=function() return 2 end
GetPetitionNameInfo=function(i) return i==1 and "Brenn" or "Isolde" end
CanSignPetition=function() return can end
SignPetition=function() signed=signed+1 end
OfferPetition=function() offered=offered+1 end
P:WatchServices()
assert(not P:Show("Registrar"))
GuildRegistrarFrame:Show(); Drain(); assert(P.active==registrar and GuildRegistrarFrame:GetAlpha()==0)
local r=registrar.charter
r.input:SetText("Silverleaf"); r.main:Click(); assert(r.pending and not bought)
cost=1200; r.main:Click(); assert(not bought and not r.pending)
r.main:Click(); money=400; r.main:Click(); assert(not bought and not r.main:IsEnabled())
money=1500; registrar:Render()
r.main:Click(); r.cancel:Click(); assert(not bought)
r.main:Click(); TEST.combat=true; r.main:Click(); TEST.combat=false; assert(not bought)
r.main:Click(); assert(bought==guild and not registrar:IsShown() and not GuildRegistrarFrame:IsShown())
GuildRegistrarFrame:Show(); Drain(); registrar:Select("register")
r.main:Click(); assert(r.pending and submitted==0)
registrar.events.scripts.OnEvent(registrar.events,"BAG_UPDATE_DELAYED"); Drain()
assert(not r.pending and submitted==0)
r.main:Click(); r.main:Click(); r.main:Click(); assert(submitted==1)
registrar:Close()
local function show()
    PetitionFrame:Show(); P.serviceEvents.scripts.OnEvent(P.serviceEvents,"PETITION_SHOW"); Drain()
end
show(); assert(P.active==petition)
local s=petition.charter
assert(s.body:GetText():find("Isolde") and s.title:GetText()==guild)
s.main:Click(); guild="Other Guild"; s.main:Click(); assert(signed==0)
s.main:Click(); can=false; s.main:Click(); assert(signed==0 and not s.main:IsEnabled())
can=true; show(); s.main:Click(); s.main:Click(); s.main:Click(); assert(signed==1)
P.serviceEvents.scripts.OnEvent(P.serviceEvents,"PETITION_CLOSED"); PetitionFrame:Hide()
assert(not s.pending and not s.data and s.body:GetText()=="")
owner=true
local target="Aelora"
UnitGUID=function() return target.."GUID" end
UnitName=function() return target end
UnitIsPlayer=function() return true end
UnitIsUnit=function() return false end
show(); s.main:Click(); target="Brenn"; s.main:Click(); assert(offered==0)
s.main:Click(); s.main:Click(); assert(offered==1)
petition:Close(); owner=false; kind="arena"; show()
assert(not petition:IsShown() and PetitionFrame:GetAlpha()==.87)
PetitionFrame:Hide(); kind="guild"; rep={reaction=5,currentStanding=200}; show()
assert(not petition:IsShown() and PetitionFrame:IsMouseEnabled())
PetitionFrame:Hide(); GuildRegistrarFrame:Show(); Drain()
assert(not registrar:IsShown() and GuildRegistrarFrame:GetAlpha()==.87)
print("PASS: charter costs, guild registration, signatures, changed targets, reputation warnings and native fallback")
