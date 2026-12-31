local _, FS = ...
local U = { name = "UnitFrames", key = "unitFrames", frames = {}, originals = {} }; FS:RegisterModule(U.name, U)
local H = FS.HUD
H.eclipseArt = "Interface\\AddOns\\ForeverSuite\\Assets\\EclipseHUD\\"
H.eclipseBar = H.eclipseArt.."Status.png"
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
-- Panels inherit the same surfaces as the Control Center. Class, reaction
-- and power colors remain independent of the player's chosen accent.
U.unitGlyph={player="User",target="Target",focus="Eye",pet="Heart",targettarget="Tracking"}
local function fill(texture,c,a) texture:SetColorTexture(c[1],c[2],c[3],a or 1) end
local function unitState(f,p)
    local selected=f.fsUnitHot or f.fsPrimaryTarget or (f.combatBadge and f.combatBadge:IsShown())
    fill(f.header,selected and p.headerTop or p.card)
    fill(f.unitRail,p.accent,selected and 1 or .7)
    f:SetBackdropBorderColor(unpack(f.fsUnitHot and p.accent or p.border))
end
local function paintUnit(f,p)
    f:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.98)
    fill(f.unitBadge,p.selected)
    fill(f.levelRule,p.border)
    fill(f.healthBG,p.button)
    fill(f.powerBG,p.sidebar)
    f.unitIcon:SetVertexColor(unpack(p.accent))
    f.level:SetTextColor(unpack(p.secondary))
    f.healthBorder:SetBackdropBorderColor(unpack(p.sidebar))
    f.powerBorder:SetBackdropBorderColor(unpack(p.sidebar))
    if f.cast then U:PaintCastTheme(f.cast,p) end
    unitState(f,p)
end
function U:RefreshHUDTheme(p)
    for _,f in pairs(self.frames) do
        if f.unitRail then paintUnit(f,p) end
    end
end
local function enterUnit(f)
    if f.unitRail then
        f.fsUnitHot=true
        unitState(f,FS.Themes:Palette())
    end
    GameTooltip:SetOwner(f,"ANCHOR_TOP"); GameTooltip:SetUnit(f.fsUnitToken); GameTooltip:Show()
end
local function leaveUnit(f)
    if f.fsUnitHot then
        f.fsUnitHot=nil
        unitState(f,FS.Themes:Palette())
    end
    GameTooltip:Hide()
end
local function unitHeader(f,unit)
    f.fsPrimaryTarget=unit=="target"
    f.header=f:CreateTexture(nil,"BACKGROUND",nil,2)
    f.header:SetPoint("TOPLEFT",1,-1); f.header:SetPoint("TOPRIGHT",-1,-1); f.header:SetHeight(22)
    f.unitBadge=f:CreateTexture(nil,"BACKGROUND",nil,3)
    f.unitBadge:SetPoint("TOPLEFT",3,-1); f.unitBadge:SetSize(25,22)
    f.unitRail=f:CreateTexture(nil,"ARTWORK")
    f.unitRail:SetPoint("TOPLEFT",1,-1); f.unitRail:SetSize(2,22)
    f.unitIcon=FS.Eclipse:Icon(f,U.unitGlyph[unit],16)
    f.unitIcon:SetPoint("CENTER",f.unitBadge,"CENTER",0,0)
    f.health:ClearAllPoints(); f.health:SetPoint("TOPLEFT",4,-24); f.health:SetSize(262,23)
    f.power:ClearAllPoints(); f.power:SetPoint("TOPLEFT",4,-49); f.power:SetSize(262,13)
    for i=1,3 do
        local mark=f.health:CreateTexture(nil,"ARTWORK",nil,2)
        mark:SetPoint("BOTTOMLEFT",f.health,"BOTTOMLEFT",math.floor(262*i/4),0)
        mark:SetSize(1,i==2 and 5 or 3); mark:SetColorTexture(1,1,1,.6)
    end
    f.name:ClearAllPoints(); f.name:SetPoint("LEFT",f.unitBadge,"RIGHT",6,0); f.name:SetHeight(21)
    f.level:ClearAllPoints(); f.level:SetPoint("RIGHT",f,"TOPRIGHT",-5,-12); f.level:SetJustifyH("CENTER")
    f.levelRule=f:CreateTexture(nil,"ARTWORK"); f.levelRule:SetSize(1,13)
    f.levelRule:SetPoint("RIGHT",f.level,"LEFT",-1,0)
    f.value:ClearAllPoints(); f.value:SetPoint("LEFT",f.health,"LEFT",6,0)
    f.percent:ClearAllPoints(); f.percent:SetPoint("RIGHT",f.health,"RIGHT",-6,0)
    f.name.fsFace=FS.boldFont; f.percent.fsFace=FS.boldFont
    FS:ApplyFont(f.name,14,""); FS:ApplyFont(f.level,12,"")
    FS:ApplyFont(f.value,12,"OUTLINE"); FS:ApplyFont(f.percent,14,"OUTLINE")
