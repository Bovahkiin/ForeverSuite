local _,FS=...
local T={frames=setmetatable({},{__mode="k"}),fonts=setmetatable({},{__mode="k"})}; FS.Themes=T
T.paints=setmetatable({},{__mode="k"})
T.borders=setmetatable({},{__mode="k"})
T.names={"Celestial Titan","Void Forge","Emerald Dream","Die-Hard Minimalist"}
T.migrated={
    ["Celestial Forge"]="Celestial Titan",
    ["Astral Glass"]="Celestial Titan",
    ["Royal Aether"]="Celestial Titan",
    ["Azeroth Heritage"]="Celestial Titan",
    ["Obsidian Arcana"]="Void Forge",
    ["Ember Bastion"]="Void Forge",
    ["Verdant Relic"]="Emerald Dream",
    ["Cartographer"]="Emerald Dream",
    ["Titanium Signal"]="Die-Hard Minimalist",
    ["Glacial Prism"]="Die-Hard Minimalist",
    ["Runestone"]="Die-Hard Minimalist",
}
FS.defaults.appearance={theme="Celestial Titan"}
local path="Interface\\AddOns\\ForeverSuite\\Assets\\Themes\\"
local assets={}
-- Stable identifiers allow importing existing profiles and theme posts.
local names={[0]="Moonstone","Eclipse","Solstice","Verdigris","Polaris"}
local function color(hex)
    return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5),16)/255}
end
local function palette(accent,secondary,surface,sidebar,card,border,button,selected,header)
    return {accent=color(accent),secondary=color(secondary),surface=color(surface),
        sidebar=color(sidebar),slot=color(sidebar),card=color(card),border=color(border),
        button=color(button),selected=color(selected),headerTop=color(header),headerBot=color(surface)}
end
local palettes={
    [0]=palette("b8b8cd","e3d7bd","0e0e16","0b0b10","171820","383844","1b1b25","292935","222330"),
    [1]=palette("aa91ff","e0b87a","0c0d16","10111c","151622","38374d","171823","302849","211e35"),
    [2]=palette("deb370","f3ddd0","100e14","15121a","201c23","4d4036","221e24","392d23","33271e"),
    [3]=palette("5ecdbb","ecd2a2","091316","0d181c","122025","294448","13232a","183c3e","163338"),
    [4]=palette("92baff","cde8fa","0a101d","0e1725","131f32","344865","182338","213960","192c4b"),
}
function T:DisplayName(key)
    return names[type(key)=="number" and key or self:Index(key)] or (key=="Legacy" and names[0]) or key
end
function T:Index(name)
    for i,value in ipairs(self.names) do if value==name then return i end end
end
function T:Current() return FS.db and FS.db.appearance and self:Index(FS.db.appearance.theme) end
function T:Palette(previewIndex)
    -- A validated community preview can supply a palette without installing it.
    if type(previewIndex)=="table" then return previewIndex end
    if previewIndex==nil and self.custom then return self.custom end
    local index
    if previewIndex==false then index=0 else index=previewIndex or self:Current() or 0 end
    return palettes[index] or palettes[0]
end
function T:Accent(previewIndex)
    if previewIndex==nil and self.custom then return unpack(self.custom.accent) end
    return unpack(self:Palette(previewIndex).accent)
end
function T:Color(r,g,b,a,strength)
    local p=self:Palette()
    strength=strength or 1
    if strength<=.65 and p and p.border then
        local scale=math.min(1,strength/.55)
        return p.border[1]*scale,p.border[2]*scale,p.border[3]*scale,a
    end
    local tint=p.accent
    return tint[1]*strength,tint[2]*strength,tint[3]*strength,a
end
function T:Paint(target,method,r,g,b,a,strength)
    local state=self.paints[target]
    if not state then state={}; self.paints[target]=state end
    local values=state[method]
    if values then
        values[1],values[2],values[3],values[4],values[5]=r,g,b,a,strength
    else state[method]={r,g,b,a,strength} end
    if method=="SetBackdropBorderColor" then self.borders[target]=nil end
    target[method](target,self:Color(r,g,b,a,strength))
