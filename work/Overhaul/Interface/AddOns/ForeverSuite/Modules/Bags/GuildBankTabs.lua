local _,FS=...
local G,B,T,H=FS.GuildBank,FS.modules.Bags,FS.Tools,FS.HUD

local Editor=FS.BankTabEditor
local function label(f,title,x,y,w,size)
    local t=H:Label(f,title,x,-y,w)
    B:StorageText(t); FS:ApplyFont(t,size or 13,"")
    t:SetWordWrap(false)
    return t
end
local function button(f,title,x,y,w,action)
    local b=H:Button(f,title,x,-y,w,action)
    b:RegisterForClicks("LeftButtonUp")
    B:StorageSkin(b,"button")
    return b
end
local function granted(fn)
    local value=T:Call(fn)
    return value==true or value==1
end
local function whole(n)
    return T:Number(n) and n>=0 and n%1==0
end
local function guildName()
    return T:Text(T:Call(_G.GetGuildInfo,"player"))
end
local function available()
    if not G:Ready() or (G.money and G.money.action) then return false end
    local ok,kind=pcall(_G.GetCursorInfo)
    if ok and H:Safe(kind) and not kind and B:Guard() then return true end
    G:Message("Finish the current action and clear your cursor first.")
    return false
end

-- Forever charges the guild balance. The number of tabs for sale is
-- smaller than the total number of tabs a guild can own.
local function quote()
    if not G:Ready() or G.tabsUnavailable or type(_G.BuyGuildBankTab)~="function" or not granted(_G.IsGuildLeader) then return end
    local count=T:Call(_G.GetNumGuildBankTabs)
    local maximum=_G.MAX_BUY_GUILDBANK_TABS or 6
    if not whole(count) or not whole(maximum) or count>=maximum or count>=8 or count~=#G.tabs then return end
    local cost=T:Call(_G.GetGuildBankTabCost)
    local balance=T:Call(_G.GetGuildBankMoney)
    local guild=guildName()
    if guild=="" or not whole(cost) or cost==0 or not whole(balance) then return end
    return {guild=guild,session=G.session,count=count,cost=cost,balance=balance}
end
-- The permission to write a tab description does not grant icon or name rights.
local function editable()
    local tab=G.tab
    if not G:Ready() or not tab or not G.tabs[tab] or not G.tabs[tab].view
        or type(_G.SetGuildBankTabInfo)~="function" or not granted(_G.CanEditGuildBankTabInfo)
        or T:Call(_G.GetCurrentGuildBankTab)~=tab then return end
    local count=T:Call(_G.GetNumGuildBankTabs)
    if not whole(count) or count<tab then return end
    local p=G:Permissions(tab)
    if not p.view then return end
    return {session=G.session,guild=guildName(),tab=tab,name=p.name,icon=p.icon}
end
local function current(snapshot,live)
    return live and snapshot.session==live.session and snapshot.guild==live.guild
        and snapshot.count==live.count and snapshot.balance==live.balance and snapshot.cost==live.cost
        and snapshot.tab==live.tab and snapshot.name==live.name and snapshot.icon==live.icon
end

local function invalidate()
    local buying=G.tabDialog.action=="buy"
    G:CloseTabDialog()
    G:Message(buying and "Purchase details changed. Review the price and balance again."
        or "The tab or your permissions changed. Reopen the editor.")
end
local function confirmPurchase()
    local d=G.tabDialog
    if d.action~="buy" or not d.shade:IsShown() or G.awaitingPurchase then return end
    if not available() then G:CloseTabDialog(); return end
    local q=d.snapshot
    if not current(q,quote()) then invalidate(); return end
    if q.balance<q.cost then return end
    -- Consume this click before the API can dispatch a synchronous update.
    -- A successful Lua call is not a receipt. Do not retry on a timer.
    G.awaitingPurchase=q
    G:CloseTabDialog()
    G.window.buyTab:SetEnabled(false)
    G:Message("Purchase requested. Waiting for the guild bank.")
    local ok,result=pcall(_G.BuyGuildBankTab)
    if G.awaitingPurchase~=q then return end
    if not ok or not H:Safe(result) or result==false then
        G.awaitingPurchase=nil
        G:Message("Could not request the tab purchase.")
    end
    G:QueueRefresh()
