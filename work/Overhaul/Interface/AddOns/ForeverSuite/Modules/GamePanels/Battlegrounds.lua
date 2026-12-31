local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools
local function mapsAvailable()
    return type(_G.GetNumBattlegroundTypes)=="function" and not not (_G.C_PvP and _G.C_PvP.GetBattlegroundInfo)
end
local function scoresAvailable()
    return type(_G.GetNumBattlefieldScores)=="function" and not not (_G.C_PvP and _G.C_PvP.GetScoreInfo or _G.GetBattlefieldScore)
end
local function available()
    return mapsAvailable() or type(_G.GetBattlefieldStatus)=="function" or scoresAvailable()
end
local function pages()
    local tabs={}
    if mapsAvailable() then tabs[#tabs+1]={key="battlegrounds",title="Battlegrounds",icon="PVP"} end
    if _G.GetBattlefieldStatus then tabs[#tabs+1]={key="queues",title="Queues",icon="Cooldowns"} end
    if scoresAvailable() then tabs[#tabs+1]={key="score",title="Scoreboard",icon="Statistics"} end
    return tabs
end
local function usable()
    local ok,reason=T:Call(_G.C_LFGInfo and _G.C_LFGInfo.CanPlayerUsePVP)
    if ok==false then return T:Text(reason)~="" and reason or "PvP is not available yet." end
    if T:Call(_G.IsInGroup) and not T:Call(_G.UnitIsGroupLeader,"player") then return "The group leader must queue." end
end
local function clock(ms)
    if not T:Number(ms) or ms<0 then return "Unknown" end
    local sec=math.floor(ms/1000)
    return ("%d:%02d"):format(math.floor(sec/60),sec%60)
end
local function queue(i)
    local status,map,size,rated,suspended,kind,_,_,group,_,_,solo=T:Call(_G.GetBattlefieldStatus,i)
    if T:Text(status)=="" or status=="none" then return end
    local title=T:Text(map)~="" and map or "Queue "..i
    return {key=i,status=status,name=title,kind=kind,size=size,rated=rated,group=group,solo=solo,suspended=suspended,icon=132338}
end
local function maxQueues()
    local n=T:Call(_G.GetMaxBattlefieldID)
    return T:Number(n) and n or 3
end
local function canLeave(row)
    return row.status=="queued" and (row.solo or not T:Call(_G.IsInGroup) or T:Call(_G.UnitIsGroupLeader,"player"))
end
local function current(row)
    local live=queue(row.key)
    if live and live.name==row.name and live.status==row.status and live.size==row.size and live.group==row.group
        and live.solo==row.solo and live.kind==row.kind and live.rated==row.rated then return live end
end
local changed="The queue changed. Check its current status."
local function enter(r)
    if r.status~="confirm" or not current(r) then return changed end
    return _G.AcceptBattlefieldPort(r.key,1)
end
local function statusText(r)
    local lines={r.sub}
    if r.status=="queued" and not r.suspended then
        local waited=T:Call(_G.GetBattlefieldTimeWaited,r.key)
        local estimate=T:Call(_G.GetBattlefieldEstimatedWaitTime,r.key)
        lines[#lines+1]="Time in queue   "..clock(waited)
        if T:Number(estimate) and estimate>0 then lines[#lines+1]="Estimated wait   "..clock(estimate) end
    elseif r.status=="confirm" then
        local remaining=T:Call(_G.GetBattlefieldPortExpiration,r.key)
        if T:Number(remaining) then lines[#lines+1]="Time to enter   "..clock(remaining) end
        lines[#lines+1]="Use the WoW invitation to decline."
    end
    if T:Number(r.size) and r.size>0 then lines[#lines+1]="Team size   "..r.size end
    if r.rated then lines[#lines+1]="Rated match" end
    if r.group then lines[#lines+1]="Queued as a group" end
    return table.concat(lines,"\n\n")
end
local function queues(v)
    local rows={}
    local states={queued="Queued",confirm="Ready to enter",active="In progress",locked="Locked"}
    for i=1,maxQueues() do
        local r=queue(i)
        if r then
            r.sub=r.suspended and "Suspended" or states[r.status] or r.status
            r.details=statusText
            if _G.AcceptBattlefieldPort and canLeave(r) then
                r.action="Leave queue"; r.confirm="Leave the queue for "..r.name.."?"
                r.run=function()
                    local live=current(r)
                    if not live or not canLeave(live) then return changed end
                    return _G.AcceptBattlefieldPort(r.key,false)
                end
            elseif _G.AcceptBattlefieldPort and r.status=="confirm" then r.action="Enter"; r.run=enter
            elseif r.status=="active" then
                if scoresAvailable() then r.action="Scoreboard"; r.run=function() v:Select("score") end end
                if _G.ToggleBattlefieldMap then
                    r.extra="Battlefield map"
                    r.second=function()
                        if not current(r) then return changed end
                        _G.ToggleBattlefieldMap(); v:Close()
                    end
                end
            end
            rows[#rows+1]=r
        end
    end
    return rows
end
local function join(r)
    local reason=usable()
    if reason then return reason end
    local live=T:Call(_G.C_PvP.GetBattlegroundInfo,r.index)
    if not live or not T:Number(live.battlegroundID) or live.battlegroundID~=r.key or T:Text(live.name)~=r.name
        or not H:Safe(live.canEnter) or not live.canEnter or not H:Safe(live.isTrainingGround) or live.isTrainingGround then
        return "Availability changed. Select the battleground again."
    end
    for i=1,maxQueues() do
        local q=queue(i)
        if q and q.name==r.name then return "You are already in this queue." end
    end
    if _G.C_PvP.JoinBattlefield(r.key)==false then return "WoW declined the queue request." end
    return "Request sent. Check Queues for status."
end
local function battlegrounds()
    local out={}
    local n=T:Call(_G.GetNumBattlegroundTypes)
    local problem=usable()
    for i=1,T:Number(n) and n or 0 do
        local info=T:Call(_G.C_PvP.GetBattlegroundInfo,i)
        if type(info)=="table" and T:Text(info.name)~="" and H:Safe(info.isTrainingGround) and not info.isTrainingGround then
            local can=H:Safe(info.canEnter) and info.canEnter==true
            local id=T:Number(info.battlegroundID) and info.battlegroundID>0 and info.battlegroundID or nil
            local text=T:Text(info.longDescription)
            if text=="" then text=T:Text(info.shortDescription) end
            if T:Text(info.mapDescription)~="" then text=text.."\n\n"..info.mapDescription end
            if T:Number(info.maxPlayers) and info.maxPlayers>0 then text=text.."\n\nMaximum players   "..info.maxPlayers end
            local row={key=id or "map"..i,index=i,name=info.name,icon=T:Number(info.icon) and info.icon or 132338,
                sub=can and T:Text(info.gameType) or "Unavailable",desc=text,dim=not can,hint=problem}
            if id and can and not problem and _G.C_PvP.JoinBattlefield then row.action="Join queue"; row.run=join end
            out[#out+1]=row
        end
    end
    return out
end
local function score()
    local out={}
    local total=T:Call(_G.GetNumBattlefieldScores)
    for i=1,T:Number(total) and total or 0 do
        local api=_G.C_PvP and _G.C_PvP.GetScoreInfo
        local name,kills,honorable,deaths,honor,_,_,_,class,_,damage,healing=T:Call(api or _G.GetBattlefieldScore,i)
        if api and type(name)=="table" then
            local r=name
            name=r.name; class=r.className; kills=r.killingBlows; honorable=r.honorableKills; deaths=r.deaths
            honor=r.honorGained; damage=r.damageDone; healing=r.healingDone
        end
        if T:Text(name)~="" then
            local lines={}
            local function line(title,n) if T:Number(n) then lines[#lines+1]=title.."   "..n end end
            line("Killing blows",kills)
            if T:Call(_G.C_PvP and _G.C_PvP.CanDisplayHonorableKills)~=false then line("Honorable kills",honorable) end
            if T:Call(_G.C_PvP and _G.C_PvP.CanDisplayDeaths)~=false then line("Deaths",deaths) end
            line("Damage",damage); line("Healing",healing); line("Honor",honor)
            out[#out+1]={key=name,name=name,sub=T:Text(class),desc=table.concat(lines,"\n\n"),icon=132147}
        end
    end
    return out
end
local function stop(v)
    if v.queueTicker then v.queueTicker:Cancel(); v.queueTicker=nil end
end
local function render(v,host,page)
    local key=page.key
    local empty=key=="queues" and "No active queues." or key=="score" and "No visible match results." or "No battlegrounds available."
    local c=P:Catalog(v,host,page,{rows=key=="queues" and queues or key=="score" and score or battlegrounds,filters={{"All"}},empty=empty})
    if not c.refresh then c.refresh=P:Button(host,"Refresh",386,12,132,function()
        if not v:IsShown() or InCombatLockdown() then return end
        if v.page.key=="score" then T:Call(_G.RequestBattlefieldScoreData) end
        v:Refresh()
    end) end
    c.filterButton:Hide()
    if key~="queues" or #c.data==0 then stop(v)
    elseif not v.queueTicker and C_Timer.NewTicker then
        -- Only refresh the clock text. Rebuilding the catalog would clear a pending confirmation.
        v.queueTicker=C_Timer.NewTicker(1,function()
            if not v:IsShown() or InCombatLockdown() or c.confirm or not c.selected then return end
            if not current(c.selected) then v:Refresh()
            else c.description:SetText(statusText(c.selected)) end
        end)
    end
end
P:Register("Battlegrounds",{
    title="Battlegrounds",icon="PVP",available=available,pages=pages,custom=render,
    events={"UPDATE_BATTLEFIELD_STATUS","UPDATE_BATTLEFIELD_SCORE","PVP_MATCH_COMPLETE","PVP_MATCH_ACTIVE","PLAYER_LEVEL_UP"},
    event=function(v,event)
        if event=="UPDATE_BATTLEFIELD_SCORE" and (not v.page or v.page.key~="score") then return false end
    end,
    leave=function(v) stop(v); P:ClearCatalog(v) end,
})
