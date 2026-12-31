local _,FS=...
local C,H=FS.modules.Character,FS.HUD
local function label(parent,text,x,y,width) return H:Label(parent,text,x,y,width) end
local function panel(parent,x,y,w,h)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate"); f.fsCharacterSkin=true; FS.modules.Bags:StorageSkin(f,"section"); f:SetSize(w,h); f:SetPoint("TOPLEFT",x,y); return f
end
local function queueNativeMouse(self,frame)
    self.pendingNativeMouse=self.pendingNativeMouse or setmetatable({},{__mode="k"})
    self.pendingNativeMouse[frame]=true
    if self.nativeMouseEvents then
        FS:SetClientEventEnabled(self.nativeMouseEvents,"PLAYER_REGEN_ENABLED",true)
        return
    end
    self.nativeMouseEvents=CreateFrame("Frame")
    FS:SetClientEventEnabled(self.nativeMouseEvents,"PLAYER_REGEN_ENABLED",true)
    self.nativeMouseEvents:SetScript("OnEvent",function()
        if InCombatLockdown() then return end
        FS:SetClientEventEnabled(self.nativeMouseEvents,"PLAYER_REGEN_ENABLED",false)
        if not self.pendingNativeMouse then return end
        local pending=self.pendingNativeMouse; self.pendingNativeMouse=nil
        for f in pairs(pending) do
            local st=self.nativeMouse and self.nativeMouse[f]
            if st and not (f.IsForbidden and f:IsForbidden()) then
                st.setting=true
                if st.hidden then f:EnableMouse(false) else f:EnableMouse(st.enabled) end
                st.setting=false
            end
        end
    end)
end
function C:NativeMouse(frame,hidden)
    if not frame or frame.fsCharacterSkin or (frame.IsForbidden and frame:IsForbidden()) then return end
    local state=self.nativeMouse and self.nativeMouse[frame]
    if frame.EnableMouse and frame.IsMouseEnabled and (hidden or state and state.hidden) then
        self.nativeMouse=self.nativeMouse or setmetatable({},{__mode="k"})
        if not state then
            state={}; self.nativeMouse[frame]=state
            hooksecurefunc(frame,"EnableMouse",function(f)
                if state.hidden and not state.setting then
                    -- Remember the client's latest intent while the control is hidden.
                    state.enabled=f:IsMouseEnabled()
                    if not state.enabled then return end
                    if InCombatLockdown() then queueNativeMouse(self,f); return end
                    state.setting=true; f:EnableMouse(false); state.setting=false
                end
            end)
        end
        -- Native controls are reused. Capture once per suppression, not once per login.
        if not state.hidden and not (self.pendingNativeMouse and self.pendingNativeMouse[frame]) then
            state.enabled=frame:IsMouseEnabled()
        end
        state.hidden=hidden
        if InCombatLockdown() then
            queueNativeMouse(self,frame)
        else
            if self.pendingNativeMouse then self.pendingNativeMouse[frame]=nil end
            state.setting=true
            if hidden then frame:EnableMouse(false) else frame:EnableMouse(state.enabled) end
            state.setting=false
        end
    end
    if frame.GetChildren then for _,child in ipairs({frame:GetChildren()}) do self:NativeMouse(child,hidden) end end
end
local E,T=FS.Eclipse,FS.Tools
local assets="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\"
local paper,muted,warning={.943,.94,.997},{.71,.71,.805},{1,.41,.38}
local function part(parent,layer,x,y,w,h)
    local r=parent:CreateTexture(nil,layer,nil,3)
    r.fsCharacterSkin=true; r.ignoreInLayout=true
    r:SetPoint("TOPLEFT",x,-y); r:SetSize(w,h)
    return r
end
local function band(f,layer)
    local t=f:CreateTexture(nil,layer,nil,4)
    t:SetPoint("BOTTOMLEFT",1,1); t:SetPoint("BOTTOMRIGHT",-1,1); t:SetHeight(2)
    return t
end
local function readout(f,caption,x,id)
    local box=panel(f,0,0,102,50); box:ClearAllPoints(); box:SetPoint("TOPRIGHT",x,-15)
    box.icon=E:Icon(box,id,16); box.icon:SetPoint("TOPLEFT",9,-8)
    box.heading=label(box,caption,30,-9,70)
    box.heading.fsFixedFont=true; box.heading:SetFont(FS.boldFont,11,"")
    box.value=label(box,"",10,-24,84); box.value.fsFixedFont=true; box.value:SetFont(FS.boldFont,16,"")
    box.value:SetJustifyH("CENTER"); box:EnableMouse(false); box:Hide()
    return box
