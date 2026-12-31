local _,FS=...
local F,T=FS.modules.LootFeed,FS.Tools
F.runs={}
F.limits.runs=5
F.limits.variants=120
F.runHelp={summary=FS.L.M_LOOTFEED_DUNGEON_LOOT_PERSONAL_DROPS_AND_LOOTED,
    empty=FS.L.M_LOOTFEED_NO_MATCHING_DROPS,hint=FS.L.M_LOOTFEED_ENTER_A_DUNGEON_WITH_DUNGEON_SUMMARIES}

local function coins(n)
    if n>100000000000 then return ("%.2fg"):format(n/10000) end
    return FS.modules.Vendor:Money(n)
end

local function refresh()
    if F.window and F.window:IsShown() and F.runsView and not InCombatLockdown() then F:Refresh() end
end

function F:StopRuns()
    FS.Farming:Stop()
    if self.runDetail==self.run then self.runDetail=nil end
    self.run=nil
    for _,run in ipairs(self.runs) do run.notify=nil end
end

-- Keep independent counters. Visible entries may merge, time out, wait for
-- item information or be filtered before they ever reach feed history.
function F:RecordDrop(entry)
    local run=self.run
    if not run or entry.preview or entry.crafted then return end
    if entry.kind=="money" then
        run.cash=run.cash+entry.quantity
    elseif entry.kind=="item" then
        run.quantity=run.quantity+entry.quantity
        local row=run.items[entry.link]
        if not row then
            if run.count>=self.limits.variants then
                run.overflow=run.overflow+entry.quantity
            else
                row={id=entry.id,name=entry.name,link=entry.link,quantity=0}
                run.items[entry.link]=row
                run.count=run.count+1
            end
        end
        if row then row.quantity=row.quantity+entry.quantity end
    else return end
    run.dirty=true
    run.announced=nil
end

function F:PriceRun(run)
    if InCombatLockdown() then return end
    local estimate,missing=0,run.overflow
    for _,entry in pairs(run.items) do
        entry.price,entry.provider,entry.note=self:ItemValue(entry)
        local amount=entry.price and entry.price*entry.quantity
        if T:Number(amount) and T:Number(estimate+amount+run.cash) then
            estimate=estimate+amount
        else
            entry.price=nil
            missing=missing+entry.quantity
        end
    end
    run.estimate=estimate; run.missing=missing
    run.source=self:Data().prices; run.dirty=nil
end

local function report(run)
    if run.dirty or not run.estimate or run.source~=F:Data().prices then F:PriceRun(run) end
    local text=(FS.L.M_LOOTFEED_S_D_ITEMS_LOOTED_S_ESTIMATED):format(
        run.name,run.quantity,coins(run.cash),coins(run.cash+run.estimate),run.missing)
    if run.overflow>0 then text=text..FS.L.M_LOOTFEED_PARTIAL_LIST end
    return text
end

local function announce(run)
    if not run.notify or InCombatLockdown() then return end
    run.notify=nil
    if run.quantity==0 and run.cash==0 then return end
    FS:Print(report(run)..FS.L.M_LOOTFEED_FS_LOOTFEED_RUNS)
    run.announced=true
end

function F:FlushRuns()
    if InCombatLockdown() then return end
    for i=#self.runs,1,-1 do announce(self.runs[i]) end
    if self.run then announce(self.run) end
    refresh()
end

function F:CompleteDungeon()
    local run=self.run
    if not run or run.completed then return end
    run.completed=true
    FS.DungeonProgress:Completed(run.name)
    -- Completion can precede the chest. Keep recording until the zone exit.
    C_Timer.After(5,function()
        if self.run~=run then return end
        run.notify=true
        announce(run)
        refresh()
    end)
end

function F:CheckDungeon()
    if not self:Data().dungeonRuns or not FS:IsModuleEnabled(self.name) then self:StopRuns(); return end
    local name,kind,difficulty,mode,_,_,_,map=T:Call(GetInstanceInfo)
    if not kind then kind=select(2,T:Call(IsInInstance)) end
    if not kind then return end
    local inside=kind=="party"
    name=T:Text(name)
    FS.Farming:Zone(name,kind,difficulty)
    if not inside then FS.DungeonProgress:Changed() end
    local run=self.run
    if run and inside and (not map or not run.map or map==run.map)
        and (name=="" or run.name==name or run.name=="Dungeon")
        and (not difficulty or not run.difficulty or run.difficulty==difficulty) then
        if name~="" then run.name=name end
        if T:Text(mode)~="" then run.mode=mode end
        run.map=map or run.map; run.difficulty=difficulty or run.difficulty
        return
    end
    if run then
        self.run=nil
        if run.quantity>0 or run.cash>0 then
            run.finished=GetTime()
            run.notify=not run.announced
            table.insert(self.runs,1,run)
            if #self.runs>self.limits.runs then
                local removed=table.remove(self.runs)
                if self.runDetail==removed then self.runDetail=nil end
            end
            announce(run)
        elseif self.runDetail==run then self.runDetail=nil end
    end
    if inside then
        self.run={name=name~="" and name or "Dungeon",map=map,difficulty=difficulty,mode=T:Text(mode),started=GetTime(),
            items={},count=0,quantity=0,overflow=0,cash=0,dirty=true}
    end
    refresh()
