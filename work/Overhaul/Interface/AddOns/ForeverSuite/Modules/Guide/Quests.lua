local _,FS=...
local G,T=FS.Guide,FS.Tools

local function livePoint(id,region)
    local map,x,y=T:Call(C_QuestLog and C_QuestLog.GetNextWaypoint,id)
    if T:Number(map) and map>0 and T:Number(x) and T:Number(y) and x>=0 and x<=1 and y>=0 and y<=1 then return map,x,y end
    if region then
        x,y=T:Call(C_QuestLog and C_QuestLog.GetNextWaypointForMap,id,region)
        if T:Number(x) and T:Number(y) and x>=0 and x<=1 and y>=0 and y<=1 then return region,x,y end
    end
end
local function tally(row)
    if row.complete then return "Ready to turn in",1 end
    local text,sum,count=nil,0,0
    for _,obj in ipairs(row.details or {}) do
        count=count+1
        if obj.done then sum=sum+1
        else
            text=text or obj.text
            if obj.need and obj.need>0 and obj.have then sum=sum+math.min(1,math.max(0,obj.have/obj.need)) end
        end
    end
    return text or row.objectives and row.objectives[1] or "See your quest log",count>0 and sum/count or 0
end
local function validMap(step,regions)
    return step.map and regions[step.map] or false
end
local function priority(ctx,s)
    local delta=0
    if s.map==ctx.map and s.x and ctx.x then
        local dist=math.sqrt((s.x-ctx.x)^2+(s.y-ctx.y)^2)
        delta=math.max(0,27-dist*80)+(dist<.018 and 14 or 0)
    end
    local q=G:QuestInfo(s.questID)
    if q and q.dungeon and ctx.mode=="dungeon" then delta=delta+20 end
    if q and q.classes~=0 then delta=delta+7 end
    if q and q.level>0 then delta=delta-math.min(10,math.abs(q.level-ctx.level)*2) end
    if s.row then
        local hint,bonus=G:GroupHint(ctx,s)
        s.party=hint
        delta=delta+(bonus or 0)+(s.row.complete and 45 or 34)
        if ctx.mode=="speed" and s.row.suggestedGroup and s.row.suggestedGroup>1 and not T:Call(IsInGroup) then
            delta=delta-32; s.note="Group objective · use Later to continue solo."
        end
    elseif ctx.full then delta=delta-100 end
    return delta
end

-- Original steps can carry richer instructions. Live log data always wins for
-- objective counts, localized titles and coordinates. A fallback spawn is a hint.
function G:QuestStep(ctx,id,base)
    local q,row=self:QuestInfo(id),ctx.byID[id]
    local s=base or {key="q"..id,questID=id,kind="quest"}
    s.title=row and row.title or s.title or q and q.title or "Quest #"..id
    s.row=row
    if row then
        s.icon=row.complete and "Check" or "Target"
        s.action=row.complete and "Turn in" or "Objective"
        s.progress,s.ratio=tally(row)
        s.detail=row.complete and ("Return to "..(q and q.finisher~="" and q.finisher or "the quest giver")..".")
            or table.concat(row.objectives or {},"\n")
        if s.detail=="" then s.detail="Check the quest log for the next objective." end
        s.map,s.x,s.y=livePoint(id,ctx.map)
        if not s.map and q then
            if row.complete then s.map,s.x,s.y=q.finishMap,q.finishX,q.finishY
            elseif q.targetMap and #(row.details or {})<=1 then
                s.map,s.x,s.y=q.targetMap,q.targetX,q.targetY
                s.note="Possible location · "..q.target
            end
        end
        if s.detail==s.progress and not row.complete then
            if s.note then s.detail=s.note; s.note=nil
            elseif s.map then s.detail="Follow the quest marker for "..s.title.."."
            else s.detail="Open the quest log to see the full instructions for "..s.title.."." end
        end
    else
        s.action="Accept"; s.icon=s.icon or "Scroll"
        s.progress=q and q.level>0 and "Level "..q.level or "Quest"
        if not s.map and q then s.map,s.x,s.y=q.map,q.x,q.y end
        if ctx.full then
            s.detail="Your quest log is full. Turn in a finished quest first."
            s.note="No quests will be abandoned."
        elseif not s.detail then
            local who=q and q.starter~="" and q.starter or "the quest giver"
            s.detail="Pick up "..s.title.." from "..who.."."
            if q and (q.all~="" or q.any~="") and not s.note then s.note="Follow-up · prerequisites met" end
        end
    end
    return s
