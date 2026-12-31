local _,FS=...
local S,C,H=FS.Style,FS.modules.Chat,FS.HUD
local tabText={.95,.94,1}
local muted={.72,.72,.81}
local fonts=setmetatable({},{__mode="k"})
local tabs=setmetatable({},{__mode="k"})
local boxes=setmetatable({},{__mode="k"})
local pieces={"Background","TopLeftTexture","TopRightTexture","BottomLeftTexture","BottomRightTexture",
    "TopTexture","BottomTexture","LeftTexture","RightTexture"}
local inputArt={"Left","Middle","Right","FocusLeft","FocusMid","FocusRight"}
local function allowed(frame)
    local kind=type(frame)
    return (kind=="table" or kind=="userdata") and not (frame.IsForbidden and frame:IsForbidden())
        and not (frame.IsProtected and frame:IsProtected())
end
local function decorate(plate)
    local t=plate:CreateTexture(nil,"ARTWORK")
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    return t
end
local function paint(plate,bg,alpha,bd)
    plate:SetBackdropColor(bg[1],bg[2],bg[3],alpha)
    plate:SetBackdropBorderColor(bd[1],bd[2],bd[3],bd==C.colors.None and 0 or .96)
end
local function strip(owner,active)
    if not allowed(owner) then return end
    for _,r in ipairs({owner:GetRegions()}) do
        if allowed(r) and not r.fsSuiteStyle and r:GetObjectType()=="Texture" and r~=owner.Flash and r~=owner.Glow
            and r~=owner.Icon and r~=owner.icon and r~=owner.Alert and r~=owner.HighlightText then
            local name=(r:GetName() or ""):lower()
            if not name:find("flash",1,true) and not name:find("alert",1,true) and not name:find("unread",1,true) then
                FS.NativeWindows:Art(r,active)
            end
        end
    end
end
-- Styling never reads chat messages. The native frame keeps its links, history,
-- per-channel text colors, tab click targets and edit focus.
local function font(region,active,size,flags,tab)
    if not allowed(region) or not region.GetFont or not region.SetFont then return end
    local saved=fonts[region]
    if not active then
        if saved then
            FS:ReleaseFont(region)
            if saved.font[1] then region:SetFont(unpack(saved.font)) end
            if saved.tint then region:SetTextColor(unpack(saved.tint)) end
            fonts[region]=nil
        end
        return
    end
    if not saved then
        saved={font={region:GetFont()}}
        if tab and region.GetTextColor then
            local r,g,b,a=region:GetTextColor()
            if H:Safe(r) and H:Safe(g) and H:Safe(b) and H:Safe(a) and r and g and b then saved.tint={r,g,b,a or 1} end
        end
        fonts[region]=saved
    end
    FS:ApplyFont(region,size,flags)
    if tab then
        -- Tab labels have a fixed-height hit box set by the game.
        local face,height,outline=region:GetFont()
        if face and FS.Tools:Number(height) and height>13 then
            FS:ReleaseFont(region)
            region:SetFont(face,13,outline)
        end
    end
end
local function paintTab(t)
    if not t.active then return end
    local p=t.palette
    local selected=SELECTED_CHAT_FRAME==t.frame or (not SELECTED_CHAT_FRAME and t.first)
    local hot=selected or t.hover
    paint(t.plate,hot and p.selected or p.card,t.opacity,t.border)
    local stripe=t.plate.fsChatStripe
    stripe:SetColorTexture(t.accent[1],t.accent[2],t.accent[3],selected and 1 or .45)
    stripe:SetShown(hot and true or false)
    local label=t.label
    if label and fonts[label] and fonts[label].tint then label:SetTextColor(unpack(hot and tabText or muted)) end
end
local function refreshTabs()
    if InCombatLockdown() then C.pendingChat=true; return end
    for owner,t in pairs(tabs) do if allowed(owner) then paintTab(t) end end
