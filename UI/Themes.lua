local _,FS=...
local T={frames=setmetatable({},{__mode="k"}),fonts=setmetatable({},{__mode="k"}),crests=setmetatable({},{__mode="k"})}; FS.Themes=T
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
local accents={{.94,.76,.35},{.76,.41,1},{.28,.91,.54},{.13,.83,.93}}
local palettes={
    [0]={
        accent={.12,.72,.86},secondary={.95,.68,.24},
        surface={.09,.11,.145},sidebar={.022,.031,.047},
        headerTop={.14,.17,.22},headerBot={.12,.15,.20},
        card={.06,.08,.11},border={.16,.22,.29},button={.08,.11,.15},selected={.12,.16,.22},slot={.035,.045,.06},
    },
    [1]={ -- Celestial Titan: Midnight starry navy, antique gold trim, astral cyan accent
        accent={.94,.76,.35},secondary={.29,.85,1},
        surface={.09,.12,.19},sidebar={.045,.07,.13},
        headerTop={.15,.22,.35},headerBot={.10,.15,.25},
        card={.075,.115,.19},border={.76,.60,.28},button={.09,.14,.24},selected={.15,.23,.38},slot={.045,.07,.13},
    },
    [2]={ -- Void Forge: Deep charcoal obsidian, forged iron trim, void violet + ember accents
        accent={.76,.41,1},secondary={.86,.34,.16},
        surface={.11,.09,.14},sidebar={.065,.05,.085},
        headerTop={.18,.13,.24},headerBot={.11,.085,.15},
        card={.10,.08,.13},border={.45,.41,.50},button={.14,.11,.18},selected={.24,.14,.35},slot={.06,.045,.08},
    },
    [3]={ -- Emerald Dream: Ancient woodland moss, jade-silver trim, luminous emerald accent
        accent={.28,.91,.54},secondary={.74,.86,.66},
        surface={.09,.14,.11},sidebar={.05,.085,.065},
        headerTop={.13,.22,.16},headerBot={.09,.15,.11},
        card={.08,.14,.10},border={.48,.64,.50},button={.10,.18,.13},selected={.14,.28,.19},slot={.045,.08,.06},
    },
    [4]={ -- Die-Hard Minimalist: Matte neutral dark graphite, quiet slate border, surgical cyan accent
        accent={.13,.83,.93},secondary={.58,.65,.74},
        surface={.11,.13,.16},sidebar={.08,.095,.115},
        headerTop={.15,.175,.21},headerBot={.11,.13,.16},
        card={.125,.145,.18},border={.26,.30,.36},button={.15,.18,.22},selected={.13,.23,.29},slot={.08,.095,.12},
    },
}
function T:Index(name)
    for i,value in ipairs(self.names) do if value==name then return i end end
end
function T:Current() return FS.db and FS.db.appearance and self:Index(FS.db.appearance.theme) end
function T:Palette(previewIndex)
    if previewIndex==nil and self.custom then return self.custom end
    local index
    if previewIndex==false then index=0 else index=previewIndex or self:Current() or 0 end
    return palettes[index] or palettes[0]
end
function T:Accent(previewIndex)
    if previewIndex==nil and self.custom then return unpack(self.custom.accent) end
    return unpack(accents[previewIndex or self:Current() or 1])
end
function T:Color(r,g,b,a,strength)
    local index=self:Current()
    if not index then return r,g,b,a end
    local p=self.custom or palettes[index]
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
    state[method]={r,g,b,a,strength}
    if method=="SetBackdropBorderColor" then self.borders[target]=nil end
    target[method](target,self:Color(r,g,b,a,strength))
end
function T:DefaultBorder(frame)
    local index=self:Current()
    local r,g,b,a
    if index and palettes[index] then
        local c=(self.custom or palettes[index]).border
        r,g,b,a=c[1],c[2],c[3],.9
    else r,g,b,a=.12,.72,.86,.85 end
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
    local state=self.frames[frame]
    if not state then return end
    local edge=style and style.trim=="Bold" and 3 or 1
    if (state.edge or 1)~=edge then
        frame:SetBackdrop({bgFile=FS.HUD.texture,edgeFile=FS.HUD.texture,edgeSize=edge})
        state.edge=edge
    end
    if style then
        local c=palette.surface
        frame:SetBackdropColor(c[1],c[2],c[3],style.opacity/100)
        local border=palette.border
        frame:SetBackdropBorderColor(border[1],border[2],border[3],1)
        self.borders[frame]=nil
    elseif frame.fsWindowBase then
        frame:SetBackdropColor(unpack(frame.fsWindowBase))
        if frame==FS.window then frame:SetBackdropBorderColor(.16,.22,.29,1)
        else self:DefaultBorder(frame) end
    end
    if state.parts then
        local alpha=style and (style.background=="Textured" and style.opacity*.003 or 0) or 1
        for _,part in ipairs(state.parts) do part:SetAlpha(alpha) end
    end
    state.styled=style~=nil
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
function T:Size(frame,state)
    local corner
    if frame.fsThemeBorderOnly then corner=state.kind=="Button" and 4 or 2
    else
        local width,height=frame:GetWidth(),frame:GetHeight()
        if not FS.HUD:Safe(width) or not FS.HUD:Safe(height) then return end
        corner=math.max(3,math.min(state.kind=="Button" and 10 or 18,width/3,height/3))
    end
    if state.corner==corner then return end; state.corner=corner
    for _,i in ipairs({1,3,7,9}) do state.parts[i]:SetSize(corner,corner) end
    for _,i in ipairs({2,8}) do state.parts[i]:SetHeight(corner) end
    for _,i in ipairs({4,6}) do state.parts[i]:SetWidth(corner) end
