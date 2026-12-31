local _,FS=...
local S,T=FS.Style,FS.Tools
local root=FS.HUD.eclipseArt
local roundMask="ui-hud-minimap-frame-generic-mask"
local function defaultMask()
    -- Forever's Camelot minimap uses an atlas and has no GetMaskTexture API.
    -- Restoring the old Textures\\MinimapMask file can hide the terrain entirely.
    if (FS.client and FS.client.isForever) or T:Call(C_Texture and C_Texture.GetAtlasInfo,roundMask) then return roundMask end
    return "Textures\\MinimapMask"
end

local function setMask(state,mask)
    state.settingMask=true
    state.owner:SetMaskTexture(mask)
    state.settingMask=false
    state.appliedMask=mask
end

function S:IsSquareMinimap()
    return self.minimapFace and self.minimapFace.square==true or false
end

local H=FS.HUD
local glyphRoot="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local function flat(parent,layer,level)
    local t=parent:CreateTexture(nil,layer,nil,level or 0)
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    return t
end
local function glyph(parent,kind,size)
    local t=flat(parent,"OVERLAY")
    t:SetTexture(glyphRoot..kind..".png")
    t:SetSize(size,size)
    return t
end
local function label(f,size)
    local text=FS.Widgets:Label(f)
    text.fsFace=FS.boldFont
    FS:ApplyFont(text,size,"")
    if text.SetWordWrap then text:SetWordWrap(false) end
    if text.SetMaxLines then text:SetMaxLines(1) end
    text:SetJustifyH("LEFT")
    return text
end

-- Both shapes use a flat Control Center header. The left badge yields space
-- to the zone title before scaling down the clickable, native controls.
local function createHeader(owner)
    local f=CreateFrame("Frame",nil,owner,"BackdropTemplate")
    f.fsSuiteStyle=true; f.ignoreInLayout=true; f.fsFontModule="Map"; f.fsThemeTransparent=true
    H:Skin(f); f:EnableMouse(false); f:SetHeight(26)
    f.rail=flat(f,"ARTWORK"); f.rail:SetPoint("TOPLEFT",1,-1); f.rail:SetSize(2,24)
    f.badge=flat(f,"BORDER"); f.badge:SetPoint("TOPLEFT",3,-1); f.badge:SetSize(24,24)
    f.glyph=glyph(f,"Compass",16); f.glyph:SetPoint("CENTER",f.badge,"CENTER",0,0)
    f.zone=label(f,12); f.zone:SetHeight(22)
    return f
end
local function paintHeader(f,p)
    f:SetBackdropColor(unpack(p.card)); f:SetBackdropBorderColor(unpack(p.border))
    f.badge:SetColorTexture(unpack(p.selected)); f.rail:SetColorTexture(unpack(p.accent))
    FS.Eclipse:TintIcon(f.glyph,p.accent)
    f.zone:SetTextColor(.943,.94,.997,1)
end
local function fitTitle(f,width,controls)
    local room=width-controls
    local badge=room>=112
    local start=badge and 32 or 7
    f.glyph:SetShown(badge); f.badge:SetShown(badge)
    f.zone:ClearAllPoints()
    f.zone:SetPoint("LEFT",f,"LEFT",start,0)
    f.zone:SetWidth(math.max(1,room-start-4))
    f.zone:SetShown(room>=36)
end
local function clockPanel(owner,name)
    local f=CreateFrame("Frame",name,owner,"BackdropTemplate")
    f.fsSuiteStyle=true; f.fsThemeTransparent=true; f.fsFontModule="QoL"
    H:Skin(f); f:SetSize(88,28); f:EnableMouse(false)
    f.badge=flat(f,"BORDER"); f.badge:SetSize(26,26); f.badge:SetPoint("LEFT",1,0)
    f.glyph=glyph(f,"Clock",16); f.glyph:SetPoint("CENTER",f.badge,"CENTER",0,0)
    f.text=label(f,14); f.text:SetPoint("LEFT",28,0); f.text:SetSize(58,24); f.text:SetJustifyH("CENTER")
    return f
end
local function paintClock(f,p)
    if f.palette==p then return end
    f.palette=p
    f:SetBackdropColor(unpack(p.card)); f:SetBackdropBorderColor(unpack(p.border))
    f.badge:SetColorTexture(unpack(p.selected)); FS.Eclipse:TintIcon(f.glyph,p.accent)
    f.text:SetTextColor(unpack(p.secondary))
