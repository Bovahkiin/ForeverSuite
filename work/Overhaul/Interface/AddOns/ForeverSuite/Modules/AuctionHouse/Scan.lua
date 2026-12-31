local _,FS=...
local A,T,H=FS.modules.AuctionHouse,FS.Tools,FS.HUD
FS.defaults.auctionHouse.tooltips=true
FS.defaults.auctionHouse.disenchant=true
FS.defaults.auctionHouse.customWindow=true
table.insert(A.options,{key="customWindow",label="Use FS2 auction window",help="Turn off to keep the WoW auction house and addon tabs such as Auctionator. FS2 price tracking stays available."})
table.insert(A.options,{key="tooltips",label=FS.L.M_AUCTIONHOUSE_AUCTION_PRICES_IN_ITEM_TOOLTIPS,help=FS.L.M_AUCTIONHOUSE_LAST_OBSERVED_BUYOUT_PRICES_FOR_THIS})
table.insert(A.options,{key="disenchant",label=FS.L.M_AUCTIONHOUSE_DISENCHANT_VALUE_FOR_ENCHANTERS,help=FS.L.M_AUCTIONHOUSE_A_POSSIBLE_MATERIAL_VALUE_RANGE_USING})
A.description=FS.L.M_AUCTIONHOUSE_SCAN_AT_AN_AUCTIONEER_THEN_SEE
local oldEvent,oldApply,oldSettings=A.Event,A.Apply,A.SettingsChanged
A.noWindowTick=true
A.extraEvents={"REPLICATE_ITEM_LIST_UPDATE","ADDON_LOADED","SKILL_LINES_CHANGED","SPELLS_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED"}
function A:WantsEvent(event)
    if event=="AUCTION_HOUSE_SHOW" or event=="AUCTION_HOUSE_CLOSED" or event=="ADDON_LOADED" then return true end
    if event=="SKILL_LINES_CHANGED" or event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then return self:Data().disenchant end
    if event=="REPLICATE_ITEM_LIST_UPDATE" or event=="PLAYER_REGEN_DISABLED" then return self.fullScan~=nil end
    return self.open and self:Data().record
end
function A:ScanStatus(message)
    self.scanMessage=message; self.status=message
    if self.scanStatus then self.scanStatus:SetText(message) end
    if self.scanButton then self.scanButton:SetText(self.fullScan and FS.L.M_AUCTIONHOUSE_STOP_SCAN or FS.L.M_AUCTIONHOUSE_SCAN_ALL) end
end
local function releaseScan(self)
    if not self.fullScan then return end
    local timer=self.fullScan.timer
    self.fullScan=nil
    if timer and timer.Cancel then timer:Cancel() end
    self:SyncLifecycle()
end
function A:StopCapture(reason)
    releaseScan(self)
    self:ScanStatus(reason or FS.L.M_AUCTIONHOUSE_SCAN_STOPPED_PREVIOUS_PRICES_KEPT)
