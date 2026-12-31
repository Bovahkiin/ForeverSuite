local _,FS=...
local P,T,H,V=FS.GamePanels,FS.Tools,FS.HUD,FS.modules.Vendor

-- Preserve the client's own reputation-loss and trial-account dialogs.
local function safeAccount()
    local fn=_G.C_Reputation and _G.C_Reputation.GetGuildFactionData
    if not fn or T:Call(_G.GameLimitedMode_IsActive)~=false then return false end
    local ok,data=pcall(fn)
    if not ok or not H:Safe(data) then return false end
    return data==nil or (type(data)=="table" and T:Number(data.reaction) and data.reaction<=4
        and T:Number(data.currentStanding) and data.currentStanding<=0)
end
local function number(n) return T:Number(n) and n>=0 and n%1==0 end
local function registrar()
    local cost=T:Call(_G.GetGuildCharterCost)
    local money=T:Call(_G.GetMoney)
    if not number(cost) or cost>100000000000 or not number(money) or not safeAccount() then return end
    return {cost=cost,money=money,npc=T:Text(T:Call(_G.UnitGUID,"npc"))}
end
local function petition()
    local kind,name,_,max,leader,owner,required=T:Call(_G.GetPetitionInfo)
    local n=T:Call(_G.GetNumPetitionNames)
    if kind~="guild" or T:Text(name)=="" or T:Text(leader)=="" or type(owner)~="boolean"
        or not number(required) or not number(max) or not number(n) or n>max or required>max or max>10 then return end
    if not owner and not safeAccount() then return end
    local signers={}
    for i=1,n do
        local signer=T:Text(T:Call(_G.GetPetitionNameInfo,i))
        if signer=="" then return end
        signers[i]=signer
    end
    local data={name=name,leader=leader,owner=owner,required=required,max=max,count=n,signers=table.concat(signers,"\n")}
    if owner then
        local guid=T:Text(T:Call(_G.UnitGUID,"target"))
        local target=T:Text(T:Call(_G.UnitName,"target"))
        if n<max and guid~="" and target~="" and T:Call(_G.UnitIsPlayer,"target") and not T:Call(_G.UnitIsUnit,"target","player") then
            data.guid=guid; data.target=target
        end
    else data.canSign=n<max and T:Call(_G.CanSignPetition)==true end
    return data
end
local function same(a,b)
    if not a or not b then return false end
    if a.cost then return a.cost==b.cost and a.npc==b.npc end
    return a.name==b.name and a.leader==b.leader and a.owner==b.owner and a.required==b.required
        and a.max==b.max and a.signers==b.signers and a.guid==b.guid and a.canSign==b.canSign
end
local function active(v)
    return not InCombatLockdown() and v:IsShown() and P:HasSession(v.name) and not P.service.closed
end
local function click(v)
    local s=v.charter
    if not active(v) or s.sent or not s.main:IsEnabled() then return end
    local data=v.def.read()
    if not data then P:Native(v); return end
    local pending=s.pending
    local op=v.page.key
    local name=s.input:GetText():match("^%s*(.-)%s*$")
    if not same(s.data,data) or pending and (pending.session~=P.service or pending.name~=name or pending.op~=op or not same(pending.data,data)) then
        s.pending=nil; s.notice="The details changed. Review them again."; v:Render(); return
    end
    local fn,question
    if op=="purchase" then
        if data.money<data.cost then s.pending=nil; v:Render(); return end
        if name=="" or name:find("[|%c]") then s.status:SetText("Enter a guild name first."); return end
        fn=_G.BuyGuildCharter
        question="Buy a charter for "..name.." for "..V:Money(data.cost).."?"
    elseif op=="register" then
        fn=_G.TurnInGuildCharter
        question="Submit the signed charter in your bags and register the guild?"
    elseif data.owner then
        if not data.guid then v:Render(); return end
        fn=_G.OfferPetition
        question="Ask "..data.target.." to sign the charter for "..data.name.."?"
    else
        if not data.canSign then v:Render(); return end
        fn=_G.SignPetition
        question="Sign the charter for "..data.name.." led by "..data.leader.."?"
    end
    if not pending then
        s.pending={data=data,name=name,op=op,session=P.service,question=question}
        s.input:ClearFocus(); v:Render(); return
    end
    s.pending=nil; s.sent=true
    local ok,result
    if op=="purchase" then ok,result=pcall(fn,name) else ok,result=pcall(fn) end
    if not active(v) then return end
    if not ok or not H:Safe(result) or result==false then P:Native(v); return end
    if op=="purchase" then v:Close(); return end
    v:Render()
