local _,FS=...
local F,T,H=FS.modules.LootFeed,FS.Tools,FS.HUD
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local symbols={item="Bag",money="Coin",currency="Layers",reputation="Crown",skill="Hammer"}
local paper={.943,.94,.997}
local function part(owner,layer)
    local t=owner:CreateTexture(nil,layer or "ARTWORK")
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    return t
end
local function label(owner,bold,sample)
    local t=owner:CreateFontString(nil,"OVERLAY","ForeverSuiteFontSmall")
    t.fsFontModule="LootFeed"; t.fsFace=bold and FS.boldFont or FS.font; t.fsFixedFont=sample
    t:SetJustifyH("LEFT"); t:SetJustifyV("MIDDLE"); t:SetWordWrap(false)
    if t.SetMaxLines then t:SetMaxLines(1) end
    return t
end
local function font(t,size)
    if t.fsFixedFont then t:SetFont(t.fsFace,size,"") else FS:ApplyFont(t,size,"") end
    local _,actual=t:GetFont()
    return actual or size
end
local function surface(f,base,edge)
    f:SetBackdropColor(base[1],base[2],base[3],.98)
    f:SetBackdropBorderColor(edge[1],edge[2],edge[3],1)
end
local function tool(header,id,offset,tip,action,sample)
    local b
    if sample then
        b=CreateFrame("Frame",nil,header,"BackdropTemplate"); H:FlatSkin(b)
    else
        b=H:Button(header,"",0,0,24,action)
        b:ClearAllPoints(); H:SetHelp(b,tip)
    end
    b:SetSize(24,24); b:SetPoint("RIGHT",offset,0)
    b.glyph=part(b,"OVERLAY"); b.glyph:SetTexture(icons..id..".png")
    b.glyph:SetSize(16,16); b.glyph:SetPoint("CENTER")
    return b
end
local function headerFrame(parent,sample)
    local h=CreateFrame("Frame",nil,parent,"BackdropTemplate"); H:FlatSkin(h)
    h.badge=part(h,"BORDER"); h.badge:SetSize(24,24); h.badge:SetPoint("LEFT",5,0)
    h.logo=part(h); h.logo:SetSize(18,18); h.logo:SetPoint("CENTER",h.badge)
    h.logo:SetTexture(icons.."Star.png")
    h.title=label(h,true,sample); h.title:SetPoint("LEFT",37,0)
    h.title:SetText(FS.L.M_LOOTFEED_LOOT_FEED); h.title:SetTextColor(unpack(paper))
    h.settings=tool(h,"Sliders",-4,FS.L.M_LOOTFEED_SETTINGS,function()
        if not InCombatLockdown() then FS.Beginner:ShowModule("LootFeed") end
    end,sample)
    h.history=tool(h,"Clock",-32,FS.L.M_LOOTFEED_HISTORY,function() F:ShowWindow() end,sample)
    return h
end
local function paintHeader(h,p)
    surface(h,p.headerTop,p.border)
    h.badge:SetColorTexture(unpack(p.selected)); h.logo:SetVertexColor(unpack(p.accent))
    FS.Eclipse:TintIcon(h.settings.glyph,p.accent); FS.Eclipse:TintIcon(h.history.glyph,p.accent)
    if h.title.fsFixedFont then
        surface(h.settings,p.card,p.border); surface(h.history,p.card,p.border)
    end
end
local function layoutHeader(h,width,up)
    local height=math.max(32,font(h.title,14)+12)
    h.title:SetSize(width-101,height)
    h:SetSize(width,height); h:ClearAllPoints(); h:SetPoint(up and "BOTTOMLEFT" or "TOPLEFT")
    return height+4
