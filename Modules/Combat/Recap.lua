local _,FS=...
local C,T,H=FS.modules.Combat,FS.Tools,FS.HUD
local D={view="Death Recap"}
FS.DeathRecap=D
FS.defaults.combat.recapTracking=false

-- The client recap and UNIT_COMBAT use different clocks. Keep them separate.
-- Only retain player amounts, never names or logs across sessions.
local limit,seconds=64,10
local function receive(_,event,unit,kind,_,amount)
    if not D.live then return end
    if event=="PLAYER_DEAD" then
        local old=D.last
        D.last=D.live
        D.last.at=GetTime()
        D.live=old or {}
        D.live.index,D.live.count,D.live.at,D.live.restricted=0,0,nil,nil
        return
    end
    if not H:Safe(unit) or unit~="player" or not H:Safe(kind) or (kind~="HEAL" and kind~="WOUND") then return end
    local live=D.live
    if not T:Number(amount) then live.restricted=GetTime(); return end
    if amount<=0 then return end
    local i=live.index%limit+1
    local row=live[i]
    if not row then row={}; live[i]=row end
    row.at,row.amount,row.heal=GetTime(),amount,kind=="HEAL"
    live.index=i
    if live.count<limit then live.count=live.count+1 end
end

function D:Sync()
    local enabled=FS:IsModuleEnabled("Combat") and C:Data().report and C:Data().recapTracking
    if not enabled then
        if self.frame and self.live then
            self.frame:UnregisterEvent("UNIT_COMBAT"); self.frame:UnregisterEvent("PLAYER_DEAD")
        end
        self.live,self.last,self.unavailable=nil,nil,nil
        return
    end
    if self.live then return end
    if not self.frame then
        self.frame=CreateFrame("Frame")
        self.frame:SetScript("OnEvent",receive)
    end
    local f=self.frame
    local registered
    if f.RegisterUnitEvent then
        local ok,result=pcall(f.RegisterUnitEvent,f,"UNIT_COMBAT","player")
        registered=ok and result~=false
    end
    if not registered then registered=FS:RegisterClientEvent(f,"UNIT_COMBAT") end
    if not registered or not FS:RegisterClientEvent(f,"PLAYER_DEAD") then
        if registered then f:UnregisterEvent("UNIT_COMBAT") end
        self.unavailable=true
        return
    end
    self.unavailable=nil
    self.live={index=0,count=0}
end

local function label(hit)
    local action=T:Text(hit.spellName)
    local kind=T:Text(hit.event)
    if action=="" and kind=="SWING_DAMAGE" then action="Melee" end
    if action=="" and kind=="ENVIRONMENTAL_DAMAGE" then action=T:Text(hit.environmentalType) end
    local source=T:Text(hit.sourceName)
    if action=="" then action=kind~="" and kind:gsub("_"," ") or "Unknown attack" end
    return action..(source~="" and "  •  "..source or "")
end
local function readable(hit)
    return H:Safe(hit) and type(hit)=="table"
end
local function elapsed(t)
    return t and ("%.1fs before"):format(t) or "Time unknown"
end
local function native(rows)
    local api=_G.C_DeathRecap
    local events=T:Call(api and api.GetRecapEvents)
    if type(events)~="table" or not next(events) then return end
    -- Blizzard marks entry one as lethal, even if a different hit was larger.
    local first=events[1]
    local moment=readable(first) and T:Number(first.timestamp) and first.timestamp
    local total,known,partial=0,0,false
    for i=1,math.min(#events,limit) do
        local hit=events[i]
        if readable(hit) then
            local ago=moment and T:Number(hit.timestamp) and moment-hit.timestamp
            local amount=T:Number(hit.amount) and hit.amount>=0 and hit.amount
            local over=T:Number(hit.overkill) and hit.overkill>0 and hit.overkill
            if amount then total=total+amount; known=known+1 else partial=true end
            local details={"Reported damage  "..(amount or "Unknown")}
            if over then details[#details+1]="Overkill  "..over end
            if T:Number(hit.currentHP) and hit.currentHP>0 then details[#details+1]="Health before hit  "..hit.currentHP end
            if T:Number(hit.absorbed) and hit.absorbed>0 then details[#details+1]="Absorbed  "..hit.absorbed end
            local title=(i==1 and "Fatal hit" or elapsed(ago and ago>=0 and ago)).."  |  "..label(hit)
            rows[#rows+1]={id="hit"..i,kind="Damage",text=title.."  |  "..(amount and H:Number(amount) or "?"),
                detailLine=table.concat(details,"  •  ")}
        else partial=true end
    end
    if #rows==0 then return end
    return known>0 and (H:Number(total)..(partial and "+" or "")) or "Unknown"
end
local function observed(rows,last,hasNative)
    if not last then return end
    local damage,healing,seen=0,0,0
    for n=1,last.count do
        local e=last[(last.index-n)%limit+1]
        local ago=last.at-e.at
        if ago>seconds then break end
        if ago>=0 then
            seen=seen+1
            if e.heal then healing=healing+e.amount else damage=damage+e.amount end
            if e.heal or not hasNative then
                local kind=e.heal and "Healing" or "Damage"
                rows[#rows+1]={id="sample"..n,kind=kind,text=kind.."  |  "..elapsed(ago).."  |  "..e.amount,
                    detailLine="Observed player event. Source and spell unavailable."}
            end
        end
    end
    local partial=seen==limit or last.restricted and last.at-last.restricted<=seconds
    return damage>0 and H:Number(damage),healing>0 and H:Number(healing),partial
end
function D:Report(w)
    if not FS:IsModuleEnabled("Combat") then return {},{},"Enable Combat to use Death Recap." end
    if InCombatLockdown() then return {},{},FS.Text.leaveCombat end
    local mode=w.recapFilter or "All"
    local toggle=not C:Data().report and "Combat settings" or C:Data().recapTracking and "Tracking: On" or "Tracking: Off"
    local labels={"Details","Show: "..mode,"Combat History",toggle}
    local rows={}
    local hits=native(rows)
    local dmg,heal,partial=observed(rows,self.last,hits)
    local message={}
    if hits then message[1]="Recap damage "..hits
    elseif dmg then message[1]="Observed damage (10s) "..dmg.."  |  Cause unknown"
    else message[1]="No readable fatal hit" end
    message[#message+1]="Healing (10s) "..(heal or "Unknown")
    if partial then message[#message+1]="Partial sample" end
    if self.unavailable then message[#message+1]="Tracking unsupported"
    elseif not C:Data().report then message[#message+1]="Enable Record combat for tracking" end
    if mode~="All" then
        local filtered={}
        for _,r in ipairs(rows) do if r.kind==mode then filtered[#filtered+1]=r end end
        rows=filtered
    end
    return rows,labels,table.concat(message,"  |  ")
end
function D:Action(w,action,r)
    if not FS:IsModuleEnabled("Combat") then return end
    if action==1 and r then FS.Extensions:TextDialog("Death Recap",r.text.."\n\n"..r.detailLine,true)
    elseif action==2 then
        w.recapFilter=({All="Damage",Damage="Healing",Healing="All"})[w.recapFilter or "All"]
        w.selected=nil; w.page=1
    elseif action==3 then C:ShowHistory()
    elseif action==4 then
        if not C:Data().report then FS:ConfigureModule("Combat"); return end
        C:Data().recapTracking=not C:Data().recapTracking
        self:Sync()
    end
end
