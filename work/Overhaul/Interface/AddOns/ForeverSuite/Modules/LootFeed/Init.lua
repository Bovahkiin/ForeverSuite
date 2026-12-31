local _,FS=...
local T=FS.Tools
local F=T:Module("LootFeed","lootFeed",FS.L.M_LOOTFEED_LOOT_FEED,
    FS.L.M_LOOTFEED_YOUR_LOOT_MONEY_CURRENCIES_REPUTATION_AND,
    {items=true,money=true,currencies=true,reputation=true,skills=true,crafted=true,hideChat=false,
     quality="All",owned=true,prices="Automatic",duration=6,visible=5,width=360,textSize=13,
     growth="Down",interactive=true,showInCombat=true,merge=true,masque=false,dungeonRuns=true},
    {"CHAT_MSG_LOOT","CHAT_MSG_MONEY","CHAT_MSG_CURRENCY","CHAT_MSG_COMBAT_FACTION_CHANGE","CHAT_MSG_SKILL",
     "GET_ITEM_INFO_RECEIVED","BAG_UPDATE_DELAYED","CURRENCY_DISPLAY_UPDATE","UPDATE_FACTION",
     "ZONE_CHANGED_NEW_AREA","LFG_COMPLETION_REWARD","CHALLENGE_MODE_COMPLETED",
     "SKILL_LINES_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","ADDON_LOADED","PLAYER_ENTERING_WORLD","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"})
F.options={
    {key="items",label=FS.L.M_LOOTFEED_ITEMS},{key="money",label=FS.L.M_LOOTFEED_MONEY_LOOTED},
    {key="currencies",label=FS.L.M_LOOTFEED_CURRENCIES},{key="reputation",label=FS.L.M_LOOTFEED_REPUTATION_GAINS},{key="skills",label=FS.L.M_LOOTFEED_PROFESSION_SKILL_UPS},
    {key="crafted",label=FS.L.M_LOOTFEED_INCLUDE_CRAFTED_ITEMS},
    {key="hideChat",label=FS.L.M_LOOTFEED_HIDE_MATCHING_CHAT_MESSAGES,help=FS.L.M_LOOTFEED_ONLY_HIDES_RECOGNIZED_MESSAGES_THAT_THIS},
    {key="quality",label=FS.L.M_LOOTFEED_MINIMUM_ITEM_QUALITY,values={"All","Common+","Uncommon+","Rare+","Epic+"}},
    {key="owned",label=FS.L.M_LOOTFEED_SHOW_CHARACTER_ITEM_COUNT},
    {key="prices",label=FS.L.M_LOOTFEED_ITEM_VALUE,values={"Automatic","ForeverSuite AH","Auctionator","TSM market","Vendor","None"},help=FS.L.M_LOOTFEED_AUTOMATIC_TRIES_CACHED_FOREVERSUITE_UNIT_PRICES},
    {key="duration",label=FS.L.M_LOOTFEED_DISPLAY_DURATION,values={4,6,8,12},format=function(v) return v.."s" end},
    {key="visible",label=FS.L.M_LOOTFEED_VISIBLE_ENTRIES,values={3,5,7}},
    {key="width",label=FS.L.M_LOOTFEED_FEED_WIDTH,values={300,360,420}},
    {key="textSize",label=FS.L.M_LOOTFEED_TEXT_SIZE,values={11,13,15,17}},
    {key="growth",label=FS.L.M_LOOTFEED_STACK_DIRECTION,values={"Down","Up"}},
    {key="interactive",label=FS.L.M_LOOTFEED_HOVER_DETAILS_AND_ITEM_LINKS},
    {key="showInCombat",label=FS.L.M_LOOTFEED_SHOW_IN_COMBAT},
    {key="merge",label=FS.L.M_LOOTFEED_COMBINE_REPEATED_GAINS},
    {key="masque",label=FS.L.M_LOOTFEED_USE_MASQUE_FOR_ITEM_ICONS,help=FS.L.M_LOOTFEED_OPTIONAL_ONLY_THE_ITEM_ICONS_USE},
    {key="dungeonRuns",label=FS.L.M_LOOTFEED_DUNGEON_SUMMARIES,help=FS.L.M_LOOTFEED_TRACK_PERSONAL_DROPS_AND_MONEY_IN},
}
F.settingsHint=FS.L.M_LOOTFEED_USE_PREVIEW_FEED_TO_TRY_IT
F.openLabel=FS.L.M_LOOTFEED_PREVIEW_FEED; F.settingsAction=function(self) self:Preview() end
F.entries={}; F.queue={}; F.history={}; F.pending={}
F.limits={queue=40,history=60,pending=20,rows=7}
function F:Ready()
    return FS.initialized and FS.db and FS:IsModuleEnabled(self.name)
        and (self:Data().showInCombat or not InCombatLockdown())
