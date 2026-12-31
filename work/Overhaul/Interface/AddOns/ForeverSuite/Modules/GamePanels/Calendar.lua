local _,FS=...
local P,B,T,H=FS.GamePanels,FS.modules.Bags,FS.Tools,FS.HUD
local pages={
    {key="month",title="All events",icon="Grid"},
    {key="invites",title="Invitations",icon="Mail"},
    {key="resets",title="Raids and holidays",icon="Reputation"},
}
local months={"January","February","March","April","May","June","July","August","September","October","November","December"}
local days={"Sun","Mon","Tue","Wed","Thu","Fri","Sat"}
local kinds={HOLIDAY="Holiday",RAID_LOCKOUT="Raid lockout",RAID_RESET="Raid reset",PLAYER="Player event",
    GUILD_EVENT="Guild event",GUILD_ANNOUNCEMENT="Guild announcement",COMMUNITY_EVENT="Community event"}
local statuses={"Invited","Accepted","Declined","Confirmed","Out","Standby","Signed up","Not signed up","Tentative"}
local actions={{"Accept","ContextMenuInviteAvailable",1},{"Tentative","ContextMenuInviteTentative",8},{"Decline","ContextMenuInviteDecline",2}}
local signup={"Sign up","ContextMenuEventSignUp"}
local function record(x) return H:Safe(x) and type(x)=="table" end
local function month(offset)
    local data=T:Call(_G.C_Calendar.GetMonthInfo,offset)
    if record(data) and T:Number(data.year) and T:Number(data.month) and months[data.month]
        and T:Number(data.firstWeekday) and days[data.firstWeekday]
        and T:Number(data.numDays) and data.numDays>=28 and data.numDays<=31 then return data end
end
local function today()
    local api=_G.C_DateAndTime
    local now=T:Call(api and api.GetCurrentCalendarTime)
    if record(now) and T:Number(now.monthDay) and T:Number(now.month) and T:Number(now.year) then return now end
end
local function clock(time)
    if record(time) and T:Number(time.hour) and T:Number(time.minute) then
        return string.format("%02d:%02d",time.hour,time.minute)
    end
    return ""
end
local function event(offset,day,index)
    local data=T:Call(_G.C_Calendar.GetDayEvent,offset,day,index)
    if not record(data) or T:Text(data.title)=="" then return end
    local kind=T:Text(data.calendarType)
    local id=data.eventID
    local safeID=T:Number(id) and id>0 or T:Text(id)~="" and id~="0"
    local status=T:Number(data.inviteStatus) and data.inviteStatus
    local person=kind=="PLAYER" or kind=="GUILD_EVENT" or kind=="COMMUNITY_EVENT"
    local invitation=person and H:Safe(data.modStatus) and data.modStatus~="CREATOR" and status~=false
    local types=_G.Enum and _G.Enum.CalendarInviteType
    local enroll=kind~="PLAYER" and T:Number(data.inviteType) and data.inviteType==(types and types.Signup or 1)
    return {day=day,index=index,id=safeID and id or nil,kind=kind,title=data.title,invitation=invitation,
        start=clock(data.startTime),ending=clock(data.endTime),owner=T:Text(data.invitedBy),
        status=status and statuses[status+1],code=status,enroll=enroll,
        answer=invitation and safeID and H:Safe(data.isLocked) and not data.isLocked and H:Safe(data.inviteType)}
end
local function same(a,b)
    return a and b and a.id==b.id and a.index==b.index and a.day==b.day and a.kind==b.kind and
        a.title==b.title and a.owner==b.owner and a.start==b.start and a.code==b.code and a.enroll==b.enroll and a.answer==b.answer
end
local function response(c,row,index)
    if not row or not row.answer or not c.month or not index then return end
    local now=today()
    if now and (c.month.year*10000+c.month.month*100+row.day < now.year*10000+now.month*100+now.monthDay) then return end
    if row.enroll then
        if index==1 and row.code==7 then return signup end
        return
    end
    -- Confirmed, out and standby are organizer-controlled states.
    local status=row.code
    if status~=0 and status~=1 and status~=2 and status~=6 and status~=7 and status~=8 then return end
    if actions[index][3]~=status then return actions[index] end
