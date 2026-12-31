local _,FS=...
local G,T,H,B=FS.GuildBank,FS.Tools,FS.HUD,FS.modules.Bags

local function coins(n)
    if not n then return "Unavailable" end
    return string.format("%.0fg %ds %dc",math.floor(n/10000),math.floor(n/100)%100,n%100)
end
function G:GuildCoins(n) return coins(n) end
local function copper(n)
    if T:Number(n) and n>=0 and n%1==0 then return n end
end
local function allowed(fn)
    local v=T:Call(fn)
    return v==true or v==1
end

-- A repair allowance alone never grants cash withdrawal rights. Read all
-- amounts in copper, including on the confirmation click, without rounding.
local function funds()
    local bank=copper(T:Call(_G.GetGuildBankMoney))
    local wallet=copper(T:Call(_G.GetMoney))
    local limit=T:Call(_G.GetGuildBankWithdrawMoney)
    local cash=allowed(_G.CanWithdrawGuildBankMoney)
    local allowance=cash and (limit==-1 and "Unlimited" or coins(copper(limit))) or "No access"
    local info={bank=bank,wallet=wallet,allowance=allowance,withdraw=0,deposit=0,
        guild=T:Text(T:Call(_G.GetGuildInfo,"player"))}
    if not bank or not wallet then return info end
    if type(_G.DepositGuildBankMoney)=="function" and
        (not _G.CanDepositGuildBankMoney or allowed(_G.CanDepositGuildBankMoney)) then
        info.deposit=wallet
    end
    if cash and type(_G.WithdrawGuildBankMoney)=="function" then
        info.withdraw=limit==-1 and bank or math.min(bank,copper(limit) or 0)
        local cap=copper(_G.MAX_MONEY_AMOUNT)
        if cap then info.withdraw=math.min(info.withdraw,math.max(0,cap-wallet)) end
    end
    return info
end

local function label(f,title,x,y,w,size)
    local t=H:Label(f,title,x,-y,w)
    B:StorageText(t); FS:ApplyFont(t,size or 12,""); t:SetWordWrap(false)
    return t
end
local function button(f,title,x,y,w,fn)
    local b=H:Button(f,title,x,-y,w,fn)
    b:RegisterForClicks("LeftButtonUp")
    B:StorageSkin(b,"button")
    return b
end
local function canTransfer()
    if not G:Ready() then return false end
    local ok,kind=pcall(_G.GetCursorInfo)
    if not ok or not H:Safe(kind) or kind or not B:Guard() then
        G:Message("Clear the cursor and finish the current action first.")
        return false
    end
    return true
end

function G:CloseMoney()
    local m=self.money
    if not m or not m.action then return end
    m.action,m.pending=nil,nil
    m.shade:Hide()
    for _,field in ipairs(m.fields) do field:ClearFocus(); field:SetText("") end
end

local function readAmount(fields)
    local n=0
    for i,field in ipairs(fields) do
        local text=field:GetText()
        if not H:Safe(text) or type(text)~="string" then return end
        if text=="" then text="0" end
        if not text:match("^%d+$") or #text>(i==1 and 10 or 2) then return end
        n=n*100+tonumber(text)
    end
    if n>0 then return n end
end

local function stale(p,info)
    return p.bank~=info.bank or p.wallet~=info.wallet or p.guild~=info.guild
        or p.allowance~=info.allowance or p[p.action]~=info[p.action]
end

local function review()
    local m=G.money
    if not m.action or m.pending or not G:Ready() then return end
    local info=funds()
    local n=readAmount(m.fields)
    if not n then
        m.feedback:SetText("Enter a positive amount. Silver and copper must be 0–99.")
    elseif n>info[m.action] then
        m.feedback:SetText("Available now    "..coins(info[m.action]))
    else
        info.amount,info.action=n,m.action
        m.pending=info
        for _,field in ipairs(m.fields) do field:ClearFocus() end
        m.inputs:Hide(); m.review:Hide()
        local deposit=m.action=="deposit"
        m.question:SetText((deposit and "Deposit " or "Withdraw ")..coins(n)..(deposit and " to the guild bank?" or " from the guild bank?"))
        m.question:Show(); m.confirm:Show()
        m.feedback:SetText("In your bags after transfer    "..coins(info.wallet+(deposit and -n or n)))
    end
end

local function confirm()
    local m=G.money
    local p=m.pending
    if not p or m.action~=p.action or not m.shade:IsShown() then return end
    if not canTransfer() then G:CloseMoney(); return end
    local info=funds()
    if stale(p,info) or p.amount>info[p.action] then
        G:CloseMoney(); G:UpdateMoney()
        G:Message("Funds or access changed. Review the amount again.")
        return
    end
    G:CloseMoney() -- Consume the approval before WoW can send an update.
    local fn=_G.WithdrawGuildBankMoney
    if p.action=="deposit" then fn=_G.DepositGuildBankMoney end
    local ok,result=pcall(fn,p.amount)
    if not ok or not H:Safe(result) or result==false then
        G:Message("Transfer unavailable. Check your guild balance and permissions.")
    else
        G:Message("Transfer requested. Check the money log.")
    end
