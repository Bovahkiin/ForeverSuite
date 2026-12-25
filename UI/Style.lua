local _,FS=...
local S={plates=setmetatable({},{__mode="k"}),native=setmetatable({},{__mode="k"})}; FS.Style=S
local H=FS.HUD
function S:Plate(owner,kind)
    -- ResizeLayoutMixin measures visible children AND regions. Decorative
    -- frames extend outside the native bounds and must never resize their owner.
    if not owner or not owner.GetFrameLevel or (owner.IsForbidden and owner:IsForbidden()) then return end
    local f=self.plates[owner]
    if not f then
        local bars=FS.modules.ActionBars
        local nativeBar=bars and (bars:IsNativeBar(owner.GetName and owner:GetName()) or owner==BagsBar or owner==MainMenuBarBagButtons)
        f=nativeBar and bars:CreateDecoration(owner) or CreateFrame("Frame",nil,owner,"BackdropTemplate"); f.fsSuiteStyle=true; f.ignoreInLayout=true; self.plates[owner]=f
        f:ClearAllPoints()
        local pad=nativeBar and 7 or 5
        f:SetPoint("TOPLEFT",owner,"TOPLEFT",-pad,pad); f:SetPoint("BOTTOMRIGHT",owner,"BOTTOMRIGHT",pad,-pad)
        f:SetFrameLevel(math.max(0,owner:GetFrameLevel()-1)); f:EnableMouse(false)
        local themes=FS.Themes
        if not nativeBar then
            H:Skin(f,true); f:SetBackdropColor(.018,.027,.038,.9)
            themes:Paint(f,"SetBackdropBorderColor",.12,.45,.54,.7,.5)
        end
        f.gold=f:CreateTexture(nil,"ARTWORK"); themes:Paint(f.gold,"SetColorTexture",.95,.68,.24,.8)
        f.gold:SetSize(24,2); f.gold:SetPoint("TOPLEFT",3,-2)
        f.cyan=f:CreateTexture(nil,"ARTWORK"); themes:Paint(f.cyan,"SetColorTexture",.12,.72,.86,.65,.65)
        f.cyan:SetHeight(1); f.cyan:SetPoint("BOTTOMLEFT",4,2); f.cyan:SetPoint("BOTTOMRIGHT",-4,2)
    end
    return f
end
function S:Feedback(button)
    -- Native action-button mouse scripts can enter protected visibility updates.
    -- Keep their complete input path client-owned; decorative skins need no hooks.
    local bars=FS.modules.ActionBars
    if button and ((bars and bars.buttons[button]) or (button.IsProtected and button:IsProtected())) then return end
    if not button or button.fsSuiteFeedback then return end
    button.fsSuiteFeedback=true
    local flash=button:CreateTexture(nil,"OVERLAY"); flash.fsSuiteStyle=true; flash.ignoreInLayout=true; flash:SetAllPoints(); flash:Hide()
    FS.Themes:Paint(flash,"SetColorTexture",.12,.72,.86,.22)
    local group=flash:CreateAnimationGroup(); local a=group:CreateAnimation("Alpha"); a:SetFromAlpha(.25); a:SetToAlpha(0); a:SetDuration(.2)
    group:SetScript("OnFinished",function() flash:Hide() end)
    button:HookScript("PostClick",function() if FS:IsModuleEnabled("ActionBars") then flash:Show(); group:Stop(); group:Play() end end)
    button:HookScript("OnEnter",function() if FS:IsModuleEnabled("ActionBars") then flash:SetAlpha(.13); flash:Show() end end)
    button:HookScript("OnLeave",function() flash:Hide() end)
end
function S:Bars()
    local A=FS.modules.ActionBars; local enabled=FS:IsModuleEnabled("ActionBars")
    for _,name in ipairs({"MainActionBar","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight","StanceBar","PetActionBar"}) do
        local bar=_G[name]; if bar then self:Plate(bar):SetShown(enabled) end
    end
    if not MainActionBar and MainMenuBar then self:Plate(MainMenuBar):SetShown(enabled) end
    if A.menuRoot then self:Plate(A.menuRoot):SetShown(enabled and FS.db.actionBars.menu) end
    for b,state in pairs(A.buttons) do
        self:Feedback(b)
    end
    if A.ApplyAppearance then A:ApplyAppearance() end
    for b in pairs(A.bagSkins or {}) do self:Feedback(b) end
    local bag=BagsBar or MainMenuBarBagButtons
    if bag then
        local plate=self:Plate(bag); A:StyleTray(plate,FS.db.actionBars.style,enabled)
        local gear=FS.modules.Gear.indicator
        plate:ClearAllPoints(); plate:SetPoint("BOTTOMRIGHT",bag,"BOTTOMRIGHT",5,-5)
        plate:SetPoint("TOPLEFT",bag,"TOPLEFT",-5,5)
        if gear then
            local text=gear.GetFontString and gear:GetFontString(); if text then text:SetTextColor(.9,.94,1,1); FS:ApplyFont(text,12) end
        end
    end
