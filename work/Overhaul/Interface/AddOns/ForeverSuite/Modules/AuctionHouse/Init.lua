local _,FS=...
local T=FS.Tools
local observationLimit=20000
local A=T:Module("AuctionHouse","auctionHouse",FS.L.M_AUCTIONHOUSE_AUCTION_HOUSE,FS.L.M_AUCTIONHOUSE_SAVE_PRICES_FROM_LOADED_AUCTION_RESULTS,{record=true,prices={},shopping={},shoppingOnly=false,hideSatisfied=false,showDates=true,countBank=true,sort="Name"},{"AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED","AUCTION_ITEM_LIST_UPDATE","AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED","COMMODITY_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_UPDATED"})
A.options={{key="record",label=FS.L.M_AUCTIONHOUSE_RECORD_PRICES_FROM_LOADED_RESULTS},{key="shoppingOnly",label=FS.L.M_AUCTIONHOUSE_SHOPPING_LIST_ONLY},{key="hideSatisfied",label=FS.L.M_AUCTIONHOUSE_HIDE_COMPLETED_SHOPPING_GOALS},{key="showDates",label=FS.L.M_AUCTIONHOUSE_SHOW_PRICE_OBSERVATION_DATE},{key="countBank",label=FS.L.M_AUCTIONHOUSE_INCLUDE_BANK_STOCK_IN_SHOPPING_GOALS},{key="sort",label=FS.L.M_AUCTIONHOUSE_SORT_OVERVIEW,values={"Name","Lowest price","Newest"}}}
function A:Scope() return (T:Call(GetRealmName) or "Realm")..":"..(T:Call(UnitFactionGroup,"player") or "Faction") end
function A:PriceStore()
    if not FS.Hub:Writable() then return nil end
    if type(ForeverSuiteHub)=="table" and type(ForeverSuiteHub.schemaVersion)=="number"
        and ForeverSuiteHub.schemaVersion>FS.Hub.schemaVersion then return nil end
    local hub=FS.Hub:Data()
    if type(hub.auctionPrices)~="table" then hub.auctionPrices={} end
    return hub.auctionPrices
end
function A:ScanTimeStore()
    if not FS.Hub:Writable() then return nil end
    if type(ForeverSuiteHub)=="table" and type(ForeverSuiteHub.schemaVersion)=="number"
        and ForeverSuiteHub.schemaVersion>FS.Hub.schemaVersion then return nil end
    local hub=FS.Hub:Data()
    if type(hub.auctionScanTimes)~="table" then hub.auctionScanTimes={} end
    return hub.auctionScanTimes
end
function A:Prices()
    local all=self:PriceStore(); if not all then return {} end
    local scope=self:Scope()
    if type(all[scope])~="table" then all[scope]={} end
    return all[scope]
end
function A:ScanTime(scope)
    local all=self:ScanTimeStore(); if not all then return 0 end
    local value=all[scope or self:Scope()]
    return T:Number(value) and value>=0 and value or 0
end
local function itemID(id)
    return T:Number(id) and id>0 and id<=100000000 and id%1==0
end
local function packEntry(row)
    if T:Number(row) and row~=0 then return row,nil end
    if type(row)=="table" and T:Number(row.price) and row.price>0
        and (row.kind=="per item" or row.kind=="lowest listing") then
        local stamp=T:Number(row.time) and row.time>=0 and row.time or 0
        return row.kind=="lowest listing" and -row.price or row.price,stamp
    end
