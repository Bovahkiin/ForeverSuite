local _,FS=...
local S,H,T=FS.Style,FS.HUD,FS.Tools
-- A session owns all combat data. Decorations never inspect a bar value,
-- a name, a spell, or a ranking from the native meter.
local records=setmetatable({},{__mode="k"})
local hooked=setmetatable({},{__mode="k"})
local controls={DamageMeterTypeDropdown="Chevron",MinimizeButton="Minus",SettingsDropdown="Sliders",SessionDropdown=false,CloseButton="Close"}
local ink={.956,.947,1}
local function available(r)
    return H:Safe(r) and (type(r)=="table" or type(r)=="userdata") and not (r.IsForbidden and r:IsForbidden())
end
local function remember(r)
    local s=records[r]
    if not s then s={}; records[r]=s end
    return s
end
local function hideArt(r)
    if not available(r) or not r.GetAlpha or r.fsSuiteStyle then return end
    local s=remember(r)
    if s.alpha==nil then s.alpha=T:Call(r.GetAlpha,r) end
    if s.alpha~=nil then r:SetAlpha(0) end
end
local function part(f,layer,order)
    local r=f:CreateTexture(nil,layer,nil,order)
    r.fsSuiteStyle=true; r.ignoreInLayout=true
    return r
end
local function fill(t,c,opacity)
    t:SetColorTexture(c[1],c[2],c[3],opacity or 1)
    t:Show()
end
local function label(r,c,bold)
    if not available(r) or not r.GetFont or not r.GetTextColor then return end
    local s=remember(r)
    if not s.font then
        local face,size,flags=T:Call(r.GetFont,r)
        local red,green,blue,a=T:Call(r.GetTextColor,r)
        if not face or not size or not red then return end
        s.font={face,size,flags or ""}; s.text={red,green,blue,a or 1}
        s.face,s.module=r.fsFace,r.fsFontModule
        r.fsFace=bold and FS.boldFont or FS.font
        r.fsFontModule="Combat"
    end
    FS:ApplyFont(r,s.font[2],"OUTLINE")
    r:SetTextColor(c[1],c[2],c[3],s.text[4])
end
local function restore()
    for r,s in pairs(records) do
        if available(r) then
            if s.alpha~=nil then r:SetAlpha(s.alpha); s.alpha=nil end
            if s.font then
                FS:ReleaseFont(r)
                r:SetFont(unpack(s.font)); r:SetTextColor(unpack(s.text))
                r.fsFace,r.fsFontModule=s.face,s.module
                s.font,s.text=nil,nil
            end
            if s.atlas then r:SetAtlas(s.atlas)
            elseif s.file then r:SetTexture(s.file) end
            if s.coords then r:SetTexCoord(unpack(s.coords)) end
            s.file,s.atlas,s.coords=nil,nil,nil
            if s.plate then s.plate:Hide() end
            if s.parts then for _,piece in ipairs(s.parts) do piece:Hide() end end
            s.palette=nil
        end
    end
end
-- Replace the art on the existing texture. The client keeps its vertex
-- color, value range, fill direction, interpolation and tooltip handlers.
local function barArt(bar)
    local r=bar:GetStatusBarTexture()
    if not available(r) or not r.SetTexture then return end
    local s=remember(r)
    if not s.atlas and not s.file then
        s.atlas=T:Call(r.GetAtlas,r)
        s.file=T:Call(r.GetTexture,r)
        if not s.atlas and not s.file then return end
        local coords={T:Call(r.GetTexCoord,r)}
        if #coords==4 or #coords==8 then s.coords=coords end
    end
    r:SetTexture(H.eclipseBar)
    if s.coords then r:SetTexCoord(0,1,0,1) end
end
local function paintBar(bar,personal,p)
    if not available(bar) or not bar.GetStatusBarTexture or bar.fsSuiteStyle then return end
    if InCombatLockdown() and bar.IsProtected and bar:IsProtected() then S.meterPending=true; return end
    local s=remember(bar)
    if not s.parts then
        s.track=part(bar,"BACKGROUND",5); s.track:SetAllPoints()
        s.rail=part(bar,"ARTWORK",4); s.rail:SetPoint("TOPLEFT"); s.rail:SetPoint("BOTTOMLEFT")
        s.rule=part(bar,"ARTWORK",4); s.rule:SetHeight(1)
        s.rule:SetPoint("BOTTOMLEFT"); s.rule:SetPoint("BOTTOMRIGHT")
        s.parts={s.track,s.rail,s.rule}
    end
    hideArt(bar.Background); hideArt(bar.BackgroundEdge)
    barArt(bar)
    fill(s.track,personal and p.selected or p.card,.93)
    fill(s.rail,personal and p.secondary or p.accent,personal and 1 or .75)
    s.rail:SetWidth(personal and 3 or 2)
    fill(s.rule,p.sidebar,.95)
    label(bar.Name,ink,false); label(bar.Value,personal and p.secondary or ink,true)
    s.palette=p