end

local function save()
    local d=G.tabDialog
    if d.action~="edit" or not d.shade:IsShown() then return end
    if not available() then G:CloseTabDialog(); return end
    if not current(d.snapshot,editable()) then invalidate(); return end
    local name=Editor.Input(d)
    if not name then Editor.Update(d); return end
    local tab,icon=d.snapshot.tab,d.icon
    local ok,result=pcall(_G.SetGuildBankTabInfo,tab,name,icon)
    if not ok or not H:Safe(result) or result==false then
        d.feedback:SetText("Could not save this tab.")
        return
    end
    G:CloseTabDialog()
    G:Message("Tab update requested.")
    G:QueueRefresh()
end

local function dialog()
    local d=Editor.Create(G,save)
    if d.buy then return d end
    local buy=d.panel(458,262)
    d.buy=buy
    d.title=label(buy,"",18,16,422,18)
    d.guild=label(buy,"",18,47,422,13)
    d.amounts={}
    for i,caption in ipairs({"Guild balance","Tab price","Balance after purchase"}) do
        local y=80+(i-1)*28
        label(buy,caption,18,y,211)
        local amount=label(buy,"",231,y,206)
        amount:SetJustifyH("RIGHT"); d.amounts[i]=amount
    end
    d.warning=label(buy,"",18,176,422)
    d.confirm=button(buy,"Confirm purchase",255,214,185,confirmPurchase)
    return d
end

function G:BuyTab()
    if self.awaitingPurchase or (self.tabDialog and self.tabDialog.action) or not available() then return end
    local q=quote()
    if not q then self:Message("No guild bank tab is available for purchase."); return end
    local d=dialog()
    Editor.Start(self,"buy",q)
    d.title:SetText("Buy guild bank tab "..(q.count+1).."?")
    d.guild:SetText(q.guild)
    local enough=q.balance>=q.cost
    d.amounts[1]:SetText(self:GuildCoins(q.balance))
    d.amounts[2]:SetText(self:GuildCoins(q.cost))
    d.amounts[3]:SetText(enough and self:GuildCoins(q.balance-q.cost) or "—")
    d.warning:SetText(enough and "This purchase spends guild funds and cannot be undone."
        or ("Deposit "..self:GuildCoins(q.cost-q.balance).." more before purchasing."))
    d.confirm:SetEnabled(enough)
end
function G:EditTab()
    if (self.tabDialog and self.tabDialog.action) or not available() then return end
    local p=editable()
    if not p then self:Message("This tab cannot be edited."); return end
    dialog()
    Editor.Show(self,p,"Edit tab "..p.tab..(p.guild~="" and "  ·  "..p.guild or ""))
end

-- Keep the dialog bound to the exact tab or price the player reviewed.
-- Only a server-side increase in the tab count unlocks another purchase.
function G:UpdateTabTools()
    local f=self.window
    local q,p=quote(),editable()
    local d=self.tabDialog
    if d and d.action then
        local live
        if d.action=="buy" then live=q else live=p end
        if not current(d.snapshot,live) then invalidate() end
    end
    local pending=self.awaitingPurchase
    if pending and #self.tabs>pending.count then
        self.awaitingPurchase=nil
        self:Message("Tab "..(pending.count+1).." is available. Select it to change its name and icon.")
    end
    f.editTab:SetShown(p~=nil)
    f.buyTab:SetShown(q~=nil)
    if q then
        f.buyTab:SetEnabled(not self.awaitingPurchase)
        f.buyTab:SetText(self.awaitingPurchase and "Pending" or "+ Buy tab")
        H:SetHelp(f.buyTab,"Tab "..(q.count+1).."  ·  "..self:GuildCoins(q.cost).." from guild funds")
    end
    return q~=nil
end