end
-- Native dock changes can also come from opening whispers or keyboard input.
S.RefreshChatTabs=refreshTabs
local function hoverTab(tab,active)
    local t=tabs[tab]
    if not t.active then return end
    t.hover=active
    if InCombatLockdown() then C.pendingChat=true; return end
    paintTab(t)
end
local function paintBox(state)
    if not state.active then return end
    local p=state.palette
    local bd=state.focused and state.border~=C.colors.None and state.accent or state.border
    paint(state.plate,state.focused and p.card or p.slot,state.opacity,bd)
    local c=state.accent
    state.plate.fsChatStripe:SetColorTexture(c[1],c[2],c[3],state.focused and 1 or .4)
end
local function focusBox(box,focus)
    local state=boxes[box]
    if not state.active then return end
    if InCombatLockdown() then C.pendingChat=true; return end
    state.focused=focus
    paintBox(state)
end
local function styleTab(tab,frame,index,active,p,bd,accent,opacity,flags)
    local state=tabs[tab]
    if not active and not (state and state.active) then return end
    if not state then
        local plate=S:Plate(tab)
        plate:ClearAllPoints(); plate:SetAllPoints(tab)
        local line=decorate(plate); plate.fsChatStripe=line
        line:SetPoint("BOTTOMLEFT",2,1); line:SetPoint("BOTTOMRIGHT",-2,1); line:SetHeight(2)
        state={plate=plate}; tabs[tab]=state
        tab:HookScript("OnEnter",function(b) hoverTab(b,true) end)
        tab:HookScript("OnLeave",function(b) hoverTab(b,false) end)
        if not tab.HasScript or tab:HasScript("PostClick") then tab:HookScript("PostClick",refreshTabs) end
        frame:HookScript("OnShow",refreshTabs)
    end
    if not active then state.hover=false end
    state.frame,state.first,state.active=frame,index==1,active
    state.palette,state.border,state.accent,state.opacity=p,bd,accent,opacity
    state.plate:SetShown(active)
    strip(tab,active)
    local label=tab.Text or (tab.GetFontString and tab:GetFontString()) or _G["ChatFrame"..index.."TabText"]
    if not label then
        for _,r in ipairs({tab:GetRegions()}) do if r:GetObjectType()=="FontString" then label=r; break end end
    end
    if state.label and state.label~=label then font(state.label,false) end
    state.label=label
    font(label,active,12,flags,true)
    paintTab(state)
end
local function styleInput(box,name,active,p,bd,accent,opacity,size,flags)
    local state=boxes[box]
    if not active and not (state and state.active) then return end
    if not state then
        local plate=S:Plate(box)
        plate:ClearAllPoints(); plate:SetAllPoints(box)
        local line=decorate(plate); plate.fsChatStripe=line
        line:SetPoint("TOPLEFT",1,-3); line:SetPoint("BOTTOMLEFT",1,3); line:SetWidth(2)
        state={plate=plate}; boxes[box]=state
        box:HookScript("OnEditFocusGained",function(b) focusBox(b,true) end)
        box:HookScript("OnEditFocusLost",function(b) focusBox(b,false) end)
    end
    state.active,state.focused=active,FS.Tools:Call(box.HasFocus,box)
    state.palette,state.border,state.accent,state.opacity=p,bd,accent,opacity
    state.plate:SetShown(active)
    -- Preserve the caret, selection highlight and any embedded chat icons.
    for _,r in ipairs({box:GetRegions()}) do
        if allowed(r) and r:GetObjectType()=="Texture" and not r.fsSuiteStyle then
            local layer=r.GetDrawLayer and r:GetDrawLayer()
            if layer=="BACKGROUND" or layer=="BORDER" then FS.NativeWindows:Art(r,active) end
        elseif r:GetObjectType()=="FontString" then font(r,active,size,flags) end
    end
    for _,key in ipairs(inputArt) do
        local r=box[key] or _G[name.."EditBox"..key]
        if allowed(r) then FS.NativeWindows:Art(r,active) end
    end
    font(box,active,size,flags)
    paintBox(state)