end
local function create(v,host)
    local s={}; v.charter=s
    local left=CreateFrame("Frame",nil,host,"BackdropTemplate")
    left:SetPoint("TOPLEFT",14,-14); left:SetSize(338,444); FS.modules.Bags:StorageSkin(left,"section")
    local seal=FS.Eclipse:Icon(left,"Flag",72); seal:SetPoint("TOP",0,-36)
    s.title=P:Label(left,"",16,132,306,20,22,true); s.title:SetJustifyH("CENTER")
    s.title:SetWordWrap(true); s.title:SetHeight(58)
    s.sub=P:Label(left,"",16,203,306,14,16,true); s.sub:SetJustifyH("CENTER")
    s.help=P:Label(left,"",30,252,278,15,16); s.help:SetWordWrap(true); s.help:SetHeight(160); s.help:SetJustifyV("TOP")
    s.heading=P:Label(host,"",384,31,466,18,20,true)
    s.input=T:Edit(host,384,-84,462); s.input:SetMaxLetters(24)
    s.input:SetScript("OnEnterPressed",function(b) b:ClearFocus() end)
    s.input:SetScript("OnTextChanged",function()
        if s.pending then s.pending=nil; v:Refresh() end
    end)
    s.body=P:Label(host,"",384,136,462,14,15); s.body:SetWordWrap(true); s.body:SetHeight(198); s.body:SetJustifyV("TOP")
    s.status=P:Label(host,"",384,340,462,14,16,true); s.status:SetHeight(60); s.status:SetWordWrap(true)
    s.main=P:Button(host,"",384,415,224,function() click(v) end)
    s.cancel=P:Button(host,"Cancel",620,415,226,function()
        if s.pending then s.pending=nil; v:Render() else v:Close() end
    end)
    return s
end
local function render(v,host,page)
    local data=v.def.read()
    if not data then
        if active(v) and not P.entering then P:Native(v) end
        return
    end
    local s=v.charter or create(v,host)
    if s.key~=page.key then s.key=page.key; s.pending=nil; s.notice=nil; s.input:ClearFocus() end
    local buy=page.key=="purchase"
    if not same(s.data,data) then s.pending=nil; s.sent=nil end
    if buy and data.money<data.cost then s.pending=nil end
    s.data=data
    s.input:SetShown(buy and not s.pending)
    local label,tip,enabled
    if data.cost then
        v.badge:SetText(V:Money(data.money))
        s.title:SetText("Guild charter"); s.sub:SetText("Purchase price    "..V:Money(data.cost))
        s.help:SetText("Choose a guild name and buy a charter. Collect the required signatures, then return to the registrar.")
        s.heading:SetText(buy and "Guild name" or "Register your guild")
        s.body:SetText(buy and "Enter a name of up to 24 characters. WoW will check whether it is available."
            or "Bring the signed charter in your bags. WoW checks the charter and signatures when you submit it.")
        label=buy and "Buy charter" or "Submit charter"
        enabled=not buy or data.money>=data.cost
        if not enabled then tip="Not enough money for a charter." end
    else
        v.badge:SetText(data.count.." / "..data.required.." signatures")
        s.title:SetText(data.name); s.sub:SetText("Guild master    "..data.leader)
        s.help:SetText(data.owner and "Target a player to request a signature. Use WoW to rename the guild."
            or "Your signature supports the creation of this guild. Check the guild name and guild master before signing.")
        s.heading:SetText("Signatures")
        s.body:SetText(data.count==0 and "No signatures yet." or data.signers)
        label=data.owner and "Request signature" or "Sign charter"
        enabled=data.owner and data.guid~=nil or data.canSign
        if data.owner then tip=data.count>=data.max and "This charter is full." or (data.target and "Target    "..data.target or "Target another player.")
        elseif not enabled then tip="You cannot sign this charter." end
    end
    s.status:SetText(s.pending and s.pending.question or s.sent and "Request sent to WoW." or s.notice or tip or "")
    s.main:SetText(s.pending and "Confirm" or label); s.main:SetEnabled(not not enabled and not s.sent)
    s.cancel:SetText(s.pending and "Cancel" or "Close")
end
local function leave(v)
    local s=v.charter
    if not s then return end
    s.data=nil; s.key=nil; s.pending=nil; s.sent=nil; s.notice=nil
    s.input:ClearFocus(); s.input:SetText("")
    s.title:SetText(""); s.sub:SetText(""); s.status:SetText(""); s.body:SetText("")
end
P:Register("Registrar",{
    title="Guild Registrar",icon="Guild",read=registrar,custom=render,leave=leave,
    available=function() return not not (_G.GetGuildCharterCost and _G.BuyGuildCharter and _G.TurnInGuildCharter) end,
    accept=function() return registrar()~=nil end,
    pages=function() return {{key="purchase",title="Buy charter",icon="Currency"},{key="register",title="Register guild"}} end,
    events={"PLAYER_MONEY","BAG_UPDATE_DELAYED","PLAYER_GUILD_UPDATE"},
    event=function(v,event)
        if v.charter and event=="BAG_UPDATE_DELAYED" and v.charter.pending then
            v.charter.pending=nil; v.charter.notice="Your bags changed. Review the charter again."
        end
    end,
})
P:Register("Petition",{
    title="Guild Charter",icon="Guild",read=petition,custom=render,leave=leave,
    available=function() return not not (_G.GetPetitionInfo and _G.GetNumPetitionNames and _G.GetPetitionNameInfo and
        _G.CanSignPetition and _G.SignPetition and _G.OfferPetition) end,
    accept=function() return petition()~=nil end,
    pages=function() return {{key="petition",title="Charter details"}} end,
    events={"PLAYER_TARGET_CHANGED","PLAYER_GUILD_UPDATE"},
})
