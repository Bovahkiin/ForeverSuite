local _, FS = ...
local G, V = FS.modules.Gear, FS.modules.Vendor
local WHITE = "Interface\\Buttons\\WHITE8X8"
local function skin(f)
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(0.035, 0.045, 0.065, 0.98)
    FS.Themes:Paint(f,"SetBackdropBorderColor",.45,.32,.7,1,.65)
end
local function label(parent, text, x, y, width)
    local f = FS.Widgets:Label(parent, "ForeverSuiteFontSmall")
    f:SetPoint("TOPLEFT", x, y); f:SetWidth(width); f:SetJustifyH("LEFT"); f:SetText(text); return f
end
local function button(parent, text, x, y, width, callback)
    local f = CreateFrame("Button", nil, parent, "BackdropTemplate"); skin(f)
    f:SetSize(width, 28); f:SetPoint("TOPLEFT", x, y)
    local caption = f:CreateFontString(nil, "OVERLAY", "ForeverSuiteFontSmall"); caption:SetPoint("CENTER"); f:SetFontString(caption); f:SetText(text)
    FS:ApplyFont(caption)
    f:SetScript("OnClick", callback)
    f:SetScript("OnEnter", function(b) FS.Themes:Paint(b,"SetBackdropBorderColor",.75,.6,1,1) end)
    f:SetScript("OnLeave", function(b) FS.Themes:Paint(b,"SetBackdropBorderColor",.45,.32,.7,1,.65) end)
    return f
end
function G:PaintIndicator()
    local f=self.indicator
    if not f then return end
    if self.data and self.data.broken>0 then f:SetBackdropBorderColor(1,.2,.2,1)
    elseif f.hovered then f:SetBackdropBorderColor(FS.Themes:Color(.75,.6,1,1))
    else f:SetBackdropBorderColor(FS.Themes:Color(.55,.4,.9,1,.65)) end
end
function G:CreateIndicator()
    if self.indicator then return end
    local f = button(UIParent, FS.L.M_GEAR_GEAR_2, 0, 0, 150, function() self:ToggleWindow() end)
    FS.Themes.paints[f]=nil
    FS.Themes:Register(f,"Button")
    f:ClearAllPoints()
    local bar=BagsBar or MainMenuBarBagButtons
    if bar then f:SetPoint("RIGHT",bar,"LEFT",-10,0)
    else f:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-310,16) end
    f:SetScript("OnEnter", function(b)
        b.hovered=true; self:PaintIndicator()
        GameTooltip:SetOwner(b, "ANCHOR_LEFT"); GameTooltip:AddLine(FS.L.M_GEAR_GEAR_DURABILITY)
        GameTooltip:AddLine(FS.L.M_GEAR_CLICK_TO_INSPECT_YOUR_EQUIPMENT_AND, 1, 1, 1, true); GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function(b) b.hovered=false; self:PaintIndicator(); GameTooltip:Hide() end)
    self.indicator = f
    if FS.Layout then FS.Layout:Register("GearButton",f,"Gear Button") end
