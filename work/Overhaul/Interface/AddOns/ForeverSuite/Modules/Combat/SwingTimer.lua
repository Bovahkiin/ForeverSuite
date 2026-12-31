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

local hands={"main","off","ranged"}
local sampleWeapons={main="INV_Sword_04",off="INV_Weapon_ShortBlade_15",ranged="INV_Weapon_Bow_07"}
local function weaponArt(bar,icon)
    if bar.shownIcon==icon then return end
    bar.shownIcon=icon
    bar.glyph:SetTexture(icon)
end
local cardBackdrop={bgFile=H.texture,edgeFile=H.texture,edgeSize=1}
local rowHeight=22
local function part(parent,layer,x,y,w,h)
    local t=parent:CreateTexture(nil,layer)
    t.ignoreInLayout=true; t.fsSuiteStyle=true
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y); t:SetSize(w,h)
    return t
end
local function caption(card,text,x,w,align)
    local t=H:Label(card,text,x,-1,w)
    t:SetHeight(18); t:SetJustifyH(align)
    if t.SetMaxLines then t:SetMaxLines(1) end
    if t.SetWordWrap then t:SetWordWrap(false) end
    t.fsFace=FS.boldFont; t.fsFontModule="Combat"
    FS:ApplyFont(t,11,"")
    return t
end
-- The countdown and label sit outside the moving fill. A cast or attack
-- never needs a new frame, and the cards don't intercept world clicks.
local function makeSwingBar(parent,hand)
    local card=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    card.fsThemeTransparent=true; card.fsSuiteStyle=true; card:EnableMouse(false)
    card:SetSize(240,rowHeight-2); card:SetBackdrop(cardBackdrop)
    local bar=CreateFrame("StatusBar",nil,card)
    bar.card=card; bar:EnableMouse(false)
    bar:SetSize(82,6); bar:SetPoint("TOPLEFT",card,"TOPLEFT",105,-7)
    bar:SetStatusBarTexture(H.eclipseBar)
    bar:SetMinMaxValues(0,1); bar:SetValue(0)
    bar.bg=bar:CreateTexture(nil,"BACKGROUND"); bar.bg:SetAllPoints()
    bar.ticks={}
    for i=1,3 do
        bar.ticks[i]=part(bar,"OVERLAY",math.floor(82*i/4),0,1,6)
    end
    bar.rail=part(card,"ARTWORK",1,1,2,18)
    bar.badge=part(card,"BORDER",3,1,21,18)
    bar.glyph=part(card,"OVERLAY",5,2,16,16)
    bar.glyph:SetTexCoord(.07,.93,.07,.93)
    bar.chip=part(card,"BORDER",193,1,46,18)
    local name=hand=="main" and FS.L.M_COMBAT_MAIN_HAND or FS:Tr(hand=="off" and "SWING_OFF" or "SWING_RANGED")
    bar.label=caption(card,name,30,70,"LEFT")
    bar.timer=caption(card,"",194,44,"CENTER")
    return bar
end
local function place(bar,parent,index)
    if bar.row==index then return end
    bar.card:ClearAllPoints()
    bar.card:SetPoint("TOPLEFT",parent,"TOPLEFT",0,-1-rowHeight*index)
    bar.row=index
end
local function paint(bar,hand,p)
    if bar.palette==p then return end
    bar.palette=p
    local c=hand=="off" and p.secondary or p.accent
    local r,g,b=c[1],c[2],c[3]
    if hand=="ranged" then
        r,g,b=.30+.70*r,.30+.70*g,.30+.70*b
    end
    bar.card:SetBackdropColor(unpack(p.card))
    bar.card:SetBackdropBorderColor(unpack(p.border))
    bar.bg:SetColorTexture(unpack(p.slot))
    bar:SetStatusBarColor(r,g,b,1)
    for _,tick in ipairs(bar.ticks) do tick:SetColorTexture(p.surface[1],p.surface[2],p.surface[3],.65) end
    bar.rail:SetColorTexture(r,g,b,1)
    bar.badge:SetColorTexture(unpack(p.selected))
    bar.chip:SetColorTexture(unpack(p.sidebar))
    bar.label:SetTextColor(.943,.94,.997,1)
    bar.timer:SetTextColor(r,g,b,1)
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
                if self.originalSwingCVars[cvar]==nil then self.originalSwingCVars[cvar]="1" end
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
    if not hide then
        -- Restore only frames we hid, even if a replacement has taken over
        -- their global name. Leave later changes to the native UI intact.
        for native,state in pairs(self.nativeSwingFrames) do
            if state.hidden and not (native.IsForbidden and native:IsForbidden()) then
                state.hidden=false
                native:SetAlpha(state.alpha)
                if FS.modules.Character and FS.modules.Character.NativeMouse then
                    FS.modules.Character:NativeMouse(native,false)
                end
            end
        end
        return
    end
    for _,native in ipairs(collectNativeSwingFrames()) do
        local state=self.nativeSwingFrames[native]
        if not state then
            state={}; self.nativeSwingFrames[native]=state
            if hooksecurefunc then
                hooksecurefunc(native,"SetAlpha",function(frame,alpha)
                    if state.hidden and not state.setting and not (frame.IsForbidden and frame:IsForbidden())
                        and not (InCombatLockdown() and frame.IsProtected and frame:IsProtected()) then
                        if T:Number(alpha) then state.alpha=alpha end
                        state.setting=true; frame:SetAlpha(0); state.setting=false
                    end
                end)
            end
        end
        local alpha=native:GetAlpha()
        if T:Number(alpha) then
            if not state.hidden then state.alpha=alpha end
            state.hidden=true
            if alpha~=0 then state.setting=true; native:SetAlpha(0); state.setting=false end
            if FS.modules.Character and FS.modules.Character.NativeMouse then
                FS.modules.Character:NativeMouse(native,true)
            end
        end
    end
