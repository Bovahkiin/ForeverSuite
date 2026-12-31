local _,FS=...
local S,H,T=FS.Statistics,FS.HUD,FS.Tools
local periods={[1]=7,[7]=30,[30]=90,[90]=1}
S.period=7
S.metric="online"
local function tr(key,...) return FS:Tr("STATS_"..key,...) end
local function label(metric) return tr(metric:upper()) end
local function dayText(day)
    return T:Text(T:Call(date,"!%Y-%m-%d",day*86400))
end
local function display(metric,n)
    n=n or 0
    if metric=="online" then
        if n<60 then return n.."s" end
        return ("%dh %02dm"):format(math.floor(n/3600),math.floor(n/60)%60)
    elseif metric=="money" then
        return ("%dg %ds %dc"):format(math.floor(n/10000),math.floor(n/100)%100,n%100)
    end
    return ("%.0f"):format(n)
end
local function details(totals)
    local lines={}
    for i,metric in ipairs(S.metrics) do
        lines[i]=label(metric).."   "..display(metric,totals[metric])
    end
    return table.concat(lines,"\n")
end

function S:NeedsRefresh()
    if InCombatLockdown() then return false end
    local elapsed=GetTime()-(self.refreshed or 0)
    return elapsed>=60 or self.dirty and elapsed>=5
end

function S:Dates(today)
    if self.first and self.last and self.first>today-self.days and self.last<=today then
        return self.first,self.last
    end
    self.first=nil; self.last=nil
    return today-self.period+1,today
end

function S:SetDates(from,to)
    local today=self:Today()
    if not today then return false,tr("CLOCK") end
    local iso="^%d%d%d%d%-%d%d%-%d%d$"
    if not T:Text(from):match(iso) or not T:Text(to):match(iso) then return false,tr("INVALID") end
    local first,last
    -- Match only calendar days actually covered by the retention window.
    for day=today-self.days+1,today do
        local text=dayText(day)
        if text==from then first=day end
        if text==to then last=day end
    end
    if not first or not last or first>last then return false,tr("INVALID") end
    self.first=first; self.last=last
    return true
end

local function resetPage(w)
    w.selected=nil; w.page=1; w.noticeUntil=nil
    if w.window then
        w.window.fsChangingView=true
        w.window.search:SetText("")
        w.window.fsChangingView=nil
    end
end

function S:Action(w,index)
    if index==1 then
        if self.first then self.first=nil; self.last=nil
        else self.period=periods[self.period] end
    elseif index==2 then
        local today=self:Today()
        if not today then return end
        local start,finish=self:Dates(today)
        FS.Extensions:Form(tr("RANGE",dayText(today-self.days+1),dayText(today)),{
            {label=tr("START"),value=dayText(start),limit=10},
            {label=tr("END"),value=dayText(finish),limit=10},
        },function(a,b)
            local ok,message=self:SetDates(a,b)
            if ok then resetPage(w) end
            return ok,message
        end)
        return
    elseif index==3 then
        if self.character then self.character=nil
        else self.character=FS.Extensions:CharacterKey(); self.byDay=true end
    elseif index==4 then
        self.byDay=not self.byDay
        self.character=nil
    end
    resetPage(w)
end

function S:Select(w,row)
    if InCombatLockdown() or not row.stats then return end
    if row.character then
        self.character=row.character; self.byDay=true
        resetPage(w); w:Refresh()
    elseif row.day then
        FS.Extensions:TextDialog(row.text,row.detailLine,true,nil,nil,function() w:ShowWindow() end)
    end
end

