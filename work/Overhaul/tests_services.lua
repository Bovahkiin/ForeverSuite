local P=FS.GamePanels
local function send(k)
    P.serviceEvents.scripts.OnEvent(P.serviceEvents,k)
    Drain()
end
local function client(key)
    local f=CreateFrame("Frame",key,UIParent)
    _G[key]=f; f:Hide(); f:SetAlpha(.87); f:EnableMouse(true)
    return f
end
local function opened(k,f)
    local v=P.views[k]
    assert(P.active==v and v:IsShown(),k)
    assert(f:IsShown() and f:GetAlpha()==0 and not f:IsMouseEnabled(),k)
    return v
end
local function restored(f)
    assert(f:GetAlpha()==.87 and f:IsMouseEnabled())
end
local chosen
local options={{name="I need a flight",gossipOptionID=9}}
local active={{title="Missing caravan",isComplete=true,questID=112}}
C_GossipInfo={GetText=function() return "Welcome." end,GetOptions=function() return options end,
    SelectOption=function(id) chosen=id end,GetActiveQuests=function() return active end,
    SelectActiveQuest=function(id) chosen=id end}
local npc=client("GossipFrame")
npc:Show();send("GOSSIP_SHOW")
local talk=opened("Gossip",npc)
local d=talk.dialog
assert(d.rows[1].entry.title=="Missing caravan" and d.rows[2].entry.title==options[1].name)
options[1].gossipOptionID=10
d.rows[2]:Click();assert(not chosen)
d.rows[2]:Click();assert(chosen==10)
d.rows[1]:Click();assert(chosen==112)
local old=talk.def.custom
talk.def.custom=function() error("unknown conversation") end
send("GOSSIP_SHOW");restored(npc)
assert(npc:IsShown() and not P.active and not P.service)
talk.def.custom=old
npc:Hide();send("GOSSIP_CLOSED");restored(npc);assert(not P.active)
local quest=client("QuestFrame")
local id,offers,paid,accepted=10,0
GetTitleText=function() return "A promise" end
GetQuestText=function() return "Find the missing supplies." end
GetObjectiveText=function() return "Gather 10 crates." end
GetNumQuestChoices=function() return offers end
GetQuestID=function() return id end
AcceptQuest=function() accepted=id end
IsQuestCompletable=function() return true end
GetQuestItemInfo=function(_,slot) return "Prize "..slot,134400,1,1,true,slot+99 end
GetQuestReward=function(i) paid=i end
quest:Show();send("QUEST_DETAIL")
local q=opened("QuestDialog",quest)
assert(q.dialog.text:GetText():find("10 crates"))
q.dialog.rows[1]:Click();assert(accepted==10)
offers=2; send("QUEST_COMPLETE")
local b=q.dialog.rows[2]; b:Click();assert(not paid and q.confirm)
id=11;b:Click();assert(not paid and not q.confirm)
b:Click();b:Click();assert(paid==2)
q:Close();restored(quest);assert(not quest:IsShown())
local trainer=client("ClassTrainerFrame")
local trained,cost,spell=nil,50,"Mend"
GetMoney=function() return 10000 end
GetNumTrainerServices=function() return 1 end
GetTrainerServiceInfo=function() return spell,"available",123,nil,"Rank 1" end
GetTrainerServiceCost=function() return cost end
BuyTrainerService=function(i) trained=i end
trainer:Show();send("TRAINER_SHOW")
local train=opened("Trainer",trainer)
b=train.catalog.main
b:Click();cost=500;b:Click();assert(not trained)
b:Click();spell="Fireball";b:Click();assert(not trained)
b:Click();b:Click();assert(trained==1)
train.clientButton:Click();assert(trainer:IsShown() and not P.active);restored(trainer)
send("TRAINER_SHOW");assert(not P.active)
trainer:Hide();trainer:Show();Drain();opened("Trainer",trainer):Close()
local taxi=client("TaxiFrame")
local flown,fare=nil,50
NumTaxiNodes=function() return 2 end
TaxiNodeName=function(i) return i==1 and "Stormwind" or "Goldshire" end
TaxiNodeGetType=function(i) return i==1 and "CURRENT" or "REACHABLE" end
TaxiNodeCost=function() return fare end
TakeTaxiNode=function(i) flown=i end
taxi:Show();send("TAXIMAP_OPENED")
local routes=opened("Flights",taxi).catalog
routes.buttons[2]:Click();routes.main:Click();fare=80;routes.main:Click();assert(not flown)
routes.buttons[2]:Click();routes.main:Click();routes.main:Click();assert(flown==2)
taxi:Hide();restored(taxi)
local loot=client("LootFrame")
local taken,drop=nil,"Silk"
GetNumLootItems=function() return 1 end
GetLootSlotInfo=function() return 1,drop,1,0,1,false end
LootSlot=function(i) taken=i end
loot:Show();send("LOOT_OPENED")
local item=opened("LootWindow",loot).catalog
drop="Wool";item.main:Click();assert(not taken)
item.main:Click();assert(taken==1)
TEST.combat=true;P.active.frame:Hide();loot:Hide();send("LOOT_CLOSED")
TEST.combat=false;P.events.scripts.OnEvent(P.events,"PLAYER_REGEN_ENABLED")
restored(loot)
FS.modules.Loot:Data().styleWindow=false
loot:Show();send("LOOT_OPENED");assert(not P.active);restored(loot);loot:Hide()
FS.modules.Loot:Data().styleWindow=true
TEST.combat=true;loot:Show();send("LOOT_OPENED");restored(loot);loot:Hide();TEST.combat=false
local page=1
local book=client("ItemTextFrame")
ItemTextGetPage=function() return page end
ItemTextGetTitle=function() return "Old book" end
ItemTextGetText=function() return "Chapter "..page end
ItemTextHasNextPage=function() return page<3 end
ItemTextNextPage=function() page=page+1 end
book:Show();send("ITEM_TEXT_BEGIN")
local reader=opened("Reader",book)
reader.reader.next:Click();reader:Render();assert(reader.reader.text:GetText()=="Chapter 2")
reader:Close();restored(book)
local inspect=client("InspectFrame")
inspect.unit="target"
UnitGUID=function(unit) return unit end
GetInventoryItemLink=function(_,i) if i==3 then return "item:[Mantle]" end end
P:WatchServices();inspect:Show();Drain()
local inspectView=opened("Inspect",inspect)
assert(inspectView.catalog.data[1].name=="Mantle")
inspectView:Close();restored(inspect)
print("PASS: conversations, quest acceptance, stale rewards, training, flights, manual loot, combat fallback, reader and inspect")