end
function F:Clear(keepPending)
    for _,row in ipairs(self.pool or {}) do if row.entry then row.entry.row=nil end; row.entry=nil; row.hovered=nil; row:Hide() end
    self.entries={}; self.queue={}
    if not keepPending then self.pending={} end
    if self.feed then self.feed:SetScript("OnUpdate",nil); self.feed:Hide() end
    self.hovered=nil; self.previewing=nil; self.elapsed=0
end
function F:StopCapture() self:Clear(); self:ChatFilters(false); self:StopRuns() end
function F:Apply()
    self:CheckDungeon()
    self:ChatFilters(self:Data().hideChat)
    if not self:Ready() then self:Clear(); return end
    -- Changing filters or profiles must not leave old categories hidden in chat.
    self:Clear()
    self.factions=nil; self.skillInfo=nil
    if self.feed then self:LayoutFeed(); self:SkinIcons() end
end
local channels={
    CHAT_MSG_LOOT="items",GET_ITEM_INFO_RECEIVED="items",CHAT_MSG_MONEY="money",
    CHAT_MSG_CURRENCY="currencies",CURRENCY_DISPLAY_UPDATE="currencies",
    CHAT_MSG_COMBAT_FACTION_CHANGE="reputation",UPDATE_FACTION="reputation",
    CHAT_MSG_SKILL="skills",SKILL_LINES_CHANGED="skills",
    ZONE_CHANGED_NEW_AREA="dungeonRuns",LFG_COMPLETION_REWARD="dungeonRuns",CHALLENGE_MODE_COMPLETED="dungeonRuns",
}
function F:WantsEvent(event)
    local d=self:Data()
    if channels[event] then return d[channels[event]] end
    if event=="BAG_UPDATE_DELAYED" then return d.items and d.owned end
    if event=="PLAYER_ENTERING_WORLD" then return d.dungeonRuns or d.items or d.reputation or d.skills end
    if event=="PLAYER_REGEN_DISABLED" then return not d.showInCombat end
    if event=="ADDON_LOADED" then return d.masque or d.hideChat end
    return true
end
function F:Event(event,...)
    if event=="ZONE_CHANGED_NEW_AREA" or event=="PLAYER_ENTERING_WORLD" then self:CheckDungeon()
    elseif event=="LFG_COMPLETION_REWARD" or event=="CHALLENGE_MODE_COMPLETED" then self:CompleteDungeon()
    elseif event=="PLAYER_REGEN_ENABLED" then self:FlushRuns() end
    if event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
        if self.feed then self:LayoutFeed(); FS.Layout:Apply("LootFeed") end
    elseif event=="ADDON_LOADED" then
        self:ChatFilters(self:Data().hideChat)
        if self.feed then self:SkinIcons() end
    elseif event=="PLAYER_REGEN_DISABLED" and not self:Data().showInCombat then self:Clear()
    elseif event=="PLAYER_REGEN_ENABLED" then
        self:ChatFilters(self:Data().hideChat)
    elseif event=="PLAYER_ENTERING_WORLD" then self.factions=nil; self.skillInfo=nil; self.pending={}
    elseif event=="UPDATE_FACTION" then self.factions=nil; self:RefreshContext("reputation")
    elseif event=="SKILL_LINES_CHANGED" then self.skillInfo=nil; self:RefreshContext("skill")
    elseif event=="BAG_UPDATE_DELAYED" then self:RefreshContext("item")
    elseif event=="CURRENCY_DISPLAY_UPDATE" then self:RefreshContext("currency")
    elseif event=="GET_ITEM_INFO_RECEIVED" then self:LoadedItem(...)
    elseif event:sub(1,9)=="CHAT_MSG_" and (self:Ready() or event=="CHAT_MSG_LOOT" or event=="CHAT_MSG_MONEY") then
        local message=...
        local entry=self:Parse(event,message)
        if entry then
            if entry.kind=="item" and not entry.crafted then FS.Statistics:Record("items",entry.quantity)
            elseif entry.kind=="money" then FS.Statistics:Record("money",entry.quantity); FS.Farming:Money(entry.quantity) end
            if self.run then self:RecordDrop(entry) end
            if self:Ready() then self:Receive(entry) end
        end
    end
end
function F:Build()
    if self.runsView then self:BuildRuns(); return end
    self.historyDirty=nil
    self.rows={}
    for _,entry in ipairs(self.history) do
        self.rows[#self.rows+1]={text=entry.name.." | "..self:Amount(entry)..(entry.detail~="" and " | "..entry.detail or ""),link=entry.link}
    end
    self.status=FS.L.M_LOOTFEED_THIS_SESSION_ONLY_HOVER_THE_FEED
end
F.actions={{label=FS.L.M_LOOTFEED_PREVIEW_FEED,run=function(self) self:Preview() end},
    {label=FS.L.M_LOOTFEED_CLEAR_FEED,run=function(self) self:Clear() end},
    {label=FS.L.M_LOOTFEED_FEED_SETTINGS,run=function() FS.Beginner:ShowModule("LootFeed") end}}
