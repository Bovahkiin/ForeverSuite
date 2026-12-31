local _,FS=...
local K,B,T,H=FS.modules.Bank,FS.modules.Bags,FS.Tools,FS.HUD

local function money(value)
    if T:Number(value) and value>=0 and value%1==0 then return value end
end
local function coins(n)
    if not n then return "Unavailable" end
    return string.format("%.0fg %ds %dc",math.floor(n/10000),math.floor(n/100)%100,n%100)
end
local function message(text)
    K.transferStatus=text
    local status=K.window and K.window.status
    if status then status:SetText(text); H:SetHelp(status,text) end
end
local function label(f,title,x,y,w,size)
    local t=H:Label(f,title,x,-y,w)
    B:StorageText(t); FS:ApplyFont(t,size or 12,""); t:SetWordWrap(false)
    return t
end
local function button(f,title,x,y,w,fn)
    local b=H:Button(f,title,x,-y,w,fn)
    b:RegisterForClicks("LeftButtonUp"); B:StorageSkin(b,"button")
    return b
end

-- Money belongs to the entire account bank, not the selected item tab.
-- Never use the character bank as a fallback for an unavailable account.
local function funds()
    if not K:Data().account or not K:IsCustomOpen() or InCombatLockdown() or not C_Bank then return end
    local kind=K:BankType()
    if not kind or not Enum or not Enum.BankType or kind~=Enum.BankType.Account
        or not C_Bank.FetchDepositedMoney or (C_Bank.DoesBankTypeSupportMoneyTransfer
        and T:Call(C_Bank.DoesBankTypeSupportMoneyTransfer,kind)~=true) then return end
    local bank=money(T:Call(C_Bank.FetchDepositedMoney,kind))
    local wallet=money(T:Call(_G.GetMoney))
    local info={session=K.session,kind=kind,bank=bank,wallet=wallet,deposit=0,withdraw=0}
    if not bank or not wallet then return info end
    if type(C_Bank.DepositMoney)=="function" and T:Call(C_Bank.CanDepositMoney,kind)==true then
        info.deposit=wallet
    end
    if type(C_Bank.WithdrawMoney)=="function" and T:Call(C_Bank.CanWithdrawMoney,kind)==true then
        local cap=money(_G.MAX_MONEY_AMOUNT)
        info.withdraw=cap and math.min(bank,math.max(0,cap-wallet)) or bank
    end
    return info
end
local function idle()
    local ok,kind=pcall(_G.GetCursorInfo)
    return ok and H:Safe(kind) and not kind and not (K.tabDialog and K.tabDialog.action) and B:Guard()
end
function K:CloseMoney()
    local m=self.money
    if not m or not m.action then return end
    m.action,m.pending,m.session=nil,nil,nil
    m.shade:Hide()
    for _,field in ipairs(m.fields) do field:ClearFocus(); field:SetText("") end
end
local function valid(m,info)
    if not info or not m.action or info.session~=m.session or info[m.action]==0 then return false end
    local p=m.pending
    return not p or (p.kind==info.kind and p.action==m.action and p.bank==info.bank and p.wallet==info.wallet
        and p.amount<=info[m.action])
end
local function cancel()
    K:CloseMoney()
    message("Balance or bank access changed. Review the amount again.")
end
local function amount(fields)
    local total=0
    for i,field in ipairs(fields) do
        local value=field:GetText()
        if not H:Safe(value) or type(value)~="string" or not value:match("^%d*$")
            or #value>(i==1 and 10 or 2) then return end
        total=total*100+(tonumber(value) or 0)
    end
    if total>0 then return total end
end
local function review()
    local m=K.money
    if not m.action or m.pending or not m.shade:IsShown() then return end
    local info=funds()
    if not valid(m,info) or not idle() then cancel(); K:UpdateMoney(); return end
    local n=amount(m.fields)
    if not n then m.feedback:SetText("Enter a positive amount. Silver and copper must be 0–99."); return end
    if n>info[m.action] then m.feedback:SetText("Available now    "..coins(info[m.action])); return end
    info.amount,info.action=n,m.action
    m.pending=info
    for _,field in ipairs(m.fields) do field:ClearFocus() end
    m.inputs:Hide(); m.review:Hide()
    local deposit=m.action=="deposit"
    m.question:SetText((deposit and "Deposit " or "Withdraw ")..coins(n)..(deposit and " into" or " from").." the account bank?")
    m.question:Show(); m.confirm:Show()
    local delta=deposit and n or -n
    m.bank:SetText("Account after transfer    "..coins(info.bank+delta))
    m.wallet:SetText("Bags after transfer    "..coins(info.wallet-delta))
    m.feedback:SetText("")