end
local function iconFrame(r,p)
    if not available(r) or not r.CreateTexture then return end
    local s=remember(r)
    if not s.parts then
        s.line=part(r,"OVERLAY",4)
        s.line:SetHeight(2); s.line:SetPoint("BOTTOMLEFT"); s.line:SetPoint("BOTTOMRIGHT")
        s.parts={s.line}
    end
    fill(s.line,p.accent,.94)
end
local function paintEntry(row,p,personal)
    if not available(row) or not available(row.StatusBar) then return end
    if InCombatLockdown() and ((row.IsProtected and row:IsProtected()) or
        (row.StatusBar.IsProtected and row.StatusBar:IsProtected())) then S.meterPending=true; return end
    paintBar(row.StatusBar,personal,p)
    iconFrame(row.Icon,p)
end
local function setupEntry(window,row)
    if not S.meterActive or not available(window) or not available(row) or not available(row.StatusBar) then return end
    local container=window.MinimizeContainer or window
    if not available(container) then return end
    local state=row.StatusBar and records[row.StatusBar]
    local p=FS.Themes:Palette()
    if not state or state.palette~=p then paintEntry(row,p,row==container.LocalPlayerEntry) end
end
local function button(b,glyph,p)
    if not available(b) or not b.CreateTexture then return end
    local s=remember(b)
    if not s.parts then
        s.base=part(b,"BACKGROUND",-3); s.base:SetAllPoints()
        s.hot=part(b,"HIGHLIGHT",1); s.hot:SetAllPoints()
        s.parts={s.base,s.hot}
        if glyph then
            s.icon=FS.Eclipse:Icon(b,glyph,15)
            s.icon.fsSuiteStyle=true; s.icon.ignoreInLayout=true
            local anchor=glyph=="Chevron" and b.Arrow or b
            s.icon:SetPoint("CENTER",anchor,"CENTER")
            if glyph=="Chevron" then s.icon:SetTexCoord(0,1,1,1,0,0,1,0) end
            s.parts[3]=s.icon
        end
    end
    hideArt(b.NineSlice)
    if b.GetRegions then
        for _,r in ipairs({b:GetRegions()}) do
            if available(r) and not r.fsSuiteStyle and r.GetObjectType and r:GetObjectType()=="Texture" then hideArt(r) end
        end
    end
    fill(s.base,glyph and p.card or p.selected,.97); fill(s.hot,p.accent,.18)
    if s.icon then s.icon:SetVertexColor(unpack(p.accent)); s.icon:Show() end
    label(b.TypeName,ink,true); label(b.SessionName,p.accent,true)
end
local function minimize(f,collapsed)
    local s=records[f.MinimizeButton]
    if not S.meterActive or not s or not available(s.icon) or not H:Safe(collapsed) then return end
    if InCombatLockdown() and f.MinimizeButton.IsProtected and f.MinimizeButton:IsProtected() then S.meterPending=true; return end
    local expanded=not collapsed
    if s.expanded==expanded then return end
    s.expanded=expanded
    s.icon:SetTexture("Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"..(expanded and "Minus" or "Plus")..".png")
end
local function header(f,p)
    local h=f.Header
    if not available(h) then return end
    if h.GetObjectType and h:GetObjectType()=="Texture" then hideArt(h) end
    local s=remember(f)
    if not s.parts then
        s.head=part(f,"BACKGROUND",-2); s.head:SetAllPoints(h)
        s.edge=part(f,"BACKGROUND",1)
        s.edge:SetPoint("BOTTOMLEFT",h,"BOTTOMLEFT"); s.edge:SetPoint("BOTTOMRIGHT",h,"BOTTOMRIGHT"); s.edge:SetHeight(1)
        s.parts={s.head,s.edge}
        if f.SessionTimer then
            s.timer=part(f,"BACKGROUND",0)
            s.timer:SetPoint("TOPLEFT",f.SessionTimer,"TOPLEFT",-2,3)
            s.timer:SetPoint("BOTTOMRIGHT",f.SessionTimer,"BOTTOMRIGHT",2,-3)
            s.parts[3]=s.timer
        end
    end
    fill(s.head,p.headerTop); fill(s.edge,p.accent,.85)
    if s.timer then fill(s.timer,p.sidebar,.96) end
    label(f.SessionTimer,p.secondary,true)
    label(f.TypeName,ink,true); label(f.SessionName,p.accent,true)
end
local function shell(container,p)
    local s=remember(container)
    if not s.plate then
        local plate=CreateFrame("Frame",nil,container,"BackdropTemplate")
        plate.fsSuiteStyle=true; plate.ignoreInLayout=true; plate.fsThemeTransparent=true
        plate:EnableMouse(false); plate:SetFrameLevel(math.max(0,container:GetFrameLevel()-1))
        plate:SetPoint("TOPLEFT",-3,3); plate:SetPoint("BOTTOMRIGHT",3,-3)
        plate:SetBackdrop({bgFile=H.texture,edgeFile=H.texture,edgeSize=1})
        s.plate=plate
    end
    local c=p.surface
    s.plate:SetBackdropColor(c[1],c[2],c[3],.95)
    s.plate:SetBackdropBorderColor(unpack(p.border)); s.plate:Show()
    hideArt(container.Background); hideArt(container.NineSlice); hideArt(container.Border)
    label(container.NotActive,p.secondary,false)