end
function T:DefaultBorder(frame)
    local c=self:Palette().border
    local r,g,b,a=c[1],c[2],c[3],.95
    frame:SetBackdropBorderColor(r,g,b,a)
    self.borders[frame]={r,g,b,a}
end
function T:Asset(index,kind)
    local theme=assets[index]
    if not theme then theme={}; assets[index]=theme end
    if not theme[kind] then theme[kind]=path..string.format("%02d",index).."-"..kind..".png" end
    return theme[kind]
end
-- These controls affect window chrome only. Do not fade the parent frame:
-- text, controls and status indicators must retain their own opacity.
local function windowStyle(value)
    if type(value)~="table" or type(value.opacity)~="number" or value.opacity~=value.opacity then return end
    return {opacity=math.max(40,math.min(100,math.floor(value.opacity))),
        background=value.background=="Textured" and "Textured" or "Solid",
        trim=value.trim=="Bold" and "Bold" or "Fine"}
end
function T:WindowSurface(frame,style,palette)
    if frame.fsFlatSkin or frame.fsEmbeddedInConfig then return end
    local state=self.frames[frame]
    if not state then state={kind="Panel"}; self.frames[frame]=state end
    local edge=style and style.trim=="Bold" and 2 or 1
    if (state.edge or 1)~=edge then
        frame:SetBackdrop({bgFile=FS.HUD.texture,edgeFile=FS.HUD.texture,edgeSize=edge})
        state.edge=edge
    end
    local fill=palette.surface
    local opacity=style and style.opacity/100 or 1
    frame:SetBackdropColor(fill[1],fill[2],fill[3],opacity)
    frame:SetBackdropBorderColor(unpack(palette.border))
    local textured=style and style.background=="Textured"
    if textured and not state.texture then
        local t=frame:CreateTexture(nil,"BACKGROUND",nil,2)
        t.ignoreInLayout=true; t.fsSuiteStyle=true
        t:SetPoint("TOPLEFT",2,-2); t:SetPoint("BOTTOMRIGHT",-2,2)
        t:SetTexCoord(.21,.79,.21,.79)
        state.texture=t
    end
    if state.texture then
        if textured then
            state.texture:SetTexture(self:Asset(state.preview or self:Current() or 1,"Panel"))
            state.texture:SetAlpha(opacity*.20)
        end
        state.texture:SetShown(textured==true)
    end
end
function T:Normalize()
    FS:ApplyDefaults(FS.db.appearance,FS.defaults.appearance)
    local mapped=self.migrated[FS.db.appearance.theme]
    if mapped then FS.db.appearance.theme=mapped end
    if FS.db.appearance.theme~="Legacy" and not self:Index(FS.db.appearance.theme) then FS.db.appearance.theme="Legacy" end
    local spec=FS.Community:Theme(FS.db.appearance.community)
    if spec and spec.base~=FS.db.appearance.theme then spec=nil end
    FS.db.appearance.community=spec
    self.custom=spec and FS.Community:Palette(spec) or nil
    self.editor=self:Current() and windowStyle(FS.db.appearance.editor) or nil
    FS.db.appearance.editor=self.editor
end
-- Theme previews can have their own palette. Ordinary controls use solid
-- surfaces, so they don't need nine textures and a size handler per element.
function T:Register(frame,kind,previewIndex)
    if not frame or frame.fsThemeTransparent or frame.fsFlatSkin or (frame.IsForbidden and frame:IsForbidden()) then return end
    local state=self.frames[frame]
    if not state then state={kind=kind or "Panel"}; self.frames[frame]=state end
    if kind then state.kind=kind end
    state.preview=previewIndex
    if previewIndex~=nil and frame.SetBackdropColor then
        local p=self:Palette(previewIndex)
        local bg=state.kind=="Button" and p.button or p.surface
        frame:SetBackdropColor(bg[1],bg[2],bg[3],1)
        frame:SetBackdropBorderColor(unpack(p.border))
    end
