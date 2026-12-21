local _,FS=...
local C,T,H=FS.modules.Combat,FS.Tools,FS.HUD

local RANGED_SPELLS={[75]=true,[3018]=true,[5019]=true} -- Auto Shot, Shoot, Shoot (Wand)
local MELEE_SWING_SPELLS={
    [78]=true,[284]=true,[285]=true,[1608]=true,[11564]=true,[11565]=true,[11566]=true,[11567]=true,[25286]=true, -- Heroic Strike
    [845]=true,[7369]=true,[11608]=true,[11609]=true,[20569]=true, -- Cleave
    [2973]=true,[14260]=true,[14261]=true,[14262]=true,[14263]=true,[14264]=true,[14265]=true,[14266]=true, -- Raptor Strike
    [6807]=true,[6808]=true,[6809]=true,[8972]=true,[9745]=true,[9880]=true,[9881]=true, -- Maul
    [1464]=true,[8820]=true,[11604]=true,[11605]=true, -- Slam
}
local NATIVE_SWING_CVARS={"swingTimerEnabled","showSwingTimer","enableSwingTimer","swingTimer","weaponSwingTimer"}
local NATIVE_SWING_FRAMES={"SwingTimerFrame","WeaponSwingTimerFrame","PlayerSwingTimerFrame","SwingTimerContainer","MainHandSwingTimer","OffHandSwingTimer","RangedSwingTimer","SwingTimer"}

local function makeSwingBar(parent,labelText,yOffset)
    local bar=CreateFrame("StatusBar",nil,parent)
    bar:SetSize(228,16); bar:SetPoint("TOPLEFT",parent,"TOPLEFT",6,yOffset)
    bar:SetStatusBarTexture(H.texture)
    bar:SetMinMaxValues(0,1); bar:SetValue(0)
    bar.bg=bar:CreateTexture(nil,"BACKGROUND"); bar.bg:SetAllPoints()
    local border=CreateFrame("Frame",nil,bar,"BackdropTemplate")
    border:SetPoint("TOPLEFT",-1,1); border:SetPoint("BOTTOMRIGHT",1,-1)
    border:SetBackdrop({edgeFile=H.texture,edgeSize=1})
    border:SetBackdropBorderColor(0,0,0,.78); border:EnableMouse(false)
    bar.border=border
    bar.label=H:Label(bar,labelText,6,0,140)
    bar.label:ClearAllPoints(); bar.label:SetPoint("LEFT",bar,"LEFT",6,0)
    bar.label:SetJustifyH("LEFT"); FS:ApplyFont(bar.label,10,"OUTLINE")
    bar.timer=H:Label(bar,"0.0",0,0,70)
    bar.timer:ClearAllPoints(); bar.timer:SetPoint("RIGHT",bar,"RIGHT",-6,0)
    bar.timer:SetJustifyH("RIGHT"); FS:ApplyFont(bar.timer,10,"OUTLINE")
    return bar
end

function C:SwingEnabled()
    return FS.db and FS:IsModuleEnabled(self.name) and self:Data().swingTimer==true
end

function C:CombatLogAllowed()
    return type(CombatLogGetCurrentEventInfo)=="function" and not (C_DamageMeter and C_DamageMeter.GetCombatSessionFromType)
end

function C:HasRangedWeapon()
    if not self:Data().swingRanged then return false end
    local speed=T:Call(UnitRangedDamage,"player")
    return T:Number(speed) and speed>0
end

local function readCVar(name)
    if C_CVar and type(C_CVar.GetCVar)=="function" then return T:Call(C_CVar.GetCVar,name) end
    if type(GetCVar)=="function" then return T:Call(GetCVar,name) end
end

local function writeCVar(name,value)
    if C_CVar and type(C_CVar.SetCVar)=="function" then return T:Call(C_CVar.SetCVar,name,value) end
    if type(SetCVar)=="function" then return T:Call(SetCVar,name,value) end
end