end
-- Walk the existing scroll rows on structural changes only. New pooled
-- entries can arrive in combat, so also subscribe to their setup callback.
local function walk(frame,p,depth,localRow,source)
    if depth>8 or not available(frame) or frame.fsSuiteStyle or frame==source then return end
    if frame.GetObjectType and frame:GetObjectType()=="StatusBar" then
        paintBar(frame,false,p); return
    elseif frame.StatusBar and frame.StatusBar.GetStatusBarTexture then
        paintEntry(frame,p,frame==localRow); return
    end
    if frame.GetChildren then
        for _,child in ipairs({frame:GetChildren()}) do walk(child,p,depth+1,localRow,source) end
    end
end
local function window(f,p,seen)
    if not available(f) or seen[f] then return end
    seen[f]=true
    local body=f.MinimizeContainer or f
    if not available(body) then return end
    shell(body,p); header(f,p)
    for key,glyph in pairs(controls) do button(f[key],glyph,p) end
    local source=body.SourceWindow or f.SourceWindow
    walk(body,p,0,body.LocalPlayerEntry,source)
    if f.MinimizeButton then minimize(f,T:Call(f.IsMinimized,f)) end
    if not hooked[f] and hooksecurefunc then
        if type(f.SetupEntry)=="function" then hooksecurefunc(f,"SetupEntry",setupEntry) end
        if type(f.SetMinimized)=="function" then hooksecurefunc(f,"SetMinimized",minimize) end
        hooked[f]=true
    end
    if source then window(source,p,seen) end
end
function S:Meter()
    if not FS.initialized or not FS.db then return end
    if InCombatLockdown() then self.meterPending=true; return end
    self.meterPending=nil
    local enabled=FS:IsModuleEnabled("Combat") and not FS.Compatibility.featureOff.meter
    if self.meterActive and not enabled then restore() end
    self.meterActive=enabled
    if not enabled then return end
    local p,seen,registered=FS.Themes:Palette(),{},{}
    local n=0
    local function session(f,index)
        if not available(f) or registered[f] then return end
        registered[f]=true; n=n+1
        FS.Layout:Register("DamageMeter:"..(index or n),f,"Damage Meter")
        if enabled then window(f,p,seen) end
    end
    if available(DamageMeter) and DamageMeter.ForEachSessionWindow and DamageMeter.windowDataList then
        DamageMeter:ForEachSessionWindow(function(f) session(f) end)
    end
    for i=1,5 do session(_G["DamageMeterSessionWindow"..i],i) end
    -- Never create a second empty panel over the session manager.
    if available(DamageMeter) then
        FS.Layout:Register("DamageMeter",DamageMeter,"Damage Meter")
        if n==0 and enabled and (DamageMeter.Header or DamageMeter.ScrollBox or DamageMeter.MinimizeContainer) then
            window(DamageMeter,p,seen)
        end
    end
    if enabled then window(DamageMeterSourceWindow,p,seen) end
end
-- The suite report uses the same row hierarchy when the native window
-- isn't available. Keep the complete source line for search and tooltips.
local C=FS.modules.Combat
local render=C.Render
function C:PaintMeterRows()
    local f=self.window
    if not f or not f:IsShown() then return end
    local data=self:Data()
    local rates=data.showRates and (data.metric=="DamageDone" or data.metric=="HealingDone")
    local highest=self.rows and self.rows[1]
    local maxAmount=highest and (highest.amount or highest.damage) or 0
    local p=FS.Themes:Palette()
    for _,b in ipairs(f.cells) do
        local row=b.row
        if row and row.meterName and not self.historyView then
            local amount=row.amount or row.damage
            if not b.fsMeterFill then
                local t=part(b,"ARTWORK",0)
                t:SetPoint("TOPLEFT",6,-3); t:SetPoint("BOTTOMLEFT",6,3)
                t:SetTexture(H.eclipseBar); b.fsMeterFill=t
            end
            local c=row.meterRank==1 and p.secondary or p.accent
            local w=maxAmount>0 and (b:GetWidth()-10)*amount/maxAmount or 0
            b.fsMeterFill:SetWidth(math.max(1,w))
            b.fsMeterFill:SetVertexColor(c[1],c[2],c[3],.22)
            b.fsMeterFill:SetShown(w>0)
            b:SetText(("%02d    %s"):format(row.meterRank,row.meterName))
            local value=H:Number(amount)
            if rates and row.meterRate then value=value.."   ·   "..H:Number(math.floor(row.meterRate+.5)).."/s" end
            FS.Eclipse:Value(b,value)
        elseif b.fsMeterFill then
            b.fsMeterFill:Hide(); FS.Eclipse:Value(b,nil)
        end
    end
end
function C:Render()
    render(self)
    self:PaintMeterRows()
end
