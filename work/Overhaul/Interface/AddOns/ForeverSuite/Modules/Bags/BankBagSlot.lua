local _,FS=...
local K,B,T,H=FS.modules.Bank,FS.modules.Bags,FS.Tools,FS.HUD

-- In Forever, a purchased bank tab can be a slot for a player bag.
-- Its contents live in tab.ID, but the bag itself lives in a separate
-- container at the purchased ordinal. Slot 1 is built in and never movable.
local function selection()
    local tab=K.bagUsage and K.bagUsage[K.activeBag]
    if not tab or tab.bag~=K.activeBag or not T:Number(tab.ordinal) or tab.ordinal<2 or tab.ordinal%1~=0 then return end
    if not K:IsCustomOpen() or not C_Bank or not C_Container or not C_Container.PickupContainerItem
        or T:Call(C_Bank.ShouldUsePlayerBagsInBank)~=true then return end
    local index,kind=Enum and Enum.BagIndex,K:BankType()
    if not index or not kind then return end
    local container
    if kind==Enum.BankType.Character then container=index.Characterbanktab
    elseif kind==Enum.BankType.Account then container=index.Accountbanktab end
    if not T:Number(container) or container==tab.bag then return end
    return tab,container,kind
end

local function contents(tab,container)
    local slot=tab.ordinal
    local id,icon,locked,guid
    local loc=ItemLocation and T:Call(ItemLocation.CreateFromBagAndSlot,ItemLocation,container,slot)
    if loc and C_Item and C_Item.DoesItemExist and C_Item.GetItemID and C_Item.IsLocked then
        local exists=T:Call(C_Item.DoesItemExist,loc)
        if exists==nil then return end
        if exists then
            id=T:Call(C_Item.GetItemID,loc)
            locked=T:Call(C_Item.IsLocked,loc)
            if not id or locked==nil then return end
            icon=T:Call(C_Item.GetItemIcon,loc)
            guid=T:Call(C_Item.GetItemGUID,loc)
        end
    else
        local ok,info=pcall(C_Container.GetContainerItemInfo,container,slot)
        if not ok or not H:Safe(info) then return end
        if info then
            if type(info)~="table" or not T:Number(info.itemID) or not H:Safe(info.isLocked) then return end
            id,locked=info.itemID,info.isLocked
            if H:Safe(info.iconFileID) then icon=info.iconFileID end
        end
    end
    if id then
        if not T:Number(id) or id<1 or tab.capacity==0 then return end
    elseif tab.capacity~=0 then return end
    return {id=id,icon=icon,locked=locked,guid=guid}
end

local function unchanged(row,tab,container,kind)
    if not row or not tab or row.session~=K.session or row.kind~=kind or row.bag~=tab.bag
        or row.container~=container or row.slot~=tab.ordinal or row.locked then return false end
    local tabs=T:Call(C_Bank.FetchPurchasedBankTabData,kind)
    local entry=type(tabs)=="table" and tabs[row.slot]
    if not H:Safe(entry) or type(entry)~="table" or not T:Number(entry.ID) or not H:Safe(entry.bankType)
        or (entry.bankType~=nil and entry.bankType~=kind) then return false end
    local prefix=kind==Enum.BankType.Character and "CharacterBankTab_" or "AccountBankTab_"
    if entry.ID~=row.bag and (entry.ID~=row.slot or Enum.BagIndex[prefix..row.slot]~=row.bag) then return false end
    if T:Call(C_Container.GetContainerNumSlots,row.bag)~=tab.capacity then return false end
    local now=contents(tab,container)
    return now and not now.locked and row.id==now.id and row.guid==now.guid
end

local function fail(message)
    K.transferStatus=message
    K:Render()