end
function S:Clock(hour,minute,enabled)
    if not self.clock then
        self.clock=clockPanel(UIParent,"ForeverSuiteClock")
        self.clock:SetPoint("BOTTOM",UIParent,"BOTTOM",0,12)
        local b=CreateFrame("Button",nil,self.clock)
        self.clock.open=b
        b:SetAllPoints()
        H:SetHelp(b,"Clock, stopwatch and alarms")
        FS.Widgets:ClickOnce(b,function()
            if InCombatLockdown() then return end
            if FS.GamePanels:Enabled("Clock") then FS.GamePanels:Toggle("Clock")
            elseif _G.TimeManager_Toggle then _G.TimeManager_Toggle()
            else FS.Workspace:OpenPanel("Clock") end
        end)
        FS.Layout:Register("Clock",self.clock,"Clock")
    end
    paintClock(self.clock,FS.Themes:Palette())
    if not self.clockRendered or self.clockHour~=hour or self.clockMinute~=minute then
        self.clock.text:SetText(hour and minute and string.format("%02d:%02d",hour,minute) or "--:--")
        self.clockRendered,self.clockHour,self.clockMinute=true,hour,minute
    end
    if self.clock:IsShown()~=enabled then self.clock:SetShown(enabled) end
end

local function positionHeader(f)
    local y=30
    local top=T:Call(Minimap.GetTop,Minimap)
    if T:Number(top) then
        local free=UIParent:GetHeight()*UIParent:GetEffectiveScale()/Minimap:GetEffectiveScale()-top
        if free<y then y=math.max(0,math.floor(free)) end
    end
    if f.headerY==y then return end
    f.headerY=y; f:ClearAllPoints()
    f:SetPoint("TOPLEFT",Minimap,"TOPLEFT",-4,y)
    f:SetPoint("TOPRIGHT",Minimap,"TOPRIGHT",4,y)
end
local function nativeRegion(r,hidden)
    if r and r.SetAlpha and not T:Call(r.IsForbidden,r) and not T:Call(r.IsProtected,r) then S:NativeRegion(r,hidden) end
end
function S:Minimap()
    if not Minimap or T:Call(Minimap.IsForbidden,Minimap) then return end
    if InCombatLockdown() then FS.modules.Map.pending=true; return end
    local enabled=FS:IsModuleEnabled("Map")
    local f=self.minimap
    if not enabled and not self.minimapActive then return end
    self.minimapActive=enabled
    if not f then
        f=createHeader(Minimap); self.minimap=f
    elseif f:GetParent()~=Minimap then
        f:SetParent(Minimap); f.headerY=nil
    end
    positionHeader(f)
    paintHeader(f,FS.Themes:Palette())
    f:SetShown(enabled)
    local zone=T:Text(T:Call(GetMinimapZoneText))
    if zone=="" then zone=T:Text(T:Call(GetSubZoneText)) end
    f.zone:SetText(zone~="" and zone or FS.L.M_MAP_MAP_3)
    self:UpdateClock()
    for _,name in ipairs({"MinimapBorder","MinimapBorderTop","MinimapZoneTextButton","MinimapCompassTexture","MinimapCompassTextureUnderlay","MinimapZoneText","TimeManagerClockButton"}) do
        nativeRegion(_G[name],enabled)
    end
    if MinimapCluster then
        nativeRegion(MinimapCluster.BorderTop,enabled)
        nativeRegion(MinimapCluster.ZoneTextButton,enabled)
    end
    self:ApplyMinimapFrame(enabled)
end
-- The client owns coordinate displays. No external addons are scanned or hidden.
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
local headerIcons={tracking="Tracking",calendar="Calendar",addons="Addons"}
function S:MinimapHeaderIcon(button,kind)
    local icon=CreateFrame("Frame",nil,button)
    icon.fsSuiteStyle=true; icon.ignoreInLayout=true; icon:EnableMouse(false)
    icon:SetSize(16,16)
    if kind=="addons" then icon:SetPoint("LEFT",button,"LEFT",3,0) else icon:SetPoint("CENTER") end
    icon.texture=FS.Eclipse:Icon(icon,headerIcons[kind],16)
    icon.texture:SetPoint("CENTER")
    return icon
