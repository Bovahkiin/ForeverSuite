local _,FS=...
local G,T=FS.Guide,FS.Tools
local Q=FS.modules.Quests
local frame=CreateFrame("Frame")
G.trackingEvents=frame
local id,owned,visible,attempted,changing,deferred
local dismissed={}
local dungeon

-- Check the actual instance type, independent of party membership and map IDs.
-- An unavailable API during a loading screen is not evidence of an exit.
function G:LeftDungeon(ctx)
    local _,kind=T:Call(IsInInstance)
    if not kind then _,kind=T:Call(GetInstanceInfo) end
    if not kind or kind=="" then return false end
    local left=dungeon==ctx.db and kind=="none"
    dungeon=kind=="party" and ctx.db or nil
    return left
end

local function enabled()
    local compat=FS.Compatibility
    local state=compat.conflictIndex and compat.conflictIndex.tracker
    return Q and FS:IsModuleEnabled("Quests") and Q:TrackerEnabled()
        and not (state and (state.pending or state.paused or state.reload or state.active and state.active~="ForeverSuite"))
end

-- GetQuestWatchType returns nil when unwatched. Preserve the distinction
-- between that result and an API failure or unreadable value.
local function watchType()
    local ok,value=pcall(C_QuestLog and C_QuestLog.GetQuestWatchType,id)
    if not ok or not FS.HUD:Safe(value) then return false end
    if value==nil or value==0 or value==1 then return value end
    return false
end
local function superQuest()
    if not C_SuperTrack then return nil end
    local ok,value=pcall(C_SuperTrack.GetSuperTrackedQuestID)
    if not ok or not FS.HUD:Safe(value) or value~=nil and not T:Number(value) then return false end
    return value
end
local function claimed()
    local super=superQuest()
    return super==false or super==id or Q.focusID==id
end

-- A separate sort preference for the FS2 tracker. Never set Q.focusID,
-- change super-tracking, or touch a map target.
function G:TrackedQuest()
    if not visible or deferred or Q.focusID or not enabled() then return end
    local super=superQuest()
    if super==nil or super==0 or super==id then return id end
end

local function release()
    local previous=owned
    owned,visible,attempted=nil,nil,nil
    if previous and watchType()==previous and not claimed() then
        changing="remove"
        T:Call(C_QuestLog and C_QuestLog.RemoveQuestWatch,id)
        changing=nil
    end
    id=nil
end

local function dismiss()
    dismissed[id]=true
    owned,visible=nil,nil
end

frame:SetScript("OnEvent",function(_,event,questID,added)
    if event=="PLAYER_REGEN_ENABLED" then
        if deferred then G:StopTracking() end
        return
    end
    if not id or changing=="remove" then return end
    if event=="SUPER_TRACKING_CHANGED" then
        if claimed() then owned=nil end
        return
    end
    -- Watch-list events are synchronous on Forever. A manual removal wins,
    -- even if the player immediately tracks the same quest again.
    if not T:Number(questID) or not FS.HUD:Safe(added) then
        dismiss()
    elseif questID==id then
        if added~=true then dismiss()
        elseif changing~="add" then owned=nil; visible=true; dismissed[id]=nil end
    elseif added==false and not visible then
        attempted=nil -- a slot may have opened
    end
end)

function G:StopTracking()
    if not self.active then dungeon=nil end
    if changing or not id then return end
    if owned and InCombatLockdown() then
        deferred=true
        FS:SetClientEventEnabled(frame,"PLAYER_REGEN_ENABLED",true)
        return
    end
    release()
    deferred=nil
    FS:SetClientEventEnabled(frame,"PLAYER_REGEN_ENABLED",false)
    FS:SetClientEventEnabled(frame,"QUEST_WATCH_LIST_CHANGED",false)
    FS:SetClientEventEnabled(frame,"SUPER_TRACKING_CHANGED",false)
end

function G:UpdateTracking(ctx,step)
    if changing then return end
    local auto=ctx.db.auto
    local nextID=step and step.questID
    local api=C_QuestLog
    for quest in pairs(dismissed) do if not ctx.byID[quest] then dismissed[quest]=nil end end
    if not auto or auto.track~=true or auto.paused or not T:Number(nextID) or nextID<=0 or nextID%1~=0
        or not ctx.byID[nextID] or step.review or step.finished or step.later or not enabled()
        or not api or not api.GetQuestWatchType or not api.RemoveQuestWatch or not api.AddQuestWatch then
        self:StopTracking()
        return
    end
    if InCombatLockdown() then return end
    if deferred then
        deferred=nil
        FS:SetClientEventEnabled(frame,"PLAYER_REGEN_ENABLED",false)
    end
    if id~=nextID then
        if id then release()
        else
            if not FS:RegisterClientEvent(frame,"QUEST_WATCH_LIST_CHANGED") then return end
            FS:SetClientEventEnabled(frame,"SUPER_TRACKING_CHANGED",true)
        end
        id=nextID
    end
    local current=watchType()
    if current==false then owned=nil; return end
    if current then
        if owned and (owned~=current or claimed()) then owned=nil end
        visible=true; dismissed[id]=nil
        return
    end
    if visible then dismiss() end
    if attempted or dismissed[id] then return end
    if api.IsOnQuest and T:Call(api.IsOnQuest,id)~=true then return end
    if api.GetLogIndexForQuestID then
        local index=T:Call(api.GetLogIndexForQuestID,id)
        if not T:Number(index) or index<1 then return end
    end
    local limit=_G.MAX_WATCHABLE_QUESTS
    if T:Number(limit) then
        local count=T:Call(api.GetNumQuestWatches or _G.GetNumQuestWatches)
        if not T:Number(count) or count>=limit then return end
    end
    attempted,changing=true,"add"
    local added=T:Call(api.AddQuestWatch,id)
    changing=nil
    current=watchType()
    if current and not dismissed[id] then
        visible=true
        if added==true and not claimed() then owned=current end
    end
end