local function collectNativeSwingFrames()
    local found,seen={},{}
    local function add(frame)
        if not frame or seen[frame] or frame==C.swingFrame then return end
        if frame.IsForbidden and frame:IsForbidden() then return end
        if not frame.SetAlpha or not frame.GetAlpha then return end
        seen[frame]=true; found[#found+1]=frame
    end
    for _,name in ipairs(NATIVE_SWING_FRAMES) do add(_G[name]) end
    if UIParent and type(UIParent.GetChildren)=="function" then
        local ok,children=pcall(function() return {UIParent:GetChildren()} end)
        if ok and type(children)=="table" then
            for _,child in ipairs(children) do
                if child and child~=C.swingFrame and not (child.IsForbidden and child:IsForbidden()) then
                    local cname=child.GetName and T:Call(child.GetName,child)
                    local low=type(cname)=="string" and cname:lower() or ""
                    if low~="" and not cname:find("^ForeverSuite") and (low:find("swingtimer",1,true) or low:find("swingbar",1,true)) then
                        add(child)
                    end
                end
            end
        end
    end
    return found
end

function C:SuppressNativeSwingTimer(hide)
    if InCombatLockdown() then self.nativeSwingPending=true; return end
    self.nativeSwingPending=nil
    self.originalSwingCVars=self.originalSwingCVars or {}
    if hide then
        for _,cvar in ipairs(NATIVE_SWING_CVARS) do
            local val=readCVar(cvar)
            if val=="1" or val==1 or val==true then
                if self.originalSwingCVars[cvar]==nil then self.originalSwingCVars[cvar]=tostring(val=="true" and "1" or val) end
                writeCVar(cvar,"0")
            end
        end
    else
        for cvar,orig in pairs(self.originalSwingCVars) do
            writeCVar(cvar,orig)
            self.originalSwingCVars[cvar]=nil
        end
    end
    self.nativeSwingFrames=self.nativeSwingFrames or setmetatable({},{__mode="k"})
    for _,native in ipairs(collectNativeSwingFrames()) do
        local state=self.nativeSwingFrames[native]
        if not state then
            state={alpha=native:GetAlpha()}; self.nativeSwingFrames[native]=state
            if hooksecurefunc then
                hooksecurefunc(native,"SetAlpha",function(frame)
                    if state.hidden and not state.setting and not (InCombatLockdown() and frame.IsProtected and frame:IsProtected()) then
                        state.setting=true; frame:SetAlpha(0); state.setting=false
                    end
                end)
            end
        end
        state.hidden=hide and true or false
        state.setting=true; native:SetAlpha(hide and 0 or state.alpha); state.setting=false
        if FS.modules.Character and FS.modules.Character.NativeMouse then
            FS.modules.Character:NativeMouse(native,hide and true or false)
        end
    end
end

function C:PaintSwingTimer()
    local f=self.swingFrame; if not f then return end
    local p=FS.Themes and FS.Themes:Palette() or {surface={.05,.07,.10},slot={.03,.04,.06},border={.16,.24,.32},accent={.14,.74,.88}}
    if f.SetBackdropColor then f:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.94) end
    if f.SetBackdropBorderColor then f:SetBackdropBorderColor(p.border[1],p.border[2],p.border[3],.92) end
    f.mainBar:SetStatusBarColor(p.accent[1],p.accent[2],p.accent[3],1)
    f.mainBar.bg:SetColorTexture(p.slot[1],p.slot[2],p.slot[3],.95)
    f.rangedBar:SetStatusBarColor(.22,.78,.94,1)
    f.rangedBar.bg:SetColorTexture(p.slot[1],p.slot[2],p.slot[3],.95)
end