end
function S:Chat()
    if not FS.NativeWindows or not FS.db then return end
    if InCombatLockdown() then C.pendingChat=true; return end
    C.pendingChat=false
    local enabled=FS:IsModuleEnabled("Chat")
    if not enabled and not self.chatActive then return end
    self.chatActive=enabled
    local data=C:Data()
    local panels=enabled and data.styleWindow
    local p=FS.Themes:Palette()
    local bd=C.colors[data.borderColor] or p.border
    local accent=(bd==p.border or bd==C.colors.None) and p.accent or bd
    local opacity=data.backgroundOpacity
    local flags=data.outline and "OUTLINE" or ""
    for i=1,(NUM_CHAT_WINDOWS or 10) do
        local name="ChatFrame"..i
        local frame=_G[name]
        if allowed(frame) then
            local plate=self.plates[frame]
            if panels or (plate and plate.fsChatActive) then
                plate=plate or self:Plate(frame)
                plate.fsChatActive=panels
                local right=self:ChatScrollBar(frame,panels,accent,opacity,bd)
                plate:SetShown(panels)
                if panels then
                    plate:ClearAllPoints(); plate:SetPoint("TOPLEFT",frame,"TOPLEFT",-6,5)
                    plate:SetPoint("BOTTOMRIGHT",frame,"BOTTOMRIGHT",right,-5)
                    paint(plate,p.surface,opacity,bd)
                    if not plate.fsChatRail then
                        local rail=decorate(plate); plate.fsChatRail=rail
                        rail:SetPoint("TOPLEFT",1,-1); rail:SetPoint("BOTTOMLEFT",1,1); rail:SetWidth(2)
                    end
                    plate.fsChatRail:SetColorTexture(accent[1],accent[2],accent[3],opacity*.48)
                    plate.fsChatRail:SetShown(bd~=C.colors.None)
                end
                for _,key in ipairs(pieces) do
                    local t=frame[key] or _G[name..key]
                    if allowed(t) and t.GetObjectType and t:GetObjectType()=="Texture" then FS.NativeWindows:Art(t,panels) end
                end
            end
            font(frame,enabled,data.fontSize,flags)
            C:FrameOptions(frame,enabled)
            local tab=frame.Tab or _G[name.."Tab"]
            if allowed(tab) then styleTab(tab,frame,i,enabled and data.styleTabs,p,bd,accent,opacity,flags) end
            local box=frame.editBox or frame.EditBox or _G[name.."EditBox"]
            if allowed(box) then styleInput(box,name,enabled and data.styleInput,p,bd,accent,opacity,data.fontSize,flags) end
        end
    end
    self:ChatButtons(enabled and data.styleButtons,bd,opacity)
end
local chatIcons={Speaker="Speaker",Social="Users",Chat="ChatDots"}
function S:ChatButtonIcon(button,kind)
    local f=CreateFrame("Frame",nil,button)
    f.fsSuiteStyle=true; f.ignoreInLayout=true; f:EnableMouse(false)
    local size=kind=="Social" and 14 or 21
    f:SetSize(size,size)
    if kind=="Social" then f:SetPoint("TOP",button,"TOP",0,-2) else f:SetPoint("CENTER") end
    f:SetFrameLevel(button:GetFrameLevel()+1)
    f.texture=FS.Eclipse:Icon(f,chatIcons[kind],size)
    f.texture:SetPoint("CENTER")
    return f
