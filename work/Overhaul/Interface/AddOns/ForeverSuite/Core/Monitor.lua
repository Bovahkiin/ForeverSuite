local _,FS=...
local P=FS.Performance
local seconds=30
-- Instrument our own entry points only. No script hooks, profiling CVar,
-- permanent tick or bookkeeping on normal module calls.
local methods={"Event","Tick","Refresh","Update","SettingsChanged","RefreshUnit","RefreshCast",
    "RefreshBarVisibility","UpdateNavigation","UpdateMinimapOverlay","UpdateTrail","UpdateTracker",
    "UpdateQuestPins","UpdateReminder","RefreshPlates","UpdateSwingTimer","RefreshAuras"}

local function heap()
    local kb
    if gcinfo then kb=FS.Tools:Call(gcinfo)
    elseif collectgarbage then kb=FS.Tools:Call(collectgarbage,"count") end
    if FS.Tools:Number(kb) and kb>=0 then return kb end
end

-- Pass through all return values including nil holes. Attribute nested calls
-- only to the outermost entry point, even when it calls another module.
local function finish(run,stat,start,kb,ok,...)
    local elapsed=P:Now()
    local after=kb and heap()
    run.busy=nil
    if elapsed and start and elapsed>=start then
        local ms=elapsed-start
        stat.calls=stat.calls+1
        stat.total=stat.total+ms
        stat.max=math.max(stat.max,ms)
    end
    if after then
        local change=after-kb
        stat.heapCalls=(stat.heapCalls or 0)+1
        stat.delta=(stat.delta or 0)+change
        stat.largest=math.max(stat.largest or change,change)
        if change<0 then stat.drops=(stat.drops or 0)+1 end
    end
    if not ok then error((...),0) end
    return ...
end

local function instrument(run,module,key,stat)
    local original=module[key]
    if type(original)~="function" then return end
    local function measured(...)
        if run.busy or P.run~=run then return original(...) end
        run.busy=true
        local kb=run.heap and heap()
        local start=P:Now()
        return finish(run,stat,start,kb,pcall(original,...))
    end
    run.hooks[#run.hooks+1]={module=module,key=key,original=original,measured=measured}
    module[key]=measured
end

local function refreshPanel()
    local w=FS.modules.Workbench
    if not w.window or not w.window:IsShown() or InCombatLockdown() then return end
    local view=w:Data().view
    if view=="Performance" or view==FS.MemoryInspector.view then w:Refresh() end
end

function P:StopRun()
    local run=self.run
    if not run then return end
    self.run=nil
    for _,hook in ipairs(run.hooks) do
        if hook.module[hook.key]==hook.measured then hook.module[hook.key]=hook.original end
    end
    run.hooks=nil
    run.elapsed=GetTime()-run.started
    run.last=self:Snapshot("End")
    self.lastRun=run
    self.modulesView=true
    refreshPanel()
end

function P:StartRun(inspectMemory)
    if self.run or InCombatLockdown() then return end
    local run={first=self:Snapshot("Start"),stats={},hooks={},heap=heap()~=nil,clock=self:Now()~=nil,
        started=GetTime(),frames=0,sum=0}
    self.run=run
    self.modulesView=true
    if run.clock or (inspectMemory and run.heap) then
        for name,module in FS:EachModule() do
            if name~="Workbench" then
                local stat={name=name,calls=0,total=0,max=0}
                run.stats[name]=stat
                for _,method in ipairs(methods) do instrument(run,module,method,stat) end
            end
        end
    end
    local function sample()
        if self.run~=run then return end
        local fps=FS.Tools:Call(GetFramerate)
        if FS.Tools:Number(fps) and fps>=0 then
            run.frames=run.frames+1
            run.sum=run.sum+fps
            run.min=math.min(run.min or fps,fps)
        end
        if GetTime()-run.started>=seconds then self:StopRun()
        else C_Timer.After(1,sample) end
    end
    C_Timer.After(1,sample)
end

local function fmt(n,pattern)
    return n and pattern:format(n) or "—"
end

local function snapshotRow(s,i)
    return {id=i,text=("%s  |  %s FPS  |  %s MiB  |  %s ms/frame  |  Peak %s ms"):format(
        s.label,fmt(s.fps,"%.0f"),fmt(s.memory,"%.2f"),fmt(s.average,"%.3f"),fmt(s.peak,"%.3f")),
        detailLine=P:Describe(s)}
end

function P:Report()
    local rows={}
    local labels={"Capture snapshot",self.run and "Stop measurement" or "Measure 30 seconds",
        self.modulesView and "Addon snapshots" or "Module results"}
    if not self.modulesView then
        for i,sample in ipairs(self.samples) do rows[i]=snapshotRow(sample,i) end
        return rows,labels,"ForeverSuite totals  |  Last 6 snapshots  |  Startup "..fmt(self.startupMS,"%.2f ms").."  |  Peak covers this session."
    end
    local run=self.run or self.lastRun
    if not run then return rows,labels,"Start a measurement before pulling. The timer stops after 30 seconds." end
    rows[1]=snapshotRow(run.first,"start")
    if run.last then rows[2]=snapshotRow(run.last,"end") end
    if run.frames>0 then
        rows[#rows+1]={id="fps",text=("Sampled FPS  |  Average %.1f  |  Low %.1f  |  %d samples"):format(run.sum/run.frames,run.min,run.frames),
            detailLine="Client FPS sampled once per second across the whole game."}
    end
    local stats={}
    for _,stat in pairs(run.stats) do if stat.calls>0 then stats[#stats+1]=stat end end
    local order=self.byHeap and "delta" or "total"
    table.sort(stats,function(a,b)
        if a[order]==b[order] then return a.name<b.name end
        return (a[order] or -math.huge)>(b[order] or -math.huge)
    end)
    if run.heap and run.clock then labels[4]=self.byHeap and "Sort by time" or "Sort by heap change" end
    for _,s in ipairs(stats) do
        rows[#rows+1]={id=s.name,text=("%s  |  %.2f ms  |  %d calls  |  Heap %s KiB"):format(
            s.name,s.total,s.calls,fmt(s.delta,"%+.1f")),
            detailLine=("Average %.3f ms, slowest %.3f ms. Timed outer calls include nested work. Shared Lua heap changes include garbage collection and do not measure retained module memory."):format(s.total/s.calls,s.max)}
    end
    local status=self.run and "Measuring for 30 s. Results refresh at the end." or ("Measured %.1f s."):format(run.elapsed)
    if not run.clock then status=status.." Module timing unavailable."
    elseif not run.heap then status=status.." Shared heap unavailable."
    else status=status.." Heap changes are estimates across shared Lua memory." end
    return rows,labels,status
end

function P:Action(index)
    if InCombatLockdown() then return end
    if index==1 then
        self:Capture(date and date("%H:%M:%S") or "Snapshot")
        self.modulesView=false
    elseif index==2 then
        if self.run then self:StopRun() else self:StartRun() end
    elseif index==3 then self.modulesView=not self.modulesView
    elseif index==4 then self.byHeap=not self.byHeap end
end