end
function T:ReleaseFont(region)
    local state=self.fonts[region]
    if state then region:SetTextColor(unpack(state)); self.fonts[region]=nil end
end
function T:Font(region,previewIndex)
    if not region or region.fsStorageText or not region.SetTextColor then return end
    local state=self.fonts[region]
    if state then region:SetTextColor(unpack(state)); self.fonts[region]=nil end
end
function T:Refresh()
    if not FS.db or InCombatLockdown() then self.pending=true; return false end
    self.pending=false; self:Normalize()
    -- Only recolor borders that still have the default chrome color.
    for frame,previous in pairs(self.borders) do
        local r,g,b,a=frame:GetBackdropBorderColor()
        if r and g and b and a and math.abs(r-previous[1])<.001 and math.abs(g-previous[2])<.001
            and math.abs(b-previous[3])<.001 and math.abs(a-previous[4])<.001 then
            self:DefaultBorder(frame)
        else self.borders[frame]=nil end
    end
    for target,methods in pairs(self.paints) do
        for method,values in pairs(methods) do target[method](target,self:Color(unpack(values))) end
    end
    FS.Eclipse:RefreshSurfaces()
    for frame,state in pairs(self.frames) do
        if not frame.fsThemeSample and not frame.fsEclipseRole and not frame.fsEmbeddedInConfig then
            if state.preview~=nil then self:Register(frame,state.kind,state.preview)
            elseif frame.fsWindowBase then self:WindowSurface(frame,self.editor,self:Palette()) end
        end
    end
    for region in pairs(self.fonts) do self:Font(region) end
    FS:RefreshMenuIcons(self:Current())
    local bags=FS.modules.Bags
    if bags and bags.RefreshStorageTheme then bags:RefreshStorageTheme() end
    local p=self:Palette()
    if bags.RefreshSidebarTheme then bags:RefreshSidebarTheme(p) end
    FS.modules.Bank:RefreshBankTheme()
    if FS.modules.Character.RefreshCharacterTheme then FS.modules.Character:RefreshCharacterTheme(p) end
    if FS.GamePanels and FS.GamePanels.active then FS.GamePanels.active:Refresh() end
    local units=FS.modules.UnitFrames
    units:RefreshHUDTheme(p)
    units:RefreshGroupTheme(p)
    FS.modules.Nameplates:RefreshHUDTheme(p)
    FS.modules.Buffs:RefreshHUDTheme(p)
    FS.modules.LootFeed:RefreshFeedTheme(p)
    FS.modules.Combat:PaintMeterRows()
    -- Once initialized, Style:Refresh also paints the native action bars.
    if not FS.initialized or not FS.Style then FS.modules.ActionBars:ApplyAppearance() end
    if FS.Layout and FS.Layout.studioMode then FS.Layout:UpdateStudio() end
    if FS.modules.Quests.RefreshTrackerTheme then FS.modules.Quests:RefreshTrackerTheme() end
    if FS.modules.Gear.PaintIndicator then FS.modules.Gear:PaintIndicator() end
    if FS.WindowManager then FS.WindowManager:PaintExperience() end
    if FS.modules and FS.modules.Combat and FS.modules.Combat.PaintSwingTimer then FS.modules.Combat:PaintSwingTimer() end
    if FS.Style then FS.Style:Refresh() end
    return true
end
function T:Set(name,community,editor)
    if name~="Legacy" and not self:Index(name) then return false end
    if FS.databaseReadOnly or InCombatLockdown() or FS.modules.Vendor.busy then return false end
    if community and (not FS.Community:Theme(community) or community.base~=name) then return false end
    FS.db.appearance.editor=editor
    FS.db.appearance.community=community
    FS.db.appearance.theme=name
    local applied=self:Refresh()
    if applied then
        if FS.RefreshConfig then FS:RefreshConfig() end
        FS.Plugins:Emit("theme",name,community and community.name)
    end
    return applied
end
local events=CreateFrame("Frame"); T.events=events; FS:RegisterClientEvent(events,"PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent",function() if T.pending then T:Refresh() end end)
