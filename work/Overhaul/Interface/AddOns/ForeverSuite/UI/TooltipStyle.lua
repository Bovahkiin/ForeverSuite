local _,FS=...
local S,H,T=FS.Style,FS.HUD,FS.Tools
-- Named display tooltips only. Invisible scanning tooltips, embedded widgets and
-- other addons' private frames should never gain a background or extra scripts.
local names={
    "GameTooltip","ItemRefTooltip","ShoppingTooltip1","ShoppingTooltip2","ShoppingTooltip3",
    "ItemRefShoppingTooltip1","ItemRefShoppingTooltip2","ItemRefShoppingTooltip3",
    "WorldMapTooltip","WorldMapCompareTooltip1","WorldMapCompareTooltip2","SmallTextTooltip",
}
local skins=setmetatable({},{__mode="k"})
S.tooltipSkins=skins
local function available(r)
    return H:Safe(r) and (type(r)=="table" or type(r)=="userdata")
        and not (r.IsForbidden and r:IsForbidden()) and not (r.IsProtected and r:IsProtected())
end
local function part(f)
    local t=f:CreateTexture(nil,"ARTWORK")
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    return t
end
local function createPlate(tip)
    local f=CreateFrame("Frame",nil,tip,"BackdropTemplate")
    f.fsSuiteStyle=true; f.fsThemeTransparent=true; f.ignoreInLayout=true
    f:EnableMouse(false); f:SetAllPoints(tip)
    -- Only our own frame gets FlatSkin. Both axes can be restricted when
    -- the owner is a world unit, so no tooltip dimensions are read in Lua.
    H:Skin(f,true)
    f.cap=part(f)
    f.cap:SetPoint("TOPLEFT",1,-1); f.cap:SetPoint("TOPRIGHT",-1,-1); f.cap:SetHeight(22)
    f.rail=part(f); f.rail:SetPoint("TOPLEFT",1,-1); f.rail:SetSize(3,22)
    f.notch=part(f); f.notch:SetPoint("TOPLEFT",1,-1); f.notch:SetSize(19,2)
    return f
end
local function paint(f,p)
    f:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.98)
    f:SetBackdropBorderColor(unpack(p.border))
    f.cap:SetColorTexture(unpack(p.headerTop))
    f.rail:SetColorTexture(unpack(p.accent))
    f.notch:SetColorTexture(unpack(p.accent))
end
local function styleFont(s,t,line)
    if not available(t) or s.fonts[t] or not t.SetFont or not t.GetFont then return end
    local path,size,flags=T:Call(t.GetFont,t)
    if T:Text(path)=="" or not T:Number(size) or size<1 then return end
    -- Keep native sizes, outlines, quality, requirement and comparison colors.
    -- Do not register these transient lines with the suite's font/theme walkers.
    if pcall(t.SetFont,t,line==1 and FS.boldFont or FS.font,size,flags or "") then
        s.fonts[t]={path,size,flags or ""}
    end
end
local function styleLines(s)
    if s.keepNativeFonts then return end
    -- Each pair of left/right FontStrings is created once by the client.
    -- Usually only one lookup of each name is needed on subsequent shows.
    for i=s.nextLine,64 do
        local left,right=_G[s.left..i],_G[s.right..i]
        if not H:Safe(left) or not H:Safe(right) or (not left and not right) then break end
        styleFont(s,left,i); styleFont(s,right,i)
        s.nextLine=i+1
    end
end
local function restoreSlice(s)
    local slice=s.slice
    if available(slice) and s.alpha~=nil then slice:SetAlpha(s.alpha) end
    s.slice,s.alpha=nil,nil
end
local function muteBackdrop(tip,s,key,get,set)
    if not get or not set then return end
    local r,g,b,a=T:Call(get,tip)
    if not T:Number(r) or not T:Number(g) or not T:Number(b) or not T:Number(a) or a==0 then return end
    if not s[key] then s[key]={r,g,b,a} end
    T:Call(set,tip,r,g,b,0)
end
local function prepare(tip,s)
    local level=T:Call(tip.GetFrameLevel,tip)
    if T:Number(level) then
        local below=math.max(0,level-1)
        if s.plate:GetFrameLevel()~=below then s.plate:SetFrameLevel(below) end
    end
    local slice=tip.NineSlice
    if not H:Safe(slice) then return end
    if s.slice~=slice then restoreSlice(s) end
    if available(slice) and slice.GetAlpha and slice.SetAlpha then
        local alpha=T:Call(slice.GetAlpha,slice)
        if T:Number(alpha) and alpha~=0 then
            if s.alpha==nil then s.slice,s.alpha=slice,alpha end
            slice:SetAlpha(0)
        end
    elseif not slice then
        -- Legacy clients own the backdrop directly instead of a NineSlice.
        muteBackdrop(tip,s,"background",tip.GetBackdropColor,tip.SetBackdropColor)
        muteBackdrop(tip,s,"border",tip.GetBackdropBorderColor,tip.SetBackdropBorderColor)
    end
    styleLines(s)
end
local function onShow(tip)
    if InCombatLockdown() or not available(tip) then return end
    local s=skins[tip]
    if s and s.enabled then prepare(tip,s) end
end
local function restore(tip,s)
    s.enabled=false; s.plate:Hide()
    restoreSlice(s)
    if s.background then T:Call(tip.SetBackdropColor,tip,unpack(s.background)); s.background=nil end
    if s.border then T:Call(tip.SetBackdropBorderColor,tip,unpack(s.border)); s.border=nil end
    for t,font in pairs(s.fonts) do
        if available(t) then T:Call(t.SetFont,t,unpack(font)) end
        s.fonts[t]=nil
    end
    s.nextLine=1
end
local function attach(tip,name)
    local locale=T:Call(GetLocale)
    local s={plate=createPlate(tip),fonts={},left=name.."TextLeft",right=name.."TextRight",nextLine=1,
        keepNativeFonts=locale=="koKR" or locale=="zhCN" or locale=="zhTW"}
    skins[tip]=s
    tip:HookScript("OnShow",onShow)
    return s
end
function S:Tooltips(newOnly)
    if not FS.initialized or not FS.db or InCombatLockdown() then return end
    local enabled=not FS.db.extras or FS.db.extras.nativeWindows~=false
    local p=FS.Themes:Palette()
    for _,name in ipairs(names) do
        local tip=_G[name]
        if available(tip) and tip.HookScript and tip.GetFrameLevel then
            local s=skins[tip]
            if enabled and (not newOnly or not s) then
                s=s or attach(tip,name)
                s.enabled=true
                paint(s.plate,p); prepare(tip,s)
                s.plate:Show()
            elseif not enabled and s and s.enabled then restore(tip,s) end
        end
    end
end
