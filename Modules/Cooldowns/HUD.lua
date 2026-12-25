local _,FS=...
local C,T,H=FS.modules.Cooldowns,FS.Tools,FS.HUD
local defaults=FS.defaults.cooldowns
defaults.interruptReady=false
defaults.strip=false
defaults.pins={}
C.options[#C.options+1]={key="interruptReady",label=FS:Tr("CD_INTERRUPT"),help=FS:Tr("CD_INTERRUPT_HELP")}
C.options[#C.options+1]={key="strip",label=FS:Tr("CD_STRIP"),help=FS:Tr("CD_STRIP_HELP")}

-- Classic interrupts, including lower ranks. A user-assigned group label
-- alone is not evidence that a spell can interrupt a cast.
local interrupts={
    ROGUE={1769,1768,1767,1766}, MAGE={2139},
    WARRIOR={6554,6552,1672,1671,72},
    SHAMAN={10414,10413,10412,8046,8045,8044,8042},
    WARLOCK={19647,19244},
}
local function known(id,pet)
    local bank=Enum and Enum.SpellBookSpellBank
    if pet then
        return T:Call(IsSpellKnown,id,true) or (bank and bank.Pet and T:Call(C_SpellBook and C_SpellBook.IsSpellKnown,id,bank.Pet))
    end
    return T:Call(IsPlayerSpell,id) or T:Call(IsSpellKnown,id)
        or T:Call(C_SpellBook and C_SpellBook.IsSpellKnown,id,bank and bank.Player)
end
local function timing(id)
    local start,duration,enabled,gcd
    if C_Spell and C_Spell.GetSpellCooldown then
        local cd=T:Call(C_Spell.GetSpellCooldown,id)
        if type(cd)~="table" then return end
        start,duration,enabled,gcd=cd.startTime,cd.duration,cd.isEnabled,cd.isOnGCD
    else
        start,duration,enabled=T:Call(GetSpellCooldown,id)
    end
    if not T:Number(start) or not T:Number(duration) or duration<0 or start<0
        or not H:Safe(enabled) or enabled==false or enabled==0 or not H:Safe(gcd) then return end
    return start,duration,gcd
end
local function texture(id)
    local icon=T:Call(C_Spell and C_Spell.GetSpellTexture or GetSpellTexture,id)
    if not icon then local _,_,file=T:Call(GetSpellInfo,id); icon=file end
    return icon
end
local function readySpell()
    if not T:Call(UnitCanAttack,"player","target") or T:Call(UnitIsDeadOrGhost,"player") then return end
    local _,class=T:Call(UnitClass,"player")
    local list=interrupts[class]
    if not list then return end
    for _,id in ipairs(list) do
        if known(id,class=="WARLOCK") then
            local start,duration=timing(id)
            if start and (duration==0 or start+duration<=GetTime())
                and T:Call(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell,id)==true then
                local range=T:Call(C_Spell and C_Spell.IsSpellInRange,id,"target")
                if range~=false and range~=0 then
                    local icon=texture(id)
                    if icon then return icon end
                end
            end
        end
    end
end
function C:ShowInterrupt(bar)
    if not bar then return end
    local icon
    if bar.canInterrupt and bar.startSeconds and bar.startSeconds+bar.durationSeconds>GetTime() and bar:IsShown() and self:Data().interruptReady
        and FS:IsModuleEnabled(self.name) then icon=readySpell() end
    if not icon then if bar.kick then bar.kick:Hide() end; return end
    if not bar.kick then
        bar.kick=bar:CreateTexture(nil,"OVERLAY")
        bar.kick:SetSize(18,18); bar.kick:SetPoint("LEFT",bar,"RIGHT",3,0)
    end
    bar.kick:SetTexture(icon); bar.kick:Show()
end
function C:RefreshInterrupt()
    local target=FS.modules.UnitFrames.frames.target
    if target then self:ShowInterrupt(target.cast) end
    local plate=T:Call(C_NamePlate and C_NamePlate.GetNamePlateForUnit,"target")
    local saved=plate and FS.modules.Nameplates.custom[plate]
    if saved and saved.canvas.fsSelected then self:ShowInterrupt(saved.canvas.cast) end
end

local function pinIndex(data,id)
    for i,spell in ipairs(data.pins) do if spell==id then return i end end
end
function C:Normalize()
    local d=self:Data()
    d.strip=d.strip==true; d.interruptReady=d.interruptReady==true
    if type(d.spells)~="table" then d.spells={} end
    local pins,seen={},{}
    if type(d.pins)=="table" then
        for _,id in ipairs(d.pins) do
            if T:Number(id) and id>0 and id%1==0 and d.spells[id] and not seen[id] then
                pins[#pins+1]=id; seen[id]=true
                if #pins==6 then break end
            end
        end
    end
    d.pins=pins
end
function C:CreateStrip()
    if self.stripFrame then return self.stripFrame end
    local f=CreateFrame("Frame","ForeverSuiteCooldownStrip",UIParent)
    self.stripFrame=f; f:SetSize(226,34); f:SetPoint("BOTTOM",UIParent,"BOTTOM",0,244)
    f:SetClampedToScreen(true); f:EnableMouse(false); f:Hide(); f.cells={}
    for i=1,6 do
        local b=CreateFrame("Frame",nil,f,"BackdropTemplate"); H:Skin(b); b:SetSize(34,34); b:EnableMouse(false)
        b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetAllPoints(); b.icon:SetTexCoord(.08,.92,.08,.92)
        b.icon:SetVertexColor(.65,.65,.65)
        b.text=H:Label(b,"",0,0,34); b.text:ClearAllPoints(); b.text:SetPoint("CENTER"); b.text:SetJustifyH("CENTER")
        FS:ApplyFont(b.text,12,"OUTLINE")
        f.cells[i]=b; b:Hide()
    end
    FS.Layout:Register("CooldownStrip",f,FS:Tr("CD_NAME"))
    return f
end
local function idle(f)
    if f then f:SetScript("OnUpdate",nil); f:Hide(); f.count=0 end
end
local function tick(f,elapsed)
    f.elapsed=f.elapsed+(elapsed or 0)
    if f.elapsed<.1 then return end
    f.elapsed=0
    local now=GetTime()
    for i=1,f.count do
        local cell=f.cells[i]
        local left=cell.finish-now
        if left<=0 then C:RefreshStrip(); return end
        local seconds=math.ceil(left)
        if seconds~=cell.seconds then
            cell.seconds=seconds
            cell.text:SetText(seconds>=60 and math.ceil(seconds/60).."m" or seconds)
        end
    end
end
function C:RefreshStrip()
    local d,f=self:Data(),self.stripFrame
    if not FS:IsModuleEnabled(self.name) or not d.strip or #d.pins==0 then idle(f); return end
    f=f or self:CreateStrip()
    local now,n=GetTime(),0
    local gcdStart,gcdDuration=timing(61304)
    for _,id in ipairs(d.pins) do
        if d.spells[id] and known(id) then
            local start,duration,gcd=timing(id)
            if start and duration>0 and start+duration>now and not gcd
                and not (gcdStart==start and gcdDuration==duration)
                and (gcd==false or gcdStart~=nil or duration>1.5) then
                n=n+1
                local b=f.cells[n]
                b.icon:SetTexture(texture(id) or 134400)
                b.finish=start+duration; b.id=id; b:Show()
            end
        end
    end
    for i=n+1,6 do f.cells[i]:Hide() end
    if n==0 then idle(f); return end
    if f.count~=n then
        for i=1,n do
            local b=f.cells[i]; b:ClearAllPoints(); b:SetPoint("CENTER",f,"CENTER",(i-(n+1)/2)*38,0)
        end
    end
    f.count=n; f.elapsed=.1; tick(f,0)
    f:SetScript("OnUpdate",tick); f:Show()
end
C.actions[4]={label=FS:Tr("CD_PIN"),run=function(self)
    local id=self.selected and self.selected.id
    local d=self:Data()
    if not id or not d.spells[id] then self.status=FS:Tr("CD_NONE"); return end
    local index=pinIndex(d,id)
    if index then table.remove(d.pins,index); self.status=FS:Tr("CD_UNPINNED")
    elseif #d.pins>=6 then self.status=FS:Tr("CD_FULL"); return
    else d.pins[#d.pins+1]=id; d.strip=true; self.status=FS:Tr("CD_PINNED") end
    self:RefreshStrip()
end}
local remove=C.actions[3].run
C.actions[3].run=function(self)
    remove(self); self:Normalize(); self:RefreshStrip()
end
local changed=C.SettingsChanged
function C:SettingsChanged()
    changed(self)
    self:RefreshStrip(); self:RefreshInterrupt()
end