end
local function move(b,mode)
    if not K:IsCustomOpen() or InCombatLockdown() or (K.tabDialog and K.tabDialog.action)
        or (K.money and K.money.action) or not B:Guard() then return end
    local tab,container,kind=selection()
    local row=b.row
    if not unchanged(row,tab,container,kind) then
        K:QueueBankRefresh()
        return fail("Bank bag changed or locked. Check the slot again.")
    end
    local ok,cursor,id=pcall(GetCursorInfo)
    local holding=T:Call(CursorHasItem)
    if not ok or not H:Safe(cursor) or holding==nil then return end
    if cursor=="item" and holding and T:Number(id) and mode~="pickup" then
        local itemID,_,_,equip=T:Call(C_Item and C_Item.GetItemInfoInstant or _G.GetItemInfoInstant,id)
        if itemID~=id or equip~="INVTYPE_BAG" then return fail("Drop a bag on this slot.") end
    elseif cursor==nil and not holding and mode~="drop" then
        if not row.id then return fail("Drag a bag here to add storage.") end
        if T:Call(C_Container.GetContainerNumFreeSlots,row.bag)~=tab.capacity then
            return fail("Empty this bank bag before removing it.")
        end
    else return end
    -- Only act on the verified slot. WoW handles capacity restrictions and
    -- any returned bag on the cursor. Never empty or rearrange the contents.
    local sent,result=pcall(C_Container.PickupContainerItem,container,row.slot)
    if not sent or not H:Safe(result) or result==false then return fail("Could not change this bank bag.") end
    b.row=nil; K.transferStatus=nil
    K:QueueBankRefresh(true)
end
local function hover(b)
    local row=b.row
    if not row or not K:IsCustomOpen() then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    if row.id and GameTooltip.SetBagItem then GameTooltip:SetBagItem(row.container,row.slot)
    else GameTooltip:AddLine("Bank bag slot "..row.slot) end
    GameTooltip:AddLine(row.id and "Drop a bag to replace it. Click to pick up an empty bag."
        or "Drag a bag here to add storage.",.82,.81,1,true)
    GameTooltip:Show()
end
function K:CreateBagSlot(parent)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    self.bagSlot=b
    b:SetSize(138,30); b:SetPoint("TOPLEFT"); b.host=parent
    B:StorageSkin(b,"button")
    b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetSize(20,20)
    b.icon:SetPoint("LEFT",6,0); b.icon:SetTexCoord(.07,.93,.07,.93)
    b.label=H:Label(b,"",33,-7,100); B:StorageText(b.label)
    FS:ApplyFont(b.label,12,""); b.label:SetWordWrap(false)
    b:RegisterForClicks("LeftButtonUp"); b:RegisterForDrag("LeftButton")
    b:SetScript("OnClick",function(c) move(c) end)
    b:SetScript("OnDragStart",function(c) move(c,"pickup") end)
    b:SetScript("OnReceiveDrag",function(c) move(c,"drop") end)
    b:SetScript("OnEnter",function(c) B:StorageHighlight(c,false,true); hover(c) end)
    local function leave(c)
        B:StorageHighlight(c,false,false)
        if GameTooltip.IsOwned and GameTooltip:IsOwned(c) then GameTooltip:Hide() end
    end
    b:SetScript("OnLeave",leave); b:SetScript("OnHide",leave)
    parent:Hide()
end
function K:UpdateBagSlot()
    local b=self.bagSlot
    if not b then return end
    local tab,container,kind=selection()
    b.row=nil
    b.host:SetShown(tab~=nil)
    if not tab then return end
    local row=contents(tab,container)
    if row then
        row.container,row.slot,row.kind=container,tab.ordinal,kind
        row.bag,row.session=tab.bag,self.session
        b.row=row
    end
    b.icon:SetTexture(row and row.icon or 133628)
    b.icon:SetAlpha(row and not row.locked and 1 or .4)
    b.label:SetText(not row and "Unavailable" or row.locked and "Locked"
        or row.id and ("Bag  ·  "..tab.capacity.." slots") or "Equip bag")
    b:SetEnabled(row~=nil and not row.locked)
end
