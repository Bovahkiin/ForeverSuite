local _,FS=...
local K,V,B,T=FS.modules.Bank,FS.modules.Vendor,FS.modules.Bags,FS.Tools
local stale="That slot changed or is locked. Choose it again."
local blocked="Open the bank and finish the current action first."
local cursorBusy="Put down the item on your cursor first."
local function failed(message)
    K.transferStatus=message
    if K.Render and not InCombatLockdown() and K.open and not K.guildOpen then K:Render() end
    return false
end
local function changed()
    K.transferStatus=nil
    if K.QueueBankRefresh then K:QueueBankRefresh(true) end
    return true
end
local function integer(n)
    return T:Number(n) and n==math.floor(n)
end
local function ready()
    return K.open and not K.guildOpen and not InCombatLockdown() and K.IsCustomOpen and K:IsCustomOpen()
        and not K.unavailable and not (K.tabDialog and K.tabDialog.action) and not (K.money and K.money.action)
        and FS:IsModuleEnabled("Bank") and not (MerchantFrame and MerchantFrame:IsShown())
        and B:Guard() and C_Container and type(C_Container.PickupContainerItem)=="function"
end
-- Treat unreadable contents, other cursor types and mismatched API results as busy.
local function cursor()
    local ok,kind,id,link=pcall(GetCursorInfo)
    if not ok or V:IsSecret(kind) or V:IsSecret(id) or V:IsSecret(link) then return "busy" end
    local known,hasItem=pcall(CursorHasItem)
    if not known or V:IsSecret(hasItem) then return "busy" end
    if kind==nil and not hasItem then return "empty" end
    if kind=="item" and hasItem and integer(id) and id>0 then return "item",id,link end
    return "busy"
end
local function slots(bag)
    local n=T:Call(C_Container.GetContainerNumSlots,bag)
    return integer(n) and n>=0 and n or 0
end
local function read(bag,slot)
    local ok,item,unknown=pcall(V.ReadItem,V,bag,slot,true)
    if not ok or unknown or V:IsSecret(item) then return end
    if not item then return {empty=true,bag=bag,slot=slot} end
    if V:IsSecret(item.locked) or item.locked or not integer(item.id) or item.id<1 or not integer(item.count) or item.count<1 then return end
    return item
end
local function current(row)
    if V:IsSecret(row) or type(row)~="table" or row.stock or V:IsSecret(row.locked) or row.locked or not integer(row.bag) or
        not integer(row.slot) or row.slot<1 or row.slot>slots(row.bag) then return end
    local item=read(row.bag,row.slot)
    if not item then return end
    if row.empty then return item.empty and item or nil end
    if item.empty or not integer(row.id) or not integer(row.count) or V:IsSecret(row.guid) or
        V:IsSecret(row.link) or V:IsSecret(row.bagLink) or row.id~=item.id or row.count~=item.count or
        (row.guid and row.guid~=item.guid) or (row.link and row.link~=item.link) or
        (row.bagLink and row.bagLink~=item.bagLink) then return end
    return item
end
local function activeBags()
    local ids,incomplete=K:BagIDs()
    if incomplete or not ids or #ids==0 then return end
    local limit=V:BagLimit()
    for _,id in ipairs(ids) do
        if not integer(id) or (id>=0 and id<=limit) then return end
    end
    if K.activeBag==nil then return ids end
    for _,id in ipairs(ids) do if id==K.activeBag then return {id} end end
end
local function includes(ids,id)
    if ids then for _,bag in ipairs(ids) do if id==bag then return true end end end
end
local function carried(bag) return integer(bag) and bag>=0 and bag<=V:BagLimit() end
local function accepts(bag,id)
    local free,family=T:Call(C_Container.GetContainerNumFreeSlots,bag)
    if not integer(free) or free<0 then return false end
    if family==0 or bag==0 or bag==(BANK_CONTAINER or -1) then return true end
    if not integer(family) or family<=0 then return false end
    local itemFamily=T:Call(C_Item and C_Item.GetItemFamily or _G.GetItemFamily,id)
    if not integer(itemFamily) or itemFamily<=0 then return false end
    local mask=T:Call(bit and bit.band,family,itemFamily)
    return T:Number(mask) and mask~=0
end
local function mergeFits(target,item)
    return target and target.id==item.id and target.link==item.link
        and (not item.bagLink or target.bagLink==item.bagLink)
        and integer(target.maxStack) and integer(item.maxStack)
        and target.count+item.count<=math.min(target.maxStack,item.maxStack)
end
-- Cache IDs for one Deposit Materials click, never across bank events. A
-- requested destination is reserved even if the server still reports it empty.
local function candidate(bag,slot,cache)
    if cache and cache[slot]~=nil then return cache[slot] end
    local ok,raw=pcall(C_Container.GetContainerItemInfo,bag,slot)
    local id=false
    if ok and not V:IsSecret(raw) then
        if not raw then id=0
        elseif integer(raw.itemID) and raw.itemID>0 then id=raw.itemID end
    end
    if cache then cache[slot]=id end
    return id
end
local function destination(item,bags,batch)
    local first
    local merge=integer(item.maxStack) and item.count<item.maxStack
    for _,bag in ipairs(bags) do
        local n=slots(bag)
        if n>0 and accepts(bag,item.id) then
            local cache
            if batch then
                cache=batch[bag] or {}
                batch[bag]=cache
            end
            for slot=1,n do
                -- Only resolve full item data for candidates of the same kind.
                local id=candidate(bag,slot,cache)
                if id==0 and not first then
                    first={bag=bag,slot=slot,empty=true}
                    if not merge then return first end
                elseif merge and id==item.id then
                    local target=read(bag,slot)
                    if mergeFits(target,item) then return target end
                end
            end
        end
    end
    return first
