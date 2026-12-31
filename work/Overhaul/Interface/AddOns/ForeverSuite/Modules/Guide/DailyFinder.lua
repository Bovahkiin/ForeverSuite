local _,FS=...
local G,T,H=FS.Guide,FS.Tools,FS.HUD
local function number(n) return T:Number(n) and n>0 and n%1==0 end
local function coords(x,y)
    return T:Number(x) and T:Number(y) and x>=0 and x<=1 and y>=0 and y<=1 and (x>0 or y>0)
end
local function text(v)
    local s=T:Text(v)
    if s~="" then return s end
end
local function mapName(id)
    local m=id and T:Call(C_Map and C_Map.GetMapInfo,id)
    if type(m)=="table" then return text(m.name) end
end
local function list(t) if type(t)=="table" then return t end end
local function known(db,id)
    local t=list(list(db) and db.dailyPickups)
    return t and list(t[id])
end
local function now()
    local t=T:Call(GetServerTime)
    return T:Number(t) and t or 0
end
local function validOffer(db,id)
    local d=known(db,id)
    if d and number(d.map) and coords(d.x,d.y) then return d end
end

-- Map records use the coordinates of the queried map, even for a child zone.
-- Gossip only gives the player's position at the conversation. Never relabel
-- that as an exact NPC position, or overwrite a better map pin with it.
local function remember(self,id,offer,weekly)
    if not self:ActivityID(id) or not offer then return end
    local db=self.active and self.db or self:Settings()
    if not weekly and self:IsWeekly(db,id) then return end
    local day=weekly and self:WeeklyResetKey() or self:DailyResetKey()
    local old=known(db,id) or {}
    local q=self:QuestInfo(id)
    local hub,defaultName=self:WeeklyHub(id)
    local name=text(offer.title) or text(old.title) or defaultName or (q and text(q.title))
    local npc=text(offer.npc) or text(old.npc) or (hub and hub.npc) or (q and text(q.starter))
    local map,x,y,approx=offer.map,offer.x,offer.y,offer.approx==true
    if not number(map) then map=nil end
    if not map or not coords(x,y) then x,y=nil,nil end
    local previous=validOffer(db,id)
    if previous and ((not x and (map==nil or map==previous.map)) or
        (approx and not previous.approx and previous.map==map and previous.pinDay==day)) then
        map,x,y,approx=previous.map,previous.x,previous.y,previous.approx==true
        if previous.pinDay~=day then approx=true end
    elseif not x and not hub and q and q.map and (not map or q.map==map) and coords(q.x,q.y) then
        map,x,y,approx=q.map,q.x,q.y,true
    end
    if hub and (not x or approx and map==hub.map and npc==hub.npc) then
        map,x,y,approx=hub.map,hub.x,hub.y,false
    end
    if not list(db.dailyPickups) then db.dailyPickups={} end
    local fromNPC=offer.source=="npc"
    local record={map=map,x=x,y=y,title=name,npc=npc,approx=approx,last=now(),pinDay=day,weekly=weekly or nil}
    if (old.weekly==true)==weekly then record.npcReset=old.npcReset end
    db.dailyPickups[id]=record
    if fromNPC then
        if day~="unknown" then record.npcReset=day end
        self.npcDaily=self.npcDaily or {}
        self.npcDaily[id]=day
        local h=db[weekly and "weeklyHistory" or "dailyHistory"]
        if type(h)=="table" and h.reset==day and list(h.seen) then h.seen[id]=name or "" end
        if self.active and db.tab=="daily" then self:QueueUpdate() end
    end
    return record
end

function G:RememberDaily(id,offer) return remember(self,id,offer,false) end
function G:RememberWeekly(id,offer) return remember(self,id,offer,true) end

local function offered(self,db,id,key,weekly)
    local d=known(db,id)
    if not d or (d.weekly==true)~=weekly or not self:ActivityID(id) then return false end
    local run=self.dailyScan
    if key~="unknown" and d.npcReset==key or db==self.db and self.npcDaily and self.npcDaily[id]==key then
        return true,"npc"
    end
    if run and run.db==db and run[weekly and "week" or "day"]==key and run.live[id] and run.live[id].weekly==weekly then
        return true,"map"
    end
    return false
