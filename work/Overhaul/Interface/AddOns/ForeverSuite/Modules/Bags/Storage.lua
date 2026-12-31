local _, FS = ...
local B = FS.modules.Bags

B.storageLayouts = { "Vault", "Field Kit", "Quartermaster", "Ledger", "Satchels" }
B.storageDescriptions = {
    Vault = FS.L.M_BAGS_CATEGORIES_ON_THE_LEFT_WITH_ITEMS,
    ["Field Kit"] = FS.L.M_BAGS_ONE_COMPACT_GRID_WITH_A_CATEGORY,
    Quartermaster = FS.L.M_BAGS_A_COMPACT_GRID_BUILT_FOR_QUICK,
    Ledger = FS.L.M_BAGS_READ_ITEM_NAMES_CATEGORIES_STACK_SIZES,
    Satchels = FS.L.M_BAGS_SEE_EACH_BAG_IN_ITS_OWN,
}

function B:StorageLayout()
    local name = FS.db.bags.storageLayout
    return self.storageDescriptions[name] and name or "Satchels"
end

function B:StorageWidth()
    local width = FS.db.bags.width or 820
    local layout = self:StorageLayout()
    if layout == "Field Kit" then return math.min(width, 560) end
    if layout == "Quartermaster" then return math.min(width, 620) end
    return width
end

function B:SetStorageLayout(name,pane)
    if InCombatLockdown() or not self.storageDescriptions[name] then return false end
    FS.db.bags.storageLayout = name
    FS.db.bags.viewMode, FS.db.bags.category = "categories", "All"
    self.page, self.selected, self.itemOptions, self.inspectOpen = 1, nil, false, false
    local bank = FS.modules.Bank
    bank.page, bank.selected, bank.categoryIndex, bank.transferStatus = 1, nil, 1, nil
    self:Refresh()
    FS.modules.Profiles:PersistCurrent()
    return true
end

function B:StorageMenu(host, anchor, entries)
    if InCombatLockdown() then return end
    local H=FS.HUD
    local menu=host.storageMenu
    if not menu then
        menu=CreateFrame("Frame",nil,host,"BackdropTemplate")
        host.storageMenu=menu; menu.rows={}
        menu:EnableMouse(true); menu:SetClampedToScreen(true)
        menu:SetFrameStrata("FULLSCREEN_DIALOG"); menu:SetFrameLevel(host:GetFrameLevel()+40)
        self:StorageSkin(menu,"panel")
        menu:Hide()
    end
    if menu:IsShown() and menu.anchor==anchor then menu:Hide(); return end
    if host.filterMenu then host.filterMenu:Hide() end
    if host.options then host.options:Hide() end
    local y=8
    for i,entry in ipairs(entries) do
        local row=menu.rows[i]
        if not row then
            row=H:Button(menu,"",8,0,208,function(button) menu:Hide(); button.entry.choose() end)
            self:StorageSkin(row,"button")
            menu.rows[i]=row
        end
        row.entry=entry; row:SetText(entry.name); H:SetHelp(row,entry.help)
        self:StorageHighlight(row,entry.selected)
        row:ClearAllPoints(); row:SetPoint("TOPLEFT",8,-y); row:Show()
        y=y+H:FitButton(row,2)+4
    end
    for i=#entries+1,#menu.rows do menu.rows[i]:Hide(); menu.rows[i].entry=nil end
    menu:SetSize(224,y+4); menu.anchor=anchor
    menu:ClearAllPoints(); menu:SetPoint("TOPRIGHT",anchor,"BOTTOMRIGHT",0,-4); menu:Show()
end

function B:ChooseStorageLayout(host,anchor)
    local entries={}
    for _,name in ipairs(self.storageLayouts) do
        entries[#entries+1]={name=name,help=self.storageDescriptions[name],selected=self:StorageLayout()==name,
            choose=function() self:SetStorageLayout(name,"bags") end}
    end
    self:StorageMenu(host,anchor,entries)
end

function B:StorageBagName(bag, bank)
    if bank then
        if bag == (BANK_CONTAINER or -1) then return FS.L.M_BAGS_BANK_STORAGE end
        local labels = FS.modules.Bank.bagNames
        return labels and labels[bag] or (FS.L.M_BAGS_BANK_TAB .. bag)
    end
    if bag == 0 then return BACKPACK_TOOLTIP or "Backpack" end
    return GetBagName and GetBagName(bag) or (FS.L.M_BAGS_BAG .. bag)
end

-- These windows own their flat surfaces so the selected theme controls the
-- accents without putting textured panels behind every inventory slot.
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local paper={.94,.94,.99}
local skins = setmetatable({}, { __mode = "k" })
local palette
function B:StorageText(region)
    if region.fsStorageText then return end
    FS.Themes:ReleaseFont(region)
    region.fsStorageText=true
