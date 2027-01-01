local _, FS = ...
local B, V = FS.modules.Bags, FS.modules.Vendor
function B:Category(item, ignoreFavorite)
    if not ignoreFavorite and FS.db.bags.favorites[item.id] then return "Favorites" end
    if item.quest then return "Quest Items" end
    if (item.sellCount or 0) > 0 then return "Junk" end
    local override = FS.db.bags.categoryOverrides[item.id]
    if override then return override end
    local classes = { [0] = "Consumables", [1] = "Bags", [2] = "Gear", [3] = "Gems",
        [4] = "Gear", [5] = "Materials", [6] = "Ammo", [7] = "Materials",
        [8] = "Enhancements", [9] = "Recipes", [10] = "Currency", [11] = "Bags",
        [12] = "Quest Items", [13] = "Keys", [14] = "Other", [15] = "Other",
        [16] = "Glyphs", [17] = "Pets", [18] = "Currency", [19] = "Professions", [20] = "Housing" }
    if item.classID == 15 then
        local misc = { [1] = "Materials", [2] = "Pets", [3] = "Holiday", [5] = "Mounts", [6] = "Enhancements" }
        return misc[item.subclassID] or "Other"
    end
    if item.classID == 0 and (item.subclassID == 6 or item.subclassID == 15) then return "Enhancements" end
    return classes[item.classID] or "Other"
end
function B:Matches(item)
    local category = FS.db.bags.category
    if category ~= "All" and category ~= self:Category(item,category~="Favorites") then return false end
    if not self.search or self.search=="" then return true end
    local exact = self.search:match("^#(%d+)$")
    if exact then return item.id==tonumber(exact) end
    local text = string.lower(item.name .. " " .. item.id .. " " .. (item.itemType or "") .. " " .. (item.subType or ""))
    return string.find(text, string.lower(self.search or ""), 1, true) ~= nil
end
-- Only display changes (search, category, sorting and paging) may reuse a
-- snapshot. Item actions and sales always read live slots and vendor rules.
local function displayAllowed()
    return not V.merchantOpen and not V.busy and not V.pending and not next(V.providers)
end
local function displaySettings(view)
    if view.unknown>0 or not displayAllowed() then return end
    local db=V:Settings()
    local display={profile=FS.db,bags=FS.db.bags,vendor=db,generation=V.generation,
        mode=db.mode,protectRare=db.protectRare,includeGray=db.includeGray,rules={}}
    for _,item in ipairs(view.plan.items) do
        if item.pending or item.locked or item.refundable then return end
        local id=item.id
        local rule,keep=db.rules[id],db.alwaysKeep[id]
        if (rule or keep) and not display.rules[id] then
            display.rules[id]={protected=keep,keep=rule and rule.keep,target=rule and rule.target,junk=rule and rule.junk}
        end
    end
    return display
end
local function displayPlan(view)
    local d=view and view.display
    local db=V:Settings()
    if not d or not displayAllowed() or d.profile~=FS.db or d.bags~=FS.db.bags or d.vendor~=db
        or d.generation~=V.generation or d.mode~=db.mode or d.protectRare~=db.protectRare or d.includeGray~=db.includeGray then return end
    -- Profile import and stock editors can also mutate an existing rule in place.
    for id in pairs(view.plan.totals) do
        local rule,keep,old=db.rules[id],db.alwaysKeep[id],d.rules[id]
        if old then
            if old.protected~=keep or old.keep~=(rule and rule.keep) or old.target~=(rule and rule.target)
                or old.junk~=(rule and rule.junk) then return end
        elseif rule or keep then return end
    end
    return view.plan
end
function B:RefreshDisplay()
    self:Refresh(displayPlan(self.view))