end
function G:WasDailyOffered(db,id,key) return offered(self,db,id,key,false) end
function G:WasWeeklyOffered(db,id,key) return offered(self,db,id,key,true) end

local function title(id)
    return text(T:Call(C_QuestLog and C_QuestLog.GetTitleForQuestID,id))
        or text(T:Call(_G.C_TaskQuest and _G.C_TaskQuest.GetQuestInfoByQuestID,id))
end
local function blocked(id)
    local q=C_QuestLog
    if not q then return false end
    return T:Call(q.IsOnQuest,id)==true or T:Call(q.IsQuestDisabledForSession,id)==true or T:Call(q.IsQuestFlaggedCompleted,id)==true
end
local function readMap(run,map)
    local api=_G.C_QuestLine
    local found={}
    local function consider(row,kind)
        if not H:Safe(row) or type(row)~="table"
            or not H:Safe(row.inProgress) or row.inProgress or not H:Safe(row.isHidden)
            or not G:ActivityID(row.questID) then return end
        -- GetAvailableQuestLines already describes offers. On mixed POI lists,
        -- an explicit start flag is essential to avoid routing to an objective.
        if kind=="pin" and (not H:Safe(row.isQuestStart) or row.isQuestStart~=true) then return end
        local id=row.questID
        -- Forever start pins have isDaily but generally no weekly field.
        -- Only a known ID or explicit frequency can classify a weekly.
        local weekly=G:IsWeekly(run.db,id) or H:Safe(row.isWeekly) and row.isWeekly==true
            or T:Number(row.frequency) and row.frequency==(Enum and Enum.QuestFrequency and Enum.QuestFrequency.Weekly or 2)
        local daily=H:Safe(row.isDaily) and row.isDaily==true
            or T:Number(row.frequency) and row.frequency==(Enum and Enum.QuestFrequency and Enum.QuestFrequency.Daily or 1)
        if not weekly and not daily then return end
        if row.isHidden and T:Call(C_QuestLog and C_QuestLog.IsQuestTrivial,id)~=true then return end
        if blocked(id) then return end
        local home=number(row.startMapID) and row.startMapID or (number(row.mapID) and row.mapID or nil)
        local xy=coords(row.x,row.y)
        local score=(xy and 10 or 0)+(home==map and 5 or 0)+(kind=="line" and 2 or 0)+(map==run.here and 1 or 0)
        if found[id] and found[id].score>=score then return end
        local name=text(row.questName) or text(row.title) or (found[id] and found[id].title)
        found[id]={title=name,map=map,x=xy and row.x,y=xy and row.y,score=score,source="map",weekly=not not weekly}
    end
    local function collect(fn,kind)
        local rows=list(T:Call(fn,map))
        if not rows then return end
        for _,v in ipairs(rows) do consider(v,kind) end
    end
    if api then
        collect(api.GetAvailableQuestLines,"line")
        local forced=list(T:Call(api.GetForceVisibleQuests,map))
        if forced then
            for _,id in ipairs(forced) do
                if number(id) and not found[id] then consider(T:Call(api.GetQuestLineInfo,id,map),"line") end
            end
        end
    end
    collect(C_QuestLog and C_QuestLog.GetQuestsOnMap,"pin")
    collect(_G.C_TaskQuest and _G.C_TaskQuest.GetQuestsOnMap,"pin")
    local previous=run.markers[map]
    if not previous and not next(found) then return end
    run.markers[map]=found
    local function best(id)
        local result
        for _,onMap in pairs(run.markers) do
            local v=onMap[id]
            if v and (not result or v.score>result.score or v.score==result.score and v.map<result.map) then result=v end
        end
        local old=run.live[id]
        if result then
            result.title=result.title or title(id) or (old and old.title)
            if not result.title and not run.requested[id] then
                run.requested[id]=true
                T:Call(C_QuestLog and C_QuestLog.RequestLoadQuestByID,id)
            end
        end
        run.live[id]=result
        if old and result and old.weekly==result.weekly and old.map==result.map and old.x==result.x and old.y==result.y and old.title==result.title then return end
        if result then remember(G,id,result,result.weekly) end
        run.changed=true
    end
    if previous then for id in pairs(previous) do if not found[id] then best(id) end end end
    for id in pairs(found) do best(id) end
