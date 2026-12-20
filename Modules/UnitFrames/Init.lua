local _, FS = ...
local U = { name = "UnitFrames", key = "unitFrames", frames = {}, originals = {} }; FS:RegisterModule(U.name, U)
local H = FS.HUD
function U:NormalizeSettings()
    H:Normalize(FS.db.unitFrames)
    local db = FS.db.unitFrames
    for _, unit in ipairs({ "player", "target" }) do
        db[unit].x = FS.modules.Vendor:ValidNumber(db[unit].x, -10000, 10000) or (unit == "player" and -430 or 430)
        db[unit].y = FS.modules.Vendor:ValidNumber(db[unit].y, 0, 2000) or 224
    end
end
-- The percentage needs a calculation the client may not allow in addon code. When the client
-- provides UnitHealthPercent, it is drawn directly; otherwise the percentage stays empty.
function U:ShowRestrictedPercent(unit,fontString)
    local getter=_G.UnitHealthPercent
    if type(getter)~="function" then fontString:SetText(""); return end
    local curve=_G.CurveConstants and _G.CurveConstants.ScaleTo100
    local ok,percent=pcall(getter,unit,true,curve)
    if ok and percent~=nil then self:ShowRestrictedText(fontString,"%.0f",percent) else fontString:SetText("") end
end
-- Restricted values cannot be read or calculated, but the game can still draw them directly.
-- If the client refuses, the text stays empty.
function U:ShowRestrictedText(fontString,format,...)
    local ok=pcall(fontString.SetFormattedText,fontString,format,...)
    if not ok then fontString:SetText("") end
end
-- Target and focus use a compact layout: no portrait, a big percentage on the right of the
-- health bar, and the absolute value small underneath. The health bar matches the player's.
function U:ApplyCompactStyle(f)
    f.compact=true; f.portrait:Hide(); f:SetSize(226,56)
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(0,0,0,0) end
    f.health:ClearAllPoints(); f.health:SetPoint("TOPLEFT",4,-4); f.health:SetSize(218,37)
    f.power:ClearAllPoints(); f.power:SetPoint("TOPLEFT",4,-43); f.power:SetSize(218,10)
    f.percent=H:Label(f.health,"",0,0,80); f.percent:ClearAllPoints(); f.percent:SetPoint("RIGHT",f.health,"RIGHT",-6,8)
    f.percent:SetJustifyH("RIGHT"); if f.percent.SetWordWrap then f.percent:SetWordWrap(false) end; FS:ApplyFont(f.percent,14,"OUTLINE")
    f.value:ClearAllPoints(); f.value:SetPoint("BOTTOMRIGHT",f.health,"BOTTOMRIGHT",-6,4); f.value:SetJustifyH("RIGHT")
    f.powerValue:ClearAllPoints(); f.powerValue:SetPoint("CENTER",f.power,"CENTER",0,0); FS:ApplyFont(f.powerValue,8,"OUTLINE")
    -- The level sits under the name, on the left, so it never meets the percentage on the right.
    if f.level then f.level:ClearAllPoints(); f.level:SetPoint("BOTTOMLEFT",f.health,"BOTTOMLEFT",6,4); f.level:SetJustifyH("LEFT") end
end
-- Hides the thin decorative theme border pieces (corners and edge strips) on a unit frame.
-- Thin 1-pixel lines, the bars, the background and the portrait image itself stay.
function U:StripFrameBorder(f)
    if not f or not f.GetRegions then return end
    for _,r in ipairs({f:GetRegions()}) do
        if r~=f.portrait and r.GetObjectType and r:GetObjectType()=="Texture" then
            local w,h=r:GetWidth() or 0,r:GetHeight() or 0
            local square=math.abs(w-h)<=2 and w>=40 and w<=50   -- the square ring around a portrait
            if (math.max(w,h)>=17 and math.min(w,h)<=30) or square then r:Hide() end
        end
    end
    -- The square frame around a portrait is a child frame, not a texture.
    for _,c in ipairs({f:GetChildren()}) do
        if c.GetObjectType and c:GetObjectType()=="Frame" then
            local w,h=c:GetWidth() or 0,c:GetHeight() or 0
            if math.abs(w-h)<=2 and w>=40 and w<=50 then c:Hide() end
        end
    end