end
local function held(item)
    local kind,id,link=cursor()
    return kind=="item" and id==item.id and (not link or not item.bagLink or link==item.bagLink or link==item.link)
end
local function pickup(row)
    local ok,result=pcall(C_Container.PickupContainerItem,row.bag,row.slot)
    return ok and not V:IsSecret(result) and result~=false
end
-- If the client rejects placement, return only the same item to its now-empty
-- original slot. Never clear a foreign cursor or swap a replacement stack.
local function recover(source,fromBank)
    if held(source) and ready() and
       (not fromBank or includes(activeBags(),source.bag)) and
       current({bag=source.bag,slot=source.slot,empty=true}) then
        pickup(source)
    end
    return failed(cursor()=="empty" and "The stack could not be moved." or "Move cancelled. Check your cursor.")
end
function K:Transfer(row,fromBank,batch)
    if not ready() then return failed(blocked) end
    local session,selected,account=self.session,self.activeBag,self:Data().account
    if batch and (fromBank or account or session~=batch.session or selected~=batch.selected) then return failed(stale) end
    if cursor()~="empty" then return failed(cursorBusy) end
    local ids=activeBags()
    if not ids then return failed("Select an available bank tab.") end
    local item=current(row)
    if not item or item.empty or (fromBank and not includes(ids,item.bag)) or
        (not fromBank and not carried(item.bag)) then return failed(stale) end
    if not fromBank and self:Data().account then
        local check=C_Bank and C_Bank.IsItemAllowedInBankType
        if check and ItemLocation then
            local loc=T:Call(ItemLocation.CreateFromBagAndSlot,ItemLocation,item.bag,item.slot)
            if not loc or T:Call(check,self:BankType(),loc)~=true then
                return failed("This item cannot be deposited in the account bank.")
            end
        elseif item.bound then return failed("Cannot verify account bank access for this bound item.") end
    end
    local bags=ids
    if fromBank then
        bags={}
        for i=0,V:BagLimit() do bags[#bags+1]=i end
    end
    local target=destination(item,bags,batch)
    if not target then return failed("No compatible space for the whole stack.") end
    local bankID=fromBank and item.bag or target.bag
    if not ready() or session~=self.session or selected~=self.activeBag or account~=self:Data().account
        or not includes(activeBags(),bankID) or not current(item) or not current(target)
        or cursor()~="empty" then return failed(stale) end
    local ok=pickup(item)
    if not ok or not held(item) then return recover(item,fromBank) end
    if not ready() or session~=self.session or selected~=self.activeBag or account~=self:Data().account
        or not includes(activeBags(),bankID) or not accepts(target.bag,item.id)
        or not current(target) or not pickup(target) or cursor()~="empty" then
        return recover(item,fromBank)
    end
    if batch then batch[target.bag][target.slot]=false end
    return changed()
end
function K:Pickup(row,drop)
    if not ready() then return failed(blocked) end
    local item=current(row)
    if not item or not includes(activeBags(),item.bag) then return failed(stale) end
    local kind,id,link=cursor()
    if drop==nil then drop=kind=="item" end
    if drop then
        if kind~="item" or not accepts(item.bag,id) then return failed("Choose a compatible bank slot.") end
        if not item.empty and (item.id~=id or not link or link~=(item.bagLink or item.link)
            or not integer(item.maxStack) or item.count>=item.maxStack) then
            return failed("Choose an empty slot or a matching stack.")
        end
    elseif kind~="empty" or item.empty then return failed(kind~="empty" and cursorBusy or stale) end
    if not pickup(item) then return failed(stale) end
    local result,heldID=cursor()
    if drop and result~="empty" then return failed("Check the remaining stack on your cursor.") end
    if not drop and (result~="item" or heldID~=item.id) then return failed(stale) end
    return changed()
end
function K:SplitStack(row,button)
    if not ready() or cursor()~="empty" then return failed(blocked) end
    local item=current(row)
    if not item or item.empty or not includes(activeBags(),item.bag) then return failed(stale) end
    if item.count<2 then return failed("Choose a stack of at least two items.") end
    local unavailable="Stack splitting is unavailable in this client."
    local frame=_G.StackSplitFrame
    local open=frame and frame.OpenStackSplitFrame or _G.OpenStackSplitFrame
    if not button or not open or not C_Container.SplitContainerItem then return failed(unavailable) end
    -- A pooled bank cell can be rebound while the native quantity popup is open.
    local session,bound=self.session,button.row~=nil
    button.SplitStack=function(owner,amount)
        if owner~=button or (bound and not owner.row) or session~=self.session or not ready()
           or cursor()~="empty" or not integer(amount) or amount<1 or amount>=item.count
           or not includes(activeBags(),item.bag) or not current(item)
           or (owner.row and (owner.row.bag~=item.bag or owner.row.slot~=item.slot)) then
            return failed(stale)
        end
        local ok=pcall(C_Container.SplitContainerItem,item.bag,item.slot,amount)
        local kind,id=cursor()
        if not ok or kind~="item" or id~=item.id then return failed(stale) end
        return changed()
    end
    local ok
    if frame and frame.OpenStackSplitFrame then
        ok=pcall(open,frame,item.count,button,"BOTTOMLEFT","TOPLEFT")
    else ok=pcall(open,item.count,button,"BOTTOMLEFT","TOPLEFT") end
    if not ok then return failed(unavailable) end
    return true
end