end
local function describe(c,row)
    local api=_G.C_Calendar
    local lines={kinds[row.kind] or row.kind}
    if row.start~="" then lines[#lines+1]=row.start..(row.ending~="" and row.ending~=row.start and " – "..row.ending or "").." server time" end
    if row.owner~="" then lines[#lines+1]="From "..row.owner end
    if row.status and row.invitation then lines[#lines+1]="Your response  ·  "..row.status end
    if row.kind=="HOLIDAY" then
        local details=T:Call(api.GetHolidayInfo,c.offset,c.day,row.index)
        if record(details) and T:Text(details.description)~="" then lines[#lines+1]="\n"..details.description end
    end
    return table.concat(lines,"\n")
end
local function detail(c)
    local row=c.selected
    c.header:SetText(row and row.title or "No events selected")
    c.description:SetText(row and describe(c,row) or "Choose a highlighted day to review its events.")
    c.description:SetHeight(0)
    local h=c.description:GetStringHeight()+8
    c.description:SetHeight(h); c.child:SetHeight(h)
    T:SyncTextScroll(c.scroll,0,c.child)
    local api=_G.C_Calendar
    for i,b in ipairs(c.actions) do
        local choice=response(c,row,i)
        if choice then b:SetText(choice[1]) end
        b:SetShown(choice and api.ContextMenuSelectEvent~=nil and api.ContextMenuGetEventIndex~=nil
            and api[choice[2]]~=nil and not c.confirm or false)
    end
    local choice=response(c,row,c.confirm)
    if not choice then c.confirm=nil end
    c.confirmButton:SetShown(c.confirm~=nil); c.cancel:SetShown(c.confirm~=nil)
    c.note:SetText(choice and (choice==signup and "Sign up for this event?" or choice[1].." this invitation?") or c.feedback or "")
end
local function draw(c)
    local entries=c.events[c.day] or {}
    local p=FS.Themes:Palette()
    c.dayTitle:SetText(c.month and (months[c.month.month].." "..c.day.."   ·   "..#entries..(#entries==1 and " event" or " events")) or "Calendar unavailable")
    for _,b in ipairs(c.cells) do
        if b.day then B:StorageHighlight(b,b.day==c.day,false) end
    end
    c.first=math.min(c.first,math.max(1,1+math.floor((#entries-1)/4)*4))
    c.before:SetEnabled(c.first>1); c.after:SetEnabled(c.first+4<=#entries)
    local selected
    for i,b in ipairs(c.rows) do
        local row=entries[c.first+i-1]
        b.data=row; b:SetShown(row~=nil)
        if row then
            if same(c.selected,row) then selected=row end
            b:SetText((row.start~="" and row.start.."    " or "")..row.title)
        end
    end
    if not selected then c.confirm=nil; c.feedback=nil; selected=entries[c.first] end
    c.selected=selected
    for _,b in ipairs(c.rows) do if b.data then B:StorageHighlight(b,b.data==selected,false) end end
    c.header:SetTextColor(unpack(p.accent)); c.note:SetTextColor(unpack(p.secondary))
    detail(c)
end
local function respond(c)
    local n,row=c.confirm,c.selected
    if not n or not row or not c.view:IsShown() or InCombatLockdown() then return end
    c.confirm=nil
    local api=_G.C_Calendar
    local function fail()
        c.feedback="The invitation changed or is no longer available."
        detail(c)
    end
    local info=month(c.offset)
    if not info or info.month~=c.month.month or info.year~=c.month.year or T:Call(api.IsActionPending) then fail(); return end
    local actual=event(c.offset,c.day,row.index)
    local action=response(c,actual,n)
    if not action or not same(row,actual) then fail(); return end
    if not pcall(api.ContextMenuSelectEvent,c.offset,c.day,row.index) then fail(); return end
    local context=T:Call(api.ContextMenuGetEventIndex)
    if not record(context) or not T:Number(context.offsetMonths) or context.offsetMonths~=c.offset
        or not T:Number(context.monthDay) or context.monthDay~=c.day
        or not T:Number(context.eventIndex) or context.eventIndex~=row.index then fail(); return end
    if not same(row,event(c.offset,c.day,row.index)) then fail(); return end
    local ok,result=pcall(api[action[2]])
    c.feedback=ok and H:Safe(result) and result~=false and "Waiting for a calendar update." or "That response is unavailable."
    detail(c)
end
local function build(v,f)
    local c={view=v,cells={},rows={},actions={},first=1}
    v.calendar=c
    local function move(delta)
        local new=c.offset+delta
        if not month(new) then return end
        c.offset=new; c.day=1; c.first=1; c.selected=nil; c.confirm=nil; v:Render()
    end
    c.prev=P:Button(f,"<",12,12,48,function() move(-1) end)
    c.next=P:Button(f,">",378,12,48,function() move(1) end)
    c.today=P:Button(f,"Today",433,12,93,function() v.def.onOpen(v); v:Render() end)
    c.title=P:Label(f,"",65,17,307,18,21,true); c.title:SetJustifyH("CENTER")
    for i,name in ipairs(days) do
        local t=P:Label(f,name,12+(i-1)*74,55,70,12,15,true); t:SetJustifyH("CENTER")
    end
    for i=1,42 do
        local b=CreateFrame("Button",nil,f,"BackdropTemplate"); c.cells[i]=b
        B:StorageSkin(b,"button"); b:SetSize(70,59)
        b:SetPoint("TOPLEFT",12+(i-1)%7*74,-77-math.floor((i-1)/7)*64)
        b.date=P:Label(b,"",7,5,30,15,17,true)
        b.count=P:Label(b,"",34,6,30,12,14,true); b.count:SetJustifyH("RIGHT")
        b.nameText=P:Label(b,"",6,32,58,11,13)
        b.rail=b:CreateTexture(nil,"OVERLAY"); b.rail:SetPoint("TOPLEFT",1,-1); b.rail:SetSize(68,2)
        b:SetScript("OnClick",function(btn)
            if btn.day then c.day=btn.day; c.first=1; c.selected=nil; c.confirm=nil; draw(c) end
        end)
        b:SetScript("OnEnter",function(btn)
            local entries=c.events[btn.day]
            if not entries or #entries==0 then return end
            GameTooltip:SetOwner(btn,"ANCHOR_RIGHT")
            for _,e in ipairs(entries) do GameTooltip:AddLine(e.start.."  "..e.title,1,.9,.72,true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    c.dayTitle=P:Label(f,"",544,17,232,15,17,true)
    c.before=P:Button(f,"<",778,12,40,function() c.first=math.max(c.first-4,1); draw(c) end)
    c.after=P:Button(f,">",824,12,40,function() c.first=c.first+4; draw(c) end)
    for i=1,4 do
        local b=P:Button(f,"",544,52+(i-1)*36,320,function(btn)
            c.selected=btn.data; c.feedback=nil; c.confirm=nil; draw(c)
        end)
        b.fsLabel:SetWordWrap(false); b.fsLabel:SetJustifyH("LEFT")
        c.rows[i]=b
    end
    c.header=P:Label(f,"",544,200,320,15,17,true); c.header:SetWordWrap(true); c.header:SetHeight(41)
    local body=CreateFrame("Frame",nil,f); body:SetSize(320,135); body:SetPoint("TOPLEFT",544,-249)
    c.scroll=T:ScrollFrame(body); c.scroll:SetSize(292,119); c.scroll:SetPoint("TOPLEFT",8,-8)
    c.child=CreateFrame("Frame",nil,c.scroll); c.child:SetSize(292,1); c.scroll:SetScrollChild(c.child)
    c.description=P:Label(c.child,"",0,0,292,13,16); c.description:SetWordWrap(true)
    c.note=P:Label(f,"",544,388,320,12,14); c.note:SetWordWrap(true); c.note:SetHeight(32)
    for i,action in ipairs(actions) do
        c.actions[i]=P:Button(f,action[1],544+(i-1)*108,425,104,function()
            if c.selected and not InCombatLockdown() then c.confirm=i; detail(c) end
        end)
    end
    c.confirmButton=P:Button(f,"Confirm",544,425,156,function() respond(c) end)
    c.cancel=P:Button(f,"Cancel",708,425,156,function() c.confirm=nil; detail(c) end)
    return c
end
local function render(v,f,page)
    local c=v.calendar or build(v,f)
    local now=today()
    local data=month(c.offset)
    local p=FS.Themes:Palette()
    c.month=data; c.events={}
    c.title:SetText(data and months[data.month].." "..data.year or "Waiting for calendar")
    c.title:SetTextColor(unpack(p.accent))
    c.prev:SetEnabled(c.offset>-12 and month(c.offset-1)~=nil)
    c.next:SetEnabled(c.offset<12 and month(c.offset+1)~=nil)
    local pending=T:Call(_G.C_Calendar.GetNumPendingInvites)
    v.badge:SetText(T:Number(pending) and pending>0 and pending.." pending" or "")
    local first
    for i,b in ipairs(c.cells) do
        local d=data and i-data.firstWeekday+1
        b.day=d and d>=1 and d<=data.numDays and d or nil
        b:SetShown(b.day~=nil)
        if b.day then
            local entries={}
            local n=T:Call(_G.C_Calendar.GetNumDayEvents,c.offset,d)
            for k=1,T:Number(n) and n or 0 do
                local row=event(c.offset,d,k)
                if row and (page.key=="month" or page.key=="invites" and row.invitation or
                    page.key=="resets" and (row.kind=="HOLIDAY" or row.kind=="RAID_LOCKOUT" or row.kind=="RAID_RESET")) then
                    entries[#entries+1]=row
                end
            end
            c.events[d]=entries
            first=first or (#entries>0 and d or nil)
            b.date:SetText(d); b.count:SetText(#entries>0 and #entries or "")
            b.nameText:SetText(entries[1] and entries[1].title or "")
            b.rail:SetColorTexture(unpack(p.accent))
            b.rail:SetShown(now and now.month==data.month and now.year==data.year and now.monthDay==d or false)
            b.count:SetTextColor(unpack(p.secondary))
        end
    end
    if c.tab~=page.key then
        c.tab=page.key; c.first=1; c.selected=nil; c.confirm=nil
        if page.key~="month" and first and not (c.events[c.day] and c.events[c.day][1]) then c.day=first end
    end
    draw(c)
end
P:Register("Calendar",{
    title="Calendar",icon="Grid",summary="Server time   ·   Select a day to review its events and invitations.",
    available=function()
        local a=_G.C_Calendar
        return not not (a and a.GetMonthInfo and a.GetNumDayEvents and a.GetDayEvent)
    end,
    pages=function() return pages end,custom=render,
    events={"CALENDAR_UPDATE_EVENT_LIST","CALENDAR_UPDATE_PENDING_INVITES","CALENDAR_UPDATE_EVENT","CALENDAR_UPDATE_INVITE_LIST","CALENDAR_UPDATE_ERROR"},
    onOpen=function(v)
        T:Call(_G.C_Calendar.OpenCalendar)
        local c=v.calendar or build(v,v.host)
        local base,now=month(0),today()
        c.offset=base and now and (now.year-base.year)*12+now.month-base.month or 0
        c.day=now and now.monthDay or 1
        c.first=1; c.selected=nil; c.tab=nil; c.confirm=nil; c.feedback=nil
    end,
    event=function(v,event)
        if event=="CALENDAR_UPDATE_ERROR" then v.calendar.feedback="WoW declined the calendar action." end
    end,
    leave=function(v)
        local c=v.calendar
        if c then c.confirm=nil; c.events={}; c.selected=nil; for _,b in ipairs(c.rows) do b.data=nil end end
    end,
})
