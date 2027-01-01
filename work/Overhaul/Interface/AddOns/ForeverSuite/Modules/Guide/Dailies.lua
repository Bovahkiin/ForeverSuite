local _,FS=...
local G,T=FS.Guide,FS.Tools

-- Use the next server reset, never midnight on the player's computer.
-- Rounding absorbs a one-second difference between the two API reads.
local function reset(weekly)
    local api=C_DateAndTime
    local get=api and (weekly and api.GetSecondsUntilWeeklyReset or not weekly and api.GetSecondsUntilDailyReset)
    local seconds=T:Call(get)
    if not weekly and not T:Number(seconds) then seconds=T:Call(_G.GetQuestResetTime) end
    local now=T:Call(GetServerTime)
    if not T:Number(now) then now=T:Call(time) end
    if not T:Number(now) or not T:Number(seconds) or seconds<0 then return "unknown","Reset time unavailable" end
    local minutes=math.ceil(seconds/60)
    local hours=math.floor(minutes/60)
    local remaining=hours>=24 and string.format("%dd %dh",math.floor(hours/24),hours%24)
        or string.format("%dh %02dm",hours,minutes%60)
    return tostring(math.floor((now+seconds+30)/60)),"Reset in "..remaining
end
function G:DailyResetKey() local key=reset(false); return key end
function G:WeeklyResetKey() local key=reset(true); return key end

-- Keep only this character's current periods. An unavailable clock must
-- neither erase the saved period on login nor revive stale completions.
local transient=setmetatable({},{__mode="k"})
local function history(ctx,weekly)
    local key,label=reset(weekly)
    local field=weekly and "weeklyHistory" or "dailyHistory"
    local db=ctx.db
    if key=="unknown" then
        transient[db]=transient[db] or {}
        db=transient[db]
    end
    local h=db[field]
    if type(h)~="table" or h.reset~=key or type(h.done)~="table" or type(h.seen)~="table" then
        h={reset=key,done={},seen={}}
        db[field]=h
    end
    return h,label
end

-- Forever rotations: https://rankedboost.com/world-of-warcraft/forever/weekly-quests/
-- Quest IDs: https://questing.wiki/wow-forever/quests/96088/ and /96912/.
-- The active In Demand variant is selected by the realm, not a calendar.
local demand={
    [96075]="Blackrock Spire: General Drakkisath and Overlord Wyrmthalak. In Blackrock Depths, finish with Emperor Dagran Thaurissan.",
    [96076]="Clear the three wings of Dire Maul for Alzzin the Wildshaper, Prince Tortheldrin and King Gordok.",
    [96087]="Run Scholomance for Darkmaster Gandling. In Stratholme, visit Baron Rivendare and Grand Crusader Dathrohan (Balnazzar).",
    [96088]="Collect relics from Shade of Eranikus in Sunken Temple, Varrox Bleakhoof in Blackmaw Hold and Nanaya in The Shaper's Terrace.",
}
local contracts={
    [96075]="Blackrock Legal Records",[96076]="Ancient Elven Curiosities",
    [96087]="Plague Records",[96088]="Titan Relics",
}
-- QuestieDB's Forever NPC traces, Pix Xizzix #227853 and Wizzik Dustfizz #267525.
local booty={npc="Pix Xizzix",town="Booty Bay",map=1434,x=.2852,y=.7586}
local gadget={npc="Wizzik Dustfizz",town="Gadgetzan",map=1446,x=.519,y=.2722}
local function honor(id) return id>=96912 and id<=96921 end
function G:WeeklyHub(id)
    if demand[id] then return booty,"In Demand: "..contracts[id] end
    -- For 9 and 10 only the turn-in point has been verified. Use the actual
    -- offer's location instead of copying the previous starter for those.
    if honor(id) then return id<=96919 and gadget or nil,"Field of Honor: Week "..(id-96911) end
end
-- Dec 8 Forever hotfix: Craftsman's Writs are one-time quests. A weekly
-- assignment must also never be promoted by an old daily map marker.
function G:ActivityID(id)
    if not T:Number(id) or id<=0 or id%1~=0 then return false end
    if id==94004 or id>=94212 and id<=94360 or id>=100360 and id<=100363 then return false end
    return true
