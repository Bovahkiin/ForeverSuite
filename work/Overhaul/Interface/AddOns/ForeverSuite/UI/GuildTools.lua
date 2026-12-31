local _,FS=...
local G,E,T=FS.GuildTools,FS.Extensions,FS.Tools
local function tr(key,...) return FS:Tr("GUILD_"..key,...) end
local function navigate(w,page,event)
    w.guildPage,w.guildEvent=page,event
    w.guildPreview,w.guildRoster=nil,nil
    w.selected,w.page,w.noticeUntil=nil,1,nil
    if w.window then
        w.window.fsChangingView=true
        w.window.search:SetText("")
        w.window.fsChangingView=nil
    end
end
local guild=FS.modules.Guild
guild.actions[#guild.actions+1]={label="Guild Tools",run=function()
    if not InCombatLockdown() then FS.modules.Workbench:Choose("Guild Tools") end
end}
function guild:Event(event)
    if event=="GUILD_ROSTER_UPDATE" or event=="PLAYER_GUILD_UPDATE" or event=="PLAYER_ENTERING_WORLD" then
        FS.modules.Workbench.guildRoster=nil
    end
end
function G:NeedsRefresh(w)
    if InCombatLockdown() then return false end
    return w.guildKey~=self:Identity() or w.guildPage=="roster" and not w.guildRoster
        or w.noticeUntil and GetTime()>=w.noticeUntil
end

local function schedule(events)
    local rows,today={},G:Today()
    for id,event in pairs(events) do
        local totals=G:Totals(event)
        local past=today and event.day<today
        local caption=event.day.."  "..event.start.."  |  "..event.title
        rows[#rows+1]={id=id,event=event,past=past,stamp=event.day..event.start,
            text=(past and tr("PAST") or "")..caption,
            searchText=caption.." "..event.place,
            detailLine=event.place.."  "..tr("COUNTS",totals.yes,totals.present,totals.absent)}
    end
    table.sort(rows,function(a,b)
        if a.past~=b.past then return b.past end
        if a.stamp==b.stamp then return a.id<b.id end
        if a.past then return a.stamp>b.stamp end
        return a.stamp<b.stamp
    end)
    return rows
end

local function memberText(name,m)
    if not m then return name end
    return name.."  |  "..tr(m.response or "pending").."  |  "..tr(m.role or "unassigned").."  |  "..tr(m.attendance or "unchecked")