end
local function colors(index)
    local p = FS.Themes:Palette(index)
    local a = p.accent
    return {
        secondary=p.secondary,
        accent = { a[1], a[2], a[3], 1 },
        border = { p.border[1], p.border[2], p.border[3], 1 },
        panel = { p.surface[1], p.surface[2], p.surface[3], FS.Themes.editor and FS.Themes.editor.opacity/100 or .98 },
        header = { p.headerTop[1], p.headerTop[2], p.headerTop[3], 1 },
        section = { p.card[1], p.card[2], p.card[3], 1 },
        button = { p.button[1], p.button[2], p.button[3], 1 },
        slot = { p.slot[1], p.slot[2], p.slot[3], 1 },
        selected = { p.selected[1], p.selected[2], p.selected[3], 1 },
    }
end

local function paint(frame, role, custom)
    local p = custom or palette
    local fill=p[role]
    if frame.fsEmbeddedInConfig then
        frame:SetBackdropColor(0,0,0,0); frame:SetBackdropBorderColor(0,0,0,0)
    elseif frame.fsStorageNav then
        local selected=frame.fsStorageSelected
        if selected or frame.fsStorageHover then frame:SetBackdropColor(unpack(selected and p.selected or p.button))
        else frame:SetBackdropColor(0,0,0,0) end
        frame:SetBackdropBorderColor(0,0,0,0)
        frame.fsStorageNav:SetColorTexture(unpack(p.accent)); frame.fsStorageNav:SetShown(selected==true)
    elseif frame.fsStorageBare then
        frame:SetBackdropColor(0,0,0,0); frame:SetBackdropBorderColor(0,0,0,0)
    else
        frame:SetBackdropColor(unpack((frame.fsStorageSelected or frame.fsStorageHover) and p.selected or fill))
        if frame.fsStorageHover or frame.fsStorageSelected then frame:SetBackdropBorderColor(unpack(p.accent))
        elseif frame.fsStorageList then frame:SetBackdropBorderColor(0,0,0,0)
        elseif frame.fsQuality then frame:SetBackdropBorderColor(unpack(frame.fsQuality))
        else frame:SetBackdropBorderColor(unpack(p.border)) end
    end
    if frame.fsStorageRule then frame.fsStorageRule:SetColorTexture(unpack(p.border)) end
    if frame.fsTotal then
        frame.fsTotal:SetTextColor(unpack(p.accent)); frame.fsTotalBg:SetColorTexture(unpack(p.selected))
    end
    local caption = frame.caption or frame.fsLabel
    if caption then
        B:StorageText(caption)
        if frame.fsStorageBare or frame.fsStorageSelected then caption:SetTextColor(unpack(p.accent))
        elseif frame.fsStorageNav and not frame.fsStorageHover then caption:SetTextColor(.68,.68,.79,1)
        else caption:SetTextColor(.96,.95,.99,1) end
    end
end

function B:StorageArrow(control,direction,side)
    if control.fsStorageArrowDirection==direction and control.fsStorageArrowSide==side then return end
    local arrow=control.fsStorageArrow
    control.fsStorageArrowDirection,control.fsStorageArrowSide=direction,side
    if not direction then
        if arrow then arrow:Hide() end
        return
    end
    if not arrow then
        arrow=FS.Eclipse:Icon(control,"Chevron",13)
        control.fsStorageArrow=arrow
    end
    arrow:ClearAllPoints()
    arrow:SetPoint("CENTER",control,side,side=="LEFT" and 8 or -12,0)
    if direction=="right" then arrow:SetTexCoord(0,1,0,1)
    elseif direction=="up" then arrow:SetTexCoord(1,0,0,0,1,1,0,1)
    else arrow:SetTexCoord(0,1,1,1,0,0,1,0) end
    arrow:Show()
end

function B:StorageFavorite(cell,row)
    local favorite=row and row.id and FS.db.bags.favorites[row.id]
    local badge=cell.fsStorageFavorite
    if favorite and not badge then
        badge=cell:CreateTexture(nil,"OVERLAY",nil,2)
        badge:SetSize(14,14); badge:SetPoint("TOPRIGHT",cell.icon,"TOPRIGHT",1,1)
        cell.fsStorageFavorite=badge
        badge:SetTexture(icons.."Star.png"); FS.Eclipse:TintIcon(badge,palette.secondary)
    end
    if badge then badge:SetShown(not not favorite) end
end