end
function G:DailyCandidate(id)
    return self:ActivityID(id) and not demand[id] and not honor(id)
end
function G:IsWeekly(db,id)
    if demand[id] or honor(id) then return true end
    local v=type(db)=="table" and type(db.dailyPickups)=="table" and db.dailyPickups[id]
    return type(v)=="table" and v.weekly==true
end
local function info(id) return G.QuestInfo and G:QuestInfo(id) end
local function flagged(id) return T:Call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,id)==true end
local function period(db,id,row)
    if not G:ActivityID(id) then return end
    if G:IsWeekly(db,id) then return "week" end
    local frequency=row and row.frequency
    if not T:Number(frequency) and row and row.index then
        local r=T:Call(C_QuestLog and C_QuestLog.GetInfo,row.index)
        if type(r)=="table" and T:Number(r.questID) and r.questID==id then frequency=r.frequency end
    end
    local enum=Enum and Enum.QuestFrequency
    if T:Number(frequency) then
        if frequency==(enum and enum.Daily or 1) then return "day" end
        if frequency==(enum and enum.Weekly or 2) then return "week" end
        return
    end
    local q=info(id)
    if q and q.daily then return "day" end
end

-- Remember the classification before the row disappears from the log.
local function observe(ctx,day,week)
    for _,row in ipairs(ctx.log or {}) do
        if T:Number(row.id) and row.id>0 then
            local kind=period(ctx.db,row.id,row)
            if not kind and not T:Number(row.frequency) and G:WasDailyOffered(ctx.db,row.id,day.reset) then kind="day" end
            day.seen[row.id],week.seen[row.id]=nil,nil
            if kind then
                local h=kind=="day" and day or week
                h.seen[row.id]=T:Text(row.title)
                if kind=="week" and ctx.db==G.db and not G:IsWeekly(ctx.db,row.id) then
                    -- A future start marker may have no frequency of its own.
                    G:RememberWeekly(row.id,{source="log",title=row.title})
                elseif kind=="day" and ctx.db==G.db and not (type(ctx.db.dailyPickups)=="table" and ctx.db.dailyPickups[row.id]) then
                    local q=info(row.id)
                    if q and q.map and q.starter then G:RememberDaily(row.id,{source="log",title=row.title}) end
                end
            end
        end
    end
end
function G:DailyEvent(ctx,event,id)
    local day,week=history(ctx,false),history(ctx,true)
    if event=="QUEST_TURNED_IN" and T:Number(id) and id>0 then
        local row=ctx.byID and ctx.byID[id]
        local kind=period(ctx.db,id,row)
        local h=(kind=="week" or week.seen[id]) and week or (kind=="day" or day.seen[id] or self:WasDailyOffered(ctx.db,id,day.reset)) and day
        if h then
            local pickup=type(ctx.db.dailyPickups)=="table" and ctx.db.dailyPickups[id]
            h.done[id]=h.seen[id] or type(pickup)=="table" and T:Text(pickup.title) or T:Text(row and row.title)
            if ctx.db==_G.ForeverSuiteGuideDB and h.reset~="unknown" then FS.Alts:RecordActivities() end
            if honor(id) then
                ctx.db.honorStage=math.max(tonumber(ctx.db.honorStage) or 0,id-96911)
            end
            return true
        end
    else
        observe(ctx,day,week)
        ctx.observedActivities,ctx.observedDay,ctx.observedWeek=ctx.log,day,week
    end
end

local function logStep(ctx,id,row,title,done)
    local q=info(id)
    local _,weeklyTitle=G:WeeklyHub(id)
    local ready=row and row.complete
    local step={key="quest"..id,questID=id,kind="quest",done=done==true,
        title=row and row.title or (title~="" and title) or weeklyTitle or q and q.title or "Quest #"..id}
    if step.done then
        step.progress="Turned in"
        step.detail="Completed during this reset period."
        step.ratio=1
    elseif row then
        G:QuestStep(ctx,id,step)
        step.note=G:PickupNote(ctx,id) or step.note
        if not ready and demand[id] then step.detail=demand[id] end
    elseif q then
        step.unverified=true
        step.progress="Check availability"
        step.detail="Check "..(q.starter or "the quest giver").." for today's offer."
        step.map,step.x,step.y=q.map,q.x,q.y
    end
    if ready and not step.map and weeklyTitle then
        local hub=demand[id] and booty or gadget
        step.map,step.x,step.y=hub.map,hub.x,hub.y
    end
    return step
