local _, FS = ...
local U = { name = "UnitFrames", key = "unitFrames", frames = {}, originals = {} }; FS:RegisterModule(U.name, U)
local H = FS.HUD
local defaults=FS.defaults.unitFrames
defaults.healthText="Default"; defaults.powerText="Default"; defaults.autoRaidSize=false
local modes={healthText={"Default","Percent","Missing","Short"},powerText={"Default","Percent","Short"}}
local function modeIndex(key,value)
    for i,mode in ipairs(modes[key]) do if mode==value then return i end end
    return 1
end
local function valueText(mode,current,maximum)
    if mode=="Percent" then return math.floor(current/maximum*100+.5).."%" end
    if mode=="Missing" then return current>=maximum and "" or "-"..H:Number(maximum-current) end
    return H:Number(current)
end
function U:TextSample(key)
    local mode=FS.db.unitFrames[key]
    local health=key=="healthText"
    local title=FS:Tr(health and "UF_FORMAT" or "UF_POWER")
    local sample
    if mode=="Default" then sample=health and "7.5K | 75%" or "4.0K / 5.0K"
    else sample=valueText(mode,health and 7500 or 4000,health and 10000 or 5000) end
    return title.."  ·  "..FS:Tr("UF_"..mode).."  ·  "..sample
end
function U:NextText(key)
    local db=FS.db.unitFrames
    db[key]=modes[key][modeIndex(key,db[key])%#modes[key]+1]
    self:SettingsChanged()
end
function U:NormalizeSettings()
    H:Normalize(FS.db.unitFrames)
    local db = FS.db.unitFrames
    for key,list in pairs(modes) do db[key]=list[modeIndex(key,db[key])] end
    db.autoRaidSize=db.autoRaidSize==true
    for _, unit in ipairs({ "player", "target" }) do
        db[unit].x = FS.modules.Vendor:ValidNumber(db[unit].x, -10000, 10000) or (unit == "player" and -430 or 430)
        db[unit].y = FS.modules.Vendor:ValidNumber(db[unit].y, 0, 2000) or 224
    end
end
-- The percentage needs a calculation the client may not allow in addon code. When the client
-- provides UnitHealthPercent, it is drawn directly; otherwise the percentage stays empty.
function U:ShowRestrictedPercent(unit,fontString,omitSign)
    local getter=_G.UnitHealthPercent
    if type(getter)~="function" then fontString:SetText(""); return end
    local curve=_G.CurveConstants and _G.CurveConstants.ScaleTo100
    local ok,percent=pcall(getter,unit,true,curve)
    if ok and (not H:Safe(percent) or percent~=nil) then self:ShowRestrictedText(fontString,omitSign and "%.0f" or "%.0f%%",percent) else fontString:SetText("") end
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
    f.compact=true; f.portrait:Hide(); f:SetSize(236,64)
    local p=FS.Themes and FS.Themes:Palette()
    if p and f.SetBackdropBorderColor then f:SetBackdropBorderColor(p.border[1],p.border[2],p.border[3],.95) end
    f.health:ClearAllPoints(); f.health:SetPoint("TOPLEFT",6,-6); f.health:SetSize(224,36)
    f.power:ClearAllPoints(); f.power:SetPoint("TOPLEFT",6,-45); f.power:SetSize(224,13)
    if not f.percent then f.percent=H:Label(f.health,"",0,0,80) end
    f.percent:ClearAllPoints(); f.percent:SetPoint("TOPRIGHT",f.health,"TOPRIGHT",-6,-4)
    f.percent:SetJustifyH("RIGHT"); if f.percent.SetWordWrap then f.percent:SetWordWrap(false) end; FS:ApplyFont(f.percent,13,"OUTLINE")
    f.value:ClearAllPoints(); f.value:SetPoint("BOTTOMRIGHT",f.health,"BOTTOMRIGHT",-6,4); f.value:SetJustifyH("RIGHT")
    f.powerValue:ClearAllPoints(); f.powerValue:SetPoint("CENTER",f.power,"CENTER",0,0); FS:ApplyFont(f.powerValue,10,"OUTLINE")
    -- The level sits under the name, on the left, so it never meets the percentage on the right.
    if f.level then f.level:ClearAllPoints(); f.level:SetPoint("BOTTOMLEFT",f.health,"BOTTOMLEFT",6,4); f.level:SetJustifyH("LEFT") end
end
-- Hides the thin decorative theme border pieces (corners and edge strips) on a unit frame.
-- Thin 1-pixel lines, the bars, the background and the portrait image itself stay.
function U:StripFrameBorder(f)
    if not f then return end
    if f.fsPortraitRim then f.fsPortraitRim:SetShown(f.portrait and f.portrait:IsShown() or false) end
end
function U:CreateUnit(unit,groupKind)
    local f = CreateFrame("Button", "ForeverSuiteUnit" .. unit, UIParent, "SecureUnitButtonTemplate,BackdropTemplate")
    f.groupKind=groupKind; f.raid=groupKind=="raid"
    self.frames[unit] = f; H:Skin(f); f:SetSize(270, 66); f:SetClampedToScreen(true)
    f:SetAttribute("unit", unit); f:SetAttribute("type1", "target"); f:SetAttribute("type2", "togglemenu")
    f:SetAttribute("*type1", "target"); f:RegisterForClicks("AnyUp")
    f.portrait = f:CreateTexture(nil, "ARTWORK"); f.portrait:SetSize(48, 48)
    local right = unit == "target"; f.portrait:SetPoint(right and "TOPRIGHT" or "TOPLEFT", right and -6 or 6, -6)
    local unified = unit=="player" or unit=="target" or unit=="focus" or unit=="pet" or unit=="targettarget"
    if unified then f.portrait:Hide() end
    local x = (right or unified) and 6 or 58
    local barW = unified and 258 or 206
    f.health = CreateFrame("StatusBar", nil, f); f.health:SetSize(barW, 38); f.health:SetPoint("TOPLEFT", x, -6); f.health:SetStatusBarTexture(H.texture)
    local bg = f.health:CreateTexture(nil, "BACKGROUND"); bg:SetAllPoints(); bg:SetColorTexture(0.06, 0.08, 0.11, 0.96)
    local hFrame=CreateFrame("Frame",nil,f.health,"BackdropTemplate"); hFrame:SetPoint("TOPLEFT",-1,1); hFrame:SetPoint("BOTTOMRIGHT",1,-1); hFrame:SetBackdrop({edgeFile=H.texture,edgeSize=1}); hFrame:SetBackdropBorderColor(0,0,0,.75); hFrame:EnableMouse(false); f.healthBorder=hFrame
    f.name = H:Label(f.health, "", 6, -4, 198); f.name:SetHeight(14)
    if unified then
        f.level=H:Label(f.health,"",0,0,32); f.level:ClearAllPoints(); f.level:SetPoint("TOPRIGHT",f.health,"TOPRIGHT",-6,-4)
        f.level:SetJustifyH("RIGHT"); f.level:SetTextColor(.98,.85,.45,1); FS:ApplyFont(f.level,12,"OUTLINE")
        if f.name.SetMaxLines then f.name:SetMaxLines(1); f.level:SetMaxLines(1) end
        self:LayoutLevel(f)
    end
    f.value = H:Label(f.health, "", 0, 0, 180); f.value:ClearAllPoints(); f.value:SetPoint("BOTTOMLEFT", f.health, "BOTTOMLEFT", 6, 4); f.value:SetJustifyH("LEFT"); if f.value.SetWordWrap then f.value:SetWordWrap(false) end
    f.percent = H:Label(f.health, "", 0, 0, 72); f.percent:ClearAllPoints(); f.percent:SetPoint("BOTTOMRIGHT", f.health, "BOTTOMRIGHT", -6, 4); f.percent:SetJustifyH("RIGHT"); if f.percent.SetWordWrap then f.percent:SetWordWrap(false) end; FS:ApplyFont(f.percent, 12, "OUTLINE")
    f.power = CreateFrame("StatusBar", nil, f); f.power:SetSize(barW, 14); f.power:SetPoint("TOPLEFT", x, -46); f.power:SetStatusBarTexture(H.texture)
    f.powerBG = f.power:CreateTexture(nil, "BACKGROUND"); f.powerBG:SetAllPoints(); f.powerBG:SetColorTexture(0.06, 0.08, 0.11, 0.96)
    local pFrame=CreateFrame("Frame",nil,f.power,"BackdropTemplate"); pFrame:SetPoint("TOPLEFT",-1,1); pFrame:SetPoint("BOTTOMRIGHT",1,-1); pFrame:SetBackdrop({edgeFile=H.texture,edgeSize=1}); pFrame:SetBackdropBorderColor(0,0,0,.75); pFrame:EnableMouse(false); f.powerBorder=pFrame
    f.powerValue=H:Label(f.power,"",0,0,barW); f.powerValue:ClearAllPoints(); f.powerValue:SetPoint("CENTER", f.power, "CENTER", 0, 0); f.powerValue:SetJustifyH("CENTER"); if f.powerValue.SetWordWrap then f.powerValue:SetWordWrap(false) end; FS:ApplyFont(f.powerValue,10,"OUTLINE")
    f:SetScript("OnEnter", function(b) GameTooltip:SetOwner(b, "ANCHOR_TOP"); GameTooltip:SetUnit(unit); GameTooltip:Show() end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    if unit=="pet" then self:CreatePetHappiness(f) end
    -- Existence/visibility is controlled by secure code even when targets change in combat.
    if unit=="player" then
        -- Custom rested icon shown while resting in inns and cities.
        local badge=CreateFrame("Frame",nil,f.health)
        badge:SetSize(26,26); badge:SetPoint("TOPRIGHT",f.health,"TOPRIGHT",-36,-2)
        badge.icon=badge:CreateTexture(nil,"OVERLAY")
        badge.icon:SetAllPoints()
        badge.icon:SetTexture("Interface\\AddOns\\ForeverSuite\\Assets\\ZZZicon.png")
        badge:EnableMouse(false); badge:Hide()
        f.rested=badge
        -- Crisp crossed-swords badge shown while the player is in combat.
        local combat=CreateFrame("Frame",nil,f.health)
        combat:SetSize(20,20); combat:SetPoint("TOPRIGHT",f.health,"TOPRIGHT",-38,-4)
        combat.icon=combat:CreateTexture(nil,"OVERLAY")
        combat.icon:SetAllPoints()
        combat.icon:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
        combat.icon:SetTexCoord(0.5,1,0,0.5)
        combat:EnableMouse(false); combat:Hide()
        f.combatBadge=combat
    end
    self:StripFrameBorder(f)
    if not f.raid and unit~="targettarget" then self:CreateCast(f) end
    RegisterUnitWatch(f); return f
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
local function refreshRole(unit,f)
    local role=FS.Tools:Call(UnitGroupRolesAssigned,unit)
    local coords=roleCoords[role] or false
    if f.roleCoords==coords then return end
    f.roleCoords=coords
    local offset=f.roleNameOffset
    if coords then
        f.roleIcon:SetTexture("Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES")
        f.roleIcon:SetTexCoord(coords[1],coords[2],coords[3],coords[4])
        f.roleIcon:Show()
        offset=offset+f.roleIconStep
    else
        f.roleIcon:Hide()
    end
    f.name:ClearAllPoints(); f.name:SetPoint("TOPLEFT",f.health,"TOPLEFT",offset,-2)
    f.name:SetWidth(math.max(32,f.health:GetWidth()-offset-(f.raid and 36 or 8)))
end
-- Only reuse values from readable incremental updates. A full refresh always
-- repaints recycled slots, even if the new unit has the same resources.
local function refreshHealth(self,unit,f,incremental)
    local current,maximum=UnitHealth(unit),UnitHealthMax(unit)
    local mode=FS.db.unitFrames.healthText
    if H:Safe(current) and H:Safe(maximum) and type(current)=="number" and type(maximum)=="number" and maximum>0 then
        local dead=UnitIsDeadOrGhost(unit)
        dead=H:Safe(dead) and dead or false
        if not incremental or f.lastMaxHealth~=maximum then
            f.health:SetMinMaxValues(0,maximum)
        elseif f.lastHealth==current and f.lastDead==dead and f.lastHealthMode==mode then
            return
        end
        f.lastHealth,f.lastMaxHealth,f.lastDead,f.lastHealthMode=current,maximum,dead,mode
        f.health:SetValue(current)
        if mode~="Default" then
            if f.percent then f.percent:SetText("") end
            f.value:SetText(dead and FS.L.WORD_DEAD or valueText(mode,current,maximum))
        elseif f.compact then
            local pct = math.floor(current / maximum * 100 + 0.5)
            f.percent:SetText(dead and "" or (f.raid and tostring(pct) or (pct .. "%")))
            f.value:SetText(dead and FS.L.WORD_DEAD or H:Number(current))
        else
            f.value:SetText(dead and FS.L.WORD_DEAD or (H:Number(current) .. " | " .. math.floor(current / maximum * 100 + 0.5) .. "%"))
            if f.percent then f.percent:SetText("") end
        end
        return
    end
    f.lastHealth,f.lastMaxHealth=nil,nil
    f.health:SetMinMaxValues(0,maximum); f.health:SetValue(current)
    if mode~="Default" then
        if f.percent then f.percent:SetText("") end
        if mode=="Percent" then self:ShowRestrictedPercent(unit,f.value,false)
        elseif mode=="Short" then self:ShowRestrictedText(f.value,"%s",current)
        else f.value:SetText("") end
    elseif not H:Safe(current) then
        self:ShowRestrictedText(f.value,"%s",current)
        if f.percent then self:ShowRestrictedPercent(unit,f.percent,f.raid) end
    else
        f.value:SetText("")
        if f.percent then f.percent:SetText("") end
    end
end

local function refreshPower(self,unit,f,incremental)
    local _, token = UnitPowerType(unit)
    local c = H:Safe(token) and PowerBarColor and PowerBarColor[token] or nil
    local r,g,b=c and c.r or 0.15,c and c.g or 0.5,c and c.b or 0.9
    if f.powerR~=r or f.powerG~=g or f.powerB~=b then
        f.power:SetStatusBarColor(r,g,b)
        f.powerR,f.powerG,f.powerB=r,g,b
    end
    local power, powerMax=UnitPower(unit),UnitPowerMax(unit)
    local mode=f.powerValue and f.powerValue:IsShown() and FS.db.unitFrames.powerText
    local readable=H:Safe(power) and H:Safe(powerMax) and type(power)=="number" and type(powerMax)=="number"
    if readable then
        if not incremental or f.lastMaxPower~=powerMax then
            f.power:SetMinMaxValues(0,powerMax)
        elseif f.lastPower==power and f.lastPowerMode==mode then
            return
        end
        f.lastPower,f.lastMaxPower,f.lastPowerMode=power,powerMax,mode
    else
        f.lastPower,f.lastMaxPower=nil,nil
        f.power:SetMinMaxValues(0,powerMax)
    end
    f.power:SetValue(power)
    if mode then
        if readable then
            f.powerValue:SetText(powerMax>0 and (mode=="Default" and (H:Number(power).." / "..H:Number(powerMax)) or valueText(mode,power,powerMax)) or "")
        elseif mode=="Percent" then f.powerValue:SetText("")
        elseif mode=="Short" then self:ShowRestrictedText(f.powerValue,"%s",power)
        elseif not H:Safe(power) or not H:Safe(powerMax) then self:ShowRestrictedText(f.powerValue,"%s / %s",power,powerMax)
        else f.powerValue:SetText("") end
    end
end

function U:RefreshUnit(unit,event)
    local f = self.frames[unit]
    if not f then return end
    if not UnitExists(unit) then f.unitReady=nil; return end
    -- A newly occupied slot needs its name, role and both bars initialized first.
    if event and f.unitReady then
        if event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" then
            return refreshHealth(self,unit,f,true)
        elseif event=="UNIT_POWER_UPDATE" or event=="UNIT_MAXPOWER" or event=="UNIT_DISPLAYPOWER" then
            return refreshPower(self,unit,f,true)
        elseif event=="PLAYER_ROLES_ASSIGNED" and f.roleIcon then
            return refreshRole(unit,f)
        elseif event:match("^UNIT_SPELLCAST_") then
            if f.cast then self:RefreshCast(unit) end
            return
        end
    end
    if not f.fsBorderStripped then self:StripFrameBorder(f); f.fsBorderStripped = true end
    if f.combatBadge then
        local inCombat=(_G.UnitAffectingCombat and UnitAffectingCombat("player")) or InCombatLockdown()
        f.combatBadge:SetShown(inCombat and true or false)
    end
    if f.rested then
        local resting=_G.IsResting and IsResting() and true or false
        local combatShown=f.combatBadge and f.combatBadge:IsShown()
        f.rested:SetShown(resting and not combatShown)
    end
    f.name:SetText(UnitName(unit))
    if f.level then
        local level=UnitLevel and UnitLevel(unit)
        f.level:SetText(H:Safe(level) and type(level)=="number" and level>0 and tostring(level) or "??")
        if f.levelGeneration~=FS.fontGeneration then self:LayoutLevel(f) end
    end
    refreshHealth(self,unit,f)
    f.health:SetStatusBarColor(H:Color(unit))
    f.name:SetTextColor(1,1,1)
    if f.classIcon then
        local _,classFile=FS.Tools:Call(UnitClass,unit)
        if UnitIsPlayer(unit) and H:Safe(classFile) and type(classFile)=="string" then
            local coords=_G.CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
            if coords then f.classIcon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles"); f.classIcon:SetTexCoord(coords[1],coords[2],coords[3],coords[4]); f.classIcon:SetSize(18,18); f.classIcon:Show()
            else f.classIcon:Hide() end
        else f.classIcon:Hide() end
    end
    if f.roleIcon then refreshRole(unit,f) end
    refreshPower(self,unit,f)
    if SetPortraitTexture and f.portrait and f.portrait:IsShown() and (not f.portrait.GetAlpha or f.portrait:GetAlpha() > 0) then
        SetPortraitTexture(f.portrait, unit)
    end
    if unit=="pet" then self:RefreshPetHappiness() end
    if f.cast then self:RefreshCast(unit) end
    f.unitReady=true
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
    for _, event in ipairs({ "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_UPDATE", "UNIT_SPELLCAST_CHANNEL_STOP" }) do FS:RegisterClientEvent(self.events,event) end
    self.events:SetScript("OnEvent", function(_, event, unit)
        if event == "PLAYER_REGEN_DISABLED" then self:ToggleMovers(false); if self.active then self:RefreshUnit("player") end
        elseif event == "PLAYER_REGEN_ENABLED" then if self.pending then self:SettingsChanged() elseif self.active then self:RefreshUnit("player") end
        elseif event == "PLAYER_ENTERING_WORLD" or (event == "ADDON_LOADED" and unit=="Blizzard_UnitFrame") then self:SettingsChanged()
        elseif self.active then
            if event=="PLAYER_TARGET_CHANGED" then self:RefreshUnit("target")
            elseif event=="PLAYER_LEVEL_UP" or event=="PLAYER_UPDATE_RESTING" then self:RefreshUnit("player")
            elseif event:match("^UNIT_") and H:Safe(unit) and (unit=="player" or unit=="target") then self:RefreshUnit(unit,event) end
        end
    end)
    self:SettingsChanged()
end
function U:CreateSettings(host)
    local f = H:Settings(self, host, FS.L.M_UNITFRAMES_UNIT_FRAME_SETTINGS, FS.L.M_UNITFRAMES_COMPACT_PLAYER_AND_TARGET_FRAMES_PLAYERS)
    FS.Widgets:ClickOnce(f.reset, function()
        FS.db.unitFrames.scale = 1; FS.db.unitFrames.player = { x = -430, y = 224 }; FS.db.unitFrames.target = { x = 430, y = 224 }; self:SettingsChanged()
    end)
    return f
end
function U:RefreshSettings() H:RefreshSettings(self) end
function U:ToggleMovers(show)
    self.moving = show == nil and not self.moving or show
    if self.moving and (InCombatLockdown() or not self.active) then self.moving = false; FS:Print(FS.L.M_UNITFRAMES_ENABLE_UNIT_FRAMES_AND_LEAVE_COMBAT) end
    for unit, target in pairs(self.frames) do
        self.movers = self.movers or {}
        if self.moving and not self.movers[unit] then
            self.movers[unit] = H:Mover(self, target, unit == "player" and FS.L.M_UNITFRAMES_MOVE_PLAYER_FRAME or FS.L.M_UNITFRAMES_MOVE_TARGET_FRAME, function(x, y)
                FS.db.unitFrames[unit].x, FS.db.unitFrames[unit].y = x, y
            end)
        end
        local mover = self.movers[unit]
        if mover then mover:StopMovingOrSizing(); mover:ClearAllPoints(); mover:SetPoint("CENTER", target, "CENTER"); mover:SetShown(self.moving) end
    end
end