end
function G:CreateWindow()
    if self.window then return self.window end
    local f = CreateFrame("Frame", "ForeverSuiteGearWindow", UIParent, "BackdropTemplate"); self.window = f
    f:HookScript("OnShow",function() FS:CloseOtherWindows(f) end)
    skin(f); f:SetSize(600, 574); f:SetPoint("CENTER", UIParent, "CENTER", FS.db.gear.x, FS.db.gear.y)
    f:SetScale(math.min(1, (UIParent:GetWidth() - 32) / 600, (UIParent:GetHeight() - 32) / 574))
    f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(frame) frame:StartMoving() end)
    f:SetScript("OnDragStop", function(frame)
        frame:StopMovingOrSizing(); local x, y = frame:GetCenter(); local ux, uy = UIParent:GetCenter()
        local ratio = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if x and y and ux and uy then FS.db.gear.x, FS.db.gear.y = x - ux / ratio, y - uy / ratio end
    end)
    f:SetScript("OnHide", function(frame) frame:StopMovingOrSizing(); GameTooltip:Hide() end)
    local accent = f:CreateTexture(nil, "ARTWORK"); FS.Themes:Paint(accent,"SetColorTexture",.65,.45,.95,1)
    accent:SetHeight(2); accent:SetPoint("TOPLEFT", 1, -1); accent:SetPoint("TOPRIGHT", -1, -1)
    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton"); close:SetPoint("TOPRIGHT", -2, -2)
    label(f, FS.L.M_GEAR_FOREVERSUITE_GEAR, 16, -19, 260)
    f.back = button(f, FS.L.M_GEAR_CONTROL_CENTER, 398, -12, 160, function() FS:ShowConfig() end)
    f.summary = label(f, "", 16, -51, 564)
    f.summary:SetHeight(30)
    f.rows = {}
    for slot, name in ipairs(self.slotNames) do
        local x, y = 16 + ((slot - 1) % 2) * 286, -82 - math.floor((slot - 1) / 2) * 43
        local row = CreateFrame("Button", nil, f, "BackdropTemplate"); skin(row); row:SetSize(276, 39); row:SetPoint("TOPLEFT", x, y)
        row.slot = slot; row.icon = row:CreateTexture(nil, "ARTWORK"); row.icon:SetSize(30, 30); row.icon:SetPoint("TOPLEFT", 4, -4)
        row.name = label(row, name, 42, -3, 228); row.name:SetHeight(16)
        row.status = label(row, "", 42, -20, 228)
        row:SetScript("OnEnter", function(b)
            local item = self.data and self.data.items[b.slot]
            if not item or not item.equipped then return end
            GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
            if GameTooltip.SetInventoryItem then GameTooltip:SetInventoryItem("player", b.slot)
            elseif item.link then GameTooltip:SetHyperlink(item.link) end
            if item.percent then GameTooltip:AddLine(FS.L.M_GEAR_DURABILITY .. item.current .. "/" .. item.maximum .. " (" .. math.floor(item.percent) .. "%)", 1, 1, 1) end
            GameTooltip:Show()
        end)
        row:SetScript("OnLeave", function() GameTooltip:Hide() end); f.rows[slot] = row
    end
    f.repair = button(f, FS.L.M_GEAR_REPAIR_GEAR, 16, -520, 180, function()
        if V:CanTransact() then V:TryRepair(V.repairConfirmation ~= nil) end; self:Refresh()
    end)
    f.settings = button(f, FS.L.M_GEAR_SETTINGS, 406, -520, 174, function() FS:ConfigureModule("Gear") end)
    f.message = label(f, "", 16, -557, 564)
    UISpecialFrames[#UISpecialFrames + 1] = "ForeverSuiteGearWindow"
    f:Hide(); if FS.Layout then FS.Layout:Register("Gear",f,FS.L.M_GEAR_GEAR_OVERVIEW) end; return f
end
function G:RefreshWindow()
    local f = self.window; if not f or not f:IsShown() or not self.data then return end
    local data = self.data
    f.summary:SetText((data.percent and (FS.L.M_GEAR_DURABILITY .. math.floor(data.percent) .. "%") or FS.L.M_GEAR_DURABILITY_NO_READABLE_VALUES) .. "  |  " .. data.damaged .. FS.L.M_GEAR_DAMAGED .. data.broken .. FS.L.M_GEAR_BROKEN)
    if data.averageItemLevel then f.summary:SetText(f.summary:GetText()..FS.L.M_GEAR_MEAN_EQUIPPED_ILVL..string.format("%.1f",data.averageItemLevel)) end
    for i, row in ipairs(f.rows) do
        local item = data.items[i]
        row.icon:SetTexture(item.icon); row.name:SetText(item.label .. (item.equipped and (": " .. (item.name or FS.L.M_GEAR_LOADING_ITEM)) or ""))
        row.status:SetText(not item.equipped and FS.L.WORD_EMPTY or item.percent and (math.floor(item.percent) .. "%  |  " .. item.current .. "/" .. item.maximum) or FS.L.M_GEAR_NO_DURABILITY_VALUE)
        if item.itemLevel then row.status:SetText(FS.L.M_GEAR_ILVL..item.itemLevel.." | "..row.status:GetText()) end
        local low = item.percent and item.percent <= FS.db.gear.warningPercent
        row.status:SetTextColor(low and 1 or 0.65, low and 0.35 or 0.8, low and 0.2 or 0.9)
    end
    local quote = V:RepairQuote()
    f.repair:SetText(V.repairConfirmation and FS.L.M_GEAR_CONFIRM_REPAIR or FS.L.WORD_REPAIR_GEAR)
    f.repair:SetEnabled(V:CanTransact() and quote ~= nil and not V.busy)
    f.message:SetText(V.merchantOpen and (V.status or (quote and (FS.L.M_GEAR_REPAIR_QUOTE .. V:Money(quote.cost)) or FS.L.M_GEAR_THIS_MERCHANT_CANNOT_REPAIR_YOUR_GEAR)) or FS.L.M_GEAR_VISIT_A_REPAIR_MERCHANT_TO_REPAIR)
end
function G:CreateSettings(host)
    local f = CreateFrame("Frame", nil, host, "BackdropTemplate"); host.gearSettings = f; self.settings = f
    skin(f); f:SetSize(892, 420); f:SetPoint("TOPLEFT", 24, FS.settingsTop); f:SetFrameLevel(host:GetFrameLevel() + 30); f:EnableMouse(true)
    f.back = button(f, FS.L.M_GEAR_BACK_TO_CONTROL_CENTER, 20, -12, 220, function() f:Hide() end)
    label(f, FS.L.M_GEAR_GEAR_SETTINGS, 260, -20, 490)
    label(f, FS.L.M_GEAR_TRACK_YOUR_EQUIPMENT_AND_KNOW_WHEN, 20, -64, 850)
    f.indicator = button(f, "", 20, -110, 400, function() FS.db.gear.showButton = not FS.db.gear.showButton; self:SettingsChanged() end)
    label(f, FS.L.M_GEAR_A_SMALL_BUTTON_NEAR_YOUR_BAGS, 20, -147, 400)
    f.warn = button(f, "", 450, -110, 400, function() FS.db.gear.warn = not FS.db.gear.warn; self:SettingsChanged() end)
    label(f, FS.L.M_GEAR_SHOW_ONE_MESSAGE_WHEN_EQUIPMENT_BECOMES, 450, -147, 400)
    f.threshold = button(f, "", 20, -200, 400, function()
        local levels = { [25] = 50, [50] = 10, [10] = 25 }; FS.db.gear.warningPercent = levels[FS.db.gear.warningPercent] or 25; self:SettingsChanged()
    end)
    label(f, FS.L.M_GEAR_BASED_ON_YOUR_MOST_DAMAGED_EQUIPPED, 20, -237, 400)
    label(f, FS.L.M_GEAR_REPAIR_FUNDS_LIMITS_AND_AUTOMATIC_REPAIRS, 20, -314, 850)
    f:Hide(); return f
end
function G:RefreshSettings()
    local f = self.settings; if not f or not f:IsShown() then return end
    f.indicator:SetText(FS.L.M_GEAR_SHOW_GEAR_BUTTON .. (FS.db.gear.showButton and FS.L.WORD_ON or FS.L.WORD_OFF))
    f.warn:SetText(FS.L.M_GEAR_LOW_DURABILITY_WARNING .. (FS.db.gear.warn and FS.L.WORD_ON or FS.L.WORD_OFF))
    f.threshold:SetText(FS.L.M_GEAR_WARN_AT .. FS.db.gear.warningPercent .. "%")
end