end

local function createDialog(m)
    local shade=CreateFrame("Frame",nil,G.window)
    m.shade=shade; shade:Hide(); shade:SetAllPoints(G.window)
    shade:SetFrameLevel(G.window:GetFrameLevel()+40)
    shade:EnableMouse(true); shade:EnableMouseWheel(true)
    shade:SetScript("OnMouseWheel",function() end)
    local bg=shade:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(.015,.016,.029,.76)
    local f=CreateFrame("Frame",nil,shade,"BackdropTemplate")
    f:SetSize(432,242); f:SetPoint("CENTER"); B:StorageSkin(f,"panel")
    m.title=label(f,"",18,16,396,17)
    m.balance=label(f,"",18,50,396)
    m.limit=label(f,"",18,70,396)
    m.inputs=CreateFrame("Frame",nil,f)
    m.inputs:SetPoint("TOPLEFT",18,-102); m.inputs:SetSize(396,54)
    m.fields={}
    for i,name in ipairs({"Gold","Silver","Copper"}) do
        local x=i==1 and 0 or i==2 and 180 or 292
        local width=i==1 and 172 or 104
        label(m.inputs,name,x,0,width)
        local input=T:Edit(m.inputs,x,-20,width)
        input:SetMaxLetters(16)
        input:SetScript("OnEscapePressed",function() G:CloseMoney() end)
        input:SetScript("OnEnterPressed",function(b) b:ClearFocus() end)
        input:SetScript("OnTabPressed",function() m.fields[i%3+1]:SetFocus() end)
        m.fields[i]=input
    end
    m.question=label(f,"",18,119,396,14)
    m.feedback=label(f,"",18,166,396)
    m.cancel=button(f,"Cancel",18,196,100,function() G:CloseMoney() end)
    -- Different positions prevent a double click on Review from transferring.
    m.review=button(f,"Review",310,196,104,review)
    m.confirm=button(f,"Confirm",158,196,116,confirm)
end

function G:UpdateMoney()
    local m=self.money
    if not m then return end
    if not self:Ready() then
        self:CloseMoney(); m.deposit:SetEnabled(false); m.withdraw:SetEnabled(false)
        return
    end
    local info=funds()
    local bank=info.bank
    m.value:SetText(bank and bank>=10000000 and string.format("%.0fg",math.floor(bank/10000)) or coins(bank))
    H:SetHelp(m.balanceArea,"Guild bank    "..coins(bank).."\nIn your bags    "..coins(info.wallet).."\nWithdrawal allowance    "..info.allowance)
    m.deposit:SetEnabled(info.deposit>0); m.withdraw:SetEnabled(info.withdraw>0)
    H:SetHelp(m.deposit,"Available to deposit    "..coins(info.deposit))
    H:SetHelp(m.withdraw,"Available to withdraw    "..coins(info.withdraw).."\nAllowance    "..info.allowance)
    if not m.action then return end
    if info[m.action]==0 or (m.pending and stale(m.pending,info)) then
        self:CloseMoney(); self:Message("Funds or access changed. Review the amount again.")
        return
    end
    local title=m.action=="deposit" and "Deposit" or "Withdraw"
    m.title:SetText(title.."    "..(info.guild~="" and info.guild or "Guild bank"))
    m.balance:SetText("Guild bank    "..coins(bank).."     ·     Bags    "..coins(info.wallet))
    m.limit:SetText("Available to "..m.action.."    "..coins(info[m.action]))
end

local function open(action)
    local m=G.money
    if m.action or (G.tabDialog and G.tabDialog.action) or not canTransfer() then return end
    if G.window.storageMenu then G.window.storageMenu:Hide() end
    if G.window.search then G.window.search:ClearFocus() end
    if not m.shade then createDialog(m) end
    m.action=action
    G:UpdateMoney()
    if not m.action then return end
    m.feedback:SetText("")
    m.question:Hide(); m.confirm:Hide(); m.inputs:Show(); m.review:Show()
    m.shade:Show(); m.fields[1]:SetFocus()
end

function G:CreateMoneyControls(parent)
    local m={}
    self.money=m
    m.balanceArea=CreateFrame("Frame",nil,parent)
    m.balanceArea:SetPoint("TOPLEFT"); m.balanceArea:SetSize(126,32); m.balanceArea:EnableMouse(true)
    FS.Eclipse:Icon(m.balanceArea,"Coin",16):SetPoint("LEFT",0,0)
    m.value=label(m.balanceArea,"",22,8,104)
    m.deposit=button(parent,"Deposit",130,1,84,function() open("deposit") end)
    m.withdraw=button(parent,"Withdraw",220,1,94,function() open("withdraw") end)
    m.deposit:SetEnabled(false); m.withdraw:SetEnabled(false)
end
