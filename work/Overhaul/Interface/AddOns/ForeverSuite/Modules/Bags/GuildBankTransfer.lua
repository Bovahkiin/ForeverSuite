local _,FS=...
local G,V,B,T=FS.GuildBank,FS.modules.Vendor,FS.modules.Bags,FS.Tools
local stale="That slot changed or is locked. Choose it again."
local busy="Put down the item on your cursor first."
local unavailable="Finish the current action and open an accessible guild bank tab."
local function failed(message)
    G:Message(message)
    return false
end
local function changed()
    -- The server confirms guild moves via lock, slot and bag events. Never
    -- replay a move just because the slot still has its previous contents.
    G.message=nil
    G:QueueRefresh(true)
    return true
end
local function positive(n)
    return T:Number(n) and n>0 and n==math.floor(n)
end
local function allowed(tab,withdraw)
    if not positive(tab) or tab~=G.tab or (G.mode and G.mode~="items") or not G:Ready()
       or (G.tabDialog and G.tabDialog.action) or (G.money and G.money.action)
       or (MerchantFrame and MerchantFrame:IsShown())
       or not B:Guard() or (_G.GetCurrentGuildBankTab and T:Call(_G.GetCurrentGuildBankTab)~=tab) then
        return failed(unavailable)
    end
    local p=G:Permissions(tab)
    if not p or not p.view then return failed(unavailable) end
    if withdraw then
        if not p.withdraw or not T:Number(p.remaining) or (p.remaining~=-1 and not positive(p.remaining)) then
            return failed("No withdrawals available for this tab.")
        end
    elseif not p.deposit then return failed("Deposits are not allowed on this tab.") end
    return true
end
local function cursor()
    local ok,kind,id,link=pcall(GetCursorInfo)
    local known,holding=pcall(CursorHasItem)
    if not ok or not known or V:IsSecret(kind) or V:IsSecret(id) or V:IsSecret(link) or V:IsSecret(holding) then return "busy" end
    if kind==nil and not holding then return "empty" end
    if kind=="item" and holding and positive(id) then return "item",id,link end
    return "busy"
end
local function invoke(fn,...)
    local ok,result=pcall(fn,...)
    return ok and not V:IsSecret(result) and result~=false
end
local function valid(row)
    if V:IsSecret(row) or type(row)~="table" or row.stock or not positive(row.slot)
       or V:IsSecret(row.locked) or row.locked or V:IsSecret(row.empty) then return false end
    return row.empty or (positive(row.id) and positive(row.count) and not V:IsSecret(row.link))
end
local function matches(row,item)
    if not valid(item) then return false end
    if row.empty then return item.empty end
    return not item.empty and item.id==row.id and item.count==row.count and item.link==row.link
end
local function current(row)
    if not valid(row) or not positive(row.tab) or row.tab~=G.tab or row.slot>98 then return end
    local item=G:ReadSlot(row.tab,row.slot)
    if matches(row,item) then return item end
end
local function carried(row)
    if not valid(row) or row.empty or not T:Number(row.bag) or row.bag<0 or row.bag>V:BagLimit()
       or row.bag~=math.floor(row.bag) or V:IsSecret(row.guid) or V:IsSecret(row.bagLink) then return end
    local n=T:Call(C_Container.GetContainerNumSlots,row.bag)
    if not positive(n) or row.slot>n then return end
    local ok,item,unknown=pcall(V.ReadItem,V,row.bag,row.slot,true)
    if not ok or unknown or not matches(row,item) or (row.guid and row.guid~=item.guid)
       or (row.bagLink and row.bagLink~=item.bagLink) then return end
    if item.bound==nil and C_Item.IsBound and ItemLocation then
        local location=T:Call(ItemLocation.CreateFromBagAndSlot,ItemLocation,row.bag,row.slot)
        if not location then return end
        item.bound=T:Call(C_Item.IsBound,location)
        if V:IsSecret(item.bound) or item.bound==nil then return end
    end
    return item
end
local function destination(tab,item,batch)
    local first
    local merge=positive(item.maxStack) and item.count<item.maxStack and item.link
    for slot=1,98 do
        -- Share one scan for a single Deposit Materials click. A slot that
        -- already received a request stays reserved until the click ends.
        local target=batch and batch[slot]
        if target==nil then
            target=G:ReadSlot(tab,slot)
            if batch then batch[slot]=target or false end
        end
        if valid(target) then
            if target.empty then
                if not merge then return target end
                first=first or target
            elseif merge and target.id==item.id and (target.link==item.link or (item.bagLink and target.link==item.bagLink))
                and target.count+item.count<=item.maxStack then return target end
        end
    end
    return first
