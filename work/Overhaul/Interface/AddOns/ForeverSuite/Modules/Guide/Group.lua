local _,FS=...
local G,T=FS.Guide,FS.Tools
local prefix="FS2Guide1"
local events=CreateFrame("Frame")
G.groupEvents=events
local subscriptions={"CHAT_MSG_ADDON","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"}
local lifetime=75

-- A normal party sees only a hello. Progress goes directly to connected
-- members who have also opted in. No titles, character names, coordinates,
-- saved history or player-supplied strings are part of the wire format.
local function reset()
    events.peers={}
    events.hello=nil
    events.roster=nil
    events.payload=nil
end
local function ready()
    return events.db and events.db.share==true and not InCombatLockdown()
        and not T:Call(IsInRaid) and T:Call(UnitExists,"party1")
        and not (LE_PARTY_CATEGORY_INSTANCE and T:Call(IsInGroup,LE_PARTY_CATEGORY_INSTANCE))
end
local function member(unit)
    if not T:Call(UnitExists,unit) or T:Call(UnitIsConnected,unit)==false then return end
    local name,realm=T:Call(UnitFullName or UnitName,unit)
    if T:Text(name)=="" then return end
    local suffix=T:Text(realm):gsub("%s","")
    local home=T:Text(T:Call(GetNormalizedRealmName or GetRealmName)):gsub("%s","")
    if suffix=="" then suffix=home end
    local full=suffix~="" and name.."-"..suffix or name
    return full,suffix==home and name or nil
end
local function identify(sender)
    for i=1,4 do
        local unit="party"..i
        local full,name=member(unit)
        if full and (sender==full or sender==name) then
            return unit,full
        end
    end
end
local function roster()
    local names={}
    for i=1,4 do
        local unit="party"..i
        names[i]=(member(unit) or "")..(T:Call(_G.UnitIsGroupLeader,unit) and "*" or "")
    end
    return table.concat(names,"|")
end
local function send(body,target)
    local api=C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage
    if not ready() or not api then return false end
    local ok,result=pcall(api,prefix,body,target and "WHISPER" or "PARTY",target)
    return ok and FS.HUD:Safe(result) and (result==nil or result==true or result==0)