end

function F:BuildRuns()
    self.rows={}
    if InCombatLockdown() then self.status=FS.L.M_LOOTFEED_DUNGEON_TOTALS_REFRESH_AFTER_COMBAT; return end
    local run=self.runDetail
    if not run then
        local function add(r)
            local title=r.finished and "Finished" or r.completed and "Completed" or "In progress"
            local duration=math.floor((r.finished or GetTime())-r.started)
            local mode=r.mode~="" and (" | "..r.mode) or ""
            local text=("%s %d:%02d%s | %s"):format(title,math.floor(duration/60),duration%60,mode,report(r))
            self.rows[#self.rows+1]={id=r,run=r,text=text,detailLine=FS.L.M_LOOTFEED_SELECT_FOR_ITEMS_UNIT_PRICES_AND}
        end
        if self.run then add(self.run) end
        for _,saved in ipairs(self.runs) do add(saved) end
        self.status=self:Data().dungeonRuns and FS.L.M_LOOTFEED_SELECT_A_RUN_TOTAL_INCLUDES_LOOTED or FS.L.M_LOOTFEED_DUNGEON_SUMMARIES_ARE_OFF_IN_LOOT
        return
    end
    self.status=report(run)
    self.rows[1]={id="totals",text=FS.L.M_LOOTFEED_ESTIMATED_ITEMS..coins(run.estimate)..FS.L.M_LOOTFEED_MONEY..coins(run.cash).." | "..run.source,
        detailLine=FS.L.M_LOOTFEED_UNPRICED_DROPS_DO_NOT_CONTRIBUTE_TO}
    local drops={}
    for _,entry in pairs(run.items) do
        if not self.unpricedOnly or not entry.price then
            local total=entry.price and entry.quantity*entry.price
            local label=total and (coins(total).." | "..entry.provider) or FS.L.M_LOOTFEED_NO_PRICE
            drops[#drops+1]={id=entry.link,link=entry.link,total=total or 0,
                text=entry.name.." x"..entry.quantity.." | "..label,
                detailLine=total and (coins(entry.price)..FS.L.M_LOOTFEED_EACH..(entry.note or entry.provider)) or FS.L.M_LOOTFEED_EXCLUDED_FROM_THE_ESTIMATE}
        end
    end
    table.sort(drops,function(a,b) if a.total==b.total then return a.text<b.text end; return a.total>b.total end)
    for _,row in ipairs(drops) do self.rows[#self.rows+1]=row end
    if run.overflow>0 then
        self.rows[#self.rows+1]={text=run.overflow..FS.L.M_LOOTFEED_MORE_ITEMS_BEYOND_THE_120_VARIANT}
    elseif self.unpricedOnly and run.missing==0 then
        self.rows[#self.rows+1]={text=FS.L.M_LOOTFEED_ALL_RECORDED_ITEMS_HAVE_A_PRICE}
    end
end

function F:RefreshOnTick()
    if not self.runsView then return self.historyDirty end
    -- Coalesce drops into one update of the open run. Completed runs
    -- remain static, and FlushRuns handles the transition out of combat.
    return self.run and self.run.dirty and (not self.runDetail or self.runDetail==self.run)
        and not InCombatLockdown()
end
function F:RefreshOnEvent() return not self.runsView and self.historyDirty end

local function view(self,enabled,run)
    self.runsView=enabled; self.runDetail=run; self.unpricedOnly=nil
    self.page=1; self.selected=nil; self.noticeUntil=nil
    if self.window then self.window.search:SetText("") end
end
local show=F.ShowWindow
function F:ShowWindow(runs)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    view(self,runs==true)
    show(self)
end
function F:ShowRuns() self:ShowWindow(true) end
function F:OnSelect(row)
    if self.runsView and row and row.run and not InCombatLockdown() then
        view(self,true,row.run)
        self:Refresh()
    end
end
F.actions[4]={label=FS.L.M_LOOTFEED_DUNGEON_RUNS,run=function(self)
    view(self,not self.runsView or self.runDetail~=nil)
end}
F.actions[5]={label=FS.L.M_LOOTFEED_UNPRICED_ONLY,run=function(self)
    self.unpricedOnly=not self.unpricedOnly; self.page=1
end}
F.actions[6]={label=FS.L.M_LOOTFEED_REFRESH_PRICES,run=function(self)
    if self.runDetail then self:PriceRun(self.runDetail) end
end}
function F:UpdateActionLabels()
    local b=self.window.actionButtons
    b[1]:SetShown(not self.runsView); b[2]:SetShown(not self.runsView)
    b[4]:SetText(self.runDetail and FS.L.M_LOOTFEED_BACK_TO_RUNS or self.runsView and FS.L.M_LOOTFEED_FEED_HISTORY or FS.L.M_LOOTFEED_DUNGEON_RUNS)
    b[5]:SetShown(self.runDetail~=nil); b[6]:SetShown(self.runDetail~=nil)
    b[5]:SetText(self.unpricedOnly and FS.L.M_LOOTFEED_ALL_ITEMS or FS.L.M_LOOTFEED_UNPRICED_ONLY)
end
