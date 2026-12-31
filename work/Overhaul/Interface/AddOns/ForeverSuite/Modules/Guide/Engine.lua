local _,FS=...
local G,T=FS.Guide,FS.Tools
local events={"PLAYER_ENTERING_WORLD","PLAYER_LEVEL_UP","PLAYER_XP_UPDATE","QUEST_LOG_UPDATE","QUEST_TURNED_IN",
    "QUEST_ACCEPTED","QUEST_REMOVED","QUEST_WATCH_UPDATE","ZONE_CHANGED_NEW_AREA","PLAYER_REGEN_DISABLED",
    "PLAYER_REGEN_ENABLED","UPDATE_FACTION","FACTION_STANDING_CHANGED","BAG_UPDATE_DELAYED","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED",
    "GOSSIP_SHOW","GOSSIP_CLOSED","QUEST_GREETING","QUEST_DETAIL","QUEST_PROGRESS","QUEST_COMPLETE","QUEST_FINISHED",
    "QUESTLINE_UPDATE","QUEST_POI_UPDATE","QUEST_DATA_LOAD_RESULT"}
local dialogue={GOSSIP_SHOW=true,GOSSIP_CLOSED=true,QUEST_GREETING=true,QUEST_DETAIL=true,QUEST_PROGRESS=true,QUEST_COMPLETE=true,QUEST_FINISHED=true}
local function setup(db,scope)
    for _,field in ipairs({"skip","done","history"}) do
        if type(db[field][scope])~="table" then db[field][scope]={} end
    end
end
local function resetPeriods(ctx)
    local db=ctx.db
    for _,k in ipairs({"daily","weekly"}) do
        local key=k=="daily" and G:DailyResetKey() or G:WeeklyResetKey()
        if key~="unknown" and db[k.."Reset"]~=key then
            db[k.."Reset"]=key
            db.skip[k],db.done[k],db.history[k],db.focus[k]=nil,nil,nil,nil
            local past=k=="daily" and "known" or "knownWeekly"
            db.skip[past],db.done[past],db.history[past],db.focus[past]=nil,nil,nil,nil
        end
    end
end
local function findChapter(ctx)
    local list
    if ctx.tab=="rep" then list=G:ReputationChapters(ctx)
    elseif ctx.tab=="daily" then list=G:DailyChapters(ctx)
    else
        list=G:Chapters(ctx)
        list[#list+1]={id="log",title="Quest log",subtitle="All regions",icon="Book",steps={},
            summary="Resume quests outside your route. Choose Follow level to rejoin the suggested chapter."}
    end
    local pinned=ctx.db.chapter[ctx.scope]
    local selected,auto
    for i,c in ipairs(list) do
        if c.id==pinned then selected=i end
        if c.min and c.max and ctx.level>=c.min and ctx.level<=c.max then auto=i end
    end
    if not selected and ctx.tab=="daily" and pinned=="knownWeekly" then
        ctx.db.chapter.daily="weekly"
        selected=2
    end
    ctx.chapters=list; ctx.index=selected or auto or 1
    ctx.chapter=list[ctx.index]
    ctx.localLog=ctx.tab=="level" and ctx.chapter.id=="log"
    ctx.pinned=selected~=nil
    if ctx.tab=="daily" then ctx.scope=ctx.chapter.id end