function B:StorageGroupHeader(header,satchel,collapsed,entry)
    if not header.fsTotal then
        header.fsTotalBg=header:CreateTexture(nil,"BORDER")
        header.fsTotalBg:SetPoint("RIGHT",-1,0)
        local text=header:CreateFontString(nil,"OVERLAY")
        text.fsFixedFont=true; text:SetFont(FS.boldFont,11,"")
        text:SetPoint("CENTER",header.fsTotalBg)
        header.fsTotal=text
        header.fsGroup=FS.Eclipse:Icon(header,"Layers",14); header.fsGroup:SetPoint("LEFT",2,0)
    end
    header.fsGroup:SetShown(not satchel)
    local count=entry and entry.count and tostring(entry.count)
    header.fsTotal:SetText(count or "")
    header.fsTotalBg:SetShown(count~=nil)
    local reserve=count and math.max(34,#count*7+12) or 0
    if count then header.fsTotalBg:SetSize(reserve,math.min(19,header:GetHeight())) end
    header.fsStorageBare=true
    paint(header,"button")
    self:StorageArrow(header,satchel and (collapsed and "right" or "down") or nil,"LEFT")
    local caption=header.caption or header.fsLabel
    local inset=22
    caption:ClearAllPoints(); caption:SetPoint("LEFT",header,"LEFT",inset,0)
    FS.HUD:TextHeight(caption,header:GetWidth()-inset-reserve-6,1)
    if not header.fsStorageRule then
        local line=header:CreateTexture(nil,"BORDER")
        line:SetPoint("BOTTOMLEFT",0,0); line:SetPoint("BOTTOMRIGHT",0,0); line:SetHeight(1)
        header.fsStorageRule=line
    end
    header.fsStorageRule:SetColorTexture(unpack(palette.border))
    header.fsStorageRule:SetShown(not satchel)
end

function B:StorageBand(frame,footer,detail)
    if not frame.storageBand then
        frame.storageBand=CreateFrame("Frame",nil,frame,"BackdropTemplate")
        frame.storageBand:SetFrameLevel(frame:GetFrameLevel())
        self:StorageSkin(frame.storageBand,"header")
    end
    local band=frame.storageBand
    band:ClearAllPoints(); band:SetPoint("TOPLEFT",1,-footer); band:SetPoint("BOTTOMRIGHT",-1,1)
    if not frame.storageDivider then
        frame.storageDivider=frame:CreateTexture(nil,"BORDER")
        frame.storageDivider:SetHeight(1)
    end
    local line=frame.storageDivider
    line:ClearAllPoints(); line:SetPoint("TOPLEFT",14,-detail); line:SetPoint("TOPRIGHT",-14,-detail)
    line:SetColorTexture(unpack(palette.border))
end

local function position(frame,x,y)
    frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",x,-y)
end

local function chip(parent,value,w,h,size)
    local label=parent:CreateFontString(nil,"OVERLAY")
    label.fsFixedFont=true; label:SetFont(FS.boldFont,size,"")
    label:SetSize(w,h); label:SetText(value); label:SetJustifyH("CENTER")
    return label
end
local function shape(parent,layer,x,y,w,h)
    local t=parent:CreateTexture(nil,layer)
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y); t:SetSize(w,h)
    return t
end
local function paintCapacity(header,p)
    local tone=header.full and p.secondary or p.accent
    header.chip:SetColorTexture(unpack(p.selected))
    header.rail:SetColorTexture(unpack(p.accent))
    header.rule:SetColorTexture(unpack(p.border))
    header.track:SetColorTexture(unpack(p.button))
    header.fill:SetColorTexture(unpack(tone))
    header.counter:SetTextColor(unpack(tone))
end
function B:StorageUsage(frame,view)
    local p=frame.storageHeader
    local used=math.max(0,view.capacity-view.free)
    p.full=view.free==0 and view.capacity>0
    p.counter:SetText(used.." / "..view.capacity)
    p.fill:SetWidth(math.max(1,p.track:GetWidth()*used/math.max(1,view.capacity)))
    p.fill:SetShown(used>0)
    paintCapacity(p,palette)
end
function B:CreateStorageHeader(frame,title,bank)
    local p=CreateFrame("Frame",nil,frame,"BackdropTemplate")
    frame.storageHeader=p
    p:SetPoint("TOPLEFT",1,-1); p:SetPoint("TOPRIGHT",-1,-1); p:SetHeight(58)
    self:StorageSkin(p,"header")
    p.chip=shape(p,"BORDER",13,10,38,38); p.chip:ClearAllPoints(); p.chip:SetPoint("LEFT",13,0)
    p.logo=FS.Eclipse:Icon(p,bank and "Layers" or "Bag",23); p.logo:SetPoint("CENTER",p.chip)
    p.rail=shape(p,"ARTWORK",1,1,3,36); p.rail:ClearAllPoints(); p.rail:SetPoint("LEFT",1,0)
    p.title=title; title:SetParent(p)
    self:StorageText(title); title:SetTextColor(.94,.94,1,1)
    title.fsFace=FS.boldFont; FS:ApplyFont(title,20,"")
    p.close=FS.Eclipse:Close(p,function()
        if frame==B.window and InCombatLockdown() then return end
        if frame.fsEmbeddedInConfig then FS:ClearEmbedded(true) else frame:Hide() end
    end)
    p.rule=shape(p,"ARTWORK",0,0,1,32); p.rule:ClearAllPoints(); p.rule:SetPoint("RIGHT",p.close,"LEFT",-12,0)
    p.track=p:CreateTexture(nil,"BORDER"); p.track:SetPoint("RIGHT",p.rule,"LEFT",-16,-10); p.track:SetSize(128,5)
    p.fill=p:CreateTexture(nil,"ARTWORK"); p.fill:SetPoint("LEFT",p.track); p.fill:SetHeight(5)
    p.counter=chip(p,"",128,18,12); p.counter:SetPoint("BOTTOM",p.track,"TOP",0,3)
    paintCapacity(p,palette)
    return p