end
local function decorate(f)
    -- Same panoramic art, typography and fine accent rules as Overview.
    f.scene=part(f,"BACKGROUND",1,1,1,78)
    f.scene:SetPoint("TOPRIGHT",-1,-1); f.scene:SetTexture(assets.."Header.png")
    f.scene:SetTexCoord(.01,.99,.141,.337); f.scene:SetAlpha(.56)
    f.rule=part(f,"ARTWORK",1,79,1,1); f.rule:SetPoint("TOPRIGHT",-1,-79)
    f.seal=part(f,"ARTWORK",15,13,54,54); f.seal:SetTexture(H.eclipseArt.."Seal.png")
    f.rail=part(f,"ARTWORK",1,1,3,78)
    f.title=label(f,"",82,-10,270); f.title.fsFace=FS.displayFont; f.title.fsFontLimit=27; FS:ApplyFont(f.title,23,"")
    f.level=label(f,"",82,-44,270); f.level.fsFace=FS.boldFont; f.level.fsFontLimit=20; FS:ApplyFont(f.level,13,"")
    f.durability=readout(f,"Durability",-188,"Shield")
    f.rank=readout(f,"Item level",-298,"Layers")
end
local function paintSlot(b,p)
    local edge=b.quality or (b.occupied and p.accent or p.border)
    b.tile:SetVertexColor(unpack(edge)); b.background:SetColorTexture(unpack(p.slot))
    b.glow:SetColorTexture(p.accent[1],p.accent[2],p.accent[3],.24)
    b.wear:SetColorTexture(unpack(b.low and warning or p.secondary))
    b.wearBase:SetColorTexture(unpack(p.surface))
end
local function addSocket(b)
    -- Keep all decoration on passive textures, including the hover highlight.
    b.background=part(b,"BACKGROUND",0,0,42,42)
    b.tile=part(b,"OVERLAY",0,0,42,42); b.tile:SetTexture(H.eclipseArt.."Tile-Minimal.png")
    b.glow=part(b,"HIGHLIGHT",1,1,40,40)
    b.wearBase=part(b,"OVERLAY",3,36,36,4); b.wearBase:Hide()
    b.wear=part(b,"OVERLAY",4,37,34,2); b.wear:SetDrawLayer("OVERLAY",5); b.wear:Hide()
end
local function mark(b,selected)
    FS.Eclipse:Selected(b,selected)
    b.indicator:SetShown(not not selected)
    b.fsLabel:SetTextColor(unpack(selected and FS.Themes:Palette().accent or paper))
end
function C:RefreshCharacterTheme(p)
    local f=self.root
    if not f or not FS:IsModuleEnabled(self.name) then return end
    p=p or FS.Themes:Palette()
    f.rail:SetColorTexture(unpack(p.accent))
    f.rule:SetColorTexture(unpack(p.border)); f.title:SetTextColor(unpack(paper)); f.level:SetTextColor(unpack(p.secondary))
    f.durability.heading:SetTextColor(unpack(muted)); f.rank.heading:SetTextColor(unpack(muted))
    f.durability.value:SetTextColor(unpack(f.durability.low and warning or p.accent)); f.rank.value:SetTextColor(unpack(p.secondary))
    self.character.orbit:SetVertexColor(unpack(p.accent)); self.character.base:SetColorTexture(unpack(p.sidebar))
    self.character.divider:SetColorTexture(unpack(p.border))
    self.viewLabel:SetTextColor(unpack(p.secondary))
    self.sideHeading:SetTextColor(unpack(p.secondary)); self.pageLabel:SetTextColor(unpack(muted))
    for _,buttons in ipairs({self.tabs,self.sideTabs}) do
        for _,b in ipairs(buttons) do
            b.indicator:SetColorTexture(unpack(p.accent)); mark(b,b.fsEclipseSelected)
        end
    end
    for _,b in ipairs(self.rows) do
        b.number:SetTextColor(unpack(p.accent)); b.dot:SetVertexColor(unpack(p.accent))
        b.fsLabel:SetTextColor(unpack(b.fsEclipseSelected and p.accent or paper))
    end
    for _,b in pairs(self.slots) do paintSlot(b,p) end
    self:PaintRecords(p)
    if self.petXP then self.petXP:SetStatusBarColor(unpack(p.accent)) end
