local _,FS=...
local P,Q,T=FS.GamePanels,FS.modules.Quests,FS.Tools
local art="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local icons={Reputation=art.."Check.png",Quests=art.."Scroll.png",Enemy=art.."Crossed.png",Equipment=art.."Loot.png"}
local pages={
    {key="all",title="All quests",icon="Quests"},
    {key="watched",title="Tracked",icon="Star"},
    {key="ready",title="Ready to turn in",icon="Reputation"},
    {key="manage",title="Manage",icon="Category",summary="Share a quest with your party or review it before abandoning it."},
}
local function read()
    local rows,byID=Q:ReadLog()
    Q.rows,Q.byID,Q.pinLocations=rows,byID,nil
    return rows,byID
end
local function watched(id)
    return T:Number(T:Call(C_QuestLog.GetQuestWatchType,id))
end
local function toggle(row)
    local _,log=read()
    local id=row.id
    if not log[id] then return "This quest is no longer in your log." end
    if watched(id) then
        if not T:Call(C_QuestLog.RemoveQuestWatch,id) then return "Could not stop tracking this quest." end
        local super=_G.C_SuperTrack
        if T:Call(super and super.GetSuperTrackedQuestID)==id then T:Call(super.SetSuperTrackedQuestID,0) end
        if Q.focusID==id then Q.focusID=nil end
        local map=FS.modules.Map
        if map.questID==id and not map.manualTarget then map:ClearNavigation() end
        Q:UpdateTracker(true)
    else
        Q:Track(log[id])
        if not watched(id) then return "Check your quest tracking limit." end
    end
end
local function showMap(row)
    local map=T:Call(C_QuestLog.GetNextWaypoint,row.id)
    if not T:Number(map) then map=T:Call(_G.GetQuestUiMapID,row.id) end
    if not P:Show("WorldMap",{mapID=map,questID=row.id}) then return "The map is unavailable." end
end
local function choose(id)
    local api=C_QuestLog
    if not T:Number(T:Call(api.GetLogIndexForQuestID,id)) then return false end
    T:Call(api.SetSelectedQuest,id)
    return T:Call(api.GetSelectedQuest)==id
end
local function abandon(id)
    local api=C_QuestLog
    if not T:Call(api.CanAbandonQuest,id) or not choose(id) then return false end
    -- The API targets mutable global selection. Validate the pending ID again
    -- after selection hooks and only ever commit the quest the player confirmed.
    if not pcall(api.SetAbandonQuest) or T:Call(api.GetAbandonQuest)~=id then return false end
    return pcall(api.AbandonQuest)
end
local function share(row)
    if not T:Call(_G.IsInGroup) then return "Join a group to share this quest." end
    local v=P.views.QuestLog
    if v.shareID~=row.id or GetTime()>v.shareUntil then
        v.shareID=row.id; v.shareUntil=GetTime()+8
        return "Choose Share again to send this quest to your party."
    end
    v.shareID=nil
    if not T:Call(C_QuestLog.IsPushableQuest,row.id) or not choose(row.id) then return false end
    return pcall(_G.QuestLogPushQuest)
end
local function describe(e)
    local row=e.quest
    local text={}
    local story,objective=T:Call(_G.GetQuestLogQuestText,row.index)
    if T:Text(objective)~="" then text[#text+1]=objective end
    if #row.details>0 then
        local lines={}
        for i,step in ipairs(row.details) do
            lines[i]=(step.done and "|cff65deaaDone|r   " or "•   ")..step.text
        end
        text[#text+1]=table.concat(lines,"\n")
    end
    if row.complete then text[#text+1]="Ready to turn in." end
    if T:Text(story)~="" and story~=objective then text[#text+1]=story end
    local xp=T:Call(_G.GetQuestLogRewardXP,row.id)
    local money=T:Call(_G.GetQuestLogRewardMoney,row.id)
    local rewards={}
    if T:Number(xp) and xp>0 then rewards[#rewards+1]=xp.." XP" end
    if T:Number(money) and money>0 then rewards[#rewards+1]=T:Call(_G.GetCoinTextureString,money) or money.." copper" end
    if #rewards>0 then text[#text+1]=table.concat(rewards,"    ·    ") end
    return #text>0 and table.concat(text,"\n\n") or "No objectives are listed yet."
end
local function rows(v,page)
    local quests=read()
    local hasMap=P:Enabled("WorldMap")
    local result={}
    if v.targetQuest then v.catalog.key=v.targetQuest; v.targetQuest=nil end
    for _,q in ipairs(quests) do
        local id=q.id
        local tracked=id and watched(id)
        if id and id>0 and (page.key~="watched" or tracked) and (page.key~="ready" or q.complete) then
            local sub=q.section~="" and q.section or "Quest #"..id
            if q.complete then sub="Ready  ·  "..sub elseif tracked then sub="Tracked  ·  "..sub end
            local e={name=q.title,key=id,id=id,quest=q,icon=icons[Q:PinIcon(q)],sub=sub,details=describe,
                link=T:Call(_G.GetQuestLink,id),hint=q.distance and math.floor(q.distance).." yards away" or ""}
            if page.key=="manage" then
                local api=C_QuestLog
                if api.SetAbandonQuest and api.GetAbandonQuest and api.AbandonQuest and T:Call(api.CanAbandonQuest,id) then
                    e.action="Abandon"; e.run=function() return abandon(id) end
                    e.confirm="Abandon "..q.title.."? You will lose progress and may lose quest items."
                else e.hint="This quest cannot be abandoned here." end
                if _G.QuestLogPushQuest and T:Call(api.IsPushableQuest,id) then e.extra="Share"; e.second=share end
            else
                e.action=tracked and "Stop tracking" or "Track"; e.run=toggle
                if hasMap then e.extra="Show on map"; e.second=showMap end
            end
            result[#result+1]=e
        end
    end
    return result
end
local options={rows=rows,empty="No quests in this view.",filters={
    {"All areas"},{"Nearby",function(row) return row.quest.distance and row.quest.distance<=1000 end},
    {"In progress",function(row) return not row.quest.complete end},
},badge=function(data) return #data..(#data==1 and " quest" or " quests") end}
P:Register("QuestLog",{
    owner="Quests",title="Quest Log",icon="Quests",summary="Review objectives, track a quest or find it on the map.",
    available=function()
        local a=_G.C_QuestLog
        return not not (a and a.GetInfo and a.GetNumQuestLogEntries and a.GetQuestWatchType and a.AddQuestWatch and a.RemoveQuestWatch)
    end,
    events={"QUEST_LOG_UPDATE","QUEST_WATCH_LIST_CHANGED","QUEST_WATCH_UPDATE","QUEST_DATA_LOAD_RESULT","SUPER_TRACKING_CHANGED"},
    route=function(v,key)
        if T:Number(key) then
            v.targetQuest=key
            if v.catalog then v.catalog.tab=nil end
            return "all"
        end
        return key
    end,
    pages=function() return pages end,
    custom=function(v,host,page) P:Catalog(v,host,page,options) end,
    selectRow=function(v,e)
        if not e or e.id~=v.shareID or v.page.key~="manage" then v.shareID=nil end
    end,
    leave=function(v) v.targetQuest=nil; v.shareID=nil; P:ClearCatalog(v) end,
})
