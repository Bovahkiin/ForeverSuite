local _, FS = ...
local V = FS.modules.Vendor
local hints = {
    ["Sell junk"] = FS.L.M_VENDOR_SELL_ONLY_THE_ITEMS_ALLOWED_BY,
    ["Repair gear"] = FS.L.M_VENDOR_REPAIR_YOUR_EQUIPMENT_USING_THE_CHOSEN,
    ["Buy supplies"] = FS.L.M_VENDOR_BUY_MISSING_SHOPPING_LIST_ITEMS_WITHIN,
    ["Never sell"] = FS.L.M_VENDOR_PROTECT_EVERY_COPY_OF_THIS_ITEM,
}

local function label(parent, text, x, y, width, font)
    local value = parent:CreateFontString(nil, "OVERLAY", font or "ForeverSuiteFontSmall")
    value:SetPoint("TOPLEFT", x, y)
    value:SetWidth(width)
    value:SetJustifyH("LEFT")
    value:SetText(text)
    FS:ApplyFont(value)
    return value
end

local function button(parent, text, x, y, width, action, glyph)
    local value = CreateFrame("Button", nil, parent, "BackdropTemplate")
    value:SetSize(width, 26); value:SetPoint("TOPLEFT", x, y)
    local caption = value:CreateFontString(nil, "OVERLAY", "ForeverSuiteFontSmall")
    caption:SetPoint("CENTER"); value:SetFontString(caption); value:SetText(text)
    value.fsLabel=caption; caption.fsFace=FS.boldFont; FS:ApplyFont(caption,13)
    value:SetScript("OnClick", action)
    value:SetScript("OnEnter", function(control)
        if hints[text] then GameTooltip:SetOwner(control, "ANCHOR_RIGHT"); GameTooltip:AddLine(text); GameTooltip:AddLine(hints[text], 1, 1, 1, true); GameTooltip:Show() end
    end)
    value:SetScript("OnLeave", function() GameTooltip:Hide() end)
    FS.Eclipse:StyleButton(value,glyph)
    return value
end

local function edit(parent, x, y, width, text)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    FS.Eclipse:Surface(box,"input"); box:SetFontObject("ForeverSuiteFontSmall"); box:SetTextInsets(8, 8, 0, 0)
    FS:ApplyFont(box,12)
    box:SetSize(width, 24)
    box:SetPoint("TOPLEFT", x, y)
    box:SetAutoFocus(false)
    box:SetText(text or "")
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    return box
end

local function checkbox(parent, text, x, y, action)
    local value = CreateFrame("CheckButton", nil, parent)
    value:SetPoint("TOPLEFT", x, y-6)
    value:SetSize(34,18); FS.Eclipse:StyleCheck(value)
    value.label = label(parent, text, x + 44, y - 7, 282)
    value:SetScript("OnClick", function(self) action(self:GetChecked() and true or false) end)
    return value
end