end
function U:CreateUnit(unit)
    local f = CreateFrame("Button", "ForeverSuiteUnit" .. unit, UIParent, "SecureUnitButtonTemplate,BackdropTemplate")
    self.frames[unit] = f; H:Skin(f); f:SetSize(270, 58); f:SetClampedToScreen(true)
    f:SetAttribute("unit", unit); f:SetAttribute("type1", "target"); f:SetAttribute("type2", "togglemenu")
    f:SetAttribute("*type1", "target"); f:RegisterForClicks("AnyUp")
    f.portrait = f:CreateTexture(nil, "ARTWORK"); f.portrait:SetSize(46, 46)
    local right = unit == "target"; f.portrait:SetPoint(right and "TOPRIGHT" or "TOPLEFT", right and -4 or 4, -4)
    if unit=="player" then f.portrait:Hide() end
    local x = (right or unit=="player") and 4 or 54
    local barW = unit=="player" and 262 or 212
    f.health = CreateFrame("StatusBar", nil, f); f.health:SetSize(barW, 37); f.health:SetPoint("TOPLEFT", x, -4); f.health:SetStatusBarTexture(H.texture)
    local bg = f.health:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.10, 0.12, 0.16, 1)
    f.name = H:Label(f.health, "", 5, -5, 202); f.name:SetHeight(14)
    if unit=="player" or unit=="target" or unit=="focus" or unit=="pet" then
        f.level=H:Label(f.health,"",0,0,32); f.level:ClearAllPoints(); f.level:SetPoint("TOPRIGHT",f.health,"TOPRIGHT",-5,-5)
        f.level:SetJustifyH("RIGHT"); f.level:SetTextColor(.98,.85,.45,1); FS:ApplyFont(f.level,12,"OUTLINE")
        if f.name.SetMaxLines then f.name:SetMaxLines(1); f.level:SetMaxLines(1) end
        self:LayoutLevel(f)
    end
    f.value = H:Label(f.health, "", 0, 0, 180); f.value:ClearAllPoints(); f.value:SetPoint("BOTTOMLEFT", f.health, "BOTTOMLEFT", 6, 4); f.value:SetJustifyH("LEFT"); if f.value.SetWordWrap then f.value:SetWordWrap(false) end
    f.power = CreateFrame("StatusBar", nil, f); f.power:SetSize(barW, 12); f.power:SetPoint("TOPLEFT", x, -43); f.power:SetStatusBarTexture(H.texture)
    f.powerBG = f.power:CreateTexture(nil, "BACKGROUND"); f.powerBG:SetAllPoints(); f.powerBG:SetColorTexture(0.1, 0.12, 0.16, 1)
    f.powerValue=H:Label(f.power,"",0,0,212); f.powerValue:ClearAllPoints(); f.powerValue:SetPoint("CENTER", f.power, "CENTER", 0, 0); f.powerValue:SetJustifyH("CENTER"); if f.powerValue.SetWordWrap then f.powerValue:SetWordWrap(false) end; FS:ApplyFont(f.powerValue,9,"OUTLINE")
    f:SetScript("OnEnter", function(b) GameTooltip:SetOwner(b, "ANCHOR_TOP"); GameTooltip:SetUnit(unit); GameTooltip:Show() end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if unit=="pet" then self:CreatePetHappiness(f) end
    -- Existence/visibility is controlled by secure code even when targets change in combat.
    if unit=="player" then
        -- Theme-styled rested icon shown while resting in inns and cities.
        local badge=CreateFrame("Frame",nil,f.health,"BackdropTemplate")
        badge:SetSize(18,18); badge:SetPoint("TOPRIGHT",f.health,"TOPRIGHT",-38,-3)
        badge:SetBackdrop({ bgFile=H.texture, edgeFile=H.texture, edgeSize=1 })
        badge:SetBackdropColor(0.03,0.05,0.08,0.88)
        badge.icon=badge:CreateTexture(nil,"ARTWORK")
        badge.icon:SetPoint("TOPLEFT",2,-2); badge.icon:SetPoint("BOTTOMRIGHT",-2,2)
        badge.icon:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
        badge.icon:SetTexCoord(0.06,0.44,0.04,0.40)
        if badge.icon.SetDesaturated then badge.icon:SetDesaturated(true) end
        badge:EnableMouse(false); badge:Hide()
        f.rested=badge
    end
    if unit=="target" or unit=="focus" then self:ApplyCompactStyle(f) end
    self:StripFrameBorder(f)
    self:CreateCast(f); RegisterUnitWatch(f); return f
end
function U:LayoutLevel(f)
    if not f.level then return end
    local _,size=f.level:GetFont(); size=size or 12
    local width=math.max(32,size*2.2)
    f.level:SetSize(width,size+3); f.name:SetWidth(math.max(40,f.health:GetWidth()-width-18))
    f.levelGeneration=FS.fontGeneration
end
local roleCoords={
    TANK={0,19/64,22/64,41/64},
    HEALER={20/64,39/64,1/64,20/64},
    DAMAGER={20/64,39/64,22/64,41/64},
}
function U:RefreshUnit(unit)
    local f = self.frames[unit]; if not f or not UnitExists(unit) then return end
    if not f.fsBorderStripped then self:StripFrameBorder(f); f.fsBorderStripped = true end
    if f.rested then
        local resting=_G.IsResting and IsResting() and true or false
        f.rested:SetShown(resting)
        if resting then
            local ok,r,g,b=pcall(FS.Themes.Accent,FS.Themes)
            if not (ok and type(r)=="number") then r,g,b=1,0.82,0.2 end
            if f.rested.SetBackdropBorderColor then f.rested:SetBackdropBorderColor(r,g,b,0.9) end
            if f.rested.icon and f.rested.icon.SetVertexColor then f.rested.icon:SetVertexColor(r,g,b,1) end
        end
    end
    f.name:SetText(UnitName(unit))
    if f.level then
        local level=UnitLevel and UnitLevel(unit)
        f.level:SetText(H:Safe(level) and type(level)=="number" and level>0 and tostring(level) or "??")
        if f.levelGeneration~=FS.fontGeneration then self:LayoutLevel(f) end
    end
    local current, maximum = UnitHealth(unit), UnitHealthMax(unit)
    f.health:SetMinMaxValues(0, maximum); f.health:SetValue(current)
    if H:Safe(current) and H:Safe(maximum) and type(current) == "number" and type(maximum) == "number" and maximum > 0 then
        local dead = UnitIsDeadOrGhost(unit)
        if f.compact then
            f.percent:SetText(H:Safe(dead) and dead and "" or (math.floor(current / maximum * 100 + 0.5) .. ""))
            f.value:SetText(H:Safe(dead) and dead and "Dead" or H:Number(current))
        else
            f.value:SetText(H:Safe(dead) and dead and "Dead" or (H:Number(current) .. " | " .. math.floor(current / maximum * 100 + 0.5) .. "%"))
        end
    elseif not H:Safe(current) then
        self:ShowRestrictedText(f.value,"%s",current)
        if f.compact then self:ShowRestrictedPercent(unit,f.percent) end
    else f.value:SetText("") end
    f.health:SetStatusBarColor(H:Color(unit))
    local _,classFile=FS.Tools:Call(UnitClass,unit)
    local classColor=UnitIsPlayer(unit) and H:Safe(classFile) and type(classFile)=="string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if classColor then f.name:SetTextColor(classColor.r,classColor.g,classColor.b) else f.name:SetTextColor(1,1,1) end
    if f.classIcon then
        if UnitIsPlayer(unit) and H:Safe(classFile) and type(classFile)=="string" then
            local coords=_G.CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
            if coords then f.classIcon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles"); f.classIcon:SetTexCoord(coords[1],coords[2],coords[3],coords[4]); f.classIcon:SetSize(18,18); f.classIcon:Show()
            else f.classIcon:Hide() end
        else f.classIcon:Hide() end
    end
    if f.roleIcon then
        local role=FS.Tools:Call(UnitGroupRolesAssigned,unit)
        local coords=H:Safe(role) and roleCoords[role] or nil
        local baseOffset=f.roleNameOffset or 22
        local step=f.roleIconStep or 16
        local rightReserve=f.raid and 36 or 8
        if coords then
            f.roleIcon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
            f.roleIcon:SetTexCoord(coords[1],coords[2],coords[3],coords[4])
            f.roleIcon:Show()
            f.name:ClearAllPoints(); f.name:SetPoint("TOPLEFT",f.health,"TOPLEFT",baseOffset+step,-2)
            f.name:SetWidth(math.max(32,f.health:GetWidth()-baseOffset-step-rightReserve))
        else
            f.roleIcon:Hide()
            f.name:ClearAllPoints(); f.name:SetPoint("TOPLEFT",f.health,"TOPLEFT",baseOffset,-2)
            f.name:SetWidth(math.max(32,f.health:GetWidth()-baseOffset-rightReserve))
        end
    end
    local index, token = UnitPowerType(unit)
    local c = H:Safe(token) and PowerBarColor and PowerBarColor[token] or nil
    f.power:SetStatusBarColor(c and c.r or 0.15, c and c.g or 0.5, c and c.b or 0.9)
    local power, powerMax=UnitPower(unit),UnitPowerMax(unit)
    f.power:SetMinMaxValues(0,powerMax); f.power:SetValue(power)
    if f.powerValue and f.powerValue:IsShown() then
        if H:Safe(power) and H:Safe(powerMax) and type(power)=="number" and type(powerMax)=="number" then
            f.powerValue:SetText(H:Number(power).." / "..H:Number(powerMax))
        elseif not H:Safe(power) or not H:Safe(powerMax) then self:ShowRestrictedText(f.powerValue,"%s / %s",power,powerMax)
        else f.powerValue:SetText("") end
    end
    if SetPortraitTexture and f.portrait and f.portrait:IsShown() and (not f.portrait.GetAlpha or f.portrait:GetAlpha() > 0) then
        SetPortraitTexture(f.portrait, unit)
    end
    if unit=="pet" then self:RefreshPetHappiness() end
    self:RefreshCast(unit)
end
function U:Native(enabled)
    for _, name in ipairs({ "PlayerFrame", "TargetFrame", "PlayerCastingBarFrame", "CastingBarFrame" }) do
        local f = _G[name]
        if f and not (f.IsForbidden and f:IsForbidden()) then
            local original = self.originals[f]
            if not original then
                original = { alpha = f:GetAlpha(), mouse = f:IsMouseEnabled() }; self.originals[f] = original
                hooksecurefunc(f, "SetAlpha", function(frame)
                    if self.active and not self.settingAlpha then self.settingAlpha = true; frame:SetAlpha(0); self.settingAlpha = false end
                end)
            end
            self.settingAlpha = true; f:SetAlpha(enabled and 0 or original.alpha); self.settingAlpha = false
            if enabled then f:EnableMouse(false) else f:EnableMouse(original.mouse) end
        end
    end
end
function U:SettingsChanged()
    self:NormalizeSettings()
    if InCombatLockdown() then self.pending = true; self:RefreshSettings(); return end
    self.pending = false; self.active = FS:IsModuleEnabled(self.name)
    if not self.active then self:ToggleMovers(false) end
    if not self.frames.player then self:CreateUnit("player"); self:CreateUnit("target") end
    local db = FS.db.unitFrames
    for unit, f in pairs(self.frames) do
        UnregisterUnitWatch(f); f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "BOTTOM", db[unit].x, db[unit].y); f:SetScale(db.scale)
        if self.active then RegisterUnitWatch(f); self:RefreshUnit(unit) else f:Hide() end
    end
    self:Native(self.active); self:RefreshSettings()
    if FS.Layout then FS.Layout:Collect(); FS.Layout:ApplyAll() end