end
local function remember(db,scope,key)
    local history=db.history[scope]
    if history[#history]~=key then
        if #history>=24 then table.remove(history,1) end
        history[#history+1]=key
    end
end
local function choose(ctx,raw)
    local db,scope=ctx.db,ctx.scope
    local steps,later,completed={},{},{}
    for _,s in ipairs(raw) do
        local uid=ctx.chapter.id.."/"..s.key
        s.uid=uid; s.pinKey=scope.."/"..uid
        s.action=s.action or (s.kind=="quest" and "Quest" or s.kind=="travel" and "Travel" or
            s.kind=="dungeon" and "Dungeon" or s.kind=="train" and "Train" or s.kind=="explore" and "Explore" or "Guide")
        s.managed=s.questID~=nil or s.done~=nil
        s.finished=s.done==true or not s.managed and db.done[scope][uid]==true
        local skip=db.skip[scope][uid]
        if s.finished or skip and skip~=true and skip~=s.action then db.skip[scope][uid]=nil end
        s.later=db.skip[scope][uid]~=nil
        local list=s.finished and completed or s.later and later or steps
        list[#list+1]=s
    end
    ctx.remaining=#steps; ctx.deferred=#later; ctx.finished=#completed
    if #steps==0 then
        local label=#later>0 and "Review deferred steps" or ctx.localLog and "Your log is clear" or "No more steps here"
        steps[1]={key="end",uid="end",title=label,action="Review",icon="Check",review=true,
            detail=#later>0 and "Choose Restore to bring back the steps you set aside." or
                "Return to the planner to change chapters. New objectives will appear as you play.",
            ratio=1,progress=#later>0 and (#later.." for later") or "Up to date"}
    end
    for _,s in ipairs(later) do steps[#steps+1]=s end
    for _,s in ipairs(completed) do steps[#steps+1]=s end
    local focus=db.focus[scope]
    ctx.current=1; ctx.steps=steps
    for i,s in ipairs(steps) do
        if s.uid==focus and not s.finished and not s.later then ctx.current=i; break end
    end
    ctx.step=steps[ctx.current]
    if focus~=ctx.step.uid then db.focus[scope]=nil end
    ctx.next=ctx.remaining>1 and steps[ctx.current==1 and 2 or 1] or nil
    if ctx.step.row and ctx.step.row.complete and ctx.step.questID then ctx.step.ratio=1 end
end
local function arrived(ctx,s)
    if not s or s.kind~="travel" or s.managed or s.finished or s.later or not s.x or not ctx.x or s.map~=ctx.map then return false end
    local w,h=FS.modules.Quests:MapSize(s.map)
    if T:Number(w) and T:Number(h) and w>0 and h>0 then
        return ((s.x-ctx.x)*w)^2+((s.y-ctx.y)*h)^2<=28^2
    end
    return (s.x-ctx.x)^2+(s.y-ctx.y)^2<=.003^2
end

function G:Rebuild()
    local db=self.db
    local ctx=self:Context()
    self:ScanDailies(ctx)
    self:DailyEvent(ctx,"QUEST_LOG_UPDATE")
    resetPeriods(ctx)
    if self:LeftDungeon(ctx) and ctx.tab=="level" and self:Auto("resume") then
        db.focus[ctx.scope]=nil
        db.chapter[ctx.scope]=nil
    end
    findChapter(ctx)
    setup(db,ctx.scope)
    local region=ctx.scope.."/"..ctx.chapter.id
    if region~=self.region then self.cache=nil; self.region=region; self.chapterPage=nil; self.stepPage=nil end
    local raw=ctx.tab=="level" and self:LevelSteps(ctx,ctx.chapter) or ctx.chapter.steps
    self:FocusAccepted(ctx,raw)
    choose(ctx,raw)
    if self:Auto("arrive") and arrived(ctx,ctx.step) then
        db.done[ctx.scope][ctx.step.uid]=true
        choose(ctx,raw)
    end
    local old=self.ctx
    if old and old.scope==ctx.scope and old.chapter.id==ctx.chapter.id and old.step.uid~=ctx.step.uid then
        if not old.step.review and not self.backtracking then remember(db,ctx.scope,old.step.uid) end
        self.stepPage=nil
    end
    self.ctx=ctx
    self:UpdateTracking(ctx,ctx.step)
    if db.share then
        local party={ctx.step}
        for _,s in ipairs(ctx.steps) do
            if s~=ctx.step and not s.later and not s.finished then party[#party+1]=s end
        end
        self:UpdateGroup(ctx,party)
        ctx.step.party=self:GroupHint(ctx,ctx.step)
    else self:StopGroup() end
    ctx.travel=self:TravelHint(ctx,ctx.step)
    if self:Auto("pin") and not ctx.step.review then
        local ok,reason=self:Navigate(ctx,ctx.step,false)
        if not ok and ctx.travel then ctx.warning=reason end
    elseif self.guidePin and self.guidePin.guideKey~=ctx.step.pinKey then self:StopNavigation() end
    self:Draw()
end
function G:Refresh()
    if not self.active or InCombatLockdown() or self.refreshing then return end
    self.refreshing=true
    local ok,message=pcall(self.Rebuild,self)
    self.refreshing=nil
    if not ok then
        self:Close()
        error(message,0)
    end
end

function G:QueueUpdate()
    if not self.active or self.pending or InCombatLockdown() then return end
    local generation=self.generation
    self.pending=true
    C_Timer.After(.2,function()
        if generation~=G.generation then return end
        G.pending=nil
        G:Refresh()
    end)
end
function G:Select(index)
    if InCombatLockdown() then return end
    local c=self.ctx
    local s=c.steps[index]
    if not s or s.review then return end
    if s.finished and s.managed then return end
    self.db.skip[c.scope][s.uid]=nil
    self.db.done[c.scope][s.uid]=nil
    self.db.focus[c.scope]=s.uid
    self:Refresh()
end
function G:Review()
    local c=self.ctx
    for i,step in ipairs(c.steps) do
        if step.later then self:Select(i); return end
    end
    if c.tab=="level" then
        for i,v in ipairs(c.chapters) do if v.id=="log" then self:SetChapter(i); return end end
    end
    FS.Workspace:OpenPanel("QuestLog")
end
function G:Back()
    local c=self.ctx
    local history=self.db.history[c.scope]
    while #history>0 do
        local key=table.remove(history)
        for i,s in ipairs(c.steps) do
            if s.uid==key and not (s.managed and s.finished) then
                self.backtracking=true
                self:Select(i)
                self.backtracking=nil
                return
            end
        end
    end
    FS:Print("No earlier step is available in this chapter.")
end
function G:Advance(defer)
    if InCombatLockdown() then return end
    local c=self.ctx
    local db,scope,s=self.db,c.scope,c.step
    if s.review then
        if c.deferred==0 then return self:Open(c.tab,false) end
        for _,v in ipairs(c.steps) do db.skip[scope][v.uid]=nil end
    elseif defer or s.managed then db.skip[scope][s.uid]=s.action
    else db.done[scope][s.uid]=true end
    db.focus[scope]=nil
    self:Refresh()
end
function G:SetChapter(index)
    if InCombatLockdown() then return end
    local c=self.ctx
    local choice=index and c.chapters[index]
    self.db.chapter[c.tab=="level" and c.mode or c.tab]=choice and choice.id
    self.stepPage=nil
    self:Refresh()
end
function G:Reset()
    local c=self.ctx
    self.db.skip[c.scope],self.db.done[c.scope],self.db.focus[c.scope],self.db.history[c.scope]=nil,nil,nil,nil
    self.db.chapter[c.tab=="level" and c.mode or c.tab]=nil
    self.ctx=nil
    self:Refresh()
end
function G:Pin()
    local ok,message=self:Navigate(self.ctx,self.ctx.step,true)
    if not ok then FS:Print(message) end
end

local function pulse()
    if not G.active or not G.ctx or InCombatLockdown() then return end
    local c=G.ctx
    G:Position(c)
    if G:Auto("arrive") and arrived(c,c.step) then G:QueueUpdate(); return end
    if c.travel then G:UpdateTravel(G:TravelHint(c,c.step)) end
    G.tick=(G.tick or 0)+1
    if G.tick%15==0 and (G.db.share or c.tab=="daily") then G:QueueUpdate() end
end
local function onEvent(_,event,id,questID)
    if not G.active then return end
    local c=G.ctx
    -- Some clients send (logIndex, questID), others only the quest ID.
    if event=="QUEST_ACCEPTED" and T:Number(questID) and questID>0 then id=questID end
    if event=="QUESTLINE_UPDATE" or event=="QUEST_POI_UPDATE" or event=="QUEST_DATA_LOAD_RESULT" then
        G:DailyMapEvent(event,id)
        return
    end
    if dialogue[event] then
        if not InCombatLockdown() then G:ObserveOffer(event,id) end
        G:DialogueEvent(event,id); return
    end
    if event=="QUEST_ACCEPTED" and G.db.tab=="daily" and T:Number(id) then
        if G:IsWeekly(G.db,id) then G.weeklyOnly=nil else G.pickupsOnly=nil end
    end
    if event=="QUEST_ACCEPTED" and T:Number(id) and G:Auto("focus") then G.accepted=id end
    if event=="PLAYER_REGEN_DISABLED" then
        if G.card and G.card:IsShown() then G:CombatCard(true) end
        return
    elseif event=="PLAYER_REGEN_ENABLED" then
        if G.card then G:CombatCard(false) end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_LEVEL_UP" or event=="ZONE_CHANGED_NEW_AREA" then
        G:DailyMapEvent("QUESTLINE_UPDATE",true)
    elseif event=="QUEST_TURNED_IN" and T:Number(id) and id>0 then
        G:DialogueEvent(event,id)
        if c and not G:DailyEvent(c,event,id) then G.db.turned[id]=true end
    elseif event=="PLAYER_XP_UPDATE" then
        if not InCombatLockdown() and c then G:UpdateXP() end
        return
    elseif event=="BAG_UPDATE_DELAYED" or event=="UPDATE_FACTION" or event=="FACTION_STANDING_CHANGED" then
        if G.db.tab~="rep" then return end
    end
    G:QueueUpdate()
end
function G:OpenActivities(which,compact)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    self:Settings().chapter.daily=which
    if which=="weekly" then self.weeklyOnly=nil else self.pickupsOnly=nil end
    return self:Open("daily",compact==true)
end
function G:Open(tab,compact)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    local db=self:Settings()
    if self.automation then self.automation:Hide() end
    self.db=db
    db.tab=tab or db.tab
    if compact~=nil then db.compact=compact end
    local opening=not self.active
    if opening then
        self:LoadCatalog()
        self.generation=(self.generation or 0)+1
        self.active=true
        self:SyncDailyObserver()
        if not self.events then
            self.events=CreateFrame("Frame")
            self.events:SetScript("OnEvent",onEvent)
        end
        for _,e in ipairs(events) do FS:SetClientEventEnabled(self.events,e,true) end
        if C_Timer.NewTicker then self.ticker=C_Timer.NewTicker(2,pulse) end
    end
    db.open=true
    self:Refresh()
    if opening and self.escapeFrame then self.escapeFrame:Show() end
    return db.compact and self.card or self.planner
end
function G:Close()
    if not self.active then return end
    self.db.open=false
    self.active=false
    if self.escapeFrame then self.escapeFrame:Hide() end
    self:SyncDailyObserver()
    self.generation=self.generation+1
    self.pending=nil
    if self.ticker then self.ticker:Cancel(); self.ticker=nil end
    self.dailyScan=nil; self.pickupsOnly=nil; self.weeklyOnly=nil
    for _,e in ipairs(events) do FS:SetClientEventEnabled(self.events,e,false) end
    self:StopGroup()
    self:StopDialogue()
    self:StopTracking()
    self.accepted=nil
    self:StopNavigation()
    if self.automation then self.automation:Hide() end
    self.ctx=nil; self.cache=nil; self.region=nil
    if self.card then self.card:Hide(); self.planner:Hide() end
end
function G:Initialize()
    self:InstallDailyObserver()
    local db=_G.ForeverSuiteGuideDB
    if type(db)~="table" or db.open~=true then return end
    local f=CreateFrame("Frame")
    local function resume()
        if InCombatLockdown() then FS:SetClientEventEnabled(f,"PLAYER_REGEN_ENABLED",true); return end
        FS:SetClientEventEnabled(f,"PLAYER_REGEN_ENABLED",false)
        FS:SetClientEventEnabled(f,"PLAYER_ENTERING_WORLD",false)
        if not G.active and db.open==true then
            G:AutomationSettings(db)
            G:Open(db.tab=="daily" and "daily" or db.tab=="rep" and "rep" or "level",
                db.compact==true or not db.auto.paused and db.auto.compact)
        end
    end
    f:SetScript("OnEvent",resume)
    if T:Call(IsLoggedIn) then resume() else FS:SetClientEventEnabled(f,"PLAYER_ENTERING_WORLD",true) end
end
