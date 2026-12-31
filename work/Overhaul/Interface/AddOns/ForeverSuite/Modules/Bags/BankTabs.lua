local _,FS=...
local K,B,H,T=FS.modules.Bank,FS.modules.Bags,FS.HUD,FS.Tools
local Editor=FS.BankTabEditor

-- A physical bank bag has no native tab editor. Keep its label outside
-- profiles and exports. Account storage is shared, personal storage is not.
local function localRecord(account,create)
    if account then return FS.Hub:Data() end
    local key=FS.Extensions:CharacterKey()
    if not key then return end
    local records=FS.Hub:Characters()
    if not records[key] and create then FS.Hub:RecordIdentity() end
    if type(records[key])=="table" then return records[key] end
end
function K:TabDetails(bag,ordinal,name,data,physical)
    local account=self:Data().account
    local p={kind=self:BankType(),account=account,bag=bag,tab=ordinal,ordinal=ordinal,
        session=self.session,name=name,physical=physical}
    if data and (not H:Safe(data.icon) or not H:Safe(data.name)) then return p end
    p.icon=data and self:TabIconID(data.icon) or nil
    if physical or not data or not C_Bank or not C_Bank.UpdateBankTabSettings then
        local record=localRecord(account)
        local labels=record and record.bankTabLabels
        local label=type(labels)=="table" and labels[bag]
        if type(label)=="table" then
            if T:Text(label.name)~="" then p.name=label.name end
            p.icon=self:TabIconID(label.icon) or p.icon
        end
        p.icon=p.icon or 133628
        p.localOnly=true
        p.editable=not FS.databaseReadOnly and FS.Hub:Writable() and (account or FS.Extensions:CharacterKey()~=nil)
    elseif T:Number(data.depositFlags) and data.depositFlags>=0 and data.depositFlags%1==0 then
        p.flags=data.depositFlags
        p.editable=true
    end
    return p
end
local function liveTab()
    if not K:IsCustomOpen() or K.unavailable or not K.activeBag then return end
    local ids,incomplete,names,data=K:BagIDs()
    if incomplete then return end
    for i,bag in ipairs(ids) do
        if bag==K.activeBag then
            local physical=T:Call(C_Bank and C_Bank.ShouldUsePlayerBagsInBank)==true
            return K:TabDetails(bag,i,names[bag],data and data[bag],physical)
        end
    end
end
local function same(a,b)
    return a and b and a.editable and b.editable and a.kind==b.kind and a.account==b.account
        and a.session==b.session and a.bag==b.bag and a.ordinal==b.ordinal
        and a.name==b.name and a.icon==b.icon and a.flags==b.flags and a.localOnly==b.localOnly
end
local function idle()
    local ok,kind=pcall(_G.GetCursorInfo)
    return ok and H:Safe(kind) and not kind and not (K.money and K.money.action) and B:Guard()
end
local function changed()
    K:CloseTabDialog()
    K.transferStatus="Tab changed. Select it again before editing."
    K:QueueBankRefresh()
end
local function save()
    local d=K.tabDialog
    if d.action~="edit" or not d.shade:IsShown() then return end
    local p=d.snapshot
    if not idle() or not same(p,liveTab()) then changed(); return end
    local name=Editor.Input(d)
    if not name then Editor.Update(d); return end
    if p.localOnly then
        local record=localRecord(p.account,true)
        if not record then d.feedback:SetText("Local storage unavailable."); return end
        if type(record.bankTabLabels)~="table" then record.bankTabLabels={} end
        record.bankTabLabels[p.bag]={name=name,icon=d.icon}
        K.transferStatus="Saved in ForeverSuite."
    else
        -- WoW expects the real bag ID, not the ordinal. Carry every existing
        -- deposit flag through unchanged, including flags FS2 does not know.
        local ok,result=pcall(C_Bank.UpdateBankTabSettings,p.kind,p.bag,name,tostring(d.icon),p.flags)
        if not ok or not H:Safe(result) or result==false then
            d.feedback:SetText("Could not save this tab."); return
        end
        K.transferStatus="Tab update requested."
    end
    K:CloseTabDialog()
    K:Refresh()
end
function K:EditTab()
    if (self.tabDialog and self.tabDialog.action) or not idle() then return end
    local p=liveTab()
    if not same(self.bagUsage and self.bagUsage[self.activeBag],p) then changed(); return end
    Editor.Create(self,save)
    local title=(p.account and "Account" or "Personal").." bank  ·  Tab "..p.tab
    if p.localOnly then title=title.."  ·  Saved in FS2" end
    Editor.Show(self,p,title)
