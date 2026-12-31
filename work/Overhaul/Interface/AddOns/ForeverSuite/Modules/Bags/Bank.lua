local _,FS=...
local T=FS.Tools
local B,V,H=FS.modules.Bags,FS.modules.Vendor,FS.HUD
local K=T:Module("Bank","bank",FS.L.M_BAGS_BANK,FS.L.M_BAGS_SEARCH_AND_ORGANIZE_BANK_ITEMS_WHILE,
    {account=false,showEmpty=true,customWindow=true,customGuildWindow=true},
    {"BANKFRAME_OPENED","BANKFRAME_CLOSED","GUILDBANKFRAME_OPENED","GUILDBANKFRAME_CLOSED","BANK_TABS_CHANGED","PLAYERBANKSLOTS_CHANGED",
        "PLAYER_INTERACTION_MANAGER_FRAME_SHOW","PLAYER_INTERACTION_MANAGER_FRAME_HIDE",
        "GUILDBANKBAGSLOTS_CHANGED","GUILDBANK_ITEM_LOCK_CHANGED","GUILDBANK_UPDATE_TABS","GUILD_ROSTER_UPDATE","GUILDBANKLOG_UPDATE",
        "GUILDBANK_UPDATE_MONEY","GUILDBANK_UPDATE_WITHDRAWMONEY","GUILDBANK_UPDATE_TEXT","GUILDBANK_TEXT_CHANGED","PLAYER_REGEN_DISABLED",
        "PLAYER_ACCOUNT_BANK_TAB_SLOTS_CHANGED","ACCOUNT_MONEY","BAG_CONTAINER_UPDATE","BANK_BAG_SLOT_FLAGS_UPDATED",
        "PLAYERBANKBAGSLOTS_CHANGED","PLAYER_MONEY","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED","PLAYER_REGEN_ENABLED","ITEM_LOCK_CHANGED","BANK_TAB_SETTINGS_UPDATED","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"})
K.session=0
K.noWindowTick=true
K.extraEvents={"ADDON_LOADED"}
-- Bank traffic (especially item info, lock and bag events) only matters
-- during a session. The carried-bags pane can hide the bank temporarily.
function K:WantsEvent(event)
    if event=="ADDON_LOADED" then return not FS.GuildBank.watched end
    if event=="BANKFRAME_OPENED" or event=="BANKFRAME_CLOSED"
        or event=="GUILDBANKFRAME_OPENED" or event=="GUILDBANKFRAME_CLOSED"
        or event=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event=="PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then return true end
    if not self.open and not self.guildOpen then return false end
    if event=="GUILD_ROSTER_UPDATE" or event:find("^GUILDBANK") then return self.guildOpen end
    return true
end
K.options={{key="customWindow",label="Use the ForeverSuite bank window"},
    {key="customGuildWindow",label="Use the ForeverSuite guild bank window"},
    {key="account",label=FS.L.M_BAGS_SHOW_ACCOUNT_BANK},{key="showEmpty",label=FS.L.M_BAGS_SHOW_EMPTY_BANK_SPACES}}
function K:BankType()
    local types=Enum and Enum.BankType
    if not types then return end
    if self:Data().account then return types.Account end
    return types.Character
end
function K:CanAccess(account)
    if not self.open or self.guildOpen or InCombatLockdown() then return false end
    local types=Enum and Enum.BankType
    if account and not (types and types.Account and C_Bank and C_Bank.FetchPurchasedBankTabData) then return false end
    local kind=types and (account and types.Account or types.Character)
    if kind and C_Bank then
        if C_Bank.CanViewBank and T:Call(C_Bank.CanViewBank,kind)~=true then return false end
        if C_Bank.CanUseBank and T:Call(C_Bank.CanUseBank,kind)~=true then return false end
    end
    return true
