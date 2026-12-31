local _,FS=...
local A,H=FS.modules.ActionBars,FS.HUD
A.styles={"Minimal","Floating","Compact dock","Gold & cyan"}
A.art={Minimal="Minimal",Floating="Floating",["Compact dock"]="Dock",["Gold & cyan"]="Gold"}
local path=H.eclipseArt
-- Plate, empty slot and visible rim are siblings under UIParent. Only the
-- slot paints the card surface. Its separate rim disappears with the button.
local function layer(frame,level)
    local t=frame:CreateTexture(nil,"BACKGROUND",nil,level)
    t.ignoreInLayout=true; t.fsSuiteStyle=true; t:SetAllPoints()
    return t
end
local function surface(frame,c,alpha,level)
    if not frame.fsSurface then frame.fsSurface=layer(frame,level) end
    frame.fsSurface:SetColorTexture(c[1],c[2],c[3],alpha)
end
function A:StyleTile(tile,style,background,previewIndex)
    tile.ignoreInLayout=true; tile.fsThemeTransparent=true
    local palette=FS.Themes:Palette(previewIndex)
    if tile.fsTileStyle==style and tile.fsTilePalette==palette then return end
    tile.fsTilePalette=palette
    if not tile.styleTexture then
        tile:SetBackdrop(nil)
        tile.styleTexture=layer(tile,background and -2 or -1)
    end
    if tile.fsTileStyle~=style then
        tile.styleTexture:SetTexture(path.."Tile-"..(self.art[style] or "Minimal")..".png")
        tile.fsTileStyle=style
    end
    -- Installer tiles are single layers, real empty slots have a quieter rim.
    local inactive=background and tile.fsActionDecoration
    if background then surface(tile,palette.card,1,-3) end
    local c=inactive and palette.border or style=="Gold & cyan" and palette.secondary or palette.accent
    tile.styleTexture:SetVertexColor(c[1],c[2],c[3],inactive and 1 or style=="Minimal" and .63 or .9)
    tile.styleTexture:Show()
end
function A:StyleTray(plate,style,enabled,previewIndex)
    if not plate then return end
    plate.ignoreInLayout=true; plate.fsThemeTransparent=true
    local palette=FS.Themes:Palette(previewIndex)
    if not plate.styleTexture then
        plate:SetBackdrop(nil)
        plate.styleTexture=layer(plate,-4)
    end
    if plate.fsTrayStyle~=style then
        plate.styleTexture:SetTexture(path.."Tray-"..(style=="Compact dock" and "Dock" or "Minimal")..".png")
        plate.fsTrayStyle=style
    end
    local w,h=plate:GetWidth(),plate:GetHeight()
    local vertical=H:Safe(w) and H:Safe(h) and h>w
    if plate.fsTrayVertical~=vertical then
        if vertical then plate.styleTexture:SetTexCoord(0,1,1,1,0,0,1,0)
        else plate.styleTexture:SetTexCoord(0,1,0,1) end
        plate.fsTrayVertical=vertical
    end
    local dock=style=="Compact dock"
    surface(plate,palette.surface,dock and .98 or .88,-5)
    local c=dock and palette.accent or palette.border
    plate.styleTexture:SetVertexColor(c[1],c[2],c[3],dock and .65 or 1)
    self:SetDecorationShown(plate,enabled and style~="Floating" and style~="Gold & cyan")
end

-- Reuse the client's highlight and countdown. Never hook button mouse events,
-- read spell timings, create a second swipe or change countdown visibility.
local function usable(region)
    local kind=type(region)
    return (kind=="table" or kind=="userdata") and not (region.IsForbidden and region:IsForbidden())
end
local function savedColor(region,getter)
    if not getter then return end
    local r,g,b,a=getter(region)
    if H:Safe(r) and H:Safe(g) and H:Safe(b) and H:Safe(a) and r and g and b then return {r,g,b,a or 1} end
end
local function restoreFeedback(state)
    local saved=state.feedback
    if not saved then return end
    if saved.tint and usable(saved.hover) then saved.hover:SetVertexColor(unpack(saved.tint)) end
    if usable(saved.cooldown) then
        if saved.edge~=nil then saved.cooldown:SetDrawEdge(saved.edge) end
        if saved.scale then saved.cooldown:SetEdgeScale(saved.scale) end
        if saved.font and usable(saved.label) then
            saved.label:SetFont(unpack(saved.font))
            saved.label:SetTextColor(unpack(saved.color))
        end
    end
    state.feedback=nil
end
local function countdown(cd)
    if cd.GetCountdownFontString then
        local label=cd:GetCountdownFontString()
        if label then return label end
    end
    if cd.GetRegions then
        for _,region in ipairs({cd:GetRegions()}) do
            if region.GetObjectType and region:GetObjectType()=="FontString" then return region end
        end
    end
