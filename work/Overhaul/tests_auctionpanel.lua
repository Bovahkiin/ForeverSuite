local P,A=FS.GamePanels,FS.modules.AuctionHouse
local v=P.views.Auction
local function fire(event,...)
    assert(v.events.events[event],event)
    v.events.scripts.OnEvent(v.events,event,...); Drain()
end
local function route(event)
    A:Event(event)
    P.serviceEvents.scripts.OnEvent(P.serviceEvents,event)
    Drain()
end
MerchantFrame:Hide()
AuctionHouseFrame=CreateFrame("Frame",nil,UIParent); AuctionHouseFrame:Hide()
local copper={itemID=12}; local helm={itemID=13,itemLevel=70,itemSuffix=31}
local query,specific,throttled,quote,buy,posted,cancelled
local release,bids,confirmed,owned,postRequests=0,0,0,0,0
local deposit,fee,remaining,warning=500,100,10,false
local function itemInfo(key)
    return {itemName=key.itemID==12 and "Copper ore" or "Helm",isCommodity=key.itemID==12,iconFileID=134400}
end
local offer={itemKey=helm,itemLink="item:13",quantity=1,buyoutAmount=18000,minBid=10000,auctionID=80,containsOwnerItem=false,containsAccountItem=false}
local lastBid
local mine={itemKey=helm,itemLink="item:13",quantity=1,status=0,buyoutAmount=13000,auctionID=7}
local api={
    IsThrottledMessageSystemReady=function() return not throttled end,
    GetItemKeyInfo=itemInfo,
    SendBrowseQuery=function(q) query=q end,
    GetBrowseResults=function() return {{itemKey=copper,totalQuantity=15,minPrice=200},{itemKey=helm,totalQuantity=1,minPrice=18000}} end,
    SendSearchQuery=function(key) specific=key end,
    GetNumItemSearchResults=function() return 1 end,
    GetItemSearchResultInfo=function() return offer end,
    GetNumCommoditySearchResults=function() return 2 end,
    GetCommoditySearchResultInfo=function(id,i) return {quantity=5,itemID=id,unitPrice=100*i,containsOwnerItem=false,containsAccountItem=false} end,
    StartCommoditiesPurchase=function(id,n) quote={id,n} end,
    CancelCommoditiesPurchase=function() release=release+1 end,
    GetQuoteDurationRemaining=function() return remaining end,
    ConfirmCommoditiesPurchase=function(id,n) buy={id,n}; confirmed=confirmed+1 end,
    PlaceBid=function(id,price) assert(id==80); lastBid=price; bids=bids+1 end,
    QueryOwnedAuctions=function() owned=owned+1 end,
    GetNumOwnedAuctions=function() return 1 end,
    GetOwnedAuctionInfo=function() return mine end,
    CanCancelAuction=function(id) return id==7 end,
    GetCancelCost=function() return fee end,
    CancelAuction=function(id) cancelled=id end,
    IsSellItemValid=function(loc) return loc.bag==0 end,
    GetItemCommodityStatus=function(loc) return loc.slot==1 and 2 or 1 end,
    CalculateCommodityDeposit=function(id) if id==12 then return deposit end end,
    CalculateItemDeposit=function() return deposit end,
    SupportsCopperValues=function() return false end,
    PostItem=function(loc,hours,n,bid,price)
        assert(loc.slot==2 and hours==1 and n==1 and bid==nil)
        posted=price; postRequests=postRequests+1; return false
    end,
    PostCommodity=function(loc,hours,n,price)
        assert(loc.slot==1 and hours==2 and n==3 and price==12000)
        postRequests=postRequests+1; return warning
    end,
    ConfirmPostCommodity=function(loc,hours,n,price)
        assert(loc.slot==1 and hours==2 and n==3); posted=price
    end,
}
C_AuctionHouse=api
AuctionHouseFrame:Show(); route("AUCTION_HOUSE_SHOW")
assert(v:IsShown() and P.active==v and AuctionHouseFrame:GetAlpha()==0)
local s=v.auction
assert(s and s.key=="browse" and not query and not specific and not s.pending)
s.query:SetText("Copper")
throttled=true; s.submit:Click(); assert(not query)
throttled=false; s.submit:Click(); assert(query.searchString=="Copper")
fire("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED")
assert(#s.data==2 and s.buttons[1].title:GetText()=="Copper ore")
s.buttons[1]:Click(); assert(specific.itemID==12)
fire("COMMODITY_SEARCH_RESULTS_UPDATED",32); assert(#s.data==0)
fire("COMMODITY_SEARCH_RESULTS_UPDATED",12); assert(#s.data==2)
local function units(n)
    s.quantity:SetText(n); s.quantity.scripts.OnTextChanged(s.quantity)
end
s.buttons[2]:Click(); units("6"); s.action:Click(); assert(quote[1]==12 and quote[2]==6 and not buy)
fire("COMMODITY_PRICE_UPDATED",250,1300); assert(not buy and not s.pending and release==1)
s.action:Click(); fire("COMMODITY_PRICE_UPDATED",200,1100); assert(s.pending and not buy)
remaining=0; s.confirm:Click(); assert(not buy and release==2)
remaining=5; s.action:Click(); fire("COMMODITY_PRICE_UPDATED",200,1100)
s.dismiss:Click(); assert(not s.pending and not buy and release==3)
s.action:Click(); fire("COMMODITY_PRICE_UPDATED",200,1100); fire("COMMODITY_PRICE_UPDATED",200,1160)
assert(not s.pending and not buy and release==4)
s.action:Click(); fire("COMMODITY_PRICE_UPDATED",200,1100)
s.confirm:Click(); s.confirm:Click(); assert(confirmed==1 and buy[1]==12 and buy[2]==6)
fire("COMMODITY_PURCHASE_SUCCEEDED"); assert(not s.wait and #s.data==0)
s.back:Click(); s.buttons[2]:Click(); assert(specific.itemSuffix==31)
fire("ITEM_SEARCH_RESULTS_UPDATED",{itemID=13,itemLevel=70,itemSuffix=30}); assert(#s.data==0)
fire("ITEM_SEARCH_RESULTS_UPDATED",helm)
s.buttons[1]:Click(); s.action:Click(); assert(s.pending)
offer.buyoutAmount=22000; s.confirm:Click(); assert(bids==0)
offer.buyoutAmount=18000; s.action:Click(); offer.containsOwnerItem=true; s.confirm:Click(); assert(bids==0)
offer.containsOwnerItem=false; s.action:Click(); s.confirm:Click(); assert(bids==1)
assert(lastBid==18000)
fire("AUCTION_HOUSE_PURCHASE_COMPLETED",99); assert(s.wait)
fire("AUCTION_HOUSE_PURCHASE_COMPLETED",80); assert(not s.wait)
local function bidPrice(g,silver)
    s.coins[1]:SetText(g); s.coins[2]:SetText(silver)
    s.coins[2].scripts.OnTextChanged(s.coins[2])
end
s.refresh:Click(); fire("ITEM_SEARCH_RESULTS_UPDATED",helm)
s.buttons[1]:Click(); s.bid:Click(); assert(s.bidding)
bidPrice("0","99"); assert(not s.action:IsEnabled())
bidPrice("1","80"); assert(not s.action:IsEnabled())
bidPrice("2","0"); assert(not s.action:IsEnabled())
bidPrice("1","20"); s.action:Click(); assert(s.pending)
s.dismiss:Click(); assert(bids==1 and not s.pending)
s.action:Click(); offer.minBid=13000; s.confirm:Click(); Drain(); assert(bids==1 and not s.selected)
s.buttons[1]:Click(); s.bid:Click(); s.action:Click(); offer.buyoutAmount=13000
s.confirm:Click(); Drain(); assert(bids==1)
offer.buyoutAmount=18000; fire("ITEM_SEARCH_RESULTS_UPDATED",helm)
s.buttons[1]:Click(); s.bid:Click(); s.action:Click(); s.confirm:Click()
assert(bids==2 and lastBid==13000 and s.wait)
fire("BID_ADDED",70); assert(s.wait)
fire("BID_ADDED",80); assert(not s.wait)
offer.buyoutAmount=nil; offer.minBid=16000; offer.bidder="me"; UnitGUID=function() return "me" end
s.refresh:Click(); fire("ITEM_SEARCH_RESULTS_UPDATED",helm); s.buttons[1]:Click()
assert(not s.bid:IsShown() and not s.action:IsEnabled())
offer.bidder="other"; fire("ITEM_SEARCH_RESULTS_UPDATED",helm); s.buttons[1]:Click()
s.bid:Click(); bidPrice("2","15"); s.action:Click(); s.confirm:Click()
assert(bids==3 and lastBid==21500); fire("BID_ADDED",80)
TEST.data[12]={price=2,quality=1}; TEST.data[13]={price=20,quality=2}
AddItem(1,12,5); AddItem(2,13,1)
v:Select("post"); assert(#s.data==2)
local function price(g,silver)
    s.coins[1]:SetText(g); s.coins[2]:SetText(silver)
    s.coins[2].scripts.OnTextChanged(s.coins[2])
end
s.buttons[1]:Click(); units("3"); price("1","20"); s.durationButton:Click()
s.action:Click(); assert(s.pending)
deposit=600; s.confirm:Click(); assert(not posted and postRequests==0)
s.action:Click(); warning=true; s.confirm:Click(); assert(not posted and s.pending and postRequests==1)
s.confirm:Click(); assert(posted==12000 and s.wait); fire("AUCTION_HOUSE_AUCTION_CREATED",77)
s.buttons[2]:Click(); price("2","0"); s.durationButton:Click(); s.durationButton:Click()
s.action:Click(); TEST.bags[0][2].guid="new"; s.confirm:Click(); assert(postRequests==1)
fire("BAG_UPDATE_DELAYED"); assert(not s.selected)
s.buttons[2]:Click(); price("3","0"); s.action:Click(); s.confirm:Click()
assert(posted==30000 and postRequests==2 and s.wait and not s.pending)
fire("AUCTION_HOUSE_AUCTION_CREATED",78)
v:Select("owned"); assert(owned==1); fire("OWNED_AUCTIONS_UPDATED")
s.buttons[1]:Click(); s.action:Click(); fee=300; s.confirm:Click(); assert(not cancelled)
s.action:Click(); mine.status=1; s.confirm:Click(); assert(not cancelled)
mine.status=0; s.action:Click(); s.confirm:Click(); assert(cancelled==7)
fire("AUCTION_CANCELED",7); assert(not s.wait)
local before=#TEST.frames
for i=1,3 do v:Select("browse"); v:Select("post"); v:Select("owned") end
assert(before==#TEST.frames)
fire("OWNED_AUCTIONS_UPDATED"); s.buttons[1]:Click(); s.action:Click(); assert(s.pending)
cancelled=nil; route("AUCTION_HOUSE_CLOSED"); s.confirm:Click()
assert(not cancelled and not v:IsShown() and not s.pending and not s.data and not s.selected)
print("PASS: live auction search, throttling, item variants, quotes, buyout, listing, revalidation, deposits and cancellation")

-- A newer entry may arrive before another entry in the same migration.
local scope=A:Scope()
local stored=A:Prices()
FS.Hub:Data().auctionScanTimes[scope]=100
local incoming={}
A:Data().prices={[scope]=incoming}
for i=1,10 do
    stored[i]=1
    incoming[i]={price=100+i,kind="per item",time=130-i}
end
incoming[9].time=100; incoming[10].time=50
A:Normalize()
for i=1,8 do assert(stored[i]==100+i) end
assert(stored[9]==1 and stored[10]==1 and A:ScanTime(scope)==129)
assert(not next(A:Data().prices))
print("PASS: independent price imports preserve every newer observation and ignore older or equal timestamps")