end

local function rank(a,b)
    if a.rank==b.rank then return a.questID<b.questID end
    return a.rank>b.rank
end
function G:LevelSteps(ctx,chapter)
    local data=self.catalog
    local regions,seen,steps,quests={},{},{},{}
    if chapter.map then regions[chapter.map]=true end
    for _,m in ipairs(chapter.maps or {}) do regions[m]=true end
    local count=T:Call(C_QuestLog and C_QuestLog.GetMaxNumQuestsCanAccept)
    ctx.full=T:Number(count) and count>0 and math.max(#ctx.log,ctx.used or 0)>=count
    local function add(id,base)
        if seen[id] then return end
        seen[id]=true
        local row=ctx.byID[id]
        if not row and self:Completed(ctx,id) then return end
        local q=self:QuestInfo(id)
        if not row and q and not self:Available(ctx,id) then
            if base and self:Auto("chains") then
                local previous=self:Prerequisite(ctx,id)
                if previous then
                    local follow=self:QuestInfo(previous)
                    add(previous,{key="q"..previous,kind="quest",questID=previous,title=follow.title,
                        note="Prerequisite for "..base.title,chain=true})
                end
            end
            return
        end
        if not row and not base then
            if not q or not regions[q.map] or q.daily or q.dungeon and ctx.mode~="dungeon" then return end
            if q.level>0 and (q.level>ctx.level+2 or q.level<ctx.level-6) then return end
            if ctx.full then return end
        end
        local s=self:QuestStep(ctx,id,base)
        if row and not base and not validMap(s,regions) and not (q and regions[q.map]) then
            if not (ctx.localLog or not data or not s.map and not q or row.complete and (ctx.full or self:Auto("carry"))) then return end
        end
        s.rank=priority(ctx,s)+(base and 8 or 0)+(s.chain and 10 or 0)
        quests[#quests+1]=s
    end
    if chapter.min and chapter.min>ctx.level then
        local lead=chapter.steps[1]
        return {{key="preview",kind="tip",title="Route opens at level "..chapter.min,
            detail=chapter.summary,progress="Level "..ctx.level.." / "..chapter.min,ratio=ctx.level/chapter.min,
            map=lead and lead.map,x=lead and lead.x,y=lead and lead.y,done=false}}
    end
    for _,step in ipairs(chapter.steps) do
        if not step.min or ctx.level>=step.min then
            if step.questID then add(step.questID,step)
            else steps[#steps+1]=step end
        end
    end
    for _,row in ipairs(ctx.log) do
        if row.id and row.frequency~=1 and row.frequency~=2 then add(row.id) end
    end
    if data and not ctx.localLog then
        for map in pairs(regions) do
            for _,id in ipairs(data.regions[map] or {}) do add(id) end
        end
    end
    table.sort(quests,rank)
    -- Prioritize the rendezvous and its preparation over unrelated pickups.
    if ctx.mode=="dungeon" then
        local run={}
        for _,s in ipairs(quests) do
            local q=self:QuestInfo(s.questID)
            if q and q.dungeon or s.questID==92432 or s.questID==93680 then
                run[#run+1]=s; s.prep=true
            end
        end
        for _,s in ipairs(steps) do if s.kind=="dungeon" then run[#run+1]=s end end
        for _,s in ipairs(steps) do if s.kind~="dungeon" then run[#run+1]=s end end
        for _,s in ipairs(quests) do if not s.prep then run[#run+1]=s end end
        return run
    end
    -- Lead with nearby work. Preserve the authored stop order in explorer mode.
    local at=ctx.mode=="explore" and #steps or 0
    if ctx.mode~="explore" then
        while steps[at+1] and steps[at+1].kind=="travel" and steps[at+1].map~=ctx.map do at=at+1 end
    end
    local result={}
    for i=1,at do result[#result+1]=steps[i] end
    for _,s in ipairs(quests) do result[#result+1]=s end
    for i=at+1,#steps do result[#result+1]=steps[i] end
    return result
end
