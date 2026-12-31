local _,FS=...
local C,T,H=FS.modules.Combat,FS.Tools,FS.HUD
FS.defaults.combat.historyLimit=20
C.options[#C.options+1]={key="historyLimit",label=FS.L.M_COMBAT_FIGHTS_TO_KEEP,values={0,10,20,50},
    help=FS.L.M_COMBAT_KEEP_LOCAL_GROUP_SUMMARIES_FOR_THIS}
C.historyHelp={summary=FS.L.M_COMBAT_COMBAT_HISTORY_GROUP_TOTALS_BY_FIGHT,empty=FS.L.M_COMBAT_NO_SAVED_FIGHTS_HERE,
    hint=FS.L.M_COMBAT_ENABLE_RECORD_COMBAT_AND_KEEP_AT}

local function history(create)
    local hub=FS.Hub
    if create and not hub:Writable() then return end
    local key=FS.Extensions:CharacterKey()
    if not key then return end
    local record=hub:Characters()[key]
    if create and type(record)~="table" then
        hub:RecordIdentity()
        record=hub:Characters()[key]
    end
    if type(record)~="table" then return end
    if type(record.fights)~="table" then
        if not create then return end
        record.fights={}
    end
    return record.fights
end

local function trim(list,limit)
    if list then for i=#list,limit+1,-1 do list[i]=nil end end
end

function C:SyncHistory()
    local data=self:Data()
    if not FS:IsModuleEnabled(self.name) or not data.report or data.historyLimit==0 then
        self.pull=nil; self.finishedPulls=nil
    end
    if data.historyLimit>0 and FS.Hub:Writable() then trim(history(),data.historyLimit) end
end

-- Legacy reports accumulate until Reset. Snapshot only the four counters at
-- each boundary, keeping the per-hit path and the live report independent.
local function totals(people)
    local sum={damage=0,healing=0,interrupts=0,deaths=0}
    for _,p in pairs(people) do
        for key in pairs(sum) do sum[key]=sum[key]+(p[key] or 0) end
    end
    return sum
end

local metrics={damage="DamageDone",healing="HealingDone",interrupts="Interrupts",deaths="Deaths"}
local function amount(report)
    if type(report)~="table" then return end
    if not H:Safe(report.totalAmount) then return end
    if T:Number(report.totalAmount) and report.totalAmount>=0 then return report.totalAmount end
    local sources=report.combatSources
    if not H:Safe(sources) or type(sources)~="table" then return end
    local sum=0
    for _,source in ipairs(sources) do
        if not H:Safe(source) or type(source)~="table" or not T:Number(source.totalAmount) then return end
        sum=sum+source.totalAmount
    end
    return sum
end

local function readMeter(pull)
    local api=C_DamageMeter
    local types=Enum and Enum.DamageMeterType
    local current=Enum and Enum.DamageMeterSessionType and Enum.DamageMeterSessionType.Current
    if not api or not types or T:Call(api.IsDamageMeterAvailable)==false then return end
    local byID=pull.session and api.GetCombatSessionFromID
    local session=byID and pull.session or current
    if not session then return end
    local result,duration={}
    for key,metric in pairs(metrics) do
        if types[metric]~=nil then
            local report=T:Call(byID or api.GetCombatSessionFromType,session,types[metric])
            result[key]=amount(report)
            if type(report)=="table" and T:Number(report.durationSeconds) and report.durationSeconds>0 then
                duration=math.max(duration or 0,report.durationSeconds)
            end
        end
    end
    return result,duration
end

local function refreshHistory()
    if C.historyView and C.window and C.window:IsShown() then C:Refresh() end
end