function C:EnsureSwingFrame()
    if self.swingFrame then return self.swingFrame end
    local f=CreateFrame("Frame","ForeverSuiteSwingTimer",UIParent,"BackdropTemplate")
    self.swingFrame=f; f.fsFontModule="Combat"
    H:Skin(f); f:SetClampedToScreen(true)
    f:SetSize(240,46); f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,170)
    f.mainBar=makeSwingBar(f,"Main Hand",-6)
    f.rangedBar=makeSwingBar(f,"Ranged",-25)
    f.mainStart,f.mainEnd,f.mainSpeed=0,0,0
    f.rangedStart,f.rangedEnd,f.rangedSpeed=0,0,0
    self:PaintSwingTimer()
    f:Hide()
    if FS.Layout then FS.Layout:Register("SwingTimer",f,"Swing Timer") end
    return f
end

function C:LayoutSwingBars()
    local f=self.swingFrame; if not f then return end
    local now=T:Call(GetTime) or 0
    local showRanged=self:HasRangedWeapon() or (f.rangedEnd and f.rangedEnd>now) or self.autoRepeating==true
    f.rangedBar:SetShown(showRanged)
    f:SetHeight(showRanged and 46 or 28)
end

local function updateSingleBar(bar,startTime,endTime,speed,now)
    if endTime>now and speed>0 then
        local remaining=math.max(0,endTime-now)
        local elapsed=math.min(speed,math.max(0,now-startTime))
        bar:SetMinMaxValues(0,speed)
        bar:SetValue(elapsed)
        bar.timer:SetText(string.format("%.1f",remaining))
        return true
    end
    bar:SetMinMaxValues(0,1); bar:SetValue(0)
    bar.timer:SetText("0.0")
    return false
end

function C:TickSwingTimer()
    local f=self.swingFrame; if not f then return end
    if not self:SwingEnabled() then
        f:SetScript("OnUpdate",nil); f:Hide(); return
    end
    local now=T:Call(GetTime) or 0
    if not self:CombatLogAllowed() and self.autoAttacking and f.mainEnd<=now then
        local speed=T:Call(UnitAttackSpeed,"player")
        if T:Number(speed) and speed>0 then
            f.mainStart=now; f.mainEnd=now+speed; f.mainSpeed=speed
        end
    end
    if self.autoRepeating and self:Data().swingRanged and f.rangedEnd<=now then
        local speed=T:Call(UnitRangedDamage,"player")
        speed=T:Number(speed) and speed>0 and speed or (f.rangedSpeed>0 and f.rangedSpeed or nil)
        if speed then
            f.rangedStart=now; f.rangedEnd=now+speed; f.rangedSpeed=speed
        end
    end
    local mainActive=updateSingleBar(f.mainBar,f.mainStart,f.mainEnd,f.mainSpeed,now)
    local rangedActive=f.rangedBar:IsShown() and updateSingleBar(f.rangedBar,f.rangedStart,f.rangedEnd,f.rangedSpeed,now) or false
    if not mainActive and not rangedActive then
        f:SetScript("OnUpdate",nil)
        local inCombat=(_G.UnitAffectingCombat and UnitAffectingCombat("player")) or InCombatLockdown()
        local moving=FS.Layout and FS.Layout.active
        if not inCombat and not moving then f:Hide() end
    end
end

function C:TriggerSwing(kind,duration)
    if not self:SwingEnabled() then return false end
    local f=self:EnsureSwingFrame()
    local now=T:Call(GetTime) or 0
    if kind=="ranged" then
        if not self:Data().swingRanged then return false end
        local speed=T:Number(duration) and duration or T:Call(UnitRangedDamage,"player")
        if not T:Number(speed) or speed<=0 then return false end
        f.rangedStart=now; f.rangedEnd=now+speed; f.rangedSpeed=speed
    else
        local speed=T:Number(duration) and duration or T:Call(UnitAttackSpeed,"player")
        if not T:Number(speed) or speed<=0 then return false end
        f.mainStart=now; f.mainEnd=now+speed; f.mainSpeed=speed
    end
    self:LayoutSwingBars()
    f:Show()
    self:TickSwingTimer()
    if not f:GetScript("OnUpdate") then
        f:SetScript("OnUpdate",function() self:TickSwingTimer() end)
    end
    return true
