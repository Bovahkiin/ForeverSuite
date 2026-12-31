local _,FS=...
local P,T,V,H=FS.GamePanels,FS.Tools,FS.modules.Vendor,FS.HUD
local pages={{key="buy",title="Shop",icon="Vendor"},{key="sell",title="Sell from bags",icon="Bags"},
    {key="back",title="Buyback",icon="Stock"}}
local changed="The item, price or available quantity changed. Select it again."
local function number(n) return T:Number(n) and n>=0 and n%1==0 end
local function active(s)
    return s.v:IsShown() and P:HasSession("Merchant") and P:Enabled("Merchant") and V:CanTransact() and not V.busy
end
local function affordable(price)
    local money=T:Call(GetMoney)
    return number(money) and money-price>=V:Settings().moneyReserve
end
local function costs(index)
    local n=T:Call(_G.GetMerchantItemCostInfo,index)
    if not number(n) or n<1 or n>6 then return end
    local parts={}
    for i=1,n do
        local _,amount,link,currency=T:Call(_G.GetMerchantItemCostItem,index,i)
        local label=T:Text(link)~="" and link or T:Text(currency)
        if label=="" or not number(amount) or amount<1 then return end
        parts[i]=label.." × "..amount
    end
    return table.concat(parts,", ")
end
local function offer(index)
    local info=T:Call(V.MerchantItem,V,index)
    if type(info)~="table" or T:Text(info.name)=="" or not number(info.stackCount)
        or not number(info.price) or not T:Number(info.numAvailable)
        or not H:Safe(info.isPurchasable) or not H:Safe(info.hasExtendedCost) then return end
    local id=T:Call(_G.GetMerchantItemID,index)
    local link=T:Call(_G.GetMerchantItemLink,index)
    local size=math.max(1,info.stackCount)
    local max=T:Call(_G.GetMerchantItemMaxStack,index)
    max=number(max) and math.max(size,max) or size
    if info.numAvailable>=0 then max=math.min(max,info.numAvailable) end
    max=math.floor(max/size)*size
    local price=V:Money(info.price)
    local extra=info.hasExtendedCost and costs(index)
    if extra then price=(info.price>0 and price.." + " or "")..extra
    elseif info.hasExtendedCost then price="Special payment" end
    local available=info.numAvailable<0 and "In stock" or info.numAvailable.." available"
    local native=info.hasExtendedCost or not number(id) or id==0 or info.stackCount==0
    return {shop=true,index=index,id=id,link=link,title=info.name,icon=H:Safe(info.texture) and info.texture or nil,
        sub="× "..size.."   ·   "..price.."   ·   "..available,price=info.price,priceLabel=price,
        native=native,step=size,max=max,available=available,allowed=info.isPurchasable and max>0}
end
local function selling(item,plan)
    local max=math.min(item.count,math.max(0,(plan.totals[item.id] or 0)-(plan.reserves[item.id] or 0)))
    local reason=item.protection or (item.locked and "Locked") or (max==0 and "Reserved stock")
    item.title=item.name; item.step=1; item.max=max; item.allowed=not reason
    item.sub="× "..item.count.."   ·   "..(reason or V:Money(max*item.price))
    item.available=reason or ("Bag "..item.bag.."   ·   Slot "..item.slot.."   ·   "..max.." available to sell")
    return item
