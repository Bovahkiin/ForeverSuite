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
        if type(frame)~="table" or seen[frame] or frame==C.swingFrame then return end
        if frame.IsForbidden and frame:IsForbidden() then return end
        if not frame.SetAlpha or not frame.GetAlpha then return end
        seen[frame]=true; found[#found+1]=frame
    end
    for _,name in ipairs(NATIVE_SWING_FRAMES) do add(_G[name]) end
    return found
end

function C:SuppressNativeSwingTimer(hide)
    if InCombatLockdown() then self.nativeSwingPending=true; return end
    self.nativeSwingPending=nil
    self.originalSwingCVars=self.originalSwingCVars or {}
    if hide and not self.nativeSwings then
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
    local off=p.secondary or p.accent
    f.offBar:SetStatusBarColor(off[1],off[2],off[3],1)
    f.offBar.bg:SetColorTexture(p.slot[1],p.slot[2],p.slot[3],.95)
    f.rangedBar:SetStatusBarColor(.22,.78,.94,1)
    f.rangedBar.bg:SetColorTexture(p.slot[1],p.slot[2],p.slot[3],.95)
end

function C:EnsureSwingFrame()
    if self.swingFrame then return self.swingFrame end
    local f=CreateFrame("Frame","ForeverSuiteSwingTimer",UIParent,"BackdropTemplate")
    self.swingFrame=f; f.fsFontModule="Combat"
    H:Skin(f); f:SetClampedToScreen(true)
    f:SetSize(240,46); f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,170)
    f.mainBar=makeSwingBar(f,FS.L.M_COMBAT_MAIN_HAND,-6)
    f.offBar=makeSwingBar(f,FS:Tr("SWING_OFF"),-25)
    f.rangedBar=makeSwingBar(f,FS:Tr("SWING_RANGED"),-44)
    f.offStart,f.offEnd,f.offSpeed=0,0,0
    f.mainStart,f.mainEnd,f.mainSpeed=0,0,0
    f.rangedStart,f.rangedEnd,f.rangedSpeed=0,0,0
    self:PaintSwingTimer()
    f:Hide()
    if FS.Layout then FS.Layout:Register("SwingTimer",f,FS.L.M_COMBAT_SWING_TIMER) end
    return f
end

local hands={"main","off","ranged"}
local function validSpeed(speed)
    if T:Number(speed) and speed>0 and speed<=60 then return speed end
end
-- UnitAttackSpeed and UnitRangedDamage can expose an unreadable secondary
-- result even when the speed itself is public. Read only the value we need.
local function handSpeed(kind)
    if kind=="ranged" then return (UnitRangedDamage("player")) end
    local main,off=UnitAttackSpeed("player")
    if kind=="off" then return off end
    return main
