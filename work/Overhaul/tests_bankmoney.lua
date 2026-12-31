-- Account money APIs are simulated. No real bank calls.
local K=FS.modules.Bank
local kind,tab=7,21
Enum={BankType={Character=0,Account=kind},BagIndex={CharacterBankTab_1=8,AccountBankTab_1=tab}}
local bank,access,canDeposit,canWithdraw,supported=98070,true,true,true,true
local calls,updates={},0
TEST.money=123456
C_Bank={
    FetchPurchasedBankTabData=function() return {{ID=tab,name="Shared"}} end,
    CanUseBank=function() return access end,
    DoesBankTypeSupportMoneyTransfer=function(t) assert(t==kind); return supported end,
    FetchDepositedMoney=function(t) assert(t==kind); return bank end,
    CanDepositMoney=function(t) assert(t==kind); return canDeposit end,
    CanWithdrawMoney=function(t) assert(t==kind); return canWithdraw end,
    DepositMoney=function(t,n) calls[#calls+1]={"deposit",t,n} end,
    WithdrawMoney=function(t,n) calls[#calls+1]={"withdraw",t,n} end,
}
K.open,K.session=true,1
K.window=CreateFrame("Frame",nil,UIParent); K.window:SetSize(610,594); K.window:Show()
function K:QueueBankRefresh(carried) assert(carried); updates=updates+1 end
local parent=CreateFrame("Frame",nil,K.window)
parent:SetSize(314,32); K:CreateMoneyControls(parent)
local m=K.money
local function review(g,s,c)
    m.fields[1]:SetText(g or "")
    m.fields[2]:SetText(s or "")
    m.fields[3]:SetText(c or "")
    m.review:Click()
end
K:Data().account=false; K:UpdateMoney()
assert(not parent:IsShown() and not m.deposit:IsEnabled() and not m.withdraw:IsEnabled())
K:Data().account=true; K:UpdateMoney()
assert(parent:IsShown() and m.deposit:IsEnabled() and m.withdraw:IsEnabled())
assert(m.balanceArea.fsHelp:find("9g 80s 70c"))
m.deposit:Click()
assert(m.shade:IsShown() and m.fields[1].focus)
for _,n in ipairs({"-1","1.2","1e1"," 1","99999999999","0","","13"}) do review(n); assert(not m.pending) end
review("","100"); assert(not m.pending)
review("","","100"); assert(not m.pending)
review("12","34","57"); assert(not m.pending)
review("12","34","56")
assert(m.pending.amount==123456 and m.confirm:IsShown() and m.wallet:GetText():find("0g 0s 0c"))
m.cancel:Click(); m.confirm:Click()
assert(#calls==0 and not m.shade:IsShown() and m.fields[1]:GetText()=="")
m.deposit:Click(); review("2","03","04"); K:UpdateMoney()
assert(#calls==0 and m.pending)
m.confirm:Click(); m.confirm:Click()
assert(#calls==1 and calls[1][1]=="deposit" and calls[1][2]==kind and calls[1][3]==20304 and updates==1)
m.withdraw:Click(); review("9","80","71"); assert(not m.pending)
review("9","80","70"); assert(m.pending)
m.confirm:Click(); m.confirm:Click()
assert(#calls==2 and calls[2][1]=="withdraw" and calls[2][2]==kind and calls[2][3]==bank and updates==2)
local function pending()
    K:UpdateMoney(); m.deposit:Click(); review("1"); assert(m.pending)
end
pending(); K:Data().account=false; m.confirm:Click()
assert(not m.action and not parent:IsShown())
K:Data().account=true
pending(); K.session=K.session+1; m.confirm:Click(); assert(not m.action)
pending(); TEST.money=TEST.money+1; m.confirm:Click(); assert(not m.action)
pending(); bank=bank+1; K:UpdateMoney(); m.confirm:Click(); assert(not m.action)
pending(); TEST.cursor={itemID=12}; m.confirm:Click(); TEST.cursor=nil; assert(not m.action)
pending(); K.tabDialog={action="buy"}; m.confirm:Click(); K.tabDialog=nil; assert(not m.action)
pending(); TEST.combat=true; m.confirm:Click(); TEST.combat=false; assert(not m.action)
pending(); K.open=false; m.confirm:Click(); K.open=true; assert(not m.action)
pending(); access=false; m.confirm:Click(); access=true; assert(not m.action)
pending(); canDeposit=false; m.confirm:Click()
assert(not m.deposit:IsEnabled() and m.withdraw:IsEnabled())
canDeposit=true; pending(); supported=false; m.confirm:Click(); assert(not parent:IsShown())
supported=true; K:UpdateMoney(); m.withdraw:Click(); review("1")
canWithdraw=false; m.confirm:Click()
assert(not m.withdraw:IsEnabled() and m.deposit:IsEnabled())
canWithdraw=true
_G.MAX_MONEY_AMOUNT=TEST.money+4
K:UpdateMoney(); m.withdraw:Click(); review("","","5"); assert(not m.pending)
review("","","4"); assert(m.pending)
K:CloseMoney(); m.confirm:Click(); assert(not m.action)
local secret=issecretvalue
issecretvalue=function(v) return v==bank end
K:UpdateMoney(); assert(not m.deposit:IsEnabled() and not m.withdraw:IsEnabled())
issecretvalue=secret
C_Bank.CanWithdrawMoney=nil; K:UpdateMoney(); assert(not m.withdraw:IsEnabled())
pending(); C_Bank.DepositMoney=nil; m.confirm:Click(); assert(not m.action)
C_Bank.DepositMoney=function() error("unavailable") end
pending(); m.confirm:Click()
assert(not m.pending and K.transferStatus:find("unavailable"))
C_Bank.FetchDepositedMoney=nil; K:UpdateMoney(); assert(not parent:IsShown())
assert(#calls==2 and updates==2)
K.window:Hide()
print("PASS: account bank balances, amount validation, confirmation, session and access changes, unavailable APIs and combat")
