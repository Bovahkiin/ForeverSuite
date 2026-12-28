local _,FS=...
local T=FS.Tools
local B,V,H=FS.modules.Bags,FS.modules.Vendor,FS.HUD
local K=T:Module("Bank","bank",FS.L.M_BAGS_BANK,FS.L.M_BAGS_SEARCH_AND_ORGANIZE_BANK_ITEMS_WHILE,
    {account=false,showEmpty=true},
    {"BANKFRAME_OPENED","BANKFRAME_CLOSED","GUILDBANKFRAME_OPENED","GUILDBANKFRAME_CLOSED","BANK_TABS_CHANGED","PLAYERBANKSLOTS_CHANGED",
        "PLAYERBANKBAGSLOTS_CHANGED","PLAYER_MONEY","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED","PLAYER_REGEN_ENABLED"})
K.options={{key="account",label=FS.L.M_BAGS_SHOW_ACCOUNT_BANK},{key="showEmpty",label=FS.L.M_BAGS_SHOW_EMPTY_BANK_SPACES}}
function K:BankType() return Enum and Enum.BankType and (self:Data().account and Enum.BankType.Account or Enum.BankType.Character) end
function K:BagIDs()
    local ids={}; local kind=self:BankType()
    if kind and C_Bank and C_Bank.FetchPurchasedBankTabData then
        local tabs=T:Call(C_Bank.FetchPurchasedBankTabData,kind)
        if type(tabs)~="table" then return ids,true end
        for _,tab in ipairs(tabs) do
            if type(tab)~="table" or not T:Number(tab.ID) then return ids,true end
            ids[#ids+1]=tab.ID
        end
    elseif not self:Data().account then
        ids[1]=BANK_CONTAINER or -1
        for i=1,(NUM_BANKBAGSLOTS or 7) do ids[#ids+1]=(NUM_BAG_SLOTS or 4)+i end
    end
    return ids
end
-- Returns the price of the next bank tab when it can be bought now. Otherwise returns
-- nil plus the reason to show, or nil alone when there is nothing to offer (account
-- bank, no banker, or every tab already bought). The client sells bank tabs, not slots.
function K:BankSlotState()
    if not self.open or self:Data().account then return nil end
    if not (C_Bank and C_Bank.CanPurchaseBankTab and C_Bank.FetchNextPurchasableBankTabData and C_Bank.PurchaseBankTab)
        or type(_G.StaticPopup_Show)~="function" or type(_G.StaticPopupDialogs)~="table"
        or not _G.StaticPopupDialogs.CONFIRM_BUY_BANK_TAB then
        return nil,FS.L.M_BAGS_THIS_CLIENT_DOES_NOT_OFFER_BANK
    end
    local kind=self:BankType()
    if not kind then return nil,FS.L.M_BAGS_BANK_TAB_PURCHASES_ARE_NOT_AVAILABLE end
    if InCombatLockdown() then return nil,FS.L.M_BAGS_LEAVE_COMBAT_TO_BUY_BANK_TABS end
    if T:Call(C_Bank.HasMaxBankTabs,kind)==true then return nil end
    if not T:Call(C_Bank.CanPurchaseBankTab,kind) then return nil,FS.L.M_BAGS_YOU_CANNOT_BUY_ANOTHER_BANK_TAB end
    local data=T:Call(C_Bank.FetchNextPurchasableBankTabData,kind)
    local cost=type(data)=="table" and (data.tabCost or data.cost) or nil
    if not V:ValidNumber(cost,0,999999998) or cost~=math.floor(cost) then return nil,FS.L.M_BAGS_THE_NEXT_BANK_TAB_COST_IS end
    return cost,nil,kind
end
-- Blizzard only lets the original bank window buy bank tabs; addon code that starts the
-- purchase is blocked. So the button hands off to that window and reports why otherwise.
function K:ShowNativeTabPurchase()
    if InCombatLockdown() then self.transferStatus=FS.L.M_BAGS_LEAVE_COMBAT_TO_BUY_BANK_TABS; self:Refresh(); return end
    self.switchingPane=true; self.switchingPane=false
    self.hideNative=false; self:Native(false)
    self.transferStatus=FS.L.M_BAGS_BUY_THE_TAB_IN_THE_ORIGINAL
    FS:Print(self.transferStatus)
end
function K:BuyBankSlot()
    local cost,reason=self:BankSlotState()
    if cost then self:ShowNativeTabPurchase(); return end
    self.transferStatus=reason or FS.L.M_BAGS_BANK_TAB_PURCHASE_IS_NOT_AVAILABLE
    FS:Print(self.transferStatus)
    self:Refresh()
end
function K:Native(hidden)
    local f=BankFrame; if not f or InCombatLockdown() or (f.IsForbidden and f:IsForbidden()) then return end
    if self.nativeAlpha==nil then
        self.nativeAlpha=f:GetAlpha()
        hooksecurefunc(f,"SetAlpha",function(frame) if self.hideNative and not self.setting then self.setting=true; frame:SetAlpha(0); self.setting=false end end)
    end
    self.hideNative=hidden; self.setting=true; f:SetAlpha(hidden and 0 or self.nativeAlpha); self.setting=false
    FS.modules.Character:NativeMouse(f,hidden)
end
function K:Event(event)
    if event=="BANKFRAME_OPENED" then
        self.open=true; self.guildOpen=false
        -- The bags window opens with the bank; the original bank stays as Blizzard shows it.
        self:Native(false)
        if FS:IsModuleEnabled("Bags") and not InCombatLockdown() then FS.modules.Bags:ShowWindow() end
    elseif event=="BANKFRAME_CLOSED" then
        self.open=false; self.storagePane=nil; self:Native(false)
        if FS.modules.Bags.window and FS.modules.Bags.window:IsShown() and not self.guildOpen then FS.modules.Bags.window:Hide() end
        B:Refresh()
    elseif event=="GUILDBANKFRAME_OPENED" then
        self.open=false; self.guildOpen=true
        if FS:IsModuleEnabled("Bags") and not InCombatLockdown() then FS.modules.Bags:ShowWindow() end
    elseif event=="GUILDBANKFRAME_CLOSED" then
        self.guildOpen=false
        if FS.modules.Bags.window and FS.modules.Bags.window:IsShown() and not self.open then FS.modules.Bags.window:Hide() end
        B:Refresh()
    end
    if self.open and (event=="BANKFRAME_OPENED" or event=="BANK_TABS_CHANGED" or event=="PLAYERBANKSLOTS_CHANGED"
        or event=="PLAYERBANKBAGSLOTS_CHANGED" or event=="BAG_UPDATE_DELAYED" or event=="PLAYER_REGEN_ENABLED") then
        FS.Alts:QueueBank(self)
    end
end


function K:CloseStorageSession()
    self.storagePane=nil
    self.rows={}; self.selected=nil; self.transferStatus=nil; self.categoryIndex=1
    if self.open then
        -- Keep the original bank hidden while the session closes. Restoring it first
        -- would show it for a moment, and it would stay visible if the banker session
        -- cannot be closed. BANKFRAME_CLOSED restores it once the game confirms the close.
        self.open=false
        self:Native(true)
        if _G.CloseBankFrame then T:Call(_G.CloseBankFrame)
        elseif BankFrame and BankFrame.IsShown and BankFrame:IsShown() then T:Call(BankFrame.Hide,BankFrame) end
    else
        self:Native(false)
    end
end

function B:PlaceBankTools(f)
    local button=f.fsContextLauncher
    if not button then return end
    button:SetText(FS.L.M_BAGS_BANK_TOOLS); button:SetWidth(104); H:FitButton(button,1,25)
    button:ClearAllPoints(); button:SetPoint("RIGHT",f.toolSettings,"LEFT",-8,0)
    if not button.fsStorageControl then B:StorageSkin(button,"button"); button.fsStorageControl=true end
end
local settings=K.SettingsChanged
function K:SettingsChanged() settings(self); self:Native(false) end

-- The ForeverSuite bank window is retired. Visiting a banker opens the bags window instead,
-- and the original bank stays as Blizzard shows it. This module keeps the bank state and the
-- deposit helpers the bags window uses; it never creates or shows its own window.