local function save(pull,retry)
    local data=C:Data()
    if not FS:IsModuleEnabled("Combat") or not data.report or data.historyLimit==0 then return end
    local values,duration
    if pull.native then
        values,duration=readMeter(pull)
    else
        values=pull.totals
    end
    local meaningful=false
    for key in pairs(metrics) do
        if values and (values[key] or 0)>0 then meaningful=true; break end
    end
    if not meaningful and pull.native and retry then return "retry" end
    if not meaningful then return end
    local list=history(true)
    if not list then return end
    duration=math.max(1,duration or pull.finished-pull.start)
    local fight={name=pull.name or "Combat",boss=pull.boss,difficulty=pull.difficulty,result=pull.result,
        stamp=pull.stamp,duration=duration,dps=values.damage and values.damage/duration,
        hps=values.healing and values.healing/duration,interrupts=values.interrupts,deaths=values.deaths}
    table.insert(list,1,fight)
    trim(list,data.historyLimit)
end

local function flush(pull,retry)
    if pull~=C.pull or InCombatLockdown() then return end
    for _,previous in ipairs(C.finishedPulls or {}) do save(previous,false) end
    C.finishedPulls=nil
    if save(pull,retry)=="retry" then
        C_Timer.After(.8,function() flush(pull,false) end)
        return
    end
    C.pull=nil
    refreshHistory()
end

