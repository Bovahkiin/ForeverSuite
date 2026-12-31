local P,B,V,K=FS.GamePanels,FS.modules.Bags,FS.modules.Vendor,FS.modules.Bank
local function toggle(name,on)
    FS:SetModuleEnabled(name,on)
    assert(FS:IsModuleEnabled(name)==on,name)
end
local function game(key)
    local f=CreateFrame("Frame",key,UIParent); _G[key]=f
    f:Hide(); f:SetAlpha(.91); f:EnableMouse(true)
    return f
end
MerchantFrame:Hide()
FS.db.bags.replaceNative=true
B:QueueNativeAction("open")
toggle("Bags",false)
assert(not B.events.events.BAG_UPDATE_DELAYED and not B.events.events.SPELL_UPDATE_COOLDOWN)
toggle("Bags",true); Drain()
assert(B.events.events.BAG_UPDATE_DELAYED and not (B.window and B.window:IsShown()))
B:ShowWindow(); assert(B.window:IsShown())
toggle("Bags",false); assert(not B.window:IsShown())
B:QueueNativeAction("open"); Drain(); assert(not B.window:IsShown())
toggle("Bags",true)
V:QueueRefresh()
toggle("Vendor",false); Drain()
assert(not V.plan and not V.events.events.ITEM_LOCK_CHANGED and not V.events.events.BAG_UPDATE_DELAYED)
assert(V.events.events.MERCHANT_SHOW and V.events.events.MERCHANT_CLOSED)
toggle("Vendor",true); assert(V.plan and V.events.events.GET_ITEM_INFO_RECEIVED)
local bank=game("BankFrame")
Enum={BankType={Character=0,Account=1},BagIndex={CharacterBankTab_1=6}}
C_Bank={FetchPurchasedBankTabData=function()return {{ID=1,name="Vault"}} end}
TEST.bagSizes={[0]=16,[6]=10}
TEST.bags={[0]={},[6]={}}
bank:Show(); K:Event("BANKFRAME_OPENED")
assert(bank:GetAlpha()==0 and K:IsCustomOpen())
toggle("Bank",false)
assert(bank:IsShown() and bank:GetAlpha()==.91 and bank:IsMouseEnabled() and not K:IsCustomOpen())
toggle("Bank",true)
assert(bank:GetAlpha()==0 and K:IsCustomOpen())
K:Event("BANKFRAME_CLOSED"); bank:Hide()
local M=FS.modules.Mail
SendMailCostMoneyFrame=game("SendMailCostMoneyFrame")
SendMailCostMoneyFrame:EnableMouse(false)
M:Event("MAIL_SHOW")
assert(SendMailCostMoneyFrame:IsMouseEnabled())
M.collecting={}; M:Schedule()
toggle("Mail",false)
assert(not SendMailCostMoneyFrame:IsMouseEnabled() and not M.collecting and not M.atMailbox)
toggle("Mail",true)
Drain(); assert(not M.collecting)
local trade=game("TradeSkillFrame")
local journal=CreateFrame("Button",nil,trade); journal:EnableMouse(true)
local function event(event,addon) P.events.scripts.OnEvent(P.events,event,addon) end
GetNumTradeSkills=function() return 1 end
GetTradeSkillLine=function() return "Alchemy",70,100 end
GetTradeSkillInfo=function() return "Tonic","optimal",1 end
GetTradeSkillNumReagents=function() return 0 end
event("ADDON_LOADED","Blizzard_Test")
local function craft() trade:Show(); event("TRADE_SKILL_SHOW"); Drain() end
local function released()
    assert(trade:IsShown() and trade:GetAlpha()==.91 and trade:IsMouseEnabled() and journal:IsMouseEnabled())
    assert(not P.sessions[trade] and not P.views.Professions:IsShown())
end
craft()
assert(P.active==P.views.Professions and not journal:IsMouseEnabled())
assert(P.active.clientButton:IsShown())
P.active.clientButton:Click(); released()
event("TRADE_SKILL_SHOW"); Drain(); released()
trade:Hide(); craft()
toggle("Professions",false); released()
toggle("Professions",true); trade:Hide(); craft()
assert(P.sessions[trade])
FS.db.professions.customRecipes=false
FS.modules.Professions:SettingsChanged(); released()
trade:Hide(); craft(); released()
assert(P:Enabled("Professions"))
trade:Hide(); event("TRADE_SKILL_CLOSE")
local auction=game("AuctionHouseFrame")
local tab=CreateFrame("Button",nil,auction); tab:EnableMouse(true)
local A=FS.modules.AuctionHouse
local function noop() end
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
P:WatchServices(); auction:Show(); A:Event("AUCTION_HOUSE_SHOW"); Drain()
assert(P:HasSession("Auction") and not tab:IsMouseEnabled())
FS.db.auctionHouse.customWindow=false; A:SettingsChanged()
assert(auction:IsShown() and auction:GetAlpha()==.91 and tab:IsMouseEnabled() and not P:HasSession("Auction"))
assert(A.open and not P:Enabled("Auction"))
toggle("AuctionHouse",false)
assert(not A.open and not A.scanButton:IsShown())
toggle("AuctionHouse",true)
assert(A.open and A.scanButton:IsShown() and not P:Enabled("Auction"))
print("PASS: module toggles cancel stale bag and mail work, restore bank, vendor activity, auction tabs and crafting controls")
auction:Hide()
local controls={TOGGLESOCIAL="O",TOGGLEGUILDTAB="J",TOGGLEPROFESSIONBOOK="K"}
local mapped={}
C_FriendList={GetNumFriends=function() return 0 end,GetFriendInfoByIndex=noop}
GetBindingKey=function(key) return controls[key] end
SetOverrideBindingClick=function(owner,priority,key,name) mapped[key]=name end
ClearOverrideBindings=function() mapped={} end
P:Sync()
for _,row in ipairs({{"Social","Contacts","O"},{"Guild","Guild","J"},{"Professions","Professions","K"}}) do
    local name,parent,key=unpack(row)
    assert(P:Enabled(parent) and mapped[key])
    assert(P:Show(parent))
    toggle(name,false)
    assert(not P:Enabled(parent) and not mapped[key] and not P.views[parent]:IsShown())
    toggle(name,true)
    assert(P:Enabled(parent) and mapped[key])
end
local char=FS.modules.Character
char:ShowWindow(1)
assert(char:IsOpen())
toggle("Character",false)
assert(not char:IsOpen() and not char.watching)
toggle("Character",true)
char:ShowWindow(1)
assert(char:IsOpen())
char.root:Hide()
print("PASS: disabling Guild, Social, Professions and Character closes panels and releases overrides and subscriptions")