end
local function progress(row)
    if row.complete then return 100 end
    local details=row.details
    if not details or #details==0 then return 0 end
    local total=0
    for _,v in ipairs(details) do
        if v.done then total=total+1
        elseif T:Number(v.have) and T:Number(v.need) and v.have>=0 and v.need>0 then
            total=total+math.min(1,v.have/v.need)
        end
    end
    return math.min(99,math.floor(total*100/#details))
end
local function encode(ctx,steps)
    local entries,seen={},{}
    local first=0
    for _,s in ipairs(steps) do
        local id=s.questID
        local row=T:Number(id) and id>0 and id<=9999999 and id%1==0 and ctx.byID[id]
        if row and not seen[id] then
            seen[id]=true
            if first==0 then first=id end
            entries[#entries+1]=id.."="..progress(row)
            if #entries==10 then break end
        end
    end
    -- Sorting removes irrelevant reorder traffic. Only the leader's next
    -- quest can steer the party so two followers cannot reorder each other.
    table.sort(entries)
    return "D"..(T:Call(_G.UnitIsGroupLeader,"player") and first or 0)..":"..table.concat(entries,",")
end
local function decode(body)
    local lead,data=body:match("^D(%d+):([%d=,]*)$")
    if not lead or #lead>7 then return end
    local out,n={},0
    if data~="" then
        for part in (data..","):gmatch("(.-),") do
            local id,value=part:match("^(%d+)=(%d+)$")
            if not id or #id>7 or #value>3 or n>=10 then return end
            id,value=tonumber(id),tonumber(value)
            if id<=0 or value>100 or out[id] then return end
            out[id]=value; n=n+1
        end
    end
    lead=tonumber(lead)
    if lead==0 or out[lead] then return out,lead end
end

local function publish(unit,peer)
    if not events.payload or peer.sent==events.payload then return end
    local now=GetTime()
    if now-peer.seen>lifetime or member(unit)~=peer.name then return end
    local delay=(peer.nextSend or 0)-now
    if delay>0 then
        if not peer.pending then
            peer.pending=true
            C_Timer.After(delay+.05,function()
                peer.pending=nil
                if events.peers[unit]==peer and ready() then publish(unit,peer) end
            end)
        end
        return
    end
    -- Reserve spare capacity for discovery even in a full party. Bursts
    -- coalesce to the latest snapshot instead of queuing individual updates.
    peer.nextSend=now+5
    if send(events.payload,peer.name) then peer.sent=events.payload end
end
local function receive(tag,body,channel,sender)
    if T:Text(tag)~=prefix or not ready() or T:Text(sender)=="" then return end
    body,channel=T:Text(body),T:Text(channel)
    local hello=channel=="PARTY" and body=="H"
    if not hello and (channel~="WHISPER" or #body>130 or body:sub(1,1)~="D") then return end
    local unit,name=identify(sender)
    if not unit then return end
    local now=GetTime()
    local peer=events.peers[unit]
    if peer and (peer.name~=name or now-peer.seen>lifetime) then peer=nil end
    if hello then
        if peer and peer.greeted and now-peer.greeted<5 then return end
        peer=peer or {name=name}
        peer.greeted=now; peer.seen=now; peer.sent=nil
        events.peers[unit]=peer
        publish(unit,peer)
        return
    end
    if not peer and (not events.hello or now-events.hello>12) then return end
    if peer and peer.received and now-peer.received<.5 then return end
    local data,leader=decode(body)
    if not data then return end
    peer=peer or {name=name}
    peer.seen=now; peer.received=now
    events.peers[unit]=peer
    publish(unit,peer)
    if peer.body==body then return end
    peer.body=body; peer.data=data
    peer.lead=T:Call(_G.UnitIsGroupLeader,unit) and leader or 0
    G:QueueUpdate()
end
events:SetScript("OnEvent",function(_,event,...)
    if not events.db or not events.db.share then return end
    if event=="CHAT_MSG_ADDON" then receive(...); return end
    if event=="GROUP_ROSTER_UPDATE" and not InCombatLockdown() and events.roster==roster() then return end
    if event~="PLAYER_REGEN_ENABLED" then reset() end
    if not InCombatLockdown() then G:QueueUpdate() end
end)
function G:StopGroup()
    if not events.db then return end
    events.db=nil
    reset()
    for _,event in ipairs(subscriptions) do FS:SetClientEventEnabled(events,event,false) end
end
function G:UpdateGroup(ctx,steps)
    if not ctx.db or ctx.db.share~=true then self:StopGroup(); return end
    if events.db~=ctx.db then
        self:StopGroup()
        if not events.registered then
            local register=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
            if not register then return end
            local ok,result=pcall(register,prefix)
            if not ok or not FS.HUD:Safe(result) or not (result==true or result==0 or result==1) then return end
            events.registered=true
        end
        events.db=ctx.db
        reset()
        for _,event in ipairs(subscriptions) do FS:SetClientEventEnabled(events,event,true) end
    end
    if not ready() then return end
    if not events.roster then events.roster=roster() end
    events.payload=encode(ctx,steps)
    local now=GetTime()
    if not events.hello or now-events.hello>45 then
        if send("H") then events.hello=now end
    end
    for unit,peer in pairs(events.peers) do
        if now-peer.seen>lifetime or member(unit)~=peer.name then events.peers[unit]=nil
        else publish(unit,peer) end
    end
end
function G:GroupHint(ctx,step)
    local id=step and step.questID
    local row=id and ctx.byID[id]
    if not row or ctx.db~=events.db or not ready() then return end
    local count,low,high,lead=0,100,0,false
    local now=GetTime()
    for unit,p in pairs(events.peers) do
        local value=p.data and p.data[id]
        if value and now-p.received<=lifetime and member(unit)==p.name then
            low,high=math.min(low,value),math.max(high,value)
            count=count+1
            if p.lead==id and T:Call(_G.UnitIsGroupLeader,unit) then lead=true end
        end
    end
    if count==0 then return end
    local mine=progress(row)
    local status=lead and "Leader's step" or (count+1).." in sync"
    if mine>low then status=status.." · Help party catch up ("..low.."%)"
    elseif mine<high then status=status.." · Catch up ("..mine.."% to "..high.."%)"
    else status=status.." · "..mine.."%" end
    return status,lead and 15 or math.min(14,8+count)
end