end
local function saveCooldown(saved,cd)
    if cd.GetDrawEdge and cd.SetDrawEdge then
        local edge=cd:GetDrawEdge()
        if H:Safe(edge) and type(edge)=="boolean" then saved.edge=edge end
    end
    if cd.GetEdgeScale and cd.SetEdgeScale then
        local scale=cd:GetEdgeScale()
        if H:Safe(scale) and type(scale)=="number" then saved.scale=scale end
    end
    local label=countdown(cd)
    if usable(label) and label.GetFont and label.SetFont and label.SetTextColor then
        local color=savedColor(label,label.GetTextColor)
        local font,size,flags=label:GetFont()
        if color and H:Safe(font) and H:Safe(size) and H:Safe(flags) and font and size then
            saved.label,saved.color,saved.font=label,color,{font,size,flags}
        end
    end
end
function A:StyleFeedback(state,enabled,palette)
    local b=state.button
    if InCombatLockdown() then self.pending=true; return end
    if not enabled or not usable(b) then restoreFeedback(state); return end
    local hover=(b.GetHighlightTexture and b:GetHighlightTexture()) or b.HighlightTexture or b.Highlight
    local cd=b.cooldown or b.Cooldown or (b:GetName() and _G[b:GetName().."Cooldown"])
    if not usable(hover) then hover=nil end
    if not usable(cd) then cd=nil end
    local saved=state.feedback
    if saved and (saved.hover~=hover or saved.cooldown~=cd) then restoreFeedback(state); saved=nil end
    if not saved then
        if not hover and not cd then return end
        saved={hover=hover,cooldown=cd}; state.feedback=saved
        if hover and hover.SetVertexColor then saved.tint=savedColor(hover,hover.GetVertexColor) end
        if cd then saveCooldown(saved,cd) end
        if saved.edge==false then cd:SetDrawEdge(true) end
        if saved.scale then cd:SetEdgeScale(.78) end
        if saved.font then saved.label:SetFont(FS.boldFont or FS.font,saved.font[2],"OUTLINE") end
    end
    if saved.palette==palette then return end
    saved.palette=palette
    local a=palette.accent
    if saved.tint then hover:SetVertexColor(a[1],a[2],a[3],saved.tint[4]*.6) end
    if saved.font then
        -- Mix the suite accent with white for readability on bright spell art.
        saved.label:SetTextColor(.58+.42*a[1],.58+.42*a[2],.58+.42*a[3],saved.color[4])
    end
end
function A:StyleIcon(icon,owner,style,enabled,state)
    if not icon then return end
    if not enabled then
        if state and state.iconStyle then H:RestorePoints(icon,state.iconPoints); state.iconStyle=nil end
        return
    end
    local inset=style=="Gold & cyan" and 6 or style=="Floating" and 4 or style=="Compact dock" and 3 or 2
    -- Texture anchors are decorative; native secure button geometry stays intact.
    if not state or state.iconStyle~=style then
        icon:ClearAllPoints(); icon:SetPoint("TOPLEFT",owner,"TOPLEFT",inset,-inset)
        icon:SetPoint("BOTTOMRIGHT",owner,"BOTTOMRIGHT",-inset,style=="Gold & cyan" and inset+2 or inset)
        if state then state.iconStyle=style end
    end
    icon:SetTexCoord(.07,.93,.07,.93)
end
local function anchorTile(tile,button,inset)
    if tile.fsInset==inset then return end
    tile:ClearAllPoints(); tile:SetPoint("TOPLEFT",button,"TOPLEFT",inset,-inset)
    tile:SetPoint("BOTTOMRIGHT",button,"BOTTOMRIGHT",-inset,inset); tile.fsInset=inset
end
function A:ApplyAppearance()
    if not FS.Style or not FS.db or not self.active or not FS:IsModuleEnabled("ActionBars") then return end
    if InCombatLockdown() then self.pending=true; return end
    local enabled=FS:IsModuleEnabled("ActionBars"); local style=FS.db.actionBars.style
    local palette=FS.Themes:Palette()
    for _,name in ipairs({"MainActionBar","MainMenuBar","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight","MultiBar5","MultiBar6","MultiBar7","StanceBar","PetActionBar","PossessActionBar"}) do
        local bar=_G[name]; if bar and not (name=="MainMenuBar" and MainActionBar) then self:StyleTray(FS.Style:Plate(bar),style,enabled) end
    end
    local inset=style=="Floating" and 2 or 0
    for _,state in pairs(self.buttons) do
        if state.owned and usable(state.button) then
            self:StyleTile(state.border,style,false)
            anchorTile(state.border,state.button,inset)
            if state.slot then
                self:StyleTile(state.slot,style,true)
                anchorTile(state.slot,state.button,inset)
            end
            self:StyleIcon(state.icon,state.button,style,enabled,state)
            self:StyleFeedback(state,enabled,palette)
        end
    end
    for _,state in pairs(self.bagSkins or {}) do self:StyleTile(state.border,style,false) end
    local bags=BagsBar or MainMenuBarBagButtons
    if bags then self:StyleTray(FS.Style:Plate(bags),style,enabled) end
end
