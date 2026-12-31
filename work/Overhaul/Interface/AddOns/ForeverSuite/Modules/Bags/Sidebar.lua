local _, FS = ...
local B, V = FS.modules.Bags, FS.modules.Vendor
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local categoryIcons={
    Favorites="Star", Gear="Sword", Consumables="Potion", Ammo="Arrowhead", Materials="Layers",
    ["Quest Items"]="Scroll", Junk="Trash", Bags="Bag", Stock="Chest", Gems="Gem",
    Recipes="Book", Professions="Hammer", Keys="Key", Pets="Paw", Mounts="Mount",
    Currency="Coin", Housing="Home", Enhancements="Wand", Glyphs="Icon", Holiday="Calendar", Other="Grid",
}
local function text(parent,value,x,y,width)
    local f=FS.Widgets:Label(parent,"ForeverSuiteFontSmall")
    B:StorageText(f)
    f:SetText(value)
    f:SetPoint("TOPLEFT",x,y); f:SetWidth(width); f:SetJustifyH("LEFT")
    return f
end
local function part(parent,layer,w,h)
    local t=parent:CreateTexture(nil,layer)
    t:SetSize(w,h)
    return t
end
local function paintRow(c,p)
    local selected,hot=c.fsStorageSelected,c.fsStorageHover
    FS.Eclipse:TintIcon(c.icon,hot and p.secondary or p.accent,c.glyph)
    c.icon:SetAlpha((selected or hot) and 1 or .78)
    c.chip:SetColorTexture(unpack(selected and p.accent or hot and p.selected or p.card))
    c.count:SetTextColor(unpack(selected and p.sidebar or hot and p.secondary or p.accent))
end
local function paintGrip(grip,p)
    local color=grip.hot and p.accent or p.border
    for _,dot in ipairs(grip.dots) do dot:SetColorTexture(unpack(color)) end
end
function B:RefreshSidebarTheme(p)
    local f=self.window
    if not f or not f.sidebar or not f.sidebarRows then return end
    p=p or FS.Themes:Palette()
    f.sidebarTitle:SetTextColor(unpack(p.accent))
    f.sidebarHead:SetColorTexture(unpack(p.headerTop))
    f.sidebarHint:SetTextColor(unpack(p.secondary))
    f.sidebarTrack:SetColorTexture(unpack(p.border)); f.sidebarThumb:SetColorTexture(unpack(p.accent))
    for _,c in ipairs(f.sidebarRows) do if c.entry then paintRow(c,p) end end
    if f.resize then paintGrip(f.resize,p) end
end
local function showCategory(c)
    local entry=c.entry
    if not entry then return end
    GameTooltip:SetOwner(c,"ANCHOR_LEFT")
    GameTooltip:AddLine(entry.title,1,1,1,true)
    if B.sidebarMax>0 then GameTooltip:AddLine(FS.L.M_BAGS_SCROLL_FOR_MORE_CATEGORIES,.72,.74,.83,true) end
    GameTooltip:Show()
end
local function enter(c)
    B:StorageHighlight(c,c.fsStorageSelected,true)
    paintRow(c,FS.Themes:Palette()); showCategory(c)
end
local function leave(c)
    if not c.fsStorageHover then return end
    B:StorageHighlight(c,c.fsStorageSelected)
    paintRow(c,FS.Themes:Palette())
    if not GameTooltip.IsOwned or GameTooltip:IsOwned(c) then GameTooltip:Hide() end
end
local function choose(c)
    if c.entry then B:SelectView(c.entry.mode,c.entry.category) end
end
local function createRow(parent)
    local c=CreateFrame("Button",nil,parent,"BackdropTemplate")
    c.fsStorageNav=part(c,"ARTWORK",2,17); c.fsStorageNav:SetPoint("LEFT"); c.fsStorageNav:Hide()
    c.icon=part(c,"ARTWORK",16,16); c.icon:SetPoint("LEFT",8,0)
    c.chip=part(c,"ARTWORK",28,19); c.chip:SetPoint("RIGHT",-5,0)
    c.caption=text(c,"",0,0,110); c.caption:ClearAllPoints(); c.caption:SetPoint("LEFT",30,0)
    c.count=text(c,"",0,0,24); c.count:ClearAllPoints(); c.count:SetPoint("CENTER",c.chip); c.count:SetJustifyH("CENTER")
    c.count.fsFace=FS.boldFont; FS:ApplyFont(c.count,11,"")
    c.caption:SetWordWrap(false); c.count:SetWordWrap(false)
    B:StorageSkin(c,"button")
    c:SetScript("OnEnter",enter); c:SetScript("OnLeave",leave); c:SetScript("OnHide",leave)
    c:SetScript("OnClick",choose)
    return c