end
function S:Units()
    local p=FS.Themes:Palette()
    for _,f in pairs(FS.modules.UnitFrames.frames) do
        if not f.groupKind and not f.fsPortraitRim then
            local rim=CreateFrame("Frame",nil,f,"BackdropTemplate"); rim.ignoreInLayout=true; rim.fsThemeBorderOnly=true; rim.fsThemeTransparent=true; f.fsPortraitRim=rim; H:Skin(rim); rim:EnableMouse(false)
            rim:SetPoint("TOPLEFT",f.portrait,"TOPLEFT",-1,1); rim:SetPoint("BOTTOMRIGHT",f.portrait,"BOTTOMRIGHT",1,-1)
            rim:SetFrameLevel(f:GetFrameLevel()+1); rim:SetBackdropColor(0,0,0,0)
            FS.Themes:Paint(rim,"SetBackdropBorderColor",.95,.68,.24,.7,.85)
        end
        if not f.health.sheen then
            f.health.sheen=f.health:CreateTexture(nil,"OVERLAY"); f.health.sheen:SetColorTexture(1,1,1,.08)
            f.health.sheen:SetPoint("TOPLEFT"); f.health.sheen:SetPoint("TOPRIGHT"); f.health.sheen:SetHeight(11)
            f.health.shade=f.health:CreateTexture(nil,"OVERLAY"); f.health.shade:SetColorTexture(0,0,0,.18)
            f.health.shade:SetPoint("BOTTOMLEFT"); f.health.shade:SetPoint("BOTTOMRIGHT"); f.health.shade:SetHeight(12)
        end
        if f.fsPortraitRim then f.fsPortraitRim:SetShown(f.portrait and f.portrait:IsShown() or false) end
        FS.Themes:Register(f,"Panel")
        f:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.96); f:SetBackdropBorderColor(p.border[1],p.border[2],p.border[3],.95)
        FS:ApplyFont(f.name,12,"OUTLINE"); FS:ApplyFont(f.value,12,"OUTLINE")
        if f.percent then FS:ApplyFont(f.percent,f.raid and 10 or 12,"OUTLINE") end
        if f.level then FS:ApplyFont(f.level,12,"OUTLINE"); FS.modules.UnitFrames:LayoutLevel(f) end
        if f.rested and f.rested:IsShown() then
            local ok,r,g,b=pcall(FS.Themes.Accent,FS.Themes)
            if not (ok and type(r)=="number") then r,g,b=1,0.82,0.2 end
            if f.rested.SetBackdropBorderColor then f.rested:SetBackdropBorderColor(r,g,b,0.9) end
            if f.rested.icon and f.rested.icon.SetVertexColor then f.rested.icon:SetVertexColor(r,g,b,1) end
        end
    end
end
function S:Minimap()
    if not Minimap or InCombatLockdown() then return end
    local enabled=FS:IsModuleEnabled("Map")
    if not self.minimap then
        local f=CreateFrame("Frame",nil,Minimap,"BackdropTemplate"); f.ignoreInLayout=true; self.minimap=f; f.fsFontModule="Map"; H:Skin(f); f:EnableMouse(false)
        f:SetHeight(24); f:SetPoint("TOPLEFT",Minimap,"TOPLEFT",-4,28); f:SetPoint("TOPRIGHT",Minimap,"TOPRIGHT",4,28)
        local boldFont=(FS.Typography and FS.Typography.boldFont) or "Fonts\\FRIZQT__.TTF"
        f.zone=H:Label(f,"",8,-5,100); f.zone:SetPoint("RIGHT",f,"RIGHT",-8,0); f.zone:SetHeight(16); f.zone:SetJustifyH("CENTER"); f.zone:SetFont(boldFont,12,"")
        FS.Typography.regions[f.zone].path=boldFont; FS:ApplyFont(f.zone,12,"")
        f.time=H:Label(f,"",0,-5,40); f.time:SetPoint("TOPRIGHT",-4,-5); f.time:SetJustifyH("RIGHT")
    end
    local mp=FS.Themes:Palette()
    self.minimap:SetBackdropColor(mp.surface[1],mp.surface[2],mp.surface[3],.92)
    self.minimap:SetBackdropBorderColor(mp.border[1],mp.border[2],mp.border[3],.9)
    self:CoordinateDuplicates(false)
    self.minimap:SetShown(enabled)
    self.minimap.zone:SetText(FS.Tools:Call(GetMinimapZoneText) or FS.Tools:Call(GetSubZoneText) or "Map")
    self.minimap.time:Hide()
    self:UpdateClock()
    for _,name in ipairs({"MinimapBorder","MinimapBorderTop","MinimapZoneTextButton","MinimapCompassTexture","MinimapCompassTextureUnderlay","MinimapZoneText","TimeManagerClockButton"}) do
        local r=_G[name]
        if r and r.SetAlpha then self:NativeRegion(r,enabled) end
    end
    if MinimapCluster then
        for _,key in ipairs({"BorderTop","ZoneTextButton"}) do local r=MinimapCluster[key]; if r then self:NativeRegion(r,enabled) end end
    end
    self:ApplyMinimapFrame(enabled)