function V:CreateWindow()
    if self.window then return self.window end
    local frame = CreateFrame("Frame", "ForeverSuiteVendorWindow", UIParent, "BackdropTemplate")
    self.window = frame
    frame:HookScript("OnShow",function(frame) if not frame.fsEmbeddedInConfig then FS:CloseOtherWindows(frame) end end)
    frame:SetSize(760, 610)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) if not self.fsEmbeddedInConfig and not InCombatLockdown() then self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self) if not self.fsEmbeddedInConfig then self:StopMovingOrSizing() end end)
    frame:SetScript("OnHide", function(self) self:StopMovingOrSizing(); if V.glowWindow then V.glowWindow:Hide() end end)
    FS.Eclipse:Surface(frame,"window")
    frame:SetScale(math.min(1, (UIParent:GetWidth() - 32) / 760, (UIParent:GetHeight() - 32) / 610))
    frame.back = button(frame, FS.L.M_VENDOR_BACK_TO_CONTROL_CENTER, 500, -14, 206, function()
        if frame.fsEmbeddedInConfig then FS:ClearEmbedded(true) else FS:ShowConfig() end
    end,"Home")
    FS.Eclipse:Close(frame,function() if frame.fsEmbeddedInConfig then FS:ClearEmbedded(true) else frame:Hide() end end)
    local glyph=FS.Eclipse:Icon(frame,FS.Eclipse:ModuleIcon("Vendor"),26); glyph:SetPoint("TOPLEFT",20,-14)
    local heading=label(frame, FS.L.M_VENDOR_VENDOR_JUNK, 58, -14, 422)
    heading.fsFace=FS.boldFont; FS:ApplyFont(heading,20); heading:SetHeight(26)
    label(frame, FS.L.M_VENDOR_REVIEW_YOUR_JUNK_BEFORE_SELLING_YOUR, 22, -45, 690)
    frame.tabs = {}
    for i, name in ipairs({ "Overview", "Rules", "Supplies", "Settings", "Buy Back", "History" }) do
        frame.tabs[name] = button(frame, ({ Overview = "Junk", Rules = FS.L.M_VENDOR_ITEM_RULES, Supplies = FS.L.M_VENDOR_SHOPPING_LIST, ["Buy Back"] = "Buyback" })[name] or name, 20 + (i - 1) * 120, -70, 114, function() if name == "Settings" then FS.Beginner:ShowModule("Vendor"); return end; self.tab = name; self.page = 1; self:RefreshWindow() end)
    end
    frame.summary = label(frame, "", 22, -108, 712, "ForeverSuiteFontNormal")
    frame.summary:SetHeight(42)
    frame.status = label(frame, "", 22, -548, 712)
    frame.status:SetHeight(36)
    frame.footer = label(frame, "", 22, -586, 700)
    frame.pages = {}
    for _, name in ipairs({ "Overview", "Rules", "Supplies", "Settings", "Buy Back", "History" }) do
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", 20, -156)
        page:SetSize(720, 384)
        page:Hide()
        frame.pages[name] = page
    end
    self.tab, self.page = "Overview", 1
    self:CreateOverview(frame.pages.Overview)
    self:CreateRulesEditor(frame.pages.Rules)
    self:CreateSupplies(frame.pages.Supplies)
    self:CreateSettings(frame.pages.Settings)
    self:CreateBuyback(frame.pages["Buy Back"])
    self:CreateHistory(frame.pages.History)
    UISpecialFrames[#UISpecialFrames + 1] = "ForeverSuiteVendorWindow"
    frame:Hide()
    if FS.Layout then FS.Layout:Register("Vendor",frame,FS.L.M_VENDOR_VENDOR_JUNK) end
    return frame
end

function V:ToggleWindow()
    if not FS:IsModuleEnabled("Vendor") then return end
    local frame = self:CreateWindow()
    if frame:IsShown() then frame:Hide(); self.autoOpened = false else self:ShowWindow(false) end
end

function V:ShowWindow(automatic,inCenter)
    if not FS:IsModuleEnabled("Vendor") then return end
    if inCenter and not automatic then
        if InCombatLockdown() then return end
        local panel=self:CreateWindow()
        if FS:UseToolPage(panel,true) then
            if not FS:ShowToolPage(panel,FS.L.M_VENDOR_VENDOR_JUNK) then return end
            self.autoOpened=false
            self:Refresh()
            return true
        end
    end
    FS:CloseSettingsScreens()
    if FS.window then FS.window:Hide() end
    if FS.modules.Bags.window and not InCombatLockdown() then FS.modules.Bags.window:Hide() end
    if FS.modules.Gear and FS.modules.Gear.window then FS.modules.Gear.window:Hide() end
    local frame = self:CreateWindow()
    if automatic and not frame:IsShown() then
        self.autoOpened = true
        frame:ClearAllPoints()
        if MerchantFrame then frame:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 8, 0) else frame:SetPoint("CENTER") end
    elseif not automatic then self.autoOpened = false end
    frame:Show()
    self:Refresh()
end

function V:CreateRows(parent, count, startY)
    parent.rows = {}
    for index = 1, count do
        local row = CreateFrame("Frame", nil, parent, "BackdropTemplate"); FS.Eclipse:Surface(row,"card")
        row:SetSize(700, 38)
        row:SetPoint("TOPLEFT", 0, startY - (index - 1) * 40)
        row.icon = CreateFrame("Button", nil, row)
        row.icon:SetSize(30, 30)
        row.icon:SetPoint("LEFT", 2, 0)
        row.texture = row.icon:CreateTexture(nil, "ARTWORK")
        row.texture:SetAllPoints()
        row.name = label(row, "", 42, -2, 370, "ForeverSuiteFontSmall")
        row.reason = label(row, "", 42, -19, 370)
        row.reason:SetTextColor(.68,.68,.79)
        row.action = button(row, "", 420, -5, 130, function() if row.onAction then row.onAction() end end)
        row.keep = button(row, FS.L.M_VENDOR_NEVER_SELL, 556, -5, 130, function() if row.item then self:KeepItem(row.item.id) end end)
        row.icon:SetScript("OnEnter", function(icon)
            if not row.item then return end
            GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
            if row.item.link then GameTooltip:SetHyperlink(row.item.link) else GameTooltip:AddLine(row.item.name or (FS.L.M_VENDOR_ITEM .. row.item.id)) end
            GameTooltip:AddLine(FS.L.M_VENDOR_FOREVERSUITE .. (row.item.reason or ""), 0.3, 1, 0.7, true)
            if row.item.sellCount and row.item.sellCount > 0 and row.item.sellCount < row.item.count then
                GameTooltip:AddLine(FS.L.M_VENDOR_PARTIAL_STACK_USE_FOREVERSUITE_SELL_TO, 1, 0.65, 0.15, true)
            end
            GameTooltip:Show()
        end)
        row.icon:SetScript("OnLeave", function() GameTooltip:Hide() end)
        row:Hide()
        parent.rows[index] = row
    end
    parent.previous = button(parent, FS.L.M_VENDOR_PREVIOUS, 0, -345, 96, function() self.page = math.max(1, self.page - 1); self:RefreshWindow() end)
    parent.next = button(parent, FS.L.M_VENDOR_NEXT, 102, -345, 96, function() self.page = self.page + 1; self:RefreshWindow() end)
    parent.pageLabel = label(parent, "", 218, -353, 460)