local game=client("GameMenuFrame")
local logout,quit=0,0
Logout=function() logout=logout+1 end
Quit=function() quit=quit+1 end
FS.WindowManager:Install();game:Show();Drain()
local menu=P.views.GameMenu
assert(menu:IsShown() and not game:IsShown())
local button
for _,control in ipairs(menu.buttons) do
    assert(control.entry.run~=Logout and control.entry.run~=Quit)
    if control.entry.name=="Log out / Exit game" then button=control end
end
assert(button)
TEST.combat=true;button:Click();TEST.combat=false
assert(menu:IsShown() and not game:IsShown() and not P.clientOnce[game])
local showPanel=ShowUIPanel
ShowUIPanel=function() end
button:Click();Drain()
assert(menu:IsShown() and not game:IsShown() and not P.clientOnce[game])
ShowUIPanel=showPanel
button:Click();Drain()
assert(game:IsShown() and P.clientOnce[game] and not menu:IsShown() and not P.active)
button:Click();Drain()
assert(game:IsShown() and logout==0 and quit==0)
game:Hide();assert(not P.clientOnce[game])
SlashCmdList.FOREVERSUITEBETA("gamemenu");menu.clientButton:Click();Drain()
assert(game:IsShown() and not P.active);game:Hide();game:Show();Drain();assert(menu:IsShown())
menu.buttons[1]:Click();assert(not P.active)
assert(logout==0 and quit==0)
print("PASS: protected logout and exit stay in the WoW menu, combat, failed handoff, cancel and reopen")
