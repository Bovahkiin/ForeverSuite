local _,FS=...
local I={view="Module Memory Inspector",order=1}
FS.MemoryInspector=I
local P=FS.Performance
local orders={"entries","strings","heap"}
-- Only plain module data. UI objects, closures and shared game data are not
-- ownership boundaries. Never follow references from the module object itself.
local caches={
    Bags={"newItems","previousTotals"},GearAdvisor={"plannerItemCache"},
    Quests={"pinLocations"},LootFeed={"entries","queue","pending"},
}
local function countData(name,module)
    local seen={}
    local result={entries=0,tables=0,strings=0}
    local function walk(v,depth)
        if not FS.HUD:Safe(v) then result.partial=true;return end
        local kind=type(v)
        if kind=="string" then
            if not seen[v] then seen[v]=true;result.strings=result.strings+#v end
        elseif kind=="table" and not seen[v] then
            if depth>16 or getmetatable(v) then result.partial=true;return end
            seen[v]=true
            result.tables=result.tables+1
            for key,value in next,v do
                if result.entries>=5000 then result.partial=true;return end
                result.entries=result.entries+1
                walk(key,depth+1)
                walk(value,depth+1)
            end
        end
    end
    local key=name=="Profiles" and "profiles" or module.key
    if not key or type(FS.db[key])~="table" then return end
    walk(FS.db[key],0)
    result.settings=result.entries
    if caches[name] then
        for _,field in ipairs(caches[name]) do walk(module[field],0) end
    end
    return result
end

function I:Scan()
    if InCombatLockdown() then return end
    local snapshot=P:Snapshot("Data scan")
    local counts={}
    for name,module in FS:EachModule() do
        local ok,data=pcall(countData,name,module)
        if ok and data then
            local old=self.counts and self.counts[name]
            if old and not old.partial and not data.partial then
                data.change=data.entries-old.entries
            end
            counts[name]=data
        end
    end
    self.counts=counts
    self.memory=snapshot.memory
end

local function fmt(n,pattern) return n and pattern:format(n) or "—" end
local function details(name,data,stat)
    local lines={"Data at last scan"}
    if data then
        lines[#lines+1]=("Tables: %d    Entries: %d    Unique string bytes: %d"):format(data.tables,data.entries,data.strings)
        lines[#lines+1]="Entry change from previous complete scan: "..fmt(data.change,"%+d")
        lines[#lines+1]="Saved settings and data: "..data.settings.." entries"
        if caches[name] then
            lines[#lines+1]="Additional cache entries: "..(data.entries-data.settings).." ("..table.concat(caches[name],", ")..")"
        end
        if data.partial then lines[#lines+1]="Partial scan. A limit or restricted value was encountered." end
        lines[#lines+1]="String bytes count distinct keys and values within this module. Shared strings may appear in multiple modules. Table overhead, UI objects and code are excluded."
    else lines[#lines+1]="No data scan available." end
    lines[#lines+1]="\nShared Lua heap during measured outer calls"
    if stat and stat.heapCalls then
        lines[#lines+1]=("Samples: %d    Net change: %+.2f KiB    Largest change: %+.2f KiB"):format(stat.heapCalls,stat.delta,stat.largest)
        lines[#lines+1]=("Mean change: %+.2f KiB    Negative samples: %d"):format(stat.delta/stat.heapCalls,stat.drops or 0)
    else lines[#lines+1]="No readable heap samples for this module." end
    lines[#lines+1]="Measurements include nested calls, other Lua activity and garbage collection. They cannot establish retained memory or a leak."
    return table.concat(lines,"\n")
end

function I:Report()
    local rows={}
    local run=P.run or P.lastRun
    local order=orders[self.order]
    for name in FS:EachModule() do
        local data=self.counts and self.counts[name]
        local stat=run and run.stats[name]
        local delta=stat and stat.delta
        if data or delta then
            local entries=data and (data.entries..(data.partial and "+" or "")) or "—"
            local bytes=data and (data.strings..(data.partial and "+" or "")) or "—"
            rows[#rows+1]={id=name,entries=data and data.entries,strings=data and data.strings,heap=delta,
                text=("%s  |  %s entries  |  %s B text  |  Heap %s KiB"):format(name,entries,bytes,fmt(delta,"%+.1f")),
                detailLine="Open Details for the scope, limits and sample counts."}
        end
    end
    table.sort(rows,function(a,b)
        if a[order]==b[order] then return a.id<b.id end
        return (a[order] or -math.huge)>(b[order] or -math.huge)
    end)
    local status=self.counts and ("Addon at scan: "..fmt(self.memory,"%.2f MiB")..". + means partial.") or "Scan data to count module entries and text."
    if P.run then status=status.." Measuring for 30 s."
    elseif run and not run.heap then status=status.." Heap unavailable."
    elseif run then status=status.." Heap over "..fmt(run.elapsed,"%.1f s").."." end
    return rows,{"Scan data",P.run and "Stop measurement" or "Measure 30 seconds","Sort: "..order,"Details"},status
end

function I:Action(index,row)
    if InCombatLockdown() then return end
    if index==1 then self:Scan()
    elseif index==2 then
        if P.run then P:StopRun() else P:StartRun(true) end
    elseif index==3 then self.order=self.order%#orders+1
    elseif index==4 and row then
        local run=P.run or P.lastRun
        FS.Extensions:TextDialog(self.view.."  /  "..row.id,details(row.id,self.counts and self.counts[row.id],run and run.stats[row.id]),true)
    end
end
