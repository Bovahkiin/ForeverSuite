local _,FS=...
local B,H,T=FS.modules.Buffs,FS.HUD,FS.Tools
local alert={1,.40,.45}
local art=H.eclipseArt.."Tile-Minimal.png"
local skins={}
B.auraSkins=skins

local function available(r)
    return H:Safe(r) and (type(r)=="table" or type(r)=="userdata") and not (r.IsForbidden and r:IsForbidden())
end
local function writable(button)
    if not available(button) then return false end
    return not InCombatLockdown() or T:Call(button.IsProtected,button)==false
end
local function texture(owner,layer,level)
    local t=owner:CreateTexture(nil,layer,nil,level)
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    return t
end
local function fill(t,c,alpha) t:SetColorTexture(c[1],c[2],c[3],alpha or 1) end
local function ink(kind,p)
    if kind=="HARMFUL" then return alert end
    return kind=="HELPFUL" and p.accent or p.secondary
end

-- Keep the game's aura button, click target, timer, cooldown and visibility.
-- Only textures are attached. No children are added to an aura layout pool.
local function createArt(s)
    local b=s.owner
    s.back=texture(b,"BACKGROUND",-7)
    s.rim=texture(b,"OVERLAY",2)
    s.rail=texture(b,"OVERLAY",3)
end
local function anchor(s,icon)
    s.icon=icon
    s.back:ClearAllPoints()
    s.back:SetPoint("TOPLEFT",icon,"TOPLEFT",-1,1)
    s.back:SetPoint("BOTTOMRIGHT",icon,"BOTTOMRIGHT",1,-1)
    s.rim:SetTexture(art); s.rim:ClearAllPoints(); s.rim:SetAllPoints(icon)
    s.rail:ClearAllPoints()
    s.rail:SetPoint("TOPLEFT",icon,"TOPLEFT",1,0)
    s.rail:SetPoint("TOPRIGHT",icon,"TOPRIGHT",-1,0)
    s.rail:SetHeight(2)
end
local function paint(s,p)
    if s.palette==p and s.painted==s.kind then return end
    local c=ink(s.kind,p)
    fill(s.back,p.surface,.98)
    s.rim:SetVertexColor(c[1],c[2],c[3],1)
    fill(s.rail,c,.94)
    s.back:Show(); s.rim:Show(); s.rail:Show()
    local harmful=s.kind=="HARMFUL"
    if harmful and not s.mark then
        s.chip=texture(s.owner,"OVERLAY",4)
        s.chip:SetSize(10,9)
        s.mark=texture(s.owner,"OVERLAY",5)
        s.mark:SetSize(6,2); s.mark:SetPoint("CENTER",s.chip,"CENTER")
    end
    if s.mark then
        s.chip:ClearAllPoints(); s.chip:SetPoint("TOPLEFT",s.icon,"TOPLEFT",0,1)
        fill(s.chip,c); fill(s.mark,p.surface)
        s.mark:SetShown(harmful); s.chip:SetShown(harmful)
    end
    s.palette,s.painted=p,s.kind
end
local function setFace(region)
    if not available(region) or not region.GetFont or not region.SetFont then return end
    local file,size,flags=T:Call(region.GetFont,region)
    if not file or not T:Number(size) then return end
    region:SetFont(FS.boldFont,size,"OUTLINE")
    return {region,file,size,flags or ""}
end
local function restoreFace(face)
    if face and available(face[1]) then face[1]:SetFont(face[2],face[3],face[4]) end
end
local function restore(s)
    if not s.palette then return end
    s.back:Hide(); s.rim:Hide(); s.rail:Hide()
    if s.mark then s.mark:Hide(); s.chip:Hide() end
    if s.coords and available(s.icon) then s.icon:SetTexCoord(unpack(s.coords)) end
    if s.frameAlpha and available(s.frame) then s.frame:SetAlpha(s.frameAlpha) end
    restoreFace(s.duration); restoreFace(s.count)
    s.frame,s.frameAlpha,s.duration,s.count,s.coords,s.palette=nil,nil,nil,nil,nil,nil
end
local function named(b,name,key)
    return b[key] or name and _G[name..key]
end
-- A reused slot can switch between buffs and weapon enchants without
-- changing the child count. Schedule one refresh only when its kind changes.
local function slotChanged(button,kind)
    local s=skins[button]
    if not s or not s.palette or not H:Safe(kind) or not kind then return end
    local expected=kind=="TempEnchant" and "ENCHANT"
        or (kind=="Debuff" or kind=="DeadlyDebuff") and "HARMFUL" or "HELPFUL"
    if expected~=s.kind then B:QueueAuraSkin("SLOT_CHANGED") end