end
function C:RefreshReadouts()
    local p=FS.Themes:Palette()
    local gear=FS.modules.Gear
    local snapshot=FS:IsModuleEnabled("Gear") and gear.data or gear:Snapshot()
    local rank,dur=self.root.rank,self.root.durability
    if snapshot.averageItemLevel then rank.value:SetText(string.format("%.1f",snapshot.averageItemLevel)) end
    rank:SetShown(snapshot.averageItemLevel~=nil)
    local limit=FS.db.gear.warningPercent or 25
    dur.low=snapshot.lowest and snapshot.lowest<=limit
    if snapshot.percent then
        dur.value:SetText(math.floor(snapshot.percent).."%")
        dur.value:SetTextColor(unpack(dur.low and warning or p.accent))
    end
    dur:SetShown(snapshot.percent~=nil)
    return snapshot
end
function C:RefreshSockets()
    local snapshot=self:RefreshReadouts()
    local limit=FS.db.gear.warningPercent or 25
    local p=FS.Themes:Palette()
    for slot,b in pairs(self.slots) do
        local row=snapshot.items[slot]
        local icon=T:Call(GetInventoryItemTexture,"player",slot)
        local full=H:Safe(icon) and icon~=nil
        if full~=b.occupied or (full and icon~=b.texture) then
            b.texture=full and icon or nil; b.occupied=full
            if full then b.icon:SetTexture(icon); b.icon:SetTexCoord(.075,.925,.075,.925)
            else b.icon:SetTexture(self:EmptySlotIcon(slot)); b.icon:SetTexCoord(0,1,0,1) end
            b.icon:SetDesaturated(not full); b.icon:SetAlpha(full and 1 or .35)
        end
        local quality=full and T:Call(_G.GetInventoryItemQuality,"player",slot)
        if full and not T:Number(quality) and row and row.link then
            quality=select(3,T:Call(C_Item and C_Item.GetItemInfo,row.link))
        end
        if not T:Number(quality) then quality=nil end
        if b.rarity~=quality then
            b.rarity=quality; b.quality=nil
            if quality and quality>1 then
                local r,g,bv=T:Call(GetItemQualityColor,quality)
                if T:Number(r) and T:Number(g) and T:Number(bv) then b.quality={r,g,bv} end
            end
        end
        local pct=full and row and row.percent
        local damaged=pct and pct<100 or false
        b.low=damaged and pct<=limit
        b.wearBase:SetShown(damaged); b.wear:SetShown(damaged)
        if damaged then b.wear:SetWidth(math.max(1,math.floor(34*pct/100+.5))) end
        paintSlot(b,p)
        local count=T:Call(GetInventoryItemCount,"player",slot)
        b.count:SetText(T:Number(count) and count>1 and tostring(count) or "")
        b.level:SetText(row and T:Number(row.itemLevel) and tostring(math.floor(row.itemLevel)) or "")
    end
end
function C:RefreshCooldowns()
    for slot,b in pairs(self.slots) do
        if b.occupied then
            local start,duration=T:Call(GetInventoryItemCooldown,"player",slot)
            if T:Number(start) and T:Number(duration) and duration>0 then
                if b.start~=start or b.duration~=duration then
                    b.start,b.duration=start,duration
                    b.cooldown:SetCooldown(start,duration); b.cooldown:Show()
                end
            elseif b.duration then b.duration=nil; b.cooldown:Hide() end
        elseif b.duration then b.duration=nil; b.cooldown:Hide() end
    end
end
function C:IconButton(parent,text,icon,x,y,width,callback)
    local b=H:Button(parent,text,x,y,width,callback); b:SetHeight(48)
    b.indicator=band(b,"ARTWORK"); b.indicator:Hide()
    b.image=b:CreateTexture(nil,"ARTWORK"); b.image:SetSize(20,20); FS:SetMenuIcon(b.image,icon)
    local caption=b.fsLabel
    caption.fsFace=FS.boldFont; caption.fsFontLimit=24; FS:ApplyFont(caption,12,"")
    caption:ClearAllPoints()
    if parent==self.footer then
        b.image:SetPoint("LEFT",9,0)
        caption:SetPoint("LEFT",b,"LEFT",34,0); caption:SetJustifyH("LEFT")
    else
        b.image:SetPoint("TOP",0,-4)
        caption:SetPoint("BOTTOM",0,4); caption:SetJustifyH("CENTER")
    end
    return b