end
function S:MinimapHeaderControls(enabled)
    if not FS.initialized or not FS.db or InCombatLockdown() or self.headerControlsApplying or not self.minimap or not FS.NativeWindows then return end
    if not enabled and not self.headerControlsActive then return end
    self.headerControlsActive=enabled
    self.headerControlsApplying=true
    local ok,err=pcall(function()
    self.headerButtons=self.headerButtons or setmetatable({},{__mode="k"})
    local tracking=MinimapCluster and MinimapCluster.Tracking
    local trackingButton=tracking and tracking.Button or MiniMapTrackingButton or (MiniMapTracking and (MiniMapTracking.Button or MiniMapTracking))
    local definitions={{trackingButton,"tracking",24},{GameTimeFrame,"calendar",24},{AddonCompartmentFrame,"addons",38}}
    local p=FS.Themes:Palette()
    local used={}; local x=0
    local mapWidth=T:Call(Minimap.GetWidth,Minimap)
    local total=T:Number(mapWidth) and mapWidth+8 or 188
    local scale=math.min(1,math.max(.68,(total-64)/92))
    positionHeader(self.minimap)
    for _,definition in ipairs(definitions) do
        local button,kind,width=definition[1],definition[2],definition[3]
        if button and type(button.GetScale)=="function" and not T:Call(button.IsForbidden,button)
            and not T:Call(button.IsProtected,button) and not FS.NativeWindows.plainControls[button] then
            used[button]=true
            local state=self.headerButtons[button]
            if enabled and not state then
                state={scale=button:GetScale(),level=button:GetFrameLevel(),ignore=button.ignoreInLayout,icon=self:MinimapHeaderIcon(button,kind)}
                self.headerButtons[button]=state
            end
            if state then
                if enabled then
                    if not state.active then
                        state.scale=button:GetScale(); state.level=button:GetFrameLevel(); state.ignore=button.ignoreInLayout
                    end
                    if not self.minimapControls then
                        self.minimapControls=CreateFrame("Frame",nil,self.minimap,"BackdropTemplate")
                        self.minimapControls.fsSuiteStyle=true; self.minimapControls.ignoreInLayout=true
                        self.minimapControls:EnableMouse(false)
                        self.minimapControls:SetHeight(22)
                        self.minimapControls:SetPoint("RIGHT",self.minimap,"RIGHT",-2,0)
                    end
                    local bar=self.minimapControls
                    if bar:GetParent()~=self.minimap then bar:SetParent(self.minimap) end
                    if x==0 then
                        bar:SetScale(scale)
                        bar:SetFrameLevel(self.minimap:GetFrameLevel()+3)
                    end
                    button.ignoreInLayout=true
                    FS.NativeWindows:Geometry(button,true,function(b)
                        b:ClearAllPoints(); b:SetPoint("LEFT",bar,"LEFT",x,0); b:SetSize(width,22)
                    end)
                    local parent=button:GetParent() or UIParent
                    button:SetScale(bar:GetEffectiveScale()/parent:GetEffectiveScale())
                    button:SetFrameLevel(bar:GetFrameLevel()+1)
                    FS.NativeWindows:Control(button,true)
                    local plate=FS.NativeWindows.controls[button].plate
                    plate:SetFrameLevel(button:GetFrameLevel()-1)
                    plate:SetBackdropColor(unpack(p.button)); plate:SetBackdropBorderColor(unpack(p.border))
                    state.icon:SetFrameLevel(button:GetFrameLevel()+1); state.icon:Show()
                    FS.Eclipse:TintIcon(state.icon.texture,p.accent)
                    if kind=="addons" and button.Text then FS.NativeWindows:Geometry(button.Text,true,function(text)
                        text:ClearAllPoints(); text:SetPoint("RIGHT",button,"RIGHT",-3,0); text:SetSize(16,16)
                    end) end
                    x=x+width+2
                    state.active=true
                    for _,key in ipairs({"StateTexture","AddTexture"}) do self:IconArt(button[key],true) end
                end
            end
        end
    end
    for button,state in pairs(self.headerButtons) do
        if state.active and (not enabled or not used[button]) and not T:Call(button.IsForbidden,button)
            and not T:Call(button.IsProtected,button) then
            state.active=false; state.icon:Hide(); button.ignoreInLayout=state.ignore
            FS.NativeWindows:Geometry(button,false,function() end)
            if button.Text then FS.NativeWindows:Geometry(button.Text,false,function() end) end
            button:SetScale(state.scale); button:SetFrameLevel(state.level)
            FS.NativeWindows:Control(button,false)
            for _,key in ipairs({"StateTexture","AddTexture"}) do self:IconArt(button[key],false) end
        end
    end
    local background=tracking and tracking.Background
    if self.headerTrackingBackground~=background then self:IconArt(self.headerTrackingBackground,false); self.headerTrackingBackground=background end
    self:IconArt(background,enabled and used[trackingButton]==true)
    if self.minimapControls then
        local bar=self.minimapControls
        bar:SetWidth(math.max(1,x-2)); bar:SetShown(enabled and x>0)
    end
    fitTitle(self.minimap,total,x*scale)
    end)
    self.headerControlsApplying=nil
    if not ok then error(err,0) end