end
local function playerBadge(f,glyph)
    local badge=CreateFrame("Frame",nil,f.health)
    badge:SetSize(16,16); badge:SetPoint("RIGHT",f.levelRule,"LEFT",-5,0)
    badge.icon=FS.Eclipse:Icon(badge,glyph,16); badge.icon:SetAllPoints()
    badge:EnableMouse(false); badge:Hide()
    return badge
end
local barEdge={edgeFile=H.texture,edgeSize=1}
local function barOutline(bar)
    local border=CreateFrame("Frame",nil,bar,"BackdropTemplate")
    border:SetPoint("TOPLEFT",-1,1); border:SetPoint("BOTTOMRIGHT",1,-1)
    border:SetBackdrop(barEdge); border:EnableMouse(false)
    return border
end
function U:CreateUnit(unit,groupKind)
    local f = CreateFrame("Button", "ForeverSuiteUnit" .. unit, UIParent, "SecureUnitButtonTemplate,BackdropTemplate")
    f.fsUnitToken=unit; f.groupKind=groupKind; f.raid=groupKind=="raid"
    f.fsEclipseUnit=true; f.fsThemeTransparent=true
    self.frames[unit] = f; H:Skin(f); f:SetSize(270, 66); f:SetClampedToScreen(true)
    f:SetAttribute("unit", unit); f:SetAttribute("type1", "target"); f:SetAttribute("type2", "togglemenu")
    f:SetAttribute("*type1", "target"); f:RegisterForClicks("AnyUp")
    local unified=U.unitGlyph[unit]~=nil
    f.health=CreateFrame("StatusBar",nil,f); f.health:SetStatusBarTexture(H.eclipseBar)
    f.healthBG=f.health:CreateTexture(nil,"BACKGROUND"); f.healthBG:SetAllPoints()
    f.power=CreateFrame("StatusBar",nil,f); f.power:SetStatusBarTexture(H.eclipseBar)
    f.powerBG=f.power:CreateTexture(nil,"BACKGROUND"); f.powerBG:SetAllPoints()
    f.name=H:Label(f.health,"",0,0,198)
    f.value=H:Label(f.health,"",0,0,172)
    f.percent=H:Label(f.health,"",0,0,72); f.percent:SetJustifyH("RIGHT")
    f.powerValue=H:Label(f.power,"",0,0,254)
    f.powerValue:ClearAllPoints(); f.powerValue:SetPoint("CENTER"); f.powerValue:SetJustifyH("CENTER")
    if f.value.SetWordWrap then
        f.value:SetWordWrap(false); f.percent:SetWordWrap(false); f.powerValue:SetWordWrap(false)
    end
    f:SetScript("OnEnter",enterUnit); f:SetScript("OnLeave",leaveUnit)
    if not f.raid and unit~="targettarget" then self:CreateCast(f) end
    if unified then
        f.level=H:Label(f.health,"",0,0,32)
        if f.name.SetMaxLines then f.name:SetMaxLines(1); f.level:SetMaxLines(1) end
        FS:ApplyFont(f.powerValue,10,"OUTLINE")
        unitHeader(f,unit)
        f.healthBorder=barOutline(f.health); f.powerBorder=barOutline(f.power)
        if unit=="pet" then self:CreatePetHappiness(f) end
        if unit=="player" then
            f.rested=playerBadge(f,"Moon")
            f.combatBadge=playerBadge(f,"Sword")
        end
        self:LayoutLevel(f)
        paintUnit(f,FS.Themes:Palette())
    end
    RegisterUnitWatch(f); return f
