-- Run only in the check_vendor.py simulator. No game transactions.
local G=FS.GuildBank
local originals={window=G.window,money=G.money,Ready=G.Ready,Message=G.Message}
local deposit,withdraw,rights,cap,secret=_G.DepositGuildBankMoney,_G.WithdrawGuildBankMoney,
    _G.CanWithdrawGuildBankMoney,_G.MAX_MONEY_AMOUNT,_G.issecretvalue
local calls,access,open={},true,true
_G.DepositGuildBankMoney=function(n) calls[#calls+1]={"deposit",n} end
_G.WithdrawGuildBankMoney=function(n) calls[#calls+1]={"withdraw",n} end
_G.CanWithdrawGuildBankMoney=function() return access end
G.window=CreateFrame("Frame",nil,UIParent); G.window:SetSize(610,594); G.window:Show()
function G:Ready() return open and self.window:IsShown() and not TEST.combat end
function G:Message(text) self.testMessage=text end
local parent=CreateFrame("Frame",nil,G.window)
parent:SetSize(314,32)
G:CreateMoneyControls(parent)
local m=G.money
local function enter(g,s,c)
    m.fields[1]:SetText(g or "")
    m.fields[2]:SetText(s or "")
    m.fields[3]:SetText(c or "")
    m.review:Click()
end
TEST.guildAllowance,TEST.guildMoney,TEST.money=12345,125000,100000
G:UpdateMoney()
assert(m.deposit:IsEnabled() and m.withdraw:IsEnabled())
assert(m.balanceArea.fsHelp:find("12g 50s 0c") and m.withdraw.fsHelp:find("1g 23s 45c"))
m.deposit:Click()
assert(m.shade:IsShown() and m.fields[1].focus)
for _,invalid in ipairs({"-1","1.2","1e1"," 1","99999999999","11","0",""}) do
    enter(invalid)
    assert(not m.pending)
end
enter("","100"); assert(not m.pending)
enter("","","100"); assert(not m.pending)
enter("1","23","45"); assert(m.pending.amount==12345 and m.confirm:IsShown())
m.cancel:Click(); m.confirm:Click()
assert(#calls==0 and not m.shade:IsShown() and m.fields[1]:GetText()=="")
m.deposit:Click(); enter("2","03","04"); G:UpdateMoney()
assert(#calls==0 and m.pending)
m.confirm:Click(); m.confirm:Click()
assert(#calls==1 and calls[1][1]=="deposit" and calls[1][2]==20304)

m.withdraw:Click(); enter("1","23","46"); assert(not m.pending)
enter("1","23","45"); access=false; m.confirm:Click()
assert(#calls==1 and not m.withdraw:IsEnabled() and not m.pending)
TEST.guildAllowance=-1; G:UpdateMoney(); assert(not m.withdraw:IsEnabled())
access=1; G:UpdateMoney()
assert(m.withdraw:IsEnabled() and m.withdraw.fsHelp:find("Unlimited"))
m.withdraw:Click(); enter("13"); assert(not m.pending)
enter("12","50"); assert(m.pending and #calls==1)
m.confirm:Click(); assert(#calls==2 and calls[2][1]=="withdraw" and calls[2][2]==125000)

_G.MAX_MONEY_AMOUNT=100005
m.withdraw:Click(); enter("","","6"); assert(not m.pending)
enter("","","5"); assert(m.pending)
TEST.guildMoney=200000; G:UpdateMoney()
assert(not m.pending and not m.shade:IsShown())
_G.MAX_MONEY_AMOUNT=cap
m.withdraw:Click(); enter("1"); TEST.combat=true; m.confirm:Click()
assert(not m.pending and #calls==2)
TEST.combat=false; G:UpdateMoney()
m.deposit:Click(); enter("1"); open=false; m.confirm:Click()
assert(not m.pending and #calls==2)
open=true; G:UpdateMoney()
m.deposit:Click(); enter("1"); TEST.cursor={itemID=12}; m.confirm:Click()
assert(not m.pending and #calls==2)
TEST.cursor=nil
m.deposit:Click(); enter("1"); G:CloseMoney(); m.confirm:Click()
assert(not m.pending and #calls==2)
m.deposit:Click(); enter("1"); TEST.money=500; m.confirm:Click()
assert(#calls==2 and not m.pending)
TEST.guildAllowance=0; G:UpdateMoney(); assert(not m.withdraw:IsEnabled())
TEST.guildAllowance=nil; G:UpdateMoney(); assert(not m.withdraw:IsEnabled())
TEST.guildAllowance=-2; G:UpdateMoney(); assert(not m.withdraw:IsEnabled())
_G.issecretvalue=function(v) return v==TEST.guildMoney end
G:UpdateMoney(); assert(not m.deposit:IsEnabled() and not m.withdraw:IsEnabled())
_G.issecretvalue=secret
_G.WithdrawGuildBankMoney=nil; TEST.guildAllowance=-1; G:UpdateMoney()
assert(not m.withdraw:IsEnabled() and m.deposit:IsEnabled())
_G.DepositGuildBankMoney=function() error("Unavailable") end
m.deposit:Click(); enter("","","1"); m.confirm:Click()
assert(not m.pending and G.testMessage:find("unavailable") and #calls==2)
G.window:Hide()
G.window,G.money,G.Ready,G.Message,G.testMessage=originals.window,originals.money,originals.Ready,originals.Message,nil
_G.DepositGuildBankMoney,_G.WithdrawGuildBankMoney,_G.CanWithdrawGuildBankMoney=deposit,withdraw,rights
ResetTest()
print("PASS: guild money controls, access, amounts, stale state, cancellation and explicit confirmation")