end
function F:CreateFeed()
    if self.feed then return self.feed end
    local root=CreateFrame("Frame","ForeverSuiteLootFeed",UIParent); self.feed=root
    root.fsSuiteStyle=true; root.fsFontModule=self.name; root:SetFrameStrata("MEDIUM"); root:SetClampedToScreen(true)
    root:SetPoint("CENTER",UIParent,"CENTER",320,-40); root:SetSize(self:Data().width,316); root:EnableMouse(false); root:SetMovable(true)
    function root:fsFitScale(scale)
        return math.min(scale,math.max(1,UIParent:GetWidth()-32)/self:GetWidth(),math.max(1,UIParent:GetHeight()-32)/self:GetHeight())
    end
    local header=headerFrame(root); root.header=header; paintHeader(header,FS.Themes:Palette())
    header:EnableMouse(true); header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart",function()
        if not InCombatLockdown() then self.dragging=true; root.fsDirectDragging=true; root:StartMoving() end
    end)
    header:SetScript("OnDragStop",function()
        root:StopMovingOrSizing(); self.dragging=nil; root.fsDirectDragging=nil
        for _,entry in ipairs(self.entries) do entry.expires=GetTime()+self:Data().duration end
        local saved=FS.Layout:ScreenPosition("LootFeed")
        FS.Layout:Save("LootFeed",root,saved and saved.scale or 1)
    end)
    H:SetHelp(header,FS.L.M_LOOTFEED_DRAG_TO_MOVE_FS_LOOTFEED_PREVIEWS)
    root:SetScript("OnHide",function()
        root:SetScript("OnUpdate",nil); root:StopMovingOrSizing()
        self.dragging=nil; root.fsDirectDragging=nil
        if self.hovered then GameTooltip:Hide(); self.hovered=nil end
    end)
    self.animateScript=self.animateScript or function(_,dt) self:Animate(dt) end
    root:SetScript("OnShow",function()
        if #self.entries>0 then root:SetScript("OnUpdate",self.animateScript) end
    end)
    root:Hide(); self.pool={}
    FS.Layout:Register("LootFeed",root,"Loot Feed")
    hooksecurefunc(FS.Typography,"Apply",function() if self.feed and FS.db and not InCombatLockdown() then self:LayoutFeed() end end)
    self:LayoutFeed(); return root
end
-- Studio samples share the card geometry and paint code, but never participate
-- in capture, mouse handling, Masque, the live pool or its animation script.
local function card(parent,sample)
    local row=CreateFrame(sample and "Frame" or "Button",nil,parent,"BackdropTemplate")
    row.fsSuiteStyle=true; row.fsFontModule="LootFeed"; H:FlatSkin(row)
    row.rail=part(row); row.rail:SetWidth(2); row.rail:SetPoint("TOPLEFT",1,-1); row.rail:SetPoint("BOTTOMLEFT",1,1)
    row.iconButton=CreateFrame(sample and "Frame" or "Button",nil,row)
    row.iconButton:SetSize(34,34); row.iconButton:SetPoint("LEFT",10,0); row.iconButton:EnableMouse(false)
    row.tile=part(row.iconButton,"BACKGROUND"); row.tile:SetAllPoints()
    row.icon=part(row.iconButton); row.icon:SetAllPoints()
    row.iconBorder=part(row.iconButton,"OVERLAY"); row.iconBorder:SetAllPoints()
    row.symbol=part(row.iconButton,"OVERLAY"); row.symbol:SetSize(14,14)
    row.name=label(row,true,sample); row.name:SetTextColor(unpack(paper))
    row.chip=part(row,"BORDER")
    row.amount=label(row,true,sample); row.amount:SetPoint("CENTER",row.chip); row.amount:SetJustifyH("CENTER")
    row.detail=label(row,false,sample); row.detail:SetTextColor(.73,.74,.84)
    row.track=part(row,"BORDER"); row.track:SetPoint("BOTTOMLEFT",54,4); row.track:SetPoint("BOTTOMRIGHT",-10,4); row.track:SetHeight(2)
    row.progress=part(row); row.progress:SetPoint("BOTTOMLEFT",54,4); row.progress:SetHeight(2)
    return row
end
local function cardSurface(row,p)
    surface(row,row.hovered and p.selected or p.card,row.hovered and p.accent or p.border)
end
local function layoutCard(row,width,size)
    local heading=font(row.name,size)
    local small=font(row.detail,math.max(10,size-2))
    local value=font(row.amount,size)
    local height=math.max(52,math.max(heading,value)+small+27)
    row:SetSize(width,height)
    row.name:SetHeight(heading+5)
    row.chip:SetHeight(value+7)
    row.amount:SetHeight(value+5)
    row.detail:SetHeight(small+5)
    return height
end
local function fitCard(row,entry)
    local width=row:GetWidth()
    row.detail:SetWidth(width-(row.hasArt and 82 or 64))
    local measured=T:Call(row.amount.GetUnboundedStringWidth,row.amount)
    if not T:Number(measured) or measured<=0 then
        local _,size=row.amount:GetFont()
        measured=#row.amount:GetText()*(size or 13)*.65
    end
    local badge=math.min(width-124,math.max(36,math.ceil(measured)+16))
    row.chip:SetWidth(badge); row.amount:SetWidth(badge-8); row.name:SetWidth(width-badge-72)
    local show=entry.progress~=nil and entry.maximum~=nil and entry.maximum>0
    row.track:SetShown(show); row.progress:SetShown(show and entry.progress>0)
    if show then row.progress:SetWidth(math.max(1,(width-64)*math.min(1,entry.progress/entry.maximum))) end
