local _,FS=...
-- Only suite-owned, unprotected controls use these methods. Native windows keep
-- their own input scripts and use separate decorative plates in NativeWindows.
local E={}
FS.Eclipse=E
local root="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local white="Interface\\Buttons\\WHITE8X8"
local backdrop={bgFile=white,edgeFile=white,edgeSize=1}
local paper={.943,.94,.997}
local off={.266,.272,.36}
local ink={.047,.048,.083}
local surfaces=setmetatable({},{__mode="k"})
local icons=setmetatable({},{__mode="k"})
local checks=setmetatable({},{__mode="k"})

local function tint(t,c) t:SetVertexColor(c[1],c[2],c[3],1) end
-- Preserve the metal highlights and gem colors even with a dark accent.
local masks={Close=true,Chevron=true,Arrow=true,Plus=true,Minus=true,Check=true,Switch=true,Dot=true}
function E:TintIcon(t,c,id)
    if masks[id or icons[t]] then tint(t,c); return end
    t:SetVertexColor(.84+.16*c[1],.84+.16*c[2],.84+.16*c[3],1)
end
local function color(t,c) t:SetTextColor(c[1],c[2],c[3],1) end
local function texture(parent,id,w,h,layer)
    local t=parent:CreateTexture(nil,layer or "ARTWORK")
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    t:SetTexture(root..id..".png"); t:SetSize(w,h)
    return t
end
function E:Icon(parent,id,size)
    local t=texture(parent,id,size,size)
    icons[t]=id
    self:TintIcon(t,FS.Themes:Palette().accent)
    return t
end

-- WoW can batch textures within a draw layer in either order. The thumb
-- needs its own layer above the track, also on the plain Overview buttons.
function E:SwitchParts(parent)
    local track=texture(parent,"Switch",34,17)
    local dot=texture(parent,"Dot",13,13,"OVERLAY")
    track:SetDrawLayer("ARTWORK",-1)
    dot:SetDrawLayer("OVERLAY",6)
    return track,dot
end
local function tintSwitch(track,dot,on,p)
    local c=on and p.accent or off
    tint(track,c)
    -- Community themes can have a very dark accent or a light background.
    tint(dot,(.299*c[1]+.587*c[2]+.114*c[3]>.48) and ink or paper)
end
function E:UpdateSwitch(track,dot,on)
    dot:ClearAllPoints()
    dot:SetPoint("LEFT",track,"LEFT",on and 18 or 3,0)
    tintSwitch(track,dot,on,FS.Themes:Palette())
end

-- The normal, hover and selected surfaces share the same palette as Overview.
local function paint(f,p)
    local role=f.fsEclipseRole
    if not role then return end
    if f.fsEmbeddedInConfig then
        f:SetBackdropColor(0,0,0,0); f:SetBackdropBorderColor(0,0,0,0)
        return
    end
    local active=role=="selected" or f.fsEclipseSelected
    local hot=f.fsEclipseHot and not f.fsEclipseDisabled
    local bg=active and p.selected or hot and role~="input" and p.selected
        or role=="window" and p.surface or role=="input" and p.sidebar or p.card
    local border=(active or hot) and p.accent or p.border
    local opacity=1
    if role=="window" and FS.Themes.editor then opacity=FS.Themes.editor.opacity/100 end
    f:SetBackdropColor(bg[1],bg[2],bg[3],opacity)
    f:SetBackdropBorderColor(border[1],border[2],border[3],active and not hot and .6 or 1)
    if f.fsEclipseIcon then E:TintIcon(f.fsEclipseIcon,(active or hot) and paper or p.accent) end
    if f.fsEclipseValue then color(f.fsEclipseValue,p.accent) end
    if f.fsEclipseSwitch then tintSwitch(f.fsEclipseTrack,f.fsEclipseDot,f.fsEclipseOn,p) end
end
local function enter(b)
    b.fsEclipseHot=true; paint(b,FS.Themes:Palette())
end
local function leave(b)
    if not b.fsEclipseHot then return end
    b.fsEclipseHot=nil; paint(b,FS.Themes:Palette())
end
local function enabled(b)
    b.fsEclipseDisabled=nil
    if b.fsEclipseDimmed then b:SetAlpha(b.fsEclipseDimmed); b.fsEclipseDimmed=nil end