end
local function buybacks()
    local rows={}
    for _,r in ipairs(T:Call(V.BuybackList,V) or {}) do
        if number(r.price) and number(r.count) and r.count>0 and V:ItemID(r.link) then
            r.title=r.name; r.step=r.count; r.max=r.count; r.allowed=true
            r.sub="× "..r.count.."   ·   "..V:Money(r.price); r.available="Buy back the original stack"
            rows[#rows+1]=r
        end
    end
    return rows
end
local function matching(a,b)
    return a and b and a.index==b.index and a.id==b.id and a.guid==b.guid and a.name==b.name
        and a.bag==b.bag and a.slot==b.slot and a.count==b.count and a.link==b.link and a.title==b.title
        and a.price==b.price and a.step==b.step and a.native==b.native and a.priceLabel==b.priceLabel
end
local function live(s,r,n)
    if not active(s) or not r or not number(n) or n<1 or n%r.step~=0 then return end
    local item
    if s.key=="sell" then
        local sale=V:AvailableSale(r,true)
        if sale and sale.count==r.count and sale.price==r.price and n<=sale.sellCount then
            sale.sellCount=n; sale.manualLimit=n
            return sale
        end
        return
    elseif s.key=="back" then
        for _,b in ipairs(buybacks()) do if b.index==r.index then item=b; break end end
    else item=offer(r.index) end
    if not matching(r,item) or not item.allowed or n>item.max or item.native or not affordable(item.price*n/item.step) then return end
    return item
end
-- The Vendor lock also covers the simultaneous bags panel, stock automation
-- and the gold reserve. One manual request is never retried automatically.
local function buy(r,n)
    local before=T:Call(V.CountItem,V,r.id)
    local wallet=T:Call(GetMoney)
    if not number(before) or not number(wallet) then return end
    local cost=n/r.step*r.price
    V.busy=true; V.status="Waiting for purchase…"
    local ok,result=pcall(_G.BuyMerchantItem,r.index,n)
    if not ok or not H:Safe(result) or result==false then
        V.busy=false; V.status="The merchant declined this purchase."; return
    end
    local visit=V.visit
    V:WaitFor(function()
        local have=T:Call(V.CountItem,V,r.id)
        local money=T:Call(GetMoney)
        if number(have) and number(money) and have>=before+n and wallet-money>=cost then
            if visit then
                visit.restocked=visit.restocked+cost; visit.transactions=visit.transactions+1
            end
            return true
        end
    end,function()
        V.busy=false; V.status="Purchased "..r.title.." × "..n.."."; V:QueueRefresh()
    end,"Purchase")
end
local function watch(s)
    if s.watching or not s.v:IsShown() then return end
    local token={}; s.watching=token
    local function settle()
        if s.watching~=token or not s.v:IsShown() then return end
        if V.busy then C_Timer.After(.2,settle); return end
        s.watching=nil
        s.notice:SetText(V.status or ""); s.v:Refresh()
    end
    C_Timer.After(.2,settle)
end
local actions={sell="Sell",buy="Buy",back="Buy back"}
local function act(s)
    local r=s.selected
    if not r or not active(s) then return end
    if r.native then P:Native(s.v,"MerchantFrame"); return end
    local n=tonumber(s.amount:GetText())
    if not live(s,r,n) then s.notice:SetText(changed); s.v:Refresh(); return end
    local kind=s.key
    local action=actions[kind]
    local text=action.." "..r.title.." × "..n.." for "..V:Money(n/r.step*r.price).."?"
    s.amount:ClearFocus()
    s:ask(text,action,function()
        local item=kind==s.key and live(s,r,n)
        if not item or s.selected==nil or not matching(s.selected,r) or tonumber(s.amount:GetText())~=n then
            s.notice:SetText(changed); s.v:Refresh(); return
        end
        s.selected=nil
        if kind=="sell" then V:StartSelling(item)
        elseif kind=="back" then V:BuyBack(item)
        else buy(item,n) end
        watch(s); s.v:Render()
    end)
end
local function quote()
    if not _G.RepairAllItems then return end
    local q,reason=T:Call(V.RepairQuote,V)
    if not q then return nil,reason end
    local db=V:Settings()
    if db.repairLimit>0 and q.cost>db.repairLimit and not db.confirmRepair then return nil,"Over your repair limit" end
    return q
end
local function repair(s)
    if not active(s) then return end
    local q=quote()
    if not q then return end
    s:ask("Repair all items for "..V:Money(q.cost).." using "..q.source.." funds?","Repair all",function()
        if not active(s) then return end
        local fresh=quote()
        if not fresh or fresh.cost~=q.cost or fresh.source~=q.source then
            s.notice:SetText("Repair cost or payment source changed. Review the new price."); s.v:Refresh(); return
        end
        V.repairConfirmation=fresh; V:TryRepair(true); watch(s); s.v:Render()
    end)
end
local function quantity(s)
    local r=s.selected
    local n=tonumber(s.amount:GetText())
    local valid=r and r.allowed and number(n) and n>=r.step and n<=r.max and n%r.step==0
    local cost=valid and n/r.step*r.price or 0
    local enough=s.key=="sell" or affordable(cost)
    local ready=active(s)
    s.action:SetEnabled(not not (ready and r and (r.native or valid and enough)))
    s.minus:SetEnabled(not not (valid and n>r.step)); s.plus:SetEnabled(not not (valid and n<r.max))
    local text=""
    if r then
        if r.native then text="Review special costs in the game window."
        elseif not r.allowed then text="Unavailable"
        elseif not valid then text="Choose up to "..r.max.." in steps of "..r.step.."."
        elseif not enough then text="Not enough funds above your reserve."
        else text=(s.key=="sell" and "Receive  " or "Total  ")..V:Money(cost) end
    end
    s.total:SetText(text)
end
local function create(v)
    local s=P:TradeList(v,function(list,r)
        list.selected=r; list.amount:SetText(tostring(r.step)); list.notice:SetText(""); v:Render()
    end)
    local d=s.detail
    s.image=d:CreateTexture(nil,"ARTWORK"); s.image:SetSize(64,64); s.image:SetPoint("TOPLEFT",20,-20)
    s.title=P:Label(d,"",100,25,354,18,19,true); s.stock=P:Label(d,"",100,56,354,13,15)
    s.price=P:Label(d,"",20,105,436,14,16); s.price:SetWordWrap(true); s.price:SetHeight(44)
    s.caption=P:Label(d,"Quantity",20,173,110,14,16,true)
    local function change(dir)
        if not s.selected then return end
        local r=s.selected; local n=tonumber(s.amount:GetText()) or 0
        s.amount:SetText(tostring(math.max(r.step,math.min(r.max,n+dir*r.step)))); quantity(s)
    end
    s.minus=P:Button(d,"-",130,164,50,function() change(-1) end)
    s.amount=T:Edit(d,188,-164,118); s.amount:SetMaxLetters(6)
    s.amount:SetScript("OnTextChanged",function() quantity(s) end)
    s.plus=P:Button(d,"+",314,164,50,function() change(1) end)
    s.max=P:Button(d,"Max",372,164,84,function()
        if s.selected then s.amount:SetText(tostring(s.selected.max)); quantity(s) end
    end)
    s.total=P:Label(d,"",20,217,436,16,17,true); s.total:SetTextColor(unpack(FS.Themes:Palette().secondary))
    s.action=P:Button(d,"Buy",20,252,436,function() act(s) end)
    s.wallet=P:Label(d,"",20,310,436,14,16,true)
    s.repairs=P:Label(d,"",20,357,272,13,15)
    s.repair=P:Button(d,"Repair all",300,348,156,function() repair(s) end)
    return s
end
local function render(v,_,page)
    local s=v.merchant or create(v); v.merchant=s
    if s.key~=page.key then
        s:reset(); s.key=page.key; s.amount:SetText("")
        s.notice:SetText("Select an item to review its quantity and price.")
    end
    local items={}
    if s.key=="sell" then
        local plan=V:BuildPlan()
        for _,item in ipairs(plan.items) do items[#items+1]=selling(item,plan) end
    elseif s.key=="back" then items=buybacks()
    else
        local count=T:Call(_G.GetMerchantNumItems)
        if number(count) then
            for i=1,math.min(count,5000) do items[#items+1]=offer(i) end
        end
    end
    local r
    for _,item in ipairs(items) do if matching(item,s.selected) then r=item; break end end
    if s.selected and not r then s:cancel(); s.notice:SetText(changed) end
    s.selected=r; s.data=items; s:list()
    s.image:SetTexture(r and r.icon or 134400); s.image:SetShown(r~=nil)
    s.title:SetText(r and r.title or page.title)
    s.stock:SetText(r and r.available or #items.." entries")
    s.price:SetText(r and (r.priceLabel and r.priceLabel.."   ·   per "..r.step or r.sub) or "Choose an item from the list.")
    local adjust=r and not r.native and r.allowed and r.max>r.step
    for _,b in ipairs({s.caption,s.minus,s.amount,s.plus,s.max}) do b:SetShown(not not adjust) end
    s.action:SetText(r and r.native and "Review in game" or actions[s.key])
    local funds=T:Call(GetMoney)
    s.wallet:SetText("Balance   "..(number(funds) and V:Money(funds) or "—").."    ·    Reserve   "..V:Money(V:Settings().moneyReserve))
    local q,reason=quote()
    s.repairs:SetText(q and V:Money(q.cost).."   ·   "..q.source or reason or "No repairs available")
    s.repair:SetEnabled(q~=nil and active(s))
    quantity(s)
    if V.busy then s.notice:SetText(V.status or "Transaction in progress…"); watch(s) end
end
P:Register("Merchant",{owner="Vendor",title="Merchant",icon="Vendor",
    available=function()
        return type(_G.GetMerchantNumItems)=="function" and type(_G.BuyMerchantItem)=="function"
            and type((C_MerchantFrame and C_MerchantFrame.GetItemInfo) or _G.GetMerchantItemInfo)=="function"
    end,
    accept=function() return V.merchantOpen and V:Settings().enabled end,
    events={"MERCHANT_UPDATE","MERCHANT_FILTER_ITEM_UPDATE","PLAYER_MONEY","BAG_UPDATE_DELAYED","UPDATE_INVENTORY_DURABILITY"},
    pages=function() return pages end,custom=render,
    leave=function(v)
        local s=v.merchant
        if s then s:reset(); s.watching=nil; s.key=nil; s.amount:ClearFocus() end
    end})