end

local function newRim(owner)
    local base=flat(owner,"OVERLAY",1)
    local marks=flat(owner,"OVERLAY",2)
    marks:SetAllPoints(base); base.marks=marks
    return base
end
local function paintRim(r,p,square)
    local name=root..(square and "Square" or "Orbit")
    if r.fsAsset~=name..".png" then
        r.fsAsset=name..".png"
        r:SetTexture(r.fsAsset)
        r.marks:SetTexture(name.."-Accent.png")
    end
    r:SetVertexColor(unpack(p.surface))
    r.marks:SetVertexColor(unpack(p.accent))
end
-- The visible terrain boundary sits at 232 (round) / 248 (square)
-- source pixels from center inside the transparent 512px rim textures.
local function rimInset(square)
    return 256/(square and 248 or 232)-1
end
function S:PositionMinimapRim()
    local r=self.mapRim; if not r or not Minimap then return end
    local width,height=Minimap:GetWidth(),Minimap:GetHeight()
    if not T:Number(width) or not T:Number(height) then return end
    local ratio=rimInset(self:IsSquareMinimap())*.5
    local x,y=width*ratio,height*ratio
    if r.fsOwner==Minimap and r.fsInsetX==x and r.fsInsetY==y then return end
    r.fsOwner=Minimap; r.fsInsetX=x; r.fsInsetY=y
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT",Minimap,"TOPLEFT",-x,y)
    r:SetPoint("BOTTOMRIGHT",Minimap,"BOTTOMRIGHT",x,-y)
end

function S:ApplyMinimapFrame(enabled)
    if not Minimap or T:Call(Minimap.IsForbidden,Minimap) or InCombatLockdown() then return end
    local state=self.minimapFace
    if not state or state.owner~=Minimap then
        if state and state.square and state.owner.SetMaskTexture then setMask(state,state.mask) end
        local mask=T:Call(Minimap.GetMaskTexture,Minimap)
        if not ((type(mask)=="string" and mask~="") or (T:Number(mask) and mask>0)) then mask=defaultMask() end
        state={owner=Minimap,mask=mask}; self.minimapFace=state
        if Minimap.SetMaskTexture then
            hooksecurefunc(Minimap,"SetMaskTexture",function(_,asset)
                if not state.settingMask then state.mask=asset; state.appliedMask=nil end
            end)
        end
        Minimap:HookScript("OnSizeChanged",function()
            if InCombatLockdown() then FS.modules.Map.pending=true; return end
            S:PositionMinimapRim()
            S:MinimapHeaderControls(FS:IsModuleEnabled("Map"))
            if FS.minimapButton then FS:UpdateMinimapButton() end
        end)
        hooksecurefunc(Minimap,"SetScale",function()
            if S.minimapActive then S:MinimapHeaderControls(FS:IsModuleEnabled("Map")) end
        end)
    end
    self.minimapMaskHooked=self.minimapMaskHooked or setmetatable({},{__mode="k"})
    if MinimapCluster and type(MinimapCluster.UpdateMinimapConfig)=="function" and not self.minimapMaskHooked[MinimapCluster] then
        self.minimapMaskHooked[MinimapCluster]=true
        hooksecurefunc(MinimapCluster,"UpdateMinimapConfig",function()
            if FS.initialized then
                if InCombatLockdown() then FS.modules.Map.pending=true else S:Minimap() end
            end
        end)
    end
    if not self.minimapShapeHook then
        self.minimapShapeHook=true
        local previous=GetMinimapShape
        GetMinimapShape=function()
            if S:IsSquareMinimap() then return "SQUARE" end
            return T:Call(previous) or "ROUND"
        end
    end
    local square=enabled and FS.db.map.minimapStyle=="Dark Fantasy"
    if not Minimap.SetMaskTexture then square=false end
    local squareMask="Interface\\Buttons\\WHITE8X8"
    if state.square~=square or (square and state.appliedMask~=squareMask) then
        if square then setMask(state,squareMask)
        elseif state.square then setMask(state,state.mask) end
        state.square=square
        if FS.minimapButton and FS.minimapButton:GetParent()==Minimap then FS:UpdateMinimapButton() end
    end
    if not self.mapRim or self.mapRim:GetParent()~=Minimap then
        if self.mapRim then self.mapRim:Hide(); self.mapRim.marks:Hide() end
        self.mapRim=newRim(Minimap)
    end
    paintRim(self.mapRim,FS.Themes:Palette(),square)
    self:PositionMinimapRim()
    self.mapRim:SetShown(enabled); self.mapRim.marks:SetShown(enabled)
    self:MinimapHeaderControls(enabled)
