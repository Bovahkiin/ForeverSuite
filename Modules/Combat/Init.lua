local _,FS=...
local T=FS.Tools
local function nativeReportsAvailable()
    return C_DamageMeter and C_DamageMeter.GetCombatSessionFromType and Enum and Enum.DamageMeterType and Enum.DamageMeterSessionType
end
local events={"PLAYER_REGEN_DISABLED","ENCOUNTER_START","ENCOUNTER_END","DAMAGE_METER_COMBAT_SESSION_UPDATED","DAMAGE_METER_CURRENT_SESSION_UPDATED","DAMAGE_METER_RESET"}
if not nativeReportsAvailable() then events[#events+1]="COMBAT_LOG_EVENT_UNFILTERED" end
local C=T:Module("Combat","combat",FS.L.M_COMBAT_COMBAT,FS.L.M_COMBAT_GROUP_DAMAGE_HEALING_DEATHS_INTERRUPTS_AND,{report=true,metric="DamageDone",session="Current",showRates=true,selfOnly=false,maxEntries=100,swingTimer=false,swingRanged=true},events)
C.options={{key="report",label=FS.L.M_COMBAT_RECORD_COMBAT},{key="metric",label=FS.L.M_COMBAT_REPORT_METRIC,values={"DamageDone","HealingDone","Deaths","Interrupts","Dispels"}},{key="session",label=FS.L.M_COMBAT_REPORT_SESSION,values={"Current","Overall"}},{key="showRates",label=FS.L.M_COMBAT_SHOW_AMOUNT_PER_SECOND},{key="selfOnly",label=FS.L.M_COMBAT_ONLY_SHOW_MY_CHARACTER},{key="maxEntries",label=FS.L.M_COMBAT_MAXIMUM_REPORT_ROWS,values={10,25,50,100}},{key="swingTimer",label=FS.L.M_COMBAT_SHOW_WEAPON_SWING_TIMER,help=FS.L.M_COMBAT_DISPLAYS_THEMED_MAIN_HAND_AND_RANGED},{key="swingRanged",label=FS.L.M_COMBAT_SHOW_RANGED_SWING_BAR,help=FS.L.M_COMBAT_SHOWS_A_RANGED_AUTO_SHOT_SHOOT}}; C.people={}
local legacyMetrics={SWING_DAMAGE="damage",SPELL_DAMAGE="damage",RANGE_DAMAGE="damage",SPELL_PERIODIC_DAMAGE="damage",
    SPELL_HEAL="healing",SPELL_PERIODIC_HEAL="healing",SPELL_INTERRUPT="interrupts",SPELL_DISPEL="dispels",
    SPELL_STOLEN="dispels",UNIT_DIED="deaths"}
local reportMetrics={DamageDone="damage",HealingDone="healing",Deaths="deaths",Interrupts="interrupts",Dispels="dispels"}
local legacySourceLimit=256
function C:Reset()
    self.people={}; self.peopleCount=0; self.started=nil; self.finished=nil
    self.pull=nil; self.finishedPulls=nil
end
function C:Friendly(guid,flags)
    if T:Text(guid)=="" then return false end
    if bit and bit.band and T:Number(flags) and bit.band(flags,7)~=0 then return true end
    return guid==T:Call(UnitGUID,"player")
end
function C:Record(_,event,_,source,name,flags,_,dest,destName,destFlags,_,swingAmount,_,_,spellAmount,overheal)
    if not self:Data().report then return end
    local metric=legacyMetrics[T:Text(event)]
    if not metric then return end
    if metric=="deaths" then source,name,flags=dest,destName,destFlags end
    if not self:Friendly(source,flags) then return end
    local amount=1
    if metric=="damage" then
        amount=event=="SWING_DAMAGE" and swingAmount or spellAmount
        if not T:Number(amount) then return end
        amount=math.max(0,amount)
    elseif metric=="healing" then
        if not T:Number(spellAmount) or not T:Number(overheal) then return end
        amount=math.max(0,spellAmount-overheal)
    end
    local player=self.people[source]
    if not player then
        local count=self.peopleCount or 0
        if count>=legacySourceLimit and source~=T:Call(UnitGUID,"player") then return end
        player={name=T:Text(name),damage=0,healing=0,deaths=0,interrupts=0,dispels=0}
        self.people[source]=player; self.peopleCount=count+1
    end
    player[metric]=player[metric]+amount
    if not self.started then self.started=GetTime() end
end
function C:Event(event,...)
    if event=="COMBAT_LOG_EVENT_UNFILTERED" then
        if self:Data().report and not nativeReportsAvailable() and CombatLogGetCurrentEventInfo then self:Record(T:Call(CombatLogGetCurrentEventInfo)) end
        return
    end
    local native=nativeReportsAvailable()
    if not native then
        if event=="PLAYER_REGEN_DISABLED" then self.started=self.started or GetTime(); self.finished=nil
        elseif event=="PLAYER_REGEN_ENABLED" then self.finished=GetTime() end
    end
    self:HistoryEvent(native,event,...)
end
-- Record every hit, but let the visible report's existing one-second tick
-- sort the totals. Native session data is only readable after combat.
function C:RefreshOnEvent(event)
    if self.historyView or event=="COMBAT_LOG_EVENT_UNFILTERED" then return false end
    return event=="PLAYER_REGEN_DISABLED" or not InCombatLockdown()
end
function C:RefreshOnTick()
    return not self.historyView and not (InCombatLockdown() and nativeReportsAvailable())
end
function C:Build()
    if self.historyView then self:BuildHistory(); return end
    if nativeReportsAvailable() then self:BuildNative(); return end
    self.rows={}; local duration=math.max(1,(self.finished or GetTime())-(self.started or GetTime()))
    local data=self:Data()
    local player=data.selfOnly and T:Call(UnitGUID,"player")
    for guid,p in pairs(self.people) do if not data.selfOnly or guid==player then
        local amount=p[reportMetrics[data.metric] or "damage"] or 0
        self.rows[#self.rows+1]={id=guid,text=p.name..FS.L.M_COMBAT_DAMAGE..FS.HUD:Number(p.damage)..(self:Data().showRates and (" ("..math.floor(p.damage/duration).."/s)") or "")..FS.L.M_COMBAT_HEAL..FS.HUD:Number(p.healing)..FS.L.M_COMBAT_DEATHS..p.deaths..FS.L.M_COMBAT_INTERRUPTS..p.interrupts..FS.L.M_COMBAT_DISPELS..p.dispels,damage=amount} end end
    table.sort(self.rows,function(a,b) return a.damage>b.damage end)
    while #self.rows>self:Data().maxEntries do table.remove(self.rows) end
    self.status=CombatLogGetCurrentEventInfo and FS.L.M_COMBAT_CURRENT_REPORT..math.floor(duration)..FS.L.M_COMBAT_SECONDS_HEALING_EXCLUDES_OVERHEALING or FS.L.M_COMBAT_THIS_CLIENT_DOES_NOT_EXPOSE_A
end
function C:BuildNative()
    self.rows={}
    if InCombatLockdown() then self.status=FS.L.M_COMBAT_YOUR_READABLE_COMBAT_REPORT_UPDATES_AFTER; return end
    local available,reason=T:Call(C_DamageMeter.IsDamageMeterAvailable)
    if available==false then self.status=reason or FS.L.M_COMBAT_DAMAGE_METER_DATA_IS_UNAVAILABLE_HERE; return end
    local metric=Enum.DamageMeterType[self:Data().metric]; local session=Enum.DamageMeterSessionType[self:Data().session]
    if metric==nil or session==nil then self.status=FS.L.M_COMBAT_THIS_METRIC_IS_UNAVAILABLE_IN_THIS; return end
    local report=T:Call(C_DamageMeter.GetCombatSessionFromType,session,metric)
    local sources=type(report)=="table" and report.combatSources
    local data=self:Data()
    local player=data.selfOnly and T:Call(UnitGUID,"player")
    if type(sources)=="table" and FS.HUD:Safe(sources) then
        for _,row in ipairs(sources) do
            if type(row)=="table" and FS.HUD:Safe(row) then
                local name=T:Text(row.name); local amount=T:Number(row.totalAmount) and row.totalAmount or nil
                local guid=T:Text(row.sourceGUID)
                if name~="" and amount and (not data.selfOnly or guid~="" and guid==player) then
                    self.rows[#self.rows+1]={id=guid~="" and guid or nil,creature=T:Number(row.sourceCreatureID) and row.sourceCreatureID or nil,amount=amount,text=name.." | "..FS.HUD:Number(amount)..(data.showRates and T:Number(row.amountPerSecond) and " | "..FS.HUD:Number(row.amountPerSecond).."/s" or "")}
                end
            end
        end
    end
    table.sort(self.rows,function(a,b) return a.amount>b.amount end)
    while #self.rows>self:Data().maxEntries do table.remove(self.rows) end
    self.status=self:Data().session.." / "..self:Data().metric..FS.L.M_COMBAT_REPORTS_USE_THE_GAME_S_RECORDED
    if self.resetConfirm and GetTime()<self.resetConfirm then self.status=FS.L.M_COMBAT_CLICK_RESET_AGAIN_TO_CLEAR_ALL end
end
function C:Apply()
    if InCombatLockdown() or not SetCVar or not C_DamageMeter then return end
    if self.originalMeter==nil then self.originalMeter=T:Call(GetCVar,"damageMeterEnabled") end
    if self:Data().report then T:Call(SetCVar,"damageMeterEnabled","1") elseif self.originalMeter then T:Call(SetCVar,"damageMeterEnabled",self.originalMeter) end
end
local changed=C.SettingsChanged
function C:SettingsChanged()
    changed(self)
    self:SyncHistory()
    FS.DeathRecap:Sync()
    if not InCombatLockdown() and not FS:IsModuleEnabled(self.name) and self.originalMeter then T:Call(SetCVar,"damageMeterEnabled",self.originalMeter) end
    if self.UpdateSwingTimer then self:UpdateSwingTimer() end
end
C.actions={{label=FS.L.M_COMBAT_RESET,run=function(self)
    if InCombatLockdown() then return end
    if C_DamageMeter and C_DamageMeter.ResetAllCombatSessions then
        if self.resetConfirm and GetTime()<self.resetConfirm then T:Call(C_DamageMeter.ResetAllCombatSessions); self.resetConfirm=nil else self.resetConfirm=GetTime()+10 end
    else self:Reset() end
end},{label=FS.L.M_COMBAT_METRIC,run=function(self)
    local metrics={"DamageDone","HealingDone","Deaths","Interrupts","Dispels"}; local index=1
    for i,name in ipairs(metrics) do if name==self:Data().metric then index=i%#metrics+1 end end
    self:Data().metric=metrics[index]
end},{label=FS.L.M_COMBAT_SESSION,run=function(self) self:Data().session=self:Data().session=="Current" and "Overall" or "Current" end}}