end

function V:FillRows(parent, entries, callback)
    local pages = math.max(1, math.ceil(#entries / #parent.rows))
    self.page = math.min(self.page or 1, pages)
    for index, row in ipairs(parent.rows) do
        local entry = entries[(self.page - 1) * #parent.rows + index]
        row.item, row.onAction = entry, nil
        if entry then
            row:Show()
            row.texture:SetTexture(entry.icon or 134400)
            row.keep:Hide()
            row.keep:SetEnabled(true)
            row.action:Hide()
            self:ApplyGlow(row.icon, entry)
            callback(row, entry)
        else row:Hide(); self:ApplyGlow(row.icon, nil) end
    end
    parent.previous:SetEnabled(self.page > 1)
    parent.next:SetEnabled(self.page < pages)
    parent.pageLabel:SetText(FS.L.M_VENDOR_PAGE .. self.page .. " of " .. pages)
    parent.previous:SetShown(pages > 1); parent.next:SetShown(pages > 1); parent.pageLabel:SetShown(pages > 1)
end

function V:CreateOverview(parent)
    parent.sell = button(parent, FS.L.M_VENDOR_SELL_JUNK, 0, 0, 130, function() self:ReviewSales() end)
    parent.repair = button(parent, FS.L.M_VENDOR_REPAIR_GEAR, 136, 0, 140, function()
        self:TryRepair(self.repairConfirmation ~= nil, function() if self:Settings().autoRestock then self:StartRestock() end end)
    end)
    parent.restock = button(parent, FS.L.M_VENDOR_BUY_SUPPLIES, 282, 0, 120, function() self:StartRestock() end)
    parent.stop = button(parent, FS.L.M_VENDOR_STOP, 408, 0, 95, function() self:StopTransactions(FS.L.M_VENDOR_STOPPED_ISSUED_TRANSACTIONS_MAY_ALREADY_HAVE); self:Refresh() end)
    parent.filter = button(parent, FS.L.M_VENDOR_SHOW_ALL_ITEMS, 509, 0, 177, function() self.showAll = not self.showAll; self.page = 1; self:RefreshWindow() end)
    parent.hint = label(parent, FS.L.M_VENDOR_COLORED_ITEMS_CAN_BE_SOLD_A, 0, -35, 700)
    parent.empty = label(parent, FS.L.M_VENDOR_NOTHING_READY_TO_SELL_MARK_UNWANTED, 0, -90, 700)
    self:CreateRows(parent, 7, -60)
end

function V:CreateRulesEditor(parent)
    label(parent, FS.L.M_VENDOR_ENTER_AN_ITEM_ID_PASTE_A, 0, 0, 700)
    parent.id = edit(parent, 6, -26, 310)
    parent.id:SetScript("OnReceiveDrag", function(box)
        local kind, id, link = GetCursorInfo()
        if kind == "item" then box:SetText(link or tostring(id)); ClearCursor() end
    end)
    button(parent, FS.L.M_VENDOR_LOAD_RULE, 330, -26, 120, function()
        local id = self:ItemID(parent.id:GetText())
        if not id then self.status = FS.L.M_VENDOR_ENTER_A_VALID_ITEM_ID_OR; self:RefreshWindow(); return end
        local rule = self:Settings().rules[id] or { keep = 0, target = 0 }
        parent.keep:SetText(tostring(rule.keep)); parent.target:SetText(tostring(rule.target))
        self.status = self:ItemName(id); self:RefreshWindow()
    end)
    label(parent, FS.L.M_VENDOR_KEEP_AT_LEAST, 0, -62, 115)
    parent.keep = edit(parent, 122, -56, 72, "0")
    label(parent, FS.L.M_VENDOR_RESTOCK_TO, 216, -62, 100)
    parent.target = edit(parent, 318, -56, 72, "0")
    label(parent, FS.L.M_VENDOR_THE_LARGER_OF_KEEP_AND_RESTOCK, 0, -87, 700)
    local function save(junk)
        local id = self:ItemID(parent.id:GetText())
        local keep = self:ValidNumber(tonumber(parent.keep:GetText()), 0, 100000)
        local target = self:ValidNumber(tonumber(parent.target:GetText()), 0, 100000)
        if not id or not keep or not target or keep ~= math.floor(keep) or target ~= math.floor(target) then
            self.status = FS.L.M_VENDOR_ENTER_A_VALID_ITEM_ID_AND; self:RefreshWindow(); return
        end
        self:SetRule(id, junk, keep, target)
        self.status = FS.L.M_VENDOR_SAVED .. self:ItemName(id) .. (junk and FS.L.M_VENDOR_AS_CUSTOM_JUNK or FS.L.M_VENDOR_AS_STOCK_ONLY)
        self:RefreshWindow()
    end
    button(parent, FS.L.M_VENDOR_SAVE_AS_JUNK, 0, -112, 132, function() save(true) end)
    button(parent, FS.L.M_VENDOR_SAVE_STOCK_ONLY, 138, -112, 145, function() save(false) end)
    button(parent, FS.L.M_VENDOR_ALWAYS_KEEP, 289, -112, 125, function()
        local id = self:ItemID(parent.id:GetText()); if id then self:KeepItem(id) end
    end)
    button(parent, FS.L.M_VENDOR_REMOVE_RULE, 420, -112, 126, function()
        local id = self:ItemID(parent.id:GetText())
        if id then self:Settings().rules[id] = nil; self:SettingsChanged() end
    end)
    button(parent, FS.L.M_VENDOR_REMOVE_KEEP, 552, -112, 132, function()
        local id = self:ItemID(parent.id:GetText())
        if id then self:Settings().alwaysKeep[id] = nil; self:SettingsChanged() end
    end)
    label(parent, FS.L.M_VENDOR_ALWAYS_KEEP_AND_ITEM_PROTECTION_OVERRIDE, 0, -147, 700)
    self:CreateRows(parent, 4, -175)
end

function V:CreateSupplies(parent)
    label(parent, FS.L.M_VENDOR_SET_RESTOCK_TO_IN_RULES_PURCHASES, 0, 0, 700)
    label(parent, FS.L.M_VENDOR_TARGETS_USE_CARRIED_BAGS_ONLY_MERCHANT, 0, -20, 700)
    parent.restock = button(parent, FS.L.M_VENDOR_RESTOCK_NOW, 0, -43, 145, function() self:StartRestock() end)
    self:CreateRows(parent, 6, -90)
end

function V:CreateSettings(parent)
    parent.checks = {}
    local function check(key, text, x, y)
        parent.checks[key] = checkbox(parent, text, x, y, function(value)
            if not FS.Compatibility:ToggleWindowOption("Vendor",key) then self:Settings()[key] = value end
            self:SettingsChanged()
        end)
    end
    check("enabled", FS.L.M_VENDOR_ENABLE_VENDOR_MODULE, 0, 0)
    check("showPanel", FS.L.M_VENDOR_OPEN_PANEL_AT_MERCHANTS, 354, 0)
    parent.mode = button(parent, "", 6, -43, 320, function()
        local current = self:Settings().mode
        for index, mode in ipairs(self.modes) do if mode == current then self:SetMode(self.modes[index % #self.modes + 1]); break end end
    end)
    check("includeGray", FS.L.M_VENDOR_INCLUDE_GRAY_ITEMS, 0, -78)
    check("protectRare", FS.L.M_VENDOR_PROTECT_RARE_AND_HIGHER_QUALITY, 354, -78)
    check("autoRepair", FS.L.M_VENDOR_REPAIR_AUTOMATICALLY, 0, -112)
    check("confirmRepair", FS.L.M_VENDOR_CONFIRM_REPAIRS_ABOVE_LIMIT, 354, -112)
    check("autoRestock", FS.L.M_VENDOR_RESTOCK_AUTOMATICALLY, 0, -146)
    check("report", FS.L.M_VENDOR_PRINT_VISIT_REPORT, 354, -146)
    parent.source = button(parent, "", 6, -185, 320, function()
        local nextSource = { personal = "guild", guild = "guildFirst", guildFirst = "personal" }
        self:Settings().repairSource = nextSource[self:Settings().repairSource]; self:SettingsChanged()
    end)
    parent.money = {}
    for index, data in ipairs({ { "repairLimit", FS.L.M_VENDOR_REPAIR_LIMIT_GOLD_0_UNLIMITED, 0, -228 },
        { "restockBudget", FS.L.M_VENDOR_RESTOCK_BUDGET_PER_VISIT_GOLD, 354, -228 }, { "moneyReserve", FS.L.M_VENDOR_KEEP_THIS_MUCH_GOLD, 0, -287 } }) do
        label(parent, data[2], data[3] + 6, data[4], 330)
        parent.money[data[1]] = edit(parent, data[3] + 12, data[4] - 22, 145)
    end
    button(parent, FS.L.M_VENDOR_SAVE_BUDGETS, 366, -309, 175, function()
        local values = {}
        for key, box in pairs(parent.money) do
            local gold = self:ValidNumber(tonumber(box:GetText()), 0, 1000000)
            if not gold then self.status = FS.L.M_VENDOR_ENTER_GOLD_AMOUNTS_FROM_0_TO; self:RefreshWindow(); return end
            values[key] = math.floor(gold * 10000 + 0.5)
        end
        for key, value in pairs(values) do self:Settings()[key] = value end
        self:SettingsChanged(); self.status = FS.L.M_VENDOR_BUDGETS_SAVED; self:RefreshWindow()
    end)
    label(parent, FS.L.M_VENDOR_GUILD_FIRST_FALLS_BACK_TO_PERSONAL, 6, -353, 695)
end

function V:CreateBuyback(parent)
    label(parent, FS.L.M_VENDOR_ONLY_ITEMS_STILL_IN_THIS_MERCHANT, 0, 0, 700)
    label(parent, FS.L.M_VENDOR_BUY_BACK_CONSUMES_GOLD_ALWAYS_KEEP, 0, -20, 700)
    self:CreateRows(parent, 7, -58)
end

function V:CreateHistory(parent)
    parent.text = label(parent, "", 0, 0, 700)
    parent.text:SetHeight(330)
    parent.text:SetJustifyV("TOP")
    button(parent, FS.L.M_VENDOR_PREVIOUS, 0, -345, 96, function() self.page = math.max(1, self.page - 1); self:RefreshWindow() end)
    button(parent, FS.L.M_VENDOR_NEXT, 102, -345, 96, function() self.page = self.page + 1; self:RefreshWindow() end)
end

function V:CreateGlowControls(parent)
    -- Separate window keeps the rule list readable while leaving effects easy to configure.
    local frame = CreateFrame("Frame", "ForeverSuiteGlowWindow", UIParent, "BackdropTemplate")
    self.glowWindow = frame
    frame:SetSize(390, 260)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    FS.Eclipse:Surface(frame,"window")
    FS.Eclipse:Close(frame,function()
        if frame.fsEmbeddedInConfig then self:ShowWindow(false,true) else frame:Hide() end
    end)
    local heading=label(frame, FS.L.M_VENDOR_JUNK_HIGHLIGHT_EFFECT, 22, -16, 310)
    heading.fsFace=FS.boldFont; FS:ApplyFont(heading,18)
    frame.enabled = checkbox(frame, FS.L.M_VENDOR_HIGHLIGHT_ELIGIBLE_JUNK, 15, -54, function(value) self:Settings().glow.enabled = value; self:SettingsChanged() end)
    frame.pulse = checkbox(frame, FS.L.M_VENDOR_PULSE_EFFECT, 15, -90, function(value) self:Settings().glow.pulse = value; self:SettingsChanged() end)
    frame.color = button(frame, "", 22, -132, 155, function()
        local nextColor = { green = "gold", gold = "cyan", cyan = "green" }
        self:Settings().glow.color = nextColor[self:Settings().glow.color]; self:SettingsChanged()
    end)
    label(frame, FS.L.M_VENDOR_INTENSITY_0_1_1, 195, -137, 165)
    frame.intensity = edit(frame, 202, -161, 75)
    button(frame, FS.L.M_VENDOR_SAVE, 287, -161, 75, function()
        local value = self:ValidNumber(tonumber(frame.intensity:GetText()), 0.1, 1)
        if value then self:Settings().glow.intensity = value; self:SettingsChanged() end
    end)
    label(frame, FS.L.M_VENDOR_AMBER_ALWAYS_MARKS_A_PARTIAL_STACK, 22, -211, 340)
    UISpecialFrames[#UISpecialFrames + 1] = "ForeverSuiteGlowWindow"
    frame:Hide()
    button(parent, FS.L.M_VENDOR_HIGHLIGHT_EFFECT, 484, -26, 200, function()
        frame.enabled:SetChecked(self:Settings().glow.enabled)
        frame.pulse:SetChecked(self:Settings().glow.pulse)
        frame.color:SetText(FS.L.M_VENDOR_COLOR .. self:Settings().glow.color)
        frame.intensity:SetText(tostring(self:Settings().glow.intensity))
        if self.window.fsEmbeddedInConfig then FS:ShowToolPage(frame,FS.L.M_VENDOR_JUNK_HIGHLIGHT_EFFECT)
        else frame:Show() end
    end)
end

function V:RefreshWindow()
    if not self.window or not self.plan then return end
    local frame, db, plan = self.window, self:Settings(), self.plan
    for name, page in pairs(frame.pages) do page:SetShown(name == self.tab) end
    for name, tab in pairs(frame.tabs) do
        tab:SetEnabled(name~=self.tab)
        FS.Eclipse:Selected(tab,name==self.tab)
    end
    local quote = self:RepairQuote()
    frame.summary:SetText(FS.L.M_VENDOR_JUNK_WORTH .. self:Money(plan.value) .. "  |  " .. plan.units .. FS.L.M_VENDOR_ITEMS_READY_TO_SELL)
    frame.status:SetText(self.status or "")
    frame.footer:SetText(self.merchantOpen and FS.L.M_VENDOR_YOUR_ITEM_PROTECTIONS_AND_SAVED_QUANTITIES or FS.L.M_VENDOR_VISIT_A_MERCHANT_TO_SELL_JUNK)
    local canAct = self:CanTransact() and not self.busy
    if self.tab == "Overview" then
        local page = frame.pages.Overview
        page.sell:SetEnabled(canAct and #plan.sale > 0)
        page.repair:SetEnabled(canAct and quote ~= nil)
        page.repair:SetText(self.repairConfirmation and FS.L.M_VENDOR_CONFIRM_REPAIR or FS.L.WORD_REPAIR_GEAR)
        page.repair:SetShown(self.merchantOpen); page.restock:SetShown(self.merchantOpen); page.stop:SetShown(self.busy)
        page.empty:SetShown((self.showAll and #plan.items or #plan.sale) == 0)
        page.restock:SetEnabled(canAct)
        page.stop:SetEnabled(self.busy or self.repairConfirmation ~= nil)
        page.filter:SetText(self.showAll and FS.L.M_VENDOR_SHOW_ELIGIBLE_ONLY or FS.L.M_VENDOR_SHOW_ALL_ITEMS)
        self:FillRows(page, self.showAll and plan.items or plan.sale, function(row, item)
            row.name:SetText((item.link or item.name) .. " x" .. item.count)
            row.reason:SetText(item.reason .. (item.sellCount > 0 and (" | " .. self:Money(item.price * item.sellCount)) or ""))
            row.keep:Show()
            row.action:Show()
            row.action:SetText(item.sellCount > 0 and (FS.L.M_VENDOR_SELL .. item.sellCount) or FS.L.M_VENDOR_MARK_AS_JUNK)
            row.action:SetEnabled(item.sellCount <= 0 or canAct)
            row.onAction = function()
                if item.sellCount > 0 then self:StartSelling(item)
                else
                    local rule = db.rules[item.id] or { keep = 0, target = 0 }
                    self:SetRule(item.id, true, rule.keep, rule.target)
                end
            end
        end)
    elseif self.tab == "Rules" then
        local page = frame.pages.Rules
        if not self.glowWindow then self:CreateGlowControls(page) end
        local ids, entries = {}, {}
        for id in pairs(db.rules) do ids[id] = true end
        for id in pairs(db.alwaysKeep) do ids[id] = true end
        for id in pairs(ids) do
            local rule = db.rules[id] or { keep = 0, target = 0 }
            local name, link = self:ItemName(id)
            entries[#entries + 1] = { id = id, name = name, link = link, reason = (db.alwaysKeep[id] and FS.L.M_VENDOR_ALWAYS_KEEP_2 or "")
                .. (rule.junk and "Junk" or FS.L.M_VENDOR_STOCK_ONLY) .. FS.L.M_VENDOR_KEEP_2 .. rule.keep .. FS.L.M_VENDOR_RESTOCK .. rule.target }
        end
        table.sort(entries, function(a, b) return a.id < b.id end)
        self:FillRows(page, entries, function(row, entry)
            row.name:SetText(entry.id .. " | " .. (entry.link or entry.name))
            row.reason:SetText(entry.reason)
            row.action:Show(); row.action:SetText(FS.L.M_VENDOR_EDIT); row.action:SetEnabled(true)
            row.onAction = function()
                local rule = db.rules[entry.id] or { keep = 0, target = 0 }
                page.id:SetText(tostring(entry.id)); page.keep:SetText(tostring(rule.keep)); page.target:SetText(tostring(rule.target))
            end
        end)
    elseif self.tab == "Supplies" then
        local page = frame.pages.Supplies
        page.restock:SetEnabled(canAct)
        local entries = self:RestockPlan().items
        if not self.merchantOpen then
            entries = {}
            for id, rule in pairs(db.rules) do
                if rule.target > 0 then entries[#entries + 1] = { id = id, name = self:ItemName(id), missing = math.max(0, rule.target - (plan.totals[id] or 0)), count = 0, reason = FS.L.M_VENDOR_VISIT_A_MERCHANT_TO_CHECK_AVAILABILITY } end
            end
            table.sort(entries, function(a, b) return a.id < b.id end)
        end
        self:FillRows(page, entries, function(row, entry)
            row.name:SetText(entry.name .. FS.L.M_VENDOR_MISSING .. entry.missing .. FS.L.M_VENDOR_BUY_NOW .. entry.count)
            row.reason:SetText(entry.reason .. (entry.cost and (" | " .. self:Money(entry.cost)) or ""))
        end)
    elseif self.tab == "Settings" then
        local page = frame.pages.Settings
        for key, check in pairs(page.checks) do check:SetChecked(FS.Compatibility:WindowOption("Vendor",key,db[key])) end
        page.mode:SetText(FS.L.M_VENDOR_SELLING_MODE .. self.modeNames[db.mode] .. FS.L.M_VENDOR_CLICK_TO_CHANGE)
        local sources = { personal = "Personal", guild = FS.L.M_VENDOR_GUILD_ONLY, guildFirst = FS.L.M_VENDOR_GUILD_FIRST_THEN_PERSONAL }
        page.source:SetText(FS.L.M_VENDOR_REPAIR_FUNDS .. sources[db.repairSource])
        for key, box in pairs(page.money) do if not box:HasFocus() then box:SetText(tostring(db[key] / 10000)) end end
    elseif self.tab == "Buy Back" then
        self:FillRows(frame.pages["Buy Back"], self:BuybackList(), function(row, entry)
            row.name:SetText((entry.link or entry.name) .. " x" .. entry.count)
            row.reason:SetText(FS.L.M_VENDOR_BUY_BACK_4 .. self:Money(entry.price))
            row.keep:Show(); entry.id = self:ItemID(entry.link)
            row.keep:SetEnabled(entry.id ~= nil)
            row.action:Show(); row.action:SetText(FS.L.M_VENDOR_BUY_BACK_3); row.action:SetEnabled(canAct)
            row.onAction = function() self:BuyBack(entry) end
        end)
    elseif self.tab == "History" then
        local texts = {}
        local pages = math.max(1, math.ceil(#db.history / 5))
        self.page = math.min(self.page, pages)
        for index = (self.page - 1) * 5 + 1, math.min(self.page * 5, #db.history) do
            local entry = db.history[index]
            texts[#texts + 1] = entry.date .. "\n" .. entry.text
        end
        frame.pages.History.text:SetText(#texts > 0 and table.concat(texts, "\n\n") or FS.L.M_VENDOR_NO_COMPLETED_VENDOR_VISITS_YET)
    end
    if self.glowWindow and self.glowWindow:IsShown() then
        self.glowWindow.enabled:SetChecked(db.glow.enabled)
        self.glowWindow.pulse:SetChecked(db.glow.pulse)
        self.glowWindow.color:SetText(FS.L.M_VENDOR_COLOR .. db.glow.color)
    end
end


function V:SaleFingerprint(plan)
    local rows = {}
    for _, item in ipairs(plan.sale) do
        rows[#rows + 1] = table.concat({ item.bag, item.slot, item.id, item.guid or item.link or "", item.count, item.sellCount, item.price }, ":")
    end
    return table.concat(rows, "|")
end
local function closeReview(f)
    local origin=f.returnTool
    f:Hide()
    if origin and origin==FS.modules.Bags.window then FS.modules.Bags:ShowWindow(true)
    elseif origin then V:ShowWindow(false,true) end
end
function V:ReviewSales()
    if self.busy or not self:CanTransact() then return end
    local f = self.saleReview
    if not f then
        f = CreateFrame("Frame", "ForeverSuiteSaleReview", UIParent, "BackdropTemplate"); self.saleReview = f
        f:HookScript("OnShow",function()
            if f.fsEmbeddedInConfig then return end
            local bags=FS.modules.Bags.window
            f.returnTo=bags and bags:IsShown() and bags or self.window and self.window:IsShown() and self.window or nil
            FS:CloseOtherWindows(f)
        end)
        f:HookScript("OnHide",function()
            local previous=f.returnTo; f.returnTo=nil; f.returnTool=nil
            if previous and not FS.closingOtherWindows then previous:Show() end
        end)
        FS.Eclipse:Surface(f,"window"); f:SetSize(530, 480); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true)
        f:SetScale(math.min(1, (UIParent:GetWidth() - 32) / 530, (UIParent:GetHeight() - 32) / 480))
        f:EnableMouse(true); f:SetFrameLevel(100)
        local heading=label(f, FS.L.M_VENDOR_REVIEW_JUNK_SALE, 18, -18, 490)
        heading.fsFace=FS.boldFont; FS:ApplyFont(heading,20)
        f.summary = label(f, "", 18, -52, 494); f.summary:SetHeight(40)
        f.view=button(f, FS.L.M_VENDOR_SHOW_KEPT_ITEMS, 18, -95, 494, function()
            f.showKept=not f.showKept; f.page=1; self:RefreshSaleReview()
        end)
        f.rows = {}
        for i = 1, 7 do
            local row = { text = label(f, "", 58, -132 - (i - 1) * 32, 444) }
            row.text:SetHeight(28)
            row.icon = f:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(26, 26); row.icon:SetPoint("TOPLEFT", 18, -128 - (i - 1) * 32)
            row.keep = button(f, FS.L.M_VENDOR_NEVER_SELL, 392, -130 - (i - 1) * 32, 120, function()
                if row.item and not self.busy and self:CanTransact() then
                    self:KeepItem(row.item.id)
                    self:RefreshSaleReview()
                end
            end)
            f.rows[i] = row
        end
        f.previous = button(f, FS.L.M_VENDOR_PREVIOUS, 18, -359, 110, function() f.page = math.max(1, f.page - 1); self:RefreshSaleReview() end)
        f.pages = label(f, "", 148, -367, 220)
        f.next = button(f, FS.L.M_VENDOR_NEXT, 402, -359, 110, function() f.page = f.page + 1; self:RefreshSaleReview() end)
        f.message = label(f, "", 18, -400, 494); f.message:SetHeight(32)
        f.cancel = button(f, FS.L.M_VENDOR_CANCEL, 18, -442, 160, function() closeReview(f) end)
        f.confirm = button(f, FS.L.M_VENDOR_SELL_LISTED_JUNK, 192, -442, 320, function() self:ConfirmSaleReview() end)
        UISpecialFrames[#UISpecialFrames + 1] = "ForeverSuiteSaleReview"
        f:Hide()
    end
    f.page = 1; f.showKept=false; f.fingerprint = self:SaleFingerprint(self:BuildPlan()); f.feedback = nil
    if FS.Layout then FS.Layout:Register("JunkReview",f,FS.L.M_VENDOR_JUNK_REVIEW) end
    local origin=FS.window and FS.window.embeddedPage
    if origin and (origin==self.window or origin==FS.modules.Bags.window) then
        if not FS:ShowToolPage(f,FS.L.M_VENDOR_REVIEW_JUNK_SALE) then return end
        f.returnTool=origin
    else f:Show() end
    self:RefreshSaleReview()
end
function V:RefreshSaleReview()
    local f = self.saleReview; if not f or not f:IsShown() then return end
    if not self:Settings().enabled or not self.merchantOpen then f:Hide(); return end
    local plan = self:BuildPlan()
    local entries=plan.sale
    if f.showKept then
        entries={}
        for _,item in ipairs(plan.items) do
            if item.sellCount<item.count then entries[#entries+1]=item end
        end
    end
    local pages = math.max(1, math.ceil(#entries / 7)); f.page = math.min(f.page, pages)
    f.view:SetText(f.showKept and FS.L.M_VENDOR_SHOW_ITEMS_FOR_SALE or FS.L.M_VENDOR_SHOW_KEPT_ITEMS)
    f.summary:SetText(plan.units .. FS.L.M_VENDOR_ITEMS .. plan.slots .. FS.L.M_VENDOR_SPACES_FREED_NEXPECTED_EARNINGS .. self:Money(plan.value))
    for i, row in ipairs(f.rows) do
        local item = entries[(f.page - 1) * 7 + i]
        row.item = not f.showKept and item or nil
        row.keep:SetShown(row.item~=nil)
        row.keep:SetEnabled(not self.busy and self:CanTransact())
        row.text:SetWidth(f.showKept and 444 or 325)
        row.icon:SetTexture(item and item.icon or nil)
        local text=""
        if item then
            if f.showKept then text=item.name.." x"..(item.count-item.sellCount).."  |  "..(item.reason or "Kept")
            else text=item.name.." x"..item.sellCount.."  |  "..self:Money(item.price*item.sellCount) end
        elseif i==1 then text=f.showKept and FS.L.M_VENDOR_NO_ITEMS_ARE_BEING_KEPT or FS.L.M_VENDOR_NOTHING_IS_READY_TO_SELL end
        row.text:SetText(text)
    end
    f.pages:SetText(FS.L.M_VENDOR_PAGE .. f.page .. " of " .. pages)
    f.previous:SetShown(pages > 1); f.next:SetShown(pages > 1); f.pages:SetShown(pages > 1)
    f.confirm:SetEnabled(not f.showKept and plan.units > 0 and self:CanTransact() and not self.busy)
    f.message:SetText(f.feedback or FS.L.M_VENDOR_PROTECTED_ITEMS_AND_SAVED_QUANTITIES_STAY)
end
function V:ConfirmSaleReview()
    local f = self.saleReview
    if not f or not f:IsShown() or f.showKept or self.busy or not self:CanTransact() then return end
    local plan = self:BuildPlan(); local fingerprint = self:SaleFingerprint(plan)
    if fingerprint ~= f.fingerprint then
        f.fingerprint = fingerprint; f.feedback = FS.L.M_VENDOR_YOUR_BAGS_OR_RULES_CHANGED_REVIEW
        self:RefreshSaleReview(); return
    end
    if plan.units == 0 then return end
    closeReview(f); self:StartSelling(nil, nil, plan.sale)
end
