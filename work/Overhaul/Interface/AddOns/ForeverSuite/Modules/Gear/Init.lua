local _, FS = ...
local G = { key = "gear", slotNames = { "Head", "Neck", "Shoulders", "Shirt", "Chest", "Waist", "Legs", "Feet", "Wrists", "Hands", FS.L.M_GEAR_FINGER_1, FS.L.M_GEAR_FINGER_2, FS.L.M_GEAR_TRINKET_1, FS.L.M_GEAR_TRINKET_2, "Back", FS.L.M_GEAR_MAIN_HAND, FS.L.M_GEAR_OFF_HAND, "Ranged", "Tabard" } }
FS:RegisterModule("Gear", G)
function G:NormalizeSettings()
    local db, V = FS.db.gear, FS.modules.Vendor
    db.warningPercent = V:ValidNumber(db.warningPercent, 1, 100) or 25
    for _, key in ipairs({ "x", "y" }) do db[key] = V:ValidNumber(db[key], -10000, 10000) or 0 end
end
function G:Snapshot()
    local result = { items = {}, current = 0, maximum = 0, equipped = 0, damaged = 0, broken = 0, lowest = nil, itemLevelTotal=0, itemLevelCount=0 }
    local V = FS.modules.Vendor
    for slot, label in ipairs(self.slotNames) do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
        local icon = GetInventoryItemTexture and GetInventoryItemTexture("player", slot)
        local id = GetInventoryItemID and GetInventoryItemID("player", slot)
        if V:IsSecret(link) then link = nil; result.incomplete = true end
        if V:IsSecret(icon) then icon = nil; result.incomplete = true end
        if V:IsSecret(id) then id = nil; result.incomplete = true end
        local row = { slot = slot, label = label, link = link, icon = icon, id = id, equipped = link ~= nil or id ~= nil or icon ~= nil }
        if row.equipped then
            result.equipped = result.equipped + 1
            local level
            if link or id then
                local name,_,_,baseLevel=FS.Tools:Call(C_Item and C_Item.GetItemInfo,link or id)
                row.name = not V:IsSecret(name) and name or nil
                if C_Item and C_Item.GetDetailedItemLevelInfo then level=FS.Tools:Call(C_Item.GetDetailedItemLevelInfo,link or id) end
                if level==nil then level=baseLevel end
            end
            if FS.Tools:Number(level) and level>0 then
                row.itemLevel=level
                if slot~=4 and slot~=19 then result.itemLevelTotal=result.itemLevelTotal+level; result.itemLevelCount=result.itemLevelCount+1 end
            end
            local current, maximum
            if GetInventoryItemDurability then current, maximum = GetInventoryItemDurability(slot) end
            if not V:IsSecret(current) and not V:IsSecret(maximum) and V:ValidNumber(maximum, 1, 1000000)
                and V:ValidNumber(current, 0, maximum) then
                row.current, row.maximum = current, maximum
                row.percent = current / maximum * 100
                result.current, result.maximum = result.current + current, result.maximum + maximum
                result.lowest = math.min(result.lowest or 100, row.percent)
                if current < maximum then result.damaged = result.damaged + 1 end
                if current == 0 then result.broken = result.broken + 1 end
            end
        end
        result.items[#result.items + 1] = row
    end
    result.percent = result.maximum > 0 and result.current / result.maximum * 100 or nil
    result.averageItemLevel=result.itemLevelCount>0 and result.itemLevelTotal/result.itemLevelCount or nil
    return result
end
local gearEvents={"UPDATE_INVENTORY_DURABILITY","UPDATE_INVENTORY_ALERTS","GET_ITEM_INFO_RECEIVED","MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE","PLAYER_REGEN_ENABLED"}
function G:SyncEvents()
    if not self.events then return end
    local enabled=FS:IsModuleEnabled("Gear")
    if self.watching==enabled then return end
    self.watching=enabled
    for _,event in ipairs(gearEvents) do FS:SetClientEventEnabled(self.events,event,enabled) end
end
function G:Initialize()
    self:NormalizeSettings()
    local frame = CreateFrame("Frame"); self.events = frame
    -- Inventory Review also uses these two events when the indicator is off.
    for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_EQUIPMENT_CHANGED"}) do FS:RegisterClientEvent(frame,event) end
    self:SyncEvents()
    frame:SetScript("OnEvent", function(_,event,slot)
        if event=="PLAYER_EQUIPMENT_CHANGED" then FS.InventoryReview:Equipped(slot)
        elseif event=="PLAYER_ENTERING_WORLD" then FS.InventoryReview:Resume()
        elseif event=="GET_ITEM_INFO_RECEIVED" and self.data then
            if not FS.Tools:Number(slot) then return end
            -- This event carries an item ID, not an equipment slot.
            local found=false
            for _,item in ipairs(self.data.items) do
                if item.equipped and (item.id==slot or not item.id) then found=true; break end
            end
            if not found then return end
        end
        if self.watching then self:Refresh() end
    end)
    self:CreateIndicator(); self:Refresh()
end
function G:Refresh()
    if not FS.db then return end
    local enabled = FS:IsModuleEnabled("Gear")
    if self.indicator then FS.Visibility:SetShown("GearButton",self.indicator,enabled and FS.db.gear.showButton) end
    if not enabled then
        self.data=nil; self.warned=false
        if self.window then self.window:Hide() end
        return
    end
    self.data = self:Snapshot()
    local lowest = self.data.lowest
    if not lowest or lowest > FS.db.gear.warningPercent then self.warned = false
    elseif FS.db.gear.warn and not self.warned and not InCombatLockdown() then
        FS:Print(FS.L.M_GEAR_GEAR_DURABILITY_IS_LOW .. math.floor(lowest) .. FS.L.M_GEAR_ON_YOUR_MOST_DAMAGED_ITEM_VISIT)
        self.warned = true
        if FS.Extensions then FS.Extensions:Alert('Low durability') end
    end
    if self.indicator then
        self.indicator:SetText(FS.L.M_GEAR_GEAR .. (self.data.percent and (math.floor(self.data.percent) .. "%") or "--"))
        self:PaintIndicator()
    end
    self:RefreshWindow(); self:RefreshSettings()
end
function G:SettingsChanged()
    self:NormalizeSettings(); self:SyncEvents(); self:Refresh(); FS:RefreshConfig()
end
function G:ShowWindow(inCenter)
    if not FS:IsModuleEnabled("Gear") then return end
    local panel=self:CreateWindow()
    if FS:UseToolPage(panel,inCenter) then
        if FS:ShowToolPage(panel,self.title) then self:Refresh() end
        return
    end
    FS:CloseSettingsScreens()
    if FS.window then FS.window:Hide() end
    for name, module in FS:EachModule() do
        if name ~= "Gear" and module.window and not InCombatLockdown() then module.window:Hide() end
    end
    panel:Show(); self:Refresh()
end
function G:ToggleWindow()
    if self.window and self.window:IsShown() then self.window:Hide() else self:ShowWindow() end
end