end
function U:Initialize()
    self.events = CreateFrame("Frame")
    for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "ADDON_LOADED", "PLAYER_TARGET_CHANGED", "PLAYER_LEVEL_UP", "PLAYER_UPDATE_RESTING", "UNIT_LEVEL", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER", "UNIT_NAME_UPDATE", "UNIT_PORTRAIT_UPDATE", "UNIT_FACTION", "UNIT_FLAGS", "UNIT_PET", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED" }) do FS:RegisterClientEvent(self.events,event) end
    for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP" }) do FS:RegisterClientEvent(self.events,event) end
    self.events:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_REGEN_DISABLED" then self:ToggleMovers(false)
        elseif event == "PLAYER_REGEN_ENABLED" then if self.pending then self:SettingsChanged() end
        elseif event == "PLAYER_ENTERING_WORLD" or (event == "ADDON_LOADED" and unit=="Blizzard_UnitFrame") then self:SettingsChanged()
        elseif self.active then
            if event=="PLAYER_TARGET_CHANGED" then self:RefreshUnit("target")
            elseif event=="PLAYER_LEVEL_UP" or event=="PLAYER_UPDATE_RESTING" then self:RefreshUnit("player")
            elseif event:match("^UNIT_") and H:Safe(unit) and (unit=="player" or unit=="target") then self:RefreshUnit(unit) end
        end
    end)
    self:SettingsChanged()
