local _,FS=...
local T=FS.Tools
local L=T:Module("Loot","loot",FS.L.M_LOOT_LOOT,FS.L.M_LOOT_CUSTOMIZE_LOOT_HISTORY_FILTERS_AND_THE,
    {fast=false,styleWindow=true,recordHistory=true,history={},historyLimit=100,historySource="Everyone",showHistory=true,historyQuality="All",showTime=false,newestFirst=true,showRolls=true,rollSort="Ending soon",showRollCount=true,showRollTime=true,autoOpenRolls=false},
    {"LOOT_OPENED","CHAT_MSG_LOOT","START_LOOT_ROLL","CANCEL_LOOT_ROLL","GET_ITEM_INFO_RECEIVED"})
L.options={{key="fast",label=FS.L.M_LOOT_FAST_LOOT},{key="styleWindow",label=FS.L.M_LOOT_STYLE_LOOT_WINDOW},
    {key="recordHistory",label=FS.L.M_LOOT_RECORD_LOOT_HISTORY},{key="historyLimit",label=FS.L.M_LOOT_HISTORY_LIMIT,values={25,50,100,200,500}},
    {key="historySource",label=FS.L.M_LOOT_RECORD_LOOT_FROM,values={"Everyone","You"}},{key="showHistory",label=FS.L.M_LOOT_SHOW_LOOT_HISTORY},
    {key="historyQuality",label=FS.L.M_LOOT_HISTORY_QUALITY,values={"All","Common+","Uncommon+","Rare+","Epic+"}},{key="showTime",label=FS.L.M_LOOT_HISTORY_TIMESTAMPS},
    {key="newestFirst",label=FS.L.M_LOOT_NEWEST_HISTORY_FIRST},{key="showRolls",label=FS.L.M_LOOT_SHOW_ACTIVE_ROLLS},
    {key="rollSort",label=FS.L.M_LOOT_SORT_ACTIVE_ROLLS,values={"Ending soon","Name"}},{key="showRollCount",label=FS.L.M_LOOT_ROLL_ITEM_QUANTITIES},
    {key="showRollTime",label=FS.L.M_LOOT_ROLL_TIME_REMAINING},{key="autoOpenRolls",label=FS.L.M_LOOT_OPEN_HELPER_FOR_NEW_ROLLS}}
L.rolls={}; L.qualities={All=-1,["Common+"]=1,["Uncommon+"]=2,["Rare+"]=3,["Epic+"]=4}
local changed=L.SettingsChanged
function L:SettingsChanged()
    changed(self)
    if self.lastFast~=self:Data().fast then
        self.lastFast=self:Data().fast
        FS.Compatibility:QueueConflictScan()
    end
end
local ownLootFormats={"LOOT_ITEM_SELF","LOOT_ITEM_SELF_MULTIPLE","LOOT_ITEM_PUSHED_SELF","LOOT_ITEM_PUSHED_SELF_MULTIPLE","LOOT_ITEM_CREATED_SELF","LOOT_ITEM_CREATED_SELF_MULTIPLE"}
function L:Normalize()
    local history=self:Data().history
    for i=#history,1,-1 do if type(history[i])~="table" or T:Text(history[i].text)=="" then table.remove(history,i) end end
    while #history>self:Data().historyLimit do table.remove(history) end
end
function L:OwnMessage(message,includeCrafted)
    for _,key in ipairs(ownLootFormats) do
        local format=T:Text(_G[key]); local prefix=format:match("^(.-)%%")
        if prefix and #prefix>0 and message:sub(1,#prefix)==prefix then
            return includeCrafted~=false or not key:find("CREATED",1,true)
        end
    end
    return message:find("^You receive ")~=nil or (includeCrafted~=false and message:find("^You create ")~=nil)
end
function L:ForgetRoll(id)
    self.rolls[id]=nil; if self.selected and self.selected.roll==id then self.selected=nil end
end
function L:StopCapture()
    -- Disabled modules miss roll cancellation events. Never offer an old ID
    -- again when this module is switched back on during the same encounter.
    for id in pairs(self.rolls) do self:ForgetRoll(id) end
    self.clearUntil=nil
end
function L:ExpireRolls(now)
    for id,roll in pairs(self.rolls) do
        if now>=roll.expires then self:ForgetRoll(id) end
    end
end
function L:WantsEvent(event,shown)
    if event=="GET_ITEM_INFO_RECEIVED" then return shown end
    if event=="LOOT_OPENED" then return self:Data().fast and not FS.Compatibility.featureOff.fast end
    -- Loot session totals are independent of the history option. Keep
    -- current rolls so a user opening the window mid-roll sees them.
    return true
