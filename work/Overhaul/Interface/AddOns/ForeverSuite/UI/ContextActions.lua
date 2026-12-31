local _,FS=...
local C,T,H,E=FS.Context,FS.Tools,FS.HUD,FS.Extensions
local W=FS.modules.Workbench
local function entry(label,owner,run,help) return {label=label,owner=owner,run=run,help=help} end
local function tool(label,owner,view,prepare)
    return entry(label,owner,function(host) C:Open(host,view and 'Workbench' or owner,view,prepare) end)
end
local function view(label,name,owner) return tool(label,owner or 'Workbench',name) end
local function message(text) if text then FS:Print(text) end end
function C:ItemID(item)
    if type(item)~='table' then return end
    local id=item.id or item.itemID or FS.modules.Vendor:ItemID(item.link)
    if T:Number(id) and id>0 and id%1==0 then return id end
end
function C:SelectedItem(host)
    return FS.modules.Bags.selected
end
function C:ItemEntries(host,item)
    return {entry(FS.L.M_CONTEXTACTIONS_ADD_TO_CHECKLIST,'Bags',function() C:ItemChecklist(host,item) end),
        entry(FS.L.M_CONTEXTACTIONS_SET_SHOPPING_GOAL,'AuctionHouse',function() C:ItemShopping(host,item) end),
        entry(FS.L.M_CONTEXTACTIONS_TRACK_GEAR_GOAL,'GearAdvisor',function() C:ItemWishlist(host,item) end),
        entry(FS.L.M_CONTEXTACTIONS_NEVER_SELL_THIS_ITEM,'Vendor',function()
            local id=C:ItemID(item); if not id then return message(FS.L.M_CONTEXTACTIONS_SELECT_AN_ITEM_FIRST) end
            FS.modules.Vendor:KeepItem(id); message(FS.L.M_CONTEXTACTIONS_ITEM_PROTECTED_FROM_JUNK_SELLING)
        end)}
end
function C:ItemChecklist(host,item)
    local id=self:ItemID(item)
    if not id then return message(FS.L.M_CONTEXTACTIONS_SELECT_AN_ITEM_FIRST) end
    E:Form(FS.L.M_CONTEXTACTIONS_ADD_ITEM..id..FS.L.M_CONTEXTACTIONS_TO_A_CHECKLIST,{{label=FS.L.M_CONTEXTACTIONS_CHECKLIST,value='Shopping',limit=32},{label=FS.L.M_CONTEXTACTIONS_TARGET_QUANTITY,value=1,limit=6}},function(name,count)
        if not E:Checklist(name,id,tonumber(count)) then return false,FS.L.M_CONTEXTACTIONS_ENTER_A_CHECKLIST_NAME_AND_A end
        return true
    end,FS.L.M_CONTEXTACTIONS_SAVE_GOAL,function() C:Open(host,'Workbench','Item checklists') end)
end
function C:ItemShopping(host,item)
    local id=self:ItemID(item)
    if not id then return message(FS.L.M_CONTEXTACTIONS_SELECT_AN_ITEM_FIRST) end
    if not FS:IsModuleEnabled('AuctionHouse') then return message(FS.L.M_CONTEXTACTIONS_ENABLE_AUCTION_HOUSE_TO_USE_ITS) end
    E:Form(FS.L.M_CONTEXTACTIONS_SHOPPING_GOAL_FOR_ITEM..id,{{label=FS.L.M_CONTEXTACTIONS_TARGET_QUANTITY,value=FS.db.auctionHouse.shopping[id] or 1,limit=6}},function(count)
        count=tonumber(count)
        if not T:Number(count) or count<1 or count>100000 or count%1~=0 then return false,FS.L.M_CONTEXTACTIONS_ENTER_A_WHOLE_QUANTITY_FROM_1 end
        FS.db.auctionHouse.shopping[id]=count; return true
    end,FS.L.M_CONTEXTACTIONS_SAVE_GOAL,function() C:Shopping(host) end)
