-- Offline WoW API fixtures for FS2 tests and preview captures. Never loaded by the addon.

TEST = { timers = {}, frames = {}, childrenByParent = {}, now = 0, money = 1000000, bags = {}, data = {}, merchant = {}, buyback = {},
    actions = {}, delay = 0.25, guid = 0, repair = 0, guildMoney = 1000000, guildAllowance = 1000000 }
local function copy(t) local v = {}; for k,x in pairs(t) do v[k] = x end; return v end
function After(delay, action)
    local at = TEST.now + delay
    local list = TEST.timers
    local lo, hi = 1, #list + 1
    while lo < hi do
        local mid = math.floor((lo + hi) / 2)
        if list[mid].at < at then lo = mid + 1 else hi = mid end
    end
    table.insert(list, lo, {at = at, action = action})
end
function Drain()
    local steps = 0
    while #TEST.timers > 0 do
        local timer = table.remove(TEST.timers, 1)
        TEST.now = timer.at
        timer.action()
        steps = steps + 1
        assert(steps < 1000, 'Timer loop')
    end
end
C_Timer = {After = After}
local M = {}
function M:SetAttribute(k,v) assert(not TEST.combat, 'Protected attributes cannot change in combat'); self.attributes[k]=v end
function M:GetAttribute(k) return self.attributes[k] end
function RegisterStateDriver(f,state,condition) f.stateDriver=condition end
function EnterCombat()
    TEST.combat=true
    for _,f in ipairs(TEST.frames) do if f.stateDriver and f:GetAttribute('_onstate-combat') then f:Hide() end end
end
function M:SetScript(k,v) self.scripts[k] = v end
function M:GetScript(k) return self.scripts[k] end
function M:HasScript(k)
    return k ~= 'PostClick' or self.kind == 'Button' or self.kind == 'CheckButton' or self.kind == 'DropdownButton'
end
function M:HookScript(k, f)
    assert(self:HasScript(k), 'PostClick requires a button')
    local old = self.scripts[k]
    self.scripts[k] = function(...) if old then old(...) end; f(...) end
end
function M:RegisterEvent(k) self.events[k] = true end
function M:UnregisterEvent(k) self.events[k] = nil end
function M:CreateFontString() return CreateFrame('FontString',nil,self) end
function M:CreateTexture() return CreateFrame('Texture',nil,self) end
function M:AddMaskTexture(mask) self.masks=self.masks or {}; self.masks[mask]=true end
function M:RemoveMaskTexture(mask) if self.masks then self.masks[mask]=nil end end
function M:CreateLine() return CreateFrame('Line',nil,self) end
function M:SetThickness(value) self.thickness=value end
function M:SetStartPoint(...) self.startPoint={...} end
function M:SetEndPoint(...) self.endPoint={...} end
function M:CreateAnimationGroup() return CreateFrame('AnimationGroup',nil,self) end
function M:CreateAnimation() return CreateFrame('Animation',nil,self) end
function M:Play() self.playing = true end
function M:Stop() self.playing = false end
function M:IsPlaying() return self.playing end
function M:SetSize(w,h) self.w,self.h = w,h end
function M:SetWidth(w) self.w = w end
function M:SetHeight(h) self.h = h end
function M:GetWidth() return self.w or 140 end
function M:GetHeight() return self.h or 140 end
function M:GetFrameLevel() return self.frameLevel or 1 end
function M:GetFrameStrata() return self.frameStrata or 'MEDIUM' end
function M:GetName() return self.name end
function M:GetScale() return self.frameScale or (type(self.scale)=="number" and self.scale) or 1 end
function M:GetAlpha() return self.alpha or 1 end
function M:SetAlpha(value) self.alpha=value end
function M:IsMouseEnabled() return self.mouse ~= false end
function M:EnableMouse(value) self.mouse=value end
function M:EnableKeyboard(value) self.keyboard=value end
function M:SetPropagateKeyboardInput(value) self.propagate=value end
function M:GetNumPoints() return self.point and 1 or 0 end
function M:GetPoint() if self.point then return unpack(self.point) end end
function M:SetStatusBarTexture(value) self.barTexture=value end
function M:GetStatusBarTexture() local t=CreateFrame('Texture'); t:SetTexture(self.barTexture); return t end
function M:GetTexture() return self.texture end
function M:SetStatusBarColor(...) self.barColor={...} end
function M:GetStatusBarColor() return unpack(self.barColor or {0,1,0,1}) end
function M:SetMinMaxValues(lo,hi) self.minimum,self.maximum=lo,hi end
function M:SetValue(value)
    local changed=self.value~=value
    self.value=value
    if changed and self.kind=='Slider' and self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,value) end
