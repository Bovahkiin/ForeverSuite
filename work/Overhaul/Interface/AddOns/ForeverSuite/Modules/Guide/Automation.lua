local _,FS=...
local G=FS.Guide
-- This table lives in SavedVariablesPerCharacter, never a shared preset.
local options={
    {"arrive","Advance on arrival","Check off a travel stop once you reach it.",true},
    {"chains","Find missing prerequisites","Look back through quest chains to find an available pickup.",true},
    {"carry","Keep ready turn-ins","Keep completed objectives visible after a level or zone change.",true},
    {"resume","Resume after dungeons","Leave a pinned chapter and rejoin your level route on exit."},
    {"pin","Automatic waypoints","Follow the current step with FS2. Your own pins take priority."},
    {"compact","Start in step view","Restore an open guide as a small card when you log in."},
    {"focus","Follow accepted quests","Switch to the new objective when you take a guide quest.",true},
    {"track","Watch the active quest","Temporarily add this quest to the tracker if there is room."},
    {"gossip","Choose the quest at the NPC","Open the matching quest when you speak to its quest giver."},
    {"accept","Accept guide quests","Accept the selected quest when its offer opens."},
    {"turnin","Turn in free quests","Stop at reward choices, item hand-ins and payments."},
    {"chapter","Include other open steps","Also accept and turn in other open guide quests in this chapter."},
}
function G:AutomationSettings(db)
    if type(db.auto)~="table" then db.auto={} end
    for _,v in ipairs(options) do
        if type(db.auto[v[1]])~="boolean" then db.auto[v[1]]=v[4]==true end
    end
    db.auto.paused=db.auto.paused==true
end
function G:Auto(key)
    local prefs=self.db and self.db.auto
    return prefs and not prefs.paused and prefs[key]==true
end

-- Walk only the missing edges of the selected authored chain. Shared and
-- cyclic prerequisites must never lead to an unbounded search.
function G:Prerequisite(ctx,id)
    local visited,budget={},36
    local function search(current,depth)
        if depth>8 or budget==0 or visited[current] then return end
        visited[current]=true; budget=budget-1
        local q=self:QuestInfo(current)
        if not q or q.daily or q.dungeon and ctx.mode~="dungeon" or self:Completed(ctx,current) then return end
        if current~=id and ctx.byID[current] then return current end
        if not self:Eligible(ctx,current) then return end
        if current~=id and self:Available(ctx,current) then
            if q.map and (not q.level or q.level<=ctx.level+3) then return current end
            return
        end
        for n in q.all:gmatch("%d+") do
            local prior=search(tonumber(n),depth+1)
            if prior then return prior end
        end
        for n in q.any:gmatch("%d+") do if self:Completed(ctx,tonumber(n)) then return end end
        for n in q.any:gmatch("%d+") do
            local prior=search(tonumber(n),depth+1)
            if prior then return prior end
        end
    end
    return search(id,0)
end

function G:FocusAccepted(ctx,steps)
    local id=self.accepted
    if not id then return end
    self.accepted=nil
    if not self:Auto("focus") or not ctx.byID[id] then return end
    for _,step in ipairs(steps) do
        if step.questID==id and not step.done then
            local key=ctx.chapter.id.."/"..step.key
            local skipped=ctx.db.skip[ctx.scope][key]
            if not skipped or skipped=="Accept" then ctx.db.focus[ctx.scope]=key end
            return
        end
    end
end
function G:PauseAutomation(pause)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    local db=self:Settings()
    db.auto.paused=pause==true
    if not self.active then return end
    if pause then
        self.accepted=nil
        self:StopDialogue(); self:StopNavigation(); self:StopTracking()
    end
    self:Refresh()
    self:DrawAutomation()
end

function G:DrawAutomation()
    local frame=self.automation
    if not frame or not frame:IsShown() then return end
    local auto=self.db.auto
    for _,v in ipairs(options) do
        local r=frame.rows[v[1]]
        r.check:SetChecked(auto[v[1]])
        r:SetAlpha(auto.paused and .55 or 1)
    end
    local notice
    for _,action in ipairs({"accept","turnin","gossip"}) do
        if auto[action] then
            notice=self:DialogueBlock(action)
            if notice then break end
        end
    end
    frame.pause.caption:SetText(auto.paused and "Resume" or "Pause all")
    frame.status:SetText(auto.paused and "Automation paused. Quest progress is still recorded." or notice or
        "Hold Shift to handle the conversation yourself. FS2 never abandons a quest or chooses a reward.")
end
function G:ShowAutomation()
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat); return end
    if not self.active or self.db.compact then self:Open(nil,false) end
    if not self.automation then
        local p,paper,muted,_,gold,accent,box,line,art,icon,text,button=FS:GuideWidgets()
        local f=box(self.planner,1,1,1046,660,p.surface)
        self.automation=f
        f.rows={}; f:EnableMouse(true); f:EnableMouseWheel(true); f:SetFrameLevel(self.planner:GetFrameLevel()+30)
        art(f,1,1,1044,85,.58); line(f,1,1,3,85,accent)
        icon(f,"Seal",18,13,58)
        text(f,"Guide automation",90,10,520,36,24,paper,FS.displayFont)
        text(f,"Saved for this character    /    Active while the guide is open",91,46,591,24,13,gold,FS.boldFont)
        f.pause=button(f,"Pause all",698,23,142,38,function() self:PauseAutomation(not self.db.auto.paused) end)
        f.back=button(f,"Back to planner",850,23,174,38,function() f:Hide() end,true)
        text(f,"Route & travel",22,96,460,30,17,paper,FS.boldFont)
        text(f,"Quest tracker & dialogue",534,96,475,30,17,paper,FS.boldFont)
        for i,v in ipairs(options) do
            local key=v[1]
            local x,y=i<=6 and 20 or 532,134+((i-1)%6)*75
            local function change()
                if InCombatLockdown() then self:DrawAutomation(); return end
                local auto=self.db.auto
                auto[key]=not auto[key]
                if key=="pin" and not auto.pin then self:StopNavigation() end
                if key=="track" and not auto.track then self:StopTracking() end
                if key=="gossip" or key=="accept" or key=="turnin" or key=="chapter" then self:StopDialogue() end
                self:Refresh()
                self:DrawAutomation()
            end
            local r=button(f,nil,x,y,494,69,change)
            f.rows[key]=r
            text(r,v[2],14,5,414,23,14,paper,FS.boldFont)
            text(r,v[3],14,27,408,36,12,muted)
            local b=CreateFrame("CheckButton",nil,r)
            r.check=b
            FS.Eclipse:StyleCheck(b)
            b:SetPoint("RIGHT",-16,0)
            b:RegisterForClicks("LeftButtonDown")
            b:SetScript("OnClick",change)
        end
        line(f,21,594,1004,1,p.border)
        icon(f,"Shield",26,607,30)
        f.status=text(f,"",70,601,943,45,13,gold,FS.boldFont)
    end
    self.planner.confirm:Hide()
    self.automation:Show(); self:DrawAutomation()
    return self.automation
end