end
local function skin(b,kind,p)
    if not writable(b) or not b.CreateTexture then return end
    local name=b.GetName and T:Call(b.GetName,b)
    local icon=b.Icon or b.icon or name and _G[name.."Icon"]
    if not available(icon) or not icon.SetTexCoord or not icon.GetTexCoord then return end
    local auraType=T:Text(b.auraType)
    if (name and name:match("^TempEnchant")) or auraType=="TempEnchant"
        or (auraType=="" and T:Number(b.tempEnchantIndex)) then kind="ENCHANT"
    elseif auraType=="Debuff" or auraType=="DeadlyDebuff" then kind="HARMFUL" end
    local s=skins[b]
    if not s then
        s={owner=b}; skins[b]=s
        createArt(s)
    elseif s.icon~=icon or s.kind~=kind then restore(s) end
    if not s.hooked and not InCombatLockdown() and type(b.UpdateAuraType)=="function" then
        hooksecurefunc(b,"UpdateAuraType",slotChanged); s.hooked=true
    end
    if not s.palette then
        anchor(s,icon); s.kind=kind
        local coords={T:Call(icon.GetTexCoord,icon)}
        if #coords==4 or #coords==8 then
            s.coords=coords; icon:SetTexCoord(.07,.93,.07,.93)
        end
        -- Preserve the native dispel-school border underneath the warning rail.
        local border=kind~="HARMFUL" and ((kind=="ENCHANT" and b.TempEnchantBorder) or named(b,name,"Border") or b.IconBorder)
        if available(border) and border~=icon and border.GetAlpha and border.SetAlpha then
            local alpha=T:Call(border.GetAlpha,border)
            if T:Number(alpha) then
                s.frame,s.frameAlpha=border,alpha; border:SetAlpha(0)
            end
        end
        s.duration=setFace(named(b,name,"Duration") or b.durationText or b.duration)
        s.count=setFace(named(b,name,"Count") or b.countText or b.count)
    end
    paint(s,p)
end

-- Discover both pooled aura containers and the fixed Classic button names.
-- Only revisit a populated pool when its size changes or its layout is reset.
local roots={
    {name="BuffFrame",kind="HELPFUL",prefix="BuffButton",limit=40},
    {name="DebuffFrame",kind="HARMFUL",prefix="DebuffButton",limit=40},
    {name="TemporaryEnchantFrame",kind="ENCHANT",prefix="TempEnchant",limit=3},
}
local function children(kind,p,pooled,...)
    for i=1,select("#",...) do
        local b=select(i,...)
        -- Older BuffFrame layouts also parent unrelated controls here.
        if pooled or (available(b) and (b.Duration or b.Count or b.durationText or b.IconBorder)) then
            skin(b,kind,p)
        end
    end
end
local function discover(p,force)
    local deadly=_G.DeadlyDebuffFrame
    if available(deadly) and deadly.Debuff then skin(deadly.Debuff,"HARMFUL",p) end
    for _,root in ipairs(roots) do
        local host=_G[root.name]
        local pool=available(host) and (host.AuraContainer or host)
        if available(pool) and pool.GetChildren then
            local n=T:Call(pool.GetNumChildren,pool)
            if force or not n or root.pool~=pool or root.count~=n then
                children(root.kind,p,pool~=host,pool:GetChildren())
                root.pool,root.count=pool,n
            end
        end
        if force or _G[root.prefix..((root.found or 0)+1)] then
            local found=0
            for i=1,root.limit do
                local b=_G[root.prefix..i]
                if b then skin(b,root.kind,p); found=i end
            end
            root.found=found
        end
    end
end
function B:RestoreAuraSkins()
    for b,s in pairs(skins) do if writable(b) then restore(s) end end
end
local function discoverLater()
    B.auraQueued=nil
    local force=B.auraForce; B.auraForce=nil
    if FS:IsModuleEnabled("Buffs") and B:Data().styleAuras then discover(FS.Themes:Palette(),force) end
end
function B:QueueAuraSkin(event)
    if not self:Data().styleAuras then return end
    if event=="UNIT_AURA" and not (_G.BuffFrame or _G.DebuffFrame or _G.BuffButton1 or _G.DebuffButton1) then return end
    if event~="UNIT_AURA" then self.auraForce=true end
    if self.auraQueued then return end
    self.auraQueued=true
    C_Timer.After(.12,discoverLater)