end
function M:GetValue() return self.value or 0 end
function M:SetReverseFill(value) self.reverse=value end
function M:SetTexCoord(...) self.coords={...} end
function M:SetAtlas(atlas) self.atlas=atlas end
function M:GetAtlas() return self.atlas end
function M:GetTexCoord() return unpack(self.coords or {0,1,0,1}) end
function M:SetUnit(unit) self.unit=unit end
function M:SetFrameLevel(v) self.frameLevel = v end
function M:SetClipsChildren(value) self.clipsChildren=value end
function M:GetEffectiveScale() return 1 end
function M:GetCenter() return 500,400 end
function M:GetID() return self.id end
function M:GetBagID() return self.bag end
function M:GetParent() return self.parent end
function M:SetParent(parent)
    assert(not TEST.combat)
    local old=self.parent
    if type(old)=='table' then
        local list=TEST.childrenByParent[old]
        if list then for i,f in ipairs(list) do if f==self then table.remove(list,i); break end end end
    end
    self.parent=parent
    if type(parent)=='table' then
        TEST.childrenByParent[parent]=TEST.childrenByParent[parent] or {}
        table.insert(TEST.childrenByParent[parent],self)
    end
end
function M:SetFont(path,size,flags) self.font={path,size,flags} end
function M:GetStringHeight()
    local _,size=self:GetFont()
    local chars=math.max(1,math.floor(self:GetWidth()/(size*.6)))
    return math.max(1,math.ceil(#self:GetText()/chars))*size
end
function M:GetFont() return unpack(self.font or {'Fonts\\FRIZQT__.TTF',12,''}) end
function M:GetShadowOffset() return unpack(self.shadowOffset or {0,0}) end
function M:SetShadowOffset(x,y) self.shadowOffset={x,y} end
function M:GetObjectType() return self.kind end
function M:GetDrawLayer() return self.layer or 'ARTWORK' end
function M:SetDrawLayer(layer,sublevel) self.layer=layer; self.sublevel=sublevel end
function M:GetRegions()
    local result={}; local list=TEST.childrenByParent[self]
    if list then for _,f in ipairs(list) do if f.kind=='Texture' or f.kind=='FontString' then result[#result+1]=f end end end
    return unpack(result)
end
function M:GetChildren()
    local result={}; local list=TEST.childrenByParent[self]
    if list then for _,f in ipairs(list) do if f.kind~='Texture' and f.kind~='FontString' then result[#result+1]=f end end end
    return unpack(result)
end
function M:Click(mouse)
    if self.enabled==false then return end
    if self.scripts.OnClick then self.scripts.OnClick(self,mouse or 'LeftButton') end
    if self.scripts.PostClick then self.scripts.PostClick(self,mouse or 'LeftButton') end
end
function M:SetID(id) self.id = id end
function M:SetPoint(...)
    local _,relative=...
    assert(relative~=self and not (type(relative)=='string' and relative==self.name), 'Cannot anchor to itself')
    self.point = {...}
end
function M:SetText(t) self.text = t; if self.fontString then self.fontString:SetText(t) end end
function M:SetTextColor(...) self.textColor={...} end
function M:GetTextColor() return unpack(self.textColor or {1,1,1,1}) end
function M:GetText() return self.text or '' end
function M:GetNormalTexture() return self.normalRegion end
function M:GetPushedTexture() return self.pushedRegion end
function M:GetDisabledTexture() return self.disabledRegion end
function M:GetHighlightTexture() return self.highlightRegion end
function M:IsEnabled() return self.enabled ~= false end
function M:SetDesaturated(value) self.desaturated=value end
function M:SetCooldown(start,duration) self.cooldownStart,self.cooldownDuration=start,duration end
function GetTime() return TEST.now end
C_NewItems={}
function C_NewItems.IsNewItem(bag,slot) return TEST.newItems and TEST.newItems[bag..':'..slot] or false end
function C_NewItems.RemoveNewItem(bag,slot) if TEST.newItems then TEST.newItems[bag..':'..slot]=nil end end
function GetInventoryItemID(unit,slot) local row=TEST.equipment and TEST.equipment[slot]; return row and row.id end
function GetInventoryItemLink(unit,slot) local id=GetInventoryItemID(unit,slot); return id and ('item:'..id) end
function GetInventoryItemTexture(unit,slot) return GetInventoryItemID(unit,slot) and 134400 end
function GetInventoryItemDurability(slot) local row=TEST.equipment and TEST.equipment[slot]; if row then return row.current,row.maximum end end
function M:SetTexture(t) self.texture = t end
function M:SetNormalTexture(t) self.normalTexture = t end
function M:SetVertexColor(...) self.color = {...} end
-- Real frame scale is independent of Lua fields such as settings.scale buttons.
function M:SetScale(v) self.frameScale=v; if type(self.scale)~="table" then self.scale=v end end
function M:SetChecked(v) self.checked = v end
function M:GetChecked() return self.checked end
function M:SetEnabled(v) self.enabled = v end
function M:SetMultiLine(value) assert(self.kind=='EditBox'); self.multiLine=value end
function M:SetScrollChild(child) assert(self.kind=='ScrollFrame' and child.parent==self); self.scrollChild=child end
function M:SetVerticalScroll(value) assert(self.kind=='ScrollFrame'); self.verticalScroll=value end
function M:GetVerticalScroll() return self.verticalScroll or 0 end
function M:SetOrientation(value) self.orientation=value end
function M:SetValueStep(value) self.valueStep=value end
function M:SetObeyStepOnDrag(value) self.obeyStep=value end
function M:SetThumbTexture(value) self.thumb=self:CreateTexture(); self.thumb:SetTexture(value) end
function M:GetThumbTexture() return self.thumb end

function M:HighlightText(first,last) self.highlighted={first or 0,last or #self:GetText()} end
function M:HasFocus() return self.focus end
function M:ClearFocus() self.focus = false end
function M:SetFocus() self.focus = true end
function M:Show()
    local changed = not self.shown; self.shown = true
    if changed and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function M:Hide() self.shown = false; if self.scripts.OnHide then self.scripts.OnHide(self) end end
function M:SetShown(v) if v then self:Show() else self:Hide() end end
function M:IsShown() return self.shown and (not self.parent or self.parent:IsShown()) end
function M:AddLine(text) self.lines[#self.lines+1] = text end
function M:AddMessage(text) self.lines[#self.lines+1] = text end
function M:SetOwner(owner,anchor,x,y) self.owner=owner; self.tooltipAnchor={anchor,x,y} end
for _,k in ipairs({'ClearAllPoints','SetAllPoints','SetFrameStrata','SetClampedToScreen','SetMovable',
    'RegisterForDrag','RegisterForClicks','SetBackdrop','StartMoving','StopMovingOrSizing','SetJustifyH','EnableMouseWheel',
    'SetJustifyV','SetWordWrap','SetHighlightTexture','SetAutoFocus','SetColorTexture',
    'SetFontString','SetFontObject','SetTextInsets','SetMaxLetters','SetBackdropColor','SetBackdropBorderColor','SetLooping','SetFromAlpha','SetToAlpha','SetDuration','SetHyperlink'}) do M[k] = function() end end
function M:SetFontString(region) self.fontString=region end
function M:GetFontString() return self.fontString end
function M:SetBackdropBorderColor(...) self.border={...} end
function M:GetBackdropBorderColor() return unpack(self.border or {1,1,1,1}) end
function M:SetBackdropColor(...) self.backdropColor={...} end
function M:SetColorTexture(...) self.color={...} end
function M:SetFrameStrata(value) self.frameStrata=value end
function M:SetAllPoints(...) self.allPoints={...} end
function CreateFrame(kind,name,parent,template)
    local f = setmetatable({name=name,kind=kind,template=template,attributes={},scripts={},events={},shown=true,parent=parent,lines={}}, {
        __index = function(t,k)
            -- Text regions do not implement Frame's mouse/script methods.
            if t.kind=='FontString' and (k=='HookScript' or k=='SetScript' or k=='GetScript' or k=='EnableMouse') then return nil end
            if M[k] then return M[k] end; return nil
        end})
    if template and template:find('SecureActionButtonTemplate',1,true) then
        f.scripts.OnClick=function(control,mouse,down)
            if control:GetAttribute('type')=='click' and not down then control:GetAttribute('clickbutton'):Click(mouse); return end
            if down or TEST.combat then return end
            local suffix=mouse=='RightButton' and '2' or '1'
            if control:GetAttribute('type'..suffix)=='item' then
                TEST.secureUses=(TEST.secureUses or 0)+1
                TEST.lastSecureItem=control:GetAttribute('item'..suffix)
            end
        end
    end
    if name then _G[name] = f end
    TEST.frames[#TEST.frames+1] = f
    if type(parent)=='table' then
        TEST.childrenByParent[parent]=TEST.childrenByParent[parent] or {}
        table.insert(TEST.childrenByParent[parent], f)
    end
    return f
end
UIParent = CreateFrame('Frame'); UIParent:SetSize(1920,1080)
function CreateFont(name) return CreateFrame('Font',name) end
TEST.units={player={name='Player',player=true,class='MAGE',health=80,maxHealth=100,power=50,maxPower=100},target={name='Enemy',enemy=true,health=50,maxHealth=100,power=20,maxPower=100}}
function UnitExists(unit) return TEST.units[unit]~=nil end
function UnitName(unit) return TEST.units[unit] and TEST.units[unit].name end
function UnitIsPlayer(unit) return TEST.units[unit] and TEST.units[unit].player or false end
function UnitClass(unit) return 'Class',TEST.units[unit] and TEST.units[unit].class end
function UnitCanAttack(_,unit) return TEST.units[unit] and TEST.units[unit].enemy or false end
function UnitReaction(unit) return TEST.units[unit] and TEST.units[unit].reaction or 5 end
function UnitHealth(unit) return TEST.units[unit] and TEST.units[unit].health or 0 end
function UnitHealthMax(unit) return TEST.units[unit] and TEST.units[unit].maxHealth or 0 end
function UnitIsDeadOrGhost(unit) return TEST.units[unit] and TEST.units[unit].dead or false end
function UnitPowerType(unit) return 0,'MANA' end
function UnitPower(unit) return TEST.units[unit] and TEST.units[unit].power or 0 end
function UnitPowerMax(unit) return TEST.units[unit] and TEST.units[unit].maxPower or 0 end
function SetPortraitTexture(texture,unit) texture.portraitUnit=unit end
function RegisterUnitWatch(f) assert(not TEST.combat); f.watched=true; f:SetShown(UnitExists(f:GetAttribute('unit'))) end
function UnregisterUnitWatch(f) assert(not TEST.combat); f.watched=false end
function hooksecurefunc(target,name,callback)
    if type(target)=='string' then local old=_G[target]; _G[target]=function(...) local result=old(...); name(...); return result end
    else local old=target[name]; target[name]=function(...) local result=old(...); callback(...); return result end end
end
RAID_CLASS_COLORS={MAGE={r=.25,g=.78,b=.92},WARRIOR={r=.78,g=.61,b=.43}}
PowerBarColor={MANA={r=0,g=.5,b=1}}
PlayerFrame=CreateFrame('Button'); TargetFrame=CreateFrame('Button')
MainActionBar=CreateFrame('Frame','MainActionBar',UIParent); MainActionBar:SetSize(500,40); MainActionBar:SetPoint('BOTTOM',UIParent,'BOTTOM',0,10)
MainActionBar.actionButtons={}; MainActionBar.EndCaps=CreateFrame('Frame',nil,MainActionBar)
for i=1,12 do local b=CreateFrame('Button','ActionButton'..i,MainActionBar); b.icon=b:CreateTexture(); b:SetAttribute('action',i); MainActionBar.actionButtons[i]=b end
C_NamePlate={GetNamePlates=function() return TEST.plates or {} end,GetNamePlateForUnit=function(unit) return TEST.plateMap and TEST.plateMap[unit] end}
Minimap = CreateFrame('Frame')
MerchantFrame = CreateFrame('Frame')
GameTooltip = CreateFrame('Frame')
DEFAULT_CHAT_FRAME = CreateFrame('Frame')
SlashCmdList, UISpecialFrames = {}, {}
NUM_TOTAL_EQUIPPED_BAG_SLOTS = 4
function ReloadUI() TEST.reloads=(TEST.reloads or 0)+1 end
-- The game client provides this registry; the addon only adds its own dialog to it.
StaticPopupDialogs={}
function InCombatLockdown() return TEST.combat or false end
function CursorHasItem() return TEST.cursor ~= nil end
function InRepairMode() return TEST.repairMode or false end
function SpellIsTargeting() return TEST.targeting or false end
function CanSellItems() return TEST.canSell ~= false end
function ClearCursor()
    if TEST.cursor and TEST.cursor.source then
        local item = TEST.bags[TEST.cursor.source.bag][TEST.cursor.source.slot]
        if item then item.stackCount = item.stackCount + TEST.cursor.stackCount end
    end
    TEST.cursor = nil
end
function GetCursorInfo() if TEST.cursor then return 'item',TEST.cursor.itemID,'item:'..TEST.cursor.itemID end end
function GetCursorPosition() return 520,410 end
function GetMoney() return TEST.money end
function date() return '2026-10-04 12:00' end
function issecretvalue() return false end
function IsInGuild() return TEST.inGuild or false end
function CanGuildBankRepair() return TEST.guildCanRepair ~= false end
function GetGuildBankWithdrawMoney() return TEST.guildAllowance end
function GetGuildBankMoney() return TEST.guildMoney end
function CanMerchantRepair() return TEST.canRepair ~= false end
function GetRepairAllCost() return TEST.repair, TEST.repair > 0 end
function RepairAllItems(guild)
    TEST.actions[#TEST.actions+1] = {kind='repair',guild=guild}
    if TEST.failRepair then return end
    After(TEST.delay, function()
        if guild then TEST.guildMoney = TEST.guildMoney - TEST.repair else TEST.money = TEST.money - TEST.repair end
        TEST.repair = 0
    end)
end
C_Container = {}
function C_Container.GetContainerItemCooldown(bag,slot)
    local row=TEST.cooldowns and TEST.cooldowns[bag..':'..slot]
    if row then return row.start,row.duration,row.enabled end
    return 0,0,1
end
function C_Container.GetContainerNumSlots(bag) return TEST.bagSizes and TEST.bagSizes[bag] or (bag == 0 and 16 or 0) end
function C_Container.SortBags() TEST.sortCalls=(TEST.sortCalls or 0)+1 end
function C_Container.GetContainerNumFreeSlots(bag)
    local n = 0
    for slot=1,C_Container.GetContainerNumSlots(bag) do if not TEST.bags[bag] or not TEST.bags[bag][slot] then n=n+1 end end
    return n,0
end
function C_Container.GetContainerItemInfo(bag,slot)
    local item = TEST.bags[bag] and TEST.bags[bag][slot]
    return item and copy(item)
end
function C_Container.GetContainerItemQuestInfo(bag,slot)
    local info = TEST.bags[bag][slot]
    return { isQuestItem = info.quest or false, questID=info.questID }
end
function C_Container.GetContainerItemEquipmentSetInfo(bag,slot) return TEST.bags[bag][slot].inSet or false end
function C_Container.GetContainerItemPurchaseInfo(bag,slot)
    if TEST.bags[bag][slot].refundable then return {refundSeconds=900} end
end
function C_Container.SplitContainerItem(bag,slot,quantity)
    if TEST.failSplit then return end
    local source = TEST.bags[bag][slot]
    assert(not TEST.cursor and quantity > 0 and quantity < source.stackCount)
    TEST.cursor = copy(source)
    TEST.guid = TEST.guid + 1
    TEST.cursor.guid = 'guid-'..TEST.guid
    TEST.cursor.stackCount = quantity
    TEST.cursor.source = {bag=bag,slot=slot}
    source.stackCount = source.stackCount - quantity
end
function C_Container.PickupContainerItem(bag,slot)
    if TEST.failPlace then return end
    TEST.bags[bag] = TEST.bags[bag] or {}
    local previous = TEST.bags[bag][slot]
    TEST.bags[bag][slot] = TEST.cursor
    if TEST.cursor then TEST.cursor.source = nil end
    TEST.cursor = previous
end
function C_Container.UseContainerItem(bag,slot)
    local item = TEST.bags[bag][slot]
    if TEST.targeting then
        TEST.actions[#TEST.actions+1]={kind='spell-target',bag=bag,slot=slot,id=item.itemID}
        if TEST.data[item.itemID].petFood then
            item.stackCount=item.stackCount-1; if item.stackCount==0 then TEST.bags[bag][slot]=nil end
            TEST.targeting=false
        end
        return
    end
    if not MerchantFrame:IsShown() then
        local data=TEST.data[item.itemID]
        assert(data.equippable, 'Only equipment uses the direct container route away from merchants')
        TEST.actions[#TEST.actions+1]={kind='equip',bag=bag,slot=slot,id=item.itemID}
        local function equip()
            if TEST.bags[bag][slot]~=item then return end
            TEST.equippedItem=item; TEST.bags[bag][slot]=nil
        end
        if data.bindOnEquip then TEST.bindPrompt={bag=bag,slot=slot,accept=equip}
        else equip() end
        return
    end
    TEST.actions[#TEST.actions+1] = {kind='sale',id=item.itemID,count=item.stackCount}
    if TEST.failSale then return end
    After(TEST.delay, function()
        if TEST.bags[bag][slot] ~= item then return end
        local price = TEST.data[item.itemID].price * item.stackCount
        TEST.money = TEST.money + price
        table.insert(TEST.buyback,{id=item.itemID,count=item.stackCount,price=price})
        while #TEST.buyback > 12 do table.remove(TEST.buyback,1) end
        TEST.bags[bag][slot] = nil
    end)
end
C_Item = {}
function C_Item.IsEquippableItem(link)
    local id=tonumber(tostring(link):match('item:(%d+)'))
    return TEST.data[id] and TEST.data[id].equippable or false
end
function C_Item.RequestLoadItemDataByID(id) TEST.requested = id end
function C_Item.GetItemInfo(id)
    if type(id)=='string' then id = tonumber(string.match(id,'item:(%d+)')) end
    local d = TEST.data[id]
    if not d or d.pending then return nil end
    return d.name or ('Test item '..id),'item:'..id,d.quality or 0,1,1,'Type','Subtype',d.maxStack or 20,'',134400,d.price or 10,d.classID or 0,d.subclassID
end
function C_Item.GetItemGUID(location)
    return TEST.bags[location.bag] and TEST.bags[location.bag][location.slot] and TEST.bags[location.bag][location.slot].guid
end
ItemLocation = {}
function ItemLocation:CreateFromBagAndSlot(bag,slot) return {bag=bag,slot=slot} end
function GetMerchantNumItems() return #TEST.merchant end
function GetMerchantItemID(i) return TEST.merchant[i].id end
function GetMerchantItemMaxStack(i) return TEST.merchant[i].maxStack or 20 end
C_MerchantFrame = {}
function C_MerchantFrame.GetItemInfo(i)
    local m = TEST.merchant[i]
    return {name='Merchant item',texture=134400,price=m.price,stackCount=m.bundle or 1,
        numAvailable=m.stock or -1,isPurchasable=not m.unavailable,hasExtendedCost=m.extended or false}
end
function AddItem(slot,id,count,props)
    TEST.bags[0] = TEST.bags[0] or {}
    TEST.guid = TEST.guid+1
    local item = {itemID=id,stackCount=count,hyperlink='item:'..id,quality=TEST.data[id].quality or 0,
        iconFileID=134400,isLocked=false,hasLoot=false,hasNoValue=false,guid='guid-'..TEST.guid}
    for k,v in pairs(props or {}) do item[k]=v end
    TEST.bags[0][slot] = item
    return item
end
function BuyMerchantItem(i,count)
    TEST.actions[#TEST.actions+1] = {kind='purchase',index=i,count=count}
    if TEST.failBuy then return end
    local m = TEST.merchant[i]
    local price = count*m.price/(m.bundle or 1)
    assert(count % (m.bundle or 1) == 0 and TEST.money >= price)
    After(TEST.delay,function()
        for slot=1,16 do
            if not TEST.bags[0][slot] then
                AddItem(slot,m.id,count)
                TEST.money=TEST.money-price
                if m.stock and m.stock >= 0 then m.stock=m.stock-count end
                return
            end
        end
    end)
end
function GetNumBuybackItems() return #TEST.buyback end
function GetBuybackItemInfo(i)
    local b = TEST.buyback[i]
    if b then return 'Buyback item',134400,b.price,b.count end
end
function GetBuybackItemLink(i) local b=TEST.buyback[i]; return b and ('item:'..b.id) end
function BuybackItem(i)
    local b=TEST.buyback[i]
    TEST.actions[#TEST.actions+1]={kind='buyback',id=b.id}
    After(TEST.delay,function()
        for slot=1,16 do
            if not TEST.bags[0][slot] then AddItem(slot,b.id,b.count); TEST.money=TEST.money-b.price; table.remove(TEST.buyback,i); return end
        end
    end)
end
function ResetTest()
    if ForeverSuiteBeta.Context then ForeverSuiteBeta.Context:Clear() end
    if ForeverSuiteBeta.window then ForeverSuiteBeta.window:Hide() end
    ForeverSuiteBeta.modules.Vendor:CloseMerchant()
    if ForeverSuiteBeta.modules.Vendor.window then ForeverSuiteBeta.modules.Vendor.window:Hide() end
    if ForeverSuiteBeta.modules.Vendor.glowWindow then ForeverSuiteBeta.modules.Vendor.glowWindow:Hide() end
    Drain()
    local B=ForeverSuiteBeta.modules.Bags
    if B.window then B.window:Hide(); if B.window.settings then B.window.settings:Hide() end end
    B.search=''; B.selected=nil; B.page=1; B.status=nil; B.collapsed=nil; B.itemOptions=false
    B.newItems=nil; B.recentItems=nil; B.previousTotals=nil; B.sidebarOffset=0; TEST.newItems={}; TEST.cooldowns={}; TEST.equipment={}; TEST.bags={[0]={}}; TEST.data={}; TEST.merchant={}; TEST.buyback={}; TEST.actions={}
    TEST.money=1000000; TEST.repair=0; TEST.guildMoney=1000000; TEST.guildAllowance=1000000
    TEST.combat=false; TEST.targeting=false; TEST.cursor=nil; TEST.repairMode=false
    TEST.failSale=false; TEST.failRepair=false; TEST.failBuy=false; TEST.failSplit=false; TEST.failPlace=false
    TEST.inGuild=false; TEST.canRepair=true; TEST.canSell=true; TEST.delay=0.25
    ForeverSuiteBetaDB={}
    ForeverSuiteBeta:InitializeDatabase()
    ForeverSuiteBeta:SelectLocale()
    local A=ForeverSuiteBeta.modules.AuctionHouse
    A.fullScan=nil; A.open=false; A.enchanter=nil
    if ForeverSuiteBeta.Hub:Writable() then
        ForeverSuiteBeta.Hub:Data().auctionPrices={}; ForeverSuiteBeta.Hub:Data().auctionScanTimes={}; ForeverSuiteBeta.Hub:Data().auctionScanRequests={}
    end
    ForeverSuiteBeta.modules.Vendor.status=nil
    MerchantFrame:Show()
end
function Open() ForeverSuiteBeta.modules.Vendor:OpenMerchant(); Drain() end
function Click(frame) assert(frame:GetScript('OnClick'),'Missing click'); frame:GetScript('OnClick')(frame) end
function FindButton(parent,text)
    local list=TEST.childrenByParent[parent]
    if list then for _,frame in ipairs(list) do if frame.kind=='Button' and frame.text==text then return frame end end end
    error('Button not found: '..text)
end
