local _,FS=...
local T=FS.Tools
local Q=T:Module("Quests","quests",FS.L.M_QUESTS_QUESTS,FS.L.M_QUESTS_FOLLOW_QUEST_OBJECTIVES_AUTOMATIC_DIALOGUE_IS,{tracker=true,accept=false,turnIn=false,minimap=true,worldMap=true,nearby=true,hideComplete=false,collapsed={}},{"QUEST_LOG_UPDATE","QUEST_DETAIL","QUEST_PROGRESS","QUEST_COMPLETE","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","ZONE_CHANGED_NEW_AREA","QUEST_POI_UPDATE","QUEST_WATCH_UPDATE","SUPER_TRACKING_CHANGED"})
Q.options={{key="tracker",label=FS.L.M_QUESTS_SHOW_QUEST_TRACKER},{key="minimap",label=FS.L.M_QUESTS_QUEST_ICONS_ON_MINIMAP},{key="worldMap",label=FS.L.M_QUESTS_QUEST_ICONS_ON_WORLD_MAP},{key="nearby",label=FS.L.M_QUESTS_NEAREST_QUESTS_FIRST},{key="hideComplete",label=FS.L.M_QUESTS_HIDE_COMPLETED_QUESTS_IN_TRACKER},{key="accept",label=FS.L.M_QUESTS_AUTO_ACCEPT_QUESTS},{key="turnIn",label=FS.L.M_QUESTS_AUTO_TURN_IN_WITHOUT_REWARD_CHOICES}}
local function questDistance(id)
    local distance=id and T:Call(C_QuestLog and C_QuestLog.GetDistanceSqToQuest,id)
    return T:Number(distance) and distance>=0 and math.sqrt(distance) or nil
