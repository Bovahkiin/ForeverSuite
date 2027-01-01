local _,FS=...
local Q,T=FS.modules.Quests,FS.Tools
FS.defaults.quests.smartRoute=false
Q.options[#Q.options+1]={key="smartRoute",label=FS:Tr("Q_ORDER"),help=FS:Tr("Q_ROUTE_HELP")}

-- Match readable unfinished objectives even when the counters differ.
local function objectives(row)
    if row.complete then return end
    local keys
    for _,detail in ipairs(row.details or {}) do
        if not detail.done and not (detail.need and detail.need>0 and detail.have and detail.have>=detail.need) then
            local name=detail.text:lower():gsub("%d+%s*/%s*%d+",""):gsub("%s+"," "):match("^%s*(.-)%s*$")
            if #name>=3 then
                keys=keys or {}
                keys[(detail.kind or "").."|"..name]=true
            end
        end
    end
    return keys
end
local function shared(a,b)
    if a and b then for key in pairs(a) do if b[key] then return true end end end
    return false
end

local function unchanged(plan,rows)
    if not plan or #plan.log~=#rows then return false end
    for i,row in ipairs(rows) do
        local old=plan.log[i]
        if old.id~=row.id or old.complete~=row.complete or #old.details~=#row.details then return false end
        for j,detail in ipairs(row.details) do
            local last=old.details[j]
            if last.text~=detail.text or last.done~=detail.done or last.kind~=detail.kind
                or last.have~=detail.have or last.need~=detail.need then return false end
        end
    end
    return true
end

-- Locations are capped by QuestLocations. Pick the next closest stop from
-- the previous one, giving a nearby shared objective a limited preference.
local function order(plan,points,x,y)
    local previous
    local rank=0
    while true do
        local best,score,reason
        for _,p in ipairs(points) do
            if not plan.rank[p.id] then
                local distance=math.sqrt((p.x-x)^2+(p.y-y)^2)
                local together=previous and distance<=120 and shared(previous.keys,p.keys)
                local cost=distance-(together and 60 or 0)
                local priority=p.id==plan.focus
                local chosen=best and best.id==plan.focus
                if not best or priority and not chosen or priority==chosen and (cost<score or cost==score and p.index<best.index) then
                    best,score=p,cost
                    reason=together and "Q_SHARED" or previous and distance<=80 and "Q_AREA" or "Q_NEXT"
                end
            end
        end
        if not best then break end
        rank=rank+1
        plan.rank[best.id]=rank
        plan.reason[best.id]=reason
        plan.targets[best.id]=best.location
        previous=best; x=best.x; y=best.y
    end
end

function Q:RouteFor(rows,lookup)
    local plan=self.routePlan
    if InCombatLockdown() then return plan end
    local map,px,py=FS.modules.Map:Position()
    if lookup then lookup.map=map or false end
    if not T:Number(map) or not T:Number(px) or not T:Number(py) or #rows==0 then
        self.routePlan=nil
        return
    end
    if plan and plan.map==map and plan.focus==self.focusID
        and ((px-plan.x)*plan.width)^2+((py-plan.y)*plan.height)^2<25^2
        and unchanged(plan,rows) then return plan end
    local width,height=self:MapSize(map)
    if not width then self.routePlan=nil; return end
    plan={map=map,x=px,y=py,width=width,height=height,focus=self.focusID,rank={},reason={},targets={},log={}}
    local eligible,points={},{}
    for i,row in ipairs(rows) do
        plan.log[i]=row
        if row.id then eligible[row.id]={index=row.index,keys=objectives(row)} end
    end
    for _,loc in ipairs(self:CachedPinLocations("minimap",map,lookup)) do
        local id=loc.row.id
        local entry=eligible[id]
        if entry then
            points[#points+1]={id=id,index=entry.index,keys=entry.keys,x=loc.x*width,y=loc.y*height,location=loc}
        end
    end
    order(plan,points,px*width,py*height)
    self.routePlan=plan
    return plan
end

function Q:RouteReason(row)
    if row.id and row.id==self.focusID then return FS:Tr("Q_FOCUSED") end
    local reason=self.routePlan and self.routePlan.reason[row.id]
    return FS:Tr(reason or (row.distance and "Q_DISTANCE" or "Q_LOG_ORDER"))
end

function Q:ToggleRoute()
    if not FS.modules.Profiles:Allowed() then return end
    local data=self:Data()
    data.smartRoute=not data.smartRoute
    self.trackerPage=1; self.page=1
    self:SettingsChanged()
    FS.modules.Profiles:PersistCurrent()
end
Q.actions[2]={label=FS:Tr("Q_ROUTE"),run=function(self) self:ToggleRoute() end}
Q.actions[3]={label=FS:Tr("Q_UNFOCUS"),run=function(self)
    if InCombatLockdown() then return end
    self.focusID=nil; self.trackerPage=1; self:UpdateTracker()
end}
function Q:UpdateActionLabels()
    local buttons=self.window.actionButtons
    buttons[2]:SetText(FS:Tr(self:Data().smartRoute and "Q_DISABLE" or "Q_ENABLE"))
    buttons[3]:SetShown(self.focusID~=nil)
end

-- Keep the source log in its original order for map pins and quest selection.
function Q:DisplayRows()
    if not self:Data().smartRoute then return self.rows end
    local ordered=self:TrackerRows()
    for _,row in ipairs(ordered) do row.detailLine=self:RouteReason(row) end
    if self:Data().hideComplete then
        for _,row in ipairs(self.rows) do
            if row.complete then row.detailLine=nil; ordered[#ordered+1]=row end
        end
    end
    return ordered
end