end
function B:LayoutStorageHeader(frame,width,title,bank)
    local p=frame.storageHeader
    p.title:SetText(title)
    local titleHeight=FS.HUD:TextHeight(p.title,width-286,2)
    local h=math.max(58,titleHeight+20)
    p:SetHeight(h)
    position(p.close,width-46,(h-32)/2)
    position(p.title,64,(h-titleHeight)/2)
    return h+12
end

function B:LayoutStorageToolbar(frame,width,top,controls)
    local H=FS.HUD
    local _,fontSize=frame.search:GetFont()
    fontSize=fontSize or 14
    local available=width-28
    local gutter=6
    local used,height=0,math.max(28,fontSize+11)
    for _,entry in ipairs(controls) do
        local control=entry[1]
        local caption=control.caption or control.fsLabel
        local _,textSize=caption:GetFont()
        local captionWidth=caption.GetUnboundedStringWidth and caption:GetUnboundedStringWidth()
            or #control:GetText()*(textSize or fontSize)*.65
        local arrow=control.fsStorageArrowDirection and 19 or 0
        local padding=control.fsEclipseSwitch and 69 or 14+arrow
        local maxWidth=math.min(available,math.max(entry[2],math.floor(available*.5)))
        local w=math.min(maxWidth,math.max(entry[2],math.ceil(captionWidth)+padding))
        control:SetWidth(w)
        if control.fsEclipseSwitch then FS.Eclipse:ButtonWidth(control)
        else caption:ClearAllPoints(); caption:SetPoint("CENTER",control,"CENTER",-arrow/2,0) end
        height=math.max(height,H:TextHeight(caption,w-padding,2)+10)
        used=used+w+gutter
    end
    local stacked=available-used<math.max(145,fontSize*6)
    local searchWidth=stacked and available or available-used
    position(frame.search,14,top); frame.search:SetSize(searchWidth,height)
    local hint=frame.search.placeholder or frame.searchHint
    if hint then hint:SetWidth(searchWidth-(frame.search.clear and 64 or frame.search.placeholder and 44 or 19)) end
    local x=stacked and 14 or 14+searchWidth+gutter
    local y=stacked and top+height+gutter or top
    for _,entry in ipairs(controls) do
        local control=entry[1]
        local w=control:GetWidth()
        if stacked and x+w>width-14+.01 then x=14; y=y+height+gutter end
        position(control,x,y); control:SetHeight(height); x=x+w+gutter
    end
    return y+height+10
end

function B:CreateStorageColumns(frame, nameSort, quantitySort)
    local H=FS.HUD
    local names=H:Button(frame,FS.L.M_BAGS_ITEM,0,0,100,nameSort)
    local qty=H:Button(frame,FS.L.M_BAGS_QTY,0,0,50,quantitySort)
    self:StorageSkin(names,"button"); self:StorageSkin(qty,"button")
    frame.storageColumns={names,H:Label(frame,FS.L.M_BAGS_CATEGORY,0,0,100),H:Label(frame,FS.L.M_BAGS_LOCATION,0,0,100),qty}
    self:StorageText(frame.storageColumns[2]); self:StorageText(frame.storageColumns[3])
end

function B:LayoutStorageColumns(frame,list,x,y,width,size,quantity)
    local columns=frame.storageColumns
    local height=0
    for _,column in ipairs(columns) do column:SetShown(list) end
    if not list then return y end
    local H=FS.HUD
    self:StorageArrow(columns[1],not quantity and "up" or nil,"RIGHT")
    self:StorageArrow(columns[4],quantity and "down" or nil,"RIGHT")
    for i,column in ipairs(columns) do
        local start=({0,.50,.73})[i]
        if i==1 or i==4 then
            local _,fontSize=column.fsLabel:GetFont()
            local base=i==1 and 100 or 66
            local w=math.max(base,(fontSize or 14)*2.8+24)
            column:SetWidth(math.min(w,width*.24))
            local arrow=column.fsStorageArrowDirection and 17 or 0
            local caption=column.fsLabel
            caption:ClearAllPoints(); caption:SetPoint("CENTER",column,"CENTER",-arrow/2,0)
            column:SetHeight(math.max(25,H:TextHeight(caption,column:GetWidth()-10-arrow,1)+10))
            height=math.max(height,column:GetHeight())
        else
            height=math.max(height,H:TextHeight(column,i==2 and width*.23-8 or width*.27-72,1)+5)
        end
        position(column,x+(start and start*width or width-column:GetWidth()),y+((i==2 or i==3) and 5 or 0))
    end
    return y+math.max(height,size)+5
