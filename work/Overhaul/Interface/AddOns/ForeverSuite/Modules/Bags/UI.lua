local _, FS = ...
local B, V, W = FS.modules.Bags, FS.modules.Vendor, FS.Widgets
local PAGE_SIZE = 132
local categoryNames = { All = FS.L.M_BAGS_ALL_ITEMS, Favorites = "Favorites", Gear = "Equipment", Consumables = "Consumables", Materials = "Crafting", ["Quest Items"] = FS.L.M_BAGS_QUEST_ITEMS, Junk = FS.L.M_BAGS_READY_TO_SELL, Other = "Other", Stock = FS.L.M_BAGS_SHOPPING_LIST }
for _, name in ipairs(B.assignable) do if not categoryNames[name] then categoryNames[name] = name end end
categoryNames.Recipes = FS.L.M_BAGS_RECIPES_BOOKS; categoryNames.Enhancements = FS.L.M_BAGS_ITEM_UPGRADES
categoryNames.Professions = FS.L.M_BAGS_PROFESSION_TOOLS
B.categoryNames = categoryNames
local hints = {
    ["Organize"] = FS.L.M_BAGS_SHOW_ALL_ITEMS_IN_THEIR_AUTOMATIC,
    ["Filter items"] = FS.L.M_BAGS_SHOW_ONE_TYPE_OF_ITEM_SUCH,
    [FS.L.M_BAGS_MORE_OPTIONS] = FS.L.M_BAGS_CHANGE_ITEM_ORDER_SHOW_EMPTY_SPACES,
    [FS.L.M_BAGS_SETTINGS] = FS.L.M_BAGS_CHOOSE_HOW_YOUR_BAG_OPENS_AND,
    [FS.L.M_BAGS_SELL_AS_JUNK] = FS.L.M_BAGS_ALLOW_THIS_ITEM_TO_BE_SOLD,
    [FS.L.M_BAGS_NEVER_SELL] = FS.L.M_BAGS_PROTECT_EVERY_COPY_OF_THIS_ITEM,
    [FS.L.M_BAGS_RESET_ITEM_RULES] = FS.L.M_BAGS_REMOVE_THIS_ITEM_S_JUNK_RULE,
    [FS.L.M_BAGS_USE_ITEM] = FS.L.M_BAGS_USE_OR_EQUIP_THIS_ITEM_YOU,
    [FS.L.M_BAGS_SELL_ITEM_2] = FS.L.M_BAGS_SELL_THIS_ITEM_WITHOUT_MARKING_IT,
    [FS.L.M_BAGS_MORE_ITEM_OPTIONS] = FS.L.M_BAGS_CHOOSE_A_CATEGORY_OR_SET_HOW,
    [FS.L.M_BAGS_SELL_JUNK] = FS.L.M_BAGS_SELL_ALL_ITEMS_IN_READY_TO,
    [FS.L.M_BAGS_REPAIR_GEAR] = FS.L.M_BAGS_REPAIR_DAMAGED_EQUIPMENT_USING_YOUR_REPAIR,
    [FS.L.M_BAGS_BUY_SUPPLIES] = FS.L.M_BAGS_BUY_MISSING_ITEMS_FROM_THIS_MERCHANT,
    [FS.L.M_BAGS_SAVE_QUANTITIES] = FS.L.M_BAGS_ALWAYS_KEEP_RESERVES_COPIES_FROM_SALE,
}
local function label(parent, text, x, y, width)
    local f = W:Label(parent, "ForeverSuiteFontSmall")
    B:StorageText(f)
    f:SetPoint("TOPLEFT", x, y); f:SetWidth(width or 250); f:SetJustifyH("LEFT"); f:SetText(text)
    return f
end
local function button(parent, text, x, y, width, callback, secure)
    local f = CreateFrame("Button", nil, parent, secure and "SecureActionButtonTemplate,BackdropTemplate" or "BackdropTemplate")
    f:SetSize(width, 26); f:SetPoint("TOPLEFT", x, y)
    local caption = f:CreateFontString(nil, "OVERLAY", "ForeverSuiteFontSmall")
    caption:SetPoint("CENTER"); f:SetFontString(caption); f:SetText(text); f.caption = caption
    f.fsLabel=caption; caption.fsFace=FS.boldFont; FS:ApplyFont(caption,13)
    B:StorageSkin(f, "button")
    if secure then f:RegisterForClicks("AnyUp", "AnyDown"); f:SetAttribute("useOnKeyDown", false)
    else f:SetScript("OnClick", callback) end
    f.help = hints[text]
    f:SetScript("OnEnter", function(b)
        B:StorageHighlight(b, b.fsStorageSelected, true)
        if b.help then GameTooltip:SetOwner(b, "ANCHOR_RIGHT"); GameTooltip:AddLine(b:GetText()); GameTooltip:AddLine(b.help, 1, 1, 1, true); GameTooltip:Show() end
    end)
    f:SetScript("OnLeave", function(b) B:StorageHighlight(b, b.fsStorageSelected); if b.help then GameTooltip:Hide() end end)
    return f
end
local function edit(parent, x, y, width)
    local f = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    B:StorageSkin(f, "slot"); f:SetFontObject("ForeverSuiteFontSmall"); f:SetTextInsets(8, 8, 0, 0)
    FS:ApplyFont(f,12)
    B:StorageText(f)
    f:SetSize(width, 24); f:SetPoint("TOPLEFT", x, y); f:SetAutoFocus(false)
    f:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
    return f
