local _,FS=...
local D={view="Dungeon Progress Tracker"}
FS.DungeonProgress=D
local T,E,G,F=FS.Tools,FS.Extensions,FS.modules.GearAdvisor,FS.Farming
local function number(n)
    return T:Number(n) and n>=0 and n%1==0 and n or 0
end
local function tracking()
    return FS:IsModuleEnabled("LootFeed") and FS.modules.LootFeed:Data().dungeonRuns
end
local function visible()
    local w=FS.modules.Workbench
    if w and w.window and w.window:IsShown() and w:Data().view==D.view then return w end
end
function D:Changed()
    if self.pending or InCombatLockdown() or not visible() then return end
    self.pending=true
    C_Timer.After(0,function()
        D.pending=nil
        local w=visible()
        if w and not InCombatLockdown() then w:Refresh() end
    end)
end

-- Share Smart Farming's bounded per-character history and entry token.
-- A visit may have no drops. A reload must preserve its defeated bosses.
function D:Zone(history,name,kind,entered)
    if kind~="party" or FS.databaseReadOnly then return end
    local d=history.dungeon
    if type(d)~="table" then
        d={runs=history.kind=="raid" and 0 or number(history.visits),bosses={}}
        history.dungeon=d
    end
    d.name=name
    if entered or number(d.runs)==0 then d.runs=number(d.runs)+1 end
    if type(d.bosses)~="table" then d.bosses={} end
    self:Changed()
end
local function active(name)
    if not tracking() or FS.databaseReadOnly or not FS.Hub:Writable() or not F.live or F.live.kind~="party"
        or F.owner~=G:PersonalRecord(false) then return end
    local d=F.live.dungeon
    if type(d)=="table" and d.name==name and number(d.runs)>0 then return d end
end
function D:Killed(context)
    if not context or context.kind~="Dungeon" then return end
    local d=active(context.instance)
    if not d or type(d.bosses)~="table" then return end
    local key=context.boss:lower()
    local boss=d.bosses[key]
    if type(boss)~="table" then
        local count=0
        for _,previous in pairs(d.bosses) do
            if type(previous)=="table" and previous.run==d.runs and context.id and previous.id==context.id then return end
            count=count+1
        end
        if count>=100 then return end
        boss={name=context.boss}
        d.bosses[key]=boss
    end
    if boss.run==d.runs then return end
    boss.run=d.runs
    boss.id=context.id
    boss.kills=number(boss.kills)+1
    self:Changed()
end
function D:Completed(name)
    local d=active(name)
    if not d or d.completedRun==d.runs then return end
    d.completedRun=d.runs
    d.completions=number(d.completions)+1
    self:Changed()
end

local function historyFor(record,key)
    local history=record and type(record.farm)=="table" and record.farm[key]
    if type(history)~="table" then return end
    if type(history.dungeon)=="table" then return history.dungeon end
    if not history.kind then return {runs=number(history.visits)} end
end
local function bossCounts(d)
    local last,total=0,0
    if d and type(d.bosses)=="table" then
        for _,boss in pairs(d.bosses) do
            if type(boss)=="table" then
                total=total+number(boss.kills)
                if boss.run==d.runs then last=last+1 end
            end
        end
    end
    return last,total
end
local function summary(instance,d)
    local last,total=bossCounts(d)
    local runs=d and number(d.runs) or 0
    local current=d and F.live and F.live.kind=="party" and F.live.dungeon==d and FS.modules.LootFeed.run
    local period=current and "current run" or "last run"
    local title=instance.name.." | Runs "..runs.." | Wanted drops "..instance.missing
    if runs>0 then title=title.." | Bosses in "..period.." "..last end
    local details="Total kills "..total.." | Reported completions "..(d and number(d.completions) or 0)
    return title,details,period
