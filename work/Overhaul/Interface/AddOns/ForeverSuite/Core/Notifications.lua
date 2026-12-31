local _,FS=...
local E,T=FS.Extensions,FS.Tools
local N={view="Notification Center",sequence=0}
FS.Notifications=N
local limit,window,variants=50,10,8

local function visible()
    local w=E.workbench
    if w and w.window and w.window:IsShown() and w:Data().view==N.view then return w end
end
local function changed()
    if N.pending or InCombatLockdown() or not visible() then return end
    N.pending=true
    C_Timer.After(.15,function()
        N.pending=nil
        local w=visible()
        if w and not InCombatLockdown() then w:Refresh() end
    end)
end

-- Keep the common case (one message, possibly repeated) allocation-free
-- after insertion. Only distinct follow-ups need extra detail records.
local function repeatNotice(group,message)
    group.count=group.count+1
    if message==group.message then
        group.repeats=group.repeats+1
        return
    end
    local more=group.more
    if not more then more={};group.more=more end
    for _,entry in ipairs(more) do
        if entry.message==message then entry.count=entry.count+1;return end
    end
    if #more<variants-1 then
        more[#more+1]={message=message,count=1}
    else
        group.overflow=(group.overflow or 0)+1
    end
end

function N:Record(category,message,now)
    local history=E.notifications
    local stamp=T:Call(time) or 0
    -- Fixed windows prevent a constant stream from becoming one endless group.
    -- Distinct creature sightings retain their own rows in chronological mode.
    for i,group in ipairs(history) do
        if now-group.updated>=window then break end
        local age=now-group.started
        if age>=0 and age<window and group.category==category
            and (category~="Rare or elite" or group.message==message) then
            repeatNotice(group,message)
            group.time,group.updated=stamp,now
            if i>1 then table.remove(history,i);table.insert(history,1,group) end
            changed()
            return
        end
    end
    self.sequence=self.sequence+1
    table.insert(history,1,{id=self.sequence,category=category,message=message,time=stamp,first=stamp,
        started=now,updated=now,count=1,repeats=1})
    if #history>limit then table.remove(history) end
    changed()
end

local function clock(stamp)
    return T:Number(stamp) and stamp>0 and T:Call(date,"%H:%M:%S",stamp) or ""
end
local function countText(n)
    return n>1 and "  x"..n or ""
end
local function messageText(group)
    local label=group.message~="" and group.message or group.category
    if not group.more then return label..countText(group.count) end
    local lines={label..countText(group.repeats)}
    for _,part in ipairs(group.more) do lines[#lines+1]=part.message..countText(part.count) end
    if group.overflow then lines[#lines+1]="Additional alerts | "..group.overflow end
    return table.concat(lines,"\n")
end
local function details(group)
    local first,last=clock(group.first),clock(group.time)
    local stamp=first~=last and first.." - "..last or last
    return (stamp~="" and stamp.."\n" or "")..messageText(group)
end
function N:Report(w)
    local rows,types,total={}, {},0
    for _,group in ipairs(E.notifications) do
        total=total+group.count
        local category=group.category
        local row=w.noticeByType and types[category]
        if not row then
            row={id=w.noticeByType and category or group.id,kind="notification",category=category,
                count=0,latest=group,groups={}}
            rows[#rows+1]=row
            types[category]=row
        end
        row.groups[#row.groups+1]=group
        row.count=row.count+group.count
    end
    for _,row in ipairs(rows) do
        local latest=row.latest
        local stamp=clock(latest.time)
        row.text=(stamp~="" and stamp.." | " or "")..row.category..countText(row.count)
            ..(latest.message~="" and " | "..latest.message or "")
            ..((latest.more or #row.groups>1) and " …" or "")
        local parts={}
        for _,group in ipairs(row.groups) do parts[#parts+1]=messageText(group) end
        row.searchText=row.text.." "..table.concat(parts," ")
        row.detailLine=#parts>1 and (#parts.." groups | Open Details for the full history.") or parts[1]
    end
    local labels={FS.L.M_WORKBENCH_ALERT_SETTINGS,FS.L.M_WORKBENCH_CLEAR_HISTORY,"Details",
        w.noticeByType and "Recent" or "By category"}
    local status=("Retained alerts %d | Groups %d/%d. Repeats within %d seconds share a count."):format(total,#E.notifications,limit,window)
    return rows,labels,status
end
function N:Action(w,action,row)
    if action==1 then
        w:Choose("Alerts")
        if row then
            for i,alert in ipairs(w.rows) do
                if alert.name==row.category then
                    w.selected=alert
                    w.page=math.ceil(i/math.min(#w.window.cells,w.window.fsContextRows or #w.window.cells))
                    w:Render()
                    break
                end
            end
        end
    elseif action==2 then
        E.notifications={}
        w.selected=nil;w.page=1
    elseif action==3 and row then
        local lines={}
        for _,group in ipairs(row.groups) do lines[#lines+1]=details(group) end
        E:TextDialog(row.category..countText(row.count),table.concat(lines,"\n\n"),true)
    elseif action==4 then
        w.noticeByType=not w.noticeByType
        w.selected=nil;w.page=1
    end
end