end
function L:Event(event,a,b)
    if event=="CHAT_MSG_LOOT" then
        local data=self:Data(); if not data.recordHistory or T:Text(a)=="" or data.historySource=="You" and not self:OwnMessage(a) then return end
        local history=data.history; table.insert(history,1,{text=a,time=T:Call(time) or 0,link=a:match("(|Hitem:.-|h.-|h)")})
        while #history>data.historyLimit do table.remove(history) end
    elseif event=="LOOT_OPENED" and self:Data().fast and not FS.Compatibility.featureOff.fast and not InCombatLockdown() and not (IsShiftKeyDown and IsShiftKeyDown()) then
        if not FS.Compatibility:YieldFishingLoot() then
            for i=(T:Call(GetNumLootItems) or 0),1,-1 do T:Call(LootSlot,i) end
        end
    elseif event=="START_LOOT_ROLL" and T:Number(a) then
        local now=GetTime()
        self:ExpireRolls(now)
        self.rolls[a]={id=a,expires=now+(T:Number(b) and b>0 and b/1000 or 60)}
        if self:Data().showRolls and self:Data().autoOpenRolls and not InCombatLockdown() then self:ShowWindow() end
    elseif event=="CANCEL_LOOT_ROLL" and T:Number(a) then self:ForgetRoll(a) end
end
function L:Build()
    self.rows={}; local data=self:Data(); local active=self.rows; local pending=false
    local now=GetTime()
    self:ExpireRolls(now)
    if not data.showRolls and self.selected and self.selected.roll then self.selected=nil end
    if data.showRolls then
        for id,roll in pairs(self.rolls) do
            local _,name,count,quality,_,need,greed=T:Call(GetLootRollItemInfo,id)
            if T:Text(name)~="" then
                local text=FS.L.M_LOOT_ROLL..name
                if data.showRollCount then text=text.." x"..(T:Number(count) and count or 1) end
                if data.showRollTime then text=text.." - "..math.ceil(roll.expires-now).."s" end
                active[#active+1]={roll=id,name=name,expires=roll.expires,need=need,greed=greed,link=T:Call(GetLootRollItemLink,id),text=text}
            end
        end
        table.sort(active,function(a,b)
            if data.rollSort=="Name" then
                local an,bn=a.name:lower(),b.name:lower()
                if an~=bn then return an<bn end
            end
            if a.expires~=b.expires then return a.expires<b.expires end
            return a.roll<b.roll
        end)
    end
    if data.showHistory then
        local history=data.history; local minimum=self.qualities[data.historyQuality]
        for i=1,#history do
            local row=history[data.newestFirst and i or #history-i+1]; local quality
            if minimum>=0 and T:Text(row.link)~="" then local _,_,q=T:Call(GetItemInfo,row.link); quality=T:Number(q) and q or nil end
            if minimum<0 or quality==nil or quality>=minimum then
                local text=row.text
                if data.showTime and T:Number(row.time) and row.time>0 then local stamp=T:Call(date,"%H:%M",row.time); if T:Text(stamp)~="" then text="["..stamp.."] "..text end end
                self.rows[#self.rows+1]={text=text,link=row.link,time=row.time,history=true}
                if minimum>=0 and quality==nil and row.link then pending=true end
            end
        end
    end
    self.status=pending and FS.L.M_LOOT_UNCACHED_ITEMS_STAY_VISIBLE_UNTIL_THEIR or FS.L.M_LOOT_SELECT_A_ROLL_AND_CHOOSE_NEED
    if #self.rows==0 then self.status=FS.L.M_LOOT_NO_LOOT_ENTRIES_MATCH_YOUR_DISPLAY end
end
function L:Roll(choice)
    local row=self.selected; if not row or not row.roll or not self.rolls[row.roll] then self.status=FS.L.M_LOOT_SELECT_AN_ACTIVE_LOOT_ROLL_FIRST; return end
    if GetTime()>=self.rolls[row.roll].expires then return end
    local _,_,_,_,_,need,greed=T:Call(GetLootRollItemInfo,row.roll)
    if choice==1 and not need or choice==2 and not greed then self.status=FS.L.M_LOOT_THAT_ROLL_CHOICE_IS_NOT_AVAILABLE; return end
    if type(RollOnLoot)~="function" then self.status=FS.L.M_LOOT_LOOT_ROLLING_IS_UNAVAILABLE_IN_THIS; return end
    local ok,accepted=pcall(RollOnLoot,row.roll,choice)
    if ok and accepted~=false then self:ForgetRoll(row.roll) else self.status=FS.L.M_LOOT_THE_GAME_DID_NOT_ACCEPT_THIS end
end
local createSettings=L.CreateSettings
function L:CreateSettings(host)
    local f=createSettings(self,host)
    f.clear=FS.HUD:Button(f,FS.L.M_LOOT_CLEAR_HISTORY,740,-12,132,function()
        if not self.clearUntil or GetTime()>self.clearUntil then self.clearUntil=GetTime()+5; f.clear:SetText(FS.L.M_LOOT_CONFIRM_CLEAR); return end
        self:Data().history={}; self.clearUntil=nil; f.clear:SetText(FS.L.M_LOOT_CLEAR_HISTORY)
        if self.selected and not self.selected.roll then self.selected=nil end; self:Refresh()
    end)
    f:HookScript("OnShow",function() self.clearUntil=nil; f.clear:SetText(FS.L.M_LOOT_CLEAR_HISTORY) end)
    return f
end
L.actions={{label=FS.L.M_LOOT_NEED,run=function(self) self:Roll(1) end},{label=FS.L.M_LOOT_GREED,run=function(self) self:Roll(2) end},{label=FS.L.M_LOOT_PASS,run=function(self) self:Roll(0) end}}