end
function U:LayoutLevel(f)
    if not f.level then return end
    local _,size=f.level:GetFont(); size=size or 12
    local width=math.max(32,size*2.2)
    f.level:SetSize(width,21); f.name:SetWidth(math.max(40,f:GetWidth()-width-(f.combatBadge and 67 or 45)))
    f.levelGeneration=FS.fontGeneration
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
        else
            local pct = math.floor(current / maximum * 100 + 0.5)
            f.percent:SetText(dead and "" or (f.raid and tostring(pct) or (pct .. "%")))
            f.value:SetText(dead and FS.L.WORD_DEAD or H:Number(current))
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
            return self:RefreshGroupRole(unit,f)
        elseif event:match("^UNIT_SPELLCAST_") then
            if f.cast then self:RefreshCast(unit) end
            return
        end
    end
    if f.combatBadge then
        local affecting=UnitAffectingCombat and UnitAffectingCombat("player")
        local inCombat=(H:Safe(affecting) and affecting==true) or InCombatLockdown()
        if f.combatBadge:IsShown()~=inCombat then
            f.combatBadge:SetShown(inCombat)
            unitState(f,FS.Themes:Palette())
        end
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
    -- Roster and target polling still refresh identity, roles and colors.
    -- Reuse readable bar values only while the slot remains occupied.
    local incremental=f.unitReady and (event=="GROUP_ROSTER_UPDATE" or event=="UNIT_TARGET" or event=="UNIT_FLAGS")
    refreshHealth(self,unit,f,incremental)
    f.health:SetStatusBarColor(H:Color(unit))
    f.name:SetTextColor(.943,.94,.997)
    if f.classIcon then
        local _,classFile=FS.Tools:Call(UnitClass,unit)
        local player=UnitIsPlayer(unit)
        if H:Safe(player) and player and H:Safe(classFile) and type(classFile)=="string" then
            local coords=_G.CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[classFile]
            if coords then f.classIcon:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles"); f.classIcon:SetTexCoord(coords[1],coords[2],coords[3],coords[4]); f.classIcon:SetSize(16,16); f.classIcon:Show()
            else f.classIcon:Hide() end
        else f.classIcon:Hide() end
    end
    if f.roleIcon then self:RefreshGroupRole(unit,f) end
    refreshPower(self,unit,f,incremental)
    if unit=="pet" then self:RefreshPetHappiness() end
    if f.cast then self:RefreshCast(unit) end
    f.unitReady=true
end
-- Capture each native frame when its replacement takes over. A later
-- settings refresh must never restore stale values onto another addon's UI.
function U:SetNativeHidden(f,hidden,children)
    if not f or (f.IsForbidden and f:IsForbidden()) then return end
    local s=self.originals[f]
    if not hidden and not (s and s.hidden) then return end
    if not s then
        s={}; self.originals[f]=s
        hooksecurefunc(f,"SetAlpha",function(frame,value)
            if not s.hidden or s.setting or not FS.Tools:Number(value) or frame.IsForbidden and frame:IsForbidden() then return end
            s.alpha=value
            if value~=0 then s.setting=true; frame:SetAlpha(0); s.setting=false end
        end)
    end
    if hidden and not s.hidden then
        local alpha=f:GetAlpha()
        if not FS.Tools:Number(alpha) then return end
        s.alpha,s.mouse=alpha,f:IsMouseEnabled()
    end
    s.hidden=hidden
    s.setting=true; f:SetAlpha(hidden and 0 or s.alpha); s.setting=false
    if children then FS.modules.Character:NativeMouse(f,hidden)
    elseif hidden then f:EnableMouse(false) else f:EnableMouse(s.mouse) end
end
function U:Native(enabled)
    for _, name in ipairs({ "PlayerFrame", "TargetFrame", "PlayerCastingBarFrame", "CastingBarFrame" }) do
        self:SetNativeHidden(_G[name],enabled)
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
local liveEvents={
    "PLAYER_ENTERING_WORLD","ADDON_LOADED","PLAYER_TARGET_CHANGED","PLAYER_LEVEL_UP","PLAYER_UPDATE_RESTING","UNIT_LEVEL","UNIT_HEALTH",
    "UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_NAME_UPDATE","UNIT_FACTION",
    "UNIT_FLAGS","PLAYER_REGEN_DISABLED","UNIT_SPELLCAST_INTERRUPTIBLE","UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
    "UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE","UNIT_SPELLCAST_CHANNEL_STOP",
}
function U:SyncUnitEvents()
    if not self.events then return end
    FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",self.active or self.pending)
    if self.eventsActive~=self.active then
        self.eventsActive=self.active
        for _,event in ipairs(liveEvents) do FS:SetClientEventEnabled(self.events,event,self.active) end
    end
    local db=FS.db.unitFrames
    local group=self.active and (db.showParty or db.showRaid)
    local pet=self.active and db.showPet
    FS:SetClientEventEnabled(self.events,"GROUP_ROSTER_UPDATE",group)
    FS:SetClientEventEnabled(self.events,"PLAYER_ROLES_ASSIGNED",group)
    FS:SetClientEventEnabled(self.events,"PLAYER_FOCUS_CHANGED",self.active and db.showFocus)
    FS:SetClientEventEnabled(self.events,"UNIT_TARGET",self.active and db.showTargetTarget)
    FS:SetClientEventEnabled(self.events,"UNIT_PET",pet)
    FS:SetClientEventEnabled(self.events,"UNIT_HAPPINESS",pet)
    FS:SetClientEventEnabled(self.events,"PET_UI_UPDATE",pet)
end
function U:Initialize()
    self.events = CreateFrame("Frame")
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