end
function S:CoordinateDuplicates(hidden)
    self.coordinateDuplicates=self.coordinateDuplicates or setmetatable({},{__mode="k"})
    local function remember(region)
        if not region or self.coordinateDuplicates[region] then return end
        local state={alpha=region:GetAlpha(),hidden=false}; self.coordinateDuplicates[region]=state
        hooksecurefunc(region,"SetAlpha",function(r)
            if state.hidden and not state.setting and not (InCombatLockdown() and r.IsProtected and r:IsProtected()) then
                state.setting=true; r:SetAlpha(0); state.setting=false
            end
        end)
    end
    remember(_G._EBS_CoordFrame)
    local function scan(frame,depth)
        if not frame or depth>2 or frame.fsSuiteStyle then return end
        for _,region in ipairs(frame.GetRegions and {frame:GetRegions()} or {}) do
            if region.GetObjectType and region:GetObjectType()=="FontString" and region.GetText then
                local text=region:GetText()
                if H:Safe(text) and type(text)=="string" and text:match("^%s*%d+%.?%d*%s*,%s*%d+%.?%d*%s*$") then remember(region) end
            end
        end
        if frame.GetChildren then for _,child in ipairs({frame:GetChildren()}) do scan(child,depth+1) end end
    end
    scan(Minimap,0)
    for region,state in pairs(self.coordinateDuplicates) do
        state.hidden=hidden; state.setting=true; region:SetAlpha(hidden and 0 or state.alpha); state.setting=false
    end
end
function S:UpdateClock()
    if not FS.initialized or not FS.db or (not self.clock and InCombatLockdown()) then return end
    if not FS:IsModuleEnabled("Map") then
        if self.clock and self.clock:IsShown() then self.clock:Hide() end
        return
    end
    local localTime=FS.Tools:Call(date,"*t"); local hour,minute
    if type(localTime)=="table" then hour,minute=localTime.hour,localTime.min end
    self:Clock(hour,minute,true)
end
function S:Clock(hour,minute,enabled)
    if not self.clock then
        self.clockRendered=false
        local f=CreateFrame("Frame","ForeverSuiteClock",UIParent,"BackdropTemplate"); self.clock=f; f.fsFontModule="QoL"
        H:Skin(f); f:SetSize(72,28); f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,12)
        local p=FS.Themes:Palette()
        f:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.95); FS.Themes:Paint(f,"SetBackdropBorderColor",.12,.72,.86,.8,.55); f:EnableMouse(false)
        f.text=FS.Widgets:Label(f); f.text:SetPoint("CENTER"); FS:ApplyFont(f.text,16,"OUTLINE"); f.text:SetTextColor(.95,.97,1,1)
        f.accent=f:CreateTexture(nil,"ARTWORK"); FS.Themes:Paint(f.accent,"SetColorTexture",.95,.68,.24,.85); f.accent:SetSize(16,2); f.accent:SetPoint("TOP",0,-1)
        FS.Layout:Register("Clock",f,"Clock")
    end
    if not self.clockRendered or self.clockHour~=hour or self.clockMinute~=minute then
        self.clock.text:SetText(hour and minute and string.format("%02d:%02d",hour,minute) or "--:--")
        self.clockRendered,self.clockHour,self.clockMinute=true,hour,minute
    end
    if self.clock:IsShown()~=enabled then self.clock:SetShown(enabled) end
end
function S:NativeRegion(region,hidden)
    local state=self.native[region]
    if not state then state={}; self.native[region]=state end
    if state.alpha==nil then state.alpha=region:GetAlpha() end
    region:SetAlpha(hidden and 0 or state.alpha)