function C:HistoryEvent(native,event,id,name,difficulty,_,success)
    local data=self:Data()
    if event=="DAMAGE_METER_RESET" or not data.report or data.historyLimit==0 or not FS.Hub:Writable() then
        self.pull=nil; self.finishedPulls=nil; return
    end
    local pull=self.pull
    if event=="PLAYER_REGEN_DISABLED" or event=="ENCOUNTER_START" then
        if not pull or pull.finished then
            -- A new pull can start before the meter settles. Only carry over
            -- summaries we can still identify without reading the next fight.
            if pull and (pull.totals or (pull.session and C_DamageMeter and C_DamageMeter.GetCombatSessionFromID)) then
                self.finishedPulls=self.finishedPulls or {}
                if #self.finishedPulls>=data.historyLimit then table.remove(self.finishedPulls,1) end
                self.finishedPulls[#self.finishedPulls+1]=pull
            end
            pull={native=native,start=GetTime()}
            if not native then pull.before=totals(self.people) end
            self.pull=pull
        end
        if event=="ENCOUNTER_START" then
            pull.boss=T:Number(id) and id or nil
            pull.difficulty=T:Number(difficulty) and difficulty or nil
            pull.name=T:Text(name)~="" and name or "Boss"
        end
    elseif pull then
        if event=="ENCOUNTER_END" and T:Number(id) and pull.boss==id then
            if T:Number(success) then pull.result=success==1 and "Kill" or "Wipe" end
            if not pull.finished and not InCombatLockdown() then self:HistoryEvent(native,"PLAYER_REGEN_ENABLED") end
        elseif event=="DAMAGE_METER_COMBAT_SESSION_UPDATED" and T:Number(name) then
            -- This event carries the metric and session ID, not encounter data.
            pull.session=name
        elseif event=="PLAYER_REGEN_ENABLED" and not pull.finished then
            if pull.boss and not pull.result and T:Call(IsEncounterInProgress) then return end
            pull.finished=GetTime()
            pull.stamp=time and time() or 0
            if not native then
                pull.totals=totals(self.people)
                for k,v in pairs(pull.before) do pull.totals[k]=math.max(0,pull.totals[k]-v) end
            end
            -- Allow the meter to settle and accept a late ENCOUNTER_END.
            C_Timer.After(.35,function() flush(pull,true) end)
        end
    end
end

local function value(n)
    return T:Number(n) and H:Number(n) or "—"
end
local function change(a,b)
    if not T:Number(a) or not T:Number(b) then return "—" end
    return ("%+.0f"):format(a-b)
end
local function comparison(list,f,index)
    if not f.boss then return end
    for i=index+1,#list do
        local old=list[i]
        if type(old)=="table" and old.boss==f.boss and old.difficulty==f.difficulty then
            return (FS.L.M_COMBAT_VS_D_DPS_S_HPS_S):format(#list-i+1,
                change(f.dps,old.dps),change(f.hps,old.hps),change(f.interrupts,old.interrupts),change(f.deaths,old.deaths))
        end
    end
    return FS.L.M_COMBAT_NO_EARLIER_PULL_ON_THIS_DIFFICULTY
end

function C:BuildHistory()
    local list=history() or {}
    self.rows={}
    self.status=FS.L.M_COMBAT_SELECT_A_BOSS_PULL_TO_COMPARE
    if not FS.Hub:Writable() then self.status=FS.L.M_COMBAT_HISTORY_IS_READ_ONLY
    elseif not self:Data().report or self:Data().historyLimit==0 then self.status=FS.L.M_COMBAT_RECORDING_IS_PAUSED_IN_COMBAT_SETTINGS end
    for i,f in ipairs(list) do
        if type(f)=="table" and T:Number(f.duration) and (not self.bossesOnly or f.boss) then
            local stamp=date and T:Number(f.stamp) and date("%d %b %H:%M",f.stamp) or ""
            local delta=comparison(list,f,i)
            local title=("#%d %s %s  %d:%02d"):format(#list-i+1,T:Text(f.name),T:Text(f.result),math.floor(f.duration/60),math.floor(f.duration%60))
            local line=(FS.L.M_COMBAT_S_S_DPS_S_HPS_S):format(title,value(f.dps),value(f.hps),value(f.interrupts),value(f.deaths))
            local detail=stamp..(f.difficulty and FS.L.M_COMBAT_DIFFICULTY..f.difficulty or "")
            local row={id=f,text=line,detailLine=detail.."\n"..(delta or ""),comparison=delta or detail}
            if self.selected and self.selected.id==f then self.status=row.comparison end
            self.rows[#self.rows+1]=row
        end
    end
    if self.clearUntil and GetTime()<self.clearUntil then self.status=FS.L.M_COMBAT_PRESS_CONFIRM_CLEAR_TO_ERASE_ALL end
end

function C:OnSelect(row)
    if self.historyView and row then self.status=row.comparison; self.noticeUntil=nil end
end

function C:SetHistoryView(enabled)
    self.historyView=enabled
    self.selected=nil; self.page=1; self.noticeUntil=nil; self.clearUntil=nil; self.resetConfirm=nil
    if self.window then self.window.search:SetText("") end
end

local show=C.ShowWindow
function C:ShowWindow(asHistory)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    self:SetHistoryView(asHistory==true)
    show(self)
end

function C:ShowHistory() self:ShowWindow(true) end

C.actions[4]={label=FS.L.M_COMBAT_HISTORY,run=function(self) self:SetHistoryView(not self.historyView) end}
C.actions[5]={label=FS.L.M_COMBAT_BOSSES_ONLY,run=function(self)
    self.bossesOnly=not self.bossesOnly
    self:SetHistoryView(true)
end}
C.actions[6]={label=FS.L.M_COMBAT_CLEAR_HISTORY,run=function(self)
    if InCombatLockdown() or not FS.Hub:Writable() then return end
    if self.clearUntil and GetTime()<self.clearUntil then
        trim(history(),0)
        self:SetHistoryView(true)
    else
        self.clearUntil=GetTime()+10
        C_Timer.After(10,function()
            if self.clearUntil and GetTime()>=self.clearUntil then self.clearUntil=nil; refreshHistory() end
        end)
    end
end}

C.actions[7]={label="Death Recap",run=function()
    if not InCombatLockdown() then FS.modules.Workbench:Choose(FS.DeathRecap.view) end
end}
function C:UpdateActionLabels()
    local buttons=self.window.actionButtons
    for i=1,3 do buttons[i]:SetShown(not self.historyView) end
    buttons[4]:SetText(self.historyView and FS.L.M_COMBAT_LIVE_REPORT or FS.L.WORD_HISTORY)
    buttons[5]:SetShown(not not self.historyView)
    buttons[5]:SetText(self.bossesOnly and FS.L.M_COMBAT_ALL_FIGHTS or FS.L.M_COMBAT_BOSSES_ONLY)
    buttons[6]:SetShown(not not self.historyView)
    buttons[7]:SetShown(not not self.historyView)
    buttons[6]:SetText(self.clearUntil and GetTime()<self.clearUntil and FS.L.M_COMBAT_CONFIRM_CLEAR or FS.L.M_COMBAT_CLEAR_HISTORY)
end