end
local function detail(instance,d,period,catalog,w)
    local seen,rows={},{}
    local function add(name)
        if T:Text(name)=="" then return end
        local key=name:lower()
        if seen[key] then return end
        seen[key]=true
        local b=d and type(d.bosses)=="table" and d.bosses[key]
        if type(b)~="table" then b=nil end
        local label=b and b.run==d.runs and "Defeated" or "No kill recorded"
        local kills=b and number(b.kills) or 0
        rows[#rows+1]={id="boss:"..key,boss=name,text=name.." | "..label.." | Total kills "..kills,
            detailLine=instance.name.." | "..period..". Only observed kills are counted."}
    end
    for _,boss in ipairs(E:JournalEncounters(instance)) do add(boss.name) end
    if catalog then
        for _,source in ipairs(catalog.sources) do
            if source[1]=="Boss" and source[2]:lower()==instance.id then add(source[3]) end
        end
    end
    if d and type(d.bosses)=="table" then
        for _,boss in pairs(d.bosses) do if type(boss)=="table" then add(boss.name) end end
    end
    for key,goal in pairs(E:Data().wishlist) do
        if not goal.acquired and goal.instance:lower()==instance.id then
            local name,link=T:Call(C_Item and C_Item.GetItemInfo,goal.item)
            if T:Text(name)=="" then w.progressWaiting[goal.item]=true end
            local label=T:Text(name)~="" and name or "Item"
            local source=goal.boss~="" and goal.boss or "Any boss"
            rows[#rows+1]={id="goal:"..key,goal=key,boss=goal.boss,link=link,
                text="Wanted | "..label.." #"..goal.item.." | "..source,
                detailLine="Open this goal in Gear Wishlist to mark it acquired."}
        end
    end
    table.sort(rows,function(a,b)
        if (a.goal~=nil)~=(b.goal~=nil) then return a.goal~=nil end
        return a.text<b.text
    end)
    return rows
end

function D:Report(w)
    if InCombatLockdown() then return {},{},FS.Text.leaveCombat end
    w.progressWaiting={}
    local record=G:PersonalRecord(false)
    local instances,raids={},{}
    local function add(name,journalID)
        if T:Text(name)=="" then return end
        local key=name:lower()
        if not instances[key] then
            instances[key]={id=key,name=name,kind="Dungeon",journalID=journalID,missing=0}
        end
    end
    for _,entry in ipairs(E:JournalInstances()) do
        if entry.kind=="Dungeon" then add(entry.name,entry.journalID)
        else raids[entry.name:lower()]=true end
    end
    if record and type(record.farm)=="table" then
        for _,history in pairs(record.farm) do
            if type(history)=="table" and type(history.dungeon)=="table" then add(history.dungeon.name) end
        end
    end
    local catalog=G:LoadGearCatalog()
    if catalog then
        for _,source in ipairs(catalog.sources) do
            if source[1]=="Boss" and not raids[source[2]:lower()] then add(source[2]) end
        end
    end
    for _,goal in pairs(E:Data().wishlist) do
        local entry=instances[goal.instance:lower()]
        if entry and not goal.acquired then entry.missing=entry.missing+1 end
    end
    local selected=instances[w.progressKey]
    local note=tracking() and "Runs count entries, including unfinished visits. Kills use this character. Goals use this profile."
        or "Tracking paused. Enable Loot Feed and Dungeon summaries to record new runs."
    if selected then
        w.progressName=selected.name
        local d=historyFor(record,selected.id)
        local title,details,period=summary(selected,d)
        local rows=detail(selected,d,period,catalog,w)
        return rows,{"Open","Add drop","Refresh","Back"},title.." | "..details
    end
    w.progressKey=nil
    local rows={}
    for key,instance in pairs(instances) do
        local d=historyFor(record,key)
        instance.text,instance.detailLine=summary(instance,d)
        instance.active=d and F.live and F.live.kind=="party" and F.live.dungeon==d and 1 or 0
        instance.runs=d and number(d.runs) or 0
        rows[#rows+1]=instance
    end
    table.sort(rows,function(a,b)
        if a.active~=b.active then return a.active>b.active end
        if a.missing~=b.missing then return a.missing>b.missing end
        if a.runs~=b.runs then return a.runs>b.runs end
        return a.id<b.id
    end)
    return rows,{"View progress","Add drop","Refresh","Wishlist"},note
end
function D:Action(w,action,r)
    local key=w.progressKey
    if action==1 and r then
        if not key then w.progressKey=r.id
        elseif r.goal then w:FocusWishlistGoal(r.goal);return
        else E:TextDialog(r.text,r.detailLine,true);return end
    elseif action==2 then
        if key then
            w:WishlistForm(w.progressName,r and r.boss)
        elseif r then w:WishlistForm(r.name) end
        return
    elseif action==4 then
        if not key then w:Choose("Gear Wishlist");return end
        w.progressKey=nil
    else return end
    w.selected=nil;w.page=1
    if w.window then w.window.search:SetText("") end
end