end
function B:BuildView(sharedPlan)
    local plan = sharedPlan or V:BuildPlan()
    local view = { plan = plan, rows = {}, free = 0, capacity = 0, unknown = 0, bagUsage = {} }
    for bag = 0, V:BagLimit() do
        local size = C_Container.GetContainerNumSlots(bag)
        local used = size
        view.capacity = view.capacity + size
        for slot = 1, size do
            local key = bag .. ":" .. slot
            if not plan.bySlot[key] then
                local raw = C_Container.GetContainerItemInfo(bag, slot)
                if raw then view.unknown = view.unknown + 1
                else
                    view.free = view.free + 1
                    used = used - 1
                    if FS.db.bags.showEmpty and FS.db.bags.category == "All" and self.search == "" then
                        view.rows[#view.rows + 1] = { bag = bag, slot = slot, empty = true, name = FS.L.M_BAGS_EMPTY_SLOT }
                    end
                end
            end
        end
        if size>0 then view.bagUsage[bag]={used=used,capacity=size} end
    end
    if FS.db.bags.category == "Stock" then
        for id, rule in pairs(V:Settings().rules) do
            local held = plan.totals[id] or 0
            if rule.keep > 0 or rule.target > 0 then
                local name = V:ItemName(id)
                if string.find(string.lower(name .. " " .. id), string.lower(self.search), 1, true) then
                    view.rows[#view.rows + 1] = { id = id, name = name, stock = true, count = held,
                        reserve = math.max(rule.keep, rule.target), target = rule.target, missing = math.max(0, rule.target - held) }
                end
            end
        end
    else
        for _, item in ipairs(plan.items) do
            if self:Matches(item) then view.rows[#view.rows + 1] = item end
        end
    end
    local sort = FS.db.bags.sort
    local style = self:StorageLayout()
    local grouped = style ~= "Ledger" and style ~= "Field Kit" and style ~= "Quartermaster"
    local physical = style=="Satchels" and FS.db.bags.viewMode=="categories" and FS.db.bags.category~="Stock"
    local order = {}; if grouped then for i, name in ipairs(self.categories) do order[name] = i end end
    table.sort(view.rows, function(a, b)
        if not a.empty ~= not b.empty then return not a.empty end
        if physical and sort=="category" then
            if a.bag~=b.bag then return a.bag<b.bag end
            return a.slot<b.slot
        end
        if grouped and not a.empty and not a.stock then
            local ca, cb = self:Category(a,true), self:Category(b,true)
            if ca ~= cb then return (order[ca] or 999) < (order[cb] or 999) end
        end
        if style=="Ledger" and self.quantitySort and (a.count or 0)~=(b.count or 0) then return (a.count or 0)>(b.count or 0) end
        if style=="Ledger" and a.name~=b.name then return string.lower(a.name)<string.lower(b.name) end
        if sort == "value" and (a.price or 0) * (a.count or 0) ~= (b.price or 0) * (b.count or 0) then
            return (a.price or 0) * (a.count or 0) > (b.price or 0) * (b.count or 0)
        end
        if sort ~= "bag" and a.name ~= b.name then return string.lower(a.name) < string.lower(b.name) end
        if a.stock then return a.id < b.id end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
    if sharedPlan and self.view and self.view.plan==sharedPlan then
        view.display=self.view.display
    else
        view.display=displaySettings(view)
    end
    return view
end
function B:CurrentItem()
    local selected = self.selected
    if not selected or selected.empty or selected.stock then return nil end
    local item = V:ReadItem(selected.bag, selected.slot)
    if not item or item.id ~= selected.id or item.link ~= selected.link or (selected.guid and item.guid ~= selected.guid) then return nil end
    return item
end
function B:Guard()
    if InCombatLockdown() then self.status = FS.L.M_BAGS_ITEM_ACTIONS_ARE_UNAVAILABLE_IN_COMBAT; return false end
    if V.busy or V.pending then self.status = FS.L.M_BAGS_WAIT_FOR_THE_VENDOR_TRANSACTION_TO; return false end
    if InRepairMode() or (SpellIsTargeting and SpellIsTargeting()) then self.status = FS.L.M_BAGS_FINISH_THE_CURRENT_TARGETING_ACTION_FIRST; return false end
    return true
end
function B:CustomBankHost()
    local bank,guild=FS.modules.Bank,FS.GuildBank
    if bank.guildOpen and guild.window and guild.window:IsShown() then return guild end
    -- A transient access failure must not change a deposit click into item use.
    if (bank.window and bank.window:IsShown() and bank.open)
        or (bank.IsCustomOpen and bank:IsCustomOpen()) then return bank end
end
function B:AtCustomBank()
    return self:CustomBankHost()~=nil
end
function B:ItemForUse(row)
    if InCombatLockdown() or self:AtCustomBank() then return end
    if not row or row.empty or row.stock or CursorHasItem() or V.busy or V.pending
        or InRepairMode() or SpellIsTargeting() or (MerchantFrame and MerchantFrame:IsShown()) then return end
    local current = V:ReadItem(row.bag, row.slot)
    if not current or current.locked or current.id ~= row.id or current.link ~= row.link
        or (row.guid and row.guid ~= current.guid) then return end
    return current
end
function B:IsEquipment(item)
    local isEquippable = C_Item and C_Item.IsEquippableItem or IsEquippableItem
    return item and isEquippable and isEquippable(item.link)
end
function B:EquipBagItem(row)
    local current = self:ItemForUse(row)
    if not self:IsEquipment(current) then return end
    -- Use the exact container slot so the client owns equipping and bind prompts.
    -- Never confirm binding or pick a different copy by item name.
    C_Container.UseContainerItem(current.bag, current.slot)
end
function B:TargetBagItem(row)
    if not (SpellIsTargeting and SpellIsTargeting()) then return false end
    -- An active spell cursor owns the click. Never fall through to item options,
    -- equipment, selling or pickup, even when this particular slot is invalid.
    if InCombatLockdown() or V.busy or V.pending or InRepairMode() or CursorHasItem()
        or not row or row.empty or row.stock then return true end
    if (SpellCanTargetItem or SpellCanTargetItemID)
        and not (SpellCanTargetItem and SpellCanTargetItem())
        and not (SpellCanTargetItemID and SpellCanTargetItemID()) then return true end
    local current=V:ReadItem(row.bag,row.slot)
    if not current or current.locked or current.id~=row.id or current.link~=row.link
        or (row.guid and row.guid~=current.guid) then return true end
    -- Match the native left-click targeting route. The client checks food type,
    -- applies Feed Pet, and reports unsuitable targets without eating the food.
    C_Container.UseContainerItem(current.bag,current.slot)
    self.selected=nil; self.itemOptions=false; self.inspectOpen=false; self.status=nil
    if self.window then self.window.itemPanel:Hide() end
    return true
end
function B:BindItemUse(control, row, suffix)
    if InCombatLockdown() then return end
    control:SetAttribute("type" .. suffix, nil); control:SetAttribute("item" .. suffix, nil)
    local current = self:ItemForUse(row)
    if not current or self:IsEquipment(current) then return end
    control:SetAttribute("item" .. suffix, current.bag .. " " .. current.slot)
    control:SetAttribute("type" .. suffix, "item")
end
function B:Action(action, row)
    if not self:Guard() then self:Refresh(); return end
    self.selected = row or self.selected
    local item = self:CurrentItem()
    if action == "pickup" and self.selected and self.selected.empty then
        local s = self.selected
        if CursorHasItem() and not C_Container.GetContainerItemInfo(s.bag, s.slot) then C_Container.PickupContainerItem(s.bag, s.slot) end
    elseif item and not item.locked then
        if action == "pickup" then C_Container.PickupContainerItem(item.bag, item.slot)
        elseif action == "use" and not CursorHasItem() then
            if MerchantFrame and MerchantFrame:IsShown() then
                self.status = FS.L.M_BAGS_USE_SELL_SELECTED_AT_A_VENDOR
            else self.status = FS.L.M_BAGS_USE_THE_ITEM_BUTTON_OR_RIGHT end
        elseif action == "sell" then
            local eligible,reason = V:AvailableSale(item,true)
            if eligible and V:CanTransact() then self.status=nil; V:StartSelling(eligible)
            else self.status = reason or FS.L.M_BAGS_VISIT_A_MERCHANT_WITH_AN_EMPTY end
        end
    else self.status = FS.L.M_BAGS_THE_ITEM_MOVED_IS_LOCKED_OR end
    V:QueueRefresh(); self:Refresh()
end
function B:Mark(kind)
    local item = self:CurrentItem()
    local id = item and item.id or (self.selected and self.selected.stock and self.selected.id)
    if not id then self.status = FS.L.M_BAGS_SELECT_A_CURRENT_ITEM_FIRST; self:Refresh(); return end
    local db, rule = V:Settings(), V:Settings().rules[id]
    if kind == "keep" then V:KeepItem(id)
    elseif kind == "junk" then
        db.alwaysKeep[id] = nil
        V:SetRule(id, true, rule and rule.keep or 0, rule and rule.target or 0)
        self.status = db.mode == "auto" and FS.L.M_BAGS_CUSTOM_JUNK_SAVED_SELECT_MANUAL_OR or FS.L.M_BAGS_JUNK_RULE_SAVED_PROTECTIONS_AND_STOCK
    elseif kind == "clear" then db.alwaysKeep[id] = nil; db.rules[id] = nil; V:SettingsChanged() end
    self:Refresh()
end
function B:SaveStock(keep, target)
    local s = self.selected
    local item = self:CurrentItem()
    local id = item and item.id or (s and s.stock and s.id)
    keep, target = tonumber(keep), tonumber(target)
    if not id or not V:ValidNumber(keep, 0, 100000) or not V:ValidNumber(target, 0, 100000) then
        self.status = FS.L.M_BAGS_SELECT_AN_ITEM_AND_ENTER_QUANTITIES
    else
        local rule = V:Settings().rules[id]
        V:SetRule(id, rule and rule.junk or false, math.floor(keep), math.floor(target))
        self.status = FS.L.M_BAGS_STOCK_RULE_SAVED_TARGET_ALSO_RESERVES
    end
    self:Refresh()
end
function B:SortBags()
    -- Organize the displayed inventory ourselves. Native SortBags cannot define
    -- our categories, and physical slot changes were hidden by the old view sort.
    FS.db.bags.sort = "category"
    FS.db.bags.category = "All"
    FS.db.bags.viewMode = "categories"
    self.search, self.page = "", 1
    if self.window then self.window.search:SetText("") end
    self.status = FS.L.M_BAGS_ORGANIZED_INTO_CATEGORIES_NEW_ITEMS_SORT
    self:Refresh()
end

function B:ToggleFavorite()
    if InCombatLockdown() then return end
    local item = self:CurrentItem()
    local id = item and item.id or (self.selected and self.selected.stock and self.selected.id)
    if not id then return end
    FS.db.bags.favorites[id] = not FS.db.bags.favorites[id]
    self.page = 1; self:Refresh()
end

function B:AssignCategory(name)
    local item = self:CurrentItem()
    local id = item and item.id or (self.selected and self.selected.stock and self.selected.id)
    if not id then self.status = FS.L.M_BAGS_SELECT_AN_ITEM_FIRST; self:Refresh(); return end
    local allowed = name == "Automatic"
    for _, category in ipairs(self.assignable) do
        if name == category then allowed = true end
    end
    if not allowed then return end
    FS.db.bags.categoryOverrides[id] = name ~= "Automatic" and name or nil
    self.status = FS.L.M_BAGS_CATEGORY_SAVED_FOR_EVERY_COPY_OF
    self:Refresh()
end

function B:RecentRows(view)
    local rows = {}
    for _, row in ipairs(view.rows) do
        if not row.empty and not row.stock and self.recentItems and self.recentItems[row.id]
            and GetTime() - self.recentItems[row.id] < 600 then rows[#rows + 1] = row end
    end
    table.sort(rows, function(a, b)
        local at, bt = self.recentItems[a.id], self.recentItems[b.id]
        if at ~= bt then return at > bt end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
    return rows
end
function B:Layout(view)
    local db = FS.db.bags
    local width = self:StorageWidth()
    local metrics=self.textLayout or {}
    if metrics.width~=width or metrics.height~=db.height then metrics={} end
    local style=self:StorageLayout()
    local headerHeight=metrics.headerHeight or 27
    local merchant=V.merchantOpen and MerchantFrame and MerchantFrame:IsShown() and V:Settings().enabled
    local contentWidth=metrics.contentWidth or (width-(style=="Vault" and 200 or 28))
    local limit=math.max(headerHeight+54,(metrics.viewportHeight or db.height)- (metrics.contentTop or 105)
        -(metrics.footerReserve or 112)-(merchant and 58 or 0))
    local spec={width=contentWidth,height=limit,headerHeight=headerHeight,
        size=metrics.slotSize or (style=="Ledger" and 28 or 38),maxCells=132,list=style=="Ledger"}
    local rows=view.rows
    if db.viewMode=="recent" then
        rows=self:RecentRows(view)
    elseif style=="Vault" and db.category~="Stock" then
        spec.group=function(row) return row.empty and "Free Slots" or self:Category(row,true) end
        local order={}; for i,name in ipairs(self.categories) do order[name]=i end
        spec.groupOrder=function(a,b) return (order[a] or 999)<(order[b] or 999) end
        spec.groupLabel=function(name) return name=="Free Slots" and FS.L.M_BAGS_EMPTY_SPACES or self.categoryNames[name] or name end
        spec.lanes=db.category=="All" and contentWidth>=450 and 2 or 1
        spec.wideGroup="Materials"
    elseif style=="Satchels" and db.category~="Stock" then
        spec.group=function(row) return row.bag end
        spec.groupOrder=function(a,b) return a<b end
        spec.groupLabel=function(id) return self:StorageBagName(id) end
        spec.collapsed=self.search=="" and db.category=="All" and self.satchelCollapsed
        spec.lanes=contentWidth>=530 and 2 or 1
        spec.cards=true
        spec.groupCount=function(id) return view.bagUsage and view.bagUsage[id] end
        if self.search=="" and db.category=="All" then spec.seed=view.bagUsage end
    end
    return self:StoragePages(rows,spec)
end


function B:NewItemKey(item)
    return item.guid or (item.bag .. ":" .. item.slot .. ":" .. item.id)
end
function B:ScanNewItems()
    if not FS.db or not FS:IsModuleEnabled("Bags") then return end
    self.newItems = self.newItems or {}
    local present, totals = {}, {}
    self.recentItems = self.recentItems or {}
    for bag = 0, V:BagLimit() do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local item = V:ReadItem(bag, slot)
            if item then
                local key = self:NewItemKey(item); present[key] = true
                totals[item.id] = (totals[item.id] or 0) + item.count
                local isNew = C_NewItems and C_NewItems.IsNewItem and C_NewItems.IsNewItem(bag, slot)
                if not V:IsSecret(isNew) and isNew then
                    if not self.newItems[key] then self.recentItems[item.id] = GetTime() end
                    self.newItems[key] = true
                end
            end
        end
    end
    for key in pairs(self.newItems) do if not present[key] then self.newItems[key] = nil end end
    for id, count in pairs(totals) do
        if self.previousTotals and count > (self.previousTotals[id] or 0) then self.recentItems[id] = GetTime() end
    end
    for id, time in pairs(self.recentItems) do
        if not totals[id] or GetTime() - time >= 600 then self.recentItems[id] = nil end
    end
    self.previousTotals = totals
end
function B:IsNewLoot(item)
    if not FS.db.bags.showNewLoot or not item or item.empty or item.stock then return false end
    return self.newItems and self.newItems[self:NewItemKey(item)] == true
end
function B:ReviewNewItem(item)
    if not item or item.empty or item.stock or InCombatLockdown() then return end
    local current = V:ReadItem(item.bag, item.slot)
    if not current or current.id ~= item.id or (item.guid and current.guid ~= item.guid) then return end
    if self.newItems then self.newItems[self:NewItemKey(current)] = nil end
    if C_NewItems and C_NewItems.RemoveNewItem then C_NewItems.RemoveNewItem(item.bag, item.slot) end
end
function B:UpdateCellExtras(cell, item)
    cell.cooldown:Hide(); cell.newLoot:Hide()
    if not item or item.empty or item.stock then return end
    cell.newLoot:SetShown(self:IsNewLoot(item))
    if FS.db.bags.showCooldowns and C_Container.GetContainerItemCooldown then
        local start, duration, enabled = C_Container.GetContainerItemCooldown(item.bag, item.slot)
        if not V:IsSecret(start) and not V:IsSecret(duration) and not V:IsSecret(enabled)
            and enabled == 1 and V:ValidNumber(start, 0, 10000000000)
            and V:ValidNumber(duration, 0, 1000000000) and duration > 0
            and start + duration > GetTime() then
            cell.cooldown:SetCooldown(start, duration); cell.cooldown:Show()
        end
    end
end

local function isBoundBagItem(bag,slot,item)
    if item and item.bound then return true end
    if C_Container and type(C_Container.GetContainerItemInfo)=="function" then
        local okInfo,info=pcall(C_Container.GetContainerItemInfo,bag,slot)
        if not okInfo or V:IsSecret(info) or type(info)~="table" or V:IsSecret(info.isBound) or info.isBound==true then return true end
    end
    if C_Item and type(C_Item.IsBound)=="function" and ItemLocation and type(ItemLocation.CreateFromBagAndSlot)=="function" then
        local okLoc,loc=pcall(ItemLocation.CreateFromBagAndSlot,ItemLocation,bag,slot)
        if okLoc and loc then
            local okBound,bound=pcall(C_Item.IsBound,loc)
            if not okBound or V:IsSecret(bound) or bound==true then return true end
        end
    end
    return false
end

-- Moves every crafting material from the bags into the open personal bank or guild bank
-- in one click. Stops after 80 stacks so one click never runs away.
function B:DepositMaterials()
    local V=FS.modules.Vendor
    if not FS:IsModuleEnabled("Bags") then return 0,FS.L.M_BAGS_BAGS_ARE_DISABLED end
    local bank=FS.modules.Bank
    local personal=bank and bank.open==true
    local guild=not personal and bank and bank.guildOpen==true
    if not personal and not guild then return 0,FS.L.M_BAGS_OPEN_A_BANK_OR_GUILD_BANK end
    local host=self:CustomBankHost()
    if personal and host and (bank.unavailable or (bank.money and bank.money.action)
        or (bank.tabDialog and bank.tabDialog.action)) then
        return 0,"Finish the current bank action first."
    end
    if personal and host and bank:Data().account then
        return 0,"Select the personal bank to deposit materials."
    end
    if personal and _G.BankFrame and _G.BankFrame.IsShown and not _G.BankFrame:IsShown() then return 0,FS.L.M_BAGS_OPEN_A_BANK_FIRST end
    if guild and _G.GuildBankFrame and _G.GuildBankFrame.IsShown and not _G.GuildBankFrame:IsShown() then return 0,FS.L.M_BAGS_OPEN_A_GUILD_BANK_FIRST end
    if _G.MerchantFrame and _G.MerchantFrame.IsShown and _G.MerchantFrame:IsShown() then return 0,FS.L.M_BAGS_CLOSE_THE_MERCHANT_FIRST end
    if type(CursorHasItem)=="function" and CursorHasItem() then return 0,FS.L.M_BAGS_PUT_DOWN_THE_ITEM_ON_YOUR end
    if InCombatLockdown() then return 0,FS.L.M_BAGS_LEAVE_COMBAT_TO_DEPOSIT end
    if not self:Guard() then return 0,self.status end
    local batch
    if personal and host==bank then
        batch={session=bank.session,selected=bank.activeBag}
    elseif guild and host==FS.GuildBank then
        if not FS.GuildBank:CanDeposit() then return 0,FS.L.M_BAGS_YOU_CANNOT_DEPOSIT_INTO_THIS_GUILD end
        batch={}
    elseif guild and type(GetCurrentGuildBankTab)=="function" and type(GetGuildBankTabInfo)=="function" then
        local okTab,tab=pcall(GetCurrentGuildBankTab)
        if okTab and type(tab)=="number" and tab>0 then
            local okInfo,_,_,isViewable,canDeposit=pcall(GetGuildBankTabInfo,tab)
            if okInfo and (isViewable==false or canDeposit==false) then
                return 0,FS.L.M_BAGS_YOU_CANNOT_DEPOSIT_INTO_THIS_GUILD
            end
        end
    end
    local moved=0
    for bag=0,V:BagLimit() do
        for slot=1,(C_Container.GetContainerNumSlots(bag) or 0) do
            local item=V:ReadItem(bag,slot,true)
            -- Deposit Trade Goods (7), skipping Totems. Class spell reagents (classID 5,
            -- e.g. Ankhs, Runes, Sacred Candles) and Miscellaneous (15) stay in your bags.
            local craft=item and item.classID==7 and not (item.name or ""):find("Totem")
            if craft and not item.pending and not item.locked and not item.quest and (not guild or not isBoundBagItem(bag,slot,item)) then
                if batch then
                    if not host:Transfer(item,false,batch) then
                        return moved,"Stopped after "..moved.." stacks. Check the "..(guild and "guild bank." or "personal bank.")
                    end
                else
                    -- Only a visible, native interaction owns contextual item use.
                    local frame=guild and _G.GuildBankFrame or _G.BankFrame
                    if not frame or not frame:IsShown() or self:CustomBankHost() or not self:Guard()
                       or (guild and not bank.guildOpen) or (personal and not bank.open)
                       or CursorHasItem() or (MerchantFrame and MerchantFrame:IsShown()) then
                        return moved,"Bank access changed. Check your inventory."
                    end
                    C_Container.UseContainerItem(bag,slot)
                end
                moved=moved+1
                if moved>=80 then
                    return moved,guild and FS.L.M_BAGS_DEPOSITED_80_STACKS_TO_THE_GUILD or FS.L.M_BAGS_DEPOSITED_80_STACKS_CLICK_AGAIN_FOR
                end
            end
        end
    end
    if moved==0 then
        return 0,guild and FS.L.M_BAGS_NO_TRADABLE_CRAFTING_MATERIALS_IN_YOUR or FS.L.M_BAGS_NO_CRAFTING_MATERIALS_IN_YOUR_BAGS
    end
    return moved,guild and (FS.L.M_BAGS_DEPOSITED..moved..FS.L.M_BAGS_CRAFTING_MATERIAL_STACKS_TO_THE_GUILD) or (FS.L.M_BAGS_DEPOSITED..moved..FS.L.M_BAGS_CRAFTING_MATERIAL_STACKS)
end

-- While a bank or guild bank is open, the bags window sits to its right so it never
-- covers Blizzard's controls.
function B:PlaceNextToBank(window)
    local bank=FS.modules.Bank
    if not window or window.fsEmbeddedInConfig or not bank then return end
    local host
    local custom=self:CustomBankHost()
    if custom then host=custom.window
    elseif bank.open==true and _G.BankFrame and _G.BankFrame:IsShown() then host=_G.BankFrame
    elseif bank.guildOpen==true and _G.GuildBankFrame and _G.GuildBankFrame:IsShown() then host=_G.GuildBankFrame end
    if not host or host.fsEmbeddedInConfig then return end
    window:ClearAllPoints(); window:SetPoint("TOPLEFT",host,"TOPRIGHT",12,0)
end