end
local function disabled(b)
    b.fsEclipseDisabled=true; leave(b)
    if b.fsEclipseSelected then return end
    if not b.fsEclipseDimmed then b.fsEclipseDimmed=b:GetAlpha(); b:SetAlpha(b.fsEclipseDimmed*.48) end
end
function E:Surface(f,role)
    if not f or f.fsFlatSkin or not f.SetBackdropColor then return f end
    if not surfaces[f] then
        surfaces[f]=true
        if not f.fsHUDBackdrop then
            f:SetBackdrop(backdrop)
            f.fsHUDBackdrop=true
        end
        if role=="input" and f:GetObjectType()=="EditBox" then
            f:HookScript("OnEditFocusGained",enter)
            f:HookScript("OnEditFocusLost",leave)
        end
    end
    f.fsEclipseRole=role or "card"
    local palette=FS.Themes:Palette()
    paint(f,palette)
    if role=="window" then
        f.fsWindowBase=palette.surface
        FS.Themes:WindowSurface(f,FS.Themes.editor,palette)
    end
    return f
end
function E:Selected(b,value)
    b.fsEclipseSelected=value and true or false
    if b.IsEnabled then
        if b:IsEnabled() then
            if b.fsEclipseDisabled then enabled(b) end
        elseif b.fsEclipseSelected then enabled(b); b.fsEclipseDisabled=true
        else disabled(b) end
    end
    if not b.fsEclipseRole then self:Surface(b,"card") else paint(b,FS.Themes:Palette()) end
end
local function label(b)
    return b.fsLabel or (b.GetFontString and b:GetFontString())
end

-- Compute the usable label width after icons or inline values, including when
-- a pooled button is rebound to a different option or docked into a side panel.
function E:ButtonWidth(b)
    local width=b:GetWidth()
    local t=label(b)
    if not t then return width end
    local hasIcon=b.fsEclipseIcon or b.fsGameIcon
    local left=hasIcon and 38 or 13
    local right=12
    if b.fsEclipseSwitch then
        right=56
    elseif b.fsEclipseHasValue then
        local v=b.fsEclipseValue
        local w=math.floor(width*.40)
        v:SetWidth(w); right=w+22
    end
    if hasIcon or right>12 then
        if b.fsEclipseLeft~=left then
            t:ClearAllPoints(); t:SetPoint("LEFT",b,"LEFT",left,0); t:SetJustifyH("LEFT")
            b.fsEclipseLeft=left
        end
        width=math.max(1,width-left-right)
        t:SetWidth(width)
        return width
    end
    if b.fsEclipseLeft then
        b.fsEclipseLeft=nil
        t:ClearAllPoints(); t:SetPoint("CENTER"); t:SetJustifyH("CENTER")
        t:SetWidth(math.max(1,width-12))
    end
    return math.max(1,width-12)
end
-- Game art uses the same left margin as a tool glyph but never receives
-- theme colors. Keep the texture when a pooled row changes pages.
function E:GameIcon(b,icon)
    if not icon and not b.fsGameIcon then return end
    local t=b.fsGameIconTexture
    if not t then
        t=b:CreateTexture(nil,"ARTWORK",nil,1); b.fsGameIconTexture=t
        t:SetPoint("LEFT",b,"LEFT",10,0); t:SetSize(22,22)
        t:SetTexCoord(.07,.93,.07,.93)
    end
    local active=icon and t or nil
    if b.fsGameIcon~=active then
        b.fsGameIcon=active
        if b.fsEclipseIcon then b.fsEclipseIcon:SetShown(not icon) end
        t:SetShown(active~=nil)
        self:ButtonWidth(b)
    end
    t:SetTexture(icon)
    return t