function S:Report(w)
    local today=self:Today()
    if self.character and not FS.Hub:Characters()[self.character] then self.character=nil end
    local first,last
    if today then first,last=self:Dates(today) end
    local period=self.period==1 and tr("TODAY") or tr("DAYS",self.period)
    if self.first then period=tr("RESET",period) end
    local labels={period,tr("CUSTOM"),tr(self.character and "ACCOUNT" or "CURRENT"),tr(self.byDay and "CHARACTERS" or "DAILY")}
    -- Reuse the same groups while typing a search or changing the comparison
    -- metric. Keep the aggregate private to this UI session.
    local cache=self.cache
    if not cache or self.dirty or cache.first~=first or cache.last~=last
        or cache.character~=self.character or cache.byDay~=self.byDay
        or cache.records~=FS.Hub:Characters() or GetTime()-self.refreshed>=60 then
        self:Checkpoint()
        self.refreshed=GetTime(); self.dirty=nil
        cache={first=first,last=last,character=self.character,byDay=self.byDay,records=FS.Hub:Characters(),
            groups=self:Aggregate(first,last,self.character,self.byDay)}
        self.cache=cache
    end
    local query=w.window and w.window.search:GetText():lower() or ""
    self.totals={}
    local rows,peak={},0
    for key,sums in pairs(cache.groups) do
        local name=self.byDay and dayText(key) or key
        if query=="" or name:lower():find(query,1,true) then
            local value=sums[self.metric] or 0
            local row={id=key,stats=true,value=value,detailLine=details(sums),searchText=name,
                text=name.."  |  "..label(self.metric).."  "..display(self.metric,value)}
            if self.byDay then row.day=key else row.character=key end
            peak=math.max(peak,value)
            for metric,n in pairs(sums) do self.totals[metric]=(self.totals[metric] or 0)+n end
            rows[#rows+1]=row
        end
    end
    table.sort(rows,function(a,b)
        if a.day then return a.day>b.day end
        if a.value~=b.value then return a.value>b.value end
        return a.id<b.id
    end)
    for _,row in ipairs(rows) do row.fraction=peak>0 and row.value/peak or 0 end
    local status=tr("CLOCK")
    if today then
        status=(self.character or tr("ACCOUNT")).."  |  "..dayText(first)
        if last~=first then status=status.." – "..dayText(last) end
        status=status.." UTC"
        if not FS.Hub:Writable() then status=status.."  |  "..tr("LOCKED") end
    end
    return rows,labels,status
end

local metricIcons={online="Clock",xp="Chart",quests="Scroll",items="Bag",money="Coin",bosses="Sword"}
local function createPanel(w)
    local f=w.window
    local p=CreateFrame("Frame",nil,f)
    p:SetWidth(628); p.buttons={}
    for i,key in ipairs(S.metrics) do
        local metric=key
        local b=H:Button(p,"",0,0,204,function()
            if InCombatLockdown() then return end
            S.metric=metric
            w.selected=nil; w.page=1; w:Refresh()
        end)
        H:SetHelp(b,tr(metric:upper().."_HELP"))
        b.icon=FS.Eclipse:Icon(b,metricIcons[metric] or "Activity",21)
        b.icon:SetPoint("TOPLEFT",12,-12)
        b.fsLabel.fsFace=FS.font; FS:ApplyFont(b.fsLabel,12)
        b.fsLabel:SetTextColor(.72,.72,.84)
        b.fsLabel:ClearAllPoints(); b.fsLabel:SetPoint("TOPLEFT",43,-9)
        b.fsLabel:SetJustifyH("LEFT")
        b:SetText(label(metric))
        b.value=H:Label(b,"",43,-27,149)
        b.value.fsFace=FS.boldFont; FS:ApplyFont(b.value,15)
        p.buttons[i]=b
    end
    function p:LayoutMetrics(width)
        width=width or 628
        self:SetWidth(width)
        local columns=width>=560 and 3 or 2
        local cell=(width+8)/columns-8
        local copyWidth=math.max(40,cell-55)
        local height=58
        for _,button in ipairs(self.buttons) do
            button:SetWidth(cell)
            local top=12+H:TextHeight(button.fsLabel,copyWidth,2)
            button.value:ClearAllPoints(); button.value:SetPoint("TOPLEFT",43,-top)
            height=math.max(height,top+H:TextHeight(button.value,copyWidth,2)+10)
        end
        for i,button in ipairs(self.buttons) do
            button:SetHeight(height); button:ClearAllPoints()
            button:SetPoint("TOPLEFT",(i-1)%columns*(cell+8),-math.floor((i-1)/columns)*(height+6))
        end
        self:SetHeight(math.ceil(#self.buttons/columns)*(height+6)-6)
        return self:GetHeight()
    end
    f.statistics=p
    return p
end

-- Reuse the Workbench's paging, search and row tooltips. Bar lengths are
-- relative to the largest value in the entire filtered interval.
function S:Paint(w)
    local f=w.window
    local active=w:Data().view=="Statistics Dashboard"
    local panel=f.statistics
    if not active and not panel then return end
    if not panel then panel=createPanel(w) end
    panel:SetShown(active)
    local r,g,b=FS.Themes:Accent()
    if active then
        for i,metric in ipairs(self.metrics) do
            local button=panel.buttons[i]
            button.value:SetText(next(self.totals or {}) and display(metric,self.totals[metric]) or "—")
            FS.Eclipse:Selected(button,metric==self.metric)
        end
    end
    for _,cell in ipairs(f.cells) do
        local fraction=active and cell.row and cell.row.fraction
        if fraction and fraction>0 then
            if not cell.statsBar then
                cell.statsBar=cell:CreateTexture(nil,"OVERLAY")
                cell.statsBar:SetPoint("BOTTOMLEFT",4,2); cell.statsBar:SetHeight(3)
            end
            cell.statsBar:SetColorTexture(r,g,b,.85)
            cell.statsBar:SetWidth(math.max(2,(cell:GetWidth()-8)*fraction))
            cell.statsBar:Show()
        elseif cell.statsBar then cell.statsBar:Hide() end
    end
end
