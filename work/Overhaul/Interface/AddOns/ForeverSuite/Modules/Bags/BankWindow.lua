local _,FS=...
local K,B,V=FS.modules.Bank,FS.modules.Bags,FS.modules.Vendor
local T,H=FS.Tools,FS.HUD
local width=610
local modes={"Categories","Bag order","Name","Quality"}
local function put(f,x,y)
    f:ClearAllPoints(); f:SetPoint("TOPLEFT",x,-y)
end
local function button(f,title,x,y,w,action)
    local b=H:Button(f,title,x,-y,w,action)
    B:StorageSkin(b,"button")
    return b
end
local function label(f,title,x,y,w,size)
    local t=H:Label(f,title,x,-y,w)
    B:StorageText(t); FS:ApplyFont(t,size or 12,"")
    t:SetWordWrap(false)
    return t
end
function K:UseCustomBank()
    return self:Data().customWindow and not FS.Compatibility.featureOff.storage
end
function K:IsCustomOpen()
    return self.open and not self.guildOpen and self.window
        and self.window:IsShown() and FS:IsModuleEnabled("Bank") and self:UseCustomBank()
        and self:CanAccess(self:Data().account) or false
end

-- Cache the bag/slot pairs separately from the visible order. Search, folding,
-- paging and sort controls never move an item or re-query its tooltip.
function K:Build()
    if not self:CanAccess(self:Data().account) or not C_Container or not C_Container.GetContainerItemInfo
        or not C_Container.PickupContainerItem then return false end
    local ids,incomplete,names,details=self:BagIDs()
    if incomplete then return false end
    local tabs,rows,lookup={}, {}, {}
    local total,free=0,0
    local pending
    local physical=T:Call(C_Bank and C_Bank.ShouldUsePlayerBagsInBank)==true
    for ordinal,bag in ipairs(ids) do
        local n=T:Call(C_Container.GetContainerNumSlots,bag)
        if not T:Number(n) or n<0 or n>500 or n%1~=0 then return false end
        if n>0 or (details and details[bag]) then
            local tab=self:TabDetails(bag,ordinal,names[bag],details[bag],physical)
            tab.capacity,tab.free=n,0
            names[bag]=tab.name
            tabs[#tabs+1]=tab; lookup[bag]=tab; total=total+n
            for slot=1,n do
                local ok,item,unknown=pcall(V.ReadItem,V,bag,slot,true)
                if not ok or unknown then
                    item={bag=bag,slot=slot,unavailable=true,locked=true,name="Unavailable",category="Unavailable"}
                elseif item then
                    item.category=B:Category(item)
                    if item.quality==0 and item.category=="Other" then item.category="Junk" end
                    if item.pending and not item.maxStack then
                        pending=pending or {}; pending[item.id]=true
                    end
                else
                    item={bag=bag,slot=slot,empty=true,name="Empty space",category="Empty"}
                    tab.free=tab.free+1; free=free+1
                end
                item.order=#rows+1
                item.search=table.concat({item.name,item.category,B.categoryNames[item.category] or "",item.itemType or "",
                    item.subType or "",tostring(item.id or ""),tab.name}," "):lower()
                rows[#rows+1]=item
            end
        end
    end
    if total==0 and #ids>0 and #tabs==0 then return false end
    self.physicalBags=physical
    self.unavailable=nil
    self.rows,self.tabs,self.bagNames,self.bagUsage=rows,tabs,names,lookup
    self.usage={capacity=total,free=free}
    self.waitingData=pending
    if not lookup[self.activeBag] then self.activeBag=nil end
    self.selected=nil
    return true
end
local function order(a,b)
    if a.empty~=b.empty then return not a.empty end
    if K.order=="Quality" and a.quality~=b.quality then return (a.quality or -1)>(b.quality or -1) end
    if a.name~=b.name then return a.name<b.name end
    return a.order<b.order
end
local function category(row) return row.category end
local function groupLess(a,b)
    if a=="Empty" or b=="Empty" then return b=="Empty" and a~=b end
    if a=="Favorites" or b=="Favorites" then return a=="Favorites" and a~=b end
    return a<b
end
function K:BankPages()
    local list={}
    local q=(self.window.search:GetText() or ""):lower():match("^%s*(.-)%s*$")
    for _,r in ipairs(self.rows) do
        if (not self.activeBag or self.activeBag==r.bag) and (not r.empty or self:Data().showEmpty)
            and (q=="" or r.search:find(q,1,true)) then list[#list+1]=r end
    end
    local grouped=self.order=="Categories"
    if self.order~="Bag order" then table.sort(list,order) end
    self.visible=#list
    return B:StoragePages(list,{width=width-28,height=332,size=39,maxCells=91,headerHeight=28,
        group=grouped and category or nil,groupLabel=function(key) return B.categoryNames[key] or key end,
        groupOrder=groupLess,collapsed=grouped and q=="" and self.folded or nil})
end

local function hovered(cell)
    local row=cell.row
    if not row or InCombatLockdown() then return end
    B:StorageHighlight(cell,false,true)
    GameTooltip:SetOwner(cell,"ANCHOR_RIGHT")
    if row.link then GameTooltip:SetHyperlink(row.link)
    else GameTooltip:AddLine(row.name) end
    GameTooltip:AddLine((K.bagNames[row.bag] or "Bank").."  ·  Slot "..row.slot,.72,.72,.86)
    if row.id and not row.locked then
        GameTooltip:AddLine("Right-click to withdraw. Drag to move.",.82,.81,1)
        if row.count>1 then GameTooltip:AddLine("Shift-click to split the stack.",.82,.81,1) end
        GameTooltip:AddLine("Middle-click for item planning tools.",.82,.81,1)
    end
    GameTooltip:Show()
end
local function leave(cell)
    B:StorageHighlight(cell,false,false)
    if not GameTooltip.IsOwned or GameTooltip:IsOwned(cell) then GameTooltip:Hide() end
end
local function itemClick(cell,mouse)
    local row=cell.row
    if not row or not K:IsCustomOpen() or row.unavailable or row.locked then return end
    if mouse=="MiddleButton" then
        if row.id then
            K.selected=row
            FS.Context:Menu(K.window,FS.Context:ItemEntries(K.window,row),cell)
        end
    elseif mouse=="RightButton" then
        if row.id then K:Transfer(row,true) end
    elseif T:Call(CursorHasItem) then K:Pickup(row,true)
    elseif row.id then
        if row.link and T:Call(HandleModifiedItemClick,row.link) then return end
        local split=T:Call(_G.IsModifiedClick,"SPLITSTACK")
        if split or (split==nil and T:Call(IsShiftKeyDown)) then K:SplitStack(row,cell)
        else K:Pickup(row,false) end
    end
end
local function newCell(f)
    local c=CreateFrame("Button",nil,f,"BackdropTemplate")
    c.fsContextItem=true
    B:StorageSkin(c,"slot")
    c.icon=c:CreateTexture(nil,"ARTWORK"); c.icon:SetTexCoord(.07,.93,.07,.93)
    c.count=label(c,"",0,0,30,11)
    c:RegisterForClicks("LeftButtonUp","RightButtonUp","MiddleButtonUp"); c:RegisterForDrag("LeftButton")
    c:SetScript("OnEnter",hovered); c:SetScript("OnLeave",leave)
    c:SetScript("OnClick",itemClick)
    c:SetScript("OnHide",function(b)
        if b.hasStackSplit==1 and _G.StackSplitFrame then _G.StackSplitFrame:Hide() end
    end)
    c:SetScript("OnDragStart",function(b) if b.row and b.row.id then K:Pickup(b.row,false) end end)
    c:SetScript("OnReceiveDrag",function(b) if b.row and not b.row.unavailable then K:Pickup(b.row,true) end end)
    return c
end
local function turn(delta)
    K.page=math.max(1,math.min(K.pages or 1,(K.page or 1)+delta))
    K:Render()
end
local function selectTab(b,mouse)
    if not K:IsCustomOpen() or (K.money and K.money.action) or (K.tabDialog and K.tabDialog.action) then return end
    K.activeBag=b.bag; K.page=1; K.transferStatus=nil; K:Render()
    if mouse=="RightButton" and b.bag and K.window.editTab:IsShown() then K:EditTab() end
end
local function toggleGroup(b)
    K.folded[b.category]=not K.folded[b.category]
    K:Render()
end
local function chooseOrder(control)
    local entries={}
    for i,name in ipairs(modes) do
        entries[i]={name=name,selected=K.order==name,choose=function()
            K.order=name; K.page=1; K:Render()
        end}
    end
    B:StorageMenu(K.window,control,entries)
end
function K:CreateWindow()
    if self.window then return self.window end
    local f=CreateFrame("Frame","ForeverSuiteBankWindow",UIParent,"BackdropTemplate")
    f:Hide(); self.window=f; f.fsFontModule="Bank"
    f:SetSize(width,594); f:SetFrameStrata("DIALOG"); f:SetMovable(true); f:SetClampedToScreen(true)
    f:EnableMouse(true); f:EnableMouseWheel(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(b) if not b.fsEmbeddedInConfig and not InCombatLockdown() then b:StartMoving() end end)
    f:SetScript("OnDragStop",function(b) if not b.fsEmbeddedInConfig then b:StopMovingOrSizing() end end)
    f:SetScript("OnMouseWheel",function(_,d) turn(-d) end)
    B:StorageSkin(f,"panel")
    f.heading=label(f,"Bank",0,0,220,18)
    B:CreateStorageHeader(f,f.heading,true)
    f.search=T:Edit(f,14,-70,282); T:SearchField(f.search); f.search:SetMaxLetters(80)
    f.placeholder=label(f.search,"Search name, type or ID",37,7,182,12)
    f.placeholder:SetTextColor(.69,.7,.79)
    f.search:SetScript("OnTextChanged",function(input)
        f.placeholder:SetShown(input:GetText()==""); self.page=1; self.transferStatus=nil
        if f:IsShown() then self:Render() end
    end)
    f.search:SetScript("OnEscapePressed",function(input) input:SetText(""); input:ClearFocus() end)
    f.search:SetScript("OnEnterPressed",function(input) input:ClearFocus() end)
    f.sort=button(f,"Categories",305,70,148,chooseOrder)
    f.empty=button(f,"Empty slots",461,70,135,function()
        self:Data().showEmpty=not self:Data().showEmpty
        self.page=1; self:Render(); self:RefreshSettings()
    end)
    f.tabs={}; f.grid={}; f.headers={}
    f.noItems=label(f,"",14,228,width-28,14); f.noItems:SetJustifyH("CENTER")
    f.previous=button(f,"Prev",14,0,74,function() turn(-1) end)
    f.next=button(f,"Next",160,0,74,function() turn(1) end)
    f.pageLabel=label(f,"",91,0,66); f.pageLabel:SetJustifyH("CENTER")
    f.status=label(f,"",244,0,352); f.status:SetJustifyH("RIGHT")
    f.toolSettings=button(f,"Settings",494,0,102,function() FS.Beginner:ShowModule(self.name) end)
    f.tabTools=CreateFrame("Frame",nil,f); f.tabTools:SetSize(width-28,30)
    f.activeLabel=label(f.tabTools,"",0,8,152,13)
    f.bagSlot=CreateFrame("Frame",nil,f.tabTools); f.bagSlot:SetSize(138,30)
    self:CreateBagSlot(f.bagSlot)
    f.editTab=button(f.tabTools,"Edit tab",0,0,100,function() self:EditTab() end)
    f.moneyParent=CreateFrame("Frame",nil,f); f.moneyParent:SetSize(314,32)
    self:CreateMoneyControls(f.moneyParent)
    f.summary=label(f,"",14,0,350)
    f.switch=button(f,"Account",488,0,108,function()
        local d=self:Data()
        if not self:CanAccess(not d.account) or T:Call(CursorHasItem)
            or T:Call(_G.StaticPopup_Visible,"CONFIRM_BUY_BANK_TAB") then return end
        self:EndBankActions()
        d.account=not d.account
        self.activeBag,self.transferStatus,self.page=nil,nil,1
        self:Refresh(); self:RefreshSettings()
        if B.window and B.window:IsShown() then B:Refresh() end
    end)
    f:SetScript("OnHide",function(b)
        b:StopMovingOrSizing(); b.search:ClearFocus()
        if b.storageMenu then b.storageMenu:Hide() end
        if not self.switchingPane and self.open then self:CloseStorageSession() end
    end)
    UISpecialFrames[#UISpecialFrames+1]=f:GetName()
    self.order="Categories"; self.folded={}
    return f
end
local function drawTabs(f,y)
    local n=#K.tabs+1
    local maxCols=8
    local span=math.floor((width-22)/math.min(maxCols,n))
    for i=1,n do
        local tab=K.tabs[i-1]
        local b=f.tabs[i] or button(f,"",0,0,span-6,selectTab)
        f.tabs[i]=b; b.bag=tab and tab.bag or nil
        if not b.emblem then
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b.emblem=b:CreateTexture(nil,"ARTWORK"); b.emblem:SetSize(19,19)
            b.emblem:SetPoint("LEFT",7,0); b.emblem:SetTexCoord(.07,.93,.07,.93)
            if tab then b.fsLabel:ClearAllPoints(); b.fsLabel:SetPoint("LEFT",31,0) end
        end
        b.emblem:SetShown(tab~=nil); b.emblem:SetTexture(tab and (tab.icon or 133628) or nil)
        b:SetText(tab and (span<110 and tostring(tab.ordinal) or tab.name) or "All")
        b:SetWidth(span-6); H:TextHeight(b.fsLabel,span-(tab and 43 or 16),1)
        local hint=tab and (tab.name.."  ·  "..tab.free.." / "..tab.capacity.." free") or "View all bank slots"
        if tab and tab.editable then hint=hint.."\nRight-click to change the name and icon." end
        H:SetHelp(b,hint)
        put(b,14+((i-1)%maxCols)*span,y+math.floor((i-1)/maxCols)*35)
        B:StorageHighlight(b,K.activeBag==b.bag); b:Show()
    end
    for i=n+1,#f.tabs do f.tabs[i]:Hide() end
    return y+math.ceil(n/maxCols)*35+4
end
function K:Render()
    local f=self.window
    if not f or not f:IsShown() or not self.usage or InCombatLockdown() then return end
    local d=self:Data()
    local y=B:LayoutStorageHeader(f,width,d.account and "Account Bank" or "Personal Bank",true)
    B:StorageUsage(f,self.bagUsage[self.activeBag] or self.usage)
    local switch=self:CanAccess(not d.account)
    f.switch:SetText(d.account and "Personal" or "Account"); f.switch:SetShown(switch)
    f.search:SetWidth(switch and 232 or 282); f.sort:SetWidth(switch and 114 or 148)
    f.empty:SetWidth(switch and 104 or 135)
    H:TextHeight(f.sort.fsLabel,f.sort:GetWidth()-22,1); H:TextHeight(f.empty.fsLabel,f.empty:GetWidth()-12,1)
    put(f.search,14,y); put(f.sort,switch and 254 or 305,y)
    put(f.empty,switch and 376 or 461,y); put(f.switch,488,y)
    f.sort:SetText(self.order); B:StorageArrow(f.sort,"down","RIGHT")
    B:StorageHighlight(f.empty,d.showEmpty)
    y=drawTabs(f,y+39)
    put(f.tabTools,14,y); self:UpdateTabTools(); y=y+38
    local pages=self:BankPages()
    self.pages=#pages; self.page=math.min(math.max(1,self.page or 1),#pages)
    local page=pages[self.page]
    for i,entry in ipairs(page.headers) do
        local h=f.headers[i] or button(f,"",0,0,entry.width,toggleGroup)
        f.headers[i]=h; h.category=entry.category
        h:SetSize(entry.width,24); put(h,14+entry.x,y+entry.y)
        h:SetText(entry.label); h:Show()
        B:StorageGroupHeader(h,true,entry.collapsed,entry)
        h:SetEnabled(f.search:GetText()=="")
    end
    for i=#page.headers+1,#f.headers do f.headers[i]:Hide() end
    for i,entry in ipairs(page.cells) do
        local c=f.grid[i] or newCell(f)
        local r=entry.row
        if c.row~=r and GameTooltip.IsOwned and GameTooltip:IsOwned(c) then leave(c) end
        f.grid[i]=c; c.row=r
        B:StorageCellGeometry(c,r,false,39,39,true)
        put(c,14+entry.x,y+entry.y)
        c.icon:SetTexture(not r.empty and (r.icon or 134400) or nil)
        c.icon:SetAlpha(r.locked and .4 or 1)
        c.count:SetText(r.count and r.count>1 and r.count or "")
        B:StorageTile(c,r,false); B:StorageFavorite(c,r)
        c:Show()
    end
    for i=#page.cells+1,#f.grid do
        local c=f.grid[i]; c.row=nil; c:Hide()
        if GameTooltip.IsOwned and GameTooltip:IsOwned(c) then leave(c) end
    end
    f.noItems:SetShown(self.visible==0)
    if self.visible==0 then
        local picked=self.bagUsage[self.activeBag]
        f.noItems:SetText(self.unavailable and "Waiting for bank access or inventory data."
            or picked and picked.capacity==0 and f.bagSlot:IsShown() and "Drag a bag onto Equip bag to add storage."
            or #self.tabs==0 and f.buy and "Use Buy tab to unlock your first storage tab."
            or f.search:GetText()~="" and "No items match this search."
            or self.usage.capacity==0 and "No bank slots available." or "No items in this view.")
    end
    y=y+340
    put(f.previous,14,y); put(f.next,160,y); put(f.pageLabel,91,y+6)
    f.previous:SetEnabled(self.page>1); f.next:SetEnabled(self.page<#pages)
    f.pageLabel:SetText(self.page.." / "..#pages)
    put(f.status,244,y+6)
    self:UpdateMoney()
    local status=self.transferStatus or (self.unavailable and "Bank data unavailable" or self.usage.free.." free  ·  Right-click to withdraw")
    f.status:SetText(status)
    H:SetHelp(f.status,status)
    y=y+40
    put(f.moneyParent,14,y); put(f.summary,14,y+8); put(f.toolSettings,494,y)
    f.summary:SetShown(not f.moneyParent:IsShown())
    f.summary:SetText(self.unavailable and "" or (#self.tabs>0 and "Select a tab to manage its storage." or ""))
    f:SetHeight(y+46)
    if f.fsEmbeddedInConfig then FS:FitDockedTool(f) end
end
function K:FitBank()
    if not self:IsCustomOpen() and not (self==K and self.open and self.window and self.window:IsShown() and not InCombatLockdown()) then return end
    local f=self.window
    if f.fsEmbeddedInConfig then FS:FitDockedTool(f); return end
    local bags=B.window and B.window:IsShown() and B.window
    if bags and bags.fsEmbeddedInConfig then bags=nil end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local total=width+(bags and bags:GetWidth()+12 or 0)
    local scale=math.min(FS.db.bags.scale or 1,(w-32)/total,(h-32)/math.max(f:GetHeight(),bags and bags:GetHeight() or 0))
    scale=math.max(.15,scale)
    f:SetScale(scale)
    if not self.positioned or self.lastWidth~=w or self.lastHeight~=h or self.paired~=not not bags then
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",math.max(12,(w/scale-total)/2),-math.max(12,(h/scale-math.max(f:GetHeight(),bags and bags:GetHeight() or 0))/2))
        self.positioned,self.lastWidth,self.lastHeight,self.paired=true,w,h,not not bags
    end
    if bags then bags:SetScale(scale); B:PlaceNextToBank(bags) end
end
function K:Refresh()
    if not self.open or InCombatLockdown() or not self.window or not self.window:IsShown() then return end
    if not self:Build() then
        -- A transient failure must never reveal the previous bank's rows,
        -- targets or action buttons while the new inventory is loading.
        self:CloseTabDialog(); self:CloseMoney()
        self.usage={capacity=0,free=0}
        self.tabs,self.rows,self.bagUsage,self.bagNames={},{},{},{}
        self.waitingData,self.activeBag,self.selected,self.transferStatus=nil,nil,nil,nil
        self.unavailable=true
    end
    self:Render(); self:FitBank()
end
function K:RefreshOnEvent() return false end
function K:QueueBankRefresh(moved)
    if moved then self.refreshCarried=true end
    if self.queued or not self.open or InCombatLockdown() or not self:UseCustomBank() then return end
    self.queued=true
    local session=self.session
    C_Timer.After(.06,function()
        if session~=self.session then return end
        self.queued=nil
        local carried=self.refreshCarried; self.refreshCarried=nil
        if self.open and not InCombatLockdown() and FS:IsModuleEnabled(self.name) then
            if self.window and self.window:IsShown() then self:Refresh() else self:OpenBank() end
            if carried and B.window and B.window:IsShown() then B:Refresh() end
        end
    end)
end
function K:EndBankActions()
    self.session=self.session+1
    self.queued,self.refreshCarried=nil,nil
    self:CloseTabDialog(); self:CloseMoney()
end
function K:DismissBank()
    self:EndBankActions()
    self.switchingPane=true
    if self.window then
        self.window:Hide(); self.window.search:SetText("")
        for _,c in ipairs(self.window.grid) do c.row=nil end
    end
    self.switchingPane=nil; self.positioned=nil
    self.usage,self.rows,self.tabs,self.selected,self.activeBag,self.transferStatus=nil,{},nil,nil,nil,nil
    self.waitingData,self.bagUsage,self.bagNames,self.unavailable=nil,nil,nil,nil; self.page=1
    self.storagePane=nil; self.closePending=nil
    self:Native(false)
end
function K:OpenBank()
    if InCombatLockdown() or not self.open or self.guildOpen or not FS:IsModuleEnabled(self.name) then return end
    local d=self:Data()
    if not self:UseCustomBank() then
        self:DismissBank()
        if B.window and B.window:IsShown() then B:Refresh(); B:PlaceNextToBank(B.window) end
        return
    end
    if not BankFrame or (BankFrame.IsForbidden and BankFrame:IsForbidden()) then return end
    if not self:CanAccess(d.account) and self:CanAccess(not d.account) then d.account=not d.account end
    local f=self:CreateWindow()
    self.storagePane="bank"; f:Show()
    self:Refresh()
    self:Native(true)
    if B.window and B.window:IsShown() then B:Refresh(); self:FitBank() end
end
-- No bank inventory is exposed outside a real interaction. Keep settings
-- available and explain why the Open button is inactive.
local refreshSettings=K.RefreshSettings
function K:RefreshSettings()
    local f=self.settings
    if not f or not f.open then return refreshSettings(self) end
    local available=self.guildOpen and self:Data().customGuildWindow or self.open and self:UseCustomBank()
    local caption=available and (self.guildOpen and "Open guild bank" or "Open bank")
        or (self.open or self.guildOpen) and "ForeverSuite bank window unavailable"
        or "Visit a banker to open your bank"
    f.open:SetText(caption)
    refreshSettings(self)
    f.open:SetEnabled(not not (available and FS:IsModuleEnabled(self.name)))
end
function K:settingsAction() return self:ShowWindow(true) end
function K:ShowWindow(inCenter)
    if InCombatLockdown() or not FS:IsModuleEnabled(self.name) then return end
    if not inCenter then
        if not self.open or self.guildOpen then FS:Print("Visit a banker to open your bank."); return end
        return self:OpenBank()
    end
    local bank=FS.GuildBank
    if self.guildOpen and self:Data().customGuildWindow then bank:Open()
    elseif self.open and self:UseCustomBank() then
        bank=self
        bank:OpenBank()
    end
    if not bank:IsCustomOpen() then return FS:ConfigureModule(self.name) end
    local f=bank.window
    if not FS:ShowToolPage(f,bank==self and self.title or "Guild Bank",true) then return end
    bank:FitBank()
    return true
end
