local _, FS = ...
local V = FS.modules.Vendor

local function builtInProtection(self,item)
    if item.pending then return FS.L.M_VENDOR_ITEM_DATA_NOT_READY end
    if item.quest then return FS.L.M_VENDOR_QUEST_ITEM end
    if item.lootable then return FS.L.M_VENDOR_CONTAINS_LOOT end
    if item.inSet then return FS.L.M_VENDOR_SAVED_EQUIPMENT_SET end
    if item.refundable then return FS.L.M_VENDOR_REFUNDABLE_PURCHASE end
    if self:Settings().alwaysKeep[item.id] then return FS.L.M_VENDOR_ALWAYS_KEEP end
    if self:Settings().protectRare and item.quality >= 3 then return FS.L.M_VENDOR_RARE_OR_HIGHER_QUALITY_PROTECTED end
    if item.noValue or item.price <= 0 then return FS.L.M_VENDOR_NO_VENDOR_VALUE end
end

-- A single callback supplies both answers for this stack. Unknown reserves
-- block the entire item ID, including manual sales and split-stack rechecks.
function V:Protection(item)
    local why=builtInProtection(self,item)
    local rule=self:Settings().rules[item.id]
    local reserve=rule and math.max(rule.keep,rule.target) or 0
    for name,provider in pairs(self.providers) do
        local ok,reason,quantity=pcall(provider,item)
        if not ok or self:IsSecret(reason) or self:IsSecret(quantity)
            or (quantity~=nil and (not self:ValidNumber(quantity,0,100000) or quantity%1~=0)) then
            return FS.L.M_VENDOR_PROTECTION_UNAVAILABLE..name,math.huge
        end
        if reason and not why then
            why=type(reason)=="string" and reason or FS.L.M_VENDOR_PROTECTION_UNAVAILABLE..name
        end
        reserve=math.max(reserve,quantity or 0)
    end
    return why,reserve
end

function V:Reserve(item)
    local _,reserve=self:Protection(item)
    return reserve
end

function V:IsJunk(item)
    local db = self:Settings()
    if item.quality == 0 and db.includeGray then return true, FS.L.M_VENDOR_GRAY_QUALITY end
    local rule = db.rules[item.id]
    if db.mode ~= "auto" and rule and rule.junk then return true, FS.L.M_VENDOR_CUSTOM_JUNK_RULE end
    return false, FS.L.M_VENDOR_NO_MATCHING_JUNK_RULE
end

function V:BuildPlan()
    local items, totals = self:Snapshot()
    local plan = { items = items, totals = totals, sale = {}, value = 0, slots = 0, units = 0, bySlot = {}, reserves = {} }
    local sellableTotals = {}
    -- Protected stacks already satisfy a reserve. Only eligible quantities may be removed.
    for _, item in ipairs(items) do
        local reason,reserve = self:Protection(item)
        item.protection = reason
        item.junk, item.ruleReason = self:IsJunk(item)
        plan.reserves[item.id] = math.max(plan.reserves[item.id] or 0, reserve)
        if not item.protection and item.junk and not item.locked then
            sellableTotals[item.id] = (sellableTotals[item.id] or 0) + item.count
        end
    end
    local remaining = {}
    for id, total in pairs(totals) do
        remaining[id] = math.min(sellableTotals[id] or 0, math.max(0, total - (plan.reserves[id] or 0)))
    end
    -- Small stacks first frees more slots, with stable bag/slot ordering as a tiebreaker.
    table.sort(items, function(a, b)
        if a.count ~= b.count then return a.count < b.count end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
    for _, item in ipairs(items) do
        item.sellCount = 0
        if item.protection then item.reason = item.protection
        elseif item.locked then item.reason = FS.L.M_VENDOR_ITEM_LOCKED
        elseif not item.junk then item.reason = item.ruleReason
        else
            item.sellCount = math.min(item.count, remaining[item.id] or 0)
            remaining[item.id] = (remaining[item.id] or 0) - item.sellCount
            if item.sellCount == 0 then item.reason = FS.L.M_VENDOR_RESERVED_STOCK .. (plan.reserves[item.id] or 0)
            elseif item.sellCount < item.count then item.reason = FS.L.M_VENDOR_SELL .. item.sellCount .. FS.L.M_VENDOR_KEEP .. (item.count - item.sellCount)
            else item.reason = item.ruleReason end
        end
        if item.sellCount > 0 then
            plan.sale[#plan.sale + 1] = item
            plan.value = plan.value + item.price * item.sellCount
            plan.units = plan.units + item.sellCount
            if item.sellCount == item.count then plan.slots = plan.slots + 1 end
        end
        plan.bySlot[item.bag .. ":" .. item.slot] = item
    end
    return plan
end

function V:AvailableSale(item,manual)
    local plan = self:BuildPlan()
    local current = plan.bySlot[item.bag .. ":" .. item.slot]
    if not current or current.id ~= item.id or current.link ~= item.link then return nil,FS.L.M_VENDOR_THIS_ITEM_MOVED_SELECT_IT_AGAIN end
    if item.guid and current.guid ~= item.guid then return nil,FS.L.M_VENDOR_THIS_ITEM_MOVED_SELECT_IT_AGAIN end
    -- Splitting may make the reserved remainder the smaller stack. Recheck the
    -- staged stack against total stock, without reallocating its sale to that
    -- remainder. Only an explicit manual sale may ignore the junk rule.
    if manual or item.manualSale or item.staged then
        if current.protection then return nil,current.protection end
        if current.locked then return nil,FS.L.M_VENDOR_ITEM_LOCKED end
        if not (manual or item.manualSale or current.junk) then return nil,current.ruleReason end
        current.sellCount=math.min(current.count,math.max(0,(plan.totals[current.id] or 0)-(plan.reserves[current.id] or 0)),item.manualLimit or current.count)
        if current.sellCount<=0 then return nil,FS.L.M_VENDOR_KEPT_FOR_YOUR_SAVED_QUANTITY end
        current.manualSale=manual or item.manualSale; current.manualLimit=current.sellCount
        current.staged=item.staged
    end
    if current.sellCount <= 0 then return nil,current.reason or FS.L.M_VENDOR_KEPT_FOR_YOUR_SAVED_QUANTITY end
    return current
end