end
function T:Register(frame,kind,previewIndex)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
    if frame.fsThemeTransparent then return end
    local state=self.frames[frame]
    if not state then state={kind=kind or "Panel"}; self.frames[frame]=state end
    if kind then state.kind=kind end
    local index
    if previewIndex==false then index=nil else index=previewIndex or self:Current() end
    if index and not state.parts then
        state.parts={}
        -- Fixed corner geometry and stretched middle strips keep the rendered
        -- texture bevels intact at every window aspect ratio. No native anchors.
        for row=0,2 do for col=0,2 do
            local idx=row*3+col+1
            local layer=idx==5 and "BACKGROUND" or "BORDER"
            local sub=idx==5 and 1 or 3
            local p=frame:CreateTexture(nil,layer,nil,sub); p.ignoreInLayout=true; p.fsSuiteStyle=true
            local uv={0,.18,.82,1}; p:SetTexCoord(uv[col+1],uv[col+2],uv[row+1],uv[row+2]); state.parts[#state.parts+1]=p
        end end
        local p=state.parts
        p[1]:SetPoint("TOPLEFT"); p[3]:SetPoint("TOPRIGHT"); p[7]:SetPoint("BOTTOMLEFT"); p[9]:SetPoint("BOTTOMRIGHT")
        p[2]:SetPoint("TOPLEFT",p[1],"TOPRIGHT"); p[2]:SetPoint("TOPRIGHT",p[3],"TOPLEFT")
        p[8]:SetPoint("BOTTOMLEFT",p[7],"BOTTOMRIGHT"); p[8]:SetPoint("BOTTOMRIGHT",p[9],"BOTTOMLEFT")
        p[4]:SetPoint("TOPLEFT",p[1],"BOTTOMLEFT"); p[4]:SetPoint("BOTTOMLEFT",p[7],"TOPLEFT")
        p[6]:SetPoint("TOPRIGHT",p[3],"BOTTOMRIGHT"); p[6]:SetPoint("BOTTOMRIGHT",p[9],"TOPRIGHT")
        p[5]:SetPoint("TOPLEFT",p[1],"BOTTOMRIGHT"); p[5]:SetPoint("BOTTOMRIGHT",p[9],"TOPLEFT")
        if not frame.fsThemeBorderOnly then frame:HookScript("OnSizeChanged",function() T:Size(frame,state) end) end
    end
    if state.parts then
        self:Size(frame,state)
        local asset=index and self:Asset(index,state.kind)
        if state.asset~=asset then
            for _,p in ipairs(state.parts) do
                p:SetShown(index~=nil)
                if asset then p:SetTexture(asset) end
            end
            state.asset=asset
        end
    end
    if frame.fsWindowBase and (self.editor or state.styled) then self:WindowSurface(frame,self.editor,self:Palette()) end
    if state.kind=="Button" and frame.GetNormalTexture then
        local normal=frame:GetNormalTexture()
        if normal then
            if state.normalAlpha==nil then state.normalAlpha=normal:GetAlpha() end
            normal:SetAlpha(index and 0 or state.normalAlpha)
        end
    end
end
function T:Crest(frame,previewIndex)
    if not frame or (frame.IsForbidden and frame:IsForbidden()) then return end
    local index
    if previewIndex==false then index=nil else index=previewIndex or self:Current() end
    local state=self.crests[frame]
    if not state then
        local tex=frame:CreateTexture(nil,"OVERLAY",nil,7)
        tex.ignoreInLayout=true; tex.fsSuiteStyle=true
        tex:SetSize(224,56); tex:SetPoint("CENTER",frame,"TOP",0,4)
        state={texture=tex}; self.crests[frame]=state
    end
    local asset=index and self:Asset(index,"Crest") or nil
    if state.asset~=asset then
        if asset then state.texture:SetTexture(asset) end
        state.asset=asset
    end
    state.texture:SetShown(index~=nil)
    return state.texture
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
    for frame,state in pairs(self.frames) do
        if not frame.fsThemeSample then self:Register(frame,state.kind) end
        for _,region in ipairs({frame:GetRegions()}) do if region.GetFont then self:Font(region) end end
    end
    for frame in pairs(self.crests) do self:Crest(frame) end
    for region in pairs(self.fonts) do self:Font(region) end
    FS:RefreshMenuIcons(self:Current())
    local bags=FS.modules.Bags
    if bags and bags.RefreshStorageTheme then bags:RefreshStorageTheme() end
    if FS.modules.ActionBars.ApplyAppearance then FS.modules.ActionBars:ApplyAppearance() end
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