end
local function memberRows(members,roster)
    local rows={}
    for name,m in pairs(members) do
        rows[#rows+1]={id=name,text=memberText(name,m)}
    end
    for name in pairs(roster or {}) do
        if not members[name] then rows[#rows+1]={id=name,text=name} end
    end
    table.sort(rows,function(a,b) return a.id<b.id end)
    return rows
end

function G:Report(w,entered)
    if InCombatLockdown() then w.guildRoster=nil; return {},{},FS.Text.leaveCombat end
    local key,name=self:Identity()
    local events=self:Events(key)
    local event=w.guildEvent
    if entered or key~=w.guildKey or not w.guildPage or event and events[event.id]~=event then
        navigate(w,"events")
        w.guildKey=key
        event=nil
    end
    if w.noticeUntil and GetTime()>=w.noticeUntil then w.noticeUntil=nil end
    if not key then return {},{},tr(FS:IsModuleEnabled("Guild") and "NO_GUILD" or "DISABLED") end
    if not FS.Hub:Writable() then return {},{},tr("LOCKED") end
    local back=tr("BACK")
    if not event then
        local rows=schedule(events)
        return rows,{tr("NEW"),tr("OPEN"),tr("EDIT"),tr("DELETE")},tr("SCHEDULE",name,#rows,self.eventLimit)
    end
    local page=w.guildPage
    if page=="prep" then
        local rows=E:PreparationRows(nil,event.targets,event.supplies)
        local review=0
        for _,r in ipairs(rows) do if r.status=="Unknown" or r.status=="Check" then review=review+1 end end
        return rows,{tr("REFRESH"),tr("TARGETS"),tr("SUPPLY"),back},tr("CHECKS",event.title,review)
    elseif page=="roster" then
        local rows=w.rows
        if not w.guildRoster then
            w.guildRoster=self:Roster()
            rows=memberRows(event.members,w.guildRoster)
        end
        return rows,{tr("RESPONSE"),tr("ROLE"),tr("ATTENDANCE"),back},tr(next(w.guildRoster) and "ROSTER" or "WAIT",event.title)
    elseif page=="preview" then
        local rows=memberRows({},w.guildPreview)
        return rows,{tr("CONFIRM"),tr("RESCAN"),"",back},tr("PREVIEW",event.title,#rows)
    end
    local t=self:Totals(event)
    if page=="members" then
        return memberRows(event.members),{tr("MANAGE"),tr("GROUP"),tr("ATTENDANCE"),back},
            event.title.."  |  "..tr("COUNTS",t.yes,t.present,t.absent)
    end
    local rows={}
    local function info(text) rows[#rows+1]={id=#rows+1,text=text,selectable=false} end
    info(tr("WHEN",event.day,event.start))
    if event.place~="" then info(tr("WHERE",event.place)) end
    info(tr("SIGNUPS",t.yes,t.maybe,t.no))
    info(tr("ROLES",t.tank,t.healer,t.damage,t.unassigned))
    info(tr("ACTUAL",t.present,t.absent,t.unchecked))
    info(tr("GOALS",event.targets.durability,event.targets.slots,event.targets.itemLevel))
    return rows,{tr("MEMBERS"),tr("PREP"),tr("COPY"),back},name.."  |  "..event.title
end

function G:Available(w,i,row)
    if not w.guildKey or not FS.Hub:Writable() or InCombatLockdown() then return false end
    if w.guildPage=="events" then return i==1 or row and row.event end
    if w.guildPage=="roster" then return i==4 or row end
    if w.guildPage=="members" then return i~=3 or row end
    if w.guildPage=="preview" then
        return i~=1 or next(w.guildPreview)~=nil and w.window.search:GetText()==""
    end
    return true
end

local function eventForm(w,key,event)
    E:Form(tr(event and "EDIT" or "NEW"),{
        {label=tr("TITLE"),value=event and event.title,limit=64},
        {label=tr("DATE"),value=event and event.day or G:Today(),limit=10},
        {label=tr("TIME"),value=event and event.start or "20:00",limit=5},
        {label=tr("PLACE"),value=event and event.place,limit=80},
    },function(...)
        local ok,result=G:Save(key,event,...)
        if not ok then return false,result end
        navigate(w,"details",result)
        return true
    end)
end
local function prepForm(key,event,i,row)
    if i==2 then
        local target=event.targets
        E:Form(tr("TARGETS"),{
            {label=tr("DURABILITY"),value=target.durability,limit=5},
            {label=tr("SLOTS"),value=target.slots,limit=3},
            {label=tr("LEVEL"),value=target.itemLevel,limit=6},
        },function(...)
            local ok,message=G:CanSave(key,event)
            if not ok then return false,message end
            local targets,errorText=E:ValidatePreparation(...)
            if not targets then return false,errorText end
            event.targets=targets
            return true
        end)
    elseif i==3 then
        E:Form(tr("SUPPLY"),{
            {label=tr("ITEM"),value=row and row.item,limit=9},
            {label=tr("QUANTITY"),value=row and row.required or 1,limit=6},
        },function(id,n) return G:Supply(key,event,id,n) end)
    end
end
function G:Action(w,i,row)
    local key,page,event=w.guildKey,w.guildPage,w.guildEvent
    local ok,message=self:CanSave(key,event)
    if not ok then w.status=message; return end
    if not self:Available(w,i,row) then return end
    w.noticeUntil=nil
    if page=="events" then
        local selected=row and row.event
        if i~=1 and self:Events(key)[row.id]~=selected then w.status=tr("STALE"); return end
        if i==1 then eventForm(w,key)
        elseif i==2 then navigate(w,"details",selected)
        elseif i==3 then eventForm(w,key,selected)
        elseif i==4 then
            E:Form(tr("REMOVE",selected.title,selected.day,selected.start),{
                {label=tr("VERIFY"),limit=6},
            },function(answer)
                if answer~="DELETE" then return false,tr("VERIFY") end
                return self:Delete(key,selected)
            end,tr("DELETE"))
        end
    elseif page=="details" then
        if i==1 then navigate(w,"members",event)
        elseif i==2 then navigate(w,"prep",event)
        elseif i==3 then
            E:TextDialog(tr("ANNOUNCEMENT"),self:Announcement(event),true,nil,nil,function() w:ShowWindow() end)
        elseif i==4 then navigate(w,"events") end
    elseif page=="prep" then
        if i==4 then navigate(w,"details",event) else prepForm(key,event,i,row) end
    elseif page=="members" or page=="roster" then
        if i==4 then navigate(w,page=="members" and "details" or "members",event)
        elseif page=="members" and i==1 then
            navigate(w,"roster",event)
            T:Call(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster)
        elseif page=="members" and i==2 then
            navigate(w,"preview",event)
            w.guildPreview=self:Group()
        else
            local saved,reason=self:Cycle(key,event,row.id,({"response","role","attendance"})[i],w.guildRoster)
            if not saved then
                w.guildRoster=nil
                w.status=reason
            elseif page=="roster" then
                local member=event.members[row.id]
                if member or w.guildRoster and w.guildRoster[row.id] then row.text=memberText(row.id,member)
                else w.guildRoster=nil end
            end
        end
    elseif page=="preview" then
        if i==4 then navigate(w,"members",event)
        elseif i==2 then w.guildPreview=self:Group()
        elseif i==1 then
            local saved,reason=self:MarkGroup(key,event,w.guildPreview)
            if saved then navigate(w,"members",event) end
            w.status=reason
        end
    end
end