end
function C:MarkCharacterTab(b,selected) mark(b,selected) end
function C:LayoutText()
    if not self.root or InCombatLockdown() or not FS:IsModuleEnabled(self.name) then return end
    local _,size=self.sideTabs[1].fsLabel:GetFont(); size=size or 14
    local large=size>14
    local sideWidth=large and math.max(308,size*15+20) or 308
    local width=456+sideWidth+16
    self.side:SetWidth(sideWidth); self.root:SetWidth(width)
    self.titleSearch:SetWidth(sideWidth-24); self.titleSearch:SetShown(self.sideMode==3)
    self.root.close:ClearAllPoints(); self.root.close:SetPoint("TOPRIGHT",-14,-12)
    local function at(frame,x,y) frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",x,-y) end
    local tabCount=self.page==1 and self:HasActivePet() and 4 or 3
    local tabWidth=math.floor((sideWidth-8)/tabCount)-4; local tabsHeight=48
    for i,b in ipairs(self.sideTabs) do
        b:SetShown(i<=tabCount); b:SetWidth(tabWidth); at(b,6+(i-1)*(tabWidth+4),6)
        local h=H:TextHeight(b.fsLabel,tabWidth-4,2); b:SetHeight(math.max(48,28+h)); tabsHeight=math.max(tabsHeight,b:GetHeight())
    end
    self.sideHeading:SetWidth(sideWidth-24); at(self.sideHeading,12,tabsHeight+16)
    local headingHeight=H:TextHeight(self.sideHeading,sideWidth-24,2)
    self.listTop=math.max(94,tabsHeight+16+headingHeight+12)
    local _,rowSize=self.rows[1].fsLabel:GetFont()
    local rowHeight=large and math.max(size,rowSize or 0)+16 or 28
    self.rowsPerPage=math.max(1,math.min(9,math.floor(((large and 340 or 346)-self.listTop)/rowHeight)))
    for i,b in ipairs(self.rows) do b:SetWidth(sideWidth-24); at(b,12,self.listTop+(i-1)*rowHeight); H:TextHeight(b.fsLabel,sideWidth-76,1); H:TextHeight(b.number,sideWidth*.38,1); b:SetHeight(large and rowHeight-3 or 25) end
    local titleHeight=H:TextHeight(self.root.title,width-490,1)
    at(self.root.level,82,math.max(44,14+titleHeight)); H:TextHeight(self.root.level,width-490,1)
    local navWidth=width-32; self.footer:SetWidth(navWidth); self.content:SetWidth(navWidth)
    local tabStride=math.floor((navWidth-8)/6); local navHeight=46
    for i,b in ipairs(self.tabs) do
        b:SetWidth(tabStride-4); at(b,6+(i-1)*tabStride,4)
        local h=H:TextHeight(b.fsLabel,tabStride-44,2)
        navHeight=math.max(navHeight,h+16)
    end
    for _,b in ipairs(self.tabs) do b:SetHeight(navHeight-8) end
    self.footer:SetHeight(navHeight); at(self.footer,16,88)
    local bodyTop=144+navHeight-46
    at(self.character,16,bodyTop); at(self.side,456,bodyTop); at(self.content,16,bodyTop)
    self:LayoutRecords()
    self.root:SetHeight(bodyTop+448)
    if self.root.fsEmbeddedInConfig then FS:FitDockedTool(self.root); return end
    local s=FS.Layout:ScreenPosition("CharacterInfo")
    if self:FitWithBags() then return end
    if s then FS.Layout:Apply("CharacterInfo")
    else self.root:SetScale(self.root:fsFitScale(1)) end
end
local function chevron(parent,x,y,reverse,action,help)
    local b=H:Button(parent,"",x,y,36,action)
    local icon=E:Icon(b,"Chevron",16); icon:SetPoint("CENTER")
    if reverse then icon:SetTexCoord(1,0,0,1) end
    H:SetHelp(b,help)
    return b