end
function E:StyleButton(b,id)
    if not b or not b.SetBackdropColor then return b end
    if not b.fsEclipseButton then
        b.fsEclipseButton=true
        self:Surface(b,"card")
        local t=label(b)
        if t then
            t.fsFace=FS.boldFont; FS:ApplyFont(t,13); color(t,paper)
        end
        b:HookScript("OnEnter",enter); b:HookScript("OnLeave",leave)
        b:HookScript("OnHide",leave)
        b:HookScript("OnEnable",enabled); b:HookScript("OnDisable",disabled)
        if not b:IsEnabled() then disabled(b) end
    end
    if id then
        local icon=b.fsEclipseIcon
        if not icon then
            icon=self:Icon(b,id,17); b.fsEclipseIcon=icon
            icon:SetPoint("LEFT",b,"LEFT",12,0)
        elseif b.fsEclipseIconName~=id then
            icons[icon]=id
            icon:SetTexture(root..id..".png")
            self:TintIcon(icon,FS.Themes:Palette().accent)
        end
        b.fsEclipseIconName=id
        self:ButtonWidth(b)
    end
    return b
end
function E:Close(parent,callback)
    local b=CreateFrame("Button",nil,parent,"BackdropTemplate")
    b:SetSize(32,32); b:SetPoint("TOPRIGHT",-10,-10)
    self:StyleButton(b,"Close")
    b.fsEclipseIcon:ClearAllPoints(); b.fsEclipseIcon:SetPoint("CENTER")
    FS.Widgets:ClickOnce(b,callback or function() parent:Hide() end,{noHighlight=true,noFlash=true})
    FS.HUD:SetHelp(b,"Close")
    return b
end
function E:Toggle(b,value)
    if value==nil and not b.fsEclipseSwitch then return end
    if not b.fsEclipseTrack then
        b.fsEclipseTrack,b.fsEclipseDot=self:SwitchParts(b)
        b.fsEclipseTrack:SetPoint("RIGHT",b,"RIGHT",-12,0)
    end
    if value~=nil and b.fsEclipseHasValue then self:Value(b,nil) end
    b.fsEclipseSwitch=value~=nil
    b.fsEclipseTrack:SetShown(b.fsEclipseSwitch); b.fsEclipseDot:SetShown(b.fsEclipseSwitch)
    if value~=nil then
        b.fsEclipseOn=value and true or false
        if not b.fsEclipseRole then self:Surface(b,"card") end
        self:UpdateSwitch(b.fsEclipseTrack,b.fsEclipseDot,b.fsEclipseOn)
    end
    self:ButtonWidth(b)
end
function E:Value(b,value)
    if value==nil and not b.fsEclipseHasValue then return end
    if value~=nil and b.fsEclipseSwitch then self:Toggle(b,nil) end
    local v=b.fsEclipseValue
    if not v then
        v=b:CreateFontString(nil,"OVERLAY","ForeverSuiteFontSmall")
        v.fsFace=FS.boldFont; FS:ApplyFont(v,13)
        v:SetPoint("RIGHT",b,"RIGHT",-12,0)
        v:SetJustifyH("RIGHT")
        if v.SetMaxLines then v:SetMaxLines(1) end
        b.fsEclipseValue=v
    end
    b.fsEclipseHasValue=value~=nil
    v:SetShown(b.fsEclipseHasValue)
    if value~=nil then v:SetText(tostring(value)); color(v,FS.Themes:Palette().accent) end
    self:ButtonWidth(b)
end
local function syncCheck(b)
    E:UpdateSwitch(b.fsCheckTrack,b.fsCheckDot,b:GetChecked())
end
function E:StyleCheck(b)
    if checks[b] then return b end
    checks[b]=true
    b:SetSize(34,18)
    b.fsCheckTrack,b.fsCheckDot=self:SwitchParts(b)
    b.fsCheckTrack:SetPoint("CENTER")
    hooksecurefunc(b,"SetChecked",syncCheck)
    b:HookScript("PostClick",syncCheck); b:HookScript("OnShow",syncCheck)
    b:HookScript("OnEnable",enabled); b:HookScript("OnDisable",disabled)
    syncCheck(b)
    return b
end
function E:RefreshSurfaces()
    local p=FS.Themes:Palette()
    for t in pairs(icons) do self:TintIcon(t,p.accent) end
    for f in pairs(surfaces) do
        if not f.fsThemeSample and not f.fsFlatSkin then
            paint(f,p)
            if f.fsEclipseRole=="window" and not f.fsEmbeddedInConfig then
                FS.Themes:WindowSurface(f,FS.Themes.editor,p)
            end
        end
    end
    for b in pairs(checks) do syncCheck(b) end
end
