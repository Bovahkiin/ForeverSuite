local _,FS=...
local P,H,T,B=FS.GamePanels,FS.HUD,FS.Tools,FS.modules.Bags
local function number(n) return T:Number(n) and math.max(0,math.min(200,n)) or 0 end
local function txt(fn,...) return T:Text(T:Call(fn,...)) end
local function npc()
    local name=txt(_G.UnitName,"npc")
    return name~="" and name or "Conversation"
end
local function add(options,kind,id,title,detail,icon,fn)
    if T:Text(title)=="" then return end
    local entry={title=title,detail=detail,icon=icon,fn=fn,id=id,
        key=kind.."/"..tostring(id).."/"..title}
    options[#options+1]=entry
    return entry
end
local function gossip()
    local api=_G.C_GossipInfo
    local a={}
    for _,field in ipairs({{"active",api.GetActiveQuests,api.SelectActiveQuest},{"available",api.GetAvailableQuests,api.SelectAvailableQuest}}) do
        for _,q in ipairs(T:Call(field[2]) or {}) do
            if H:Safe(q) and T:Number(q.questID) then
                local kind=field[1]=="available" and "Available quest" or H:Safe(q.isComplete) and q.isComplete and "Ready to turn in" or "In progress"
                add(a,field[1],q.questID,q.title,kind,field[1]=="available" and 132048 or 134269,field[3])
            end
        end
    end
    for i,option in ipairs(T:Call(api.GetOptions) or {}) do
        if H:Safe(option) and T:Text(option.name)~="" then
            local id=option.gossipOptionID
            local icon=T:Number(option.icon) and option.icon or 134400
            local index=T:Number(option.orderIndex) and option.orderIndex or i
            add(a,"talk",T:Number(id) and id or index,option.name,"Dialogue",icon,
                T:Number(id) and api.SelectOption or api.SelectOptionByIndex)
        end
    end
    return npc(),txt(api.GetText),a
end
local function mode(v)
    local f=_G
    for _,entry in ipairs({{"QuestFrameRewardPanel","QUEST_COMPLETE"},{"QuestFrameProgressPanel","QUEST_PROGRESS"},
        {"QuestFrameDetailPanel","QUEST_DETAIL"},{"QuestFrameGreetingPanel","QUEST_GREETING"}}) do
        local panel=f[entry[1]]
        if panel and T:Call(panel.IsShown,panel) then return entry[2] end
    end
    return v.interactionEvent
end
local function reward(kind,i)
    local name,icon,count,_,_,id=T:Call(_G.GetQuestItemInfo,kind,i)
    if T:Text(name)=="" then
        local c=T:Call(_G.C_QuestOffer and _G.C_QuestOffer.GetQuestRewardCurrencyInfo,kind,i)
        if c and T:Text(c.name)~="" then name,icon,count,id=c.name,c.texture,c.totalRewardAmount,c.currencyID end
    end
    local ready=T:Text(name)~=""
    return ready and name or "Loading reward…",T:Number(icon) and icon or 134400,
        (T:Number(count) and count>1) and " ×"..count or "",T:Number(id) and id or 0,ready
end
local function quest(v)
    local stage=mode(v)
    local a={}
    if stage=="QUEST_GREETING" then
        for i=1,number(T:Call(_G.GetNumActiveQuests)) do
            local name,done=T:Call(_G.GetActiveTitle,i)
            add(a,"active",i,name,done and "Ready to turn in" or "In progress",134269,_G.SelectActiveQuest)
        end
        for i=1,number(T:Call(_G.GetNumAvailableQuests)) do
            add(a,"offer",i,txt(_G.GetAvailableTitle,i),"Available quest",132048,_G.SelectAvailableQuest)
        end
        return npc(),txt(_G.GetGreetingText),a
    end
    local title=txt(_G.GetTitleText)
    local progress=stage=="QUEST_PROGRESS"
    local completing=stage=="QUEST_COMPLETE"
    local body={txt(progress and _G.GetProgressText or completing and _G.GetRewardText or _G.GetQuestText)}
    local id=T:Call(_G.GetQuestID)
    if progress then
        local need=T:Call(_G.GetQuestMoneyToGet)
        if T:Number(need) and need>0 then body[#body+1]="Required payment   "..FS.modules.Vendor:Money(need) end
        for i=1,number(T:Call(_G.GetNumQuestItems)) do
            local item,_,count=reward("required",i)
            body[#body+1]=item..count
        end
        local ready=T:Call(_G.IsQuestCompletable)
        local entry=add(a,"progress",0,ready and "Continue" or "Objectives incomplete",ready and "Review rewards" or "Come back when ready",134269,ready and _G.CompleteQuest or nil)
        entry.noArg=true
    else
        if not completing then
            local objectives=txt(_G.GetObjectiveText)
            if objectives~="" then body[#body+1]="Objectives\n"..objectives end
            local auto=T:Call(_G.QuestGetAutoAccept)
            local action=auto and _G.AcknowledgeAutoAcceptQuest or _G.AcceptQuest
            add(a,"accept",0,auto and "Continue" or "Accept quest",title,132048,action).noArg=true
            if not auto and _G.DeclineQuest then add(a,"decline",0,"Decline","Return to the conversation",132331,_G.DeclineQuest).noArg=true end
        end
        local xp=T:Call(_G.GetRewardXP)
        local cash=T:Call(_G.GetRewardMoney)
        if T:Number(xp) and xp>0 then body[#body+1]=xp.." XP" end
        if T:Number(cash) and cash>0 then body[#body+1]=FS.modules.Vendor:Money(cash) end
        local fixed=number(T:Call(_G.GetNumQuestRewards))
        for i=1,fixed do
            local item,_,count=reward("reward",i)
            body[#body+1]="Reward   "..item..count
        end
        local choices=T:Call(_G.GetNumQuestChoices)
        if choices==0 and completing then
            add(a,"reward",0,"Complete quest","Collect your rewards",134269,_G.GetQuestReward)
        elseif number(choices)>0 then
            for i=1,number(choices) do
                local item,icon,count,identity,ready=reward("choice",i)
                local entry=add(a,"choice"..identity,i,item..count,completing and "Choose this reward" or "Reward preview",icon,
                    completing and ready and _G.GetQuestReward or nil)
                entry.confirm=completing; entry.item="choice"
            end
        end
    end
    return title,table.concat(body,"\n\n"),a,stage.."/"..tostring(id)
end
local function read(v)
    local title,body,items,stage
    if v.name=="Gossip" then title,body,items=gossip() else title,body,items,stage=quest(v) end
    return title,body,items,table.concat({txt(_G.UnitGUID,"npc"),title,stage or "",body},"\031")
end
local function choose(v,button)
    local item=button.entry
    if InCombatLockdown() or not item or not item.fn or not P:HasSession(v.name) or not v:IsShown() then return end
    local _,_,items,stamp=read(v)
    local current=items[button.index]
    if v.stamp~=stamp or not current or item.key~=current.key or not current.fn then v.confirm=nil; v:Render();return end
    if current.confirm and v.confirm~=current.key then v.confirm=current.key; v:Render(); return end
    v.confirm=nil
    local ok,result
    if current.noArg then ok,result=pcall(current.fn) else ok,result=pcall(current.fn,current.id) end
    if not ok or result==false then P:Native(v) end
end
local function build(v,f)
    local c={rows={},offset=0}
    v.dialog=c
    c.title=P:Label(f,"",18,16,413,19,21,true)
    local body=CreateFrame("Frame",nil,f,"BackdropTemplate"); body:SetPoint("TOPLEFT",12,-48); body:SetSize(407,406)
    c.scroll=T:ScrollFrame(body); c.scroll:SetPoint("TOPLEFT",8,-8); c.scroll:SetSize(378,388)
    c.child=CreateFrame("Frame",nil,c.scroll); c.child:SetSize(378,1); c.scroll:SetScrollChild(c.child)
    c.text=P:Label(c.child,"",0,0,374,15,19); c.text:SetWordWrap(true)
    local rule=f:CreateTexture(nil,"ARTWORK"); rule:SetSize(1,438); rule:SetPoint("TOPLEFT",432,-17); c.rule=rule
    for i=1,6 do
        local b=CreateFrame("Button",nil,f,"BackdropTemplate"); B:StorageSkin(b,"button")
        b:SetSize(412,61); b:SetPoint("TOPLEFT",450,-14-(i-1)*67); c.rows[i]=b
        b.image=b:CreateTexture(nil,"ARTWORK"); b.image:SetSize(36,36); b.image:SetPoint("LEFT",10,0)
        b.title=P:Label(b,"",58,4,344,14,15,true); b.title:SetWordWrap(true); b.title:SetHeight(34)
        b.detail=P:Label(b,"",58,39,344,12,13)
        FS.Widgets:ClickOnce(b,function() choose(v,b) end,{noHighlight=true})
        b:SetScript("OnEnter",function()
            local e=b.entry
            if not e then return end
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
            if e.item and GameTooltip.SetQuestItem then T:Call(GameTooltip.SetQuestItem,GameTooltip,e.item,e.id)
            else GameTooltip:AddLine(e.title,1,1,1,true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    local function step(n)
        if InCombatLockdown() then return end
        c.offset=math.max(0,c.offset+n); v.confirm=nil; v:Render()
    end
    c.prev=P:Button(f,"Previous",450,423,110,function() step(-6) end)
    c.next=P:Button(f,"Next",752,423,110,function() step(6) end)
    c.count=P:Label(f,"",564,431,184,13,16,true); c.count:SetJustifyH("CENTER")
    return c
end
local function render(v,f)
    local c=v.dialog or build(v,f)
    local title,body,items,stamp=read(v)
    local p=FS.Themes:Palette()
    local reset=v.stamp~=stamp
    if reset then v.confirm=nil; c.offset=0; v.stamp=stamp end
    c.title:SetText(title); c.title:SetTextColor(unpack(p.accent)); c.rule:SetColorTexture(unpack(p.border))
    v.badge:SetText(npc())
    c.text:SetText(body); c.text:SetHeight(0)
    local h=c.text:GetStringHeight()+10
    c.text:SetHeight(h); c.child:SetHeight(h); T:SyncTextScroll(c.scroll,reset and 0 or nil,c.child)
    if c.offset>=#items then c.offset=0 end
    c.prev:SetEnabled(c.offset>0); c.next:SetEnabled(c.offset+6<#items)
    c.count:SetText(#items==0 and "No choices" or (1+c.offset/6).." / "..math.ceil(#items/6))
    for i,b in ipairs(c.rows) do
        local entry=items[c.offset+i]
        b.entry=entry; b.index=c.offset+i; b:SetShown(entry~=nil)
        if entry then
            local confirm=v.confirm==entry.key
            b.title:SetText(entry.title); b.image:SetTexture(entry.icon)
            b.detail:SetText(confirm and "Click again to claim" or entry.detail)
            b.detail:SetTextColor(unpack(confirm and p.accent or p.secondary))
            b:SetEnabled(entry.fn~=nil); B:StorageHighlight(b,confirm)
        end
    end
end
local function leave(v)
    v.stamp=nil; v.confirm=nil
    if v.dialog then for _,b in ipairs(v.dialog.rows) do b.entry=nil end end
end
P:Register("Gossip",{
    title="Conversation",icon="Chat",available=function() return _G.C_GossipInfo and _G.C_GossipInfo.GetOptions and _G.C_GossipInfo.SelectOption end,
    accept=function() local _,_,a=gossip(); return #a>0 end,
    pages=function() return {{key="talk",title="Dialogue & quests"}} end,
    custom=render,leave=leave,events={"QUEST_LOG_UPDATE","GOSSIP_OPTIONS_REFRESHED"}
})
P:Register("QuestDialog",{
    title="Quest",icon="Quests",owner="Quests",
    available=function() return _G.GetTitleText and _G.GetNumQuestChoices and _G.AcceptQuest end,
    accept=function(_,event)
        local stage=mode({interactionEvent=event})
        return stage~=nil and not T:Call(_G.QuestIsFromAdventureMap) and
            (stage~="QUEST_COMPLETE" or T:Number(T:Call(_G.GetNumQuestChoices)))
    end,
    pages=function(v)
        local caption=({QUEST_COMPLETE="Choose rewards",QUEST_PROGRESS="Progress",QUEST_DETAIL="Quest offer",QUEST_GREETING="Available quests"})[mode(v)]
        return {{key="quest",title=caption or "Quest details"}}
    end,
    custom=render,leave=leave,events={"QUEST_ITEM_UPDATE","QUEST_LOG_UPDATE"}
})