end
function S:NativeFonts(frame,enabled,depth,fontSize,flags)
    if not frame or frame.fsSuiteStyle or (frame.IsForbidden and frame:IsForbidden()) then return end
    depth=depth or 0; if depth>10 then return end
    local regions=frame.GetRegions and {frame:GetRegions()} or {}
    if frame.GetFont then regions[#regions+1]=frame end
    for _,r in ipairs(regions) do
        if r.GetFont then
            local state=self.native[r]; if not state then state={}; self.native[r]=state end
            if not state.font then state.font={r:GetFont()} end
            if enabled then FS:ApplyFont(r,fontSize,flags) elseif state.font and state.font[1] then FS:ReleaseFont(r); r:SetFont(unpack(state.font)) end
            if enabled then FS.Themes:Font(r) else FS.Themes:ReleaseFont(r) end
        end
    end
    if frame.GetChildren then for _,child in ipairs({frame:GetChildren()}) do self:NativeFonts(child,enabled,depth+1,fontSize,flags) end end
end
function S:Chat()
    local C=FS.modules.Chat; local enabled=FS:IsModuleEnabled("Chat"); local data=C:Data()
    local panels=enabled and data.styleWindow; local tabs=enabled and data.styleTabs; local inputs=enabled and data.styleInput
    local p=FS.Themes:Palette()
    local themed=FS.Themes:Current()~=nil
    local color=data.borderColor=="Theme" and p.border or (C.colors[data.borderColor] or C:ThemeColor())
    local flags=data.outline and "OUTLINE" or ""
    local function paint(plate,bgColor,alpha,borderColor)
        local bg=bgColor or p.surface
        local bd=borderColor or color
        plate:SetBackdropColor(bg[1],bg[2],bg[3],alpha or data.backgroundOpacity)
        plate:SetBackdropBorderColor(bd[1],bd[2],bd[3],data.borderColor=="None" and 0 or .92)
    end
    for i=1,(NUM_CHAT_WINDOWS or 10) do
        local f=_G["ChatFrame"..i]
        if f then
            local plate=self:Plate(f); plate:SetShown(panels)
            if FS.NativeWindows then FS.NativeWindows:Surface(plate,panels,"Panel") end
            local right=self:ChatScrollBar(f,panels,p.accent,data.backgroundOpacity)
            plate:ClearAllPoints(); plate:SetPoint("TOPLEFT",f,"TOPLEFT",-5,5); plate:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",right,-5)
            paint(plate,p.surface,math.max(data.backgroundOpacity,.82))
            plate.gold:SetShown(not themed and data.borderColor~="None"); plate.cyan:SetShown(not themed and data.borderColor~="None")
            plate.gold:SetColorTexture(color[1],color[2],color[3],.8)
            plate.cyan:SetColorTexture(color[1],color[2],color[3],.65)
            self:NativeFonts(f,enabled,nil,data.fontSize,flags); C:FrameOptions(f,enabled)
            if f.Background and f.Background.GetAlpha then self:NativeRegion(f.Background,panels) end
            self:NativeFonts(_G["ChatFrame"..i.."Tab"],enabled,nil,data.fontSize,flags); self:NativeFonts(_G["ChatFrame"..i.."EditBox"],enabled,nil,data.fontSize,flags)
            local tab=_G["ChatFrame"..i.."Tab"]; if tab then
                local selected=(SELECTED_CHAT_FRAME==f) or (i==1 and not SELECTED_CHAT_FRAME)
                if enabled and FS.NativeWindows then
                    for _,region in ipairs({tab:GetRegions()}) do
                        if region.GetFont then
                            FS:ReleaseFont(region); local path,size,outline=region:GetFont()
                            region:SetFont(path,math.min(size or 12,12),outline)
                            if region.SetTextColor then
                                if selected then region:SetTextColor(.95,.98,1,1) else region:SetTextColor(.74,.80,.88,1) end
                            end
                        end
                    end
                end
                local plate=self:Plate(tab); plate:ClearAllPoints(); plate:SetAllPoints(tab); plate.gold:Hide(); plate.cyan:Hide(); plate:SetShown(tabs)
                if FS.NativeWindows then FS.NativeWindows:Surface(plate,tabs,"Button") end
                paint(plate,selected and p.selected or p.button,.96,selected and p.accent or color)
                for _,r in ipairs({tab:GetRegions()}) do
                    if r.GetObjectType and r:GetObjectType()=="Texture" then self:NativeRegion(r,tabs) end
                end
            end
            local edit=_G["ChatFrame"..i.."EditBox"]; if edit then
                local plate=self:Plate(edit); plate:ClearAllPoints(); plate:SetAllPoints(edit); plate.gold:Hide(); plate.cyan:Hide(); plate:SetShown(inputs)
                if FS.NativeWindows then FS.NativeWindows:Surface(plate,inputs,"Button") end
                paint(plate,p.slot,.96,p.border)
                for _,r in ipairs({edit:GetRegions()}) do if r.GetObjectType and r:GetObjectType()=="Texture" then self:NativeRegion(r,inputs) end end
                for _,key in ipairs({"Left","Middle","Right","FocusLeft","FocusMid","FocusRight"}) do
                    local r=edit[key] or _G["ChatFrame"..i.."EditBox"..key]; if r then self:NativeRegion(r,inputs) end
                end
            end
        end
    end
    self:ChatButtons(enabled and data.styleButtons,color,data.backgroundOpacity)
end
function S:ChatButtonIcon(button,kind)
    local f=CreateFrame("Frame",nil,button); f.fsSuiteStyle=true; f.ignoreInLayout=true; f:EnableMouse(false)
    f.ink={}
    local size=kind=="Social" and 14 or 24
    f:SetSize(size,size)
    if kind=="Social" then f:SetPoint("TOP",button,"TOP",0,-2) else f:SetPoint("CENTER") end
    f:SetFrameLevel(button:GetFrameLevel()+1)
    if kind=="Social" or not f.CreateLine then
        local t=f:CreateTexture(nil,"ARTWORK"); t.fsSuiteStyle=true; t.ignoreInLayout=true; t:SetAllPoints(); FS:SetMenuIcon(t,kind=="Social" and "Social" or kind=="Speaker" and "Groups" or "Quests")
        f.texture=t; return f
    end
    local function path(points,r,g,b)
        for i=2,#points do
            local a,z=points[i-1],points[i]; local line=f:CreateLine(nil,"ARTWORK"); line.fsSuiteStyle=true; line.ignoreInLayout=true
            line:SetThickness(1.5); line:SetColorTexture(r,g,b,1); line:SetStartPoint("CENTER",a[1],a[2]); line:SetEndPoint("CENTER",z[1],z[2])
            f.ink[#f.ink+1]=line
        end
    end
    if kind=="Speaker" then
        path({{-9,-3},{-5,-3},{-1,-7},{-1,7},{-5,3},{-9,3},{-9,-3}},.95,.68,.24)
        path({{2,-4},{4,-1},{4,1},{2,4}},.12,.72,.86)
        path({{5,-8},{8,-4},{9,0},{8,4},{5,8}},.12,.72,.86)
    else
        path({{-9,-6},{-4,-6},{-7,-10},{1,-6},{9,-6},{9,7},{-9,7},{-9,-6}},.95,.68,.24)
        for _,x in ipairs({-4,0,4}) do local dot=f:CreateTexture(nil,"ARTWORK"); dot.fsSuiteStyle=true; dot.ignoreInLayout=true; dot:SetSize(2,2); dot:SetPoint("CENTER",x,0); dot:SetColorTexture(.12,.72,.86,1); f.ink[#f.ink+1]=dot end
    end
    return f
end
function S:IconArt(region,enabled)
    if not region or (region.IsForbidden and region:IsForbidden()) then return end
    self.socialArt=self.socialArt or setmetatable({},{__mode="k"})
    local state=self.socialArt[region]
    if not state then
        if not enabled then return end
        state={shown=region:IsShown()}; self.socialArt[region]=state
        -- Native animation groups change alpha without calling SetAlpha.
        -- Hide only the replaced icon layers; their animations, counters and
        -- notification toasts continue to be owned by the game.
        hooksecurefunc(region,"Show",function(r)
            if state.setting then return end
            state.shown=true
            if state.enabled and not (InCombatLockdown() and r.IsProtected and r:IsProtected()) then state.setting=true; r:Hide(); state.setting=false end
        end)
        hooksecurefunc(region,"Hide",function()
            if not state.setting then state.shown=false end
        end)
        hooksecurefunc(region,"SetShown",function(r,shown)
            if state.setting then return end
            state.shown=shown and true or false
            if state.enabled and shown and not (InCombatLockdown() and r.IsProtected and r:IsProtected()) then state.setting=true; r:Hide(); state.setting=false end
        end)
    end
    state.enabled=enabled; state.setting=true
    region:SetShown(not enabled and state.shown)
    state.setting=false
end
function S:ChatButtons(enabled,color,opacity)
    if InCombatLockdown() or not FS.NativeWindows then return end
    local N=FS.NativeWindows; self.chatButtons=self.chatButtons or setmetatable({},{__mode="k"})
    for _,definition in ipairs({{"QuickJoinToastButton","Social"},{"ChatFrameChannelButton","Speaker"},{"ChatFrameMenuButton","Chat"}}) do
        local button=_G[definition[1]]
        if button and not (button.IsForbidden and button:IsForbidden()) then
            local state=self.chatButtons[button]
            if enabled or state then
                if not state then state={icon=self:ChatButtonIcon(button,definition[2])}; self.chatButtons[button]=state end
                N:Control(button,enabled)
                local control=N.controls[button]; control.plate:SetBackdropColor(.018,.027,.038,opacity)
                FS.Themes:Register(control.plate,"Button")
                local ir,ig,ib=FS.Themes:Accent()
                for _,ink in ipairs(state.icon.ink or {}) do ink:SetColorTexture(ir,ig,ib,1) end
                local usable=not button.IsEnabled or button:IsEnabled()
                if not usable then control.plate:SetBackdropBorderColor(.22,.28,.32,.6)
                else control.plate:SetBackdropBorderColor(color[1],color[2],color[3],color==FS.modules.Chat.colors.None and 0 or .8) end
                state.icon:SetShown(enabled); state.icon:SetAlpha(usable and 1 or .35)
                for _,region in ipairs({button:GetRegions()}) do
                    if not region.fsSuiteStyle then
                        if definition[2]=="Social" and (region==button.FriendsButton or region==button.QueueButton or region==button.FlashingLayer) then
                            self:IconArt(region,enabled)
                        elseif region:GetObjectType()=="Texture" then N:Art(region,enabled)
                        elseif region:GetObjectType()=="FontString" then
                            if definition[2]=="Social" and (region==button.FriendCount or region==button.QueueCount) then N:NativeFont(region,enabled)
                            else N:Font(region,enabled) end
                        end
                    end
                end
                for _,key in ipairs({"Icon","icon","FriendIcon","NormalTexture","PushedTexture","HighlightTexture","DisabledTexture","Background","Border"}) do
                    local r=button[key]; if r and r.GetObjectType and r:GetObjectType()=="Texture" then N:Art(r,enabled) end
                end
                -- Only decorative frame pieces are traversed; Quick Join toasts and menus keep their content.
                local function border(frame,depth)
                    if not frame or depth>2 or frame.fsSuiteStyle or (frame.IsForbidden and frame:IsForbidden()) then return end
                    for _,r in ipairs(frame.GetRegions and {frame:GetRegions()} or {}) do if r:GetObjectType()=="Texture" and not r.fsSuiteStyle then N:Art(r,enabled) end end
                    for _,child in ipairs(frame.GetChildren and {frame:GetChildren()} or {}) do border(child,depth+1) end
                end
                border(button.NineSlice,0)
            end
        end
    end
end
function S:ChatScrollBar(frame,enabled,color,opacity)
    local N=FS.NativeWindows; local name=frame:GetName() or ""
    local bar=frame.ScrollBar or frame.scrollBar or _G[name.."ScrollBar"]
    local bottom=frame.ScrollToBottomButton or _G[name.."ScrollToBottomButton"]
    local chat=FS.modules.Chat
    local thumbColor=color==chat.colors.None and chat:ThemeColor() or color
    local right=5
    local function include(control)
        if not enabled or not control then return end
        local edge=FS.Tools:Call(control.GetRight,control); local textEdge=FS.Tools:Call(frame.GetRight,frame)
        if H:Safe(edge) and H:Safe(textEdge) and type(edge)=="number" and type(textEdge)=="number" then right=math.max(right,edge-textEdge+5)
        elseif control==bar then right=math.max(right,control:GetWidth()+8) end
    end
    local function paint(plate,thumb)
        plate.gold:Hide(); plate.cyan:Hide(); plate:SetShown(enabled)
        local c=thumb and thumbColor or color
        plate:SetBackdropColor(thumb and c[1] or .018,thumb and c[2] or .027,thumb and c[3] or .038,thumb and .9 or opacity)
        plate:SetBackdropBorderColor(c[1],c[2],c[3],color==FS.modules.Chat.colors.None and not thumb and 0 or .8)
    end
    local function arrow(button,glyph)
        if not button or not N or (button.IsForbidden and button:IsForbidden()) then return end
        N:Tree(button,enabled,button,0,false,glyph)
        local state=N.controls[button]; if state then paint(state.plate); if state.glyph then FS:ApplyFont(state.glyph,12) end end
        include(button)
    end
    local function strip(f,depth)
        if depth>4 or f.fsSuiteStyle or (f.IsForbidden and f:IsForbidden()) then return end
        for _,r in ipairs(f.GetRegions and {f:GetRegions()} or {}) do if r:GetObjectType()=="Texture" and not r.fsSuiteStyle then N:Art(r,enabled) end end
        for _,child in ipairs(f.GetChildren and {f:GetChildren()} or {}) do strip(child,depth+1) end
    end
    if bar and N and not (bar.IsForbidden and bar:IsForbidden()) then
        N:Tree(bar,enabled,bar)
        strip(bar,0)
        local track=bar.Track; if not track or not track.GetFrameLevel then track=bar end
        local plate=self:Plate(track); plate:ClearAllPoints(); plate:SetAllPoints(track); paint(plate)
        arrow(bar.Back or bar.ScrollUpButton or _G[name.."ScrollBarScrollUpButton"],"^")
        arrow(bar.Forward or bar.ScrollDownButton or _G[name.."ScrollBarScrollDownButton"],"v")
        local thumb=(bar.Track and bar.Track.Thumb) or bar.Thumb or (bar.GetThumbTexture and bar:GetThumbTexture())
        if thumb and not (thumb.IsForbidden and thumb:IsForbidden()) then
            local kind=thumb:GetObjectType()
            if kind=="Texture" then
                N:Art(thumb,enabled)
                if not thumb.fsChatThumb then
                    local fill=bar:CreateTexture(nil,"OVERLAY"); fill.fsSuiteStyle=true; fill.ignoreInLayout=true; thumb.fsChatThumb=fill; fill:SetAllPoints(thumb)
                end
                local c=thumbColor
                thumb.fsChatThumb:SetColorTexture(c[1],c[2],c[3],.9); thumb.fsChatThumb:SetShown(enabled and thumb:IsShown())
            else
                strip(thumb,0)
                local p=self:Plate(thumb); p:ClearAllPoints(); p:SetAllPoints(thumb); paint(p,true)
            end
        end
        include(bar)
    end
    arrow(bottom,"v")
    return right
end
function S:NativeControl(button,enabled)
    if not button or not button.GetNormalTexture then return end
    for _,method in ipairs({"GetNormalTexture","GetPushedTexture","GetDisabledTexture"}) do
        local r=button[method] and button[method](button); if r then self:NativeRegion(r,enabled) end
    end
    local plate=self:Plate(button)
    plate:ClearAllPoints(); plate:SetAllPoints(button); plate.gold:Hide(); plate.cyan:Hide(); plate:SetShown(enabled)
end
function S:MeterHeader(frame,enabled)
    if not frame.Header then return end
    if not frame.fsMeterHeader then
        local bg=frame:CreateTexture(nil,"BACKGROUND"); bg.ignoreInLayout=true; bg.fsSuiteStyle=true; frame.fsMeterHeader=bg
        bg:SetAllPoints(frame.Header); FS.Themes:Paint(bg,"SetColorTexture",.025,.045,.06,.98,.12)
    end
    self:NativeRegion(frame.Header,enabled); frame.fsMeterHeader:SetShown(enabled)
    for key,glyph in pairs({DamageMeterTypeDropdown="v",MinimizeButton="-",SettingsDropdown="Menu",SessionDropdown=""}) do
        local b=frame[key]
        if b then
            self:NativeControl(b,enabled)
            if not b.fsMeterGlyph and glyph~="" then
                if glyph=="Menu" then
                    b.fsMeterGlyph=b:CreateTexture(nil,"OVERLAY"); b.fsMeterGlyph:SetSize(16,16); b.fsMeterGlyph:SetPoint("CENTER"); FS:SetMenuIcon(b.fsMeterGlyph,"Menu")
                else
                    b.fsMeterGlyph=FS.Widgets:Label(b); b.fsMeterGlyph:SetPoint("CENTER"); b.fsMeterGlyph:SetText(glyph)
                end
            end
            if b.fsMeterGlyph then b.fsMeterGlyph.ignoreInLayout=true; b.fsMeterGlyph.fsSuiteStyle=true; b.fsMeterGlyph:SetShown(enabled) end
            for _,r in ipairs({b:GetRegions()}) do
                if r~=b.fsMeterGlyph and r.GetObjectType and r:GetObjectType()=="Texture" then self:NativeRegion(r,enabled) end
            end
        end
    end
end
function S:MeterTree(frame,enabled,depth)
    if not frame or frame.fsSuiteStyle or (frame.IsForbidden and frame:IsForbidden()) then return end
    depth=depth or 0; if depth>10 then return end
    if frame.GetObjectType and frame:GetObjectType()=="StatusBar" then
        local state=self.native[frame]
        if not state then state={}; self.native[frame]=state end
        if not state.textureRecorded then
            local r=frame:GetStatusBarTexture(); state.texture=r and r.GetTexture and r:GetTexture(); state.textureRecorded=true
        end
        if enabled then frame:SetStatusBarTexture(H.texture) elseif state.texture then frame:SetStatusBarTexture(state.texture) end
    end
    for _,key in ipairs({"Background","Border","NineSlice"}) do local r=frame[key]; if r and r.GetAlpha then self:NativeRegion(r,enabled) end end
    if frame.GetChildren then for _,child in ipairs({frame:GetChildren()}) do self:MeterTree(child,enabled,depth+1) end end
end
function S:Meter()
    local enabled=FS:IsModuleEnabled("Combat")
    local function skin(f,id)
        if not f then return end
        f.fsFontModule="Combat"; self:Plate(f):SetShown(enabled); self:NativeFonts(f,enabled); self:MeterTree(f,enabled)
        self:MeterHeader(f,enabled)
        if id then FS.Layout:Register(id,f,"Damage Meter") end
    end
    local meters=0
    if DamageMeter and DamageMeter.ForEachSessionWindow and DamageMeter.windowDataList then
        DamageMeter:ForEachSessionWindow(function(f) meters=meters+1; skin(f,"DamageMeter:"..meters) end)
    end
    if DamageMeter then skin(DamageMeter,"DamageMeter") end
    -- Some clients expose named windows before the session list exists.
    for i=1,5 do skin(_G["DamageMeterSessionWindow"..i],meters==0 and "DamageMeter:"..i or nil) end
    skin(DamageMeterSourceWindow)
end
function S:Refresh()
    if not FS.initialized or not FS.db or InCombatLockdown() then return end
    self:Bars(); self:Units(); self:Minimap(); self:Chat(); self:Meter()
    FS.Layout:AvoidMeterOverlap()
    if FS.NativeWindows then FS.NativeWindows:Refresh() end
    if FS.WindowManager then FS.WindowManager:UpdateExperience() end
end
local discoveryKinds={"native","chat","meter"}
local visitFrame
local function visitChildren(state,depth,...)
    for i=1,select("#",...) do
        local child=select(i,...)
        visitFrame(state,child,depth)
    end
end
visitFrame=function(state,frame,depth)
    if not frame or state.seen[frame] or frame.fsSuiteStyle or (frame.IsForbidden and frame:IsForbidden()) then return end
    state.seen[frame]=true
    local index=state.count+1
    state.count=index
    local shown=frame:IsShown()
    if state.frames[index]~=frame or state.shown[index]~=shown then
        state.changed=true
        state.frames[index]=frame
        state.shown[index]=shown
    end
    if shown and depth>0 and frame.GetChildren then visitChildren(state,depth-1,frame:GetChildren()) end
end
local function updateStructure(state,kind)
    local previousCount=state.count
    state.count=0
    state.changed=false
    if kind=="native" then
        if FS.NativeWindows then
            for _,definition in ipairs(FS.NativeWindows.definitions) do
                if not FS.Layout:IsExternallyManaged(definition[1]) then
                    visitFrame(state,_G[definition[1]],3)
                end
            end
        end
    elseif kind=="chat" then
        for i=1,NUM_CHAT_WINDOWS or 10 do
            local name="ChatFrame"..i
            visitFrame(state,_G[name],1)
            visitFrame(state,_G[name.."Tab"],1)
            visitFrame(state,_G[name.."EditBox"],1)
        end
    else
        visitFrame(state,DamageMeter,3)
        visitFrame(state,DamageMeterSourceWindow,3)
        for i=1,5 do visitFrame(state,_G["DamageMeterSessionWindow"..i],3) end
    end
    for frame in pairs(state.seen) do state.seen[frame]=nil end
    for i=state.count+1,previousCount do
        state.frames[i]=nil
        state.shown[i]=nil
    end
    return state.changed or state.count~=previousCount
end
function S:Discover()
    if not FS.initialized or not FS.db or InCombatLockdown() then return end
    self.discovery=self.discovery or {}
    for _,kind in ipairs(discoveryKinds) do
        local state=self.discovery[kind]
        local first=not state
        if first then
            state={frames=setmetatable({},{__mode="v"}),shown={},seen={},count=0}
            self.discovery[kind]=state
        end
        if updateStructure(state,kind) or first then
            if kind=="native" and FS.NativeWindows then FS.NativeWindows:Refresh()
            elseif kind=="chat" then self:Chat()
            elseif kind=="meter" then self:Meter() end
            updateStructure(state,kind)
        end
    end
end
local events=CreateFrame("Frame"); S.events=events
for _,event in ipairs({"PLAYER_ENTERING_WORLD","ADDON_LOADED","PLAYER_REGEN_ENABLED","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA"}) do FS:RegisterClientEvent(events,event) end
events:SetScript("OnEvent",function(_,event)
    -- ADDON_LOADED can reach this frame before Core initializes saved settings.
    if not FS.initialized or not FS.db then return end
    if event=="PLAYER_ENTERING_WORLD" then S:Refresh()
    elseif event=="ZONE_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" then if not InCombatLockdown() and FS.db then S:Minimap() end
    else S:Discover(); if S.MinimapHeaderControls then S:MinimapHeaderControls(FS:IsModuleEnabled("Map")) end end
end)
local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
    elapsed=elapsed+dt; if elapsed<1 then return end; elapsed=0
    if not FS.initialized or not FS.db then return end
    S:UpdateClock(); S:Discover(); FS.Layout:AvoidMeterOverlap()
end)
