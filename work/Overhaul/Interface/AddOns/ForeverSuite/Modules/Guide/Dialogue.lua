local _,FS=...
local G,T,C=FS.Guide,FS.Tools,FS.Compatibility
local actions={QUEST_DETAIL="accept",QUEST_PROGRESS="turnin",QUEST_COMPLETE="turnin",GOSSIP_SHOW="gossip",QUEST_GREETING="gossip"}

-- The global Quests handler must yield even when a guide action is paused,
-- outside its scope or left to the player. Event subscriber order is undefined.
function G:OwnsDialogue(event)
    local mode=actions[event]
    local auto=self.active and self.db and self.db.auto
    return mode~=nil and type(auto)=="table" and auto[mode]==true
end
local function released(fn)
    if type(fn)~="function" then return false end
    local ok,v=pcall(fn)
    return ok and FS.HUD:Safe(v) and not v
end
local function conflict(action)
    return C.featureOff[action] or C.featureReload[action] or C:ExternalAutomationActive(action)
end
-- Read the active Ace profile. The saved defaults alone do not tell us
-- which profile is controlling this character or whether the guide is hidden.
local function rxpBusy(action)
    local ace=LibStub and LibStub("AceAddon-3.0",true)
    local addon=ace and ace:GetAddon("RXPGuides",true)
    if not addon then return true end
    if addon.isHidden==true then return false end
    local p=addon.settings and addon.settings.profile
    if type(p)~="table" then return true end
    -- RXP quest automation also handles both kinds of quest list.
    return p.enableQuestAutomation~=false or action=="gossip" and p.enableGossipAutomation~=false
end
function G:DialogueBlock(action)
    if self.db and self.db.auto and self.db.auto.paused then return "Guide automation is paused." end
    if not released(InCombatLockdown) then return "Unavailable during combat." end
    if not released(IsShiftKeyDown) then return "Hold Shift for manual interaction." end
    if not FS:IsModuleEnabled("Quests") then return "Enable the Quests module." end
    if C:Loaded("RXPGuides") and T:Call(rxpBusy,action)~=false then
        return "RestedXP may handle this action. FS2 will wait."
    end
    if C:Loaded("ZygorGuidesViewer") or C:Loaded("ZygorGuidesViewerClassic") then
        return "Zygor is loaded. FS2 will leave NPC interaction to you."
    end
    if action~="gossip" and conflict(action) then return "Another addon handles this quest action." end
    if not C_QuestLog or type(C_QuestLog.IsOnQuest)~="function" or type(_G.GetQuestID)~="function"
        or action=="accept" and type(_G.AcceptQuest)~="function"
        or action=="turnin" and (type(_G.CompleteQuest)~="function" or type(_G.GetQuestReward)~="function") then
        return "Quest interaction is unavailable."
    end
end
local function valid(id)
    return T:Number(id) and id>0 and id%1==0
end
local function npc()
    local guid=T:Text(T:Call(_G.UnitGUID,"npc"))
    if guid:match("^Creature%-") or guid:match("^Vehicle%-") then return guid end
end
local function open(step,id)
    return step and step.questID==id and not step.finished and not step.done and not step.later and not step.review and not step.unverified
end
local function inScope(ctx,id,chapter)
    if not valid(id) then return end
    if open(ctx.step,id) then return ctx.step end
    if chapter and not (ctx.step and ctx.step.questID==id) then
        for _,s in ipairs(ctx.steps or {}) do if open(s,id) then return s end end
    end
end
local function eligible(ctx,step,mode)
    local id=step.questID
    local row=ctx.byID and ctx.byID[id] or step.row
    local active=T:Call(C_QuestLog.IsOnQuest,id)
    if mode=="turnin" then
        return active==true and row and row.complete==true and T:Call(C_QuestLog.IsComplete,id)==true
    end
    if active~=false or row or ctx.full or T:Call(C_QuestLog.IsQuestFlaggedCompleted,id)==true then return false end
    local _,used=T:Call(C_QuestLog.GetNumQuestLogEntries)
    local limit=T:Call(C_QuestLog.GetMaxNumQuestsCanAccept)
    return not (T:Number(limit) and T:Number(used) and used>=limit)
end

-- GossipFrameShared uses quest IDs. The older greeting panel uses list
-- positions, so resolve its independent ID first and never match by title.
local function gossip(id)
    local api=_G.C_GossipInfo
    if not api then return end
    local active,available=T:Call(api.GetActiveQuests),T:Call(api.GetAvailableQuests)
    if type(active)~="table" or type(available)~="table" then return end
    local mode,fn
    for _,list in ipairs({active,available}) do
        for _,q in ipairs(list) do
            if type(q)~="table" or not FS.HUD:Safe(q) or not valid(q.questID) then return end
            if q.questID==id then
                if mode or not FS.HUD:Safe(q.isIgnored) or q.isIgnored then return end
                if list==active then
                    if not FS.HUD:Safe(q.isComplete) or q.isComplete~=true then return end
                    mode,fn="turnin",api.SelectActiveQuest
                else
                    mode,fn="accept",api.SelectAvailableQuest
                end
            end
        end
    end
    return mode,fn,id