end

function B:StorageSkin(frame, role, previewIndex)
    frame.fsThemeTransparent = true
    local themes = FS.Themes
    local registered = themes.frames[frame]
    if registered then
        if registered.texture then registered.texture:Hide() end
        themes.frames[frame] = nil
    end
    frame:SetBackdrop({ bgFile = FS.HUD.texture, edgeFile = FS.HUD.texture, edgeSize = 1 })
    palette = palette or colors()
    if previewIndex~=nil then
        paint(frame, role, colors(previewIndex))
    else
        skins[frame] = role
        paint(frame, role)
    end
end

function B:StorageHighlight(frame, selected, hover)
    if frame.fsStorageSelected==selected and frame.fsStorageHover==hover then return end
    frame.fsStorageSelected, frame.fsStorageHover = selected, hover
    if frame.fsEclipseButton then FS.Eclipse:Selected(frame,selected) end
    if skins[frame] then paint(frame, skins[frame]) end
end

-- Keep every item action on the original secure button. Only add artwork when
-- its first row is bound, and reuse it between item, empty and ledger views.
local function slotStyle(cell,row,p)
    local tone=cell.fsQuality or p.border
    if row.empty then tone=p.border end
    cell.fsSlotEdge:SetColorTexture(unpack(tone))
    if cell.fsSlotPlus then cell.fsSlotPlus:SetVertexColor(unpack(p.border)) end
    if cell.fsState then FS.Eclipse:TintIcon(cell.fsState,cell.fsKeep and p.accent or p.secondary) end
    if cell.storageText and cell.fsStorageList then
        cell.storageText[1]:SetTextColor(unpack(cell.fsQuality or paper))
        cell.storageText[2]:SetTextColor(unpack(p.accent))
        cell.storageText[3]:SetTextColor(.73,.73,.81,1)
    end
end
local qualities={}
function B:StorageTile(cell,row,keep)
    if not cell.fsSlotEdge then
        local edge=cell:CreateTexture(nil,"OVERLAY")
        edge:SetPoint("TOPLEFT",cell.icon,"BOTTOMLEFT",0,0); edge:SetPoint("TOPRIGHT",cell.icon,"BOTTOMRIGHT",0,0)
        edge:SetHeight(2); cell.fsSlotEdge=edge
        cell.count.fsFace=FS.boldFont; FS:ApplyFont(cell.count,11,"OUTLINE")
        if cell.newLoot then
            cell.newLoot:ClearAllPoints(); cell.newLoot:SetPoint("CENTER",cell.icon)
            cell.newLoot:SetJustifyH("CENTER"); cell.newLoot.fsFace=FS.boldFont; FS:ApplyFont(cell.newLoot,10,"OUTLINE")
        end
    end
    local q=row.quality
    if FS.Tools:Number(q) and q>=2 then
        if not qualities[q] then
            local r,g,b=FS.Tools:Call(GetItemQualityColor or (C_Item and C_Item.GetItemQualityColor),q)
            if FS.Tools:Number(r) and FS.Tools:Number(g) and FS.Tools:Number(b) then qualities[q]={r,g,b} end
        end
        cell.fsQuality=qualities[q]
    else cell.fsQuality=nil end
    cell.fsSlotEdge:SetShown(not row.empty)
    if row.empty and not cell.fsSlotPlus then
        cell.fsSlotPlus=cell:CreateTexture(nil,"ARTWORK"); cell.fsSlotPlus:SetTexture(icons.."Plus.png")
        cell.fsSlotPlus:SetSize(12,12); cell.fsSlotPlus:SetPoint("CENTER",cell.icon)
    end
    if cell.fsSlotPlus then cell.fsSlotPlus:SetShown(not not row.empty) end
    local show=not row.empty and not row.stock and (keep or (row.sellCount or 0)>0)
    if show then
        if not cell.fsState then
            cell.fsStateBG=cell:CreateTexture(nil,"OVERLAY",nil,1); cell.fsStateBG:SetColorTexture(.025,.025,.05,.95)
            cell.fsStateBG:SetSize(14,14); cell.fsStateBG:SetPoint("TOPLEFT",cell.icon)
            cell.fsState=cell:CreateTexture(nil,"OVERLAY",nil,2); cell.fsState:SetSize(12,12); cell.fsState:SetPoint("CENTER",cell.fsStateBG)
        end
        cell.fsKeep=not not keep
        cell.fsState:SetTexture(icons..(keep and "Shield" or "Coin")..".png")
    end
    if cell.fsState then cell.fsState:SetShown(not not show); cell.fsStateBG:SetShown(not not show) end
    if cell.marker then cell.marker:SetShown(not not row.stock) end
    slotStyle(cell,row,palette)
    paint(cell,"slot")
end