end
local function maps(ctx)
    local ids,seen={},{}
    local function add(id)
        if not number(id) or seen[id] then return end
        seen[id]=true; ids[#ids+1]=id
    end
    add(ctx.map)
    if ctx.level>=60 then add(1434); add(1446) end
    for _,v in pairs(list(ctx.db.dailyPickups) or {}) do if list(v) then add(v.map) end end
    for _,id in ipairs(G:DailyIDs()) do local q=G:QuestInfo(id); if q then add(q.map) end end
    if C_Map and C_Map.GetMapChildrenInfo then
        for _,root in ipairs({1414,1415,947,946}) do
            local children=list(T:Call(C_Map.GetMapChildrenInfo,root,3,true))
            if children then
                for _,v in ipairs(children) do if H:Safe(v) and list(v) then add(v.mapID) end end
            end
        end
    end
    for id in pairs(G.catalog and G.catalog.regions or {}) do add(id) end
    return ids
end

-- Spread map reads across frames. No world-map selection, POI filter or quest
-- watch is changed. QUESTLINE_UPDATE is global and carries no map ID.
local function active(run)
    return G.active and G.dailyScan==run and G.db.tab=="daily"
end
local function advance(run)
    run.scheduled=nil
    if not active(run) then return end
    if InCombatLockdown() then run.waiting=true; return end
    if run.day~=G:DailyResetKey() or run.week~=G:WeeklyResetKey() then G:QueueUpdate(); return end
    run.waiting=nil
    local batch=run.pass==1 and 1 or 5
    for _=1,batch do
        if run.i>=#run.ids then break end
        run.i=run.i+1
        local id=run.ids[run.i]
        if run.pass==1 and run.request then T:Call(run.request,id) end
        readMap(run,id)
    end
    local delay=run.pass==1 and .25 or .07
    if run.i>=#run.ids then
        if run.pass==1 and run.request then
            run.i=0; run.pass=2; delay=.65
        else
            run.finished=true
        end
    end
    if run.changed or run.finished then
        run.changed=nil
        if not G.refreshing then G:QueueUpdate() end
    end
    if not run.finished then
        run.scheduled=true
        C_Timer.After(delay,function() advance(run) end)
    elseif run.invalidated and not run.retry then
        -- At most one extra request pass for invalidations during the scan.
        run.invalidated=nil; run.retry=true
        G:DailyMapEvent("QUESTLINE_UPDATE",true)
    end
end

function G:DailyMapEvent(event,value)
    local run=self.dailyScan
    if not run or not active(run) then return end
    if event=="QUEST_DATA_LOAD_RESULT" then
        if not number(value) or not run.requested[value] then return end
        run.requested[value]=nil
        local d=known(run.db,value)
        if d then d.title=title(value) or d.title; self:QueueUpdate() end
        return
    end
    if event=="QUESTLINE_UPDATE" and H:Safe(value) and value==true then run.invalidated=true end
    if not run.finished or run.scheduled then return end
    run.scheduled=true
    C_Timer.After(.6,function()
        if not active(run) then return end
        run.finished=nil
        if run.invalidated and (not run.reissued or GetTime()-run.reissued>60) then
            run.reissued=GetTime(); run.pass=1
        else run.pass=2 end
        run.invalidated=nil; run.i=0
        advance(run)
    end)
end

function G:ScanDailies(ctx)
    if ctx.tab~="daily" then self.dailyScan=nil; return end
    local run=self.dailyScan
    local day,week=self:DailyResetKey(),self:WeeklyResetKey()
    if run and run.day==day and run.week==week and run.db==ctx.db then
        if run.waiting then advance(run) end
        if run.here~=ctx.map and number(ctx.map) then
            run.here=ctx.map
            readMap(run,ctx.map)
        end
        return
    end
    local stamp=now()
    for id,d in pairs(list(ctx.db.dailyPickups) or {}) do
        if not list(d) or not self:ActivityID(id) or (stamp>0 and T:Number(d.last) and d.last>0 and stamp-d.last>30*86400) then
            ctx.db.dailyPickups[id]=nil
        end
    end
    local api=_G.C_QuestLine
    local supported=api and (api.GetAvailableQuestLines or api.GetForceVisibleQuests)
        or C_QuestLog and C_QuestLog.GetQuestsOnMap or _G.C_TaskQuest and _G.C_TaskQuest.GetQuestsOnMap
    run={db=ctx.db,day=day,week=week,here=ctx.map,ids=supported and maps(ctx) or {},i=0,pass=1,markers={},live={},requested={},
        request=api and api.GetAvailableQuestLines and api.RequestQuestLinesForMap}
    self.dailyScan=run
    if #run.ids>0 then advance(run) else run.finished=true end
end

function G:RescanDailies()
    if not self.active or self.db.tab~="daily" or InCombatLockdown() then return end
    if self.dailyScan and not self.dailyScan.finished then return end
    self.dailyScan=nil; self:Refresh()
end

local function pickupText(d,id)
    if not d then return end
    local hub=G:WeeklyHub(id)
    local zone=hub and d.map==hub.map and hub.town or mapName(d.map) or (number(d.map) and ("Map "..d.map))
    local where=zone
    if coords(d.x,d.y) then
        where=(zone and zone.."  " or "")..(d.approx and "~" or "")..("%.1f, %.1f"):format(100*d.x,100*d.y)
    end
    return where
end
function G:PickupStep(ctx,id,confirmed)
    local d=known(ctx.db,id)
    if not d or blocked(id) then return end
    local where=pickupText(d,id)
    local who=text(d.npc)
    if not confirmed and not where and not who then return end
    local step={key="quest"..id,questID=id,kind="quest",title=text(d.title) or title(id) or ("Quest #"..id),
        icon="Pin",action=confirmed and "Pick up" or "Check",pickup=true,unverified=not confirmed,
        progress=where or who or "Location unavailable",done=false}
    if validOffer(ctx.db,id) then step.map,step.x,step.y=d.map,d.x,d.y; step.approx=d.approx end
    step.detail=(who and ("Talk to "..who..".") or "Look for the quest giver.")..
        (step.map and " Use Pin to navigate to the pickup." or where and (" Check "..where..".") or "")
    if not where and not who then step.detail="WoW has not supplied a pickup location yet." end
    step.note=not confirmed and (d.weekly and "Previously seen · check this week's offer" or "Previously seen · check today's offer") or
        d.approx and "Approximate pickup · check near this point" or
        (d.weekly and "Available this week · reported by WoW" or "Available today · reported by WoW")
    if step.map==ctx.map and ctx.x and ctx.y then step.distance=(ctx.x-step.x)^2+(ctx.y-step.y)^2 end
    return step
end
function G:PickupNote(ctx,id)
    local d=known(ctx.db,id)
    if not d then return end
    local where=pickupText(d,id)
    if where or text(d.npc) then return "Pickup · "..(text(d.npc) or "")..(where and ("  "..where) or "") end
end

-- Keep this small observer independent of the guide windows. It only records
-- offers while those windows are closed. No catalog load, polling or actions.
local offerEvents={"GOSSIP_SHOW","GOSSIP_OPTIONS_REFRESHED","QUEST_GREETING","QUEST_DETAIL","QUEST_TURNED_IN"}
function G:SyncDailyObserver()
    if not self.offerEvents then return end
    -- The open guide already handles offers and turn-ins itself.
    local passive=not self.active and FS:IsModuleEnabled("Quests")
    for _,event in ipairs(offerEvents) do
        FS:SetClientEventEnabled(self.offerEvents,event,passive or (self.active and event=="GOSSIP_OPTIONS_REFRESHED"))
    end
end
function G:InstallDailyObserver()
    if self.offerEvents then return end
    local f=CreateFrame("Frame")
    self.offerEvents=f
    self:SyncDailyObserver()
    f:SetScript("OnEvent",function(_,event,id)
        if G.active and event~="GOSSIP_OPTIONS_REFRESHED" then return end
        if event=="QUEST_TURNED_IN" then
            local db=_G.ForeverSuiteGuideDB
            if number(id) and (known(db,id) or G:IsWeekly(nil,id)) then
                G:DailyEvent({db=G:Settings(),byID={}},event,id)
            end
        elseif not InCombatLockdown() then G:ObserveOffer(event,id) end
    end)
end
