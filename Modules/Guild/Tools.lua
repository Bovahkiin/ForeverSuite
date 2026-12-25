local _,FS=...
local T,E=FS.Tools,FS.Extensions
local G={eventLimit=25,memberLimit=100,supplyLimit=40}
FS.GuildTools=G
local function tr(key,...) return FS:Tr("GUILD_"..key,...) end
local function clean(value,max)
    value=T:Text(value):match("^%s*(.-)%s*$")
    if #value<=max and not value:find("[|%c]") then return value end
end
local function realm(value)
    return (T:Text(value):gsub("%s",""))
end
local function home()
    local name=realm(T:Call(GetNormalizedRealmName))
    return name~="" and name or realm(T:Call(GetRealmName))
end
function G:Identity()
    if not FS:IsModuleEnabled("Guild") or T:Call(IsInGuild)==false then return end
    local name,_,_,server=T:Call(GetGuildInfo,"player")
    name=clean(name,128)
    server=realm(server)
    if server=="" then server=home() end
    if name and name~="" and server~="" then return server.."|"..name,name end
end

local function count(t)
    local n=0
    for _ in pairs(t) do n=n+1 end
    return n
end
function G:Events(key)
    local all=FS.Hub:Data().guildEvents
    return type(all)=="table" and type(all[key])=="table" and all[key] or {}
end
-- Forms may outlive the guild membership, a hub replacement or a deleted event.
function G:CanSave(key,event)
    if not E:Allowed() or not FS.Hub:Writable() then return false,tr("LOCKED") end
    if not key or key~=self:Identity() or event and self:Events(key)[event.id]~=event then
        return false,tr("STALE")
    end
    return true
end
local function validDay(day)
    local y,m,d=day:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)$")
    y,m,d=tonumber(y),tonumber(m),tonumber(d)
    if not y or y<2000 or m<1 or m>12 then return false end
    local leap=y%4==0 and (y%100~=0 or y%400==0)
    return d>=1 and d<=({31,leap and 29 or 28,31,30,31,30,31,31,30,31,30,31})[m]
end
function G:Today()
    local now=T:Call(C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime)
    if type(now)=="table" and T:Number(now.year) and T:Number(now.month) and T:Number(now.monthDay) then
        return ("%04d-%02d-%02d"):format(now.year,now.month,now.monthDay)
    end
end
function G:Save(key,event,title,day,start,place)
    local ok,message=self:CanSave(key,event)
    if not ok then return false,message end
    title,place=clean(title,64),clean(place,80)
    if not title or title=="" or not place then return false,tr("INVALID_TITLE") end
    local hour,minute=T:Text(start):match("^(%d%d):(%d%d)$")
    if not validDay(T:Text(day)) or not hour or tonumber(hour)>23 or tonumber(minute)>59 then return false,tr("INVALID_DATE") end
    if not event then
        local events=self:Events(key)
        local id=1
        while events[id] do id=id+1 end
        if id>self.eventLimit then return false,tr("FULL",self.eventLimit) end
        event={id=id,members={},supplies={},targets=E:PreparationTargets(nil)}
        local hub=FS.Hub:Data()
        if hub.guildEvents==nil then hub.guildEvents={} end
        if type(hub.guildEvents)~="table" then return false,tr("LOCKED") end
        hub.guildEvents[key]=events
        events[id]=event
    end
    event.title,event.day,event.start,event.place=title,day,start,place
    return true,event
end
function G:Delete(key,event)
    local ok,message=self:CanSave(key,event)
    if not ok then return false,message end
    local events=self:Events(key)
    events[event.id]=nil
    if not next(events) then FS.Hub:Data().guildEvents[key]=nil end
    return true
end

-- Construct shareable text exclusively from the four public form fields.
function G:Announcement(event)
    return tr("POST",event.title,event.day,event.start)..(event.place~="" and " - "..event.place or "")
end

local function playerKey(name,server,localRealm)
    name=clean(name,128)
    if not name or name=="" or name==UNKNOWNOBJECT or name==UNKNOWN then return end
    local short,suffix=name:match("^([^-]+)%-(.+)$")
    local world=realm(suffix or server)
    if world=="" then world=localRealm end
    if world~="" then return (short or name).."-"..world end