function B:RefreshStorageTheme()
    palette = colors()
    for frame, role in pairs(skins) do
        paint(frame, role)
        if frame.fsStorageFavorite then FS.Eclipse:TintIcon(frame.fsStorageFavorite,palette.secondary) end
        if frame.fsSlotEdge and frame.row then slotStyle(frame,frame.row,palette) end
        if frame.storageHeader then paintCapacity(frame.storageHeader,palette) end
    end
end

function B:StorageCellGeometry(cell, row, list, width, size, bank)
    if cell.fsStorageList~=list or cell.fsStorageSize~=size or (list and cell.fsStorageWidth~=width) then
        cell.fsStorageList,cell.fsStorageSize,cell.fsStorageWidth=list,size,width
        cell:SetSize(list and width or size,size)
        cell.icon:ClearAllPoints()
        cell.icon:SetPoint("LEFT",list and 6 or 3,0)
        local iconSize=list and math.min(30,size-6) or size-6
        cell.icon:SetSize(iconSize,iconSize)
        cell.count:ClearAllPoints(); cell.count:SetPoint(list and "RIGHT" or "BOTTOMRIGHT",-5,list and 0 or 4)
        local countWidth=list and math.max(34,size*1.65) or 28
        cell.count:SetWidth(countWidth); cell.count:SetJustifyH("RIGHT")
        if list and not cell.storageText then
            cell.storageText={}
            for i=1,3 do
                cell.storageText[i]=FS.HUD:Label(cell,"",0,0,100)
                self:StorageText(cell.storageText[i])
            end
        end
        if cell.storageText then
            local starts={ iconSize+16, width*.50, width*.73 }
            local ends={ width*.50-8, width*.73-8, width-countWidth-8 }
            for i,text in ipairs(cell.storageText) do
                text:ClearAllPoints(); text:SetPoint("LEFT",cell,"LEFT",starts[i],0)
                text:SetWidth(math.max(20,ends[i]-starts[i]))
                if text.SetMaxLines then text:SetMaxLines(1) end
                text:SetShown(list)
            end
        end
        if skins[cell] then paint(cell,skins[cell]) end
    end
    if list then
        local kind=not row.empty and not row.stock and (row.category or self:Category(row))
        cell.storageText[1]:SetText(row.name or FS.L.M_BAGS_EMPTY_SPACE)
        cell.storageText[2]:SetText(kind and (self.categoryNames[kind] or kind) or "")
        cell.storageText[3]:SetText(row.bag and self:StorageBagName(row.bag,bank) or "")
    end
end