end
function Q:ReadLog()
    local rows,byID,section={},{},""
    local count,used=T:Call(C_QuestLog and C_QuestLog.GetNumQuestLogEntries)
    if not T:Number(count) then count,used=T:Call(GetNumQuestLogEntries) end
    for i=1,T:Number(count) and count or 0 do
        local info=T:Call(C_QuestLog and C_QuestLog.GetInfo,i)
        if not info and GetQuestLogTitle then
            local title,level,_,header,_,complete,_,id=T:Call(GetQuestLogTitle,i)
            info=title and {title=title,level=level,isHeader=header,isComplete=complete==1,questID=id}
        end
        if type(info)=="table" and FS.HUD:Safe(info.isHeader) and info.isHeader then section=T:Text(info.title) end
        if type(info)=="table" and FS.HUD:Safe(info.isHeader) and FS.HUD:Safe(info.isHidden) and not info.isHeader and not info.isHidden and T:Text(info.title)~="" then
            local id=T:Number(info.questID) and info.questID or nil
            local objectives=id and T:Call(C_QuestLog and C_QuestLog.GetQuestObjectives,id)
            local parts, details={},{}
            if type(objectives)=="table" then for _,o in ipairs(objectives) do if type(o)=="table" and FS.HUD:Safe(o) and T:Text(o.text)~="" then
                parts[#parts+1]=o.text
                details[#details+1]={text=o.text,done=FS.HUD:Safe(o.finished) and o.finished==true,
                    have=T:Number(o.numFulfilled) and o.numFulfilled or nil,need=T:Number(o.numRequired) and o.numRequired or nil,kind=T:Text(o.type)}
            end end
            elseif GetNumQuestLeaderBoards then
                for j=1,(T:Call(GetNumQuestLeaderBoards,i) or 0) do local text,kind,done=T:Call(GetQuestLogLeaderBoard,j,i); if T:Text(text)~="" then parts[#parts+1]=text; details[#details+1]={text=text,kind=T:Text(kind),done=done==true} end end
            end
            local ready=id and T:Call(C_QuestLog and C_QuestLog.IsComplete,id)
            local complete=ready==true or (FS.HUD:Safe(info.isComplete) and info.isComplete==true)
            local row={id=id,index=i,section=section,title=info.title,objectives=parts,details=details,complete=complete,
                frequency=T:Number(info.frequency) and info.frequency or nil,level=T:Number(info.level) and info.level or nil,
                suggestedGroup=T:Number(info.suggestedGroup) and info.suggestedGroup or nil,
                distance=questDistance(id),text=(complete and FS.L.M_QUESTS_READY or "")..info.title..(#parts>0 and " - "..table.concat(parts,"; ") or "")}
            rows[#rows+1]=row
            if T:Number(row.id) then byID[row.id]=row end
        end
    end
    return rows,byID,T:Number(count),T:Number(used) and used or nil
end
function Q:Build()
    self.rows,self.byID=self:ReadLog()
    self.navigationSnapshot=nil
    self.logReadAt=GetTime()
    self.pinLocations=nil
    self.status=#self.rows..FS.L.M_QUESTS_QUESTS_IN_YOUR_LOG_SELECT_A
end
function Q:OnSelect(row)
    if not row or InCombatLockdown() then return end
    if row.id and FS.GamePanels:Show("QuestLog",row.id) then return end
    if QuestMapFrame_OpenToQuestDetails and row.id then T:Call(QuestMapFrame_OpenToQuestDetails,row.id)
    elseif QuestLog_SetSelection then T:Call(QuestLog_SetSelection,row.index); T:Call(ToggleQuestLog) end
end
-- The tracker, map pins and open quest list share a single log snapshot.
-- Do not let the generic tool window read the entire log a second time.
function Q:RefreshOnEvent() return false end
Q.noWindowTick=true
function Q:WantsTick()
    local data=self:Data()
    return self:TrackerEnabled() or data.minimap or data.worldMap or (self.window and self.window:IsShown())
end
function Q:WantsEvent(event,shown)
    if event=="QUEST_DETAIL" then return self:Data().accept and not FS.Compatibility.featureOff.accept end
    if event=="QUEST_PROGRESS" or event=="QUEST_COMPLETE" then
        return self:Data().turnIn and not FS.Compatibility.featureOff.turnin
    end
    return shown or self:WantsTick()
end
local function refreshLog()
    local party,map=Q.partyDirty,FS.modules.Map
    local navigate=Q.navigationDirty and map:UsesQuestLog()
    Q.logQueued,Q.partyDirty,Q.navigationDirty=nil,nil,nil
    if not FS:IsModuleEnabled("Quests") then return end
    if Q:WantsTick() then
        Q:Apply()
        if Q.window and Q.window:IsShown() then Q:Render() end
        Q:NativeTracker()
        if party then Q:PartyChanges() end
    elseif navigate then Q:Build() end
    if navigate then map:UpdateNavigation(true) end
end
local function flushLog()
    if Q.logQueued then refreshLog() end
end
-- Map and tracker events may arrive in either order. Share one read even
-- when the tracker is hidden but automatic quest waypoints are enabled.
function Q:QueueLog(event,navigate)
    if event=="QUEST_POI_UPDATE" then self.routePlan=nil end
    if event=="QUEST_LOG_UPDATE" or event=="QUEST_WATCH_UPDATE" then self.partyDirty=true end
    if navigate then self.navigationDirty=true end
    if not self.logQueued then
        self.logQueued=true
        C_Timer.After(.08,flushLog)
    end
end
function Q:Event(event)
    if event=="ZONE_CHANGED_NEW_AREA" or event=="PLAYER_ENTERING_WORLD" then
        self.routePlan=nil
    end
    if (event=="QUEST_DETAIL" or event=="QUEST_PROGRESS" or event=="QUEST_COMPLETE") and not FS.Guide:OwnsDialogue(event) then
        if InCombatLockdown() or (IsShiftKeyDown and IsShiftKeyDown()) then return end
        local off=FS.Compatibility.featureOff
        if event=="QUEST_DETAIL" and self:Data().accept and not off.accept then T:Call(AcceptQuest)
        elseif event=="QUEST_PROGRESS" and self:Data().turnIn and not off.turnin and T:Call(IsQuestCompletable) then T:Call(CompleteQuest)
        elseif event=="QUEST_COMPLETE" and self:Data().turnIn and not off.turnin then
            local choices=T:Call(GetNumQuestChoices)
            -- A reward choice is always left to the player.
            if choices==0 then T:Call(GetQuestReward,0) end
        end
    end
    -- One objective can trigger several watch, POI and log notifications.
    -- Dialogue actions above and world/combat transitions remain immediate.
    if event=="QUEST_LOG_UPDATE" or event=="QUEST_WATCH_UPDATE" or event=="QUEST_POI_UPDATE" or event=="SUPER_TRACKING_CHANGED" then
        return self:QueueLog(event)
    end
    refreshLog()
end
function Q:TrackerEnabled()
    return self:Data().tracker and not FS.Compatibility.featureOff.tracker
end
function Q:Apply()
    if self:WantsTick() then self:Build() end
    self:UpdateTracker(true); self:UpdateQuestPins()
end
function Q:NativeTracker()
    if InCombatLockdown() then return end
    self.nativeTrackers=self.nativeTrackers or {}
    local hide=FS:IsModuleEnabled(self.name) and self:TrackerEnabled()
    for _,name in ipairs({"ObjectiveTrackerFrame","QuestWatchFrame"}) do
        local f=_G[name]
        if f and not (f.IsForbidden and f:IsForbidden()) then
            local state=self.nativeTrackers[f]
            if hide or state and state.hidden then
                local alpha=T:Call(f.GetAlpha,f)
                if T:Number(alpha) then
                    if not state then
                        state={}; self.nativeTrackers[f]=state
                        hooksecurefunc(f,"SetAlpha",function(frame,value)
                            if state.hidden and T:Number(value) and value~=0 and FS:IsModuleEnabled(self.name)
                                and self:TrackerEnabled() and not (frame.IsForbidden and frame:IsForbidden()) then
                                frame:SetAlpha(0)
                            end
                        end)
                    end
                    -- Every takeover starts from the current tracker, including
                    -- changes made by another addon while FS2 was switched off.
                    if hide and not state.hidden then state.alpha=alpha end
                    state.hidden=hide
                    if hide and alpha~=0 then f:SetAlpha(0)
                    elseif not hide and alpha==0 and state.alpha~=0 then f:SetAlpha(state.alpha) end
                    FS.modules.Character:NativeMouse(f,hide)
                end
            end
        end
    end
end
function Q:Normalize()
    local db=self:Data(); db.collapsed=type(db.collapsed)=="table" and db.collapsed or {}
    for id,value in pairs(db.collapsed) do if not T:Number(id) or type(value)~="boolean" then db.collapsed[id]=nil end end
end
function Q:LogStale()
    local now=GetTime()
    return not self.logReadAt or now<self.logReadAt or now-self.logReadAt>=15
end
function Q:Tick()
    if self.logQueued then return end
    local open=self.window and self.window:IsShown()
    local tracking=self:TrackerEnabled()
    local visible=tracking and self.tracker and self.tracker:IsShown()
    local data=self:Data()
    if not (open or visible or data.minimap or data.worldMap) then return end
    -- A slow fallback catches missed client events. Movement alone never
    -- requires rebuilding objective tables, titles and status text.
    local stale=self:LogStale()
    if stale then self:Build()
    elseif visible or (open and data.smartRoute) then
        for _,row in ipairs(self.rows) do row.distance=questDistance(row.id) end
    end
    -- Map may have run the same fallback first. Reconcile the list and pin
    -- timer using that snapshot, including transitions from an empty log.
    local changed=stale or self.navigationSnapshot
    self.navigationSnapshot=nil
    if visible or (changed and tracking) then self:UpdateTracker(true) end
    if open and (changed or data.smartRoute) then self:Render() end
    -- A visible tracker already updates pins on its faster movement timer.
    if changed or not visible then self:UpdateQuestPins() end
end
local base=Q.SettingsChanged
function Q:SettingsChanged()
    self.logQueued,self.partyDirty,self.navigationDirty=nil,nil,nil
    self.logReadAt=nil
    self.trackerSignature=nil; self.routePlan=nil
    base(self)
    self:SyncParty()
    FS.Guide:SyncDailyObserver()
    if self.tracker then FS.Visibility:SetShown("QuestTracker",self.tracker,FS:IsModuleEnabled(self.name) and self:TrackerEnabled()) end
    self:NativeTracker(); self:UpdateQuestPins()
end
Q.actions={{label=FS.L.M_QUESTS_QUEST_LOG,run=function()
    if not FS.GamePanels:Show("QuestLog") then T:Call(ToggleQuestLog) end
end}}