end

local function paintReminder(f,p)
    f:SetBackdropColor(unpack(p.card))
    f:SetBackdropBorderColor(unpack(p.border))
    fill(f.rail,p.secondary); fill(f.badge,p.selected)
    f.heading:SetTextColor(unpack(p.secondary))
    f.text:SetTextColor(.95,.94,1)
end
function B:CreateReminderCard()
    local f=CreateFrame("Frame","ForeverSuiteBuffReminder",UIParent,"BackdropTemplate")
    self.reminder=f
    f.fsThemeTransparent=true; H:Skin(f)
    f:SetSize(260,54); f:SetPoint("TOP",0,-100); f:EnableMouse(false)
    f.rail=texture(f,"ARTWORK",1); f.rail:SetWidth(2)
    f.rail:SetPoint("TOPLEFT",1,-1); f.rail:SetPoint("BOTTOMLEFT",1,1)
    f.badge=texture(f,"ARTWORK",1); f.badge:SetSize(30,30); f.badge:SetPoint("TOPLEFT",12,-12)
    f.icon=texture(f,"OVERLAY",1); f.icon:SetTexCoord(.07,.93,.07,.93)
    f.icon:SetSize(28,28); f.icon:SetPoint("CENTER",f.badge,"CENTER")
    f.heading=H:Label(f,(FS.L.M_BUFFS_MISSING_BUFF:gsub(":%s*$","")),52,-8,196)
    f.heading.fsFace=FS.boldFont; FS:ApplyFont(f.heading,11)
    f.text=H:Label(f,"",52,-25,196); FS:ApplyFont(f.text,13)
    paintReminder(f,FS.Themes:Palette())
    return f
end
function B:FillReminderCard(f,value,width,spellID)
    -- One card can summarize multiple auras. Keep the artwork in step with
    -- the first name, even when two ranks have the same localized label.
    if spellID~=f.firstSpell or not f.art then
        f.firstSpell=spellID
        f.art=H:SpellTexture(spellID)
        f.icon:SetTexture(f.art or 134400)
    end
    if f.lastNames==value and f.lastWidth==width and f.generation==FS.fontGeneration then return end
    f.lastNames,f.lastWidth,f.generation=value,width,FS.fontGeneration
    f:SetWidth(width)
    local top=H:TextHeight(f.heading,width-64,1)+10
    f.text:ClearAllPoints(); f.text:SetPoint("TOPLEFT",52,-top)
    f.text:SetText(value)
    f:SetHeight(math.max(54,H:TextHeight(f.text,width-64,4)+top+9))
end

-- The overview reuses the tool library's nine rows. Leave row.text intact
-- for search, the tooltip and keyboard selection.
local labels={HELPFUL=FS.L.M_BUFFS_BUFF,HARMFUL=FS.L.M_BUFFS_DEBUFF,REMINDER=FS.L.M_BUFFS_MISSING}
for key,label in pairs(labels) do labels[key]=label:gsub("[%[%]]",""):gsub("%s+$","") end
local function decorateOverview(self,p)
    local f=self.window
    if not f or not f:IsShown() then return end
    for _,button in ipairs(f.cells) do
        local row=button.row
        if row then
            local kind=row.kind or "ENCHANT"
            local c=ink(kind,p)
            button.auraArt=FS.Eclipse:GameIcon(button,row.icon or 134400)
            if not button.auraRim then
                local rim=texture(button,"OVERLAY",1); button.auraRim=rim
                rim:SetTexture(art); rim:SetAllPoints(button.auraArt)
            end
            button.auraRim:SetVertexColor(unpack(c))
            if row.caption then
                button:SetText(row.caption)
                FS.Eclipse:Value(button,labels[kind]..(row.detail and "   ·   "..row.detail or ""))
                button.fsEclipseValue:SetTextColor(unpack(c))
            else FS.Eclipse:Value(button,nil) end
        end
    end
end
local render=B.Render
function B:Render()
    render(self)
    decorateOverview(self,FS.Themes:Palette())
end
function B:RefreshHUDTheme(p)
    if self.reminder then paintReminder(self.reminder,p) end
    if InCombatLockdown() then return end
    if FS:IsModuleEnabled("Buffs") and self:Data().styleAuras then
        discover(p,true)
        for b,s in pairs(skins) do
            if s.palette and available(b) then paint(s,p) end
        end
    else self:RestoreAuraSkins() end
    decorateOverview(self,p)
end