end
local function speedOf(kind) return validSpeed(T:Call(handSpeed,kind)) end
local slots={main=16,off=17,ranged=18}
local allowed={
    main={INVTYPE_WEAPON=true,INVTYPE_WEAPONMAINHAND=true,INVTYPE_2HWEAPON=true},
    off={INVTYPE_WEAPON=true,INVTYPE_WEAPONOFFHAND=true},
    ranged={INVTYPE_RANGED=true,INVTYPE_RANGEDRIGHT=true,INVTYPE_THROWN=true},
}
local verifiedWeapons={}
local function equipped(kind)
    if not slots[kind] then return false end
    local id=T:Call(GetInventoryItemID,"player",slots[kind])
    if not T:Number(id) then
        local link=T:Text(T:Call(GetInventoryItemLink,"player",slots[kind]))
        id=tonumber((link:match("item:(%d+)")))
    end
    if not id or id<=0 then return false end
    if verifiedWeapons[kind]==id then return true end
    local instant=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local _,_,_,location,_,class=T:Call(instant,id)
    if not location then
        local _,_,_,_,_,_,_,_,equip,_,_,itemClass=T:Call(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
        location,class=equip,itemClass
    end
    if not allowed[kind][location] or (class and class~=2) then return false end
    if class==2 then verifiedWeapons[kind]=id end
    return true
end
local function clear(f,kind)
    f[kind.."End"],f[kind.."Start"],f[kind.."Speed"]=0,0,0
    local bar=f[kind.."Bar"]
    bar.range=nil; bar:SetMinMaxValues(0,1); bar:SetValue(0)
    H:Countdown(bar.timer,0)
end

function C:LayoutSwingBars()
    local f=self.swingFrame
    if not f then return end
    local n=0
    for _,kind in ipairs(hands) do
        local bar=f[kind.."Bar"]
        local active=f.preview or f[kind.."End"]>0
        if active then
            if bar.row~=n then
                bar:ClearAllPoints()
                bar:SetPoint("TOPLEFT",f,"TOPLEFT",6,-6-19*n)
                bar.row=n
            end
            n=n+1
        end
        bar:SetShown(active)
    end
    f:SetHeight(28+19*math.max(0,n-1))
end

local function advance(f,kind,now,repeatAttack)
    local finish=f[kind.."End"]
    local speed=f[kind.."Speed"]
    if finish<=now then
        -- Only legacy clients need a prediction. Forever reports actual
        -- swings and may pause them for casts, movement or target changes.
        if repeatAttack and equipped(kind) then
            speed=speedOf(kind) or speed
            finish=now+speed
            f[kind.."Start"],f[kind.."End"],f[kind.."Speed"]=now,finish,speed
        else
            clear(f,kind)
            return true
        end
    end
    local bar=f[kind.."Bar"]
    if bar.range~=speed then bar:SetMinMaxValues(0,speed); bar.range=speed end
    bar:SetValue(math.max(0,speed-(finish-now)))
    H:Countdown(bar.timer,finish-now)
end
local function update(f,elapsed)
    local dt=(f.swingElapsed or 0)+(elapsed or 1/60)
    if dt<1/60 then f.swingElapsed=dt; return end
    f.swingElapsed=dt%(1/60)
    C:TickSwingTimer()
end
function C:TickSwingTimer()
    local f=self.swingFrame
    if not f or f.preview then return end
    if not self:SwingEnabled() then f:SetScript("OnUpdate",nil); f:Hide(); return end
    local now=GetTime()
    local main=f.mainEnd>0 and advance(f,"main",now,self.autoAttacking and not self.nativeSwings)
    local off=f.offEnd>0 and advance(f,"off",now)
    local ranged=f.rangedEnd>0 and advance(f,"ranged",now,self.autoRepeating and not self.nativeSwings)
    if main or off or ranged then self:LayoutSwingBars() end
    if f.mainEnd==0 and f.offEnd==0 and f.rangedEnd==0 then
        f:SetScript("OnUpdate",nil)
        f:Hide()
    end
end
function C:TriggerSwing(kind,duration)
    if not self:SwingEnabled() or (kind=="ranged" and not self:Data().swingRanged) then return false end
    if not equipped(kind) then return false end
    local speed=validSpeed(duration) or speedOf(kind)
    if not speed then return false end
    local f=self:EnsureSwingFrame()
    local now=GetTime()
    local new=f[kind.."End"]==0
    if kind=="ranged" and (f.mainEnd>0 or f.offEnd>0) then
        clear(f,"main"); clear(f,"off"); self.autoAttacking=false; new=true
    elseif kind~="ranged" and f.rangedEnd>0 then
        clear(f,"ranged"); self.autoRepeating=false; new=true
    end
    f[kind.."Start"],f[kind.."End"],f[kind.."Speed"]=now,now+speed,speed
    if new then self:LayoutSwingBars() end
    if f.preview then return true end
    f:Show()
    if not f:GetScript("OnUpdate") then f:SetScript("OnUpdate",update) end
    self:TickSwingTimer()
    return true
end
-- Samples never set live timestamps, even when the editor opens mid-swing.
function C:SetSwingPreview(show)
    local f=show and self:EnsureSwingFrame() or self.swingFrame
    if not f then return end
    f.preview=show
    self:LayoutSwingBars()
    if show then
        f:SetScript("OnUpdate",nil)
        self:DrawSwingSamples(f)
        f:Show()
    else
        for _,kind in ipairs(hands) do f[kind.."Bar"].range=nil end
        self:TickSwingTimer()
        if f:IsShown() then f:SetScript("OnUpdate",update) end
    end
end
function C:DrawSwingSamples(f,theme)
    local p=FS.Themes:Palette(theme)
    local colors={p.accent,p.secondary or p.accent,{.22,.78,.94}}
    local labels={FS.L.M_COMBAT_MAIN_HAND,FS:Tr("SWING_OFF"),FS:Tr("SWING_RANGED")}
    local times={.8,1.3,1.6}
    for i,kind in ipairs(hands) do
        local key=kind.."Bar"
        local b=f[key] or makeSwingBar(f,labels[i],-6-19*(i-1))
        f[key]=b
        local c=colors[i]
        b:SetStatusBarColor(c[1],c[2],c[3],1)
        b.bg:SetColorTexture(p.slot[1],p.slot[2],p.slot[3],.95)
        b:SetMinMaxValues(0,1); b:SetValue(1-times[i]/(i==2 and 1.8 or 2.8))
        H:Countdown(b.timer,times[i])
    end
end
local function rescale(f,kind)
    local now=GetTime()
    local finish=f[kind.."End"]
    if finish<=now then return end
    local old=f[kind.."Speed"]
    local speed=speedOf(kind)
    if not speed or speed==old then return end
    local left=(finish-now)*speed/old
    f[kind.."Start"],f[kind.."End"],f[kind.."Speed"]=now+left-speed,now+left,speed
end

local swingEvents=CreateFrame("Frame")
C.swingEvents=swingEvents
local events={"PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_DEAD","PLAYER_EQUIPMENT_CHANGED","UNIT_ATTACK_SPEED","UNIT_RANGEDDAMAGE","PLAYER_LEAVE_COMBAT","STOP_AUTOREPEAT_SPELL"}
local legacy={"PLAYER_ENTER_COMBAT","START_AUTOREPEAT_SPELL","UNIT_SPELLCAST_SUCCEEDED"}
local function register(list)
    for _,event in ipairs(list) do FS:RegisterClientEvent(swingEvents,event) end
end
local function reset(f)
    C.autoAttacking=false; C.autoRepeating=false
    if not f then return end
    for _,kind in ipairs(hands) do clear(f,kind) end
    f:SetScript("OnUpdate",nil)
    f:Hide()
end
function C:UpdateSwingTimer()
    local enabled=self:SwingEnabled()
    if self.swingListening~=enabled then
        self.swingListening=enabled
        verifiedWeapons={}
        for event in pairs(FS.client.frameEvents[swingEvents] or {}) do swingEvents:UnregisterEvent(event) end
        FS.client.frameEvents[swingEvents]=nil
        if enabled then
            register(events)
            self.nativeSwings=FS:RegisterClientEvent(swingEvents,"PLAYER_SWING") and
                (Enum and Enum.PlayerSwingType~=nil or C_SwingTimer~=nil or FS.client.isForever)
            if not self.nativeSwings then
                register(legacy)
                if self:CombatLogAllowed() then FS:RegisterClientEvent(swingEvents,"COMBAT_LOG_EVENT_UNFILTERED") end
            end
        end
    end
    if enabled or self.nativeSwingFrames then self:SuppressNativeSwingTimer(enabled) end
    if self.swingFrame and self.swingFrame.preview then return end
    if not enabled then reset(self.swingFrame); return end
    local f=self:EnsureSwingFrame()
    if not self:Data().swingRanged then self.autoRepeating=false; clear(f,"ranged") end
    self:PaintSwingTimer()
    self:LayoutSwingBars()
    self:TickSwingTimer()
end
local function playerSwing(duration,kind)
    if not T:Number(kind) or not H:Safe(duration) then return end
    local types=Enum and Enum.PlayerSwingType
    local hand
    if kind==(types and types.MainHand or 0) then hand="main"
    elseif kind==(types and types.OffHand or 1) then hand="off"
    elseif kind==(types and types.Ranged or 2) then hand="ranged" end
    if not hand then return end
    if T:Number(duration) and duration>=100 and duration<=60000 then duration=duration/1000 end
    if duration==0 then
        clear(C.swingFrame,hand); C:LayoutSwingBars(); C:TickSwingTimer()
    elseif duration==nil or validSpeed(duration) then
        C:TriggerSwing(hand,duration)
    end
end
swingEvents:SetScript("OnEvent",function(frame,event,unit,detail,spellID)
    if not FS.initialized or not C:SwingEnabled() then return end
    local f=C.swingFrame
    if event=="PLAYER_SWING" then
        C.nativeSwings=true
        playerSwing(unit,detail)
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_DEAD" or event=="PLAYER_REGEN_ENABLED" then
        reset(f)
        if event=="PLAYER_ENTERING_WORLD" then verifiedWeapons={} end
        if event=="PLAYER_ENTERING_WORLD" or C.nativeSwingPending then C:UpdateSwingTimer() end
    elseif event=="PLAYER_EQUIPMENT_CHANGED" then
        if not T:Number(unit) then return end
        local kind=hands[unit-15]
        if not kind then return end
        verifiedWeapons[kind]=nil
        clear(f,kind)
        C:LayoutSwingBars(); C:TickSwingTimer()
    elseif event=="UNIT_ATTACK_SPEED" or event=="UNIT_RANGEDDAMAGE" then
        if not H:Safe(unit) or unit~="player" then return end
        if event=="UNIT_ATTACK_SPEED" then rescale(f,"main"); rescale(f,"off") else rescale(f,"ranged") end
        C:TickSwingTimer()
    elseif event=="PLAYER_LEAVE_COMBAT" then
        C.autoAttacking=false; clear(f,"main"); clear(f,"off"); C:LayoutSwingBars(); C:TickSwingTimer()
    elseif event=="STOP_AUTOREPEAT_SPELL" then
        C.autoRepeating=false; clear(f,"ranged"); C:LayoutSwingBars(); C:TickSwingTimer()
    elseif C.nativeSwings then return
    elseif event=="PLAYER_ENTER_COMBAT" then C.autoAttacking=C:TriggerSwing("main")
    elseif event=="START_AUTOREPEAT_SPELL" then C.autoRepeating=C:TriggerSwing("ranged")
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" then
        if not H:Safe(unit) or unit~="player" or not H:Safe(spellID) then return end
        if RANGED_SPELLS[spellID] then C:TriggerSwing("ranged")
        elseif MELEE_SWING_SPELLS[spellID] then C:TriggerSwing("main") end
    elseif event=="COMBAT_LOG_EVENT_UNFILTERED" and C:CombatLogAllowed() then
        local _,subevent,_,sourceGUID,_,_,_,_,_,_,_,_,missOff,_,_,_,_,_,_,_,hitOff=T:Call(CombatLogGetCurrentEventInfo)
        if not sourceGUID or sourceGUID~=T:Call(UnitGUID,"player") then return end
        if subevent=="SWING_DAMAGE" or subevent=="SWING_MISSED" then
            local off=(subevent=="SWING_DAMAGE" and hitOff==true) or (subevent=="SWING_MISSED" and missOff==true)
            C:TriggerSwing(off and "off" or "main")
        elseif subevent=="RANGE_DAMAGE" or subevent=="RANGE_MISSED" then C:TriggerSwing("ranged") end
    end
end)
