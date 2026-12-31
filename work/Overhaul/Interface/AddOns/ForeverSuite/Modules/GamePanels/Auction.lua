local _,FS=...
local P,T,V,H,A=FS.GamePanels,FS.Tools,FS.modules.Vendor,FS.HUD,FS.modules.AuctionHouse
local pages={{key="browse",title="Buy",icon="AuctionHouse"},{key="post",title="Sell",icon="Bags"},
    {key="owned",title="My auctions",icon="Currency"}}
local changed="The listing or price changed. Refresh and review it again."
local function number(n) return T:Number(n) and n>=0 and n%1==0 end
local function positive(n) return number(n) and n>0 end
local function money(n) return number(n) and n<100000000000 and V:Money(n) or "—" end
local function balance(n)
    local wallet=T:Call(GetMoney)
    return number(wallet) and number(n) and wallet>=n and n<100000000000
end
local function read(method,...)
    return T:Call(C_AuctionHouse and C_AuctionHouse[method],...)
end
local function clean(t,...)
    if not H:Safe(t) or type(t)~="table" then return false end
    for i=1,select("#",...) do if not H:Safe(t[select(i,...)]) then return false end end
    return true
end
local function keyCopy(k)
    if clean(k,"itemID","itemLevel","itemSuffix","battlePetSpeciesID") and positive(k.itemID)
        and number(k.itemLevel or 0) and T:Number(k.itemSuffix or 0) and number(k.battlePetSpeciesID or 0) then
        return {itemID=k.itemID,itemLevel=k.itemLevel or 0,itemSuffix=k.itemSuffix or 0,battlePetSpeciesID=k.battlePetSpeciesID or 0}
    end
end
local function same(a,b)
    b=keyCopy(b)
    return a and b and a.itemID==b.itemID and a.itemLevel==b.itemLevel and a.itemSuffix==b.itemSuffix and a.battlePetSpeciesID==b.battlePetSpeciesID
end
local function active(s)
    return not InCombatLockdown() and P:HasSession("Auction") and P:Enabled("Auction") and s.v:IsShown()
        and not A.fullScan and not CursorHasItem() and not T:Call(_G.SpellIsTargeting)
end
local function ready(s)
    if not active(s) or s.wait or s.quote or s.pending then return false end
    if C_AuctionHouse.IsThrottledMessageSystemReady and read("IsThrottledMessageSystemReady")~=true then
        s.notice:SetText("The auction house is busy. Wait before trying again."); return false
    end
    return true
end
-- No mutating request is automatically repeated. PostItem and PostCommodity
-- return false on a normal submission, true when a second approval is needed.
local function request(s,method,...)
    if not active(s) or type(C_AuctionHouse[method])~="function" then
        s.notice:SetText("Use game controls for this action."); return false
    end
    local ok,result=pcall(C_AuctionHouse[method],...)
    if not ok or not H:Safe(result) then s.notice:SetText("Request declined. Review the auction house."); return false end
    return true,result
end
local function waiting(s,kind,id)
    s.wait={kind=kind,id=id}; s.notice:SetText("Waiting for auction confirmation…")
end
local function endQuote(s)
    if not s.quote then return end
    s.quote=nil
    if not InCombatLockdown() then read("CancelCommoditiesPurchase") end
end
local function reset(s)
    endQuote(s)
    if s.warning then s.warning=nil; read("CancelSell") end
    s:reset(); s.listing=nil; s.results=false; s.bidding=nil; s.query:ClearFocus(); s.quantity:ClearFocus()
    for _,field in ipairs(s.coins) do field:ClearFocus(); field:SetText("") end
end
local function addName(row)
    local key=row.key
    local info=read("GetItemKeyInfo",key)
    if clean(info,"itemName","iconFileID","isCommodity") then
        row.title=T:Text(info.itemName); row.icon=info.iconFileID; row.commodity=info.isCommodity
    end
    if not row.title or row.title=="" then row.title="Item #"..key.itemID end
    if key.itemLevel>0 then row.title=row.title.."   ·   "..key.itemLevel end
    row.link=row.link or read("GetItemKeySampleLink",key)
    return row