end

function C:PaintSwingTimer()
    local f=self.swingFrame; if not f then return end
    local p=FS.Themes:Palette()
    for _,kind in ipairs(hands) do paint(f[kind.."Bar"],kind,p) end
end

function C:EnsureSwingFrame()
    if self.swingFrame then return self.swingFrame end
    local f=CreateFrame("Frame","ForeverSuiteSwingTimer",UIParent)
    self.swingFrame=f; f.fsFontModule="Combat"
    f:EnableMouse(false); f:SetClampedToScreen(true)
    f:SetSize(240,rowHeight); f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,170)
    for _,kind in ipairs(hands) do
        f[kind.."Bar"]=makeSwingBar(f,kind)
        f[kind.."Start"],f[kind.."End"],f[kind.."Speed"]=0,0,0
    end
    self:PaintSwingTimer()
    f:Hide()
    if FS.Layout then FS.Layout:Register("SwingTimer",f,FS.L.M_COMBAT_SWING_TIMER) end
    return f
end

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
local function texture(value)
    if T:Number(value) and value>0 and value~=134400 or T:Text(value)~="" then return value end
end
local function equipped(kind)
    if not slots[kind] then return false end
    local id=T:Call(GetInventoryItemID,"player",slots[kind])
    if not T:Number(id) then
        local link=T:Text(T:Call(GetInventoryItemLink,"player",slots[kind]))
        id=tonumber((link:match("item:(%d+)")))
    end
    if not id or id<=0 then return false end
    local old=verifiedWeapons[kind]
    if old and old.id==id then return true,old.icon end
    local instant=C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
    local _,_,_,location,art,class=T:Call(instant,id)
    if not location then
        local _,_,_,_,_,_,_,_,equip,icon,_,itemClass=T:Call(C_Item and C_Item.GetItemInfo or GetItemInfo,id)
        location,class,art=equip,itemClass,icon
    end
    if not allowed[kind][location] or (class and class~=2) then return false end
    -- Resolve once per equipped weapon, never from the animation loop.
    -- Leave missing textures uncached so the next swing can retry.
    local icon=texture(T:Call(_G.GetInventoryItemTexture,"player",slots[kind]))
        or texture(art) or texture(T:Call(C_Item and C_Item.GetItemIconByID,id))
    if class==2 and icon then verifiedWeapons[kind]={id=id,icon=icon} end
    return true,icon or 134400
end
local function clear(f,kind)
    f[kind.."End"],f[kind.."Start"],f[kind.."Speed"]=0,0,0
    if f.preview then return end
    local bar=f[kind.."Bar"]
    bar.range=nil; bar:SetMinMaxValues(0,1); bar:SetValue(0)
    H:Countdown(bar.timer,nil)
end

function C:LayoutSwingBars()
    local f=self.swingFrame
    if not f then return end
    local n=0
    for _,kind in ipairs(hands) do
        local bar=f[kind.."Bar"]
        local active=f.preview or f[kind.."End"]>0
        if active then place(bar,f,n); n=n+1 end
        bar.card:SetShown(active)
        bar:SetShown(active)
    end
    f:SetHeight(rowHeight*math.max(1,n))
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
    H:Countdown(bar.timer,finish-now,true)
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
function C:UseRangedTimer()
    return self:Data().swingRanged and not FS.Compatibility.featureOff.ranged
end
function C:TriggerSwing(kind,duration)
    if not self:SwingEnabled() or (kind=="ranged" and not self:UseRangedTimer()) then return false end
    local valid,icon=equipped(kind)
    if not valid then return false end
    local speed=validSpeed(duration) or speedOf(kind)
    if not speed then return false end
    local f=self:EnsureSwingFrame()
    local bar=f[kind.."Bar"]
    bar.liveIcon=icon
    if not f.preview then weaponArt(bar,icon) end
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
        for _,kind in ipairs(hands) do
            local bar=f[kind.."Bar"]
            bar.range=nil; weaponArt(bar,bar.liveIcon)
        end
        self:TickSwingTimer()
        if f:IsShown() then f:SetScript("OnUpdate",update) end
    end
end
local samples={{.8,2.8},{1.3,1.8},{1.6,2.8}}
function C:DrawSwingSamples(f,theme)
    local p=FS.Themes:Palette(theme)
    for i,kind in ipairs(hands) do
        local key=kind.."Bar"
        local b=f[key] or makeSwingBar(f,kind)
        f[key]=b
        weaponArt(b,"Interface\\Icons\\"..sampleWeapons[kind])
        place(b,f,i-1); paint(b,kind,p)
        b.range=nil
        b:SetMinMaxValues(0,1)
        b:SetValue(1-samples[i][1]/samples[i][2])
        H:Countdown(b.timer,samples[i][1],true)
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
    if not f.preview then f:Hide() end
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
    if not enabled then reset(self.swingFrame); return end
    local f=self:EnsureSwingFrame()
    if not self:UseRangedTimer() then self.autoRepeating=false; clear(f,"ranged") end
    if f.preview then return end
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