end
function A:StartFullScan()
    if self.fullScan then self:StopCapture(); return false end
    local API=C_AuctionHouse
    local function refuse(message) self:ScanStatus(message); return false end
    if not FS:IsModuleEnabled(self.name) or not self.open then return refuse(FS.L.M_AUCTIONHOUSE_OPEN_THE_AUCTION_HOUSE_FIRST) end
    if InCombatLockdown() then return refuse(FS.L.M_AUCTIONHOUSE_LEAVE_COMBAT_BEFORE_SCANNING) end
    if not FS.Hub:Writable() or FS.databaseReadOnly then return refuse(FS.L.M_AUCTIONHOUSE_SAVED_DATA_IS_READ_ONLY_UPDATE) end
    if not API or not API.ReplicateItems or not API.GetNumReplicateItems or not API.GetReplicateItemInfo then
        return refuse(FS.L.M_AUCTIONHOUSE_FULL_SCANS_ARE_UNAVAILABLE_ON_THIS)
    end
    if API.IsThrottledMessageSystemReady and T:Call(API.IsThrottledMessageSystemReady)~=true then return refuse(FS.L.M_AUCTIONHOUSE_AUCTION_HOUSE_IS_BUSY_TRY_AGAIN_2) end
    local now=time and time() or 0
    local hub=FS.Hub:Data(); hub.auctionScanRequests=hub.auctionScanRequests or {}
    local scope=self:Scope(); local previous=hub.auctionScanRequests[scope]
    if T:Number(previous) and now>=previous and now-previous<900 then
        return refuse(FS.L.M_AUCTIONHOUSE_SCAN_COOLDOWN_TRY_AGAIN_IN..math.ceil((900-now+previous)/60)..FS.L.M_AUCTIONHOUSE_MIN)
    end
    local job={scope=scope,db=FS.db,hub=hub,prices={},stamp=now,read=0,unique=0}
    self.fullScan=job; hub.auctionScanRequests[scope]=now
    self:SyncLifecycle()
    self:ScanStatus(FS.L.M_AUCTIONHOUSE_REQUESTING_ALL_AUCTION_LISTINGS)
    local ok=pcall(API.ReplicateItems)
    if not ok then self:StopCapture(FS.L.M_AUCTIONHOUSE_SCAN_REQUEST_FAILED_PREVIOUS_PRICES_KEPT); return false end
    if self.fullScan==job then
        -- Clients with only After cannot cancel a callback. Capture a small
        -- token, never the scan's price table, profile or account data.
        local token={}
        job.token=token
        local function timeout()
            if self.fullScan and self.fullScan.token==token then
                self:StopCapture(FS.L.M_AUCTIONHOUSE_NO_SCAN_RESPONSE_THE_SERVER_MAY)
            end
        end
        if C_Timer.NewTimer then job.timer=C_Timer.NewTimer(90,timeout)
        else C_Timer.After(90,timeout) end
    end
    return true
end
function A:ConsumeFullScan()
    local job=self.fullScan
    if not job or job.processing then return end
    local API=C_AuctionHouse
    local total=T:Call(API and API.GetNumReplicateItems)
    if not T:Number(total) or total<0 or total>500000 or total%1~=0 then self:StopCapture(FS.L.M_AUCTIONHOUSE_SCAN_SIZE_UNAVAILABLE_OR_TOO_LARGE); return end
    job.processing=true; job.total=total
    local function read(index)
        local _,_,quantity,_,_,_,_,_,_,buyout,_,_,_,_,_,_,id=API.GetReplicateItemInfo(index)
        return id,quantity,buyout
    end
    local function batch()
        if self.fullScan~=job then return end
        if not self.open or InCombatLockdown() or not FS:IsModuleEnabled(A.name) or not FS.Hub:Writable()
            or FS.databaseReadOnly or FS.db~=job.db or FS.Hub:Data()~=job.hub or self:Scope()~=job.scope then
            self:StopCapture(FS.L.M_AUCTIONHOUSE_SCAN_STOPPED_AFTER_THE_AUCTION_HOUSE); return
        end
        for index=job.read,math.min(total-1,job.read+199) do
            local id,quantity,buyout=T:Call(read,index)
            if T:Number(id) and id>0 and id%1==0 and T:Number(quantity) and quantity>0 and T:Number(buyout) and buyout>0 then
                local existing=job.prices[id]; local unit=buyout/quantity
                if not existing then
                    job.unique=job.unique+1
                    if job.unique>20000 then self:StopCapture(FS.L.M_AUCTIONHOUSE_MORE_THAN_20_000_DISTINCT_ITEMS); return end
                    job.prices[id]=unit
                elseif unit<existing then job.prices[id]=unit end
            end
            job.read=index+1
        end
        self:ScanStatus(FS.L.M_AUCTIONHOUSE_SCANNING..job.read.." / "..total..FS.L.M_AUCTIONHOUSE_LISTINGS)
        if job.read<total then C_Timer.After(0,batch); return end
        -- Store compact numeric unit prices with a single scan timestamp.
        self:StoreScan(job.prices,job.stamp); releaseScan(self)
        self:ScanStatus(FS.L.M_AUCTIONHOUSE_SCAN_COMPLETE..job.unique..FS.L.M_AUCTIONHOUSE_ITEM_PRICES_SAVED)
        if self.window and self.window:IsShown() then self:Refresh() end
    end
    batch()