end
-- Scrolling just rebinds the visible rows. No vendor scan, resort or inventory rebuild.
local function drawRows(f)
    local db,p=FS.db.bags,FS.Themes:Palette()
    local side=f.sidebar
    local offset,visible=B.sidebarOffset,side.visibleCount
    local width=side:GetWidth()-12
    local height=side.rowHeight-4
    local _,font=f.sidebarRows[1].count:GetFont()
    for i,c in ipairs(f.sidebarRows) do
        local entry=i<=visible and side.entries[i+offset] or nil
        local previous=c.entry
        c.entry=entry; c:SetShown(entry~=nil)
        if entry then
            c:SetSize(width,height)
            c:ClearAllPoints(); c:SetPoint("TOPLEFT",6,-side.rowTop-(i-1)*side.rowHeight)
            c.caption:SetText(entry.title); c.count:SetText(entry.count)
            if c.glyph~=entry.icon then
                c.glyph=entry.icon; c.icon:SetTexture(icons..c.glyph..".png")
            end
            local measured=c.count.GetUnboundedStringWidth and c.count:GetUnboundedStringWidth() or #tostring(entry.count)*(font or 11)*.7
            local chip=math.max(26,math.min(width*.35,math.ceil(measured)+10))
            c.chip:SetSize(chip,math.min(height-4,(font or 11)+8))
            c.count:SetSize(chip-4,height); c.caption:SetSize(width-chip-40,height)
            local selected=db.category==entry.category and (entry.mode or "categories")==db.viewMode
            B:StorageHighlight(c,selected,c.fsStorageHover); paintRow(c,p)
            if c.fsStorageHover and previous and previous.title~=entry.title then showCategory(c) end
        end
    end
    local more=B.sidebarMax>0
    f.sidebarTrack:SetShown(more); f.sidebarThumb:SetShown(more)
    f.sidebarHint:SetShown(more and side.footer>=28)
    if more then
        local track=width-8
        local thumb=math.max(12,math.floor(track*visible/#side.entries))
        f.sidebarTrack:SetWidth(track); f.sidebarThumb:SetWidth(thumb)
        f.sidebarThumb:ClearAllPoints()
        f.sidebarThumb:SetPoint("LEFT",f.sidebarTrack,"LEFT",math.floor((track-thumb)*offset/B.sidebarMax+.5),0)
        f.sidebarHint:SetText((offset+1).." – "..(offset+visible).."  /  "..#side.entries)
    end
end
function B:SelectView(mode, category)
    FS.db.bags.viewMode = mode or "categories"
    FS.db.bags.category = category or "All"
    self.page, self.selected, self.itemOptions, self.inspectOpen = 1, nil, false, false
    self:Refresh()
end
function B:AddCategory(name)
    if InCombatLockdown() or type(name) ~= "string" then return false end
    name = name:match("^%s*(.-)%s*$")
    if #name < 1 or #name > 24 or name:find("[%c|]") or #FS.db.bags.customCategories >= 12 then
        return false, FS.L.M_BAGS_USE_1_24_CHARACTERS_UP_TO
    end
    for _, existing in ipairs(self.categories) do
        if existing:lower() == name:lower() or (self.categoryNames[existing] or ""):lower() == name:lower() then return false, FS.L.M_BAGS_THAT_CATEGORY_ALREADY_EXISTS end
    end
    for _, reserved in ipairs({ "Recent", FS.L.M_BAGS_RECENT_ITEMS, "Free Slots", "OneBag", "MultiBag" }) do
        if reserved:lower() == name:lower() then return false, FS.L.M_BAGS_CHOOSE_A_DIFFERENT_CATEGORY_NAME end
    end
    FS.db.bags.customCategories[#FS.db.bags.customCategories + 1] = name
    self:NormalizeSettings()
    if self.selected then self:AssignCategory(name) end
    self.status = FS.L.M_BAGS_CATEGORY_ADDED_SELECT_AN_ITEM_THEN
    self:Refresh(); return true
end
function B:CreateSidebar(f)
    local side=CreateFrame("Frame",nil,f,"BackdropTemplate"); f.sidebar=side
    side:SetPoint("TOPLEFT",1,-62); side:SetSize(194,390)
    self:StorageSkin(side,"slot")
    f.sidebarHead=part(side,"ARTWORK",192,30)
    f.sidebarHead:SetPoint("TOPLEFT",1,-1)
    local glyph=FS.Eclipse:Icon(side,"Layers",16)
    glyph:SetDrawLayer("OVERLAY"); glyph:SetPoint("LEFT",f.sidebarHead,"LEFT",10,0)
    f.sidebarTitle=text(side,"CATEGORIES",0,0,140)
    f.sidebarTitle:ClearAllPoints(); f.sidebarTitle:SetPoint("LEFT",glyph,"RIGHT",7,0)
    f.sidebarTitle.fsFace=FS.boldFont; FS:ApplyFont(f.sidebarTitle,11,"")
    f.sidebarTrack=part(side,"ARTWORK",1,3)
    f.sidebarTrack:SetPoint("BOTTOMLEFT",10,7)
    f.sidebarThumb=part(side,"OVERLAY",1,3)
    f.sidebarHint=text(side,"",0,0,148); f.sidebarHint:SetJustifyH("CENTER")
    f.sidebarHint:ClearAllPoints(); f.sidebarHint:SetPoint("BOTTOM",0,12)
    FS:ApplyFont(f.sidebarHint,11,"")
    side:EnableMouseWheel(true)
    side:SetScript("OnMouseWheel",function(_,delta)
        if InCombatLockdown() or not side.entries then return end
        local offset=math.max(0,math.min(self.sidebarMax,self.sidebarOffset-delta))
        if self.sidebarOffset~=offset then self.sidebarOffset=offset; drawRows(f) end
    end)
    f.sidebarRows={}
    for i=1,18 do f.sidebarRows[i]=createRow(side) end
    f.categoryDialog = CreateFrame("Frame", nil, f, "BackdropTemplate")
    local panel = f.categoryDialog; panel:SetSize(350, 164); panel:SetPoint("CENTER")
    panel:SetFrameLevel(f:GetFrameLevel() + 40); panel:EnableMouse(true)
    FS.Eclipse:Surface(panel,"window")
    local plus=FS.Eclipse:Icon(panel,"Plus",18); plus:SetPoint("TOPLEFT",16,-14)
    local heading=text(panel, FS.L.M_BAGS_NEW_CATEGORY, 42, -12, 290)
    heading.fsFace=FS.boldFont; FS:ApplyFont(heading,17)
    f.categoryName = CreateFrame("EditBox", nil, panel, "BackdropTemplate")
    local input = f.categoryName; input:SetSize(318, 28); input:SetPoint("TOPLEFT", 16, -43)
    input:SetFontObject("ForeverSuiteFontSmall"); input:SetAutoFocus(false); input:SetTextInsets(8, 8, 0, 0)
    FS.Eclipse:Surface(input,"input")
    input:SetMaxLetters(24)
    f.categoryError = text(panel, FS.L.M_BAGS_SELECT_AN_ITEM_TO_ASSIGN_IT, 16, -81, 318)
    local function save()
        local ok, message = self:AddCategory(input:GetText())
        if ok then input:ClearFocus(); input:SetText(""); panel:Hide()
        else f.categoryError:SetText(message or FS.L.M_BAGS_ENTER_A_CATEGORY_NAME) end
    end
    local add=FS.HUD:Button(panel,FS.L.M_BAGS_ADD_CATEGORY_2,16,-118,153,save)
    FS.Eclipse:StyleButton(add,"Check")
    FS.HUD:Button(panel,"Cancel",181,-118,153,function() input:ClearFocus(); panel:Hide() end)
    input:SetScript("OnEnterPressed", save)
    input:SetScript("OnEscapePressed", function() input:ClearFocus(); panel:Hide() end)
    panel:Hide()
    f.resize = CreateFrame("Button", nil, f)
    f.resize:SetSize(20,20); f.resize:SetPoint("BOTTOMRIGHT",-1,1)
    f.resize:EnableMouse(true); f.resize.dots={}
    f.resize:SetScript("OnEnter",function(b) b.hot=true; paintGrip(b,FS.Themes:Palette()) end)
    f.resize:SetScript("OnLeave",function(b) b.hot=nil; paintGrip(b,FS.Themes:Palette()) end)
    for i=1,3 do
        for j=1,i do
            local dot=f.resize:CreateTexture(nil,"ARTWORK")
            f.resize.dots[#f.resize.dots+1]=dot; dot:SetSize(3,3)
            dot:SetPoint("BOTTOMRIGHT",-3-(j-1)*5,3+(3-i)*5)
        end
    end
    self:RefreshSidebarTheme()
    f.resize:SetScript("OnMouseDown", function(_, mouse)
        if mouse ~= "LeftButton" or f.fsEmbeddedInConfig or InCombatLockdown() then return end
        local x, y = GetCursorPosition()
        self.resizeStart = { x = x, y = y, width = FS.db.bags.width, height = FS.db.bags.height, scale = f:GetEffectiveScale() }
        local fx, fy = f:GetCenter(); local ux, uy = UIParent:GetCenter()
        local ratio = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if fx and fy and ux and uy then
            f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "CENTER", fx - ux / ratio - f:GetWidth() / 2, fy - uy / ratio + f:GetHeight() / 2)
        end
        f.resize:SetScript("OnUpdate", function()
            if InCombatLockdown() or not self.resizeStart then return end
            local cx, cy = GetCursorPosition(); local start = self.resizeStart
            local width=math.max(660,math.min(1100,math.floor(start.width+(cx-start.x)/start.scale+.5)))
            local height=math.max(420,math.min(780,math.floor(start.height-(cy-start.y)/start.scale+.5)))
            if FS.db.bags.width==width and FS.db.bags.height==height then return end
            FS.db.bags.width,FS.db.bags.height=width,height
            self:Refresh(self.view and self.view.plan)
        end)
    end)
    f.resize:SetScript("OnMouseUp", function()
        if self.resizeStart and not InCombatLockdown() then f:GetScript("OnDragStop")(f) end
        self.resizeStart = nil; f.resize:SetScript("OnUpdate", nil)
    end)
    f:HookScript("OnHide", function()
        self.resizeStart = nil; f.resize:SetScript("OnUpdate", nil); input:ClearFocus(); panel:Hide()
    end)
    f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel", function(_, delta) self.page = math.max(1, self.page - delta); self:Refresh() end)
    f:SetScript("OnUpdate", function(_, elapsed)
        self.recentElapsed = (self.recentElapsed or 0) + elapsed
        if self.recentElapsed < 10 or InCombatLockdown() then return end
        self.recentElapsed = 0
        local changed = false
        for id, time in pairs(self.recentItems or {}) do
            if GetTime() - time >= 600 then self.recentItems[id] = nil; changed = true end
        end
        if changed then self:Refresh() end
    end)
end
function B:RefreshSidebar(view)
    local f, db = self.window, FS.db.bags
    local style=self:StorageLayout()
    local width, height = self:StorageWidth(), db.height
    local sidebar=style=="Vault"
    local fontSize=select(2,f.title:GetFont()) or 14
    local sidebarWidth=math.max(142,math.min(232,fontSize*7+42))
    local contentX=sidebar and sidebarWidth+29 or 14
    local contentWidth=width-contentX-14
    local function at(frame,x,y) frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",x,-y) end
    local list=style=="Ledger"
    local top=self:LayoutStorageHeader(f,width,"Inventory",false)
    f.layoutPicker:SetText(style)
    self:StorageArrow(f.layoutPicker,"down","RIGHT")
    self:StorageArrow(f.filter,not sidebar and "down" or nil,"RIGHT")
    f.organize:SetShown(not list and style~="Satchels")
    local bank=FS.modules.Bank
    local depositTarget=bank and (bank.open==true or bank.guildOpen==true)
    local account=bank and bank.open and bank.IsCustomOpen and bank:IsCustomOpen() and bank:Data().account
    local guildBlocked=bank and bank.guildOpen and self:CustomBankHost()==FS.GuildBank and not FS.GuildBank:CanDeposit()
    f.depositMaterials:SetShown(depositTarget==true and not account and not guildBlocked)
    f.depositMaterials.help=(bank and bank.guildOpen==true and not bank.open)
        and FS.L.M_BAGS_MOVE_EVERY_TRADABLE_CRAFTING_MATERIAL_FROM
        or FS.L.M_BAGS_MOVE_EVERY_CRAFTING_MATERIAL_FROM_YOUR
    FS.Eclipse:Toggle(f.protectToggle,FS.modules.Vendor:Settings().protectRare==true); f.protectToggle:Show()
    f.filter:SetShown(not sidebar)
    f.sidebar:SetShown(sidebar)
    local controls={}
    if not sidebar then controls[#controls+1]={f.filter,102} end
    if f.organize:IsShown() then controls[#controls+1]={f.organize,92} end
    if f.depositMaterials:IsShown() then controls[#controls+1]={f.depositMaterials,124} end
    controls[#controls+1]={f.protectToggle,154}
    controls[#controls+1]={f.layoutPicker,126}
    controls[#controls+1]={f.more,100}
    self:StorageHighlight(f.organize,db.sort=="name")
    local bodyTop=self:LayoutStorageToolbar(f,width,top,controls)
    local slotSize=style=="Field Kit" and 34 or list and math.max(28,fontSize+9) or 38
    local contentTop=self:LayoutStorageColumns(f,list,contentX,bodyTop,contentWidth,slotSize,self.quantitySort)
    local footerReserve=math.max(112,fontSize*3+62)
    local merchant=V.merchantOpen and MerchantFrame and MerchantFrame:IsShown() and V:Settings().enabled
    local minContent=math.max(90,fontSize+64)+(merchant and 58 or 0)
    if sidebar then minContent=math.max(minContent,2*fontSize+50+(merchant and 58 or 0)) end
    local viewportHeight=math.max(style=="Field Kit" and math.min(height,408) or height,contentTop+footerReserve+minContent)
    self.textLayout={width=width,height=height,viewportHeight=viewportHeight,contentX=contentX,contentWidth=contentWidth,contentTop=contentTop,
        headerHeight=math.max(27,fontSize+10),footerReserve=footerReserve,slotSize=slotSize,fontSize=fontSize}
    self:PlaceStorageTools(f)
    if not sidebar then return end

    local H=FS.HUD
    local sidebarHeight=viewportHeight-bodyTop-footerReserve-(merchant and 58 or 0)
    f.sidebar:SetSize(sidebarWidth,sidebarHeight); at(f.sidebar,14,bodyTop)
    H:TextHeight(f.sidebarTitle,sidebarWidth-46,1)
    local counts,recent,now={},0,GetTime()
    for _, row in ipairs(view.plan.items) do
        local time=self.recentItems and self.recentItems[row.id]
        if time and now-time<600 then recent=recent+1 end
        local name = self:Category(row,true)
        counts[name] = (counts[name] or 0) + 1
        if db.favorites[row.id] then counts.Favorites=(counts.Favorites or 0)+1 end
    end
    local entries={
        {title=FS.L.M_BAGS_ALL_ITEMS,category="All",icon="Grid",count=#view.plan.items},
        {title=FS.L.M_BAGS_RECENT_ITEMS_2,category="All",mode="recent",icon="Clock",count=recent},
    }
    for _, name in ipairs(self.categories) do
        local custom
        for _,value in ipairs(db.customCategories) do if value==name then custom=true; break end end
        if name~="All" and (name=="Favorites" or counts[name] or custom or name==db.category) then
            entries[#entries+1]={title=self.categoryNames[name] or name,category=name,icon=categoryIcons[name] or "Pin",count=counts[name] or 0}
        end
    end
    local _,labelSize=f.sidebarRows[1].caption:GetFont()
    local _,countSize=f.sidebarRows[1].count:GetFont()
    local titleHeight=math.max(30,f.sidebarTitle:GetHeight()+12)
    f.sidebarHead:SetSize(sidebarWidth-2,titleHeight)
    local side=f.sidebar
    side.rowTop=titleHeight+6
    side.rowHeight=math.max(32,(labelSize or 13)+14,(countSize or 11)+15)
    side.entries=entries
    local space=sidebarHeight-side.rowTop
    local needScroll=#entries>math.min(#f.sidebarRows,math.floor((space-4)/side.rowHeight))
    local hintHeight=H:TextHeight(f.sidebarHint,sidebarWidth-18,1)
    side.footer=needScroll and (space>=side.rowHeight+hintHeight+18 and hintHeight+18 or 14) or 4
    side.visibleCount=math.max(1,math.min(#f.sidebarRows,math.floor((space-side.footer)/side.rowHeight)))
    self.sidebarMax=math.max(0,#entries-side.visibleCount)
    self.sidebarOffset=math.min(self.sidebarOffset or 0,self.sidebarMax)
    drawRows(f)
end

function B:PlaceStorageTools(f)
    local button=f.fsContextLauncher
    if not button then return end
    if button:GetParent()~=f then button:SetParent(f) end
    button:SetText(FS.L.M_BAGS_BAG_TOOLS); button:SetWidth(102)
    FS.HUD:FitButton(button,1,25)
    button:ClearAllPoints(); button:SetPoint("BOTTOM",f,"BOTTOM",0,6)
    if not button.fsStorageControl then
        self:StorageSkin(button,"button"); button.fsStorageControl=true
    end
end
