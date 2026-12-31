-- Simulate only the official template's click and its bank type. No real
-- bank API or payment is used. PurchaseBankTab must never be called by FS2.
local K=FS.modules.Bank
MerchantFrame:Hide()
BankFrame=CreateFrame("Frame","BankFrame",UIParent)
BankFrame:SetAlpha(.94); BankFrame:EnableMouse(true)
local originalCreate=CreateFrame
local prompts,forbidden,saves,buttons={},0,{},0
local function templateClick(b)
    prompts[#prompts+1]=b:GetAttribute("overrideBankType")
end
function CreateFrame(kind,name,parent,template)
    local f=originalCreate(kind,name,parent,template)
    if template and template:find("BankPanelPurchaseButtonScriptTemplate",1,true) then
        buttons=buttons+1
        f:SetScript("OnClick",templateClick)
    end
    return f
end
Enum={BankType={Character=0,Account=1},BagIndex={CharacterBankTab_1=6,CharacterBankTab_2=7,
    AccountBankTab_1=15,AccountBankTab_2=16,Characterbanktab=-5,Accountbanktab=-6}}
local player,account=0,1
local physical,access,afford,maximum=false,true,true,false
local tabs={[player]={},[account]={{ID=15,name="Shared",icon=567,depositFlags=513,bankType=account}}}
local cost={[player]=0,[account]=2000000000}
TEST.bagSizes={[0]=16,[6]=12,[7]=8,[15]=9,[16]=0}
TEST.bags={[0]={},[6]={},[7]={},[15]={},[16]={},[-5]={},[-6]={}}
C_Bank={
    CanUseBank=function(t) return t==player or access end,
    CanViewBank=function(t) return t==player or access end,
    FetchPurchasedBankTabData=function(t) return tabs[t] end,
    CanPurchaseBankTab=function(t) return t==player or t==account end,
    FetchNextPurchasableBankTabData=function(t)
        return {tabCost=cost[t],canAfford=afford}
    end,
    HasMaxBankTabs=function() return maximum end,
    PurchaseBankTab=function() forbidden=forbidden+1; error("Protected call") end,
    ShouldUsePlayerBagsInBank=function() return physical end,
    UpdateBankTabSettings=function(t,bag,name,icon,flags)
        local found
        for _,raw in ipairs(tabs[t]) do
            if raw.ID==bag and raw.depositFlags==flags then
                found=true; raw.name=name; raw.icon=tonumber(icon)
            end
        end
        assert(found)
        saves[#saves+1]={t,bag,name,icon,flags}
        K:Event("BANK_TAB_SETTINGS_UPDATED",t)
    end,
    FetchDepositedMoney=function(t) assert(t==account); return 40000 end,
    CanDepositMoney=function(t) return t==account end,
    DepositMoney=function() error("Unexpected deposit") end,
}
K:Event("BANKFRAME_OPENED")
local f=K.window
local personal=f.buy
assert(f:IsShown() and personal and personal:IsShown() and not f.original and not K.back)
assert(personal:GetScript("OnClick")==templateClick and personal:GetText():find("Free"))
assert(not f.editTab:IsShown() and not f.moneyParent:IsShown() and #K.tabs==0)
personal:Click(); assert(#prompts==1 and prompts[1]==player and forbidden==0)
StaticPopup_Visible=function(which) return which=="CONFIRM_BUY_BANK_TAB" end
f.switch:Click(); assert(not K:Data().account)
StaticPopup_Visible=nil
tabs[player][1]={ID=6,bankType=player,name="Herbs",icon=345,depositFlags=1025}
cost[player]=100000; K:Event("BANK_TABS_CHANGED",player); Drain()
assert(#K.tabs==1 and f.tabs[2].emblem:GetTexture()==345 and f.buy==personal)
f.tabs[2]:Click("RightButton")
local d=K.tabDialog
local function typeName(text)
    d.name:SetText(text); d.name:GetScript("OnTextChanged")(d.name,true)
end
assert(d.action=="edit" and d.name:GetText()=="Herbs" and d.icon==345 and not d.save:IsEnabled())
typeName("  Raid  "); d.save:Click(); Drain()
assert(#saves==1 and saves[1][1]==player and saves[1][2]==6 and saves[1][3]=="Raid" and saves[1][4]=="345" and saves[1][5]==1025)
assert(f.activeLabel:GetText()=="Raid" and not d.action and not K.tabIcons.icons)
f.editTab:Click(); typeName("Lost")
tabs[player][1].depositFlags=4; d.save:Click(); Drain()
assert(#saves==1 and not d.action)
f.editTab:Click(); typeName("Lost"); f.switch:Click(); d.save:Click()
assert(#saves==1 and not d.action and not K.activeBag and K:Data().account)
local shared=f.buy
assert(shared and shared~=personal and shared:IsShown() and not personal:IsShown())
assert(shared:GetAttribute("overrideBankType")==account and personal:GetAttribute("overrideBankType")==player)
assert(f.moneyParent:IsShown() and K.money.deposit:IsEnabled() and buttons==2)
local previousLocation=ItemLocation
ItemLocation={CreateFromBagAndSlot=function(_,bag,slot) return {bag=bag,slot=slot} end}
local allowed=false
C_Bank.IsItemAllowedInBankType=function(t,loc) return allowed and t==account and loc.bag==0 and loc.slot==1 end
TEST.data[101]={maxStack=1,quality=2,name="Account item",price=10,classID=2}
local bound=AddItem(1,101,1); bound.isBound=true
local row=FS.modules.Vendor:ReadItem(0,1,true)
assert(not K:Transfer(row,false) and TEST.bags[0][1]==bound)
allowed=true
assert(K:Transfer(row,false) and TEST.bags[15][1]==bound); Drain()
ItemLocation=previousLocation
shared:Click(); assert(#prompts==2 and prompts[2]==account and forbidden==0)
f.tabs[2]:Click()
f.editTab:Click()
local cell=K.tabIcons.cells[2]
local icon=cell.iconID; cell:Click(); assert(d.preview:GetTexture()==icon)
d.save:Click(); Drain()
assert(#saves==2 and saves[2][1]==account and saves[2][2]==15 and saves[2][3]=="Shared"
    and saves[2][4]==tostring(icon) and saves[2][5]==513)
assert(f.tabs[2].emblem:GetTexture()==icon)
f.editTab:Click(); typeName("Unsafe"); access=false; d.save:Click(); Drain()
assert(#saves==2 and K.unavailable and not f.buy and not f.moneyParent:IsShown() and #K.rows==0)
assert(f:IsShown() and BankFrame:GetAlpha()==0)
access=true; K:Event("PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED"); Drain(); assert(f.buy==shared)
afford=false; K:Event("PLAYER_MONEY"); shared:Click(); assert(not shared:IsEnabled() and #prompts==2)
afford=true; maximum=true; K:Event("BANK_TABS_CHANGED"); Drain()
assert(not f.buy and not shared:IsShown())
maximum=false; cost[account]=nil; K:Event("BANK_TABS_CHANGED"); Drain(); assert(not f.buy)
cost[account]=100000; K:Event("BANK_TABS_CHANGED"); Drain()
K.money.deposit:Click(); assert(K.money.action=="deposit")
f.switch:Click(); assert(not K.money.action and not f.moneyParent:IsShown() and f.buy==personal)
-- Forever sockets retain their own FS2 labels. No server settings are written.
physical=true; tabs[player][2]={ID=7,name="Bag 2",bankType=player}
tabs[account][2]={ID=16,name="Bag 2",bankType=account}
TEST.bagSizes[7]=0; K:Event("BAG_CONTAINER_UPDATE"); Drain()
assert(#K.tabs==2 and K.bagUsage[7].ordinal==2 and K.bagUsage[7].capacity==0)
f.tabs[2]:Click(); assert(not f.bagSlot:IsShown())
f.tabs[3]:Click(); assert(f.bagSlot:IsShown() and K.bagSlot:IsEnabled() and K.bagSlot.row.container==-5)
assert(f.noItems:IsShown() and f.noItems:GetText():find("Equip bag"))
f.editTab:Click(); typeName("Fishing"); d.save:Click()
assert(K.tabs[2].name=="Fishing" and #saves==2)
f.switch:Click(); f.tabs[3]:Click("RightButton")
assert(K.bagSlot.row.container==-6 and d.name:GetText()=="Bag 2")
typeName("Alt gear"); d.save:Click(); assert(K.tabs[2].name=="Alt gear")
local before=UnitName
UnitName=function() return "Other" end
K:Refresh(); assert(K.tabs[2].name=="Alt gear")
f.switch:Click(); assert(K.tabs[2].name=="Bag 2")
UnitName=before; K:Refresh(); assert(K.tabs[2].name=="Fishing")
assert(#saves==2 and buttons==2 and forbidden==0)
f.tabs[3]:Click("RightButton"); TEST.combat=true; K:Event("PLAYER_REGEN_DISABLED")
assert(not d.action and not K.tabIcons.icons)
TEST.combat=false; K:Event("PLAYER_REGEN_ENABLED")
f.tabs[3]:Click("RightButton"); typeName("Not saved"); K:Event("BANKFRAME_CLOSED"); d.save:Click()
assert(not d.action and not f:IsShown() and BankFrame:GetAlpha()==.94 and BankFrame:IsMouseEnabled())
assert(#saves==2 and forbidden==0 and #prompts==2)
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: typed Blizzard purchase prompts, no direct purchases, name/icon/flags, account isolation, FS2 bank bag labels, stale and locked views")