end
function U:CreateSettings(host)
    local f = H:Settings(self, host, "Unit frame settings", "Compact player and target frames. Players use class colors; enemy creatures use red health bars.")
    FS.Widgets:ClickOnce(f.reset, function()
        FS.db.unitFrames.scale = 1; FS.db.unitFrames.player = { x = -430, y = 224 }; FS.db.unitFrames.target = { x = 430, y = 224 }; self:SettingsChanged()
    end)
    return f
end
function U:RefreshSettings() H:RefreshSettings(self) end
function U:ToggleMovers(show)
    self.moving = show == nil and not self.moving or show
    if self.moving and (InCombatLockdown() or not self.active) then self.moving = false; FS:Print("Enable Unit Frames and leave combat to move them.") end
    for unit, target in pairs(self.frames) do
        self.movers = self.movers or {}
        if self.moving and not self.movers[unit] then
            self.movers[unit] = H:Mover(self, target, unit == "player" and "Move player frame" or "Move target frame", function(x, y)
                FS.db.unitFrames[unit].x, FS.db.unitFrames[unit].y = x, y
            end)
        end
        local mover = self.movers[unit]
        if mover then mover:StopMovingOrSizing(); mover:ClearAllPoints(); mover:SetPoint("CENTER", target, "CENTER"); mover:SetShown(self.moving) end
    end
end