end
-- Some clients use tab ordinals as IDs, others use real bag indices. Never
-- mistake a carried bag for a bank tab or mix personal and account storage.
function K:BagIDs()
    local ids,labels,details={},{},{}
    local kind=self:BankType()
    local account=self:Data().account
    if not self:CanAccess(account) then return ids,true end
    if kind and C_Bank and C_Bank.FetchPurchasedBankTabData then
        local tabs=T:Call(C_Bank.FetchPurchasedBankTabData,kind)
        if not H:Safe(tabs) or type(tabs)~="table" then return ids,true end
        local index=Enum.BagIndex or {}
        local prefix=account and "AccountBankTab_" or "CharacterBankTab_"
        local valid={}
        for i=1,20 do
            local bag=index[prefix..i]
            if T:Number(bag) then valid[bag]=true end
        end
        local ordinalIDs=false
        for i,tab in ipairs(tabs) do
            if not H:Safe(tab) or type(tab)~="table" or not H:Safe(tab.bankType)
                or (tab.bankType~=nil and tab.bankType~=kind) then return ids,true end
            local id=tab.ID
            if not T:Number(id) then return ids,true end
            if i==1 then ordinalIDs=id==1 and index[prefix..1]~=nil end
            if ordinalIDs then
                if id~=i then return ids,true end
                id=index[prefix..i]
            elseif next(valid) and not valid[id] then return ids,true end
            if not T:Number(id) or id%1~=0 or labels[id] or (id>=0 and id<=V:BagLimit()) then return ids,true end
            ids[#ids+1]=id
            details[id]=tab
            local label=T:Text(tab.name)
            labels[id]=label~="" and label or "Tab "..i
        end
    elseif not account and Enum and Enum.BagIndex and Enum.BagIndex.CharacterBankTab_1 then
        for i=1,20 do
            local bag=Enum.BagIndex["CharacterBankTab_"..i]
            if not T:Number(bag) then break end
            if bag<=V:BagLimit() then return ids,true end
            local n=T:Call(C_Container.GetContainerNumSlots,bag)
            if T:Number(n) and n>0 then ids[#ids+1]=bag; labels[bag]="Tab "..i end
        end
    elseif not account then
        ids[1]=BANK_CONTAINER or -1
        labels[ids[1]]="Bank"
        for i=1,(NUM_BANKBAGSLOTS or 7) do
            local bag=V:BagLimit()+i
            ids[#ids+1]=bag; labels[bag]="Bag "..i
        end
    end
    return ids,false,labels,details
end
function K:SetNativeHidden(f,hidden)
    if not f or InCombatLockdown() or (f.IsForbidden and f:IsForbidden()) then return end
    if not hidden and not self.hideNative then return end
    if self.nativeAlpha==nil then
        self.nativeAlpha=f:GetAlpha()
        hooksecurefunc(f,"SetAlpha",function(frame) if self.hideNative and not self.setting and not InCombatLockdown() then self.setting=true; frame:SetAlpha(0); self.setting=false end end)
    end
    if hidden and not self.hideNative then self.nativeAlpha=f:GetAlpha() end
    self.hideNative=hidden; self.setting=true; f:SetAlpha(hidden and 0 or self.nativeAlpha); self.setting=false
    FS.modules.Character:NativeMouse(f,hidden)
end
function K:Native(hidden)
    self:SetNativeHidden(BankFrame,hidden)
end
function K:Event(event,id)
    local guild=FS.GuildBank
    if event=="ADDON_LOADED" then
        if guild:WatchNative() then self:SyncLifecycle() end
        return
    end
    if event=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" or event=="PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        local types=Enum and Enum.PlayerInteractionType
        if not types or not types.GuildBanker or not H:Safe(id) or id~=types.GuildBanker then return end
        event=event=="PLAYER_INTERACTION_MANAGER_FRAME_SHOW" and "GUILDBANKFRAME_OPENED" or "GUILDBANKFRAME_CLOSED"
    end
    if event=="GUILDBANKFRAME_OPENED" and self.guildOpen then
        if not guild:Ready() then guild:Open() end
        return
    end
    if event=="GUILDBANKFRAME_CLOSED" and not self.guildOpen then return end
    if event=="BANKFRAME_CLOSED" and self.guildOpen then return end
    if event=="BANKFRAME_OPENED" then
        if self.guildOpen then guild:Dismiss() end
        self.closeBagsPending=nil; self.closePending=nil
        self:EndBankActions()
        self.open=true; self.guildOpen=false
        self.activeBag,self.transferStatus,self.page=nil,nil,1
        self:OpenBank()
        if FS:IsModuleEnabled("Bags") and not InCombatLockdown() then B:ShowWindow() end
        self:FitBank()
    elseif event=="GUILDBANKFRAME_OPENED" then
        self.open=false; self.guildOpen=true; self.closeBagsPending=nil
        self:DismissBank(); guild:Begin()
        if FS:IsModuleEnabled("Bags") and not InCombatLockdown() then B:ShowWindow() end
        guild:FitBank()
    elseif event=="BANKFRAME_CLOSED" or event=="GUILDBANKFRAME_CLOSED" then
        if event=="BANKFRAME_CLOSED" then self.open=false; self:DismissBank()
        else self.guildOpen=false; guild:Dismiss() end
        if not self.open and not self.guildOpen then
            if InCombatLockdown() then self.closeBagsPending=true
            elseif B.window and B.window:IsShown() then B.window:Hide() end
        end
    elseif event=="PLAYER_REGEN_ENABLED" then
        guild:Event(event,id)
        if self.closeBagsPending then
            self.closeBagsPending=nil
            if not self.open and not self.guildOpen and B.window and B.window:IsShown() then B.window:Hide() end
        end
        if self.closePending then self:CloseStorageSession()
        elseif self.open then self:OpenBank()
        elseif self.hideNative then self:Native(false) end
    elseif self.guildOpen then guild:Event(event,id)
    elseif self.open and event~="GUILD_ROSTER_UPDATE" and not event:find("^GUILDBANK") then
        if event=="PLAYER_REGEN_DISABLED" then
            self:CloseTabDialog(); self:CloseMoney()
        elseif event=="ACCOUNT_MONEY" or event=="PLAYER_MONEY" then
            if self.window and self.window:IsShown() and not InCombatLockdown() then
                self:UpdateMoney(); self:UpdateTabTools()
            end
        elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then self:FitBank()
        elseif event~="GET_ITEM_INFO_RECEIVED" or (self.waitingData and T:Number(id) and self.waitingData[id]) then self:QueueBankRefresh() end
    end
    if event=="BANKFRAME_OPENED" or event=="GUILDBANKFRAME_OPENED"
        or event=="BANKFRAME_CLOSED" or event=="GUILDBANKFRAME_CLOSED" then self:SyncLifecycle() end
    if event=="BANKFRAME_OPENED" or event=="GUILDBANKFRAME_OPENED" or event=="BANK_TABS_CHANGED"
        or event=="PLAYER_REGEN_ENABLED" and (self.open or self.guildOpen) then
        self:RefreshBankTheme()
    end
    if self.open and (event=="BANKFRAME_OPENED" or event=="BANK_TABS_CHANGED" or event=="PLAYERBANKSLOTS_CHANGED"
        or event=="PLAYERBANKBAGSLOTS_CHANGED" or event=="BAG_UPDATE_DELAYED" or event=="PLAYER_REGEN_ENABLED") then
        FS.Alts:QueueBank(self)
    end
end

function K:CloseStorageSession()
    if InCombatLockdown() then self.closePending=true; return end
    self.closePending=nil
    if not self.open then self:DismissBank(); return end
    self.open=false
    self:SyncLifecycle()
    self:DismissBank()
    local close=C_Bank and C_Bank.CloseBankFrame or _G.CloseBankFrame
    if close then T:Call(close)
    elseif BankFrame and BankFrame.IsShown and BankFrame:IsShown() then T:Call(BankFrame.Hide,BankFrame) end
    if B.window and B.window:IsShown() then B.window:Hide() end
end

function B:PlaceBankTools(f)
    local button=f.fsContextLauncher
    if not button then return end
    button:SetText(FS.L.M_BAGS_BANK_TOOLS); button:SetWidth(104); H:FitButton(button,1,25)
    button:ClearAllPoints(); button:SetPoint("RIGHT",f.toolSettings,"LEFT",-8,0)
    if not button.fsStorageControl then B:StorageSkin(button,"button"); button.fsStorageControl=true end
end
-- Fallback for sessions that use the client's bank controls.
-- Decorate the chrome only. Native slot scripts, art, text, anchors, drag targets,
-- purchase prompts and protected controls stay under client ownership.
local bankSkins=setmetatable({},{__mode="k"})
local art={"Bg","Background","BG","BackgroundTile","Border","NineSlice","TitleBg","Portrait","PortraitContainer","TopTileStreaks","InsetBorder"}
local surfaces={"Inset","BankPanel","BankSlotsFrame","AccountBankPanel","ReagentBankFrame","BankTabContainer","TabContainer","ColumnsFrame","ItemsFrame"}
local inputs={"SearchBox","SearchBar","ItemSearchBox"}
local commands={"DepositButton","WithdrawButton","PurchaseButton","BuyButton","AutoDepositFrame","AutoDepositButton","SortButton","CleanUpButton","DepositReagentsButton"}
local function valid(f)
    return type(f)=="table" and f.GetObjectType and not f.fsSuiteStyle
        and not (f.IsForbidden and f:IsForbidden()) and not (f.IsProtected and f:IsProtected())
end
local function shapeBank(plate,layer,level)
    local t=plate:CreateTexture(nil,layer,nil,level)
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    return t
end
local function decorate(node,role,enabled,p)
    if not valid(node) or not node.CreateTexture or not node.GetFrameLevel then return end
    local N=FS.NativeWindows
    local state=bankSkins[node]
    if not state then
        if not enabled then return end
        local plate=FS.Style:Plate(node)
        if not plate then return end
        plate:ClearAllPoints(); plate:SetAllPoints(node)
        state={plate=plate}; bankSkins[node]=state
        if role=="root" or role=="guild" then
            local band=shapeBank(plate,"BACKGROUND",2)
            band:SetPoint("TOPLEFT",1,-1); band:SetPoint("TOPRIGHT",-1,-1); band:SetHeight(30)
            local rule=shapeBank(plate,"ARTWORK",1)
            rule:SetPoint("BOTTOMLEFT",band); rule:SetPoint("BOTTOMRIGHT",band); rule:SetHeight(1)
            state.band,state.rule=band,rule
            local icon=FS.Eclipse:Icon(plate,role=="guild" and "Users" or "Layers",21)
            icon:SetPoint("LEFT",band,"LEFT",10,0)
        end
    end
    local plate=state.plate
    local bg=state.band and p.surface or role=="button" and p.button or role=="input" and p.slot or p.card
    plate:SetBackdropColor(unpack(bg)); plate:SetBackdropBorderColor(unpack(p.border)); plate:SetShown(enabled)
    if state.band then
        state.band:SetColorTexture(unpack(p.headerTop))
        state.rule:SetColorTexture(unpack(p.accent))
    end
    for _,key in ipairs(art) do
        local part=node[key]
        if valid(part) then N:Art(part,enabled) end
    end
    local title=node.TitleText or (node.TitleContainer and node.TitleContainer.TitleText)
    if valid(title) then N:NativeFont(title,enabled) end
    if role=="input" and node:GetObjectType()=="EditBox" then N:NativeFont(node,enabled) end
    if role=="button" and node.GetFontString then
        local label=node:GetFontString()
        if valid(label) then N:NativeFont(label,enabled) end
    end
end
local function nativeSurface(node,enabled,p,role,depth)
    if not valid(node) or depth>2 then return end
    decorate(node,role,enabled,p)
    for _,key in ipairs(surfaces) do
        local panel=node[key]
        if panel~=node then nativeSurface(panel,enabled,p,"panel",depth+1) end
    end
    for _,key in ipairs(inputs) do decorate(node[key],"input",enabled,p) end
    for _,key in ipairs(commands) do decorate(node[key],"button",enabled,p) end
    local close=node.CloseButton
    if valid(close) and (enabled or FS.NativeWindows.controls[close]) then
        FS.NativeWindows:Tree(close,enabled,node,0,false,"X")
    end
end
local function nativeBank(root,key,guild,enabled,p)
    if not valid(root) or not root.IsShown then return end
    if (not enabled and not bankSkins[root]) or (enabled and not root:IsShown()) then return end
    nativeSurface(root,enabled,p,guild and "guild" or "root",0)
    local portrait=_G[key.."Portrait"]
    if valid(portrait) then FS.NativeWindows:Art(portrait,enabled) end
    for i=1,8 do
        decorate(_G[key.."Tab"..i],"button",enabled,p)
        if guild then decorate(_G[key.."Column"..i],"panel",enabled,p) end
    end
end
function K:RefreshBankTheme()
    if not FS.db or not FS.NativeWindows or InCombatLockdown() then return end
    local enabled=FS:IsModuleEnabled("Bank") and (not FS.db.extras or FS.db.extras.nativeWindows~=false)
    local p=FS.Themes:Palette()
    if not self.hideNative or not enabled then nativeBank(BankFrame,"BankFrame",false,enabled and not FS.Compatibility.featureOff.storage,p) end
    if not FS.GuildBank.hideNative or not enabled then nativeBank(_G.GuildBankFrame,"GuildBankFrame",true,enabled,p) end
end
local function bankVisible(frame)
    return frame and not T:Call(frame.IsForbidden,frame) and T:Call(frame.IsShown,frame)==true
end
local settings=K.SettingsChanged
function K:SettingsChanged()
    local resuming=self.lifecycleActive==false and FS:IsModuleEnabled(self.name)
    if FS:IsModuleEnabled(self.name) then FS.GuildBank:WatchNative() end
    self.switchingPane=true
    settings(self)
    self.switchingPane=nil
    if InCombatLockdown() then return end
    local guild=FS.GuildBank
    if not FS:IsModuleEnabled(self.name) then
        self.open=false; self.guildOpen=false; self:DismissBank(); guild:Dismiss()
        if B.window and B.window:IsShown() then B:Refresh(); B:PlaceNextToBank(B.window) end
    -- Rejoin a bank opened while disabled without replaying the opening event
    -- (which also opens Bags and closes the player's Control Center).
    elseif resuming and bankVisible(_G.GuildBankFrame) then
        self.guildOpen=true; self.closeBagsPending=nil; guild:Begin(); guild:FitBank()
    elseif resuming and bankVisible(BankFrame) then
        self.open=true; self.closeBagsPending=nil; self:OpenBank(); self:FitBank()
    elseif self.open then self:OpenBank()
    elseif self.guildOpen then
        if self:Data().customGuildWindow then guild:Open()
        else
            guild:Dismiss()
            if B.window and B.window:IsShown() then B:Refresh(); B:PlaceNextToBank(B.window) end
        end
    end
    if resuming and (self.open or self.guildOpen) then self:SyncLifecycle() end
    self:RefreshBankTheme()
end