end
local function browse(s)
    if not ready(s) then return end
    local text=s.query:GetText():match("^%s*(.-)%s*$")
    if text=="" then s.notice:SetText("Enter an item name first."); return end
    reset(s); s:list()
    s.notice:SetText("Searching for "..text.."…")
    s.browsing=request(s,"SendBrowseQuery",{searchString=text,sorts={},filters={}})
    s.v:Render()
end
local function find(s,r)
    if not ready(s) or not r then return end
    if r.commodity==nil then
        addName(r)
        if r.commodity==nil then s.notice:SetText("Item details are loading. Select it again shortly."); return end
    end
    reset(s); s.listing=r; s.notice:SetText("Loading auctions…")
    if not request(s,"SendSearchQuery",r.key,{},true) then s.listing=nil end
    s.v:Render()
end
local function browseRows()
    local rows={}
    local raw=read("GetBrowseResults")
    if type(raw)~="table" then return rows end
    for _,r in ipairs(raw) do
        if clean(r,"itemKey","minPrice","totalQuantity") then
            local key=keyCopy(r.itemKey)
            if key and positive(r.totalQuantity) then
                rows[#rows+1]=addName({key=key,sub=r.totalQuantity.." listed   ·   From "..money(r.minPrice)})
            end
        end
    end
    return rows
end
local function itemRow(r,i)
    local raw=read("GetItemSearchResultInfo",r.key,i)
    if not clean(raw,"auctionID","itemLink","itemKey","buyoutAmount","quantity","containsOwnerItem","containsAccountItem",
        "minBid","bidder","bidAmount")
        or not positive(raw.auctionID) or not same(r.key,raw.itemKey) or not positive(raw.quantity) then return end
    local own=raw.containsOwnerItem or raw.containsAccountItem
    local price=raw.buyoutAmount
    local detail=positive(price) and "Buyout "..money(price) or "Bid only   ·   "..money(raw.minBid)
    return {key=r.key,title=r.title,icon=r.icon,link=T:Text(raw.itemLink),id=raw.auctionID,index=i,
        count=raw.quantity,price=price,own=own,minimum=raw.minBid,bid=raw.bidAmount,bidder=raw.bidder,
        sub=(own and "Your auction   ·   " or "× "..raw.quantity.."   ·   ")..detail}
end
local function offers(r)
    local rows={}
    local commodity=r.commodity
    local n=commodity and read("GetNumCommoditySearchResults",r.key.itemID) or read("GetNumItemSearchResults",r.key)
    if not number(n) then return rows end
    local available=0
    for i=1,n do
        if commodity then
            local raw=read("GetCommoditySearchResultInfo",r.key.itemID,i)
            if clean(raw,"itemID","quantity","unitPrice","containsOwnerItem","containsAccountItem","numOwnerItems")
                and raw.itemID==r.key.itemID and positive(raw.unitPrice) and positive(raw.quantity) then
                local units=raw.quantity
                if raw.containsOwnerItem or raw.containsAccountItem then units=0 end
                if units>0 then
                    available=available+units
                    rows[#rows+1]={key=r.key,commodity=true,title=r.title,icon=r.icon,link=r.link,price=raw.unitPrice,
                        count=available,sub=money(raw.unitPrice).." each   ·   "..units.." listed"}
                end
            end
        else rows[#rows+1]=itemRow(r,i) end
    end
    return rows
end
local function ownedRow(i)
    local raw=read("GetOwnedAuctionInfo",i)
    if not clean(raw,"auctionID","itemKey","itemLink","status","quantity","buyoutAmount","bidAmount","timeLeftSeconds")
        or not positive(raw.auctionID) or not positive(raw.quantity) then return end
    local key=keyCopy(raw.itemKey)
    if not key then return end
    local status=raw.status==0 and "Active" or "Sold"
    local price=positive(raw.buyoutAmount) and raw.buyoutAmount or raw.bidAmount
    return addName({id=raw.auctionID,index=i,key=key,link=raw.itemLink,count=raw.quantity,status=raw.status,
        price=price,bid=raw.bidAmount,time=raw.timeLeftSeconds,sub=status.."   ·   × "..raw.quantity.."   ·   "..money(price)})
end
local function ownedRows()
    local rows={}
    local n=read("GetNumOwnedAuctions")
    if number(n) then for i=1,n do rows[#rows+1]=ownedRow(i) end end
    return rows
end
local function owned(s)
    if not ready(s) then return end
    reset(s); s.notice:SetText("Loading your auctions…")
    request(s,"QueryOwnedAuctions",{})
end
local function location(item)
    return T:Call(_G.ItemLocation and ItemLocation.CreateFromBagAndSlot,ItemLocation,item.bag,item.slot)
end
local function sellRows()
    local rows={}
    for _,r in ipairs(V:Snapshot(true)) do
        local loc=location(r)
        if not r.pending and not r.locked and not r.quest and not r.refundable and not r.inSet and loc and
            read("IsSellItemValid",loc,false)==true then
            local status=read("GetItemCommodityStatus",loc)
            if status==1 or status==2 then
                r.commodity=status==2; r.title=r.name
                r.sub="× "..r.count.."   ·   Bag "..r.bag.."   ·   Slot "..r.slot
                rows[#rows+1]=r
            end
        end
    end
    return rows
end
local function matches(a,b)
    return a and b and a.id==b.id and a.index==b.index and a.count==b.count and a.price==b.price
        and a.bid==b.bid and a.bidder==b.bidder and a.minimum==b.minimum and a.link==b.link and a.guid==b.guid and a.status==b.status and a.own==b.own
        and a.commodity==b.commodity and a.bag==b.bag and a.slot==b.slot and (not a.key or same(a.key,b.key))
end
local function amount(field)
    local text=field:GetText()
    if text=="" then return 0 end
    return text:match("^%d+$") and tonumber(text) or nil
end
local function enteredPrice(s)
    local g,silver,c=amount(s.coins[1]),amount(s.coins[2]),amount(s.coins[3])
    if not g or not silver or not c or silver>99 or c>99 then return end
    local price=g*10000+silver*100+c
    if positive(price) and (c==0 or read("SupportsCopperValues")==true) then return price end
end
local function postData(s,r)
    if not r or s.key~="post" then return end
    local n=amount(s.quantity)
    local price=enteredPrice(s)
    if not positive(n) or n>r.count or (not r.commodity and n~=1) or not price or price*n>=100000000000 then return end
    local live=V:ReadItem(r.bag,r.slot,true)
    if not live or live.pending or live.locked or live.inSet or live.refundable or live.quest or live.id~=r.id
        or live.bagLink~=r.bagLink or live.guid~=r.guid or live.count~=r.count then return end
    local loc=location(live)
    if not loc or read("IsSellItemValid",loc,false)~=true or read("GetItemCommodityStatus",loc)~=(r.commodity and 2 or 1) then return end
    local deposit
    if r.commodity then deposit=read("CalculateCommodityDeposit",r.id,s.duration,n)
    else deposit=read("CalculateItemDeposit",loc,s.duration,n) end
    if not balance(deposit) then return end
    return {loc=loc,price=price,n=n,duration=s.duration,deposit=deposit}
end
local function post(s,r)
    local p=postData(s,r)
    if not p then s.notice:SetText("Check the stack, price, deposit and available funds."); return end
    local message="List "..r.title.." × "..p.n.." for "..money(p.price).." each?\nTotal "..money(p.price*p.n)
        .."   ·   "..(12*2^(p.duration-1)).." hours\nDeposit "..money(p.deposit).."   ·   Auction fees apply."
    local function submit(confirm)
        local live=postData(s,r)
        if not ready(s) or s.selected~=r or not live or live.n~=p.n or live.price~=p.price
            or live.deposit~=p.deposit or live.duration~=p.duration then
            if s.warning then s.warning=nil; read("CancelSell") end
            s.notice:SetText(changed); return
        end
        local prefix=confirm and "ConfirmPost" or "Post"
        local ok,warning
        s.warning=nil
        waiting(s,"post")
        if r.commodity then ok,warning=request(s,prefix.."Commodity",live.loc,p.duration,p.n,p.price)
        else ok,warning=request(s,prefix.."Item",live.loc,p.duration,1,nil,p.price) end
        if not ok then s.wait=nil; return end
        if not confirm and warning==true then
            s.wait=nil; s.warning=true
            s:ask("WoW requires additional confirmation. Check the price carefully.\n"..message,
                "Confirm listing",function() submit(true) end)
        end
    end
    s:ask(message,"Post auction",function() submit(false) end)
end
local function cancelCost(r)
    if r and r.status==0 and read("CanCancelAuction",r.id)==true then return read("GetCancelCost",r.id) end
end
local function cancel(s,r)
    local fee=cancelCost(r)
    if not balance(fee) then s.notice:SetText("Cancellation is unavailable or unaffordable."); return end
    s:ask("Cancel "..r.title.." × "..r.count.."?\n"..r.sub.."\nCancellation fee "..money(fee)..". You will lose the deposit.",
        "Cancel auction",function()
            local live=ownedRow(r.index)
            if not ready(s) or s.key~="owned" or not matches(live,r) or cancelCost(live)~=fee or not balance(fee) then
                s.notice:SetText(changed); return
            end
            waiting(s,"cancel",r.id)
            if not request(s,"CancelAuction",r.id) then s.wait=nil end
        end)
end
local function highest(r)
    return r.bidder and r.bidder==T:Call(_G.UnitGUID,"player")
end
local function canBid(r)
    return r and not r.commodity and not r.own and not highest(r) and positive(r.minimum)
        and (not positive(r.price) or r.minimum<r.price)
end
-- minBid is the current threshold supplied by the server, including the
-- increment. A bid can never turn into a buyout, even after a refresh.
local function validBid(r,n)
    return canBid(r) and positive(n) and n>=r.minimum and (not positive(r.bid) or n>r.bid)
        and (not positive(r.price) or n<r.price) and balance(n)
end
local function bid(s,r)
    local n=enteredPrice(s)
    if not validBid(r,n) or not s.listing then return end
    local function unchanged()
        local live=itemRow(s.listing,r.index)
        return matches(r,live) and validBid(live,n)
    end
    if not unchanged() then s.notice:SetText(changed); s.v:Refresh(); return end
    s:ask("Bid "..money(n).." on "..r.title.." × "..r.count.."?\nAuction #"..r.id..
        "   ·   Minimum "..money(r.minimum).."\nA placed bid cannot be withdrawn.","Place bid",function()
            if not ready(s) or s.key~="browse" or not s.listing or not s.bidding or s.selected~=r
                or enteredPrice(s)~=n or not unchanged() then
                s.notice:SetText(changed); s.v:Refresh(); return
            end
            waiting(s,"bid",r.id)
            if not request(s,"PlaceBid",r.id,n) then s.wait=nil end
        end)
end
local function buy(s,r)
    if r.own or not positive(r.price) then return end
    if r.commodity then
        local n=amount(s.quantity)
        if not positive(n) or n>r.count or not balance(n*r.price) then
            s.notice:SetText("Check quantity, price limit and available funds."); return
        end
        s.quantity:ClearFocus()
        s.quote={row=r,n=n,limit=n*r.price}
        s.notice:SetText("Requesting a live price. You will review the total before paying.")
        if not request(s,"StartCommoditiesPurchase",r.key.itemID,n) then s.quote=nil end
    else
        s:ask("Buy "..r.title.." × "..r.count.." for "..money(r.price).."?\nAuction #"..r.id,"Buy now",function()
            if not ready(s) or not s.listing or s.key~="browse" or not matches(itemRow(s.listing,r.index),r)
                or not balance(r.price) then s.notice:SetText(changed); return end
            waiting(s,"buy",r.id)
            if not request(s,"PlaceBid",r.id,r.price) then s.wait=nil end
        end)
    end
end
local function price(s,unit,total)
    local q=s.quote
    if not q then return end
    local r=q.row
    if q.total or not positive(unit) or not positive(total) or unit>r.price or total>q.limit
        or not balance(total) or s.selected~=r or not active(s) then
        s:cancel(); endQuote(s); s.notice:SetText(changed); return
    end
    q.total=total
    s:ask("Buy "..r.title.." × "..q.n.."?\nLive total "..money(total).."   ·   "..money(unit).." each\nConfirm before the quote expires.",
        "Pay "..money(total),function()
            local left=read("GetQuoteDurationRemaining")
            if s.quote~=q or s.selected~=r or s.key~="browse" or amount(s.quantity)~=q.n or not active(s)
                or not T:Number(left) or left<=0 or not balance(total) then
                endQuote(s); s.notice:SetText("Quote expired or changed. Request a fresh quote."); return
            end
            s.quote=nil; waiting(s,"commodity",r.key.itemID)
            if not request(s,"ConfirmCommoditiesPurchase",r.key.itemID,q.n) then s.wait=nil; read("CancelCommoditiesPurchase") end
        end)
end
local function display(s)
    local r=s.selected
    local buying,posting=s.key=="browse",s.key=="post"
    local bidding=buying and s.bidding and canBid(r)
    s.bid:SetShown(not not (buying and canBid(r)))
    s.bid:SetEnabled(not s.wait)
    s.bid:SetText(bidding and "Cancel bid entry" or "Enter bid")
    local quantity=posting or (r and r.commodity and buying)
    s.query:SetShown(buying)
    s.submit:SetShown(buying)
    s.heading:SetShown(not buying)
    s.heading:SetText(posting and "Items available to list" or "Your listings")
    s.icon:SetShown(r~=nil); s.icon:SetTexture(r and r.icon)
    local title=r and r.title or s.listing and s.listing.title
    s.title:SetText(title or (buying and "Search the auction house" or "Select an item"))
    s.sub:SetText(r and r.sub or #s.data.." results")
    s.quantity:SetShown(not not quantity); s.qtyLabel:SetShown(not not quantity)
    s.durationButton:SetShown(posting)
    s.durationButton:SetText((12*2^(s.duration-1)).." hours")
    s.priceBox:SetShown(not not (posting or bidding))
    local detail,hint,action,enabled
    if posting then
        detail="Enter the buyout price per item in gold, silver and copper."
        local p=postData(s,r)
        if p then hint="Total "..money(p.n*p.price).."   ·   Deposit "..money(p.deposit)
        else hint="Check quantity, price and available funds." end
        action="Review listing"; enabled=p~=nil
    elseif not buying then
        local cost=cancelCost(r)
        if r then
            detail=r.status==0 and "Auction #"..r.id or "Sold   ·   Check your mailbox for payment."
            if positive(r.bid) then detail=detail.."   ·   Bid "..money(r.bid) end
            if r.status==0 and number(r.time) then detail=detail.."\n"..math.ceil(r.time/60).." minutes left" end
        else detail="Refresh to see your current auctions." end
        hint=number(cost) and "Cancellation fee "..money(cost) or "No cancellable listing selected."
        action="Review cancellation"; enabled=balance(cost)
    elseif not r then
        detail=s.listing and "Select a listing to review the price." or
            "Search by item name. Use the filter on the left to narrow the results."
        action="Review purchase"
    elseif bidding then
        local n=enteredPrice(s)
        detail="Minimum bid "..money(r.minimum).."   ·   "..(positive(r.price) and "Buyout "..money(r.price) or "No buyout")
        enabled=validBid(r,n)
        if positive(r.price) and n and n>=r.price then hint="Bid below the buyout or choose Review buyout."
        elseif enabled then hint="Your bid   "..money(n)
        else hint="Check your bid, minimum and available funds." end
        action="Review bid"
    elseif r.commodity then
        detail="WoW fills the cheapest offers first. You can buy up to "..r.count.." at or below this price."
        local n=amount(s.quantity)
        enabled=positive(n) and n<=r.count and balance(n*r.price)
        hint=enabled and "Maximum total "..money(n*r.price) or "Check quantity and available funds."
        action=s.quote and "Cancel quote" or "Request live price"
    else
        detail="Auction #"..r.id.."   ·   "..r.count.." in this listing"
        if canBid(r) then detail=detail.."\nMinimum bid "..money(r.minimum) end
        if r.own then hint="You cannot buy your own auctions."
        elseif not positive(r.price) then hint=highest(r) and "You are the highest bidder." or "No buyout available."
        elseif not balance(r.price) then hint="Not enough funds for this buyout."
        else enabled=true; hint="Total "..money(r.price) end
        action="Review buyout"
    end
    s.info:SetText(detail); s.summary:SetText(hint or "")
    s.action:SetText(action); s.action:SetEnabled(not s.wait and not not (enabled or s.quote))
    s.refresh:SetText(s.listing and "Refresh offers" or "Refresh")
    s.refresh:SetEnabled(not s.wait and not s.quote)
    s.back:SetShown(buying and s.listing~=nil and not bidding)
    s.submit:SetEnabled(not s.wait and not s.quote)
    local more=false
    if buying and s.results then
        if not s.listing then more=read("HasFullBrowseResults")==false
        elseif s.listing.commodity then more=read("HasFullCommoditySearchResults",s.listing.key.itemID)==false
        else more=read("HasFullItemSearchResults",s.listing.key)==false end
    end
    s.more:SetShown(more and not bidding)
    s.wallet:SetText("Balance   "..money(T:Call(GetMoney)))
end
local function choose(s,r)
    if not active(s) or s.wait or s.quote or s.pending then return end
    if s.key=="browse" and not s.listing then find(s,r); return end
    s.selected=r; s.bidding=nil
    s.quantity:SetText("1")
    for _,field in ipairs(s.coins) do field:SetText("") end
    s.notice:SetText(""); s:list(); display(s)
end
local function action(s)
    if s.quote and not s.pending then
        endQuote(s); s.notice:SetText("Quote cancelled."); display(s); return
    end
    if not s.selected or not ready(s) then return end
    s.quantity:ClearFocus()
    for _,field in ipairs(s.coins) do field:ClearFocus() end
    if s.key=="post" then post(s,s.selected)
    elseif s.key=="owned" then cancel(s,s.selected)
    elseif s.bidding then bid(s,s.selected)
    else buy(s,s.selected) end
    display(s)
end
local function create(v)
    local s=P:TradeList(v,choose)
    local d=s.detail
    H:SetHelp(s.search,"Filter the loaded results on this page.")
    s.query=T:Edit(d,16,-14,308); s.query:SetMaxLetters(63); T:SearchField(s.query)
    s.query:SetScript("OnEnterPressed",function() browse(s) end)
    s.submit=P:Button(d,"Search",332,14,130,function() browse(s) end)
    s.heading=P:Label(d,"",18,20,440,17,18,true)
    s.icon=d:CreateTexture(nil,"ARTWORK"); s.icon:SetPoint("TOPLEFT",18,-67); s.icon:SetSize(50,50)
    s.title=P:Label(d,"",82,68,380,16,17,true); s.sub=P:Label(d,"",82,95,378,13,15)
    s.info=P:Label(d,"",18,131,442,14,15); s.info:SetWordWrap(true); s.info:SetHeight(58)
    s.qtyLabel=P:Label(d,"Quantity",18,199,100,14,16,true)
    s.quantity=T:Edit(d,122,-192,112); s.quantity:SetMaxLetters(6)
    s.durationButton=P:Button(d,"",255,192,207,function()
        s.duration=s.duration%3+1; display(s)
    end)
    s.bid=P:Button(d,"Enter bid",18,192,174,function()
        if s.wait or s.pending or s.key~="browse" or not canBid(s.selected) then return end
        s.bidding=not s.bidding
        local n=s.selected.minimum
        if s.bidding then
            s.coins[1]:SetText(tostring(math.floor(n/10000)))
            s.coins[2]:SetText(tostring(math.floor(n/100)%100))
            s.coins[3]:SetText(tostring(n%100))
        end
        display(s)
    end)
    s.priceBox=CreateFrame("Frame",nil,d); s.priceBox:SetPoint("TOPLEFT",18,-236); s.priceBox:SetSize(442,40)
    s.coins={}
    local function update()
        if s.key and s.data and s.selected and not s.pending then display(s) end
    end
    s.quantity:SetScript("OnTextChanged",update)
    for i,coin in ipairs({"Gold","Silver","Copper"}) do
        local x=(i-1)*150
        local field=T:Edit(s.priceBox,x,0,80)
        field:SetMaxLetters(i==1 and 7 or 2); field:SetScript("OnTextChanged",update)
        P:Label(s.priceBox,coin,x+86,7,60,13,14)
        s.coins[i]=field
    end
    s.coins[3]:SetEnabled(read("SupportsCopperValues")==true)
    s.summary=P:Label(d,"",18,279,444,14,16,true); s.summary:SetTextColor(unpack(FS.Themes:Palette().secondary))
    s.wallet=P:Label(d,"",18,312,439,14,15)
    s.refresh=P:Button(d,"Refresh",18,354,168,function()
        if s.wait or s.pending or s.quote then return end
        if s.key=="post" then s.selected=nil; v:Render()
        elseif s.key=="owned" then owned(s); v:Render()
        elseif s.listing then find(s,s.listing)
        else browse(s) end
    end)
    s.back=P:Button(d,"All results",18,235,174,function()
        if s.pending or s.wait then return end
        reset(s); s.results=true; v:Render()
    end)
    s.more=P:Button(d,"Load more",244,235,218,function()
        if not ready(s) then return end
        if not s.listing then request(s,"RequestMoreBrowseResults")
        elseif s.listing.commodity then request(s,"RequestMoreCommoditySearchResults",s.listing.key.itemID)
        else request(s,"RequestMoreItemSearchResults",s.listing.key) end
    end)
    s.action=P:Button(d,"",196,354,266,function() action(s) end)
    s.dismiss:HookScript("OnClick",function()
        if s.quote then endQuote(s); s.notice:SetText("Quote cancelled.") end
        if s.warning then s.warning=nil; read("CancelSell"); s.notice:SetText("Listing cancelled.") end
        display(s)
    end)
    return s
end
local function render(v,_,page)
    local s=v.auction or create(v); v.auction=s
    if s.key~=page.key then
        reset(s); s.key=page.key; s.duration=1; s.browsing=nil
        if s.key=="owned" then owned(s) end
    end
    if s.key=="post" then s.data=sellRows()
    elseif s.key=="owned" then s.data=s.results and ownedRows() or {}
    elseif s.results then s.data=s.listing and offers(s.listing) or browseRows()
    else s.data={} end
    if s.selected then
        local found
        for i,r in ipairs(s.data) do
            if matches(r,s.selected) then s.data[i]=s.selected; found=true; break end
        end
        if not found then
            s:cancel(); endQuote(s); s.selected=nil; s.bidding=nil
            if s.warning then s.warning=nil; read("CancelSell") end
            if not s.wait then s.notice:SetText(changed) end
        end
    end
    s:list(); display(s)
    if s.wait then s.notice:SetText("Waiting for auction confirmation…") end
end
local events={"AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED","AUCTION_HOUSE_BROWSE_FAILURE","BID_ADDED",
    "ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED","COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED",
    "ITEM_KEY_ITEM_INFO_RECEIVED","COMMODITY_PRICE_UPDATED","COMMODITY_PRICE_UNAVAILABLE","COMMODITY_PURCHASE_FAILED",
    "COMMODITY_PURCHASE_SUCCEEDED","AUCTION_HOUSE_PURCHASE_COMPLETED","AUCTION_HOUSE_AUCTION_CREATED","AUCTION_HOUSE_POST_ERROR",
    "AUCTION_HOUSE_SHOW_ERROR","OWNED_AUCTIONS_UPDATED","AUCTION_CANCELED","BAG_UPDATE_DELAYED","PLAYER_MONEY",
    "AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED"}
local function done(s,text)
    s.wait=nil; s.selected=nil; s.bidding=nil; s:cancel(); s.notice:SetText(text)
end
local function event(v,key,arg,value)
    local s=v.auction
    if not s then return false end
    local w=s.wait
    if key=="COMMODITY_PRICE_UPDATED" then
        price(s,arg,value); display(s); return false
    elseif key=="COMMODITY_PRICE_UNAVAILABLE" or key=="COMMODITY_PURCHASE_FAILED" or key=="AUCTION_HOUSE_POST_ERROR"
        or key=="AUCTION_HOUSE_SHOW_ERROR" or key=="AUCTION_HOUSE_THROTTLED_MESSAGE_DROPPED" or key=="AUCTION_HOUSE_BROWSE_FAILURE" then
        endQuote(s)
        if s.warning then s.warning=nil; read("CancelSell") end
        done(s,"Request not confirmed. Refresh the listings before trying again.")
    elseif key=="AUCTION_HOUSE_BROWSE_RESULTS_UPDATED" or key=="AUCTION_HOUSE_BROWSE_RESULTS_ADDED" then
        if not s.browsing or s.listing or s.key~="browse" then return false end
        s.results=true; s.notice:SetText("Select an item to see live offers.")
    elseif key=="ITEM_SEARCH_RESULTS_UPDATED" or key=="ITEM_SEARCH_RESULTS_ADDED" then
        if not s.listing or s.listing.commodity or not same(s.listing.key,arg) then return false end
        s.results=true; s.notice:SetText("")
    elseif key=="COMMODITY_SEARCH_RESULTS_UPDATED" or key=="COMMODITY_SEARCH_RESULTS_ADDED" then
        if not s.listing or not s.listing.commodity or not H:Safe(arg) or s.listing.key.itemID~=arg then return false end
        s.results=true; s.notice:SetText("")
    elseif key=="OWNED_AUCTIONS_UPDATED" and s.key=="owned" then
        s.results=true; s.notice:SetText("")
    elseif w and w.kind=="bid" and key=="BID_ADDED" and H:Safe(arg) and w.id==arg then
        done(s,"Bid accepted. Refresh to see current offers."); if s.key=="browse" then s.results=false end
    elseif w and w.kind=="buy" and key=="AUCTION_HOUSE_PURCHASE_COMPLETED" and H:Safe(arg) and w.id==arg then
        done(s,"Purchase complete. Refresh to see current offers."); if s.key=="browse" then s.results=false end
    elseif w and w.kind=="commodity" and key=="COMMODITY_PURCHASE_SUCCEEDED" then
        done(s,"Purchase complete. Refresh to see current offers."); if s.key=="browse" then s.results=false end
    elseif w and w.kind=="cancel" and key=="AUCTION_CANCELED" and H:Safe(arg) and arg==w.id then
        done(s,"Auction cancelled.")
    elseif w and w.kind=="post" and key=="AUCTION_HOUSE_AUCTION_CREATED" then done(s,"Auction created.")
    elseif key=="PLAYER_MONEY" then display(s); return false
    elseif key=="BAG_UPDATE_DELAYED" then return s.key=="post"
    elseif key=="ITEM_KEY_ITEM_INFO_RECEIVED" then return s.key~="post" and s.results
    else return false end
end
P:Register("Auction",{owner="AuctionHouse",option="customWindow",title="Auction House",icon="AuctionHouse",
    available=function()
        local api=C_AuctionHouse
        return api and type(api.SendBrowseQuery)=="function" and type(api.SendSearchQuery)=="function"
            and type(api.GetBrowseResults)=="function" and type(api.GetItemKeyInfo)=="function"
            and type(api.GetNumOwnedAuctions)=="function" and type(api.PostItem)=="function"
            and type(api.PlaceBid)=="function" or false
    end,
    accept=function() return A.open end,
    events=events,pages=function() return pages end,event=event,custom=render,
    leave=function(v)
        local s=v.auction
        if s then reset(s); s.wait=nil; s.key=nil; s.browsing=nil; s.query:SetText("") end
    end})