end
function B:CreateWindow()
    if self.window then return self.window end
    local f = CreateFrame("Frame", "ForeverSuiteBagsWindow", UIParent, "SecureHandlerStateTemplate,BackdropTemplate")
    self.window = f
    f:HookScript("OnShow",function(frame)
        self:SyncWindowEvents(true)
        if not frame.fsEmbeddedInConfig then FS:CloseOtherWindows(frame) end
    end)
    f:SetAttribute("_onstate-combat", "if newstate == 'combat' then self:Hide() end")
    if RegisterStateDriver then RegisterStateDriver(f, "combat", FS.L.M_BAGS_COMBAT_COMBAT_PEACE) end
    f:SetSize(FS.db.bags.width, FS.db.bags.height)
    if FS.db.bags.x ~= 0 or FS.db.bags.y ~= 0 then f:SetPoint("CENTER", UIParent, "CENTER", FS.db.bags.x, FS.db.bags.y)
    else f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -30, 90) end
    f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    self:StorageSkin(f, "panel")
    f:SetScript("OnDragStart", function(frame)
        if not InCombatLockdown() and not frame.fsEmbeddedInConfig and not frame.fsCharacterPair and not frame.fsServicePair then frame:StartMoving() end
    end)
    f:SetScript("OnDragStop", function(frame)
        if InCombatLockdown() or frame.fsEmbeddedInConfig or frame.fsCharacterPair or frame.fsServicePair then return end
        frame:StopMovingOrSizing()
        local x, y = frame:GetCenter(); local ux, uy = UIParent:GetCenter()
        local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if x and y and ux and uy then FS.db.bags.x, FS.db.bags.y = x - ux / ratio, y - uy / ratio end
    end)
    f:SetScript("OnHide", function(frame)
        self:SyncWindowEvents(false)
        self.view=nil
        if frame.fsServicePair and not InCombatLockdown() then FS.GamePanels:UnpairBags(frame.fsServicePair) end
        if frame.fsCharacterPair and not InCombatLockdown() then
            FS.modules.Character:UnpairBags(); FS.modules.Character:LayoutText()
        end
        if InCombatLockdown() then return end
        for _,cell in ipairs(frame.cells or {}) do cell.row=nil end
        frame:StopMovingOrSizing(); GameTooltip:Hide()
        self.selected = nil; self.itemOptions = false; self.inspectOpen = false
        frame.itemPanel:Hide(); frame.filterMenu:Hide()
        if frame.options then frame.options:Hide() end
        if frame.tools then frame.tools:Hide() end
        if frame.storageMenu then frame.storageMenu:Hide() end
        local bank=FS.modules.Bank
        if bank.storagePane=="bags" and not bank.switchingPane and (not bank.window or not bank.window:IsShown()) then
            bank:CloseStorageSession()
        end
    end)
    f.title = label(f, FS.L.M_BAGS_INVENTORY, 0, 0, 300)
    self:CreateStorageHeader(f,f.title,false)
    f.search = edit(f, 12, -43, 270)
    f.search:SetTextInsets(34,30,0,0)
    local clear=CreateFrame("Button",nil,f.search)
    clear:SetSize(22,22); clear:SetPoint("RIGHT",-4,0); clear:Hide()
    local x=FS.Eclipse:Icon(clear,"Close",14); x:SetPoint("CENTER")
    clear:SetScript("OnClick",function() f.search:SetText(""); f.search:ClearFocus() end)
    f.search.clear=clear
    local searchIcon=FS.Eclipse:Icon(f.search,"Search",16); searchIcon:SetPoint("LEFT",10,0)
    f.search.placeholder=label(f.search,FS.L.M_BAGS_SEARCH_ITEMS,0,0,236)
    f.search.placeholder:ClearAllPoints(); f.search.placeholder:SetPoint("LEFT",34,0)
    f.search.placeholder:SetTextColor(.66,.67,.78)
    f.search:SetScript("OnTextChanged", function(box)
        self.search = box:GetText(); clear:SetShown(self.search~=""); box.placeholder:SetShown(self.search == "" and not box:HasFocus())
        self.page, self.selected, self.inspectOpen = 1, nil, false
        self:RefreshDisplay()
    end)
    f.search:SetScript("OnEditFocusGained", function(box) box.placeholder:Hide(); self:StorageHighlight(box,true) end)
    f.search:SetScript("OnEditFocusLost", function(box) box.placeholder:SetShown(box:GetText() == ""); self:StorageHighlight(box,false) end)
    f.search.help = FS.L.M_BAGS_FIND_AN_ITEM_BY_NAME_TYPE
    f.organize = button(f, FS.L.M_BAGS_SORT_A_Z, 292, -42, 92, function()
        local db=FS.db.bags
        db.sort=db.sort=="name" and "category" or "name"
        self.page=1; self:RefreshDisplay()
    end)
    f.organize.help=FS.L.M_BAGS_CHANGE_THE_DISPLAYED_ORDER_WITHOUT_MOVING
    f.depositMaterials=button(f,FS.L.M_BAGS_DEPOSIT_MATERIALS,0,0,124,function()
        local _,message=self:DepositMaterials(); self.status=message; self:Refresh()
    end)
    f.depositMaterials.help=FS.L.M_BAGS_MOVE_EVERY_CRAFTING_MATERIAL_FROM_YOUR
    f.protectToggle=button(f,(FS.L.M_BAGS_PROTECT_GEAR:gsub(":%s*$","")),0,0,154,function()
        local db=FS.modules.Vendor:Settings(); db.protectRare=not db.protectRare
        FS.modules.Vendor:SettingsChanged()
        self.status=FS.L.M_BAGS_PROTECT_VALUABLE_GEAR_IS..(FS.db.vendor.protectRare and FS.L.WORD_ON or FS.L.WORD_OFF)..FS.L.M_BAGS_RARE_AND_HIGHER_ITEMS..(FS.db.vendor.protectRare and FS.L.M_BAGS_STAY_PROTECTED or FS.L.M_BAGS_CAN_BE_SOLD)
        self:Refresh()
    end)
    f.protectToggle.help=FS.L.M_BAGS_TURN_PROTECT_VALUABLE_GEAR_ON_OR
    f.layoutPicker=button(f,"",0,0,124,function(control) self:ChooseStorageLayout(f,control) end)
    f.filter = button(f, FS.L.M_BAGS_FILTER, 378, -42, 76, function()
        self:RefreshStorageFilters(f)
        if f.storageMenu then f.storageMenu:Hide() end
        f.filterMenu:SetShown(not f.filterMenu:IsShown()); if f.options then f.options:Hide() end
    end)
    f.filter.help = hints["Filter items"]
    f.more = button(f, FS.L.M_BAGS_MORE_OPTIONS, 462, -42, 86, function()
        if not f.options then self:CreateOptions() end
        if f.storageMenu then f.storageMenu:Hide() end
        f.options:SetShown(not f.options:IsShown()); f.filterMenu:Hide(); self:RefreshOptions()
    end)
    f.filterMenu = CreateFrame("Frame", nil, f, "BackdropTemplate")
    f.filterMenu:SetWidth(480); f.filterMenu:SetPoint("TOPRIGHT", f.filter, "BOTTOMRIGHT", 0, -4); f.filterMenu:SetClampedToScreen(true)
    f.filterMenu:SetFrameLevel(f:GetFrameLevel() + 30); f.filterMenu:EnableMouse(true); self:StorageSkin(f.filterMenu, "panel")
    f.categories = {}
    f.filterMenu:Hide()
    f.headers = {}
    for i = 1, 48 do
        local header = button(f, "", 12, -100, 536, function(control)
            local bag=control.category
            if type(bag)~="number" then return end
            self.satchelCollapsed=self.satchelCollapsed or {}
            self.satchelCollapsed[bag]=not self.satchelCollapsed[bag]
            self.selected = nil
            self.page = 1; self:RefreshDisplay()
        end)
        header.caption:ClearAllPoints(); header.caption:SetPoint("LEFT", 8, 0); header.caption:SetWidth(516); header.caption:SetJustifyH("LEFT"); header.caption:SetTextColor(0.25, 0.82, 0.94)
        header:SetHeight(20); header.help = FS.L.M_BAGS_CLICK_TO_COLLAPSE_OR_EXPAND_THIS
        f.headers[i] = header
    end
    f.cells = {}
    for i = 1, PAGE_SIZE do
        local cell = CreateFrame("Button", nil, f, "SecureActionButtonTemplate,BackdropTemplate")
        cell:SetAttribute("useOnKeyDown", false)
        cell:SetSize(38, 38)
        self:StorageSkin(cell, "slot")
        cell:RegisterForClicks("AnyUp", "AnyDown"); cell:RegisterForDrag("LeftButton")
        cell.icon = cell:CreateTexture(nil, "ARTWORK"); cell.icon:SetSize(34, 34); cell.icon:SetTexCoord(.07,.93,.07,.93); cell.icon:SetPoint("TOPLEFT", 2, -2)
        cell.count = label(cell, "", 0, -24, 36); cell.count:SetJustifyH("RIGHT"); FS:ApplyFont(cell.count,11,"OUTLINE")
        cell.marker = label(cell, "", 2, -2, 34)
        cell.cooldown = CreateFrame("Cooldown", nil, cell, "CooldownFrameTemplate")
        cell.cooldown:SetAllPoints(cell.icon); cell.cooldown:EnableMouse(false); cell.cooldown:Hide()
        cell.newLoot = label(cell, FS.L.M_BAGS_NEW, 2, -12, 34); cell.newLoot:SetTextColor(.99,.86,.54); cell.newLoot:Hide()
        cell:SetScript("PreClick", function(c) self:BindItemUse(c, c.row, "2") end)
        cell:HookScript("OnClick", function(c, mouse, down)
            if down or InCombatLockdown() then return end
            if not c.row then return end
            if mouse=="LeftButton" and self:TargetBagItem(c.row) then return end
            self.selected = c.row; self.status = nil; self.itemOptions = false; self.inspectOpen = false
            local rule = c.row.id and V:Settings().rules[c.row.id]
            f.keep:SetText(tostring(rule and rule.keep or 0)); f.target:SetText(tostring(rule and rule.target or 0))
            if CursorHasItem() then self:Action("pickup", c.row)
            elseif mouse == "RightButton" and not c.row.empty and not c.row.stock then
                local host=self:CustomBankHost()
                if host then
                    if self:Guard() and not CursorHasItem() then host:Transfer(c.row,false) end
                elseif MerchantFrame and MerchantFrame:IsShown() then self:Action("sell", c.row)
                else self:EquipBagItem(c.row); self:Refresh() end
            else
                self:Refresh()
            end
        end)
        cell:SetScript("OnDragStart", function(c) if c.row and not c.row.stock then self:Action("pickup", c.row) end end)
        cell:SetScript("OnReceiveDrag", function(c) if c.row and not c.row.stock then self:Action("pickup", c.row) end end)
        cell:SetScript("OnEnter", function(c)
            local row = c.row; if not row then return end
            self:StorageHighlight(c,c.fsStorageSelected,true)
            local wasNew = self:IsNewLoot(row)
            if wasNew then self:ReviewNewItem(row); c.newLoot:Hide() end
            GameTooltip:SetOwner(c, "ANCHOR_RIGHT")
            if row.link then GameTooltip:SetHyperlink(row.link) else GameTooltip:AddLine(row.name) end
            FS.modules.QoL:StackPrices(GameTooltip,row)
            if wasNew then GameTooltip:AddLine(FS.L.M_BAGS_NEW_ITEM, 0.25, 0.85, 1) end
            if row.id and FS.db.bags.favorites[row.id] then GameTooltip:AddLine(FS.L.M_BAGS_FAVORITE, 0.25, 0.82, 0.94) end
            if row.id and V:Settings().alwaysKeep[row.id] then GameTooltip:AddLine(FS.L.M_BAGS_ALWAYS_KEEP_2, 0.3, 0.8, 1)
            elseif row.reason then GameTooltip:AddLine(row.reason, 1, 0.85, 0.3) end
            local okProtect,protection=pcall(V.Protection,V,row)
            if okProtect and protection and protection~="" then GameTooltip:AddLine(FS.L.M_BAGS_PROTECTED..protection, 0.6, 0.9, 0.6) end
            if row.stock then GameTooltip:AddLine(FS.L.M_BAGS_HELD .. row.count .. FS.L.M_BAGS_RESERVED .. row.reserve .. FS.L.M_BAGS_MISSING .. row.missing) end
            if not row.empty and not row.stock then
                GameTooltip:AddLine(FS.L.M_BAGS_CLICK_TO_INSPECT_USE_ITEM_OPTIONS, 0.7, 0.85, 1)
                local hint=self:CustomBankHost()==FS.GuildBank and not FS.GuildBank:CanDeposit() and "Deposits are unavailable here."
                    or self:AtCustomBank() and "Right-click to deposit this stack in the selected bank."
                    or MerchantFrame and MerchantFrame:IsShown() and FS.L.M_BAGS_RIGHT_CLICK_TO_SELL_THE_ALLOWED or FS.L.M_BAGS_RIGHT_CLICK_TO_USE_THIS_ITEM
                GameTooltip:AddLine(hint,1,1,1)
            end
            GameTooltip:Show()
        end)
        cell:SetScript("OnLeave", function(c) self:StorageHighlight(c,c.fsStorageSelected); GameTooltip:Hide() end)
        f.cells[i] = cell
    end
    f.itemPanel = CreateFrame("Frame", nil, f, "BackdropTemplate")
    f.itemPanel:SetSize(320, 434)
    f.itemPanel:SetFrameLevel(f:GetFrameLevel() + 20); f.itemPanel:SetClampedToScreen(true); f.itemPanel:EnableMouse(true); self:StorageSkin(f.itemPanel, "panel")
    local itemBadge=FS.Eclipse:Icon(f.itemPanel,"Sliders",18); itemBadge:SetPoint("TOPLEFT",13,-12)
    local itemTitle=label(f.itemPanel, FS.L.M_BAGS_ITEM_OPTIONS_2, 40, -13, 184)
    itemTitle.fsFace=FS.boldFont; FS:ApplyFont(itemTitle,14,"")
    local itemBody=CreateFrame("Frame",nil,f.itemPanel,"BackdropTemplate")
    itemBody:SetFrameLevel(f.itemPanel:GetFrameLevel()); itemBody:SetPoint("TOPLEFT",10,-42)
    itemBody:SetSize(300,98); self:StorageSkin(itemBody,"section")
    button(f.itemPanel, FS.L.M_BAGS_CLOSE, 238, -8, 70, function() self.inspectOpen = false; self:Refresh() end)
    f.detail = label(itemBody, "", 8, -8, 284); f.detail:SetHeight(82); f.detail:SetJustifyV("TOP")
    f.basic = {}
    f.basic[1] = button(f.itemPanel, FS.L.M_BAGS_SELL_AS_JUNK, 12, -150, 140, function() self:Mark("junk") end)
    f.basic[2] = button(f.itemPanel, FS.L.M_BAGS_NEVER_SELL, 167, -150, 140, function() self:Mark("keep") end)
    f.use = button(f.itemPanel, FS.L.M_BAGS_USE_ITEM, 12, -187, 295, nil, true)
    f.use:SetScript("PreClick", function(control) self:BindItemUse(control, self.selected, "1") end)
    f.use:HookScript("OnClick", function(_, mouse, down)
        if not down and mouse == "LeftButton" then self:EquipBagItem(self.selected) end
    end)
    f.sell = button(f.itemPanel, FS.L.M_BAGS_SELL_ITEM_2, 12, -187, 295, function() self:Action("sell") end)
    f.itemMore = button(f.itemPanel, FS.L.M_BAGS_MORE_ITEM_OPTIONS, 12, -224, 295, function() self.itemOptions = not self.itemOptions; self:Refresh() end)
    f.advanced = {}
    f.advanced[1] = button(f.itemPanel, FS.L.M_BAGS_RESET_ITEM_RULES, 12, -263, 140, function() self:Mark("clear") end)
    f.advanced[2] = button(f.itemPanel, FS.L.M_BAGS_MOVE_ITEM, 167, -263, 140, function() self:Action("pickup") end)
    f.advanced[3] = label(f.itemPanel, FS.L.M_BAGS_ALWAYS_KEEP, 12, -305, 140)
    f.advanced[4] = label(f.itemPanel, FS.L.M_BAGS_BUY_UP_TO, 167, -305, 140)
    f.keep = edit(f.itemPanel, 17, -325, 130); f.keep:SetText("0")
    f.target = edit(f.itemPanel, 172, -325, 130); f.target:SetText("0")
    f.advanced[5], f.advanced[6] = f.keep, f.target
    f.advanced[7] = button(f.itemPanel, FS.L.M_BAGS_SAVE_QUANTITIES, 12, -362, 295, function() self:SaveStock(f.keep:GetText(), f.target:GetText()) end)
    f.assign = button(f.itemPanel, "", 12, -396, 295, function()
        local choices = { "Automatic" }; for _, name in ipairs(self.assignable) do choices[#choices + 1] = name end
        local id = self.selected and self.selected.id
        local current = id and FS.db.bags.categoryOverrides[id] or "Automatic"
        for i, name in ipairs(choices) do if name == current then self:AssignCategory(choices[i % #choices + 1]); break end end
    end)
    f.assign.help = FS.L.M_BAGS_CLICK_TO_CHOOSE_A_CATEGORY_FOR
    f.advanced[8] = f.assign
    f.favorite = button(f.itemPanel, "", 12, -434, 295, function() self:ToggleFavorite() end)
    f.favorite.help = FS.L.M_BAGS_SHOW_EVERY_COPY_OF_THIS_ITEM
    f.itemPanel:Hide()
    f.noResults = label(f, "", 12, -120, 536)
    f.merchantButtons = {}
    f.merchantButtons[1] = button(f, FS.L.M_BAGS_SELL_JUNK, 12, -150, 138, function() self:VendorAction("sell") end)
    f.repair = button(f, FS.L.M_BAGS_REPAIR_GEAR, 158, -150, 138, function() self:VendorAction("repair") end)
    f.merchantButtons[2] = f.repair
    f.merchantButtons[3] = button(f, FS.L.M_BAGS_BUY_SUPPLIES, 304, -150, 138, function() self:VendorAction("restock") end)
    f.stop = button(f, FS.L.M_BAGS_STOP, 450, -150, 98, function() V:StopTransactions(FS.L.M_BAGS_STOPPED_FROM_BAGS); self:Refresh() end)
    f.vendorInfo = label(f, "", 12, -185, 536)
    f.previous = button(f, FS.L.M_BAGS_PREVIOUS, 12, -150, 100, function() self.page = math.max(1, self.page - 1); self:RefreshDisplay() end)
    f.pages = label(f, "", 125, -155, 260); f.pages:SetJustifyH("CENTER")
    f.next = button(f, FS.L.M_BAGS_NEXT, 448, -150, 100, function() self.page = self.page + 1; self:RefreshDisplay() end)
    local coin=FS.Eclipse:Icon(f,"Coin",16); coin:SetPoint("BOTTOMRIGHT",-14,11)
    local slots=FS.Eclipse:Icon(f,"Grid",16); slots:SetPoint("BOTTOMLEFT",14,11)
    f.summary = label(f, "", 12, -190, 310)
    f.money = label(f, "", 330, -190, 218); f.money:SetJustifyH("RIGHT")
    f.status = label(f, "", 12, -213, 536); f.status:SetHeight(32)
    f.inspectItem = button(f, FS.L.M_BAGS_ITEM_OPTIONS, 0, 0, 124, function() self.inspectOpen=not self.inspectOpen; self:Refresh() end)
    self:CreateStorageColumns(f,function() self.quantitySort=false; self.page=1; self:RefreshDisplay() end,
        function() self.quantitySort=true; self.page=1; self:RefreshDisplay() end)
    UISpecialFrames[#UISpecialFrames + 1] = "ForeverSuiteBagsWindow"
    self:CreateSidebar(f)
    f:Hide(); if FS.Layout then FS.Layout:Register("Bags",f,"Inventory") end; return f
end
function B:RefreshStorageFilters(f)
    for i, category in ipairs(self.categories) do
        if not f.categories[i] then
            f.categories[i] = button(f.filterMenu, "", 12 + ((i - 1) % 2) * 234, -12 - math.floor((i - 1) / 2) * 34, 216, function()
                self:SelectView("categories", self.categories[i])
                f.filterMenu:Hide()
            end)
        end
        f.categories[i]:SetText(categoryNames[category] or category)
        f.categories[i]:Show()
        self:StorageHighlight(f.categories[i], FS.db.bags.category == category)
    end
    for i=#self.categories+1,#f.categories do f.categories[i]:Hide() end
    f.filterMenu:SetHeight(24 + math.ceil(#self.categories / 2) * 34)
end
function B:Refresh(sharedPlan)
    if InCombatLockdown() then return end
    local f = self.window; if not f or not f:IsShown() then return end
    self:NormalizeSettings()
    local view = self:BuildView(sharedPlan); self.view = view
    local plan = view.plan
    f.noResults:SetShown(#view.rows == 0)
    f.noResults:SetText(self.search ~= "" and FS.L.M_BAGS_NO_ITEMS_FOUND_TRY_A_DIFFERENT or FS.db.bags.category == "Stock"
        and FS.L.M_BAGS_NO_SHOPPING_GOALS_YET_SELECT_AN
        or FS.db.bags.category == "All" and FS.L.M_BAGS_YOUR_BAGS_ARE_EMPTY or FS.L.M_BAGS_NO_ITEMS_IN_THIS_CATEGORY)
    local merchant = V.merchantOpen and MerchantFrame and MerchantFrame:IsShown() and V:Settings().enabled
    f.summary:SetText(view.free..FS.L.M_BAGS_FREE_SLOTS..(view.capacity-view.free).." / "..view.capacity..FS.L.M_BAGS_USED)
    f.filter:SetText(categoryNames[FS.db.bags.category] or FS.db.bags.category)
    self:RefreshSidebar(view)
    self:StorageUsage(f,view)
    self:RefreshOptions()
    local layouts = self:Layout(view)
    local pages = #layouts; self.page = math.max(1, math.min(self.page, pages))
    local layout = layouts[self.page]
    local width, height = self:StorageWidth(), FS.db.bags.height
    local metrics=self.textLayout or {}
    height=metrics.viewportHeight or height
    f:SetSize(width, height)
    local contentX, contentWidth = metrics.contentX or 212, metrics.contentWidth or width-224
    local contentTop=metrics.contentTop or 100
    local function place(control, x, y) control:ClearAllPoints(); control:SetPoint("TOPLEFT", x, -y) end
    local fontSize=metrics.fontSize or 14
    local H=FS.HUD
    local footer = height - math.max(35,fontSize+18)
    local navY=footer-math.max(38,fontSize+20)
    local inspectY=navY-math.max(34,fontSize+14)
    local navWidth=math.max(100,fontSize*5)
    for _,control in ipairs({f.previous,f.next}) do
        control:SetWidth(navWidth); control:SetHeight(math.max(26,fontSize+12))
        H:TextHeight(control.caption,navWidth-14,1)
    end
    place(f.previous,14,navY); place(f.next,width-navWidth-14,navY)
    f.pages:SetText(FS.L.M_BAGS_PAGE_2 .. self.page .. " of " .. pages)
    local pageHeight=H:TextHeight(f.pages,width-2*(navWidth+23),1)
    place(f.pages,navWidth+23,navY+(f.previous:GetHeight()-pageHeight)/2)
    place(f.summary,36,footer+8); H:TextHeight(f.summary,width*.5-96,1)
    place(f.money,width*.5+63,footer+8); H:TextHeight(f.money,width*.5-99,1)
    self:StorageBand(f,footer,inspectY-5)
    f.itemPanel:ClearAllPoints(); f.itemPanel:SetPoint("TOPRIGHT",f,"TOPRIGHT",-14,-contentTop)
    if merchant then
        local vendorY = inspectY-52
        local buttonWidth = math.floor((width-126) / 3) - 8
        for i, control in ipairs(f.merchantButtons) do place(control,14+(i-1)*(buttonWidth+8),vendorY); control:SetWidth(buttonWidth) end
        place(f.stop, width - 100, vendorY); f.stop:SetWidth(88)
        place(f.vendorInfo,14,vendorY+29); f.vendorInfo:SetWidth(width-28)
    end
    local bank=self:CustomBankHost()
    local detailButton=math.max(124,math.ceil(fontSize*6.6))
    f.inspectItem:SetWidth(detailButton); H:TextHeight(f.inspectItem.caption,detailButton-14,1)
    f.inspectItem:SetHeight(math.max(26,fontSize+10))
    place(f.inspectItem,width-14-detailButton,inspectY)
    place(f.status,14,inspectY+4); H:TextHeight(f.status,width-detailButton-37,1)
    f.status:Show()
    local paired=bank and bank.window and bank.window:IsShown()
    local combined=paired and width+bank.window:GetWidth()+12 or width
    f.resize:SetShown(not f.fsEmbeddedInConfig)
    if f.fsEmbeddedInConfig then FS:FitDockedTool(f)
    else f:SetScale(math.max(0.42, math.min(FS.db.bags.scale, (UIParent:GetWidth() - 32) / combined, (UIParent:GetHeight() - 32) / height))) end
    self:DrawStorageSections(f,layout,contentX,contentTop)
    if #layout.headers>0 then f.noResults:Hide() end
    f.money:SetText(V:Money(GetMoney()))
    for i, header in ipairs(f.headers) do
        local entry = layout.headers[i]
        if entry then
            local headerWidth=entry.width or contentWidth
            header:ClearAllPoints(); header:SetPoint("TOPLEFT", contentX+(entry.x or 0), -contentTop - entry.y)
            header:SetWidth(headerWidth); header:SetHeight((metrics.headerHeight or 26)-6); header.caption:SetWidth(headerWidth - 20)
            local satchel=type(entry.category)=="number"
            header:SetEnabled(satchel and self.search=="" and FS.db.bags.category=="All")
            header.category = entry.category
            header:SetText(entry.label)
            self:StorageGroupHeader(header,satchel,entry.collapsed,entry)
            header:Show()
        else header:Hide() end
    end
    f.noResults:ClearAllPoints(); f.noResults:SetPoint("TOPLEFT", contentX, -contentTop-30); f.noResults:SetWidth(contentWidth)
    if FS.db.bags.viewMode == "recent" and FS.db.bags.category == "All" then
        f.noResults:SetShown(#self:RecentRows(view) == 0); f.noResults:SetText(FS.L.M_BAGS_NEWLY_RECEIVED_ITEMS_APPEAR_HERE_FOR)
    end
    f.pages:SetShown(pages > 1); f.previous:SetShown(pages > 1); f.next:SetShown(pages > 1)
    f.previous:SetEnabled(self.page>1); f.next:SetEnabled(self.page<pages)
    local list = self:StorageLayout()=="Ledger"
    for i, cell in ipairs(f.cells) do
        local entry = layout.cells[i]; local row = entry and entry.row; cell.row = row
        self:StorageFavorite(cell,row)
        self:BindItemUse(cell, row, "2"); self:UpdateCellExtras(cell, row)
        if entry then
            cell:ClearAllPoints(); cell:SetPoint("TOPLEFT", contentX + entry.x, -contentTop - entry.y)
            self:StorageCellGeometry(cell, row, list, contentWidth, metrics.slotSize or 38, false)
        end
        if row then
            local selected = self.selected and ((row.stock and self.selected.stock and row.id == self.selected.id)
                or (row.bag and row.bag == self.selected.bag and row.slot == self.selected.slot))
            self:StorageHighlight(cell, selected,cell.fsStorageHover)
            cell.icon:SetTexture(row.icon or (row.stock and 134400 or nil)); cell.count:SetText(row.count and (list or row.count > 1) and row.count or "")
            local keep = row.id and V:Settings().alwaysKeep[row.id]
            cell.marker:SetText(row.empty and "" or row.stock and ("+" .. row.missing) or keep and "K"
                or (row.sellCount or 0)>0 and "$" or "")
            self:StorageTile(cell,row,keep)
            V:ApplyGlow(cell, row.stock and nil or row.empty and nil or row)
            cell:Show()
        else cell.fsStorageHover=nil; V:ApplyGlow(cell, nil); cell:Hide() end
    end
    f.repair:SetText(V.repairConfirmation and FS.L.M_BAGS_CONFIRM_REPAIR or FS.L.WORD_REPAIR_GEAR)
    local restock = V:RestockPlan()
    local quote = V:RepairQuote()
    f.vendorInfo:SetText(merchant and (V.status or self.status or (FS.L.M_BAGS_JUNK_WORTH .. V:Money(plan.value) .. FS.L.M_BAGS_REVIEW_BEFORE_SELLING)) or "")
    f.vendorInfo:SetShown(merchant)
    for _, control in ipairs(f.merchantButtons) do control:SetShown(merchant) end
    f.stop:SetShown(merchant and V.busy)
    f.merchantButtons[1]:SetEnabled(plan.units > 0 and not V.busy)
    f.repair:SetEnabled(quote ~= nil and not V.busy)
    f.merchantButtons[3]:SetEnabled(#restock.items > 0 and not V.busy)
    self:RefreshSettings()
    self:RefreshTools()
    local s = self.selected
    local current = self:CurrentItem()
    if s and not s.empty and not s.stock and not current then self.selected = nil; s = nil end
    local selected = s and s.id ~= nil
    f.inspectItem:SetShown(not not selected)
    f.inspectItem:SetEnabled(not not selected)
    self:BindItemUse(f.use, s, "1")
    f.favorite:SetShown(selected)
    f.favorite:SetText(selected and FS.db.bags.favorites[s.id] and FS.L.M_BAGS_REMOVE_FAVORITE or FS.L.M_BAGS_ADD_TO_FAVORITES)
    f.favorite:ClearAllPoints(); f.favorite:SetPoint("TOPLEFT", 12, selected and (self.itemOptions or s.stock) and -434 or -264)
    f.itemPanel:SetShown(not not (selected and self.inspectOpen))
    f.itemPanel:SetHeight(selected and (self.itemOptions or s.stock) and 470 or 302)
    for _, control in ipairs(f.basic) do control:SetShown(selected and not s.stock) end
    f.use:SetShown(selected and not s.stock and not merchant and not self:AtCustomBank())
    f.sell:SetShown(selected and not s.stock and merchant)
    f.itemMore:SetShown(selected)
    local advanced = selected and (self.itemOptions or s.stock)
    for _, control in ipairs(f.advanced) do control:SetShown(advanced) end
    local assigned = s and s.id and FS.db.bags.categoryOverrides[s.id] or "Automatic"
    f.assign:SetText(FS.L.M_BAGS_CATEGORY_2 .. (categoryNames[assigned] or assigned))
    if selected then
        local rule = V:Settings().rules[s.id]
        local held = plan.totals[s.id] or 0
        local planned = current and plan.bySlot[current.bag .. ":" .. current.slot]
        local state = FS.L.M_BAGS_NOT_MARKED_FOR_SALE
        if V:Settings().alwaysKeep[s.id] then state = FS.L.M_BAGS_NEVER_SOLD_BY_FOREVERSUITE
        elseif planned and planned.protection then state = FS.L.M_BAGS_PROTECTED .. planned.protection
        elseif planned and planned.sellCount > 0 then state = FS.L.M_BAGS_CAN_SELL .. planned.sellCount .. FS.L.M_BAGS_FROM_THIS_STACK
        elseif planned and planned.junk then state = FS.L.M_BAGS_KEPT_FOR_YOUR_SAVED_QUANTITY end
        if merchant and current and not (planned and planned.protection) then
            local eligible=V:AvailableSale(current,true)
            if eligible then state=FS.L.M_BAGS_SELL_ITEM..eligible.sellCount..FS.L.M_BAGS_FROM_THIS_STACK_NO_JUNK_MARKING end
        end
        f.detail:SetText(s.name .. FS.L.M_BAGS_NYOU_HAVE .. held .. FS.L.M_BAGS_IN_YOUR_BAGS_N_N .. (s.stock and (FS.L.M_BAGS_BUY .. math.max(0, (rule and rule.target or 0) - held) .. FS.L.M_BAGS_MORE_TO_REACH_YOUR_SHOPPING_GOAL) or self.status or (V.busy and V.status) or state))
    else f.detail:SetText(FS.L.M_BAGS_CLICK_AN_ITEM_TO_SEE_WHAT) end
    local caption=FS.L.M_BAGS_SELECT_AN_ITEM_TO_SEE_ITS
    if selected then
        local kind=s.stock and FS.L.M_BAGS_SHOPPING_LIST or self:Category(s)
        local location=s.bag and self:StorageBagName(s.bag) or "Inventory"
        caption=string.format("%s  ×%d  ·  %s  ·  %s",s.name,s.count or 1,categoryNames[kind] or kind,location)
    end
    f.status:SetText(self.status or caption)
    if f.fsEmbeddedInConfig then return end
    if paired then bank:FitBank()
    elseif FS.GamePanels.active then FS.GamePanels:PairBags(FS.GamePanels.active)
    elseif FS.modules.Character:IsOpen() then FS.modules.Character:FitWithBags() end

end

function B:VendorAction(action)
    self.status = nil
    if not self:Guard() or not V:CanTransact() then
        self.status = self.status or FS.L.M_BAGS_VISIT_A_MERCHANT_WITH_AN_EMPTY_2; self:Refresh(); return
    end
    self.status = nil
    if action == "sell" then V:ReviewSales()
    elseif action == "restock" then V:StartRestock()
    elseif action == "repair" then V:TryRepair(V.repairConfirmation ~= nil) end
    self:Refresh()
end

function B:CreateSettings(host)
    host = host or self.window
    local f = CreateFrame("Frame", nil, host, "BackdropTemplate")
    host.settings = f; f.module = "Bags"; f.advanced = false
    f:SetSize(892, 420); f:SetPoint("TOPLEFT", 24, FS.settingsTop); f:SetFrameLevel(host:GetFrameLevel() + 30)
    f:EnableMouse(true); self:StorageSkin(f,"panel")
    f.title = label(f, "", 260, -20, 490)
    f.back = button(f, host == FS.window and FS.L.M_BAGS_BACK_TO_CONTROL_CENTER or FS.L.M_BAGS_BACK_TO_BAGS, 20, -12, 220, function() f:Hide() end)
    f.description = label(f, "", 20, -55, 850)
    f.highlightHeading = label(f, FS.L.M_BAGS_JUNK_HIGHLIGHTS, 20, -75, 850)
    f.openingHeading = label(f, FS.L.M_BAGS_BAG_OPENING_AND_DISPLAY, 20, -210, 850)
    f.mode = button(f, "", 20, -105, 400, function()
        if not FS.Beginner:Allowed() then return end
        V:SetMode(({ manual = "auto", auto = "custom", custom = "manual" })[V:Settings().mode])
    end)
    f.mode.help = FS.L.M_BAGS_MANUAL_CLICK_SELL_JUNK_YOURSELF_AUTO
    f.modeHint = label(f, FS.L.M_BAGS_CHOOSE_HOW_JUNK_IS_SOLD_HOVER, 450, -112, 420)
    f.source = button(f, "", 310, -55, 270, function()
        if not FS.Beginner:Allowed() then return end
        V:Settings().repairSource = ({ personal = "guild", guild = "guildFirst", guildFirst = "personal" })[V:Settings().repairSource]; V:SettingsChanged()
    end)
    f.source.help = FS.L.M_BAGS_CHOOSE_PERSONAL_MONEY_GUILD_MONEY_ONLY
    f.color = button(f, "", 600, -55, 270, function()
        if not FS.Beginner:Allowed() then return end
        V:Settings().glow.color = ({ green = "gold", gold = "cyan", cyan = "green" })[V:Settings().glow.color]; V:SettingsChanged()
    end)
    f.toggles = {}
    local choices = {
        { "includeGray", FS.L.M_BAGS_SELL_GRAY_JUNK, FS.L.M_BAGS_GRAY_QUALITY_ITEMS_ARE_MARKED_AS },
        { "protectRare", FS.L.M_BAGS_PROTECT_VALUABLE_GEAR, FS.L.M_BAGS_RARE_AND_HIGHER_QUALITY_ITEMS_CANNOT },
        { "autoRepair", FS.L.M_BAGS_REPAIR_AUTOMATICALLY, FS.L.M_BAGS_REPAIR_AT_MERCHANTS_WITHIN_YOUR_CHOSEN },
        { "autoRestock", FS.L.M_BAGS_BUY_SUPPLIES_AUTOMATICALLY, FS.L.M_BAGS_BUY_MISSING_SHOPPING_LIST_ITEMS_WITHIN },
        { "confirmRepair", FS.L.M_BAGS_CONFIRM_EXPENSIVE_REPAIRS, FS.L.M_BAGS_ASK_BEFORE_REPAIRS_THAT_EXCEED_YOUR },
        { "report", FS.L.M_BAGS_SHOW_SALE_REPORTS, FS.L.M_BAGS_SHOW_A_SHORT_REPORT_AFTER_EACH },
        { "showPanel", FS.L.M_BAGS_SHOW_VENDOR_WINDOW, FS.L.M_BAGS_OPEN_VENDOR_IF_BAGS_STAYS_CLOSED },
        { "glow.enabled", FS.L.M_BAGS_HIGHLIGHT_JUNK, FS.L.M_BAGS_ITEMS_THAT_CAN_BE_SOLD_GET },
        { "glow.pulse", FS.L.M_BAGS_ANIMATE_THE_HIGHLIGHT, FS.L.M_BAGS_MAKE_THE_JUNK_BORDER_PULSE_GENTLY },
        { "bags.openAtMerchant", FS.L.M_BAGS_OPEN_BAGS_AT_MERCHANTS, FS.L.M_BAGS_OPEN_YOUR_BAGS_WHEN_YOU_SPEAK },
        { "bags.replaceNative", FS.L.M_BAGS_USE_FOREVERSUITE_BAGS, FS.L.M_BAGS_YOUR_USUAL_BAG_KEY_OPENS_THE },
        { "bags.showCooldowns", FS.L.M_BAGS_SHOW_ITEM_COOLDOWNS, FS.L.M_BAGS_SHOW_REMAINING_COOLDOWNS_ON_HEARTHSTONE_POTIONS },
        { "bags.showNewLoot", FS.L.M_BAGS_MARK_NEW_LOOT, FS.L.M_BAGS_NEW_ITEMS_SHOW_NEW_UNTIL_YOU },
        { "bags.showEmpty", FS.L.M_BAGS_SHOW_EMPTY_SPACES, FS.L.M_BAGS_SHOW_UNUSED_BAG_SPACES_SO_YOU },
    }
    for _, choice in ipairs(choices) do
        local key, title = choice[1], choice[2]
        local control = button(f, "", 20, -100, 400, function()
            if not FS.Beginner:Allowed() then return end
            local db, field = V:Settings(), key
            if string.sub(key, 1, 5) == "glow." then db, field = db.glow, string.sub(key, 6)
            elseif string.sub(key, 1, 5) == "bags." then db, field = FS.db.bags, string.sub(key, 6) end
            local owner=db==FS.db.bags and "Bags" or "Vendor"
            if db~=V:Settings().glow and FS.Compatibility:ToggleWindowOption(owner,field) then return end
            db[field] = not db[field]; V:SettingsChanged()
        end)
        control.help = choice[3]
        local explanation = label(f, choice[3], 20, -135, 400); explanation:SetHeight(28)
        f.toggles[#f.toggles + 1] = { control = control, key = key, text = title, explanation = explanation }
    end
    f.fields, f.fieldLabels = {}, {}
    for i, data in ipairs({ { "repairLimit", FS.L.M_BAGS_REPAIR_LIMIT_IN_GOLD_0_NO }, { "restockBudget", FS.L.M_BAGS_SHOPPING_BUDGET_IN_GOLD }, { "moneyReserve", FS.L.M_BAGS_GOLD_TO_KEEP_IN_YOUR_POCKET } }) do
        local x = 20 + (i - 1) * 290
        f.fieldLabels[data[1]] = label(f, data[2], x, -255, 270)
        f.fields[data[1]] = edit(f, x, -278, 270)
    end
    f.intensityLabel = label(f, FS.L.M_BAGS_HIGHLIGHT_BRIGHTNESS_0_1_1, 20, -255, 270)
    f.intensity = edit(f, 20, -278, 270)
    -- Both modules share this form. Ignore edits in the hidden half.
    function f:HasPendingEdits()
        if not self.advanced then return false end
        local db=V:Settings()
        if self.module=="Bags" then return tonumber(self.intensity:GetText())~=db.glow.intensity end
        for key,box in pairs(self.fields) do
            local amount=tonumber(box:GetText())
            if not amount or math.floor(amount*10000+.5)~=db[key] then return true end
        end
        return false
    end
    f.save = button(f, FS.L.M_BAGS_SAVE_ADVANCED_SETTINGS, 310, -335, 560, function()
        if not FS.Beginner:Allowed() then return end
        local values = {}
        if f.module == "Vendor" then
            for key, box in pairs(f.fields) do
                local amount = V:ValidNumber(tonumber(box:GetText()), 0, 1000000)
                if not amount then f.feedback:SetText(FS.L.M_BAGS_ENTER_A_GOLD_AMOUNT_FROM_0); return end
                values[key] = math.floor(amount * 10000 + 0.5)
            end
        end
        local intensity = f.module == "Bags" and V:ValidNumber(tonumber(f.intensity:GetText()), 0.1, 1) or V:Settings().glow.intensity
        if not intensity then f.feedback:SetText(FS.L.M_BAGS_BRIGHTNESS_MUST_BE_BETWEEN_0_1); return end
        for key, amount in pairs(values) do V:Settings()[key] = amount end
        V:Settings().glow.intensity = intensity; V:SettingsChanged()
        f.feedback:SetText(FS.L.M_BAGS_SETTINGS_SAVED)
    end)
    f.more = button(f, FS.L.M_BAGS_ADVANCED_SETTINGS, 20, -335, 270, function()
        f.advanced = not f.advanced; self:RefreshSettings(false, f)
    end)
    f.feedback = label(f, "", 20, -391, 850)
    f:Hide(); self:RefreshSettings(true, f); return f
end

function B:RefreshSettings(force, panel)
    local f = panel or (self.window and self.window.settings)
    if not f or (not force and not f:IsShown()) then return end
    local db, advanced, vendor = V:Settings(), f.advanced, f.module == "Vendor"
    if not f.fsEmbeddedInConfig then f:SetBackdropBorderColor(unpack(FS.Themes:Palette().border)) end
    f.title:SetText(vendor and FS.L.M_BAGS_VENDOR_SETTINGS or FS.L.M_BAGS_BAG_SETTINGS)
    f.description:SetText(advanced and FS.L.M_BAGS_ADVANCED_OPTIONS_HOVER_OVER_A_BUTTON or vendor
        and FS.L.M_BAGS_CHOOSE_WHAT_YOU_SELL_AND_WHETHER
        or FS.L.M_BAGS_YOUR_ITEMS_ORGANIZE_AUTOMATICALLY_CHOOSE_HOW)
    f.description:SetShown(not advanced)
    f.mode:SetText((FS.L.M_BAGS_JUNK_SELLING:gsub(":%s*$","")))
    f.mode:SetShown(vendor); f.mode:ClearAllPoints(); f.mode:SetPoint("TOPLEFT", 20, advanced and -55 or -105); f.mode:SetWidth(advanced and 270 or 400)
    FS.Eclipse:Value(f.mode,({manual="Manual",auto=FS.L.M_BAGS_AUTO_GRAY_JUNK,custom=FS.L.M_BAGS_CUSTOM_JUNK})[db.mode])
    f.modeHint:SetShown(vendor and not advanced)
    f.source:SetText((FS.L.M_BAGS_REPAIR_MONEY:gsub(":%s*$",""))); f.source:SetShown(vendor and advanced)
    FS.Eclipse:Value(f.source,({personal="Personal",guild=FS.L.M_BAGS_GUILD_ONLY,guildFirst=FS.L.M_BAGS_GUILD_FIRST})[db.repairSource])
    f.color:SetText((FS.L.M_BAGS_HIGHLIGHT_COLOR:gsub(":%s*$",""))); f.color:SetShown(not vendor and advanced)
    FS.Eclipse:Value(f.color,db.glow.color)
    f.highlightHeading:SetShown(advanced and not vendor)
    f.openingHeading:SetShown(advanced and not vendor)
    if advanced and not vendor then
        f.color:ClearAllPoints(); f.color:SetPoint("TOPLEFT", 20, -136)
        f.intensityLabel:ClearAllPoints(); f.intensityLabel:SetPoint("TOPLEFT", 310, -140)
        f.intensity:ClearAllPoints(); f.intensity:SetPoint("TOPLEFT", 310, -166)
    end
    local basic = vendor and { includeGray = true, protectRare = true, autoRepair = true, autoRestock = true }
        or { ["bags.openAtMerchant"] = true, ["bags.replaceNative"] = true, ["bags.showEmpty"] = true, ["glow.enabled"] = true }
    local index = 0
    for _, entry in ipairs(f.toggles) do
        local value = db[entry.key]
        local bagOption = string.sub(entry.key, 1, 5) == "bags." or string.sub(entry.key, 1, 5) == "glow."
        if string.sub(entry.key, 1, 5) == "glow." then value = db.glow[string.sub(entry.key, 6)]
        elseif string.sub(entry.key, 1, 5) == "bags." then
            local key=string.sub(entry.key,6)
            value=FS.Compatibility:WindowOption("Bags",key,FS.db.bags[key])
        else value=FS.Compatibility:WindowOption("Vendor",entry.key,value) end
        local show = advanced and (vendor ~= bagOption) or not advanced and basic[entry.key]
        entry.control:SetShown(show); entry.explanation:SetShown(show and not advanced)
        entry.control:SetText(entry.text)
        if show then
            index = index + 1
            local x = advanced and (20 + ((index - 1) % 3) * 290) or (20 + ((index - 1) % 2) * 430)
            local y = advanced and (-100 - math.floor((index - 1) / 3) * 36) or ((vendor and -155 or -105) - math.floor((index - 1) / 2) * 76)
            if advanced and not vendor then
                local positions = {
                    ["glow.enabled"] = {20, -100}, ["glow.pulse"] = {310, -100},
                    ["bags.openAtMerchant"] = {20, -236}, ["bags.replaceNative"] = {310, -236},
                    ["bags.showEmpty"] = {600, -236},
                    ["bags.showCooldowns"] = {20, -272}, ["bags.showNewLoot"] = {310, -272},
                }
                local position = positions[entry.key]
                if position then x, y = position[1], position[2] end
            end
            entry.control:ClearAllPoints(); entry.control:SetPoint("TOPLEFT", x, y); entry.control:SetWidth(advanced and 270 or 400)
            FS.Eclipse:Toggle(entry.control,value==true)
            entry.explanation:ClearAllPoints(); entry.explanation:SetPoint("TOPLEFT", x, y - 35)
        end
    end
    for key, box in pairs(f.fields) do box:SetShown(advanced and vendor); f.fieldLabels[key]:SetShown(advanced and vendor) end
    f.intensity:SetShown(advanced and not vendor); f.intensityLabel:SetShown(advanced and not vendor)
    f.save:SetShown(advanced)
    f.more:SetShown(not f.fsEmbeddedInConfig)
    f.more:SetText(advanced and FS.L.M_BAGS_BACK_TO_SIMPLE_SETTINGS or FS.L.M_BAGS_ADVANCED_SETTINGS)
    if force then
        for key, box in pairs(f.fields) do box:SetText(tostring(db[key] / 10000)) end
        f.intensity:SetText(tostring(db.glow.intensity)); f.feedback:SetText(FS.L.M_BAGS_CHANGES_ARE_SAVED_AUTOMATICALLY_ADVANCED_TEXT)
    end
    if f.fsSettingsBound then FS:ThemeSettings(f,f.fsSettingsName) end
end

function B:ShowTools()
    local f = self.window.tools
    if not f then
        f = CreateFrame("Frame", nil, self.window, "BackdropTemplate")
        self.window.tools = f
        f:SetSize(536, 420); f:SetPoint("BOTTOMLEFT", self.window, "BOTTOMLEFT", 12, 34); f:SetClampedToScreen(true); f:SetFrameLevel(self.window:GetFrameLevel() + 30)
        f:EnableMouse(true); self:StorageSkin(f,"panel"); f.tab = "Buyback"; f.page = 1
        local heading=label(f, FS.L.M_BAGS_INVENTORY_TOOLS, 18, -14, 326)
        heading.fsFace=FS.boldFont; FS:ApplyFont(heading,18)
        button(f, FS.L.M_BAGS_BACK_TO_BAGS, 374, -12, 150, function() f:Hide() end)
        f.buyback=button(f, FS.L.M_BAGS_BUYBACK, 20, -50, 150, function() f.tab = "Buyback"; f.page = 1; self:RefreshTools() end)
        f.history=button(f, FS.L.M_BAGS_HISTORY, 180, -50, 150, function() f.tab = "History"; f.page = 1; self:RefreshTools() end)
        button(f, "Review bags", 340, -50, 174, function()
            if InCombatLockdown() then return end
            f:Hide(); FS.modules.Workbench:Choose(FS.InventoryReview.view)
        end)
        f.rows = {}
        for i = 1, 7 do
            local row = { text = label(f, "", 12, -88 - (i - 1) * 41, 362) }
            row.text:SetHeight(38); row.text:SetJustifyV("TOP")
            row.buy = button(f, FS.L.M_BAGS_BUY_BACK, 384, -88 - (i - 1) * 41, 140, function()
                if row.item and self:Guard() and V:CanTransact() then self.status = nil; V:BuyBack(row.item)
                else self.status = FS.L.M_BAGS_VISIT_A_MERCHANT_TO_BUY_THIS; self:Refresh() end
            end)
            f.rows[i] = row
        end
        button(f, FS.L.M_BAGS_PREVIOUS, 20, -377, 150, function() f.page = math.max(1, f.page - 1); self:RefreshTools() end)
        f.pages = label(f, "", 184, -385, 185)
        button(f, FS.L.M_BAGS_NEXT, 374, -377, 150, function() f.page = f.page + 1; self:RefreshTools() end)
    end
    if self.window.settings then self.window.settings:Hide() end
    f:Show(); self:RefreshTools()
end
function B:RefreshTools()
    local f = self.window and self.window.tools
    if not f or not f:IsShown() then return end
    self:StorageHighlight(f.buyback,f.tab=="Buyback")
    self:StorageHighlight(f.history,f.tab=="History")
    local entries = f.tab == "Buyback" and V:BuybackList() or V:Settings().history
    local pages = math.max(1, math.ceil(#entries / 7)); f.page = math.min(f.page, pages)
    f.pages:SetText(f.tab .. FS.L.M_BAGS_PAGE .. f.page .. " / " .. pages)
    for i, row in ipairs(f.rows) do
        local entry = entries[(f.page - 1) * 7 + i]; row.item = nil
        row.buy:Hide()
        if entry then
            if f.tab == "Buyback" then
                row.text:SetText(entry.name .. " x" .. entry.count .. " | " .. V:Money(entry.price))
                row.item = entry; row.buy:Show()
            else row.text:SetText(entry.date .. " | " .. entry.text) end
            row.text:Show()
        elseif i == 1 and #entries == 0 then
            row.text:SetText(f.tab == "Buyback" and FS.L.M_BAGS_NO_BUYBACK_ITEMS_AVAILABLE_VISIT_A or FS.L.M_BAGS_NO_COMPLETED_VISITS_YET); row.text:Show()
        else row.text:Hide() end
    end
end

function B:CreateOptions()
    local f = self.window
    local panel = CreateFrame("Frame", nil, f, "BackdropTemplate")
    f.options = panel
    panel:SetSize(380, 486); panel:SetPoint("TOPRIGHT", f.more, "BOTTOMRIGHT", 0, -4); panel:SetClampedToScreen(true)
    panel:SetFrameLevel(f:GetFrameLevel() + 30); panel:EnableMouse(true); self:StorageSkin(panel, "panel")
    local heading=label(panel, FS.L.M_BAGS_MORE_BAG_OPTIONS, 20, -15, 340)
    heading.fsFace=FS.boldFont; FS:ApplyFont(heading,17)
    f.sort = button(panel, "", 20, -50, 340, function()
        for i, value in ipairs(self.sorts) do if value == FS.db.bags.sort then FS.db.bags.sort = self.sorts[i % #self.sorts + 1]; break end end
        self.page = 1; self:Refresh()
    end)
    f.sort.help = FS.L.M_BAGS_CLICK_TO_CHANGE_THE_ORDER_INSIDE
    f.empty = button(panel, "", 20, -88, 340, function()
        FS.db.bags.showEmpty = not FS.db.bags.showEmpty; self.page = 1; self:Refresh()
    end)
    f.empty.help = FS.L.M_BAGS_SHOW_EMPTY_SPACES_IF_YOU_WANT
    button(panel, FS.L.M_BAGS_SHOPPING_LIST, 20, -126, 340, function()
        FS.db.bags.category = "Stock"; self.page = 1; self.selected = nil; panel:Hide(); self:Refresh()
    end).help = FS.L.M_BAGS_SEE_SAVED_SUPPLY_GOALS_AND_HOW
    button(panel, FS.L.M_BAGS_BUYBACK_HISTORY, 20, -164, 340, function() panel:Hide(); self:ShowTools() end).help = FS.L.M_BAGS_BUY_BACK_AN_ITEM_AT_A
    button(panel, FS.L.M_BAGS_SETTINGS, 20, -202, 340, function() FS.Beginner:ShowModule("Bags") end)
    f.size = button(panel, "", 20, -240, 340, function()
        local sizes = { 0.7, 0.85, 1, 1.15 }
        local current = FS.db.bags.scale
        local nextSize = sizes[1]
        for _, value in ipairs(sizes) do if value > current + 0.001 then nextSize = value; break end end
        FS.db.bags.scale = nextSize; self:Refresh()
    end)
    f.size.help = FS.L.M_BAGS_CLICK_TO_CHOOSE_70_85_100
    f.resetPosition=button(panel, FS.L.M_BAGS_RESET_POSITION, 20, -278, 340, function()
        if f.fsEmbeddedInConfig or InCombatLockdown() then return end
        FS.db.bags.x, FS.db.bags.y = 0, 0
        f:ClearAllPoints(); f:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -30, 90)
    end)
    f.resetPosition.help=FS.L.M_BAGS_RETURN_YOUR_INVENTORY_TO_THE_BOTTOM
    f.layoutChoice = button(panel, "", 20, -316, 340, function() self:ChooseStorageLayout(f,f.layoutPicker) end)
    button(panel, FS.L.M_BAGS_ADD_CATEGORY, 20, -354, 340, function()
        panel:Hide(); f.categoryDialog:Show(); f.categoryName:SetFocus()
    end)
    f.recentOption = button(panel, FS.L.M_BAGS_RECENT_ITEMS_2, 20, -392, 340, function()
        panel:Hide(); self:SelectView(FS.db.bags.viewMode=="recent" and "categories" or "recent","All")
    end)
    button(panel, FS.L.M_BAGS_CONTROL_CENTER, 20, -430, 340, function()
        if f.fsEmbeddedInConfig then FS:ClearEmbedded(true) else FS:ShowConfig() end
    end)
    panel:Hide(); self:RefreshOptions()
end
function B:RefreshOptions()
    local f = self.window
    if not f or not f.options then return end
    f.size:SetEnabled(not f.fsEmbeddedInConfig)
    f.resetPosition:SetEnabled(not f.fsEmbeddedInConfig)
    local names = { category = "Automatic", name = "Name", value = FS.L.M_BAGS_VENDOR_VALUE, bag = FS.L.M_BAGS_BAG_POSITION }
    f.sort:SetText((FS.L.M_BAGS_ITEM_ORDER:gsub(":%s*$",""))); FS.Eclipse:Value(f.sort,names[FS.db.bags.sort])
    f.size:SetText((FS.L.M_BAGS_INVENTORY_SIZE:gsub(":%s*$",""))); FS.Eclipse:Value(f.size,math.floor(FS.db.bags.scale*100+.5).."%")
    f.empty:SetText(FS.L.M_BAGS_SHOW_EMPTY_SPACES); FS.Eclipse:Toggle(f.empty,FS.db.bags.showEmpty==true)
    f.layoutChoice:SetText(FS.L.M_BAGS_BAGS_BANK_LAYOUT .. self:StorageLayout())
    f.layoutChoice.help=self.storageDescriptions[self:StorageLayout()]
    f.recentOption:SetText(FS.db.bags.viewMode=="recent" and FS.L.M_BAGS_BACK_TO_INVENTORY or FS.L.M_BAGS_RECENT_ITEMS_2)
end