end
function C:ItemWishlist(host,item)
    local id=self:ItemID(item)
    if not id then return message(FS.L.M_CONTEXTACTIONS_SELECT_AN_ITEM_FIRST) end
    self:Open(host,'Workbench','Gear Wishlist')
    self:Run(host,function() W:WishlistForm(nil,nil,id) end)
end
function C:Shopping(host)
    self:Open(host,'AuctionHouse',nil,function(m) m.contextShoppingOnly=true end)
end
function C:Gear(host,slot)
    self:Open(host,'Workbench','Gear Planner',function(m)
        m.contextSlot=slot; m.plannerLevel=1; m.page=1; m.selected=nil
        if m.window then m.window.search:SetText('') end
    end)
end
function C:BagEntries(host)
    local item=self:SelectedItem(host); local id=self:ItemID(item)
    local list={view('Item checklists','Item checklists','Bags'),view(FS.L.M_WORKSPACE_ALT_TRACKER,'Alt Tracker'),
        entry(FS.L.M_CONTEXTACTIONS_AUCTION_SHOPPING_LIST,'AuctionHouse',function() C:Shopping(host) end),
        view('Loot session','Loot session','Loot')}
    if id then
        list[#list+1]=entry(FS.L.M_CONTEXTACTIONS_SELECTED_ITEM_ADD_TO_CHECKLIST,'Bags',function() C:ItemChecklist(host,item) end)
        list[#list+1]=entry(FS.L.M_CONTEXTACTIONS_SELECTED_ITEM_SET_SHOPPING_GOAL,'AuctionHouse',function() C:ItemShopping(host,item) end)
        list[#list+1]=entry(FS.L.M_CONTEXTACTIONS_SELECTED_ITEM_TRACK_GEAR_GOAL,'GearAdvisor',function() C:ItemWishlist(host,item) end)
    end
    return list
end
function C:SelectedRecipe()
    local root=ProfessionsFrame and ProfessionsFrame.CraftingPage or TradeSkillFrame
    local info=root and root.SchematicForm and T:Call(root.SchematicForm.GetRecipeInfo,root.SchematicForm)
    local id=type(info)=='table' and (info.recipeID or info.recipeId)
    local list=root and root.RecipeList
    id=id or (list and T:Call(list.GetSelectedRecipeID,list))
    id=id or (root and root.selectedRecipeID)
    if T:Number(id) then return id end
    local index=T:Call(GetTradeSkillSelectionIndex) or T:Call(GetCraftSelectionIndex)
    if T:Number(index) and index>0 then return nil,index end
end
function C:Profession(host,which,materials)
    local id,index=self:SelectedRecipe()
    self:Open(host,'Professions',nil,function(p)
        p:ClearPlan(); p.recipeView=which; p.contextFollowSelection=materials==true
        if materials then
            p:Build()
            for _,row in ipairs(p.rows) do
                if id and row.id==id or not id and index and row.index==index then p:OnSelect(row,1,true); break end
            end
        end
    end)
end
function C:ProfessionEntries(host)
    return {
        entry(FS.L.M_CONTEXTACTIONS_SELECTED_RECIPE_MATERIALS,'Professions',function() C:Profession(host,1,true) end),
        entry(FS.L.M_CONTEXTACTIONS_SKILL_UPS,'Professions',function() C:Profession(host,2) end),
        entry(FS.L.M_CONTEXTACTIONS_CRAFTING_COSTS_AND_MARKET,'Professions',function() C:Profession(host,3) end),
        entry(FS.L.M_CONTEXTACTIONS_RECIPE_BOOK_AND_SOURCES,'Professions',function() C:Profession(host,4) end),
        entry(FS.L.M_CONTEXTACTIONS_LEVEL_ROUTES,'Professions',function() C:Profession(host,5) end),
        view(FS.L.M_CONTEXTACTIONS_GATHERING_RECOMMENDATIONS,'Profession recommendations','Professions'),
        view(FS.L.M_CONTEXTACTIONS_TRAINER_INFORMATION,'Trainer preview','Professions'),
        entry(FS.L.M_CONTEXTACTIONS_AUCTION_SHOPPING_LIST,'AuctionHouse',function() C:Shopping(host) end),
    }
end
function C:SelectedPlayer(kind,host)
    local module=FS.modules[kind]
    local selected=module and module.selected
    local scope=host or self.pendingHost
    if self.playerSelection and self.playerSelection.host==scope and self.playerSelection.kind==kind then return self.playerSelection.name end
    if kind=='Guild' and scope==self.nativeGuildHost and T:Text(self.nativeGuildName)~='' then return self.nativeGuildName end
    if W.window and W.window:IsShown() and (W:Data().view=='Recent groups' or W:Data().view=='Guild notes') then selected=W.selected or selected end
    local name=selected and (selected.name or (selected.member and selected.member.name) or selected.id)
    if T:Text(name)~='' and not name:find('[|%c]') and #name<=100 then return name end
    local index=kind=='Guild' and T:Call(GetGuildRosterSelection) or T:Call(C_FriendList and C_FriendList.GetSelectedFriend)
    if T:Number(index) and index>0 then
        if kind=='Guild' then name=T:Call(GetGuildRosterInfo,index)
        else local info=T:Call(C_FriendList and C_FriendList.GetFriendInfoByIndex,index); name=type(info)=='table' and info.name end
        if T:Text(name)~='' and not name:find('[|%c]') then return name end
    end
end
function C:PlayerAction(kind,invite)
    local name=self:SelectedPlayer(kind)
    if not name then return message(FS.L.M_CONTEXTACTIONS_SELECT_A_PLAYER_IN_THE_ROSTER) end
    if invite then T:Call(C_PartyInfo and C_PartyInfo.InviteUnit or InviteUnit,name)
    else T:Call(ChatFrame_SendTell,name) end
end
function C:GuildNotes(host)
    local name=self:SelectedPlayer('Guild')
    local key=name and E:PlayerKey(name)
    self:Open(host,'Workbench','Guild notes')
    if name then for _,row in ipairs(W.rows) do if row.name==name or row.id==name or row.id==key then W.selected=row; W:OnSelect(row); W:Render(); break end end end
end
function C:GuildEntries(host)
    local name=self:SelectedPlayer('Guild',host)
    local suffix=name and (' '..name) or FS.L.M_CONTEXTACTIONS_SELECTED_MEMBER
    return {entry(FS.L.M_CONTEXTACTIONS_PRIVATE_NOTES_AND_FAVORITES,'Guild',function() C:GuildNotes(host) end),tool(FS.L.M_CONTEXTACTIONS_SEARCH_GUILD_ROSTER,'Guild'),
        entry(FS.L.M_CONTEXTACTIONS_WHISPER..suffix,'Guild',function() C:PlayerAction('Guild') end),
        entry(FS.L.M_CONTEXTACTIONS_INVITE..suffix,'Guild',function() C:PlayerAction('Guild',true) end),
        view('Guild Tools','Guild Tools','Guild'),
        entry(FS.L.M_CONTEXTACTIONS_GUILD_PROFILES,'Guild',function() FS.Community:ShowGuild() end)}
end
function C:SocialEntries()
    return {tool(FS.L.M_CONTEXTACTIONS_SEARCH_FRIENDS,'Social'),view('Recent groups','Recent groups','Social'),
        entry(FS.L.M_CONTEXTACTIONS_WHISPER_SELECTED_PLAYER,'Social',function() C:PlayerAction('Social') end),
        entry(FS.L.M_CONTEXTACTIONS_INVITE_SELECTED_PLAYER,'Social',function() C:PlayerAction('Social',true) end)}
end
function C:ChatEntries(host)
    return {view('Chat history','Chat history','Chat'),view(FS.L.M_CONTEXTACTIONS_HIGHLIGHT_KEYWORDS,'Chat keywords','Chat'),
        entry(FS.L.M_CONTEXTACTIONS_ADD_A_KEYWORD,'Chat',function()
            E:Form(FS.L.M_CONTEXTACTIONS_HIGHLIGHT_A_WORD_IN_CHAT,{{label=FS.L.M_CONTEXTACTIONS_KEYWORD,limit=64}},function(word)
                return E:AddKeyword(word),FS.L.M_CONTEXTACTIONS_ENTER_A_NEW_KEYWORD_WITH_2
            end,FS.L.M_CONTEXTACTIONS_ADD_KEYWORD,function() C:Open(host,'Workbench','Chat keywords') end)
        end),entry(FS.L.M_CONTEXTACTIONS_CHAT_SETTINGS,'Chat',function() FS.Beginner:ShowModule('Chat') end)}
end
function C:SpellEntries(host)
    local id=self.spellHost==host and self.spellID
    local name=id and (T:Call(C_Spell and C_Spell.GetSpellName,id) or T:Call(GetSpellInfo,id))
    local list={tool(FS.L.M_CONTEXTACTIONS_TRACKED_COOLDOWNS,'Cooldowns'),tool(FS.L.M_CONTEXTACTIONS_BUFF_REMINDERS,'Buffs')}
    if T:Number(id) then
        list[#list+1]=entry(FS.L.M_CONTEXTACTIONS_TRACK_COOLDOWN..(name or id),'Cooldowns',function()
            FS.modules.Cooldowns:Data().spells[id]='General'; C:Open(host,'Cooldowns')
        end)
        list[#list+1]=entry(FS.L.M_CONTEXTACTIONS_BUFF_REMINDER..(name or id),'Buffs',function()
            FS.modules.Buffs:Data().reminders[id]=true; FS.modules.Buffs:UpdateReminder(); C:Open(host,'Buffs')
        end)
    else list[#list+1]={label=FS.L.M_CONTEXTACTIONS_HOVER_A_SPELL_THEN_OPEN_THIS,enabled=false} end
    list[#list+1]=entry(FS.L.M_CONTEXTACTIONS_QUICK_KEYBIND_MODE,'Bindings',function() FS.modules.Bindings:OpenQuickBindings() end)
    return list
end
function C:MapEntries(host)
    return {view('Route Library','Route Library','Map'),view('Waypoint queue','Waypoint queue','Map'),
        tool(FS.L.M_CONTEXTACTIONS_SAVED_LOCATIONS_AND_LOCKOUTS,'Map'),view('Gathering runs','Gathering runs','Map'),
        view('Rare sightings','Rare sightings','Map'),entry(FS.L.M_CONTEXTACTIONS_STOP_NAVIGATION,'Map',function() FS.modules.Map:ClearNavigation() end)}
end
function C:JournalEntries()
    local instance=W.journalInstance
    return {view('Dungeon & Raid Journal','Dungeon & Raid Journal'),entry(FS.L.M_CONTEXTACTIONS_DUNGEON_PREPARATION,'Workbench',function(host)
        if instance then
            local name=instance.name:sub(1,32); local targets=E:PreparationTargets(name)
            if not E:Data().preparation[name] then
                local ok,why=E:SavePreparation(name,targets.durability,targets.slots,targets.itemLevel)
                if not ok then return message(why) end
            end
            W.prepActivity=name
        end
        C:Open(host,'Workbench','Dungeon preparation')
    end),entry(FS.L.M_CONTEXTACTIONS_RUN_NOTES,'Workbench',function(host) C:Run(host,function() W:Choose('Run Notes',instance) end) end),
        view('Gear Wishlist','Gear Wishlist','GearAdvisor'),tool(FS.L.M_CONTEXTACTIONS_SAVED_LOCKOUTS,'Map')}
end
local function headerTools(button,host) button:SetPoint('TOPLEFT',host,'TOPLEFT',48,-4) end
local function mailTools(button,host)
    -- The inbox list begins below the header strip. Keep the launcher within it,
    -- even when the shared control font is larger than native labels.
    button:SetPoint('TOPLEFT',host,'TOPLEFT',16,-34)
    button:SetHeight(22)
    local label=button.fsLabel
    local path,size,flags=label:GetFont()
    if path and size>16 then label:SetFont(path,16,flags) end
    FS:ReleaseFont(label)
    label:SetHeight(20)
end
local function guildTools(button,host)
    -- Keep a separate row outside the native title, list art and dropdowns.
    button:SetPoint('TOPRIGHT',host,'BOTTOMRIGHT',-12,-8)
    button:SetClampedToScreen(true)
end
local function vendorTools(button,host)
    return H:DockServiceAction(host,button,1,1)
end
local function trainerTools(button,host)
    local train=host.fsTrainAll
    local placed=H:DockServiceAction(host,button,2,1,train)
    if train and FS.Training:Allowed(host) then
        train:SetShown(H:DockServiceAction(host,train,2,2,button))
    end
    return placed
end
local function native(name,owner,entries,extra)
    local labels={Professions=FS.L.M_CONTEXTACTIONS_CRAFTING_TOOLS,Guild=FS.L.M_CONTEXTACTIONS_MEMBER_TOOLS,Social=FS.L.M_CONTEXTACTIONS_PLAYER_TOOLS,Mail=FS.L.M_CONTEXTACTIONS_MAIL_TOOLS,Loot=FS.L.M_CONTEXTACTIONS_LOOT_TOOLS,Quests=FS.L.M_CONTEXTACTIONS_QUEST_TOOLS}
    local spec={name=name,owner=owner,entries=entries,label=labels[owner]}
    for key,value in pairs(extra or {}) do spec[key]=value end
    return spec
end
C.characterSpec=native('Character','Character',function(host)
        return {tool('Gear Advisor','GearAdvisor'),entry(FS.L.M_CONTEXTACTIONS_GEAR_PLANNER,'GearAdvisor',function() C:Gear(host) end),
            view('Gear Wishlist','Gear Wishlist','GearAdvisor'),view(FS.L.M_WORKSPACE_ALT_TRACKER,'Alt Tracker'),
            entry(FS.L.M_CONTEXTACTIONS_CHARACTER_OVERVIEW,'Character',function() FS.Beginner:ShowCharacterOverview() end)}
    end,{label=FS.L.M_CONTEXTACTIONS_CHARACTER_TOOLS,y=-25})
C.nativeSpecs={
    native('MerchantFrame','Vendor',function()
        return {tool(FS.L.M_CONTEXTACTIONS_REVIEW_JUNK_AND_ITEM_RULES,'Vendor'),view('Buyback','Buyback','Vendor'),
            entry(FS.L.M_CONTEXTACTIONS_REPAIR_GEAR,'Vendor',function() FS.modules.Vendor:TryRepair(FS.modules.Vendor.repairConfirmation~=nil) end),
            entry(FS.L.M_CONTEXTACTIONS_BUY_PLANNED_SUPPLIES,'Vendor',function() FS.modules.Vendor:StartRestock() end)}
    end,{detached=true,place=vendorTools}),
    native('ProfessionsFrame','Professions',function(host) return C:ProfessionEntries(host) end),
    native('TradeSkillFrame','Professions',function(host) return C:ProfessionEntries(host) end),
    native('CraftFrame','Professions',function(host) return C:ProfessionEntries(host) end),
    native('AuctionHouseFrame','AuctionHouse',function(host) return {entry(FS.L.M_CONTEXTACTIONS_SHOPPING_LIST,'AuctionHouse',function() C:Shopping(host) end),
        tool(FS.L.M_CONTEXTACTIONS_RECORDED_PRICES,'AuctionHouse',nil,function(m) m.contextShoppingOnly=nil end),entry(FS.L.M_CONTEXTACTIONS_SCAN_ALL,'AuctionHouse',function() FS.modules.AuctionHouse:StartFullScan() end)} end,{x=-184,y=-2,label=FS.L.M_CONTEXTACTIONS_SHOPPING_TOOLS}),
    native('AuctionFrame','AuctionHouse',function(host) return {entry(FS.L.M_CONTEXTACTIONS_SHOPPING_LIST,'AuctionHouse',function() C:Shopping(host) end),tool(FS.L.M_CONTEXTACTIONS_RECORDED_PRICES,'AuctionHouse',nil,function(m) m.contextShoppingOnly=nil end)} end,{x=-184}),
    native('MailFrame','Mail',function() return {tool(FS.L.M_CONTEXTACTIONS_READ_AND_COLLECT_MAIL,'Mail'),entry(FS.L.M_CONTEXTACTIONS_COLLECT_ALL,'Mail',function()
        local mail=FS.modules.Mail; if mail.window then mail.window.search:SetText('') end; mail:Collect(true)
    end),entry(FS.L.M_CONTEXTACTIONS_STOP_COLLECTION,'Mail',function() FS.modules.Mail:Stop(FS.L.M_CONTEXTACTIONS_COLLECTION_STOPPED) end)} end,
    {place=mailTools,visual=function(host)
        if InboxFrame and InboxFrame:GetParent()==host then return InboxFrame end
        return host
    end}),
    native('WorldMapFrame','Map',function(host) return C:MapEntries(host) end,{place=headerTools,label=FS.L.M_CONTEXTACTIONS_MAP_TOOLS}),
    native('QuestLogFrame','Quests',function() return {tool(FS.L.M_CONTEXTACTIONS_QUEST_OBJECTIVES,'Quests'),view('Waypoint queue','Waypoint queue','Map'),entry(FS.L.M_CONTEXTACTIONS_STOP_NAVIGATION,'Map',function() FS.modules.Map:ClearNavigation() end)} end),
    native('CommunitiesFrame','Guild',function(host) return C:GuildEntries(host) end,{place=guildTools}),
    native('GuildFrame','Guild',function(host) return C:GuildEntries(host) end,{place=guildTools}),
    native('ContactsFrame','Social',function() return C:SocialEntries() end),
    native('FriendsFrame','Social',function() return C:SocialEntries() end),
    native('SpellBookFrame',nil,function(host) return C:SpellEntries(host) end,{place=headerTools}),
    native('PlayerSpellsFrame',nil,function(host) return C:SpellEntries(host) end,{place=headerTools}),
    native('EncounterJournal',nil,function() return C:JournalEntries() end),
    native('LootFrame','Loot',function() return {view('Loot session','Loot session','Loot'),tool(FS.L.M_CONTEXTACTIONS_LOOT_HISTORY_AND_ROLLS,'Loot'),
        entry(FS.L.M_CONTEXTACTIONS_PREVIEW_LOOT_FEED,'LootFeed',function() FS.modules.LootFeed:Preview() end),
        entry(FS.L.M_CONTEXTACTIONS_LOOT_FEED_SETTINGS,'LootFeed',function() FS.Beginner:ShowModule('LootFeed') end)} end),
    native('EditModeManagerFrame','ActionBars',function() return {entry(FS.L.M_CONTEXTACTIONS_QUICK_KEYBIND_MODE,'Bindings',function() FS.modules.Bindings:OpenQuickBindings() end),entry(FS.L.M_CONTEXTACTIONS_ACTION_BAR_DISPLAY,'ActionBars',function() FS:ConfigureModule('ActionBars') end),view('Layout presets','Layout presets')} end),
    native('DamageMeter','Combat',function() return {tool(FS.L.M_CONTEXTACTIONS_COMBAT_REPORT,'Combat'),view('Loot session','Loot session','Loot')} end,
        {label=FS.L.M_CONTEXTACTIONS_REPORT,width=70,place=function(button,host) button:SetPoint('BOTTOMRIGHT',host,'BOTTOMRIGHT',-8,6) end,
        visible=function() for i=1,3 do local frame=_G['DamageMeterSessionWindow'..i]; if frame and frame:IsShown() then return false end end; return true end}),
    native('ClassTrainerFrame',nil,function() return {view(FS.L.M_CONTEXTACTIONS_AVAILABLE_TRAINING,'Trainer preview')} end,
        {label=FS.L.M_CONTEXTACTIONS_TRAINING_TOOLS,detached=true,place=trainerTools}),
    native('TrainerFrame',nil,function() return {view(FS.L.M_CONTEXTACTIONS_AVAILABLE_TRAINING,'Trainer preview')} end,
        {label=FS.L.M_CONTEXTACTIONS_TRAINING_TOOLS,detached=true,place=trainerTools}),
}
function C:OwnEntries(name,host)
    if name=='Bags' or name=='Bank' then return self:BagEntries(host) end
    if name=='Guild' then return self:GuildEntries(host) end
    if name=='Social' then return self:SocialEntries() end
    if name=='Professions' then return self:ProfessionEntries(host) end
    if name=='Map' then return self:MapEntries(host) end
    if name=='Workbench' then
        local current=W:Data().view
        if current=='Dungeon & Raid Journal' or current=='Dungeon preparation' or current=='Run Notes' or current=='Gear Wishlist' then return self:JournalEntries() end
        if current=='Guild notes' then return self:GuildEntries(host) end
        if current=='Guild Tools' then
            return {tool(FS.L.M_CONTEXTACTIONS_SEARCH_GUILD_ROSTER,'Guild'),view(FS.L.M_CONTEXTACTIONS_PRIVATE_NOTES_AND_FAVORITES,'Guild notes','Guild')}
        end
        if current=='Recent groups' then return self:SocialEntries() end
    end
    return {view('Gear Planner','Gear Planner','GearAdvisor'),view('Gear Wishlist','Gear Wishlist','GearAdvisor'),view(FS.L.M_WORKSPACE_ALT_TRACKER,'Alt Tracker')}
end
function C:AttachOwn(name,module,frame)
    if not frame then return end
    self:Attach(frame,{owner=name,entries=function(host) return C:OwnEntries(name,host) end,
        label=FS.L.M_CONTEXTACTIONS_MORE_TOOLS,width=104,place=function(button)
            if name=='Bags' and frame.sidebar then
                frame.fsContextLauncher=button; module:PlaceStorageTools(frame)
            elseif name=='Bank' then
                frame.fsContextLauncher=button; FS.modules.Bags:PlaceBankTools(frame)
            elseif name=='Gear' then button:SetPoint('TOPLEFT',280,-12)
            elseif frame.fsToolName then button:SetPoint('TOPLEFT',236,-10)
            else button:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-48,-42) end
        end})
    if name=='Bags' and self.hosts[frame] then frame.fsContextLauncher=self.hosts[frame].button end
end
function C:Discover()
    if InCombatLockdown() then return end
    for _,spec in ipairs(self.nativeSpecs) do
        if not FS.GamePanels:Replaces(_G[spec.name],spec.name) then self:Attach(_G[spec.name],spec) end
    end
    self:Attach(FS.modules.Character.root,self.characterSpec)
    for _,name in ipairs({'Bags','Bank','Guild','Social','Professions','Map','Gear','Workbench'}) do
        local module=FS.modules[name]
        if module and module.CreateWindow and not module.fsContextCreate then
            module.fsContextCreate=true; local create=module.CreateWindow; local key=name
            module.CreateWindow=function(m,...) local f=create(m,...); C:AttachOwn(key,m,f); return f end
        end
        if module then self:AttachOwn(name,module,module.window) end
    end
    local xp=FS.WindowManager and FS.WindowManager.experience
    if xp and not xp.fsContextClick then
        xp.fsContextClick=true; xp:SetScript('OnMouseUp',function(_,button) if button=='LeftButton' then C:Open(xp,'Workbench','Leveling session') end end)
    end
    for _,state in pairs(self.hosts) do if state.button then state.update() end end
end
local function observeSpell(tooltip,data)
    local host=SpellBookFrame and SpellBookFrame:IsShown() and SpellBookFrame or PlayerSpellsFrame and PlayerSpellsFrame:IsShown() and PlayerSpellsFrame
    if not host then return end
    local _,id=T:Call(tooltip.GetSpell,tooltip); id=id or (type(data)=='table' and data.id)
    if T:Number(id) and id>0 then C.spellID=id; C.spellHost=host end
end
local initialize=C.Initialize
function C:Initialize()
    initialize(self)
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Spell,observeSpell)
    elseif GameTooltip and GameTooltip.HasScript and GameTooltip:HasScript('OnTooltipSetSpell') then GameTooltip:HookScript('OnTooltipSetSpell',observeSpell) end
end
