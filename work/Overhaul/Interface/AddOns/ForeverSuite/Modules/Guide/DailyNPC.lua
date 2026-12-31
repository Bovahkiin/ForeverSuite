local _,FS=...
local G,T=FS.Guide,FS.Tools

local function yes(value)
    return value==true or value==1
end

-- Read the offer before a guide or another handler can select it. No quest
-- selection or acceptance here. One NPC can have both daily and weekly offers.
function G:ObserveOffer(event,itemID)
    local list=event=="GOSSIP_SHOW" or event=="GOSSIP_OPTIONS_REFRESHED"
    local detail=event=="QUEST_DETAIL"
    if not list and not detail and event~="QUEST_GREETING" then return 0 end

    local guid=T:Text(T:Call(_G.UnitGUID,"npc"))
    if guid~="" and not (guid:match("^Creature%-") or guid:match("^Vehicle%-") or guid:match("^GameObject%-")) then return 0 end
    local daily=Enum and Enum.QuestFrequency and Enum.QuestFrequency.Daily or 1
    local weekly=Enum and Enum.QuestFrequency and Enum.QuestFrequency.Weekly or 2
    local count,seen,pos,npc=0
    local function remember(id,title,frequency)
        if not self:ActivityID(id) or seen and seen[id] or not FS.HUD:Safe(frequency) then return end
        local isWeekly=frequency==weekly or self:IsWeekly(self.db or _G.ForeverSuiteGuideDB,id)
        if not isWeekly and frequency~=daily then return end
        if not seen then
            seen,pos={},{}
            -- C_Map cannot locate an NPC. This is the player's position in
            -- interaction range, never a replacement for an exact map marker.
            self:Position(pos)
            npc=T:Text(T:Call(_G.UnitName,"npc"))
        end
        seen[id]=true
        title=T:Text(title)
        if title=="" then title=T:Text(T:Call(C_QuestLog and C_QuestLog.GetTitleForQuestID,id)) end
        local offer={title=title~="" and title or nil,npc=npc~="" and npc or nil,
            map=pos.map,x=pos.x,y=pos.y,approx=true,source="npc"}
        if isWeekly then self:RememberWeekly(id,offer) else self:RememberDaily(id,offer) end
        count=count+1
    end

    if list then
        local offers=T:Call(_G.C_GossipInfo and _G.C_GossipInfo.GetAvailableQuests)
        if type(offers)=="table" then
            for _,q in ipairs(offers) do
                if FS.HUD:Safe(q) and type(q)=="table" then
                    remember(q.questID,q.title,q.frequency)
                end
            end
        end
    elseif detail then
        -- A shared quest, item or remote popup says nothing about a local NPC.
        if guid=="" or not FS.HUD:Safe(itemID) or itemID and itemID~=0 then return 0 end
        if yes(T:Call(_G.QuestIsFromAdventureMap)) or yes(T:Call(_G.QuestIsFromAreaTrigger)) then return 0 end
        local frequency=yes(T:Call(_G.QuestIsWeekly)) and weekly or yes(T:Call(_G.QuestIsDaily)) and daily
        remember(T:Call(_G.GetQuestID),T:Call(_G.GetTitleText),frequency)
    else
        local n=T:Call(_G.GetNumAvailableQuests)
        if not T:Number(n) or n<1 or n>200 or n%1~=0 then return 0 end
        for i=1,n do
            local _,frequency,_,_,id=T:Call(_G.GetAvailableQuestInfo,i)
            remember(id,T:Call(_G.GetAvailableTitle,i),frequency)
        end
    end
    return count
end