end
local function fitScale(f,scale)
    return math.max(.1,math.min(scale,(UIParent:GetWidth()-24)/f:GetWidth(),(UIParent:GetHeight()-24)/f:GetHeight()))
end
function C:CreateNavigation()
    if self.root then return end
    local f=CreateFrame("Frame","ForeverSuiteCharacterWindow",UIParent,"SecureHandlerStateTemplate,BackdropTemplate")
    self.root=f; self.window=f
    f:Hide(); f:SetSize(780,592); f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f.fsFontModule="Character"; f.fsFitScale=fitScale; f.fsCharacterSkin=true
    f:SetFrameStrata("DIALOG"); f:SetMovable(true); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:SetAttribute("_onstate-combat","if newstate == 'combat' then self:Hide() end")
    if RegisterStateDriver then RegisterStateDriver(f,"combat",FS.L.M_BAGS_COMBAT_COMBAT_PEACE) end
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]=f:GetName() end
    FS.modules.Bags:StorageSkin(f,"panel")
    decorate(f)
    f.close=E:Close(f,function() if not InCombatLockdown() then f:Hide() end end)
    self.drag=CreateFrame("Frame",nil,f); self.drag:SetPoint("TOPLEFT",14,-4); self.drag:SetSize(580,70)
    self.drag:EnableMouse(true); self.drag:RegisterForDrag("LeftButton")
    self.drag:SetScript("OnDragStart",function()
        if InCombatLockdown() or self.pair or f.fsEmbeddedInConfig then return end
        f.fsDirectDragging=true; f:StartMoving()
    end)
    self.drag:SetScript("OnDragStop",function()
        if InCombatLockdown() or f.fsEmbeddedInConfig or not f.fsDirectDragging then return end
        f:StopMovingOrSizing(); f.fsDirectDragging=nil; FS.Layout:Save("CharacterInfo",f)
    end)
    f:SetScript("OnHide",function()
        self:WatchPage(nil); self:ClearRecords(); self.modelUnit=nil; self.confirmAction=nil
        if InCombatLockdown() then self.pending=true; return end
        self:ReleaseWindow()
    end)
    self.character=panel(f,16,-144,430,432)
    self.character.base=part(self.character,"BACKGROUND",53,1,324,374)
    self.character.orbit=part(self.character,"BORDER",58,8,314,314)
    self.character.orbit:SetTexture(H.eclipseArt.."Orbit-Accent.png"); self.character.orbit:SetAlpha(.5)
    self.character.divider=part(self.character,"ARTWORK",9,374,412,1)
    self.model=CreateFrame("PlayerModel",nil,self.character); self.model:SetSize(306,328); self.model:SetPoint("TOPLEFT",62,-5); self.model:EnableMouse(false)
    self.slots={}
    local left={1,2,3,15,5,4,19,9}; local right={10,6,7,8,11,12,13,14}
    for col,ids in ipairs({left,right,{16,17,18,0}}) do
        for i,slot in ipairs(ids) do
            local b=CreateFrame("Button",nil,self.character,"SecureActionButtonTemplate"); b.fsCharacterSkin=true; addSocket(b)
            b:SetSize(42,42); b:SetPoint("TOPLEFT",col==3 and (119+(i-1)*50) or (col==1 and 8 or 380),col==3 and -382 or (-8-(i-1)*46))
            b.slot=slot; b:EnableMouse(true); b:RegisterForClicks("AnyUp"); b:RegisterForDrag("LeftButton")
            b:SetAttribute("useOnKeyDown",false); b:SetAttribute("type2","item"); b:SetAttribute("item2",tostring(slot)); b:SetAttribute("target-slot",slot)
            b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetPoint("TOPLEFT",3,-3); b.icon:SetPoint("BOTTOMRIGHT",-3,3)
            b.count=FS.Widgets:Label(b,"ForeverSuiteFontSmall"); b.count:SetPoint("BOTTOMRIGHT",-4,7); b.count.fsFace=FS.boldFont; FS:ApplyFont(b.count,11,"OUTLINE")
            b.level=FS.Widgets:Label(b,"ForeverSuiteFontSmall"); b.level:SetPoint("TOPLEFT",4,-4)
            b.level.fsFixedFont=true; b.level:SetFont(FS.boldFont,11,"OUTLINE")
            b:HookScript("PreClick",function() b.wasTargeting=SpellIsTargeting and SpellIsTargeting() end)
            b.cooldown=CreateFrame("Cooldown",nil,b,"CooldownFrameTemplate"); b.cooldown:SetAllPoints(); b.cooldown:EnableMouse(false); b.cooldown:Hide()
            local function pickup()
                if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_MOVE_EQUIPMENT); return end
                if PickupInventoryItem then PickupInventoryItem(slot) end
            end
            -- Plain right clicks are secure item actions. Modified clicks belong to
            -- the chat link, comparison and socket handlers, never to item use.
            for _,prefix in ipairs({"alt-","ctrl-","shift-","alt-ctrl-","alt-shift-","ctrl-shift-","alt-ctrl-shift-"}) do
                b:SetAttribute(prefix.."type2","none")
            end
            b:HookScript("OnClick",function(_,button)
                if b.wasTargeting or InCombatLockdown() or button=="MiddleButton" then return end
                local link=T:Text(T:Call(GetInventoryItemLink,"player",slot))
                if link~="" then
                    local loc=_G.ItemLocation
                    local location=loc and T:Call(loc.CreateFromEquipmentSlot,loc,slot)
                    if _G.SocketInventoryItem and T:Call(_G.IsModifiedClick,"EXPANDITEM") then _G.SocketInventoryItem(slot); return end
                    if HandleModifiedItemClick and HandleModifiedItemClick(link,location) then return end
                end
                if button=="LeftButton" then pickup() end
            end)
            b:SetScript("OnDragStart",pickup); b:SetScript("OnReceiveDrag",pickup)
            b:SetScript("OnEnter",function()
                GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
                if T:Text(T:Call(GetInventoryItemLink,"player",slot))~="" and GameTooltip.SetInventoryItem then GameTooltip:SetInventoryItem("player",slot) else GameTooltip:AddLine(self.slotLabels[slot] or "Equipment") end
                GameTooltip:Show()
            end)
            b:SetScript("OnLeave",function() GameTooltip:Hide() end); self.slots[slot]=b
        end
    end
    self.left=chevron(self.character,128,-337,true,function() self:RotateModel(-.35) end,FS.L.M_CHARACTER_ROTATE_LEFT)
    self.right=chevron(self.character,266,-337,false,function() self:RotateModel(.35) end,FS.L.M_CHARACTER_ROTATE_RIGHT)
    self.viewLabel=label(self.character,"",166,-345,98); self.viewLabel:SetJustifyH("CENTER")
    self.viewLabel.fsFixedFont=true; self.viewLabel:SetFont(FS.boldFont,12,"")
    self.side=panel(f,456,-72,308,432); self.sideTabs={}
    for i,entry in ipairs({{"Stats","Statistics"},{FS.L.M_CHARACTER_GEAR_SETS,"Equipment"},{"Titles","Reputation"},{"Pet","Pet"}}) do
        self.sideTabs[i]=self:IconButton(self.side,entry[1],entry[2],6+(i-1)*100,-6,96,function() if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_CHANGE_CHARACTER_PANELS); return end; self.sideMode=i; self.listPage=1; self.confirmAction=nil; self:RefreshCharacter() end)
    end
    self.sideHeading=label(self.side,"",12,-64,282); self.sideHeading.fsFace=FS.boldFont; FS:ApplyFont(self.sideHeading,13,"")
    self.rows={}
    for i=1,9 do
        local b=H:Button(self.side,"",12,-94-(i-1)*28,282,function() end); b:SetHeight(25); self.rows[i]=b
        b.fsLabel:ClearAllPoints(); b.fsLabel:SetPoint("LEFT",b,"LEFT",34,0); b.fsLabel:SetJustifyH("LEFT")
        b.fsLabel:SetWordWrap(false); FS:ApplyFont(b.fsLabel,12,"")
        b.dot=part(b,"ARTWORK",10,5,15,15); b.dot:ClearAllPoints(); b.dot:SetPoint("LEFT",10,0)
        b.number=FS.Widgets:Label(b); b.number:SetPoint("RIGHT",-10,0); b.number:SetJustifyH("RIGHT")
        b.number.fsFace=FS.boldFont; FS:ApplyFont(b.number,13,""); b.number:SetWordWrap(false)
    end
    self.prev=chevron(self.side,12,-352,true,function() self.listPage=math.max(1,(self.listPage or 1)-1); self:RefreshCharacter() end,"Previous page")
    self.next=chevron(self.side,56,-352,false,function() self.listPage=(self.listPage or 1)+1; self:RefreshCharacter() end,"Next page")
    self.pageLabel=label(self.side,"",106,-360,182)
    self.setName=CreateFrame("EditBox",nil,self.side,"BackdropTemplate"); FS.Eclipse:Surface(self.setName,"input"); self.setName:SetTextInsets(10,10,0,0); self.setName:SetSize(176,26); self.setName:SetPoint("TOPLEFT",12,-391); self.setName:SetAutoFocus(false); self.setName:SetFont(FS.font,12,"")
    self.setName:SetMaxLetters(31)
    self.setName:SetScript("OnEscapePressed",function(box) box:ClearFocus() end)
    self.setName:SetScript("OnEnterPressed",function(box) box:ClearFocus(); self:CreateSet() end)
    self.titleSearch=T:Edit(self.side,12,-391,282); T:SearchField(self.titleSearch); self.titleSearch:Hide()
    self.titleSearch.fsFontLimit=19; FS:ApplyFont(self.titleSearch,14)
    local placeholder=label(self.titleSearch,"Search titles",38,-7,186)
    placeholder.fsFontLimit=14; FS:ApplyFont(placeholder,12); placeholder:SetTextColor(.65,.65,.77)
    self.titleSearch:SetScript("OnTextChanged",function()
        placeholder:SetShown(self.titleSearch:GetText()=="")
        if self.sideMode==3 and self:IsOpen() then self.listPage=1; self:RefreshCharacter("TITLE_FILTER") end
    end)
    self.titleSearch:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    self.side:EnableMouseWheel(true)
    self.side:SetScript("OnMouseWheel",function(_,delta)
        if InCombatLockdown() then return end
        if delta>0 and self.prev:IsEnabled() then self.prev:Click() elseif delta<0 and self.next:IsEnabled() then self.next:Click() end
    end)
    self.createSet=H:Button(self.side,FS.L.M_CHARACTER_SAVE_NEW_SET,195,-391,100,function() self:CreateSet() end); self.createSet:SetHeight(26)
    self.equip=CreateFrame("Button",nil,self.side,"SecureActionButtonTemplate,BackdropTemplate")
    FS.modules.Bags:StorageSkin(self.equip,"button"); self.equip:SetPoint("TOPLEFT",98,-352); self.equip:SetSize(66,30)
    self.equip:RegisterForClicks("LeftButtonUp"); self.equip:SetAttribute("useOnKeyDown",false); self.equip:SetAttribute("type","equipmentset")
    local caption=FS.Widgets:Label(self.equip); caption:SetPoint("CENTER"); caption:SetText("Equip")
    caption.fsFace=FS.boldFont; caption.fsFontLimit=15; FS:ApplyFont(caption,13)
    self.equip.fsLabel=caption; FS.Eclipse:StyleButton(self.equip)
    self.editSet=H:Button(self.side,"Edit",168,-352,50,function() self:ShowSetEditor() end)
    self.delete=H:Button(self.side,"Delete",222,-352,74,function() self:DeleteSet() end)
    for _,button in ipairs({self.editSet,self.createSet,self.delete}) do
        button.fsLabel.fsFontLimit=14; FS:ApplyFont(button.fsLabel,12)
    end
    H:SetHelp(self.editSet,"Rename a set, choose its icon or replace its equipment.")
    H:SetHelp(self.delete,"Click twice to delete the selected set.")
    self.content=panel(f,16,-72,748,432); self.content:SetClipsChildren(true); self.content:Hide()
    self.footer=panel(f,16,-516,748,52); FS.modules.Bags:StorageSkin(self.footer,"header"); self.tabs={}
    for i,page in ipairs(self.pages) do self.tabs[i]=self:IconButton(self.footer,page.name=="Player vs. Player" and "PvP" or page.name,page.icon,4+(i-1)*124,-2,120,function() self:SelectPage(i) end) end
    self.sideMode=1; self.listPage=1; self.page=1
    self:RefreshCharacterTheme()
    FS.Layout:Register("CharacterInfo",f,"Character Info")
end