end
function A:InstallScanButton()
    local root=AuctionHouseFrame or AuctionFrame
    if not root or type(root.GetFrameLevel)~="function" or (root.IsForbidden and root:IsForbidden()) then return end
    if self.scanRoot==root then return end
    if self.scanButton then self.scanButton:Hide(); self.scanStatus:Hide() end
    self.scanRoot=root
    local b=H:Button(root,FS.L.M_AUCTIONHOUSE_SCAN_ALL,0,0,124,function() self:StartFullScan() end)
    self.scanButton=b; b:ClearAllPoints(); b:SetPoint("TOPRIGHT",root,"TOPRIGHT",-48,-2); b:SetHeight(24)
    b:SetFrameStrata("DIALOG"); b:SetFrameLevel(root:GetFrameLevel()+100); b:EnableMouse(true)
    H:SetHelp(b,FS.L.M_AUCTIONHOUSE_REQUEST_ALL_AUCTION_LISTINGS_ONCE_SERVER)
    self.scanStatus=H:Label(root,"",0,0,420); self.scanStatus:ClearAllPoints()
    self.scanStatus:SetPoint("BOTTOMLEFT",root,"TOPLEFT",12,8)
    self.scanStatus:SetTextColor(1,.82,0)
    self:ScanStatus(self.scanMessage or FS.L.M_AUCTIONHOUSE_SCAN_HERE_TO_SEE_PRICES_IN)
end
function A:Apply()
    if oldApply then oldApply(self) end
    self:InstallScanButton(); self:InstallPriceTooltips()
    local enabled=FS:IsModuleEnabled(self.name)
    if self.scanButton then self.scanButton:SetShown(enabled) end
    if self.scanStatus then self.scanStatus:SetShown(enabled) end
end
function A:SettingsChanged()
    self.enchanter=nil
    if self.fullScan then self:StopCapture(FS.L.M_AUCTIONHOUSE_SCAN_STOPPED_AFTER_SETTINGS_CHANGED_PREVIOUS) end
    local enabled=FS:IsModuleEnabled(self.name)
    if not enabled then self.open=false
    elseif self.lifecycleActive==false then
        local f=AuctionHouseFrame or AuctionFrame
        self.open=f and T:Call(f.IsShown,f)==true or false
    end
    oldSettings(self)
    if self.scanButton then self.scanButton:SetShown(enabled) end
    if self.scanStatus then self.scanStatus:SetShown(enabled) end
    if FS.initialized and not FS.GamePanels:Enabled("Auction") then FS.GamePanels:Sync() end
end
function A:Event(event,...)
    if event=="PLAYER_REGEN_ENABLED" then return end
    if event=="REPLICATE_ITEM_LIST_UPDATE" then self:ConsumeFullScan(); return end
    if event=="SKILL_LINES_CHANGED" or event=="SPELLS_CHANGED" or event=="PLAYER_ENTERING_WORLD" then self.enchanter=nil; return end
    if event=="PLAYER_REGEN_DISABLED" then if self.fullScan then self:StopCapture(FS.L.M_AUCTIONHOUSE_SCAN_STOPPED_ON_ENTERING_COMBAT_PREVIOUS) end; return end
    if event=="ADDON_LOADED" then self:Apply(); return end
    if event=="AUCTION_HOUSE_CLOSED" and self.fullScan then self:StopCapture(FS.L.M_AUCTIONHOUSE_AUCTION_HOUSE_CLOSED_PREVIOUS_PRICES_KEPT) end
    if self.fullScan then return end
    oldEvent(self,event,...)
    if event=="AUCTION_HOUSE_SHOW" or event=="AUCTION_HOUSE_CLOSED" then self:SyncLifecycle() end
    if event=="AUCTION_HOUSE_SHOW" then self:InstallScanButton() end
end
