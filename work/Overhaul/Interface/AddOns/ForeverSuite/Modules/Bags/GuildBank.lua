local _,FS=...
local K,B,V=FS.modules.Bank,FS.modules.Bags,FS.modules.Vendor
local T,H=FS.Tools,FS.HUD
local G={session=0,mode="items",FitBank=K.FitBank,SetNativeHidden=K.SetNativeHidden}
FS.GuildBank=G

local width,slots=610,98
local modes={{"items","Items"},{"log","Item log"},{"money","Money log"},{"info","Tab info"}}
local function native()
    local frame=_G.GuildBankFrame
    if frame and not (frame.IsForbidden and frame:IsForbidden()) then return frame end
end
local function active()
    local frame=native()
    return K.guildOpen and not K.open and K:Data().customGuildWindow
        and not InCombatLockdown() and FS:IsModuleEnabled("Bank") and frame and frame:IsShown() or false
end
function G:Ready()
    return active() and self.window and self.window:IsShown() or false
end
G.IsCustomOpen=G.Ready
function G:Permissions(tab)
    local name,icon,view,deposit,limit,remaining
    if T:Number(tab) and tab>=1 and tab<=8 then
        name,icon,view,deposit,limit,remaining=T:Call(_G.GetGuildBankTabInfo,tab)
    end
    local canView=view==true or view==1
    local canTake=T:Number(limit) and (limit==-1 or limit>0) and T:Number(remaining) and (remaining==-1 or remaining>0)
    return {view=canView,deposit=canView and (deposit==true or deposit==1),withdraw=canView and canTake,
        name=T:Text(name)~="" and name or ("Tab "..(tab or "?")),icon=icon,limit=limit,remaining=remaining}
end
function G:CanDeposit()
    return self:Ready() and not (self.money and self.money.action) and not (self.tabDialog and self.tabDialog.action)
        and self.mode=="items" and self.tab and T:Call(_G.GetCurrentGuildBankTab)==self.tab
        and self:Permissions(self.tab).deposit or false
end

-- Failed and restricted reads must never be treated as available space.
local function slotData(tab,slot)
    local ok,icon,count,locked,_,quality=pcall(_G.GetGuildBankItemInfo,tab,slot)
    if not ok or not H:Safe(icon) or not H:Safe(count) or not H:Safe(locked) then return end
    if not icon then
        if not count or count==0 then return {tab=tab,slot=slot,empty=true,locked=locked,name="Empty space"} end
        return
    end
    if not T:Number(count) or count<1 then return end
    local link=T:Call(_G.GetGuildBankItemLink,tab,slot)
    local id=V:ItemID(link)
    if not id then return end
    return {tab=tab,slot=slot,icon=icon,count=count,locked=locked,quality=T:Number(quality) and quality or nil,
        link=link,id=id}
end
function G:ReadSlot(tab,slot)
    if self:Ready() and tab==self.tab and T:Number(slot) and slot>=1 and slot<=slots and slot%1==0
        and self:Permissions(tab).view then return slotData(tab,slot) end
end
local function describe(row)
    local name,_,quality,_,_,kind,sub,_,_,_,_,classID,subclassID=T:Call(C_Item.GetItemInfo,row.link)
    row.name=name or row.link:match("%[([^%]]+)%]") or ("Item "..row.id)
    row.classID,row.subclassID=classID,subclassID
    row.quality=row.quality or quality
    row.category=B:Category(row)
    row.search=table.concat({row.name,row.category,B.categoryNames[row.category] or "",kind or "",sub or "",row.id}," "):lower()
    if not name then
        G.waitingData=G.waitingData or {}; G.waitingData[row.id]=true
        V:RequestItemData(row.id)
    end
end
local function rights(p)
    if not p or not p.view then return "No access" end
    if not p.withdraw then
        local state=p.deposit and "Deposit only" or "View only"
        return p.remaining==0 and p.limit~=0 and (state.."  ·  0 stacks left") or state
    end
    return (p.deposit and "Deposit & withdraw" or "Withdraw only").."  ·  "..
        (p.remaining==-1 and "Unlimited" or (p.remaining.." stacks left"))
end
function G:Message(message)
    self.message=message
    if not self.window then return end
    local text=message or self.hint or ""
    self.window.status:SetText(text)
    H:SetHelp(self.window.status,text)