end

function C:UpdateSwingTimer()
    local enabled=self:SwingEnabled()
    self:SuppressNativeSwingTimer(enabled)
    local f=self.swingFrame
    if not enabled then
        self.autoAttacking=false; self.autoRepeating=false
        if f then f:SetScript("OnUpdate",nil); f:Hide() end
        return
    end
    f=self:EnsureSwingFrame()
    self:PaintSwingTimer()
    self:LayoutSwingBars()
    local now=T:Call(GetTime) or 0
    local active=(f.mainEnd>now) or (f.rangedEnd>now) or self.autoAttacking or self.autoRepeating
    local inCombat=(_G.UnitAffectingCombat and UnitAffectingCombat("player")) or InCombatLockdown()
    local moving=FS.Layout and FS.Layout.active
    if active or inCombat or moving then
        f:Show()
        self:TickSwingTimer()
        if active and not f:GetScript("OnUpdate") then
            f:SetScript("OnUpdate",function() self:TickSwingTimer() end)
        end
    else
        f:Hide()
    end
end

local swingEvents=CreateFrame("Frame")
C.swingEvents=swingEvents
local swingEventList={
    "PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED",
    "PLAYER_ENTER_COMBAT","PLAYER_LEAVE_COMBAT",
    "START_AUTOREPEAT_SPELL","STOP_AUTOREPEAT_SPELL",
    "UNIT_ATTACK_SPEED","UNIT_RANGEDDAMAGE","UNIT_SPELLCAST_SUCCEEDED",
}
if C:CombatLogAllowed() then swingEventList[#swingEventList+1]="COMBAT_LOG_EVENT_UNFILTERED" end
for _,event in ipairs(swingEventList) do
    FS:RegisterClientEvent(swingEvents,event)
end
swingEvents:SetScript("OnEvent",function(_,event,unit,_,spellID)
    if not FS.initialized then return end
    if event=="PLAYER_ENTER_COMBAT" then
        C.autoAttacking=true
        if C:SwingEnabled() then C:TriggerSwing("main") end
        return
    elseif event=="PLAYER_LEAVE_COMBAT" then
        C.autoAttacking=false
        return
    elseif event=="START_AUTOREPEAT_SPELL" then
        C.autoRepeating=true
        if C:SwingEnabled() then C:TriggerSwing("ranged") end
        return
    elseif event=="STOP_AUTOREPEAT_SPELL" then
        C.autoRepeating=false
        return
    elseif event=="PLAYER_REGEN_ENABLED" then
        C.autoAttacking=false; C.autoRepeating=false
        if C.nativeSwingPending then C:SuppressNativeSwingTimer(C:SwingEnabled()) end
    end
    if not C:SwingEnabled() then return end
    if event=="UNIT_SPELLCAST_SUCCEEDED" then
        if not H:Safe(unit) or unit~="player" then return end
        if H:Safe(spellID) and RANGED_SPELLS[spellID] then C:TriggerSwing("ranged")
        elseif H:Safe(spellID) and MELEE_SWING_SPELLS[spellID] then C:TriggerSwing("main") end
    elseif event=="COMBAT_LOG_EVENT_UNFILTERED" and C:CombatLogAllowed() then
        local _,subevent,_,sourceGUID=T:Call(CombatLogGetCurrentEventInfo)
        if not H:Safe(sourceGUID) or sourceGUID~=T:Call(UnitGUID,"player") then return end
        if subevent=="SWING_DAMAGE" or subevent=="SWING_MISSED" then C:TriggerSwing("main")
        elseif subevent=="RANGE_DAMAGE" or subevent=="RANGE_MISSED" then C:TriggerSwing("ranged") end
    elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD" then
        C:UpdateSwingTimer()
    elseif (event=="UNIT_ATTACK_SPEED" or event=="UNIT_RANGEDDAMAGE") and H:Safe(unit) and unit=="player" then
        C:LayoutSwingBars()
    end
end)
