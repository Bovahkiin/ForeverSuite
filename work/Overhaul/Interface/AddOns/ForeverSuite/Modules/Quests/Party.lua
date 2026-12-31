local _,FS=...
local Q,T=FS.modules.Quests,FS.Tools
FS.defaults.quests.partyProgress=false
Q.options[#Q.options+1]={key="partyProgress",label=FS:Tr("QOL_PARTY"),help=FS:Tr("QOL_PARTY_HELP")}

-- An explicit hover requests one quest. Responses contain only completion
-- and objective counts in log order. No quest titles or player-supplied text.
local prefix="FSQuest1"
local events=CreateFrame("Frame")
Q.partyEvents=events
local function reset()
    Q.partyHover=nil
    events.asked,events.received,events.shared={},{},{}
    events.nextQuery,events.nextAnswer=0,0
    events.retry=nil
end
local function ready()
    return events.enabled and not InCombatLockdown() and FS:IsModuleEnabled("Quests")
        and Q:Data().partyProgress==true and Q:TrackerEnabled() and not T:Call(IsInRaid)
        and not (LE_PARTY_CATEGORY_INSTANCE and T:Call(IsInGroup,LE_PARTY_CATEGORY_INSTANCE))
        and T:Call(UnitExists,"party1")
end
local function member(i)
    local unit="party"..i
    if not T:Call(UnitExists,unit) or T:Call(UnitIsConnected,unit)==false then return end
    local name,realm=T:Call(UnitFullName or UnitName,unit)
    if T:Text(name)=="" then return end
    local suffix=T:Text(realm):gsub("%s","")
    return unit,name,suffix~="" and name.."-"..suffix or name
end
local function senderUnit(sender)
    for i=1,4 do
        local unit,name,full=member(i)
        if unit and (sender==full or (full==name and sender==name.."-"..T:Text(T:Call(GetNormalizedRealmName)))) then return unit end
    end
end
local function send(body)
    T:Call(C_ChatInfo and C_ChatInfo.SendAddonMessage or SendAddonMessage,prefix,body,"PARTY")
end
local function encode(row)
    if row.complete then return "D" end
    local fields={}
    for i=1,math.min(8,#row.details) do
        local d=row.details[i]
        if d.done then fields[i]="D"
        elseif d.have and d.need and d.have>=0 and d.need>0 and d.have<=999999 and d.need<=999999 then
            fields[i]=math.floor(d.have).."/"..math.floor(d.need)
        else fields[i]="?" end
    end
    return #fields>0 and table.concat(fields,",") or "?"
end
local function decode(body)
    if body=="D" then return FS:Tr("QOL_DONE") end
    local fields={}
    for part in (body..","):gmatch("(.-),") do
        if #fields>=8 then return end
        local text
        if part=="D" then text=FS:Tr("QOL_DONE")
        elseif part=="?" then text=FS:Tr("QOL_UNKNOWN")
        elseif #part<=13 and part:match("^%d+/%d+$") then text=part
        else return end
        fields[#fields+1]=(#fields+1)..". "..text
    end
    return table.concat(fields,"   ")
end
local function respond(row,changed,sender)
    local id,now=row.id,GetTime()
    local last=events.shared[id]
    if changed and (not last or now-last.time>30) then events.shared[id]=nil; return end
    -- Do not share when the party roster or quest API is unavailable. The
    -- original requester can disconnect or abandon the quest between updates.
    if changed then sender=last.sender end
    local unit=senderUnit(sender)
    if not unit or T:Call(C_QuestLog and C_QuestLog.IsUnitOnQuest,unit,id)~=true then
        if changed then events.shared[id]=nil end
        return
    end
    local value=encode(row)
    if changed and last.value==value then return end
    local wait=math.max(events.nextAnswer,last and last.sent+1 or 0)-now
    if wait>0 then
        if changed and not events.retry then
            local batch=events.shared
            events.retry=true
            C_Timer.After(wait+.05,function()
                if batch~=events.shared then return end
                events.retry=nil; Q:PartyChanges()
            end)
        end
        return
    end
    events.shared[id]={value=value,sent=now,time=changed and last.time or now,sender=sender}
    events.nextAnswer=now+.25
    send("P:"..id..":"..value)
end
local function receive(tag,body,channel,sender)
    if T:Text(tag)~=prefix or T:Text(channel)~="PARTY" or not ready() then return end
    if #T:Text(body)>140 or T:Text(sender)=="" then return end
    local op,id,payload=T:Text(body):match("^([QP]):(%d+)(.*)$")
    id=tonumber(id)
    local row=id and Q.byID and Q.byID[id]
    if not row then return end
    if op=="Q" and payload=="" then
        respond(row,false,sender)
    elseif op=="P" and payload:sub(1,1)==":" and events.asked[id] and GetTime()-events.asked[id]<=30 then
        local unit=senderUnit(sender)
        if not unit then return end
        local text=decode(payload:sub(2))
        if not text then return end
        local cache=events.received[id] or {}; events.received[id]=cache
        if cache[unit]==text then return end
        cache[unit]=text
        local b=Q.partyHover
        if b and b.row and b.row.id==id and T:Call(GameTooltip.IsOwned,GameTooltip,b) then
            b:GetScript("OnEnter")(b)
        end
    end
end
function Q:PartyTooltip(button)
    local id=button.row.id
    if not ready() or not id or not self.byID or not self.byID[id] then return end
    self.partyHover=button
    local now=GetTime()
    local age=now-(events.asked[id] or -100)
    if age>=5 and now>=events.nextQuery then
        for key,time in pairs(events.asked) do
            if now-time>30 or not self.byID[key] then events.asked[key]=nil; events.received[key]=nil end
        end
        events.nextQuery=now+.5; events.asked[id]=now; events.received[id]=nil
        send("Q:"..id)
    end
    GameTooltip:AddLine(FS:Tr("QOL_PARTY_TITLE"),.4,.8,1)
    for i=1,4 do
        local unit,name=member(i)
        if unit then
            local known=T:Call(C_QuestLog and C_QuestLog.IsUnitOnQuest,unit,id)
            local value=age<=30 and events.received[id] and events.received[id][unit]
            GameTooltip:AddLine(name.."  ·  "..(known==false and FS:Tr("QOL_ABSENT") or value or FS:Tr("QOL_UNKNOWN")),.9,.95,1,true)
        end
    end
end
-- Run only after the tracker has rebuilt its rows. No polling, combat
-- traffic or persistent party cache.
function Q:PartyChanges()
    if not events.enabled or not next(events.shared) or not ready() then return end
    for id in pairs(events.shared) do
        if self.byID[id] then respond(self.byID[id],true) else events.shared[id]=nil end
    end
end
events:SetScript("OnEvent",function(f,event,...)
    if event=="CHAT_MSG_ADDON" then receive(...) else reset() end
end)
function Q:SyncParty()
    local enable=FS:IsModuleEnabled(self.name) and self:Data().partyProgress==true and self:TrackerEnabled()
    if not enable and not events.enabled then return end
    if enable and not events.registered then
        local register=C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix or RegisterAddonMessagePrefix
        if not register then return end
        local ok,result=pcall(register,prefix)
        if not ok or result==false then return end
        events.registered=true
    end
    events.enabled=enable
    reset()
    for _,event in ipairs({"CHAT_MSG_ADDON","GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED"}) do
        FS:SetClientEventEnabled(events,event,enable)
    end
end