end
local function prune(prices,incoming,times)
    local count=0
    for _ in pairs(prices) do count=count+1 end
    if count<=observationLimit then return end
    local keys={}
    for id,value in pairs(prices) do
        local fresh=incoming and incoming[id]~=nil and 1 or 0
        local stamp=(times and times[id]) or (type(value)=="table" and tonumber(value.time)) or 0
        keys[#keys+1]={id=id,fresh=fresh,time=stamp}
    end
    table.sort(keys,function(a,b)
        if a.fresh~=b.fresh then return a.fresh>b.fresh end
        if a.time~=b.time then return a.time>b.time end
        return a.id>b.id
    end)
    for i=observationLimit+1,#keys do prices[keys[i].id]=nil end
end
function A:Normalize()
    local db=self:Data()
    local all=self:PriceStore()
    local scanTimes=self:ScanTimeStore()
    if not all or not scanTimes then return end
    for scope,prices in pairs(type(db.prices)=="table" and db.prices or {}) do
        if type(scope)=="string" and type(prices)=="table" then
            if type(all[scope])~="table" then all[scope]={} end
            local currentStamp=T:Number(scanTimes[scope]) and scanTimes[scope]>=0 and scanTimes[scope] or 0
            -- Every incoming item competes with the pre-import snapshot.
            -- A newer sibling must not suppress a different item's update.
            local latest=currentStamp
            for id,row in pairs(prices) do
                if itemID(id) then
                    local packed,stamp=packEntry(row)
                    if packed then
                        local existing=all[scope][id]
                        if existing==nil or (stamp and stamp>currentStamp) then
                            all[scope][id]=packed
                            if stamp and stamp>latest then latest=stamp end
                        end
                    end
                end
            end
            if latest>0 then scanTimes[scope]=latest end
        end
    end
    db.prices={}
    for scope,prices in pairs(all) do
        if type(scope)~="string" or type(prices)~="table" then
            all[scope]=nil; scanTimes[scope]=nil
        else
            local latest=T:Number(scanTimes[scope]) and scanTimes[scope]>=0 and scanTimes[scope] or 0
            local rowTimes
            for id,row in pairs(prices) do
                if not itemID(id) then
                    prices[id]=nil
                else
                    local packed,stamp=packEntry(row)
                    if not packed then
                        prices[id]=nil
                    else
                        prices[id]=packed
                        if stamp then
                            rowTimes=rowTimes or {}; rowTimes[id]=stamp
                            if stamp>latest then latest=stamp end
                        end
                    end
                end
            end
            if latest>0 then scanTimes[scope]=latest end
            prune(prices,nil,rowTimes)
        end
    end
    for id,count in pairs(db.shopping) do
        if not itemID(id) or not T:Number(count) or count<1 or count>100000 or count%1~=0 then db.shopping[id]=nil end
    end
end
-- Compact storage: one signed number per item (>0 = per item, <0 = lowest listing),
-- plus one scan timestamp per scope in ForeverSuiteHub.auctionScanTimes.
function A.PackPrice(price,kind)
    if not T:Number(price) or price<=0 then return nil end
    return kind=="lowest listing" and -price or price
end
local function remember(scan,id,price,kind)
    if not itemID(id) or not T:Number(price) or price<=0 then return end
    local existing=scan[id]
    local currentPrice=existing and math.abs(existing) or nil
    if not currentPrice or price<currentPrice then
        scan[id]=kind=="lowest listing" and -price or price
    end
end
-- Price rows are read through these helpers (compact number, or legacy { price, kind, time }).
function A.PriceOf(row)
    if type(row)=="number" then return row~=0 and math.abs(row) or nil end
    return type(row)=="table" and row.price or nil
end
function A.KindOf(row)
    if type(row)=="number" then return row>0 and "per item" or (row<0 and "lowest listing" or nil) end
    return type(row)=="table" and row.kind or nil
end
function A.TimeOf(row,scopeTime)
    if type(row)=="table" and T:Number(row.time) and row.time>=0 then return row.time end
    if T:Number(scopeTime) and scopeTime>=0 then return scopeTime end
    return A:ScanTime()
end
function A:StoreScan(scan,stamp)
    if not FS.Hub:Writable() or FS.databaseReadOnly or not next(scan) then return end
    local prices=self:Prices()
    local scanTimes=self:ScanTimeStore()
    local scope=self:Scope()
    local latest=T:Number(stamp) and stamp>=0 and stamp or 0
    local stored={}
    for id,row in pairs(scan) do
        if itemID(id) then
            local packed,rowStamp=packEntry(row)
            if packed then
                prices[id]=packed; stored[id]=true
                if rowStamp and rowStamp>latest then latest=rowStamp end
            end
        end
    end
    if latest==0 then latest=time and time() or 0 end
    if scanTimes and latest>0 then
        local previous=T:Number(scanTimes[scope]) and scanTimes[scope] or 0
        if latest>=previous then scanTimes[scope]=latest end
    end
    prune(prices,stored)
end
function A:Scan()
    if not self.open or not self:Data().record then return end
    local scan,API,stamp={},C_AuctionHouse,time and time() or 0
    if API and API.GetBrowseResults then
        for _,row in ipairs(T:Call(API.GetBrowseResults) or {}) do
            if type(row)=="table" and type(row.itemKey)=="table" then remember(scan,row.itemKey.itemID,row.minPrice,"lowest listing") end
        end
    elseif GetNumAuctionItems then
        for i=1,(T:Call(GetNumAuctionItems,"list") or 0) do
            local _,_,count,_,_,_,_,_,_,buyout=T:Call(GetAuctionItemInfo,"list",i)
            local link=T:Call(GetAuctionItemLink,"list",i); local id=FS.modules.Vendor:ItemID(link)
            if T:Number(count) and count>0 and T:Number(buyout) then remember(scan,id,buyout/count,"per item") end
        end
    end
    self:StoreScan(scan,stamp)
    self.status=FS.L.M_AUCTIONHOUSE_SAVED_PRICES_FROM_THE_LOADED_PAGE
end
function A:Event(event,key)
    if event=="AUCTION_HOUSE_SHOW" then self.open=true
    elseif event=="AUCTION_HOUSE_CLOSED" then self.open=false
    elseif not self.open or not self:Data().record then return
    elseif event=="COMMODITY_SEARCH_RESULTS_UPDATED" and C_AuctionHouse then
        local scan,stamp={},time and time() or 0
        for i=1,(T:Call(C_AuctionHouse.GetNumCommoditySearchResults,key) or 0) do
            local row=T:Call(C_AuctionHouse.GetCommoditySearchResultInfo,key,i)
            if type(row)=="table" then remember(scan,key,row.unitPrice,"per item") end
        end
        self:StoreScan(scan,stamp)
    elseif event=="ITEM_SEARCH_RESULTS_UPDATED" and C_AuctionHouse and type(key)=="table" then
        local scan,stamp={},time and time() or 0
        for i=1,(T:Call(C_AuctionHouse.GetNumItemSearchResults,key) or 0) do
            local row=T:Call(C_AuctionHouse.GetItemSearchResultInfo,key,i)
            if type(row)=="table" and T:Number(row.quantity) and row.quantity>0 and T:Number(row.buyoutAmount) then
                remember(scan,key.itemID,row.buyoutAmount/row.quantity,"per item")
            end
        end
        self:StoreScan(scan,stamp)
    else self:Scan() end
end
local function observedPrice(observation,showDate,scanTime)
    if not observation then return FS.L.M_AUCTIONHOUSE_NO_OBSERVED_PRICE end
    local stamp=""
    local observedAt=A.TimeOf(observation,scanTime)
    if showDate and observedAt and observedAt>0 then
        local formatted=T:Call(date,"%d %b %H:%M",observedAt)
        if formatted then stamp=" ("..formatted..")" end
    end
    return FS.L.M_AUCTIONHOUSE_OBSERVED..FS.modules.Vendor:Money(A.PriceOf(observation)).." "..A.KindOf(observation)..stamp
end
function A:ShoppingQuantity(id,target)
    local bank=self:Data().countBank
    local held=T:Call(C_Item and C_Item.GetItemCount,id,bank) or T:Call(GetItemCount,id,bank)
    if T:Number(held) and held>=0 then return held,math.max(0,target-held) end
end
function A:Build()
    self.rows={}; local prices=self:Prices(); local scanTime=self:ScanTime(); local included={}; local db=self:Data()
    local itemInfo=C_Item and C_Item.GetItemInfo or GetItemInfo
    for id,count in pairs(db.shopping) do
        local price=prices[id]; local name,link=T:Call(itemInfo,id); included[id]=true
        local held,missing=self:ShoppingQuantity(id,count)
        local known=held~=nil
        if not db.hideSatisfied or not known or count>held then
            local quantity=known and (FS.L.M_AUCTIONHOUSE_HAVE..held.."/"..count..FS.L.M_AUCTIONHOUSE_NEED..missing) or (FS.L.M_AUCTIONHOUSE_STOCK_UNKNOWN_GOAL..count)
            self.rows[#self.rows+1]={id=id,link=link,price=price and A.PriceOf(price) or math.huge,time=price and A.TimeOf(price,scanTime) or 0,
                text=FS.L.M_AUCTIONHOUSE_SHOPPING..(name or FS.L.M_AUCTIONHOUSE_ITEM..id).." | "..quantity.." | "..observedPrice(price,db.showDates,scanTime)}
        end
    end
    for id,price in pairs(prices) do
        if not db.shoppingOnly and not self.contextShoppingOnly and not included[id] then
            local name,link=T:Call(itemInfo,id)
            self.rows[#self.rows+1]={id=id,link=link,price=A.PriceOf(price),time=A.TimeOf(price,scanTime),
                text=(name or FS.L.M_AUCTIONHOUSE_ITEM..id).." | "..observedPrice(price,db.showDates,scanTime)}
        end
    end
    table.sort(self.rows,function(a,b)
        if db.sort=="Lowest price" and a.price~=b.price then return a.price<b.price end
        if db.sort=="Newest" and a.time~=b.time then return a.time>b.time end
        return a.text<b.text
    end)
    self.status=FS.L.M_AUCTIONHOUSE_PRICES_ARE_PAST_OBSERVATIONS_FOR..self:Scope()..FS.L.M_AUCTIONHOUSE_ENTER_ITEMID_QUANTITY_TO_ADD_A
end
function A:FindItem()
    local function unavailable(message)
        self.status=message
        return false
    end
    if InCombatLockdown() then return unavailable(FS.L.M_AUCTIONHOUSE_LEAVE_COMBAT_BEFORE_SEARCHING_THE_AUCTION) end
    local selected=self.selected
    if not selected or not T:Number(selected.id) then return unavailable(FS.L.M_AUCTIONHOUSE_SELECT_AN_ITEM_FIRST) end
    local frame=AuctionHouseFrame
    if not self.open then return unavailable(FS.L.M_AUCTIONHOUSE_SPEAK_TO_AN_AUCTIONEER_AND_OPEN) end
    if not frame or (frame.IsForbidden and frame:IsForbidden()) or not frame:IsShown() then
        return unavailable(FS.L.M_AUCTIONHOUSE_THE_GAME_S_AUCTION_SEARCH_IS)
    end
    local search=frame.SearchBar
    if not search or type(search.SetSearchText)~="function" or type(search.StartSearch)~="function" then
        return unavailable(FS.L.M_AUCTIONHOUSE_THIS_AUCTION_WINDOW_DOES_NOT_EXPOSE)
    end
    if not search:IsVisible() then return unavailable(FS.L.M_AUCTIONHOUSE_OPEN_THE_BUY_TAB_BEFORE_USING) end
    local ready=C_AuctionHouse and C_AuctionHouse.IsThrottledMessageSystemReady
    if ready and T:Call(ready)~=true then return unavailable(FS.L.M_AUCTIONHOUSE_AUCTION_HOUSE_IS_BUSY_TRY_AGAIN) end
    local name=T:Text(T:Call(C_Item and C_Item.GetItemInfo or GetItemInfo,selected.id))
    if name=="" then return unavailable(FS.L.M_AUCTIONHOUSE_ITEM_NAME_IS_STILL_LOADING_TRY) end
    local ok=pcall(function()
        search:SetSearchText(name)
        search:StartSearch()
    end)
    if not ok then return unavailable(FS.L.M_AUCTIONHOUSE_SEARCH_COULD_NOT_START_USE_THE..name..".") end
    if self.window then self.window:Hide() end
    return true
end
A.actions={
    {label=FS.L.M_AUCTIONHOUSE_ADD,run=function(self,text) local id,count=text:match("^(%d+)%s*(%d*)$"); id,count=tonumber(id),tonumber(count) or 1; if itemID(id) and count>0 and count<=100000 then self:Data().shopping[id]=count end end},
    {label=FS.L.M_AUCTIONHOUSE_REMOVE,run=function(self) if self.selected then self:Data().shopping[self.selected.id]=nil end end},
    {label=FS.L.M_AUCTIONHOUSE_SCAN_ALL,run=function(self) self:StartFullScan() end},
    {label=FS.L.M_AUCTIONHOUSE_FIND_ITEM,run=function(self) self:FindItem() end},
}