end
local function confirm()
    local m=K.money
    local p=m.pending
    if not p or not m.shade:IsShown() then return end
    if not valid(m,funds()) or not idle() then cancel(); K:UpdateMoney(); return end
    local fn=C_Bank.WithdrawMoney
    if p.action=="deposit" then fn=C_Bank.DepositMoney end
    K:CloseMoney() -- Consume approval even if the client dispatches money events immediately.
    local ok,result=pcall(fn,p.kind,p.amount)
    if not ok or not H:Safe(result) or result==false then
        message("Transfer unavailable. Check your account bank balance and access.")
    else
        message("Transfer requested. Check your account balance.")
        K:QueueBankRefresh(true)
    end
end
local function dialog(m)
    local shade=CreateFrame("Frame",nil,K.window)
    m.shade=shade; shade:Hide(); shade:SetAllPoints(K.window)
    shade:SetFrameLevel(K.window:GetFrameLevel()+40)
    shade:EnableMouse(true); shade:EnableMouseWheel(true); shade:SetScript("OnMouseWheel",function() end)
    local bg=shade:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(.015,.016,.029,.76)
    local f=CreateFrame("Frame",nil,shade,"BackdropTemplate")
    f:SetSize(456,242); f:SetPoint("CENTER"); B:StorageSkin(f,"panel")
    m.title=label(f,"",18,16,420,17)
    m.bank=label(f,"",18,50,420); m.wallet=label(f,"",18,70,420)
    m.inputs=CreateFrame("Frame",nil,f); m.inputs:SetPoint("TOPLEFT",18,-102); m.inputs:SetSize(420,54)
    m.fields={}
    for i,title in ipairs({"Gold","Silver","Copper"}) do
        local x=i==1 and 0 or i==2 and 204 or 316
        local w=i==1 and 196 or 104
        label(m.inputs,title,x,0,w)
        local field=T:Edit(m.inputs,x,-20,w); field:SetMaxLetters(16)
        field:SetScript("OnEscapePressed",function() K:CloseMoney() end)
        field:SetScript("OnEnterPressed",function(b) b:ClearFocus() end)
        field:SetScript("OnTabPressed",function() m.fields[i%3+1]:SetFocus() end)
        m.fields[i]=field
    end
    m.question=label(f,"",18,119,420,14); m.feedback=label(f,"",18,166,420)
    m.cancel=button(f,"Cancel",18,196,100,function() K:CloseMoney() end)
    m.review=button(f,"Review",334,196,104,review)
    m.confirm=button(f,"Confirm",170,196,116,confirm)
end
function K:UpdateMoney()
    local m=self.money
    if not m then return end
    local info=funds()
    m.parent:SetShown(info~=nil)
    m.deposit:SetEnabled(info and info.deposit>0 or false)
    m.withdraw:SetEnabled(info and info.withdraw>0 or false)
    if m.action and not valid(m,info) then cancel() end
    if not info then return end
    local bank=info.bank
    m.value:SetText(bank and bank>=10000000 and string.format("%.0fg",math.floor(bank/10000)) or coins(bank))
    H:SetHelp(m.balanceArea,"Account bank    "..coins(bank).."\nIn your bags    "..coins(info.wallet))
    H:SetHelp(m.deposit,"Available to deposit    "..coins(info.deposit))
    H:SetHelp(m.withdraw,"Available to withdraw    "..coins(info.withdraw))
    if m.action and not m.pending then
        m.bank:SetText("Account bank    "..coins(bank))
        m.wallet:SetText("In your bags    "..coins(info.wallet))
    end
end
local function open(action)
    local m=K.money
    if m.action or not idle() then return end
    local info=funds()
    if not info or info[action]==0 then K:UpdateMoney(); return end
    if K.window.storageMenu then K.window.storageMenu:Hide() end
    if K.window.search then K.window.search:ClearFocus() end
    if not m.shade then dialog(m) end
    m.action,m.session=action,K.session
    K:UpdateMoney()
    if not m.action then return end
    m.title:SetText((action=="deposit" and "Deposit" or "Withdraw").."    ·    Account bank")
    m.feedback:SetText(""); m.question:Hide(); m.confirm:Hide(); m.inputs:Show(); m.review:Show()
    m.shade:Show(); m.fields[1]:SetFocus()
end
function K:CreateMoneyControls(parent)
    local m={parent=parent}
    self.money=m
    m.balanceArea=CreateFrame("Frame",nil,parent)
    m.balanceArea:SetPoint("TOPLEFT"); m.balanceArea:SetSize(126,32); m.balanceArea:EnableMouse(true)
    FS.Eclipse:Icon(m.balanceArea,"Coin",16):SetPoint("LEFT",0,0)
    m.value=label(m.balanceArea,"",22,8,104)
    m.deposit=button(parent,"Deposit",130,1,84,function() open("deposit") end)
    m.withdraw=button(parent,"Withdraw",220,1,94,function() open("withdraw") end)
    parent:Hide()
end