end
-- Never copy a roster row. It can contain public, officer and private notes.
local function rosterName(i) return (GetGuildRosterInfo(i)) end
function G:Roster()
    local total=T:Call(GetNumGuildMembers)
    local names,localRealm={},home()
    if not T:Number(total) or type(GetGuildRosterInfo)~="function" then return names end
    for i=1,math.min(1000,total) do
        local name=playerKey(T:Call(rosterName,i),nil,localRealm)
        if name then names[name]=i end
    end
    return names
end
function G:Group()
    local raid=T:Call(IsInRaid)
    local size=T:Call(GetNumGroupMembers)
    if not T:Number(size) or size<2 then return {} end
    local names,localRealm=self:Roster(),home()
    local group={}
    for i=1,math.min(raid and 40 or 5,size) do
        local unit=raid and "raid"..i or i==1 and "player" or "party"..(i-1)
        if T:Call(UnitIsConnected,unit)==true then
            local name,server=T:Call(UnitFullName or UnitName,unit)
            local key=playerKey(name,server,localRealm)
            if key and names[key] then group[key]=true end
        end
    end
    return group
end
local cycles={
    response={none="yes",yes="maybe",maybe="no",no="none"},
    role={none="tank",tank="healer",healer="damage",damage="none"},
    attendance={none="present",present="absent",absent="none"},
}
function G:Cycle(key,event,name,field,roster)
    local ok,message=self:CanSave(key,event)
    if not ok then return false,message end
    local member=event.members[name]
    if not member then
        -- Recheck only the selected index. A stale sort order must never
        -- assign a response to whoever now occupies that roster position.
        local index=(roster or self:Roster())[name]
        if not index or playerKey(T:Call(rosterName,index),nil,home())~=name then return false,tr("STALE") end
        if count(event.members)>=self.memberLimit then return false,tr("MEMBER_LIMIT",self.memberLimit) end
        member={}
    end
    local value=cycles[field][member[field] or "none"]
    member[field]=value~="none" and value or nil
    event.members[name]=next(member) and member or nil
    return true
end
function G:MarkGroup(key,event,preview)
    local ok,message=self:CanSave(key,event)
    if not ok then return false,message end
    local group=self:Group()
    if not next(group) or count(group)~=count(preview) then return false,tr("GROUP_CHANGED") end
    local total=count(event.members)
    for name in pairs(group) do
        if not preview[name] then return false,tr("GROUP_CHANGED") end
        if not event.members[name] then total=total+1 end
    end
    if total>self.memberLimit then return false,tr("MEMBER_LIMIT",self.memberLimit) end
    for name in pairs(group) do
        local member=event.members[name] or {}
        member.attendance="present"
        event.members[name]=member
    end
    return true,tr("MARKED",count(group))
end
function G:Supply(key,event,id,amount)
    local ok,message=self:CanSave(key,event)
    if not ok then return false,message end
    id,amount=tonumber(id),tonumber(amount)
    if not T:Number(id) or id<1 or id>100000000 or id%1~=0 or not T:Number(amount) or amount<0 or amount>100000 or amount%1~=0 then
        return false,tr("INVALID_SUPPLY")
    end
    if amount>0 and not event.supplies[id] and count(event.supplies)>=self.supplyLimit then
        return false,tr("SUPPLY_LIMIT",self.supplyLimit)
    end
    event.supplies[id]=amount>0 and amount or nil
    return true
end
function G:Totals(event)
    local t={yes=0,maybe=0,no=0,present=0,absent=0,tank=0,healer=0,damage=0,unassigned=0,unchecked=0}
    for _,member in pairs(event.members) do
        if member.response then t[member.response]=t[member.response]+1 end
        local attendance=member.attendance or "unchecked"
        t[attendance]=t[attendance]+1
        if member.response=="yes" then
            local role=member.role or "unassigned"
            t[role]=t[role]+1
        end
    end
    return t
end