end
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
local function leave(c)
    B:StorageHighlight(c,false,false)
    if not GameTooltip.IsOwned or GameTooltip:IsOwned(c) then GameTooltip:Hide() end
end
local function hover(c)
    local r=c.row
    if not r or not G:Ready() then return end
    local p=G:Permissions(r.tab)
    if not p.view then return end
    B:StorageHighlight(c,false,true)
    GameTooltip:SetOwner(c,"ANCHOR_RIGHT")
    if r.link and GameTooltip.SetGuildBankItem then GameTooltip:SetGuildBankItem(r.tab,r.slot)
    elseif r.link then GameTooltip:SetHyperlink(r.link) else GameTooltip:AddLine(r.name) end
    GameTooltip:AddLine(p.name.."  ·  Slot "..r.slot,.72,.72,.86)
    if r.locked then GameTooltip:AddLine("Unavailable",1,.69,.32)
    elseif r.empty and p.deposit then GameTooltip:AddLine("Drop an item here.",.82,.81,1)
    elseif r.id and p.withdraw then
        GameTooltip:AddLine("Right-click to withdraw. Drag to move.",.82,.81,1)
        if r.count>1 then GameTooltip:AddLine("Shift-click to split the stack.",.82,.81,1) end
    else GameTooltip:AddLine(rights(p),.82,.81,1) end
    GameTooltip:Show()
end
local function itemClick(c,mouse)
    local r=c.row
    if not r or r.locked or not G:Ready() then return end
    if mouse=="RightButton" then
        if r.id then G:Transfer(r,true) end
    elseif T:Call(CursorHasItem) then G:Pickup(r,true)
    elseif r.id then
        if T:Call(HandleModifiedItemClick,r.link) then return end
        local split=T:Call(_G.IsModifiedClick,"SPLITSTACK")
        if split or (split==nil and T:Call(IsShiftKeyDown)) then G:SplitStack(r,c) else G:Pickup(r,false) end
    end
end
local function cell(f,slot)
    local c=CreateFrame("Button",nil,f,"BackdropTemplate")
    B:StorageSkin(c,"slot")
    c.icon=c:CreateTexture(nil,"ARTWORK"); c.icon:SetTexCoord(.07,.93,.07,.93)
    c.count=label(c,"",0,0,30,11)
    -- Seven pairs of columns, with each column running from top to bottom.
    local col=math.floor((slot-1)/7)
    put(c,col*41+math.floor(col/2),1+((slot-1)%7)*42)
    c:RegisterForClicks("LeftButtonUp","RightButtonUp"); c:RegisterForDrag("LeftButton")
    c:SetScript("OnEnter",hover); c:SetScript("OnLeave",leave)
    c:SetScript("OnClick",itemClick)
    c:SetScript("OnHide",function(b)
        if b.hasStackSplit==1 and _G.StackSplitFrame then _G.StackSplitFrame:Hide() end
    end)
    c:SetScript("OnDragStart",function(b) if b.row and b.row.id then G:Pickup(b.row,false) end end)
    c:SetScript("OnReceiveDrag",function(b) if b.row then G:Pickup(b.row,true) end end)
    return c
