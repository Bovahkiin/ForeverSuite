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
    self.currentPeople=nil; self.priorSeconds=nil
    self.pull=nil; self.finishedPulls=nil
end
local function newSource(name)
    return {name=name,damage=0,healing=0,deaths=0,interrupts=0,dispels=0}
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
        player=newSource(T:Text(name))
        self.people[source]=player; self.peopleCount=count+1
    end
    player[metric]=player[metric]+amount
    -- The first fight already matches Overall. Later fights only need
    -- per-source counters for players participating in this pull.
    if self.currentPeople and not self.finished then
        local current=self.currentPeople[source]
        if not current then current=newSource(player.name); self.currentPeople[source]=current end
        current[metric]=current[metric]+amount
    end
    if not self.started then self.started=GetTime() end
end
function C:WantsEvent(event,shown)
    local d=self:Data()
    if event=="COMBAT_LOG_EVENT_UNFILTERED" then return d.report and not nativeReportsAvailable() end
    local history=d.report and d.historyLimit>0
    if event=="ENCOUNTER_START" or event=="ENCOUNTER_END" then return history end
    if event=="PLAYER_REGEN_DISABLED" then return d.report or shown end
    -- Session notifications only feed native history and a visible report.
    return nativeReportsAvailable() and (shown or (history and event~="DAMAGE_METER_CURRENT_SESSION_UPDATED"))
end
function C:Event(event,...)
    if not self:Data().report then return end
    if event=="COMBAT_LOG_EVENT_UNFILTERED" then
        if not nativeReportsAvailable() and CombatLogGetCurrentEventInfo then self:Record(T:Call(CombatLogGetCurrentEventInfo)) end
        return
    end
    local native=nativeReportsAvailable()
    if not native then
        if event=="PLAYER_REGEN_DISABLED" then
            if self.started and self.finished then
                self.priorSeconds=(self.priorSeconds or 0)+math.max(0,self.finished-self.started)
                self.currentPeople={}
                self.started=nil
            end
            self.started=self.started or GetTime(); self.finished=nil
        elseif event=="PLAYER_REGEN_ENABLED" and self.started and not self.finished then self.finished=GetTime() end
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
-- Rank existing references first, then allocate and format only the rows
-- the selected report limit keeps. Neither source table is reordered.
local function rankNative(a,b) return a.totalAmount>b.totalAmount end
local function rankRows(rows,cap,before)
    table.sort(rows,before)
    for i=#rows,cap+1,-1 do rows[i]=nil end