end

-- Use Blizzard's script-only addon template. Each button is bound to one
-- bank type for its lifetime. Only the player's click opens the game prompt.
local function purchaseButton(f,kind)
    f.purchaseButtons=f.purchaseButtons or {}
    if f.purchaseButtons[kind]~=nil then return f.purchaseButtons[kind] end
    local ok,b=pcall(CreateFrame,"Button",nil,f,"BankPanelPurchaseButtonScriptTemplate,BackdropTemplate")
    if not ok or not b or not b:GetScript("OnClick") then
        if ok and b then b:Hide() end
        f.purchaseButtons[kind]=false
        return
    end
    b:Hide(); b:SetAttribute("overrideBankType",kind)
    b:SetSize(166,30); b:EnableMouse(true)
    local t=b:CreateFontString(nil,"OVERLAY","ForeverSuiteFontSmall")
    t:SetPoint("CENTER"); t:SetSize(156,24); b:SetFontString(t); b.fsLabel=t
    FS.Eclipse:StyleButton(b); B:StorageSkin(b,"button")
    f.purchaseButtons[kind]=b
    return b
end
local function priceText(cost)
    if cost==0 then return "Free" end
    if cost%10000==0 then return string.format("%.0fg",cost/10000) end
    if cost%100==0 and cost<10000 then return (cost/100).."s" end
    return string.format("%.0fg %ds %dc",math.floor(cost/10000),math.floor(cost/100)%100,cost%100)
end
function K:BankSlotState()
    local kind=self:BankType()
    if not kind or self.unavailable or not self:IsCustomOpen() or not C_Bank
        or T:Call(C_Bank.HasMaxBankTabs,kind)==true
        or T:Call(C_Bank.CanPurchaseBankTab,kind)~=true then return end
    local data=T:Call(C_Bank.FetchNextPurchasableBankTabData,kind)
    if type(data)~="table" or not T:Number(data.tabCost) or data.tabCost<0 or data.tabCost%1~=0
        or not H:Safe(data.canAfford) then return end
    local affordable=data.canAfford
    if affordable==nil then
        local money=T:Call(GetMoney)
        affordable=data.tabCost==0 or (T:Number(money) and money>=data.tabCost)
    end
    return data.tabCost,affordable==true,kind
end
function K:RefreshPurchase()
    local f=self.window
    if not f or not f:IsShown() or InCombatLockdown() then return end
    local cost,affordable,kind=self:BankSlotState()
    local b=cost and purchaseButton(f,kind) or nil
    if f.buy and f.buy~=b then f.buy:Hide() end
    f.buy=b
    if not b then return end
    local action=self.physicalBags and #self.tabs>0 and "Buy bag slot" or "Buy tab"
    local title=action.."  ·  "..priceText(cost)
    b:SetText(title); b:SetEnabled(affordable)
    H:SetHelp(b,(self:Data().account and "Account bank" or "Personal bank").."  ·  "..title..
        (affordable and "\nReview the purchase in the confirmation dialog." or "\nNot enough money."))
    b:ClearAllPoints(); b:SetPoint("TOPRIGHT",f.tabTools,"TOPRIGHT")
    b:Show()
end
function K:UpdateTabTools()
    local f=self.window
    local tab=self.bagUsage and self.bagUsage[self.activeBag]
    if self.tabDialog and self.tabDialog.action and not same(self.tabDialog.snapshot,tab) then
        self:CloseTabDialog()
        self.transferStatus="Tab changed. Reopen the editor."
    end
    self:RefreshPurchase()
    self:UpdateBagSlot()
    f.editTab:SetShown(tab and tab.editable or false)
    local edge=f.buy and 174 or 0
    f.editTab:ClearAllPoints(); f.editTab:SetPoint("TOPRIGHT",f.tabTools,"TOPRIGHT",-edge,0)
    if f.editTab:IsShown() then edge=edge+108 end
    f.bagSlot:ClearAllPoints(); f.bagSlot:SetPoint("TOPRIGHT",f.tabTools,"TOPRIGHT",-edge,0)
    if f.bagSlot:IsShown() then edge=edge+146 end
    local text=tab and tab.name or "All tabs  ·  "..#self.tabs
    if self.unavailable then text="Bank data unavailable" end
    f.activeLabel:SetWidth(582-edge); f.activeLabel:SetText(text); H:SetHelp(f.activeLabel,text)
    if tab and tab.editable then H:SetHelp(f.editTab,tab.localOnly and "Save a custom name and icon in ForeverSuite." or
        "Change the name and icon without changing deposit settings.") end
end