end

-- One rotating contract per reset. Prefer the actual NPC if maps disagree.
-- Field of Honor is a sequence, so completing a stage can unlock another
-- immediately, while reset must never send a player back to stage one.
local function weekState(ctx,h)
    local state={stage=tonumber(ctx.db.honorStage) or 0}
    if ctx.level<60 then return state end
    local best=0
    for id in pairs(demand) do
        if h.done[id] or flagged(id) then state.done=true end
        if ctx.byID[id] then state.contractActive=true end
        local active,source=G:WasWeeklyOffered(ctx.db,id,h.reset)
        if active then
            local score=source=="npc" and 2 or 1
            if score>best then best=score; state.contract=id
            elseif score==best then state.contract=nil end
        end
    end
    if state.done or state.contractActive then state.contract=nil end
    for id=96921,96912,-1 do
        if ctx.byID[id] then state.pvpActive=true end
        if id-96911>state.stage and (h.done[id] or flagged(id)) then
            state.stage=id-96911
            ctx.db.honorStage=state.stage
        end
    end
    if not state.pvpActive then
        for id=96912+state.stage,96921 do
            if G:WasWeeklyOffered(ctx.db,id,h.reset) then state.pvp=id; break end
        end
    end
    return state
end

local function tasks(ctx,h,state)
    local weekly=state~=nil
    local steps,used,known={},{},{}
    local function add(id,row,title,done)
        used[id]=true
        steps[#steps+1]=logStep(ctx,id,row,title,done)
    end
    for _,row in ipairs(ctx.log or {}) do
        if h.seen[row.id] and not h.done[row.id] and not used[row.id] then add(row.id,row) end
    end
    local saved=type(ctx.db.dailyPickups)=="table" and ctx.db.dailyPickups or {}
    local offered=weekly and G.WasWeeklyOffered or G.WasDailyOffered
    for id in pairs(saved) do
        if not used[id] and not ctx.byID[id] and not h.done[id] and G:ActivityID(id)
            and G:IsWeekly(ctx.db,id)==weekly and (not weekly or not demand[id] and not honor(id)
                or id==state.contract or id==state.pvp) then
            local active=offered(G,ctx.db,id,h.reset)
            local step=G:PickupStep(ctx,id,active)
            if step then
                used[id]=true
                local dest=active and steps or known
                dest[#dest+1]=step
            end
        end
    end
    if not weekly then
        for _,id in ipairs(G:DailyIDs() or {}) do
            if G:DailyCandidate(id) and not G:IsWeekly(ctx.db,id) and not used[id] and not ctx.byID[id] and not h.done[id] then
                local q=info(id)
                if q and q.daily and G.Available and G:Available(ctx,id) then
                    add(id,nil,q.title,flagged(id))
                end
            end
        end
    end
    for id,title in pairs(h.done) do
        if T:Number(id) and id>0 and not used[id] then add(id,nil,T:Text(title),true) end
    end
    local function order(step)
        if step.done then return 6 end
        if step.pickup then return step.map==ctx.map and ctx.map and 1 or 3 end
        local row=ctx.byID and ctx.byID[step.questID]
        if not row then return 5 end
        if row.complete then return 0 end
        return step.map==ctx.map and ctx.map and 2 or 4
    end
    local function compare(a,b)
        local x,y=order(a),order(b)
        if x~=y then return x<y end
        if a.distance~=b.distance then return (a.distance or math.huge)<(b.distance or math.huge) end
        if a.map~=b.map then return (a.map or 0)<(b.map or 0) end
        return a.questID<b.questID
    end
    table.sort(steps,compare)
    table.sort(known,compare)
    return steps,used,known
end

local function weeklyTips(ctx,steps,used,state)
    if ctx.level<60 then
        steps[#steps+1]={key="preview",kind="tip",title="Coming at level 60",progress="Level "..ctx.level.." / 60",
            detail="Ask Pix Xizzix in Booty Bay about the rotating dungeon contract. Wizzik Dustfizz in Gadgetzan offers Field of Honor for PvP."}
        return
    end
    local group=false
    for id in pairs(demand) do if used[id] then group=true; break end end
    if not group then
        steps[#steps+1]={key="demand",kind="dungeon",title="In Demand • Booty Bay",done=state.done==true,
            action="Check",unverified=true,progress=state.done and "Turned in" or "Check the rotation",
            map=booty.map,x=booty.x,y=booty.y,detail="Ask Pix Xizzix in Booty Bay (28.5, 75.9) which contract is up. Accept it before killing the bosses."}
    end
    if not state.pvpActive and not used[state.pvp] and state.stage<10 then
        steps[#steps+1]={key="honor",kind="travel",title="Field of Honor • Gadgetzan",map=gadget.map,x=gadget.x,y=gadget.y,
            action="Check",unverified=true,done=false,
            detail="Visit Wizzik Dustfizz in Gadgetzan (51.9, 27.2) to check for the next PvP assignment. You can catch up on earlier stages.",
            progress=state.stage>0 and ("Stage "..state.stage.." complete") or "Check your stage"}
    end
end

local function pickups(steps)
    local result={}
    for _,step in ipairs(steps) do
        if step.pickup and not step.unverified then result[#result+1]=step end
    end
    return result
end

function G:DailyChapters(ctx)
    local day,dailyReset=history(ctx,false)
    local week,weeklyReset=history(ctx,true)
    if ctx.observedActivities~=ctx.log or ctx.observedDay~=day or ctx.observedWeek~=week then observe(ctx,day,week) end
    local daily,_,known=tasks(ctx,day)
    local state=weekState(ctx,week)
    local weekly,used,knownWeekly=tasks(ctx,week,state)
    local dailyOffers,weeklyOffers=pickups(daily),pickups(weekly)
    ctx.pickupCount,ctx.weeklyCount=#dailyOffers,#weeklyOffers
    if self.pickupsOnly then daily=dailyOffers end
    local scanning=self.dailyScan and not self.dailyScan.finished
    if self.weeklyOnly then
        weekly=weeklyOffers
        if #weekly==0 then
            weekly[1]={key="weekly",kind="tip",title=scanning and "Checking weekly offers" or "No confirmed weekly pickups",
                progress=weeklyReset,detail=scanning and "Checking zone maps for weekly offers." or
                "Choose Show all weeklies to see where to ask. Some offers only appear when you talk to the quest giver."}
        end
    else weeklyTips(ctx,weekly,used,state) end
    if #daily==0 then
        daily[1]={key="daily",kind="tip",title=scanning and "Checking daily offers" or "No confirmed pickups",progress=dailyReset,
            detail=scanning and "Checking available quests across zones. You can keep playing while the guide updates."
                or "WoW has not reported any available dailies. Talking to a quest giver can reveal offers missing from the map."}
        local alternative=not self.pickupsOnly and not scanning and self.SupplyActivity and self:SupplyActivity(ctx)
        if alternative then daily[#daily+1]=alternative end
    end
    local result={
        {id="daily",title="Daily quests",icon="Compass",subtitle=dailyReset,steps=daily,
            summary="Available pickups and active dailies. Only confirmed turn-ins count as done."},
        {id="weekly",title="Weekly activities",icon="Compass",subtitle=weeklyReset,steps=weekly,
            summary="Pick up shows confirmed offers. Check marks a location where the quest giver can confirm the current rotation."},
    }
    if #known>0 then
        result[#result+1]={id="known",title="Known pickups",icon="Pin",subtitle=#known.." to verify",steps=known,
            summary="Previously seen pickup points. Check the NPC for today's offer."}
    end
    if #knownWeekly>0 then
        result[#result+1]={id="knownWeekly",title="Known weeklies",icon="Pin",subtitle=#knownWeekly.." to verify",steps=knownWeekly,
            summary="Previously seen weekly pickup points. Ask the quest giver to confirm this week's offer."}
    end
    return result
end