end
local function position(row,parent,up,y)
    if row.y==y and row.up==up then return end
    local edge=up and "BOTTOMLEFT" or "TOPLEFT"
    row.y=y; row.up=up; row:ClearAllPoints(); row:SetPoint(edge,parent,edge,0,up and y or -y)
end
function F:CreateRow()
    local row=card(self.feed)
    row:RegisterForClicks("LeftButtonUp","RightButtonUp")
    row:SetScript("OnEnter",function(b)
        if not b.entry then return end
        b.hovered=GetTime(); self.hovered=b; cardSurface(b,FS.Themes:Palette()); self:Tooltip(b)
    end)
    row:SetScript("OnLeave",function(b)
        if b.entry and b.hovered then b.entry.expires=b.entry.expires+math.max(0,GetTime()-b.hovered) end
        b.hovered=nil; cardSurface(b,FS.Themes:Palette()); if self.hovered==b then self.hovered=nil; GameTooltip:Hide() end
    end)
    row:SetScript("OnClick",function(b,mouse)
        if not b.entry then return end
        if mouse=="RightButton" then self:Dismiss(b.entry)
        elseif b.entry.link then
            if not T:Call(HandleModifiedItemClick,b.entry.link) then T:Call(SetItemRef,b.entry.link:match("|H(.-)|h") or b.entry.link,b.entry.link,mouse,b) end
        end
    end)
    row:SetScript("OnHide",function(b)
        if self.hovered==b then self.hovered=nil; GameTooltip:Hide() end
        b.hovered=nil
    end)
    self.pool[#self.pool+1]=row; return row
end
local function arrange(self,up)
    for i,entry in ipairs(self.entries) do
        local row=entry.row
        row.target=(i-1)*(self.rowHeight+4)+self.headerHeight
        position(row,self.feed,up,row.y or row.target-10)
    end
end
function F:LayoutFeed()
    if not self.feed then return end
    local data=self:Data(); local width=data.width; local up=data.growth=="Up"
    self.headerHeight=layoutHeader(self.feed.header,width,up)
    self.rowHeight=52
    for _,row in ipairs(self.pool) do
        self.rowHeight=layoutCard(row,width,data.textSize)
        row:EnableMouse(data.interactive)
        if row.entry then fitCard(row,row.entry) end
    end
    self.feed:SetSize(width,self.headerHeight+data.visible*(self.rowHeight+4))
    local saved=FS.Layout:ScreenPosition("LootFeed")
    self.feed:SetScale(self.feed:fsFitScale(saved and saved.scale or 1))
    arrange(self,up)
end
function F:Paint(entry,palette)
    local row=entry.row; if not row then return end
    local p=palette or FS.Themes:Palette()
    cardSurface(row,p)
    local accent=(entry.kind=="money" or entry.kind=="reputation") and p.secondary or p.accent
    local r,g,b=unpack(accent)
    if entry.kind=="item" and entry.quality then
        local qr,qg,qb=T:Call(GetItemQualityColor,entry.quality)
        if T:Number(qr) and T:Number(qg) and T:Number(qb) then r,g,b=qr,qg,qb end
    end
    row.rail:SetColorTexture(r,g,b,.95)
    row.tile:SetColorTexture(unpack(p.slot))
    if not row.masque then
        row.iconBorder:SetTexture(H.eclipseArt.."Tile-Minimal.png")
        row.iconBorder:SetVertexColor(r,g,b,.88); row.iconBorder:Show()
    end
    local glyph=icons..(entry.crafted and "Hammer" or symbols[entry.kind])..".png"
    local art=entry.icon or (entry.kind=="item" and 134400)
    row.hasArt=art and true or false; row.icon:SetShown(row.hasArt)
    if art then
        row.icon:SetTexture(art)
        if not row.masque then row.icon:SetTexCoord(.08,.92,.08,.92) end
    end
    local detail=(entry.detail or "")~=""
    row.symbol:SetTexture(glyph); row.symbol:SetVertexColor(unpack(accent))
    row.symbol:ClearAllPoints(); row.symbol:SetShown(not art or detail)
    row.detail:ClearAllPoints()
    if art then
        row.symbol:SetSize(14,14); row.symbol:SetPoint("LEFT",row.detail,"LEFT",-18,0)
        row.detail:SetPoint("BOTTOMLEFT",72,8)
    else
        row.symbol:SetSize(22,22); row.symbol:SetPoint("CENTER",row.iconButton)
        row.detail:SetPoint("BOTTOMLEFT",54,8)
    end
    row.name:SetText(entry.name); row.detail:SetText(entry.detail or "")
    row.name:ClearAllPoints(); row.chip:ClearAllPoints()
    if detail then
        row.name:SetPoint("TOPLEFT",54,-6); row.chip:SetPoint("TOPRIGHT",-9,-5)
    else
        row.name:SetPoint("LEFT",54,0); row.chip:SetPoint("RIGHT",-9,0)
    end
    row.chip:SetColorTexture(unpack(p.selected))
    row.amount:SetText(self:Amount(entry)); row.amount:SetTextColor(unpack(accent))
    row.track:SetColorTexture(unpack(p.border)); row.progress:SetColorTexture(unpack(accent))
    fitCard(row,entry)
end
function F:RefreshFeedTheme(p)
    if not self.feed then return end
    p=p or FS.Themes:Palette()
    paintHeader(self.feed.header,p)
    for _,entry in ipairs(self.entries) do self:Paint(entry,p) end
end
function F:SkinIcons()
    local group=self.masqueGroup
    if not group and self:Data().masque and LibStub then
        local ok,library=pcall(function() return LibStub("Masque",true) end)
        if ok and library and type(library.Group)=="function" then
            group=T:Call(library.Group,library,"ForeverSuite","Loot Feed"); self.masqueGroup=group
        end
    end
    if not group then return end
    local reskin=false
    for _,row in ipairs(self.pool or {}) do
        local use=self:Data().masque and row.entry and row.entry.kind=="item"
        if use and not row.masque then
            local ok=pcall(group.AddButton,group,row.iconButton,{Icon=row.icon,Border=row.iconBorder},"Item",true)
            row.masque=ok; if ok then reskin=true end
        elseif use and row.masque then
            reskin=true
        elseif not use and row.masque then
            T:Call(group.RemoveButton,group,row.iconButton); row.masque=nil; row.icon:SetTexCoord(.08,.92,.08,.92)
            if row.entry then self:Paint(row.entry) end
        end
    end
    if reskin then T:Call(group.ReSkin,group) end
end
function F:FindMerge(entry)
    if not self:Data().merge then return end
    local now=GetTime()
    for i=1,2 do
        local list=i==1 and self.entries or self.queue
        for _,old in ipairs(list) do
            if old.key==entry.key and not old.preview and now-old.received<=2 then return old end
        end
    end
end
function F:HasRoom(entry)
    return #self.entries<self:Data().visible or #self.queue<self.limits.queue or self:FindMerge(entry)~=nil
end
function F:Receive(entry)
    if not self:Ready() then return false end
    local eligible=self:Eligible(entry)
    if eligible==nil then
        entry.received=GetTime(); if #self.pending>=self.limits.pending then table.remove(self.pending,1) end
        self.pending[#self.pending+1]=entry; T:Call(C_Item and C_Item.RequestLoadItemDataByID,entry.id); return false
    end
    if not eligible then return false end
    -- A real item may arrive via LoadedItem while it iterates the pending
    -- list. Only the preview cards should disappear, never the other drops.
    if self.previewing then self:Clear(true) end
    local now=GetTime(); local previous=self:FindMerge(entry)
    if previous then
        previous.quantity=math.min(100000000,previous.quantity+entry.quantity)
        if entry.rank then previous.rank=math.max(previous.rank,entry.rank) end
        previous.received=now
        if previous.expires then previous.expires=now+self:Data().duration end
        self:Context(previous); self:Paint(previous); return true
    end
    if #self.entries>=self:Data().visible and #self.queue>=self.limits.queue then return false end
    entry.received=now; self:Context(entry,true)
    table.insert(self.history,1,entry); while #self.history>self.limits.history do table.remove(self.history) end
    self.queue[#self.queue+1]=entry; self:Promote(entry); return true
end
function F:Promote(fresh)
    if not self:Ready() then self:Clear(); return end
    local root=self:CreateFeed(); local data=self:Data()
    local resized=false
    while #self.entries<data.visible and #self.queue>0 do
        local entry=table.remove(self.queue,1); local row
        for _,candidate in ipairs(self.pool) do if not candidate.entry then row=candidate; break end end
        if not row then
            row=self:CreateRow(); row:EnableMouse(data.interactive)
            if layoutCard(row,data.width,data.textSize)~=self.rowHeight then resized=true end
        end
        entry.row=row; row.entry=entry; row.y=nil; row.hovered=nil; row.fade=0; row:SetAlpha(0)
        -- The new card already has current data. Older queued cards can
        -- have a different bag count, reputation or currency by now.
        if not entry.preview and entry~=fresh then self:Context(entry) end
        entry.started=GetTime(); entry.expires=entry.started+data.duration
        table.insert(self.entries,1,entry); row:Show(); self:Paint(entry)
    end
    -- Existing cards only change position when another gain arrives.
    if resized then self:LayoutFeed() else arrange(self,data.growth=="Up") end
    self:SkinIcons()
    if #self.entries>0 then
        root.header.title:SetText(self.previewing and FS.L.WORD_PREVIEW or FS.L.M_LOOTFEED_LOOT_FEED)
        root:Show(); root:SetScript("OnUpdate",self.animateScript)
    else root:SetScript("OnUpdate",nil); root:Hide() end
end
function F:Dismiss(entry)
    for i=#self.entries,1,-1 do if self.entries[i]==entry then
        self:ReleaseRow(entry); table.remove(self.entries,i); break
    end end
    self:Promote()
end
function F:ReleaseRow(entry)
    local row=entry.row; entry.row=nil
    if row then row.entry=nil; row:Hide() end
end
function F:Animate(dt)
    if not self:Ready() then self:Clear(); return end
    self.elapsed=(self.elapsed or 0)+dt; if self.elapsed<.03 then return end
    local step=self.elapsed; self.elapsed=0; local now=GetTime(); local changed=false
    for i=#self.entries,1,-1 do
        local entry=self.entries[i]; local row=entry.row
        local paused=row.hovered or self.dragging or FS.Layout.active
        if not paused and now>=entry.expires+.4 then
            self:ReleaseRow(entry); table.remove(self.entries,i); changed=true
        else
            local alpha=math.min(1,math.max(0,(now-entry.started)/.18))
            if not paused then alpha=math.min(alpha,math.max(0,(entry.expires+.4-now)/.4)) end
            if alpha~=row.fade then row:SetAlpha(alpha); row.fade=alpha end
            if row.y~=row.target then
                local y=row.y+(row.target-row.y)*math.min(1,step*18)
                position(row,self.feed,row.up,math.abs(row.target-y)<.1 and row.target or y)
            end
        end
    end
    if changed then self:Promote() end
end
local function examples()
    return {
        {kind="item",key="preview:item",name=FS.L.M_LOOTFEED_LINEN_CLOTH,quantity=6,icon=132889,detail=FS.L.M_LOOTFEED_SAMPLE_OWNED_24_VENDOR_78C,preview=true},
        {kind="money",key="preview:money",name=FS.L.M_LOOTFEED_MONEY_LOOTED,quantity=1250,icon=133784,detail=FS.L.M_LOOTFEED_SAMPLE_MONEY_GAIN,preview=true},
        {kind="currency",key="preview:currency",name="Currency",quantity=5,detail=FS.L.M_LOOTFEED_SAMPLE_75_100,progress=75,maximum=100,preview=true},
        {kind="reputation",key="preview:reputation",name="Orgrimmar",quantity=75,detail=FS.L.M_LOOTFEED_SAMPLE_FRIENDLY_1200_6000,progress=1200,maximum=6000,preview=true},
        {kind="skill",key="preview:skill",name="Leatherworking",rank=54,quantity=1,detail=FS.L.M_LOOTFEED_SAMPLE_54_75,progress=54,maximum=75,preview=true},
    }
end
function F:DrawFeedSample(parent,theme)
    local sample=parent.fsLootSample
    if not sample then
        local header=headerFrame(parent,true)
        sample={header=header,entries=examples()}; parent.fsLootSample=sample
        local y=layoutHeader(header,360,false)
        for i=#sample.entries,1,-1 do
            local row=card(parent,true); sample.entries[i].row=row
            position(row,parent,false,y); y=y+layoutCard(row,360,13)+4
        end
    end
    local p=FS.Themes:Palette(theme)
    paintHeader(sample.header,p)
    for _,entry in ipairs(sample.entries) do self:Paint(entry,p) end
end
function F:Preview()
    if not self:Ready() then FS:Print(FS.L.M_LOOTFEED_ENABLE_LOOT_FEED_AND_LEAVE_COMBAT); return end
    if #self.entries>0 then return end
    self.previewing=true
    self.queue=examples()
    self:Promote()
end