end

-- These samples do not reparent live controls or read the player's location.
function S:ClockSample(frame,theme)
    if not frame.mapClock then
        local c=clockPanel(frame)
        c:SetPoint("CENTER"); c.text:SetText("18:42")
        frame.mapClock=c
    end
    paintClock(frame.mapClock,FS.Themes:Palette(theme))
end
function S:MinimapSample(frame,theme,square)
    local p=FS.Themes:Palette(theme)
    if square==nil then square=FS.db and FS.db.map and FS.db.map.minimapStyle=="Dark Fantasy" end
    local f=frame.mapSample
    if not f then
        f=createHeader(frame)
        frame.mapSample=f; frame.label=f.zone
        f:SetPoint("TOPLEFT",1,-1); f:SetPoint("TOPRIGHT",-1,-1)
        f.zone:SetText(FS.L.M_MAP_MAP_3)
        f.buttons={}
        local x=2
        for _,id in ipairs({"Addons","Calendar","Tracking"}) do
            local width=id=="Addons" and 38 or 24
            local chip=flat(f,"BORDER")
            chip:SetPoint("RIGHT",f,"RIGHT",-x,0); chip:SetSize(width,22)
            local icon=glyph(f,id,16)
            icon:SetPoint("LEFT",chip,"LEFT",4,0)
            f.buttons[#f.buttons+1]={bg=chip,icon=icon}
            x=x+width+2
        end
        f.count=label(f,11); f.count:SetPoint("RIGHT",-7,0); f.count:SetText("3")
        fitTitle(f,frame:GetWidth()-2,x)
        f.terrain=flat(frame,"ARTWORK")
        f.rim=newRim(frame)
        f.arrow=glyph(frame,"Arrow",22); f.arrow:SetPoint("CENTER",f.terrain,"CENTER",0,0)
        if f.arrow.SetRotation then f.arrow:SetRotation(math.pi*.25) end
    end
    if p==f.palette and square==f.square then return end
    paintHeader(f,p)
    for _,button in ipairs(f.buttons) do
        button.bg:SetColorTexture(unpack(p.button))
        FS.Eclipse:TintIcon(button.icon,p.accent)
    end
    f.count:SetTextColor(unpack(p.secondary))
    local size=math.min(frame:GetWidth()-12,frame:GetHeight()-40)
    local full=size*(1+rimInset(square))
    f.terrain:SetTexture(root..(square and "Square-Sample.png" or "Orbit-Sample.png"))
    f.terrain:ClearAllPoints(); f.terrain:SetPoint("TOP",frame,"TOP",0,-34); f.terrain:SetSize(size,size)
    f.rim:ClearAllPoints(); f.rim:SetPoint("CENTER",f.terrain,"CENTER",0,0); f.rim:SetSize(full,full)
    paintRim(f.rim,p,square)
    f.arrow:SetVertexColor(unpack(p.secondary))
    f.palette=p; f.square=square
end