end
local function greeting(id)
    local active,available=T:Call(_G.GetNumActiveQuests),T:Call(_G.GetNumAvailableQuests)
    if not T:Number(active) or not T:Number(available) or active<0 or available<0 or active+available>200 then return end
    local mode,fn,index
    for i=1,active do
        local key=T:Call(_G.GetActiveQuestID,i)
        if not valid(key) then return end
        if key==id then
            local _,ready=T:Call(_G.GetActiveTitle,i)
            if mode or ready~=true then return end
            mode,fn,index="turnin",_G.SelectActiveQuest,i
        end
    end
    for i=1,available do
        local _,_,_,_,key=T:Call(_G.GetAvailableQuestInfo,i)
        if not valid(key) then return end
        if key==id then
            if mode then return end
            mode,fn,index="accept",_G.SelectAvailableQuest,i
        end
    end
    return mode,fn,index
end

local function freeTurnIn()
    -- Treat required items as a cost too. Never press a confirmation dialog.
    if T:Call(_G.GetNumQuestChoices)~=0 or T:Call(_G.GetQuestMoneyToGet)~=0 or T:Call(_G.GetNumQuestItems)~=0 then return false end
    if _G.GetNumQuestCurrencies then return T:Call(_G.GetNumQuestCurrencies)==0 end
    local fn=_G.C_QuestOffer and _G.C_QuestOffer.GetQuestRequiredCurrencyInfo
    if type(fn)~="function" then return false end
    local ok,required=pcall(fn,1)
    return ok and FS.HUD:Safe(required) and required==nil
end

function G:StopDialogue()
    self.dialogue,self.manualReward=nil,nil
end
function G:DialogueEvent(event,itemID)
    local state=self.dialogue
    if event=="QUEST_FINISHED" or event=="QUEST_TURNED_IN" then self:StopDialogue(); return end
    if event=="GOSSIP_CLOSED" then
        -- WoW may close the list before showing the selected offer.
        if state then state.closed=true end
        return
    end
    if not self:OwnsDialogue(event) or not self.ctx then return end
    local mode,ctx=actions[event],self.ctx
    -- If the player handled Progress, leave the final click to them even
    -- when the reward panel no longer reports the original payment.
    if event=="QUEST_PROGRESS" and not (state and state.QUEST_PROGRESS) then self.manualReward=true end
    if event=="QUEST_COMPLETE" and self.manualReward then return end
    if self:DialogueBlock(mode) then return end
    local guid=npc()
    if not guid then return end
    if state and state.guid~=guid then self.dialogue=nil; state=nil end

    local id,fn,arg
    if mode=="gossip" then
        if state and not state.closed then return end
        id=ctx.step and ctx.step.questID
        local step=inScope(ctx,id,false)
        if not step then return end
        if event=="GOSSIP_SHOW" then mode,fn,arg=gossip(id) else mode,fn,arg=greeting(id) end
        if not mode or conflict(mode) or not eligible(ctx,step,mode) then return end
        state={guid=guid,id=id,mode=mode}
    else
        id=T:Call(_G.GetQuestID)
        local step=inScope(ctx,id,self.db.auto.chapter==true)
        if not step or state and (state.id~=id or state.mode~=mode or state[event]) then return end
        if not eligible(ctx,step,mode) then return end
        if mode=="accept" then
            -- QUEST_DETAIL's first argument identifies item-started offers.
            if not FS.HUD:Safe(itemID) or itemID and itemID~=0 then return end
            if _G.QuestGetAutoAccept and not released(_G.QuestGetAutoAccept) then return end
            if _G.QuestIsFromAdventureMap and not released(_G.QuestIsFromAdventureMap) then return end
            if _G.QuestIsFromAreaTrigger and not released(_G.QuestIsFromAreaTrigger) then return end
            fn=_G.AcceptQuest
        else
            if not freeTurnIn() then return end
            if event=="QUEST_PROGRESS" then
                if T:Call(_G.IsQuestCompletable)~=true then return end
                fn=_G.CompleteQuest
            else
                fn,arg=_G.GetQuestReward,0
            end
        end
        if T:Call(_G.GetQuestID)~=id then return end
        state=state or {guid=guid,id=id,mode=mode}
    end
    if type(fn)~="function" or npc()~=guid then return end
    -- Reserve this transition before calling WoW: the next event can be synchronous.
    self.dialogue=state
    state[event]=true
    if event=="QUEST_PROGRESS" then self.manualReward=nil end
    if arg~=nil then return pcall(fn,arg) end
    return pcall(fn)
end