end
function S:ChatButtons(enabled,color,opacity)
    if InCombatLockdown() or not FS.NativeWindows then return end
    local p=FS.Themes:Palette()
    local N=FS.NativeWindows; self.chatButtons=self.chatButtons or setmetatable({},{__mode="k"})
    for _,definition in ipairs({{"QuickJoinToastButton","Social"},{"ChatFrameChannelButton","Speaker"},{"ChatFrameMenuButton","Chat"}}) do
        local button=_G[definition[1]]
        if button and not (button.IsForbidden and button:IsForbidden()) and not (button.IsProtected and button:IsProtected())
            and not N.plainControls[button] then
            local state=self.chatButtons[button]
            if enabled or (state and state.active) then
                if not state then state={icon=self:ChatButtonIcon(button,definition[2])}; self.chatButtons[button]=state end
                state.active=enabled
                N:Control(button,enabled)
                local control=N.controls[button]
                FS.Eclipse:TintIcon(state.icon.texture,p.accent)
                local usable=not button.IsEnabled or button:IsEnabled()
                if control then paint(control.plate,usable and p.card or p.slot,opacity,color) end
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
                    if not allowed(frame) or depth>2 or frame.fsSuiteStyle then return end
                    for _,r in ipairs(frame.GetRegions and {frame:GetRegions()} or {}) do if r:GetObjectType()=="Texture" and not r.fsSuiteStyle then N:Art(r,enabled) end end
                    for _,child in ipairs(frame.GetChildren and {frame:GetChildren()} or {}) do border(child,depth+1) end
                end
                border(button.NineSlice,0)
            end
        end
    end
end
local thumbs=setmetatable({},{__mode="k"})
local function scrollThumb(bar,thumb,enabled,accent)
    local fill=thumbs[thumb]
    if not fill then
        if not enabled then return end
        local texture=thumb:GetObjectType()=="Texture"
        fill=decorate(texture and bar or thumb); thumbs[thumb]=fill
        fill:SetPoint("TOP",thumb,"TOP"); fill:SetPoint("BOTTOM",thumb,"BOTTOM"); fill:SetWidth(4)
    end
    fill:SetColorTexture(accent[1],accent[2],accent[3],.95)
    fill:SetShown(enabled and thumb:IsShown())
end
function S:ChatScrollBar(frame,enabled,accent,opacity,border)
    local name=frame:GetName() or ""
    local bar=frame.ScrollBar or frame.scrollBar or _G[name.."ScrollBar"]
    local bottom=frame.ScrollToBottomButton or _G[name.."ScrollToBottomButton"]
    local p,N=FS.Themes:Palette(),FS.NativeWindows
    local right=6
    local function include(control)
        if not enabled then return end
        local edge=FS.Tools:Call(control.GetRight,control)
        local textEdge=FS.Tools:Call(frame.GetRight,frame)
        if FS.Tools:Number(edge) and FS.Tools:Number(textEdge) then right=math.max(right,edge-textEdge+5)
        elseif control==bar then
            local width=FS.Tools:Call(control.GetWidth,control)
            if FS.Tools:Number(width) then right=math.max(right,width+8) end
        end
    end
    local function arrow(button,glyph)
        if not allowed(button) then return end
        N:Control(button,enabled,glyph)
        local state=N.controls[button]
        if state then
            strip(button,enabled)
            paint(state.plate,p.card,opacity,border)
        end
        include(button)
    end
    if allowed(bar) then
        local track=bar.Track
        if not allowed(track) or not track.GetFrameLevel then track=bar end
        strip(bar,enabled)
        if track~=bar then strip(track,enabled) end
        local plate=self:Plate(track)
        plate:ClearAllPoints(); plate:SetAllPoints(track); plate:SetShown(enabled)
        paint(plate,p.sidebar,opacity,C.colors.None)
        arrow(bar.Back or bar.ScrollUpButton or _G[name.."ScrollBarScrollUpButton"],"^")
        arrow(bar.Forward or bar.ScrollDownButton or _G[name.."ScrollBarScrollDownButton"],"v")
        local thumb=track.Thumb or bar.Thumb or (bar.GetThumbTexture and bar:GetThumbTexture())
        if allowed(thumb) then
            if thumb:GetObjectType()=="Texture" then N:Art(thumb,enabled)
            else strip(thumb,enabled) end
            scrollThumb(bar,thumb,enabled,accent)
        end
        include(bar)
    end
    arrow(bottom,"v")
    return right
end