end
local function chooseCategory(control)
    local entries={}
    local function add(key,title)
        entries[#entries+1]={name=title,selected=G.category==key,choose=function()
            G.category=key; G.message=nil; G:Filter()
        end}
    end
    add(nil,"All items")
    local sorted={}
    for key in pairs(G.counts) do sorted[#sorted+1]=key end
    table.sort(sorted)
    for _,key in ipairs(sorted) do add(key,(B.categoryNames[key] or key).."  ·  "..G.counts[key]) end
    B:StorageMenu(G.window,control,entries)
end
function G:Filter()
    local f=self.window
    if not self:Ready() or self.mode~="items" then return end
    local q=(f.search:GetText() or ""):lower():match("^%s*(.-)%s*$")
    local exact=tonumber(q:match("^#(%d+)$"))
    local filtered=self.category or q~=""
    f.filter:SetText(B.categoryNames[self.category] or self.category or "All items")
    B:StorageArrow(f.filter,"down","RIGHT")
    local visible=0
    for i,c in ipairs(f.grid) do
        local r=self.rows[i]
        local match=r and (not filtered or (r.id and (not self.category or self.category==r.category)
            and (exact and r.id==exact or not exact and r.search:find(q,1,true))))
        if (c.row~=r or not match) and GameTooltip.IsOwned and GameTooltip:IsOwned(c) then leave(c) end
        c.row=match and r or nil
        c:SetAlpha(match and 1 or .18)
        if r and r.id and match then visible=visible+1 end
    end
    self.visible=visible
    local p=self.tabs[self.tab]
    self.hint=not p and "No accessible tab. Check your guild permissions."
        or filtered and (visible.." matching stacks  ·  Clear filters to see all slots")
        or p.withdraw and "Right-click to withdraw  ·  Drag to move  ·  Shift-click to split"
        or p.deposit and "Drag from inventory or right-click a bag item to deposit."
        or "You can inspect items on this tab."
    self:Message(self.message)
end
local function clearGrid(f)
    for _,c in ipairs(f.grid) do
        if GameTooltip.IsOwned and GameTooltip:IsOwned(c) then leave(c) end
        c.row=nil; c:Hide()
    end
    G.rows,G.waitingData,G.counts={},nil,{}
end
local function drawGrid(f)
    G.rows,G.waitingData,G.counts={},nil,{}
    local free,unknown=0,0
    for slot=1,slots do
        local r=slotData(G.tab,slot)
        if not r then
            r={tab=G.tab,slot=slot,locked=true,name="Unavailable"}
            unknown=unknown+1
        elseif r.empty then free=free+1
        else
            describe(r)
            G.counts[r.category]=(G.counts[r.category] or 0)+1
        end
        G.rows[slot]=r
        local c=f.grid[slot] or cell(f.items,slot)
        f.grid[slot]=c
        B:StorageCellGeometry(c,r,false,38,38,true)
        c.icon:SetTexture(not r.empty and (r.icon or 134400) or nil)
        c.icon:SetAlpha(r.locked and .4 or 1)
        c.count:SetText(r.count and r.count>1 and r.count or "")
        B:StorageTile(c,r,false); B:StorageFavorite(c,r)
        c:Show()
    end
    G.usage={capacity=slots,free=free}
    B:StorageUsage(f,G.usage)
    if unknown>0 then f.storageHeader.counter:SetText(free.." free  ·  "..unknown.." ?") end
    if G.category and not G.counts[G.category] then G.category=nil end
    G:Filter()
end
local function changeView(b) G:Select(G.tab,b.mode) end
local function changeTab(b,mouse)
    G:Select(b.tab,G.mode)
    if mouse=="RightButton" and G.tab==b.tab and G.window.editTab:IsShown() then G:EditTab() end
end
function G:CreateWindow()
    if self.window then return self.window end
    local f=CreateFrame("Frame","ForeverSuiteGuildBankWindow",UIParent,"BackdropTemplate")
    f:Hide(); self.window=f; f.fsFontModule="Bank"
    f:SetSize(width,594); f:SetFrameStrata("DIALOG"); f:SetMovable(true); f:SetClampedToScreen(true)
    f:EnableMouse(true); f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(b) if not b.fsEmbeddedInConfig and not InCombatLockdown() then b:StartMoving() end end)
    f:SetScript("OnDragStop",function(b) if not b.fsEmbeddedInConfig then b:StopMovingOrSizing() end end)
    B:StorageSkin(f,"panel")
    f.heading=label(f,"Guild Bank",0,0,220,18)
    B:CreateStorageHeader(f,f.heading,true)
    f.tabs,f.grid,f.modes={},{},{}
    for _,m in ipairs(modes) do
        local b=button(f,m[2],0,0,141,changeView)
        b.mode=m[1]; f.modes[m[1]]=b
    end
    f.access=label(f,"",14,0,582,13)
    f.items=CreateFrame("Frame",nil,f); f.items:SetSize(582,294)
    f.ledger=CreateFrame("Frame",nil,f); f.ledger:SetSize(582,332); f.ledger:Hide()
    f.search=T:Edit(f,14,-70,306); T:SearchField(f.search); f.search:SetMaxLetters(80)
    f.placeholder=label(f.search,"Search name, type or ID",37,7,246,12)
    f.placeholder:SetTextColor(.69,.7,.79)
    f.search:SetScript("OnTextChanged",function(input)
        f.placeholder:SetShown(input:GetText()==""); self.message=nil; self:Filter()
    end)
    f.search:SetScript("OnEscapePressed",function(input) input:SetText(""); input:ClearFocus() end)
    f.search:SetScript("OnEnterPressed",function(input) input:ClearFocus() end)
    f.filter=button(f,"All items",328,0,182,chooseCategory)
    f.clear=button(f,"Clear",518,0,78,function()
        self.category=nil; f.search:SetText(""); f.search:ClearFocus(); self:Filter()
    end)
    f.none=label(f,"",14,0,582,14); f.none:SetJustifyH("CENTER")
    f.status=label(f,"",14,0,582)
    f.footer=CreateFrame("Frame",nil,f); f.footer:SetSize(314,32)
    self:CreateMoneyControls(f.footer)
    f.buyTab=button(f,"+ Buy tab",0,0,96,function() self:BuyTab() end)
    f.buyTab:RegisterForClicks("LeftButtonUp")
    f.editTab=button(f,"Edit tab",355,0,131,function() self:EditTab() end)
    f.editTab:RegisterForClicks("LeftButtonUp")
    H:SetHelp(f.editTab,"Change the name and icon of the selected tab. You can also right-click a tab.")
    f.toolSettings=button(f,"Settings",494,0,102,function() FS.Beginner:ShowModule("Bank") end)
    f:SetScript("OnHide",function(b)
        b:StopMovingOrSizing(); b.search:ClearFocus()
        if b.storageMenu then b.storageMenu:Hide() end
        if not self.switching and K.guildOpen then self:Close() end
    end)
    UISpecialFrames[#UISpecialFrames+1]=f:GetName()
    return f
end
local function drawTabs(f,y)
    local n=#G.tabs
    f.tabTop=y
    local buy=G:UpdateTabTools()
    local span=math.floor((buy and 486 or 588)/math.max(1,n))
    if buy then put(f.buyTab,14+n*span,y) end
    for i,p in ipairs(G.tabs) do
        local b=f.tabs[i] or button(f,"",0,0,span-6,changeTab)
        f.tabs[i]=b; b.tab=i; b:SetWidth(span-6)
        if not b.emblem then
            b:RegisterForClicks("LeftButtonUp","RightButtonUp")
            b.emblem=b:CreateTexture(nil,"ARTWORK"); b.emblem:SetSize(19,19)
            b.emblem:SetPoint("LEFT",7,0); b.emblem:SetTexCoord(.07,.93,.07,.93)
            b.fsLabel:ClearAllPoints(); b.fsLabel:SetPoint("LEFT",31,0)
        end
        b.emblem:SetTexture(p.icon or 134400)
        b:SetText(span<100 and tostring(i) or p.name)
        H:TextHeight(b.fsLabel,span-43,1); H:SetHelp(b,p.name.."  ·  "..rights(p))
        b:SetEnabled(p.view); b:SetAlpha(p.view and 1 or .42)
        put(b,14+(i-1)*span,y); B:StorageHighlight(b,G.tab==i); b:Show()
    end
    for i=n+1,#f.tabs do f.tabs[i]:Hide() end
end
function G:Render(request)
    local f=self.window
    local p=self.tabs[self.tab]
    local items=self.mode=="items"
    local guild=T:Text(T:Call(GetGuildInfo,"player"))
    local y=B:LayoutStorageHeader(f,width,guild~="" and ("Guild Bank  ·  "..guild) or "Guild Bank",true)
    H:SetHelp(f.heading,guild~="" and guild or "Guild Bank")
    drawTabs(f,y)
    y=y+38
    for i,m in ipairs(modes) do
        local b=f.modes[m[1]]
        b:SetEnabled(p~=nil or m[1]=="money" or m[1]=="items")
        put(b,14+(i-1)*147,y); B:StorageHighlight(b,self.mode==m[1])
    end
    y=y+39
    put(f.access,14,y)
    local access=(p and (p.name.."  ·  "..rights(p))) or "No accessible item tabs"
    f.access:SetText(access); H:SetHelp(f.access,access)
    y=y+math.max(25,H:TextHeight(f.access,582,1)+8)
    put(f.search,14,y); put(f.filter,328,y); put(f.clear,518,y)
    put(f.items,14,y+38); put(f.ledger,14,y); put(f.none,14,y+147)
    local grid=items and p~=nil
    f.search:SetShown(grid); f.filter:SetShown(grid); f.clear:SetShown(grid); f.items:SetShown(grid)
    f.none:SetShown(items and not p)
    local empty=self.tabsUnavailable and "Waiting for guild bank data."
        or #self.tabs>0 and "Your guild rank has no viewable tabs."
        or f.buyTab:IsShown() and "Choose + Buy tab to open your first storage tab."
        or "No guild bank tabs available."
    f.none:SetText(empty)
    if not grid then
        clearGrid(f)
        self.hint=self.mode=="money" and "Guild transactions" or self.mode=="log" and "Transactions on this tab"
            or self.mode=="info" and "Information for this tab"
            or self.tabsUnavailable and "Tab data unavailable. Reopen the guild bank if this persists."
            or f.buyTab:IsShown() and "Check the price and guild balance before confirming."
            or "Check your guild permissions."
        self:Message(self.message)
    end
    if not self.usage then B:StorageUsage(f,{capacity=0,free=0}); f.storageHeader.counter:SetText("—") end
    if items then
        self:ShowLedger(nil)
        if grid then drawGrid(f) end
    else self:ShowLedger(self.mode,request) end
    y=y+343
    put(f.status,14,y)
    y=y+math.max(27,H:TextHeight(f.status,582,1)+9)
    put(f.footer,14,y); put(f.editTab,355,y); put(f.toolSettings,494,y)
    f:SetHeight(y+46)
    self:FitBank()
end
-- Follow the client's tab unless the user selects another one or access
-- changes. Verify the destination before rendering any clickable cells.
function G:Refresh(request,desired)
    if not self:Ready() then return end
    local n=T:Call(_G.GetNumGuildBankTabs)
    self.tabsUnavailable=not T:Number(n) or n<0 or n>8 or n%1~=0
    if self.tabsUnavailable then n=0 end
    local first
    self.tabs={}
    for i=1,n do
        local p=self:Permissions(i)
        self.tabs[i]=p
        if p.view and not first then first=i end
    end
    local current=T:Call(_G.GetCurrentGuildBankTab)
    local tab=desired or current
    if not self.tabs[tab] or not self.tabs[tab].view then tab=first end
    if tab and current~=tab then
        T:Call(_G.SetCurrentGuildBankTab,tab)
        if T:Call(_G.GetCurrentGuildBankTab)~=tab then tab=nil; self.tabsUnavailable=true end
    end
    if self.tab~=tab then
        self.tab=tab; self.usage=nil; request=true
        self.message=nil; self.category=nil
        if not tab and self.mode~="money" then self.mode="items" end
    end
    if request and tab then T:Call(_G.QueryGuildBankTab,tab) end
    self:Render(request); self:UpdateMoney()
end
function G:Select(tab,mode)
    if not self:Ready() or (self.tabDialog and self.tabDialog.action) or (tab and not self:Permissions(tab).view) then return end
    if self.mode==mode and self.tab==tab then return end
    if T:Call(CursorHasItem) and (mode~="items" or self.mode~="items" or not self:Permissions(tab).deposit) then
        self:Message("Choose a deposit tab or put down the item on your cursor."); return
    end
    self.window.search:ClearFocus()
    if self.window.storageMenu then self.window.storageMenu:Hide() end
    self.mode=mode; self.message=nil
    self:Refresh(true,tab)
    if B.window and B.window:IsShown() then B:Refresh() end
end
function G:QueueRefresh(moved)
    if not self:Ready() then return end
    if moved then self.refreshCarried=true end
    if self.queued then return end
    local session=self.session
    self.queued=true
    C_Timer.After(.06,function()
        if self.session~=session then return end
        local carried=self.refreshCarried
        self.queued,self.refreshCarried=nil,nil
        if not self:Ready() then return end
        self:Refresh()
        if carried and B.window and B.window:IsShown() then B:Refresh() end
    end)
end
function G:Dismiss()
    self.session=self.session+1
    self.switching=true
    self:CloseTabDialog(); self:CloseMoney(); self:ShowLedger(nil)
    self.awaitingPurchase,self.tabsUnavailable=nil,nil
    local f=self.window
    if f then
        f:Hide(); f.search:SetText(""); clearGrid(f)
    end
    self.switching,self.positioned,self.closePending=nil,nil,nil
    self.queued,self.refreshCarried,self.usage=nil,nil,nil
    self.tab,self.tabs,self.category,self.message,self.mode=nil,{},nil,nil,"items"
    self:SetNativeHidden(native(),false)
end
function G:Close()
    if InCombatLockdown() then self.closePending=true; return end
    K.guildOpen=false
    K:SyncLifecycle()
    self:Dismiss()
    if _G.CloseGuildBankFrame then T:Call(_G.CloseGuildBankFrame)
    elseif native() then native():Hide() end
    if B.window and B.window:IsShown() then B.window:Hide() end
end
local function supported()
    return _G.GetNumGuildBankTabs and _G.GetGuildBankTabInfo and _G.GetGuildBankItemInfo
        and _G.GetGuildBankItemLink and _G.GetCurrentGuildBankTab and _G.SetCurrentGuildBankTab
        and _G.QueryGuildBankTab and _G.PickupGuildBankItem and _G.AutoStoreGuildBankItem
end
function G:Open()
    if not active() or not supported() then return end
    if self:Ready() then self:Refresh(); return end
    self.session=self.session+1
    self:CreateWindow():Show()
    self:Refresh(true)
    if not self:Ready() then return end
    self:SetNativeHidden(native(),true)
    if B.window and B.window:IsShown() then B:Refresh() end
end
function G:Begin()
    self:Dismiss()
    self:Open()
    -- The load-on-demand guild UI may handle the opening event after us.
    if not self:Ready() and K:Data().customGuildWindow then
        local session=self.session
        C_Timer.After(0,function()
            if session==self.session and K.guildOpen then self:Open() end
        end)
    end
end
-- Some clients open this load-on-demand UI without the two legacy vault
-- events. The frame hooks are passive and share the same session guards.
function G:WatchNative()
    local frame=native()
    if not frame or not frame.HookScript then return false end
    if self.watched==frame then return true end
    self.watched=frame
    frame:HookScript("OnShow",function()
        if FS.initialized and FS:IsModuleEnabled("Bank") then K:Event("GUILDBANKFRAME_OPENED") end
    end)
    frame:HookScript("OnHide",function(b)
        if K.guildOpen and not b:IsShown() then K:Event("GUILDBANKFRAME_CLOSED") end
    end)
    return true
end
function G:Event(event,id)
    if event=="PLAYER_REGEN_ENABLED" then
        if self.closePending then self:Close()
        elseif K.guildOpen then self:Open()
        elseif self.hideNative then self:SetNativeHidden(native(),false) end
    elseif event=="PLAYER_REGEN_DISABLED" then
        self:CloseTabDialog(); self:CloseMoney()
    elseif event=="GUILDBANK_UPDATE_TABS" or event=="GUILD_ROSTER_UPDATE" then
        if self:Ready() then
            self:Refresh()
            if B.window and B.window:IsShown() then B:Refresh() end
        elseif K.guildOpen then self:Open() end
    elseif self:Ready() then
        if event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then self:FitBank()
        elseif event=="GUILDBANK_UPDATE_MONEY" or event=="GUILDBANK_UPDATE_WITHDRAWMONEY" or event=="PLAYER_MONEY" then
            self:UpdateMoney()
            if event=="GUILDBANK_UPDATE_MONEY" then drawTabs(self.window,self.window.tabTop) end
        elseif event=="GUILDBANKLOG_UPDATE" or event=="GUILDBANK_UPDATE_TEXT" or event=="GUILDBANK_TEXT_CHANGED" then
            self:LedgerEvent(event,id)
        elseif event=="GUILDBANKBAGSLOTS_CHANGED" or event=="GUILDBANK_ITEM_LOCK_CHANGED"
            or (event=="GET_ITEM_INFO_RECEIVED" and self.waitingData and T:Number(id) and self.waitingData[id]) then
            self:QueueRefresh()
        end
    end
end