end
function C:Build()
    if self.historyView then self:BuildHistory(); return end
    if nativeReportsAvailable() then self:BuildNative(); return end
    self.rows={}
    local data=self:Data()
    local overall=data.session=="Overall"
    local duration=self.started and (self.finished or GetTime())-self.started or 0
    duration=math.max(1,duration+(overall and self.priorSeconds or 0))
    local player=data.selfOnly and T:Call(UnitGUID,"player")
    local metric=reportMetrics[data.metric] or "damage"
    local rows,people=self.rows,overall and self.people or self.currentPeople or self.people
    for guid in pairs(people) do
        if not data.selfOnly or guid==player then rows[#rows+1]=guid end
    end
    rankRows(rows,data.maxEntries,function(a,b) return (people[a][metric] or 0)>(people[b][metric] or 0) end)
    for i,guid in ipairs(rows) do
        local p=people[guid]
        local amount=p[metric] or 0
        local rate=data.showRates and (" ("..math.floor(amount/duration).."/s)") or ""
        rows[i]={id=guid,meterName=p.name,meterRate=amount/duration,damage=amount,meterRank=i,
            text=p.name..FS.L.M_COMBAT_DAMAGE..FS.HUD:Number(p.damage)..(metric=="damage" and rate or "")
                ..FS.L.M_COMBAT_HEAL..FS.HUD:Number(p.healing)..(metric=="healing" and rate or "")
                ..FS.L.M_COMBAT_DEATHS..p.deaths..FS.L.M_COMBAT_INTERRUPTS..p.interrupts..FS.L.M_COMBAT_DISPELS..p.dispels}
    end
    local title=overall and (data.session.." | ") or FS.L.M_COMBAT_CURRENT_REPORT
    self.status=CombatLogGetCurrentEventInfo and title..math.floor(duration)..FS.L.M_COMBAT_SECONDS_HEALING_EXCLUDES_OVERHEALING or FS.L.M_COMBAT_THIS_CLIENT_DOES_NOT_EXPOSE_A
end
function C:BuildNative()
    self.rows={}
    if InCombatLockdown() then self.status=FS.L.M_COMBAT_YOUR_READABLE_COMBAT_REPORT_UPDATES_AFTER; return end
    local available,reason=T:Call(C_DamageMeter.IsDamageMeterAvailable)
    if available==false then self.status=reason or FS.L.M_COMBAT_DAMAGE_METER_DATA_IS_UNAVAILABLE_HERE; return end
    local metric=Enum.DamageMeterType[self:Data().metric]; local session=Enum.DamageMeterSessionType[self:Data().session]
    if metric==nil or session==nil then self.status=FS.L.M_COMBAT_THIS_METRIC_IS_UNAVAILABLE_IN_THIS; return end
    local report=T:Call(C_DamageMeter.GetCombatSessionFromType,session,metric)
    local sources=FS.HUD:Safe(report) and type(report)=="table" and report.combatSources
    local data=self:Data()
    local player=data.selfOnly and T:Call(UnitGUID,"player")
    if type(sources)=="table" and FS.HUD:Safe(sources) then
        for _,row in ipairs(sources) do
            if type(row)=="table" and FS.HUD:Safe(row) then
                if T:Text(row.name)~="" and T:Number(row.totalAmount)
                    and (not data.selfOnly or player and player~="" and T:Text(row.sourceGUID)==player) then
                    self.rows[#self.rows+1]=row
                end
            end
        end
    end
    rankRows(self.rows,data.maxEntries,rankNative)
    for i,row in ipairs(self.rows) do
        local guid=T:Text(row.sourceGUID)
        local rate=T:Number(row.amountPerSecond) and row.amountPerSecond or nil
        self.rows[i]={id=guid~="" and guid or nil,meterName=row.name,meterRate=rate,meterRank=i,
            creature=T:Number(row.sourceCreatureID) and row.sourceCreatureID or nil,amount=row.totalAmount,
            text=row.name.." | "..FS.HUD:Number(row.totalAmount)..(data.showRates and rate and " | "..FS.HUD:Number(rate).."/s" or "")}
    end
    self.status=self:Data().session.." / "..self:Data().metric..FS.L.M_COMBAT_REPORTS_USE_THE_GAME_S_RECORDED
    if self.resetConfirm and GetTime()<self.resetConfirm then self.status=FS.L.M_COMBAT_CLICK_RESET_AGAIN_TO_CLEAR_ALL end
end
function C:Apply()
    local read=C_CVar and C_CVar.GetCVar or GetCVar
    local write=C_CVar and C_CVar.SetCVar or SetCVar
    if InCombatLockdown() or not read or not write or not C_DamageMeter then return end
    local current=T:Call(read,"damageMeterEnabled")
    if FS:IsModuleEnabled(self.name) and self:Data().report and not FS.Compatibility.featureOff.meter then
        if self.originalMeter==nil then
            self.originalMeter=current
            if current=="0" then T:Call(write,"damageMeterEnabled","1") end
        end
    else
        if self.originalMeter=="0" and current=="1" then T:Call(write,"damageMeterEnabled","0") end
        self.originalMeter=nil
    end
end
local changed=C.SettingsChanged
function C:SettingsChanged()
    changed(self)
    self:SyncHistory()
    if FS.Style and FS.Style.Meter then FS.Style:Meter() end
    FS.DeathRecap:Sync()
    if not FS:IsModuleEnabled(self.name) and self.originalMeter then self:Apply() end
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