end
local function holding(item)
    local kind,id,link=cursor()
    return kind=="item" and id==item.id and (not link or link==item.link or link==item.bagLink)
end
local function cancel(item)
    -- Undo a failed bag pickup only when the original slot is verifiably
    -- empty. Do not clear the cursor or swap out a replacement item.
    if holding(item) and B:Guard() then
        local ok,raw=pcall(C_Container.GetContainerItemInfo,item.bag,item.slot)
        if ok and not V:IsSecret(raw) and raw==nil then invoke(C_Container.PickupContainerItem,item.bag,item.slot) end
    end
    return failed(cursor()=="empty" and "Deposit cancelled." or "Deposit cancelled. Check your cursor.")
end
function G:Transfer(row,fromBank,batch)
    local tab,session=self.tab,self.session
    if not allowed(tab,fromBank) then return false end
    if cursor()~="empty" then return failed(busy) end
    if fromBank then
        local item=current(row)
        if not item or item.empty or not invoke(_G.AutoStoreGuildBankItem,tab,item.slot) then return failed(stale) end
        return changed()
    end
    -- Use explicit pickup and placement. A contextual item-use action could
    -- equip or consume the item if bank access ended during the click.
    local item=carried(row)
    if not item or item.pending then return failed(stale) end
    if item.bound or item.quest then return failed("Bound and quest items cannot be deposited.") end
    if batch then
        if batch.tab and (batch.tab~=tab or batch.session~=session) then return failed(stale) end
        batch.tab,batch.session=tab,session
    end
    local target=destination(tab,item,batch)
    if not target then return failed("No space for the whole stack in this tab.") end
    if not allowed(tab,false) then return false end
    local live=carried(item)
    if self.session~=session or not _G.PickupGuildBankItem or not live or live.bound or live.quest or live.pending
       or (batch and not current(target)) or cursor()~="empty" then return failed(stale) end
    if not invoke(C_Container.PickupContainerItem,item.bag,item.slot) or not holding(item)
       or self.session~=session or not allowed(tab,false) or not current(target)
       or not invoke(_G.PickupGuildBankItem,tab,target.slot) then
        return cancel(item)
    end
    if cursor()~="empty" then return failed("Check your cursor before the next deposit.") end
    if batch then batch[target.slot]=false end
    return changed()
end
function G:Pickup(row,drop)
    local kind,id,link=cursor()
    if drop==nil then drop=kind=="item" end
    if not allowed(self.tab,not drop) then return false end
    local item=current(row)
    if not item then return failed(stale) end
    if drop then
        if kind~="item" then return failed("Drag an item to this slot.") end
        if not item.empty then
            local limit=select(8,T:Call(C_Item.GetItemInfo,item.link or item.id))
            if item.id~=id or not link or item.link~=link or not positive(limit) or item.count>=limit then
                return failed("Choose an empty slot or a matching stack.")
            end
        end
    elseif kind~="empty" then return failed(busy)
    elseif item.empty then return false end
    if not invoke(_G.PickupGuildBankItem,item.tab,item.slot) then return failed(stale) end
    return changed()
end
function G:SplitStack(row,button)
    if not allowed(self.tab,true) then return false end
    if cursor()~="empty" then return failed(busy) end
    local item=current(row)
    if not item or item.empty then return failed(stale) end
    if item.count<2 then return failed("Choose a stack of at least two items.") end
    local frame=_G.StackSplitFrame
    local open=frame and frame.OpenStackSplitFrame or _G.OpenStackSplitFrame
    local unsupported="Stack splitting is unavailable in this client."
    if not button or not open or not _G.SplitGuildBankItem then return failed(unsupported) end
    -- A pooled grid cell may represent a different slot when the dialog closes.
    local session,bound=self.session,button.row~=nil
    button.SplitStack=function(owner,amount)
        if not allowed(item.tab,true) then return false end
        if self.session~=session or owner~=button or (bound and not owner.row)
           or (owner.row and (owner.row.tab~=item.tab or owner.row.slot~=item.slot))
           or not positive(amount) or amount>=item.count or cursor()~="empty" or not current(item)
           or not invoke(_G.SplitGuildBankItem,item.tab,item.slot,amount) then return failed(stale) end
        return changed()
    end
    local ok
    if frame and frame.OpenStackSplitFrame then
        ok=invoke(open,frame,item.count,button,"BOTTOMLEFT","TOPLEFT")
    else ok=invoke(open,item.count,button,"BOTTOMLEFT","TOPLEFT") end
    if not ok then return failed(unsupported) end
    return true
end