-- All views use the original slot records. Only their grouping and geometry
-- change, so item use, dragging and vendor rules still act on the same slot.
function B:StoragePages(rows, spec)
    local pages, page, offsets = {}, nil, nil
    local lanes = spec.lanes or 1
    local laneWidth = math.floor((spec.width - (lanes - 1) * 12) / lanes)
    local function newPage()
        page = { cells = {}, headers = {}, sections = {} }
        pages[#pages + 1], offsets = page, {}
        for i=1,lanes do offsets[i]=0 end
    end
    newPage()
    local function fitLane(height,wide)
        local lane=1
        if wide then
            for i=2,lanes do offsets[1]=math.max(offsets[1],offsets[i]) end
        else
            for i=2,lanes do if offsets[i]<offsets[lane] then lane=i end end
        end
        if offsets[lane]+height>spec.height or #page.cells>=spec.maxCells then newPage(); lane=1 end
        return lane
    end
    local groups, order = {}, {}
    for name in pairs(spec.seed or {}) do groups[name]={}; order[#order+1]=name end
    for _, row in ipairs(rows) do
        local name = spec.group and spec.group(row) or false
        if not groups[name] then groups[name] = {}; order[#order + 1] = name end
        local group = groups[name]
        group[#group + 1] = row
    end
    if spec.groupOrder then table.sort(order, spec.groupOrder) end
    for _, name in ipairs(order) do
        local group = groups[name]
        local wide = spec.wideGroup==name and lanes>1
        local groupWidth=wide and spec.width or laneWidth
        local pad=spec.cards and 8 or 0
        local columns = spec.list and 1 or math.max(1,math.floor((groupWidth-2*pad+5)/(spec.size+5)))
        local collapsed = spec.collapsed and spec.collapsed[name]
        local headerHeight = name and spec.headerHeight or 0
        local rowHeight = (collapsed or #group==0) and 0 or spec.size
        local lane = fitLane(headerHeight + rowHeight+pad*2,wide)
        local origin=offsets[lane]
        local y = origin+pad
        local x = (lane-1)*(laneWidth+12)
        local function header()
            if not name then return end
            local label = spec.groupLabel and spec.groupLabel(name) or name
            local usage=spec.groupCount and spec.groupCount(name)
            local count=usage and usage.used.." / "..usage.capacity or tostring(#group)
            page.headers[#page.headers + 1] = {
                category = name, x = x+pad, y = y, width = groupWidth-2*pad,
                text = label.."  ·  "..count, label=label, count=count, collapsed=collapsed,
            }
            y = y + headerHeight
        end
        local function section(bottom)
            if spec.cards then page.sections[#page.sections+1]={x=x,y=origin,width=groupWidth,height=bottom+pad-origin} end
        end
        header()
        if not collapsed then
            local column = 0
            for _, row in ipairs(group) do
                if column == columns then y = y + spec.size + 5; column = 0 end
                if y + spec.size+pad > spec.height or #page.cells >= spec.maxCells then
                    section(y)
                    offsets[lane]=spec.height
                    lane=fitLane(headerHeight+spec.size+pad*2,wide)
                    origin=offsets[lane]
                    y,x,column=origin+pad,(lane-1)*(laneWidth+12),0
                    header()
                end
                page.cells[#page.cells + 1] = { row = row, x = x + pad + column * (spec.size + 5), y = y }
                column = column + 1
            end
            y = y + (column > 0 and spec.size or 0)
        end
        section(y)
        offsets[lane]=y+pad+10
        if wide then for i=2,lanes do offsets[i]=offsets[lane] end end
    end
    return pages
end

function B:DrawStorageSections(frame, layout, x, top)
    local cards=frame.storageSections or {}
    frame.storageSections=cards
    for i,entry in ipairs(layout.sections) do
        local card=cards[i]
        if not card then
            card=CreateFrame("Frame",nil,frame,"BackdropTemplate")
            card:SetFrameLevel(frame:GetFrameLevel())
            card:EnableMouse(false); self:StorageSkin(card,"section")
            cards[i]=card
        end
        position(card,x+entry.x,top+entry.y)
        card:SetSize(entry.width,entry.height); card:Show()
    end
    for i=#layout.sections+1,#cards do cards[i]:Hide() end
end

-- Installer preview is passive and uses the selected palette without touching
-- the live secure buttons, inventory or the bank session.
local function demoIcon(parent,name,x,y,size)
    local icon=shape(parent,"ARTWORK",x,y,size,size)
    icon:SetTexture(icons..name..".png")
    return icon
end
local function demoText(parent,value,x,y,w)
    local t=chip(parent,value,w,16,11); t:SetJustifyH("LEFT"); position(t,x,y)
    return t
end
-- Keep the three Ledger examples in label order. Vault and Quartermaster
-- group these same client textures without inspecting the player's bags.
local demoItems={
    {929,"INV_Potion_51"}, {2592,"INV_Fabric_Wool_01"}, {8350,"INV_Jewelry_Ring_03"},
    {19019,"INV_Sword_39"}, {18713,"INV_Weapon_Bow_01"}, {1168,"INV_Shield_01"},
    {12640,"INV_Helmet_36"}, {11787,"INV_Boots_Plate_01"}, {2589,"INV_Fabric_Linen_01"},
    {2447,"INV_Misc_Flower_02"}, {2770,"INV_Ore_Copper_01"}, {2318,"INV_Misc_LeatherScrap_03"},
    {2840,"INV_Ingot_02"}, {4238,"INV_Misc_Bag_01"}, {4240,"INV_Misc_Bag_10"},
    {4245,"INV_Misc_Bag_07"}, {10050,"INV_Misc_Bag_10_Black"},
}
local demoOrder={
    Vault={3,4,5,6,7,8,2,9,10,11,12,13},
    Quartermaster={14,15,16,17,3,4,5,6,1,2,9,10},
}
function B:CreateStoragePreview(parent)
    local frame=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    frame:SetSize(712,176); frame:EnableMouse(false)
    frame.band=shape(frame,"BORDER",1,1,710,34)
    frame.logo=demoIcon(frame,"Bag",13,9,18)
    frame.title=demoText(frame,FS.L.M_BAGS_INVENTORY,39,10,170)
    frame.search=shape(frame,"ARTWORK",211,7,253,22)
    frame.glass=demoIcon(frame,"Search",219,11,14)
    frame.hint=demoText(frame,FS.L.M_BAGS_SEARCH_ITEMS,240,10,218)
    frame.usage=demoText(frame,"12 / 16",511,10,54)
    frame.track=shape(frame,"ARTWORK",570,16,124,5)
    frame.fill=shape(frame,"OVERLAY",570,16,93,5)
    frame.labels,frame.slots,frame.sections={},{},{}
    for i=1,4 do
        frame.labels[i]=demoText(frame,"",0,0,170)
        frame.sections[i]=shape(frame,"BORDER",0,0,204,106)
    end
    frame.vaultRows={}
    for i,name in ipairs({FS.L.M_BAGS_ALL_ITEMS,"Equipment","Crafting"}) do
        frame.vaultRows[i]=demoText(frame,name,27,73+(i-1)*25,128)
    end
    frame.vaultPick=shape(frame,"ARTWORK",20,69,137,23)
    frame.demoTextures={}
    for i,item in ipairs(demoItems) do
        local art=FS.Tools:Call(C_Item and C_Item.GetItemIconByID,item[1])
        frame.demoTextures[i]=FS.Tools:Number(art) and art>0 and art~=134400 and art or "Interface\\Icons\\"..item[2]
    end
    for i=1,12 do
        local slot=CreateFrame("Frame",nil,frame,"BackdropTemplate")
        slot:EnableMouse(false)
        slot.icon=shape(slot,"ARTWORK",3,3,22,22)
        slot.icon:SetTexture(frame.demoTextures[i]); slot.icon:SetTexCoord(.07,.93,.07,.93)
        slot.demoItem=i
        slot.edge=shape(slot,"OVERLAY",3,25,22,2)
        if i<=3 then
            local label=FS.Tools:Text(FS.Tools:Call(C_Item and C_Item.GetItemNameByID,demoItems[i][1]))
            if label=="" then label=({FS.L.M_BAGS_HEALING_POTION,FS.L.M_BAGS_WOOL_CLOTH,"The 1 Ring"})[i] end
            slot.example=demoText(slot,label,36,6,190)
            slot.qty=demoText(slot,({"4","7","1"})[i],414,6,42)
            slot.category=demoText(slot,({"Consumables","Crafting","Equipment"})[i],255,6,148)
            slot.location=demoText(slot,i==2 and FS.L.M_BAGS_LINEN_BAG or "Backpack",528,6,144)
        end
        frame.slots[i]=slot
    end
    frame:Hide()
    return frame
end
local demoGroups={
    Vault={{"Categories",12,41,154,124},{"Equipment",178,41,252,124},{"Crafting",442,41,258,124}},
    ["Field Kit"]={{FS.L.M_BAGS_ALL_ITEMS,12,41,688,124}},
    Quartermaster={{"Bags",12,41,212,124},{"Equipment",236,41,212,124},{FS.L.M_BAGS_SELECTED_STACK,460,41,240,124}},
    Ledger={{"Item",12,39},{"Category",267,39},{"Quantity",426,39},{"Location",540,39}},
    Satchels={{"Backpack",12,41,212,124},{FS.L.M_BAGS_LINEN_BAG,236,41,212,124},{FS.L.M_BAGS_LEATHER_BAG,460,41,240,124}},
}
function B:PreviewStorage(frame,name,theme)
    local p=FS.Themes:Palette(theme)
    self:StorageSkin(frame,"panel",p)
    frame.band:SetColorTexture(unpack(p.headerTop)); FS.Eclipse:TintIcon(frame.logo,p.accent)
    frame.title:SetTextColor(unpack(paper)); frame.usage:SetTextColor(unpack(p.accent))
    frame.search:SetColorTexture(unpack(p.slot)); FS.Eclipse:TintIcon(frame.glass,p.accent)
    frame.hint:SetTextColor(.69,.68,.77)
    frame.track:SetColorTexture(unpack(p.button)); frame.fill:SetColorTexture(unpack(p.accent))
    local vault=name=="Vault"
    frame.vaultPick:SetShown(vault); frame.vaultPick:SetColorTexture(unpack(p.selected))
    for i,label in ipairs(frame.vaultRows) do
        label:SetShown(vault); label:SetTextColor(unpack(i==1 and p.accent or paper))
    end
    local groups=demoGroups[name] or demoGroups.Satchels
    local list=name=="Ledger"
    local order=demoOrder[name]
    for i,label in ipairs(frame.labels) do
        local group=groups[i]
        local section=frame.sections[i]
        label:SetShown(group~=nil); section:SetShown(not list and group~=nil)
        if group then
            position(label,group[2]+10,group[3]+6); label:SetText(group[1]); label:SetTextColor(unpack(p.accent))
            if not list then
                position(section,group[2],group[3]); section:SetSize(group[4],group[5]); section:SetColorTexture(unpack(p.card))
            end
        end
    end
    for i,slot in ipairs(frame.slots) do
        local item=order and order[i] or i
        if slot.demoItem~=item then slot.icon:SetTexture(frame.demoTextures[item]); slot.demoItem=item end
        local x,y=22,65+(i-1)*34
        if not list then
            local perGroup=name=="Vault" and 6 or name=="Field Kit" and 12 or 4
            local group=groups[math.floor((i-1)/perGroup)+(name=="Vault" and 2 or 1)]
            x=group[2]+10+(i-1)%perGroup*35
            y=group[3]+32
        end
        slot:SetShown(not list or i<=3); position(slot,x,y)
        slot:SetSize(list and 668 or 28,28)
        if slot.example then
            slot.example:SetShown(list); slot.category:SetShown(list)
            slot.qty:SetShown(list); slot.location:SetShown(list)
            slot.category:SetTextColor(unpack(p.accent)); slot.qty:SetTextColor(unpack(p.secondary))
        end
        self:StorageSkin(slot,list and "button" or "slot",p)
        slot.edge:SetColorTexture(unpack(i%3==0 and p.secondary or p.border))
    end
end
