local _,FS=...
local E,T,H=FS.Extensions,FS.Tools,FS.HUD
local W=T:Module('Workbench','workbench',FS.L.M_WORKBENCH_MORE_TOOLS,FS.L.M_WORKBENCH_SEARCH_SETTINGS_MANAGE_PROFILES_AND_USE,{view='Settings',entrySummary=false},{'PLAYER_ENTERING_WORLD','ZONE_CHANGED_NEW_AREA','UPDATE_INSTANCE_INFO'}); E.workbench=W
W.views={'Settings','Favorites','Profiles','Accessibility','Alerts','NPC rules','Important casts','Chat keywords','Chat history','Guild notes','Recent groups','Item checklists','Buyback','Loot session','Waypoint queue','Leveling session','Maintenance','Layout presets','Alt Tracker','Trainer preview','Route Library','Gathering runs','Notification Center','Rare sightings','Dungeon preparation'}
W.actions={{label=FS.L.M_WORKBENCH_OPEN_2,run=function(self,text) self:Perform(1,text) end},{label=FS.L.M_WORKBENCH_CHANGE,run=function(self,text) self:Perform(2,text) end},{label=FS.L.M_WORKBENCH_FAVORITE,run=function(self,text) self:Perform(3,text) end},{label='',run=function(self,text) self:Perform(4,text) end}}
W.views[#W.views+1]='Dungeon & Raid Journal'
W.views[#W.views+1]='Gear Wishlist'
W.views[#W.views+1]='Run Notes'
W.views[#W.views+1]='Next steps'
W.views[#W.views+1]='Profession recommendations'
W.views[#W.views+1]='Gear Planner'
W.views[#W.views+1]='Reputation Tracker'
W.views[#W.views+1]='Performance'
W.views[#W.views+1]='Smart Visibility'
W.views[#W.views+1]='Dynamic Performance'
W.views[#W.views+1]='Statistics Dashboard'
W.views[#W.views+1]='Guild Tools'
W.views[#W.views+1]='Best in slot'
W.views[#W.views+1]='Smart Farming'
W.views[#W.views+1]=FS.SmartTooltips.view
W.views[#W.views+1]=FS.DungeonProgress.view
W.views[#W.views+1]=FS.InstanceAssistant.view
W.views[#W.views+1]=FS.DeathRecap.view
W.views[#W.views+1]=FS.InventoryReview.view
W.views[#W.views+1]=FS.ProfileBackups.view
W.views[#W.views+1]=FS.MemoryInspector.view
W.views[#W.views+1]='Legacy Challenges'
local plannerLevels={0,20,30,40,50,60}
function W:RefreshOnEvent() return false end
function W:Event(event,...)
    if event=='UPDATE_INSTANCE_INFO' then FS.Alts:InstanceUpdate(self); return end
    FS.InstanceAssistant:Event(self,event,...)
    if event=="PLAYER_REGEN_ENABLED" and self.window and self.window:IsShown() and
        (self:Data().view==FS.MemoryInspector.view or self:Data().view==FS.Notifications.view or self:Data().view==FS.DungeonProgress.view or self:Data().view==FS.DeathRecap.view or self:Data().view==FS.InventoryReview.view or self:Data().view=="Performance" or self:Data().view=="Dynamic Performance" or self:Data().view=="Statistics Dashboard" or self:Data().view=="Guild Tools") then
        self:Refresh()
    end
end
function W:RefreshOnTick()
    if self:Data().view=='Guild Tools' then return FS.GuildTools:NeedsRefresh(self) end
    if self:Data().view=='Statistics Dashboard' then return FS.Statistics:NeedsRefresh() end
    local view=self:Data().view
    if view==FS.MemoryInspector.view or view==FS.ProfileBackups.view or view==FS.Notifications.view or view==FS.SmartTooltips.view or view==FS.DungeonProgress.view then return false end
    if view=='Route Library' and self.gatherFilter then return self.gatherRecording~=(E.gathering~=nil) end
    if view=='Alt Tracker' or view==FS.DeathRecap.view or view==FS.InventoryReview.view then return false end
    if view==FS.InstanceAssistant.view or view=='Best in slot' or view=='Smart Farming' or view=='Gear Planner' or view=='Performance' or view=='Smart Visibility' then return false end
    if view=='Dynamic Performance' then return self.lastReduced~=FS.Performance.reduced end
    local input=self.window and self.window.input
    return not (input and input:IsShown() and input:HasFocus())
end
local guideRoot='https://www.wow-professions.com/forever/'
local professionRecommendations={
    {profession='Mining',skill='1-65',zone=FS.L.M_WORKBENCH_ZEPHRAS_ISLE,guide='mining-leveling-guide',
        tip=FS.L.M_WORKBENCH_GATHER_COPPER_ORE_IN_THE_AREA},
    {profession='Mining',skill='1-65',zone='Durotar',guide='mining-leveling-guide',
        tip=FS.L.M_WORKBENCH_FOLLOW_THE_COPPER_LOOP_IN_THE},
    {profession='Mining',skill='1-65',zone=FS.L.M_WORKBENCH_ELWYNN_FOREST,guide='mining-leveling-guide',
        tip=FS.L.M_WORKBENCH_GATHER_COPPER_ALONG_THE_ROUTE_SHOWN},
    {profession='Mining',skill='65-125',zone='Westfall',guide='mining-leveling-guide',
        tip=FS.L.M_WORKBENCH_TRAIN_JOURNEYMAN_MINING_THEN_LOOK_FOR},
    {profession='Herbalism',skill='1-70',zone=FS.L.M_WORKBENCH_ZEPHRAS_ISLE,guide='herbalism-leveling-guide',
        tip=FS.L.M_WORKBENCH_GATHER_PEACEBLOOM_AND_SILVERLEAF_ON_THE},
    {profession='Herbalism',skill='70-115',zone=FS.L.M_WORKBENCH_SILVERPINE_FOREST,guide='herbalism-leveling-guide',
        tip=FS.L.M_WORKBENCH_TRAIN_JOURNEYMAN_HERBALISM_AND_GATHER_MAGEROYAL},
    {profession='Skinning',skill='1-75',zone=FS.L.M_WORKBENCH_ZEPHRAS_ISLE,guide='skinning-leveling-guide',
        tip=FS.L.M_WORKBENCH_SKIN_LOW_LEVEL_BEASTS_AS_YOU},
    {profession='Fishing',skill='1-75',zone=FS.L.M_WORKBENCH_ZEPHRAS_ISLE,guide='fishing-and-cooking-leveling-guide',
        tip=FS.L.M_WORKBENCH_FISH_IN_THE_WATER_BY_THE},
}
local function setView(self,view,notesInstance)
    if view=='Character stock' or view=='Alt Manager' then view='Alt Tracker' end -- the view's former name
    local data=self:Data()
    local changed=data.view~=view or self.notesInstance~=notesInstance or self.shortcutSearch or self.gatherFilter
    self.shortcutSearch=nil
    data.view=view
    if view=='Alt Tracker' then FS.Alts:RefreshCurrent() end
    self.notesInstance=view=='Run Notes' and notesInstance or nil
    -- SetText fires OnTextChanged in the client. Switch the view atomically
    -- so clearing its fields cannot rebuild a failed or expensive old tool.
    if changed and self.window then
        self.window.fsChangingView=true
        self.window.search:SetText(''); self.window.input:SetText('')
        self.window.fsChangingView=nil
    end
    self.farmInstance=nil
    self.gatherFilter=nil
    self.progressKey,self.progressName,self.progressWaiting=nil,nil,nil
    self.inventory,self.inventoryFilter,self.inventoryStale,self.recapFilter=nil,nil,nil,nil
    if view~='Gear Planner' and self.plannerPending then
        self.plannerPending=nil
        FS.modules.GearAdvisor.plannerItemCache=nil
    end
    self.selected=nil; self.page=1
end
function W:NextView()
    for i,v in ipairs(self.views) do
        if v==self:Data().view then setView(self,self.views[i%#self.views+1]); break end
    end
    self:Refresh()
end
function W:Choose(view,notesInstance,search)
    if search and (InCombatLockdown() or not FS:IsModuleEnabled(self.name)) then return end
    setView(self,view,notesInstance)
    if search then
        local f=self:CreateWindow()
        f.fsChangingView=true
        f.search:SetText(search)
        f.fsChangingView=nil
        self.shortcutSearch=true
    end
    self:ShowWindow()
end
local viewIcons={
    Settings="Sliders",Favorites="Star",Profiles="Users",Accessibility="Eye",Alerts="Bell",
    ["NPC rules"]="Target",["Important casts"]="Wand",["Chat keywords"]="Mail",["Chat history"]="Mail",
    ["Guild notes"]="Book",["Recent groups"]="Users",["Item checklists"]="Check",Buyback="Coin",
    ["Loot session"]="Bag",["Waypoint queue"]="Compass",["Leveling session"]="Chart",Maintenance="Hammer",
    ["Layout presets"]="Layout",["Alt Tracker"]="Users",["Trainer preview"]="Book",["Route Library"]="Map",
    ["Gathering runs"]="Compass",["Notification Center"]="Bell",["Rare sightings"]="Eye",
    ["Dungeon preparation"]="Shield",["Dungeon & Raid Journal"]="Book",["Gear Wishlist"]="Star",
    ["Run Notes"]="Scroll",["Next steps"]="Arrow",["Profession recommendations"]="Hammer",
    ["Gear Planner"]="Shield",["Reputation Tracker"]="Crown",Performance="Activity",["Smart Visibility"]="Eye",
    ["Dynamic Performance"]="Activity",["Statistics Dashboard"]="Chart",["Guild Tools"]="Users",
    ["Best in slot"]="Shield",["Smart Farming"]="Target",["Legacy Challenges"]="Crown",
    [FS.SmartTooltips.view]="Wand",[FS.DungeonProgress.view]="Chart",[FS.InstanceAssistant.view]="Sword",
    [FS.DeathRecap.view]="Heart",[FS.InventoryReview.view]="Bag",[FS.ProfileBackups.view]="Reset",
    [FS.MemoryInspector.view]="Layers",
}
local function viewIcon(view) return viewIcons[view] or "Grid" end
local create=W.CreateWindow
local function syncGearEvents() FS.modules.GearAdvisor:SyncLifecycle() end
function W:CreateWindow()
    local f=create(self); if f.section then return f end
    f:HookScript("OnShow",syncGearEvents)
    f:HookScript("OnHide",syncGearEvents)
    f:HookScript('OnHide',function()
        if self.lastView=='Guild Tools' and self.guildPage=='roster' then self.guildRoster=nil; self.rows={} end
        if self.gatherFilter then self.rows={}; self.selected=nil end
        f.fsGatherSelection=nil
        if f.gatherPreview then f.gatherPreview.frame:Hide() end
    end)
    f.search:SetScript('OnTextChanged',function()
        if f.fsChangingView then return end
        self.shortcutSearch=nil
        self.page=1; self.selected=nil
        local view=self:Data().view
        if (view=='Gear Planner' or view=='Statistics Dashboard') and f:IsShown() then self:Refresh() else self:Render() end
    end)
    f.section=H:Button(f,'',16,-54,628,function()
        local menu=f.categoryMenu
        if menu:IsShown() then menu:Hide(); return end
        local page=1
        for i,view in ipairs(W.views) do if view==W:Data().view then page=math.ceil(i/12); break end end
        menu:ShowPage(page); menu:Show()
    end)
    local menu=CreateFrame("Frame",nil,f,"BackdropTemplate")
    f.categoryMenu=menu
    FS.Eclipse:Surface(menu,"window")
    menu:SetSize(628,350)
    menu:SetPoint("TOPLEFT",f.section,"BOTTOMLEFT",-120,-4)
    menu:SetFrameLevel(f:GetFrameLevel()+80); menu:EnableMouse(true); menu:SetClampedToScreen(true)
    menu.buttons={}
    menu.previous=H:Button(menu,FS.L.M_WORKBENCH_PREVIOUS_TOOLS,12,0,180,function() menu:ShowPage(menu.page-1) end)
    menu.next=H:Button(menu,FS.L.M_WORKBENCH_NEXT_TOOLS,436,0,180,function() menu:ShowPage(menu.page+1) end)
    menu.pageLabel=H:Label(menu,"",214,0,200); menu.pageLabel:SetJustifyH("CENTER")
    local function choose(button)
        menu:Hide(); W:Choose(button.view)
    end
    function menu:ShowPage(page)
        local pages=math.max(1,math.ceil(#W.views/12))
        self.page=math.max(1,math.min(pages,page))
        local first=(self.page-1)*12
        local count=math.min(12,#W.views-first)
        local height=36
        -- Rebind a single page instead of allocating controls for every tool.
        for slot=1,12 do
            local view=W.views[first+slot]
            local b=self.buttons[slot]
            if view then
                if not b then
                    b=H:Button(self,"",0,0,298,choose)
                    self.buttons[slot]=b
                end
                b.view=view
                b:SetText(FS:OptionText(view))
                FS.Eclipse:StyleButton(b,viewIcon(view))
                FS.Eclipse:Selected(b,view==W:Data().view)
                height=math.max(height,H:FitButton(b,2,36))
                b:Show()
            elseif b then b.view=nil; b:Hide() end
        end
        for slot=1,count do
            local b=self.buttons[slot]
            b:SetHeight(height); b:ClearAllPoints()
            b:SetPoint("TOPLEFT",12+(slot-1)%2*312,-12-math.floor((slot-1)/2)*(height+8))
        end
        local y=16+math.ceil(count/2)*(height+8)
        self.previous:ClearAllPoints(); self.previous:SetPoint("TOPLEFT",12,-y)
        self.next:ClearAllPoints(); self.next:SetPoint("TOPLEFT",436,-y)
        self.pageLabel:ClearAllPoints(); self.pageLabel:SetPoint("TOPLEFT",214,-y-8)
        self.pageLabel:SetText(FS.L.M_WORKBENCH_TOOLS..self.page.." / "..pages)
        self.previous:SetEnabled(self.page>1); self.next:SetEnabled(self.page<pages)
        local footer=math.max(H:FitButton(self.previous,2,32),H:FitButton(self.next,2,32),H:TextHeight(self.pageLabel,200,2)+14)
        self:SetHeight(y+footer+12)
    end
    f.categoryMenu:Hide(); f:HookScript('OnHide',function() f.categoryMenu:Hide() end)
    f:HookScript('OnHide',function() if W.training then W:StopTraining(FS.L.M_WORKBENCH_PREVIEW_CLOSED) end end)
    f:HookScript('OnHide',function()
        if W.lastView==FS.InventoryReview.view then W.inventory=nil; W.inventoryStale=nil; W.rows={}; W.selected=nil end
        if W.plannerPending then
            W.plannerPending=nil
            FS.modules.GearAdvisor.plannerItemCache=nil
        end
    end)
    f.previousSection=H:Button(f,FS.L.M_WORKBENCH_ALL_TOOLS,16,-54,112,function() FS:ShowWorkspacePage("allTools") end)
    FS.Eclipse:StyleButton(f.previousSection,"Grid")
    FS.Eclipse:StyleButton(f.section,"Layers")
    f.section:SetWidth(508); f.section:ClearAllPoints(); f.section:SetPoint('TOPLEFT',136,-54)
    return f
end
local function toggle(map,key) if map[key] then map[key]=nil else map[key]=true end end
-- A module card only needs its own rows. Keep shared labels here, but resolve
-- live references on every open so profile switches never leave stale values.
local moduleFields={
    Vendor={{'includeGray',FS.L.M_WORKBENCH_SELL_GRAY_JUNK},{'autoRepair',FS.L.M_WORKBENCH_REPAIR_AUTOMATICALLY},
        {'protectRare',FS.L.M_WORKBENCH_PROTECT_RARE_ITEMS},{'report',FS.L.M_WORKBENCH_SALE_REPORTS}},
    Bags={{'showCooldowns',FS.L.M_WORKBENCH_SHOW_ITEM_COOLDOWNS},{'showNewLoot',FS.L.M_WORKBENCH_SHOW_NEW_MARKERS},
        {'showEmpty',FS.L.M_WORKBENCH_SHOW_EMPTY_SLOTS},{'replaceNative',FS.L.M_WORKBENCH_REPLACE_NATIVE_BAGS}},
    Gear={{'showButton',FS.L.M_WORKBENCH_SHOW_GEAR_BUTTON},{'warn',FS.L.M_WORKBENCH_LOW_DURABILITY_WARNING}},
    UnitFrames={{'showPet',FS.L.M_WORKBENCH_SHOW_PET_FRAME},{'showFocus',FS.L.M_WORKBENCH_SHOW_FOCUS_FRAME},
        {'showParty',FS.L.M_WORKBENCH_SHOW_PARTY_FRAMES},{'showRaid',FS.L.M_WORKBENCH_SHOW_RAID_FRAMES}},
    ActionBars={{'menu',FS.L.M_WORKBENCH_MAIN_MENU}},
}
local extraFields={
    Chat={{'keywordsEnabled',FS.L.M_WORKBENCH_KEYWORD_HIGHLIGHTS},{'captureChat',FS.L.M_WORKBENCH_CAPTURE_SESSION_CHAT}},
    Social={{'trackGroups',FS.L.M_WORKBENCH_REMEMBER_RECENT_GROUPS}},
    Guild={{'showPrivateNotes',FS.L.M_WORKBENCH_SHOW_LOCAL_GUILD_NOTES}},
    Workbench={{'nativeWindows','FS2 game windows / '..FS.L.M_WORKBENCH_STYLE_GAME_POPUP_WINDOWS_OFF_RESTORES}},
}
function E:SettingsIndex(onlyOwner)
    local rows,seen={},{}; local function caption(owner) return (FS.modules[owner] and FS.modules[owner].title) or ({Gear=FS.L.M_WORKBENCH_GEAR_DURABILITY,ActionBars=FS.L.M_WORKBENCH_ACTION_BARS,UnitFrames=FS.L.M_WORKBENCH_UNIT_FRAMES,Character=FS.L.M_WORKBENCH_CHARACTER_INFO,Workbench=FS.L.M_WORKBENCH_MORE_TOOLS})[owner] or owner end
    local function add(owner,key,label,ref,option)
        local id=owner..':'..key; if seen[id] then return end; seen[id]=true
        local value=FS.Compatibility:WindowOption(owner,key,ref[key])
        if key=="enabled" and FS.modules[owner] then value=FS:IsModuleEnabled(owner) end
        rows[#rows+1]={id=owner..':'..key,owner=owner,key=key,ref=ref,option=option,label=label,text=caption(owner)..' | '..label..': '..tostring(value)}
    end
    local function addModule(name,module)
        if name~='Workbench' then rows[#rows+1]={id=name..':settings',owner=name,key='',ref={},option={},label=FS.L.M_WORKBENCH_MODULE_SETTINGS,text=caption(name)..FS.L.M_WORKBENCH_OPEN_MODULE_SETTINGS} end
        local ref=module.key and FS.db[module.key]
        if ref and name~='Workbench' then
            for _,o in ipairs(module.options or {}) do add(name,o.key,o.label,ref,o) end
            for _,group in ipairs(module.designGroups or {}) do for _,o in ipairs(group.options) do add(name,o.key,o.label,ref,o) end end
            for _,o in ipairs(moduleFields[name] or {}) do add(name,o[1],o[2],ref,{key=o[1],label=o[2]}) end
            local defaults=FS.defaults[module.key] or {}
            for key,value in pairs(defaults) do if type(value)~='table' and key~='uiVersion' then local label=key:gsub('(%l)(%u)','%1 %2'); label=label:sub(1,1):upper()..label:sub(2); add(name,key,label,ref,{key=key}) end end
        end
    end
    local function addExtras(name,fields)
        for _,o in ipairs(fields) do add(name,o[1],o[2],FS.db.extras,{key=o[1]}) end
    end
    if onlyOwner then
        if FS.modules[onlyOwner] then addModule(onlyOwner,FS.modules[onlyOwner]) end
        if extraFields[onlyOwner] then addExtras(onlyOwner,extraFields[onlyOwner]) end
    else
        for name,module in FS:EachModule() do addModule(name,module) end
        for name,fields in pairs(extraFields) do addExtras(name,fields) end
    end
    if not onlyOwner or onlyOwner=='Typography' then
        for _,o in ipairs(FS.Typography.options) do add('Typography',o.key,o.label,FS.db.typography.global,o) end
    end
    table.sort(rows,function(a,b) return a.id<b.id end); return rows
end
local function showEditor(f,title)
    if FS:UseToolPage(f) then
        if not FS:ShowToolPage(f,title) then return end
    else
        FS:CloseOtherWindows(f); f:Show()
    end
    return f
end
function E:Form(title,fields,save,actionLabel,onReturn,owner)
    if not self:Allowed() then FS:Print(FS.Text.leaveCombat); return end
    local f=self.form
    if not f then
        f=CreateFrame('Frame','ForeverSuiteEditForm',UIParent,'BackdropTemplate'); self.form=f; f:SetSize(720,400); f:SetPoint('CENTER'); f:SetClampedToScreen(true); f:SetFrameStrata('DIALOG'); f:EnableMouse(true)
        local icon=FS.Eclipse:Icon(f,"Sliders",24); icon:SetPoint("TOPLEFT",24,-20)
        f.heading=H:Label(f,'',62,-20,634); f.heading.fsFace=FS.boldFont; FS:ApplyFont(f.heading,18)
        f.edits={}; f.labels={}; f.status=H:Label(f,'',24,-300,672)
        f.save=H:Button(f,FS.Text.apply,24,-350,320,function()
            if not E:Allowed() then f.status:SetText(FS.Text.leaveCombat); return end
            local values={}; for i=1,f.fieldCount do values[i]=f.edits[i]:GetText() end
            local returnAction=f.returnAction
            local ok,message=f.saveAction(unpack(values)); if ok then f:Hide(); if not (E.dialog and E.dialog:IsShown()) then if returnAction then returnAction() else W:ShowWindow() end end else f.status:SetText(message or FS.L.M_WORKBENCH_CHECK_THE_ENTERED_VALUES) end
        end)
        f.cancel=H:Button(f,FS.Text.cancel,376,-350,320,function() local returnAction=f.returnAction; f:Hide(); if returnAction then returnAction() else W:ShowWindow() end end)
        FS.Eclipse:StyleButton(f.save,"Check"); FS.Eclipse:StyleButton(f.cancel,"Close")
        f:SetScript('OnHide',function() f.saveAction=nil;f.returnAction=nil end); UISpecialFrames[#UISpecialFrames+1]='ForeverSuiteEditForm'
    end
    f:Hide(); f.saveAction=save;f.returnAction=onReturn;f.fsFontModule=owner or W.activeOwner or 'Workbench'; f.fieldCount=math.min(8,#fields); FS.Eclipse:Surface(f,"window"); FS:FontTree(f)
    f.heading:SetText(title); f.save:SetText(actionLabel or FS.Text.apply); f.status:SetText('')
    local y=math.max(62,20+H:TextHeight(f.heading,634,3)+18)
    for i=1,f.fieldCount do
        local spec=fields[i]
        if not f.labels[i] then f.labels[i]=H:Label(f,'',24,0,672); f.edits[i]=T:Edit(f,24,0,672) end
        local label,edit=f.labels[i],f.edits[i]; label:SetText(spec.label); label:ClearAllPoints(); label:SetPoint('TOPLEFT',24,-y); label:Show(); y=y+H:TextHeight(label,672,2)+8
        FS:ApplyFont(edit); local _,size=edit:GetFont(); edit:SetHeight(math.max(36,(size or 14)+12)); edit:ClearAllPoints(); edit:SetPoint('TOPLEFT',24,-y); edit:SetMaxLetters(spec.limit or 256); edit:SetText(tostring(spec.value or '')); edit:Show(); y=y+edit:GetHeight()+18
    end
    for i=f.fieldCount+1,#f.edits do f.edits[i]:Hide(); f.labels[i]:Hide() end
    f.status:ClearAllPoints(); f.status:SetPoint('TOPLEFT',24,-y); f.status:SetHeight(44); y=y+44
    local height=0; for i,button in ipairs({f.save,f.cancel}) do button:ClearAllPoints(); button:SetPoint('TOPLEFT',i==1 and 24 or 376,-y); height=math.max(height,H:FitButton(button,2)) end
    f:SetHeight(y+height+24); f:SetScale(math.min(1,(UIParent:GetWidth()-32)/720,(UIParent:GetHeight()-32)/f:GetHeight()))
    return showEditor(f,title)
end
local function settingLabel(key)
    local label=key:gsub('(%l)(%u)','%1 %2')
    return (label:gsub('^%l',string.upper))
end

function E:TextDialog(title,text,readOnly,validate,apply,onReturn,reviewProfile,owner)
    if not self:Allowed() then return end
    local f=self.dialog
    if not f then
        f=CreateFrame('Frame','ForeverSuiteTextDialog',UIParent,'BackdropTemplate'); self.dialog=f; f:SetSize(760,580); f:SetPoint('CENTER'); f:SetFrameStrata('DIALOG'); f:SetClampedToScreen(true); f:EnableMouse(true)
        local icon=FS.Eclipse:Icon(f,"Scroll",24); icon:SetPoint("TOPLEFT",24,-20)
        f.heading=H:Label(f,'',62,-20,674); f.heading.fsFace=FS.boldFont; FS:ApplyFont(f.heading,18)
        f.scrollBox=CreateFrame('Frame',nil,f,'BackdropTemplate'); f.scrollBox:SetSize(712,374); f.scrollBox:EnableMouse(true)
        if f.scrollBox.SetClipsChildren then f.scrollBox:SetClipsChildren(true) end
        f.scroll=T:ScrollFrame(f.scrollBox); f.scroll:SetSize(684,366); f.scroll:SetPoint('TOPLEFT',4,-4); f.scroll:EnableMouse(true)
        if f.scroll.SetClipsChildren then f.scroll:SetClipsChildren(true) end
        f.measure=f:CreateFontString(nil,'OVERLAY'); f.measure:Hide(); f.measure:SetWidth(678); f.measure:SetHeight(0)
        local edit=CreateFrame('EditBox',nil,f.scroll); f.edit=edit; edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetWidth(678); edit:SetHeight(366); edit:SetMaxLetters(200000); FS:ApplyFont(edit,12); f.scroll:SetScrollChild(edit)
        edit:SetScript('OnMouseDown',function(b) b:SetFocus() end)
        edit:SetScript('OnEscapePressed',function(b) b:ClearFocus() end)
        f.scrollBox:SetScript('OnMouseDown',function() edit:SetFocus() end)
        f.scroll:SetScript('OnMouseDown',function() edit:SetFocus() end)
        -- Raised control shield prevents tall multi-line EditBox scroll children from intercepting clicks on buttons below.
        f.controls=CreateFrame('Frame',nil,f); f.controls:EnableMouse(true)
        f.status=H:Label(f.controls,'',24,-444,712)
        function f:ResizeText()
            local _,size=self.edit:GetFont(); size=size or 12; local value=self.edit:GetText() or ''; local _,breaks=value:gsub('\n','')
            local height=(math.ceil(#value/math.max(1,math.floor(678/(size*.65))))+breaks+1)*(size+3)
            if self.measure.GetStringHeight then
                self.measure:SetFont(self.edit:GetFont()); self.measure:SetText(value)
                local measured=self.measure:GetStringHeight(); if T:Number(measured) then height=math.max(height,measured+size+8) end
            end
            self.textHeight=height
            self.edit:SetHeight(math.max(self.scroll:GetHeight(),height))
            if self.scroll.UpdateScrollChildRect then self.scroll:UpdateScrollChildRect() end
            T:SyncTextScroll(self.scroll,nil,self.edit)
        end
        function f:UpdateReview()
            local review=self.reviewProfile and self.candidate
            self.reviewText:SetShown(not not review)
            for _,button in ipairs(self.reviewButtons) do button:SetShown(not not review) end
            if self.selectAll then self.selectAll:SetShown(not not review) end
            if not review then return end
            local section=review.sections[self.sectionIndex]
            local count=0
            for _ in pairs(review.selected) do count=count+1 end
            local labels={}
            for i=1,math.min(6,#section.changes) do labels[i]=settingLabel(section.changes[i]) end
            local fields=table.concat(labels,', ')
            if #section.changes>6 then fields=fields..(FS.L.M_WORKBENCH_AND_D_MORE):format(#section.changes-6) end
            self.reviewText:SetText((FS.L.M_WORKBENCH_D_D_S_D_SELECTED_N):format(
                self.sectionIndex,#review.sections,settingLabel(section.key),count,fields~='' and fields or FS.L.M_WORKBENCH_VALUE_CHANGED))
            self.reviewButtons[1]:SetEnabled(self.sectionIndex>1)
            self.reviewButtons[2]:SetText(review.selected[section.key] and FS.L.M_WORKBENCH_INCLUDED_CLICK_TO_REMOVE or FS.L.M_WORKBENCH_INCLUDE_SECTION)
            self.reviewButtons[3]:SetEnabled(self.sectionIndex<#review.sections)
            if self.selectAll then self.selectAll:SetText(count==#review.sections and FS.L.M_WORKBENCH_CLEAR_ALL or FS.L.M_WORKBENCH_SELECT_ALL) end
            self.apply:SetEnabled(count>0)
        end
        f.reviewText=H:Label(f.controls,'',24,-480,712)
        f.reviewButtons={
            H:Button(f.controls,FS.L.M_WORKBENCH_PREVIOUS_SECTION,24,-500,170,function() f.sectionIndex=f.sectionIndex-1; f:UpdateReview(); f:Layout() end),
            H:Button(f.controls,FS.L.M_WORKBENCH_INCLUDE_SECTION,204,-500,170,function()
                local review=f.candidate
                local key=review.sections[f.sectionIndex].key
                review.selected[key]=not review.selected[key] or nil
                f:UpdateReview(); f:Layout()
            end),
            H:Button(f.controls,FS.L.M_WORKBENCH_NEXT_SECTION,384,-500,170,function() f.sectionIndex=f.sectionIndex+1; f:UpdateReview(); f:Layout() end),
        }
        f.selectAll=H:Button(f.controls,FS.L.M_WORKBENCH_SELECT_ALL,564,-500,170,function()
            local review=f.candidate; if not review then return end
            local count=0; for _ in pairs(review.selected) do count=count+1 end
            if count==#review.sections then
                review.selected={}
            else
                for _,section in ipairs(review.sections) do review.selected[section.key]=true end
            end
            f:UpdateReview(); f:Layout()
        end)
        f.preview=H:Button(f.controls,FS.Text.preview,24,-520,210,function()
            if f.readOnly then edit:SetFocus(); edit:HighlightText(); return end
            edit:ClearFocus()
            local current=edit:GetText() or ''
            f.lastText=current
            local data,message,incoming=f.validate(current); f.candidate=data; f.sectionIndex=1
            f.previewIncoming=(data and data.incoming) or (f.reviewProfile and type(incoming)=='table' and incoming) or nil
            f.status:SetText(message or FS.L.M_WORKBENCH_INVALID_IMPORT); f.apply:SetEnabled(data~=nil); f:UpdateReview(); f:Layout()
        end)
        f.apply=H:Button(f.controls,FS.Text.apply,274,-520,210,function()
            if not E:Allowed() then f.status:SetText(FS.Text.leaveCombat); return end
            edit:ClearFocus()
            local returnAction=f.returnAction
            if not f.candidate or not f.applyAction then return end
            local applied,message=f.applyAction(f.candidate)
            if applied then f:Hide(); if returnAction then returnAction() else W:ShowWindow() end
            elseif message then f.status:SetText(message); f:Layout() end
        end)
        f.cancel=H:Button(f.controls,FS.Text.cancel,524,-520,210,function() edit:ClearFocus(); local returnAction=f.returnAction; f:Hide(); if returnAction then returnAction() else W:ShowWindow() end end)
        FS.Eclipse:StyleButton(f.preview,"Eye")
        FS.Eclipse:StyleButton(f.apply,"Check"); FS.Eclipse:StyleButton(f.cancel,"Close")
        edit:SetScript('OnTextChanged',function()
            if f.clearingText then return end
            local current=edit:GetText() or ''
            f:ResizeText()
            if not f.readOnly and current~=f.lastText then
                f.lastText=current
                f.candidate=nil; f.previewIncoming=nil; f.apply:SetEnabled(false)
                if f.reviewProfile then f.status:SetText(FS.L.M_WORKBENCH_PASTE_A_FOREVERSUITE_EXPORT_THEN_CLICK); f:UpdateReview(); f:Layout() end
            end
        end)
        function f:Layout()
            local baseLevel=self:GetFrameLevel()
            self.scrollBox:SetFrameLevel(baseLevel+1); self.scroll:SetFrameLevel(baseLevel+2); self.edit:SetFrameLevel(baseLevel+3)
            self.controls:SetFrameLevel(baseLevel+10)
            for _,button in ipairs({self.reviewButtons[1],self.reviewButtons[2],self.reviewButtons[3],self.selectAll,self.preview,self.apply,self.cancel}) do
                button:SetFrameLevel(baseLevel+12)
            end
            self.scrollTop=math.max(60,20+H:TextHeight(self.heading,674,2)+12)
            local showVisual=self.reviewProfile and type(self.previewIncoming)=='table' and FS.LayoutPresets and FS.LayoutPresets.PreviewSettings
            local boxHeight=showVisual and 78 or 374
            self.scrollBox:SetSize(712,boxHeight); self.scroll:SetSize(684,boxHeight-8)
            self.edit:SetHeight(math.max(boxHeight-8,self.textHeight or 0))
            if self.scroll.UpdateScrollChildRect then self.scroll:UpdateScrollChildRect() end
            T:SyncTextScroll(self.scroll,nil,self.edit)
            self.scrollBox:ClearAllPoints(); self.scrollBox:SetPoint('TOPLEFT',24,-self.scrollTop)
            local controlsTop=self.scrollTop+boxHeight+8
            if showVisual then
                if not self.layoutPreview then self.layoutPreview=FS.LayoutPresets:CreatePreview(self) end
                self.layoutPreview:SetWidth(712)
                self.layoutPreview:SetFrameLevel(baseLevel+8)
                self.layoutPreview:ClearAllPoints(); self.layoutPreview:SetPoint('TOPLEFT',24,-controlsTop)
                FS.LayoutPresets:PreviewSettings(self.layoutPreview,self.previewIncoming,240)
                self.layoutPreview:Show()
                controlsTop=controlsTop+self.layoutPreview:GetHeight()+8
            elseif self.layoutPreview then
                self.layoutPreview:Hide()
            end
            self.controls:ClearAllPoints(); self.controls:SetPoint('TOPLEFT',0,-controlsTop); self.controls:SetPoint('BOTTOMRIGHT',0,0)
            self.status:ClearAllPoints(); self.status:SetPoint('TOPLEFT',24,-4)
            local y=4+H:TextHeight(self.status,712,4)+14; local height=0
            if self.reviewProfile and self.candidate then
                self.reviewText:ClearAllPoints(); self.reviewText:SetPoint('TOPLEFT',24,-y)
                y=y+H:TextHeight(self.reviewText,712,4)+10
                local row={self.reviewButtons[1],self.reviewButtons[2],self.reviewButtons[3],self.selectAll}
                for i,button in ipairs(row) do
                    button:ClearAllPoints(); button:SetPoint('TOPLEFT',({24,204,384,564})[i],-y)
                    height=math.max(height,H:FitButton(button,2))
                end
                y=y+height+14; height=0
            end
            y=FS.modules.Profiles:LayoutVendorConsent(self,24,y,712)
            for i,button in ipairs({self.preview,self.apply,self.cancel}) do button:ClearAllPoints(); button:SetPoint('TOPLEFT',({24,274,524})[i],-y); height=math.max(height,H:FitButton(button,2)) end
            self:SetHeight(controlsTop+y+height+24)
            if self.fsToolDock then FS:LayoutConfigText()
            else self:SetScale(math.min(1,(UIParent:GetWidth()-32)/760,(UIParent:GetHeight()-32)/self:GetHeight())) end
        end
        f:SetScript('OnHide',function()
            f.candidate=nil; f.previewIncoming=nil; f.validate=nil; f.applyAction=nil; f.returnAction=nil; f.lastText=nil
            if f.layoutPreview then f.layoutPreview:Hide() end
            f.clearingText=true
            f.edit:SetText('')
            f.clearingText=nil
        end)
        UISpecialFrames[#UISpecialFrames+1]='ForeverSuiteTextDialog'
    end
    f:Hide(); FS.Eclipse:Surface(f,"window"); f.fsFontModule=owner or W.activeOwner or 'Workbench'; FS:FontTree(f); f.readOnly=readOnly; f.validate=validate; f.applyAction=apply; f.returnAction=onReturn; f.candidate=nil; f.previewIncoming=nil; f.reviewProfile=reviewProfile
    f.heading:SetText(title)
    f.lastText=text or ''; f.clearingText=true; f.edit:SetText(f.lastText); f.clearingText=nil
    f.status:SetText(readOnly and FS.L.M_WORKBENCH_SELECT_ALL_THEN_CTRL_C_TO or FS.L.M_WORKBENCH_PASTE_A_FOREVERSUITE_EXPORT_THEN_PREVIEW)
    f.preview:SetText(readOnly and FS.L.M_WORKBENCH_SELECT_ALL or FS.Text.preview); f.apply:SetShown(not readOnly); f.apply:SetEnabled(false); f.cancel:SetText(readOnly and FS.Text.close or FS.Text.cancel)
    f:ResizeText(); f:UpdateReview(); f:Layout(); T:SyncTextScroll(f.scroll,0,f.edit)
    return showEditor(f,title)
end
local function row(id,text,kind,data) local r=data or {}; r.id=id; r.text=text; r.kind=kind; return r end
local function gatherRows(filter)
    local P=FS.modules.Professions
    local rows={}
    if not FS:IsModuleEnabled('Professions') then return rows,"Enable Professions to browse gathering routes." end
    local catalog,complete=P:LoadGatheringCatalog()
    for order,profession in ipairs(P.gatheringOrder) do
        if filter=='All' or filter==profession then
            for i,route in ipairs(catalog[profession] or {}) do
                local caption=("%s %d–%d  ·  %s  ·  %s"):format(profession,route.min,route.max,route.zone,route.node)
                local start=route.stops[1]
                local hint=("%d stops. Start at %.1f, %.1f."):format(#route.stops,start[1]*100,start[2]*100)
                if route.faction then hint=hint.." "..route.faction end
                rows[#rows+1]=row('preset:'..profession..':'..i,caption,'gather-preset',{
                    profession=profession,order=order,route=route,detailLine=hint,
                    listCaption=("%s  ·  %s %d–%d\n%s"):format(route.zone,profession,route.min,route.max,route.node),
                    searchText=caption.." "..(route.faction or "").." "..profession.." "..route.zone})
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.order~=b.order then return a.order<b.order end
        if a.route.min~=b.route.min then return a.route.min<b.route.min end
        return a.text<b.text
    end)
    local status=not complete and "Starter routes only. Enable the FS2 profession data addon for the full list."
        or E.gathering and "Finish your current gathering run before choosing another route."
        or "Load route fills the waypoint queue. Start run also tracks your loot."
    return rows,status
end
local function changeGatherFilter(self,filter)
    self.gatherFilter=filter
    self.page,self.selected=1,nil
    if self.window then
        self.window.fsChangingView=true
        self.window.search:SetText('')
        self.window.fsChangingView=nil
    end
end
function W:ReadTrainer()
    local frame=ClassTrainerFrame
    if not frame or (frame.IsForbidden and frame:IsForbidden()) or not frame:IsShown() then
        return nil,FS.L.M_WORKBENCH_OPEN_A_CLASS_PET_OR_PROFESSION
    end
    local count=T:Call(GetNumTrainerServices)
    if not T:Number(count) or type(GetTrainerServiceInfo)~='function' then
        return nil,FS.L.M_WORKBENCH_THIS_TRAINER_DOES_NOT_EXPOSE_A
    end
    local filter=T:Call(GetTrainerServiceTypeFilter,'available')
    if filter==false or filter==0 then return nil,FS.L.M_WORKBENCH_ENABLE_AVAILABLE_IN_THE_GAME_TRAINER end
    local data={available={},learned={},total=0,unknown=0,truncated=count>1000}
    for index=1,math.min(1000,count) do
        local name,second,third,_,serviceRank=T:Call(GetTrainerServiceInfo,index)
        local forever=type(third)=='number' or (third==nil and (second=='available' or second=='used'))
        local category=forever and second or third
        local rank=T:Text(forever and serviceRank or second)
        local key=T:Text(name)..'\031'..rank
        if T:Text(name)~='' and category=='available' then
            local cost,talent,profession=T:Call(GetTrainerServiceCost,index)
            -- Forever returns coin/training-point cost plus a new-profession flag.
            -- Older clients returned coin, talent-point and profession-slot costs.
            if type(talent)=='boolean' then profession=talent and 1 or 0;talent=0 end
            local petType=Enum and Enum.TrainerType and Enum.TrainerType.Pet
            local pet=petType~=nil and T:Call(C_Trainer and C_Trainer.GetTrainerType)==petType
            local petPoints=pet and T:Number(cost) and cost>0
            local price=FS.L.M_WORKBENCH_COST_UNAVAILABLE
            if T:Number(cost) and cost>=0 then
                if not petPoints then data.total=data.total+cost end
                price=petPoints and (cost..FS.L.M_WORKBENCH_PET_TRAINING_POINTS) or cost==0 and 'Free' or FS.modules.Vendor:Money(cost)
                if T:Number(talent) and talent>0 then price=price..' + '..talent..FS.L.M_WORKBENCH_TALENT_POINTS end
                if T:Number(profession) and profession>0 then price=price..' + '..profession..FS.L.M_WORKBENCH_PROFESSION_SLOTS end
            else data.unknown=data.unknown+1 end
            local coinsOnly=not petPoints and (talent==nil or talent==0) and (profession==nil or profession==0)
            data.available[#data.available+1]={
                key=key,index=index,cost=cost,coinsOnly=coinsOnly and T:Number(cost) and cost>=0,
                text=name..(rank~='' and ' ('..rank..')' or '')..' | '..price,
            }
        elseif T:Text(name)~='' and category=='used' then
            data.learned[key]=true
        end
    end
    return data
end
function W:TrainerPreview(rows)
    local data,message=self:ReadTrainer()
    if not data then return message end
    for _,entry in ipairs(data.available) do rows[#rows+1]=row(entry.index,entry.text,'trainer') end
    if #rows==0 then return FS.L.M_WORKBENCH_NO_AVAILABLE_TRAINING_IS_VISIBLE_IN end
    return #rows..FS.L.M_WORKBENCH_AVAILABLE_IN_THE_CURRENT_TRAINER_LIST..((data.unknown>0 or data.truncated) and FS.L.M_WORKBENCH_KNOWN_COIN_SUBTOTAL or FS.L.M_WORKBENCH_TOTAL_COIN_COST)..
        FS.modules.Vendor:Money(data.total)..FS.L.M_WORKBENCH_TRAIN_ALL_COVERS_SKILLS_WITH_KNOWN
end
local function trainingPlan(data)
    if not data or data.truncated then return end
    local entries,seen,total={}, {}, 0
    for _,entry in ipairs(data.available) do
        if seen[entry.key] or data.learned[entry.key] then return end
        seen[entry.key]=true
        if entry.coinsOnly then
            entries[#entries+1]=entry
            total=total+entry.cost
        end
    end
    return entries,total
end
function W:TrainingPlan(data) return trainingPlan(data) end
function W:StopTraining(message)
    local batch=self.training
    if not batch then return end
    self.training=nil
    if FS.Training then FS.Training:Refresh() end
    FS:Print(FS.L.M_WORKBENCH_TRAINING..batch.completed..FS.L.M_WORKBENCH_CONFIRMED..message)
    if self.window and self.window:IsShown() then self:Refresh() end
end
function W:TrainNext(batch)
    if self.training~=batch then return end
    local context=batch.owner and FS.Training and FS.Training:Allowed(batch.owner)
        or not batch.owner and self.window and self.window:IsShown() and self:Data().view=='Trainer preview'
    if not E:Allowed() or not context then
        self:StopTraining(FS.L.M_WORKBENCH_TRAINING_INTERRUPTED); return
    end
    local approved=batch.entries[batch.completed+1]
    if not approved then self:StopTraining('Finished.'); return end
    local data=self:ReadTrainer()
    local balance=T:Call(GetMoney)
    if not data or data.truncated or not T:Number(balance) then self:StopTraining(FS.L.M_WORKBENCH_TRAINER_OR_FUNDS_UNAVAILABLE); return end
    local current
    for _,entry in ipairs(data.available) do
        if entry.key==approved.key then
            if current then self:StopTraining(FS.L.M_WORKBENCH_THE_TRAINER_LIST_CHANGED); return end
            current=entry
        end
    end
    if not current or not current.coinsOnly or current.cost~=approved.cost or balance<approved.cost then
        self:StopTraining(FS.L.M_WORKBENCH_THE_TRAINER_LIST_PRICES_OR_AVAILABLE); return
    end
    local ok,result=pcall(BuyTrainerService,current.index)
    if not ok or result==false then self:StopTraining(FS.L.M_WORKBENCH_THE_GAME_REJECTED_A_TRAINING_REQUEST); return end
    local attempts=0
    local function verify()
        if self.training~=batch then return end
        local after=self:ReadTrainer()
        if not E:Allowed() or not after then self:StopTraining(FS.L.M_WORKBENCH_TRAINING_INTERRUPTED); return end
        local stillAvailable=false
        for _,entry in ipairs(after.available) do if entry.key==approved.key then stillAvailable=true; break end end
        local money=T:Call(GetMoney)
        local paid=approved.cost>0 and T:Number(money) and balance-money==approved.cost
        if not stillAvailable and (after.learned[approved.key] or paid) then
            batch.completed=batch.completed+1
            self:TrainNext(batch)
        else
            attempts=attempts+1
            if attempts<20 then C_Timer.After(.15,verify) else self:StopTraining(FS.L.M_WORKBENCH_THE_LAST_REQUEST_COULD_NOT_BE); end
        end
    end
    C_Timer.After(.15,verify)
end
function W:ConfirmTraining(owner)
    if self.training or type(BuyTrainerService)~='function' then self.status=FS.L.M_WORKBENCH_BULK_TRAINING_IS_UNAVAILABLE_RIGHT_NOW; return end
    local entries,total=trainingPlan(self:ReadTrainer())
    if not entries or #entries==0 then self.status=FS.L.M_WORKBENCH_NO_UNAMBIGUOUS_TRAINING_WITH_A_KNOWN; return end
    local revision=self.trainerRevision
    if owner and (not FS.Training or not FS.Training:Allowed(owner)) then return end
    E:Form((FS.L.M_WORKBENCH_TRAIN_D_SKILLS_FOR_S):format(#entries,FS.modules.Vendor:Money(total)),{},function()
        local current=trainingPlan(self:ReadTrainer())
        if self.training or self.trainerRevision~=revision or not current or #current~=#entries or (owner and not FS.Training:Allowed(owner)) then
            return false,FS.L.M_WORKBENCH_THE_TRAINER_LIST_CHANGED_REFRESH_THE
        end
        for index,entry in ipairs(current) do
            if entry.key~=entries[index].key or entry.cost~=entries[index].cost then
                return false,FS.L.M_WORKBENCH_THE_TRAINER_LIST_CHANGED_REFRESH_THE
            end
        end
        local balance=T:Call(GetMoney)
        if not T:Number(balance) or balance<total then return false,FS.L.M_WORKBENCH_YOU_DO_NOT_HAVE_ENOUGH_READABLE end
        local batch={entries=entries,completed=0,owner=owner}
        self.training=batch
        if FS.Training then FS.Training:Refresh() end
        C_Timer.After(0,function() self:TrainNext(batch) end)
        return true
    end,FS.L.M_WORKBENCH_TRAIN_SKILLS,owner and function() FS.Training:Refresh() end or nil,owner and 'QoL' or nil)
end
function W:WishlistForm(instance,boss,item)
    return E:Form(FS.L.M_WORKBENCH_ADD_LOOT_GOAL,{
        {label=FS.L.M_WORKBENCH_DUNGEON_RAID_QUEST_OR_VENDOR,value=instance or '',limit=80},
        {label=FS.L.M_WORKBENCH_BOSS_OR_LOOT_SOURCE_OPTIONAL,value=boss or '',limit=80},
        {label=FS.L.M_WORKBENCH_ITEM_ID,value=item or '',limit=9},
    },function(name,source,id) return E:AddWishlistItem(name,source,id) end,FS.L.M_WORKBENCH_ADD_TO_WISHLIST)
end
function W:FocusWishlistGoal(key)
    self:Choose('Gear Wishlist')
    for i,entry in ipairs(self.rows) do
        if entry.id==key then
            self.selected=entry
            self.page=math.ceil(i/#self.window.cells)
            self:Render()
            break
        end
    end
end
local function recordedAt(stamp)
    return T:Number(stamp) and stamp>0 and T:Call(date,'%d %b %Y %H:%M',stamp) or FS.L.M_WORKBENCH_DATE_UNKNOWN
end
-- "MAGE" -> "Mage"; the client's own class names are used when it provides them.
local function className(file)
    file=T:Text(file)
    if file=='' then return nil end
    local names=_G.LOCALIZED_CLASS_NAMES_MALE
    local localized=type(names)=='table' and T:Text(names[file]) or ''
    if localized~='' then return localized end
    return file:sub(1,1)..file:sub(2):lower()
end
local function reputationLine(item,watchedName,filter)
    if type(item)~='table' or T:Text(item.name)=='' or not T:Number(item.standing) then return end
    local watched=item.watched==true or item.name==watchedName
    local exalted=item.standing==8
    if (filter=='Watched' and not watched) or (filter=='Exalted' and not exalted) or (filter=='In progress' and exalted) then return end
    local standing=E.standingNames[item.standing] or (FS.L.M_WORKBENCH_STANDING..item.standing)
    local progress
    if exalted and (not T:Number(item.max) or item.max<=0) then progress='Max'
    elseif not T:Number(item.value) then return
    elseif T:Number(item.max) and item.max>0 then
        local pct=math.floor(math.max(0,math.min(100,item.value/item.max*100))+.5)
        progress=item.value..' / '..item.max..' ('..pct..'%)'
    else progress=tostring(item.value) end
    return (watched and FS.L.M_WORKBENCH_WATCHED or '')..item.name..' | '..standing..' | '..progress
end
local function achievementSummary(a)
    if type(a)=='table' and T:Number(a.completed) and T:Number(a.total) and T:Number(a.points) then
        return a.completed..' / '..a.total..FS.L.M_WORKBENCH_COMPLETED_2..a.points..FS.L.M_WORKBENCH_PTS
    end
end
function W:CharacterRecordText(record)
    local lines={}
    local class,faction=className(record.class),T:Text(record.faction)
    if T:Number(record.level) or class or faction~='' then
        lines[#lines+1]=FS.L.M_WORKBENCH_CHARACTER..(T:Number(record.level) and FS.L.M_WORKBENCH_LEVEL_2..record.level or FS.L.M_WORKBENCH_LEVEL_UNKNOWN)..(class and ' '..class or '')..(faction~='' and ' | '..faction or '')
    end
    if T:Number(record.lastSeen) then lines[#lines+1]=FS.L.M_WORKBENCH_LAST_SEEN_3..recordedAt(record.lastSeen) end
    FS.Alts:Report(record,lines,recordedAt)
    if #lines>0 then lines[#lines+1]='' end
    local gear=record.gear
    if type(gear)=='table' and type(gear.items)=='table' then
        lines[#lines+1]=FS.L.M_WORKBENCH_GEAR_2..recordedAt(gear.time)
        if T:Number(gear.level) then lines[#lines+1]=(FS.L.M_WORKBENCH_AVERAGE_ITEM_LEVEL_1F):format(gear.level) end
        if T:Number(gear.lowest) then lines[#lines+1]=(FS.L.M_WORKBENCH_LOWEST_DURABILITY_0F):format(gear.lowest) end
        for _,item in ipairs(gear.items) do
            if type(item)=='table' then
                local name=T:Text(item.name)
                if name=='' then name=T:Number(item.id) and (FS.L.M_WORKBENCH_ITEM..item.id) or FS.L.M_WORKBENCH_ITEM_DETAILS_UNAVAILABLE end
                local level=T:Number(item.level) and (FS.L.M_WORKBENCH_ITEM_LEVEL..item.level) or ''
                lines[#lines+1]=T:Text(item.slot)..': '..name..level
            end
        end
    else lines[#lines+1]=FS.L.M_WORKBENCH_GEAR_NO_READABLE_RECORD end
    lines[#lines+1]=''
    local professions=record.professions
    if type(professions)=='table' and type(professions.items)=='table' then
        lines[#lines+1]=FS.L.M_WORKBENCH_PROFESSIONS_2..recordedAt(professions.time)
        if #professions.items==0 then lines[#lines+1]=FS.L.M_WORKBENCH_NO_LEARNED_PROFESSIONS_WERE_REPORTED end
        for _,profession in ipairs(professions.items) do
            if type(profession)=='table' and T:Text(profession.name)~='' and T:Number(profession.skill) and T:Number(profession.maximum) then
                lines[#lines+1]=profession.name..': '..profession.skill..' / '..profession.maximum
            end
        end
    else lines[#lines+1]=FS.L.M_WORKBENCH_PROFESSIONS_NO_READABLE_RECORD end
    lines[#lines+1]=''
    local reps=record.reputations
    local before=#lines
    if type(reps)=='table' and type(reps.items)=='table' then
        for _,item in ipairs(reps.items) do
            local label=reputationLine(item,reps.watched)
            if label then
                if #lines==before then lines[#lines+1]=FS.L.M_WORKBENCH_REPUTATIONS..recordedAt(reps.time) end
                lines[#lines+1]=label
            end
        end
    end
    if #lines==before then lines[#lines+1]=FS.L.M_WORKBENCH_REPUTATIONS_NO_READABLE_RECORD end
    lines[#lines+1]=''
    local summary=achievementSummary(record.achievements)
    if summary then
        lines[#lines+1]=FS.L.M_WORKBENCH_ACHIEVEMENTS..recordedAt(record.achievements.time)
        lines[#lines+1]=summary
    else lines[#lines+1]=FS.L.M_WORKBENCH_ACHIEVEMENTS_NO_READABLE_RECORD end
    lines[#lines+1]=''
    local bags=record.bags
    if type(bags)=='table' and type(bags.counts)=='table' then
        lines[#lines+1]=FS.L.M_WORKBENCH_BAGS_2..recordedAt(bags.time or record.time)
        local items={}
        for id,count in pairs(bags.counts) do
            if T:Number(id) and T:Number(count) then
                local name=T:Text(T:Call(C_Item and C_Item.GetItemInfo,id))
                items[#items+1]=(name~='' and name or FS.L.M_WORKBENCH_ITEM..id)..' x'..count
            end
        end
        table.sort(items)
        if #items==0 then lines[#lines+1]=FS.L.M_WORKBENCH_BAGS_WERE_EMPTY_WHEN_RECORDED end
        for _,item in ipairs(items) do lines[#lines+1]=item end
    else lines[#lines+1]=FS.L.M_WORKBENCH_BAGS_NO_READABLE_RECORD end
    return table.concat(lines,'\n')
end
function W:NextStepRows()
    local d=E:Data()
    local rows={}
    local function add(order,id,text,data)
        data.order=order
        rows[#rows+1]=row(id,text,'next-step',data)
    end
    local auction,professions=FS.modules.AuctionHouse,FS.modules.Professions
    if professions.materials and professions.planRecipe then
        local name=T:Text(professions.planRecipe.name)
        add(1,'craft',name~='' and (FS.L.M_WORKBENCH_CRAFTING_REVIEW_MATERIALS_FOR..name) or FS.L.M_WORKBENCH_CRAFTING_REVIEW_RECIPE_MATERIALS,{module='Professions'})
    end
    for id,count in pairs(auction:Data().shopping) do
        if T:Number(id) and id>0 and T:Number(count) and count>0 then
            local _,missing=auction:ShoppingQuantity(id,count)
            if missing==nil or missing>0 then
                local name,link=T:Call(C_Item and C_Item.GetItemInfo,id)
                add(2,'shopping:'..id,FS.L.M_WORKBENCH_SHOPPING..(name or FS.L.M_WORKBENCH_ITEM..id)..(missing and (FS.L.M_WORKBENCH_NEED..missing) or FS.L.M_WORKBENCH_STOCK_UNKNOWN),
                    {module='AuctionHouse',item=id,link=link})
            end
        end
    end
    for key,goal in pairs(d.wishlist) do
        if not goal.acquired then
            local name,link=T:Call(C_Item and C_Item.GetItemInfo,goal.item)
            add(3,'wanted:'..key,FS.L.M_WORKBENCH_GEAR..(name or FS.L.M_WORKBENCH_ITEM..goal.item)..' | '..goal.instance..
                (goal.boss~='' and (' / '..goal.boss) or ''),{view='Gear Wishlist',goalKey=key,goal=goal,link=link})
        end
    end
    local activities={}
    for name in pairs(d.preparation) do activities[name]=true end
    for name in pairs(d.checklists) do activities[name]=true end
    for name in pairs(activities) do
        add(4,'prepare:'..name,FS.L.M_WORKBENCH_PREPARATION..name,{view='Dungeon preparation',activity=name})
    end
    if #d.waypointQueue>0 then
        add(5,'queue',FS.L.M_WORKBENCH_NAVIGATION..#d.waypointQueue..FS.L.M_WORKBENCH_STOPS_LEFT..d.waypointQueue[1].name,{view='Waypoint queue'})
    elseif next(d.routes) then
        add(5,'routes',FS.L.M_WORKBENCH_NAVIGATION_CHOOSE_A_SAVED_ROUTE,{view='Route Library'})
    end
    if FS.Hub:HasRecords() or FS.Hub:CharacterCount()>1 then
        add(6,'alts',FS.L.M_WORKBENCH_ALT_TRACKER_REVIEW_YOUR_CHARACTERS_GEAR,{view='Alt Tracker'})
    end
    table.sort(rows,function(a,b)
        if a.order~=b.order then return a.order<b.order end
        if a.text~=b.text then return a.text<b.text end
        return a.id<b.id
    end)
    return rows
end
local altSortNext={Name='Level',Level='Recorded',Recorded='Name'}
-- One row per known character: identity from the DataHub plus what was recorded.
-- Typing a name, realm, class or faction in the search box filters the list.
function W:AltTrackerRows()
    local rows,current,account={},E:CharacterKey(),FS.Alts:Account()
    for key,record in pairs(E:StockRecords()) do
        if type(key)=='string' and type(record)=='table' then
            local name=T:Text(record.name); if name=='' then name=key end
            local realm,faction=T:Text(record.realm),T:Text(record.faction)
            local level=T:Number(record.level) and record.level or nil
            local class=className(record.class)
            local recorded=T:Number(record.time) and record.time>0 and record.time or nil
            local seen=T:Number(record.lastSeen) and record.lastSeen>0 and record.lastSeen or nil
            local parts={name,(level and 'Lv '..level or 'Lv ?')..(class and ' '..class or '')}
            if realm~='' then parts[#parts+1]=realm end
            if type(record.gear)=='table' and T:Number(record.gear.level) then parts[#parts+1]=(FS.L.M_WORKBENCH_GEAR_1F):format(record.gear.level) end
            local details={}
            FS.Alts:Overview(record,parts,details,account,recordedAt)
            local skills,short={},{}
            local professions=type(record.professions)=='table' and record.professions.items
            if type(professions)=='table' then
                for _,skill in ipairs(professions) do
                    if type(skill)=='table' and T:Text(skill.name)~='' then
                        if #short<2 then short[#short+1]=skill.name end
                        skills[#skills+1]=skill.name..(T:Number(skill.skill) and T:Number(skill.maximum) and (' '..skill.skill..'/'..skill.maximum) or '')
                    end
                end
            end
            if #short>0 then parts[#parts+1]=table.concat(short,", ")..(#skills>2 and " +"..(#skills-2) or "") end
            if key==current then parts[#parts+1]=FS.L.M_WORKBENCH_THIS_CHARACTER end
            parts[#parts+1]=recorded and FS.L.M_WORKBENCH_RECORDED..recordedAt(recorded) or FS.L.M_WORKBENCH_NOT_RECORDED_YET
            details[#details+1]=FS.L.M_WORKBENCH_PROFESSIONS..(#skills>0 and table.concat(skills,', ') or FS.L.M_WORKBENCH_NOT_RECORDED)
            local counts=type(record.bags)=='table' and record.bags.counts
            if type(counts)=='table' then
                local kinds,total=0,0
                for _,count in pairs(counts) do if T:Number(count) then kinds=kinds+1; total=total+count end end
                details[#details+1]=FS.L.M_WORKBENCH_BAGS..total..FS.L.M_WORKBENCH_ITEMS..kinds..FS.L.M_WORKBENCH_DIFFERENT
            else details[#details+1]=FS.L.M_WORKBENCH_BAGS_NOT_RECORDED end
            if seen then details[#details+1]=FS.L.M_WORKBENCH_LAST_SEEN_2..recordedAt(seen) end
            local summary=table.concat(details,'\n')
            rows[#rows+1]=row(key,table.concat(parts,' | '),'alt',{
                record=record,detailLine=summary,
                searchText=table.concat({name,realm,class or '',faction,level and 'lv '..level or '',key,summary},' '),
                sortName=name:lower(),sortLevel=level or 0,sortRecorded=recorded or 0,sortSeen=seen or 0,
            })
        end
    end
    local mode=self.altSort or 'Name'
    table.sort(rows,function(a,b)
        if mode=='Level' and a.sortLevel~=b.sortLevel then return a.sortLevel>b.sortLevel end
        if mode=='Recorded' then
            if a.sortRecorded~=b.sortRecorded then return a.sortRecorded>b.sortRecorded end
            if a.sortSeen~=b.sortSeen then return a.sortSeen>b.sortSeen end
        end
        if a.sortName~=b.sortName then return a.sortName<b.sortName end
        return tostring(a.id)<tostring(b.id)
    end)
    return rows,FS.Alts:Status(account,#rows)
end
function W:Build()
    E:Normalize(); local d=E:Data(); local view=self:Data().view; local rows={}; local labels={FS.L.WORD_OPEN,FS.L.WORD_CHANGE,FS.L.WORD_FAVORITE}; local owner='Core'
    if view=='Character stock' then view='Alt Tracker'; self:Data().view=view end -- saved before the rename
    local valid=false; for _,v in ipairs(self.views) do if v==view then valid=true end end; if not valid then view='Settings'; self:Data().view=view end
    local entered=self.lastView~=view
    if entered and self.lastView=='Guild Tools' then
        self.guildRoster=nil; self.guildPreview=nil; self.guildEvent=nil; self.guildKey=nil; self.guildPage=nil
    end
    self.lastView=view
    if view=='Settings' or view=='Favorites' then
        for _,r in ipairs(E:SettingsIndex()) do if view=='Settings' or d.settingFavorites[r.id] then rows[#rows+1]=r end end
        self.status=FS.L.M_WORKBENCH_SEARCH_LABELS_OR_MODULE_NAMES_OPEN
    elseif view=='Profiles' then
        owner='Profiles'; labels={FS.L.M_WORKBENCH_PREVIEW_COMPARE,FS.L.M_WORKBENCH_APPLY_USE_RESTORE,FS.L.M_WORKBENCH_REMOVE_ASSIGN,"Backups"}
        rows={
            row('export',FS.L.M_WORKBENCH_EXPORT_ACTIVE_PROFILE_PRIVATE_NOTES_AND,'export'),
            row('import',FS.L.M_WORKBENCH_IMPORT_PROFILE_ENTER_A_NAME_BELOW,'import'),
            row('community-export',FS.L.M_WORKBENCH_EXPORT_COMMUNITY_PRESET_SHARE_A_NAMED,'communityExport'),
            row('community-import',FS.L.M_WORKBENCH_IMPORT_COMMUNITY_PRESET_PREVIEW_AND_CHOOSE,'communityImport'),
            row('assignment',FS.L.M_WORKBENCH_LOGIN_PROFILE..(FS.db.profiles.characters[E:CharacterKey() or ''] or FS.L.M_WORKBENCH_NOT_ASSIGNED)..FS.L.M_WORKBENCH_ASSIGN_LOGIN_CLEARS_THIS_ENTRY,'assignment')
        }
        for _,entry in ipairs(FS.modules.Profiles:CommunityPresetNames()) do
            local preset=entry.preset
            local label=FS.L.M_WORKBENCH_PRESET..preset.name
            if preset.author~='' then label=label..' | '..preset.author end
            if preset.version~='' then label=label..' | v'..preset.version end
            rows[#rows+1]=row('communityPreset:'..entry.id,label,'communityPreset',{presetId=entry.id})
        end
        for _,name in ipairs(FS.modules.Profiles:Names()) do rows[#rows+1]=row('profile:'..name,FS.L.M_WORKBENCH_PROFILE..name,'profile',{name=name}) end
        for _,b in ipairs(FS.db.profiles.backups) do rows[#rows+1]=row(b,FS.L.M_WORKBENCH_BACKUP..b.name..' | '..b.reason,'backup',{backup=b}) end
        self.status=FS.L.M_WORKBENCH_NAME_THE_RESULTING_PROFILE_BELOW_PREVIEW
    elseif view=='Next steps' then
        labels={FS.L.M_WORKBENCH_OPEN_SELECTED,FS.L.M_WORKBENCH_MARK_GEAR_ACQUIRED,FS.L.WORD_REFRESH,FS.L.M_WORKBENCH_FIND_GEAR_SOURCE}
        rows=self:NextStepRows()
        self.status=#rows>0 and FS.L.M_WORKBENCH_OPEN_AN_ENTRY_TO_CONTINUE_THE
            or FS.L.M_WORKBENCH_NO_OPEN_GOALS_ADD_ITEMS_IN
    elseif view=='Run Notes' then
        owner='Map'; labels={FS.L.M_WORKBENCH_ADD_NOTE,FS.L.M_WORKBENCH_EDIT_NOTE,FS.L.M_WORKBENCH_DELETE_NOTE,FS.L.M_WORKBENCH_DUNGEON_JOURNAL}
        local scope=self.notesInstance and self.notesInstance.name
        local filter=scope and scope:lower()
        for key,note in pairs(d.runNotes) do
            if not filter or note.instance:lower()==filter then
                local caption=(filter and '' or (note.instance..' / '))..note.boss..' | '..note.note
                rows[#rows+1]=row(key,caption,'run-note',{note=note})
            end
        end
        table.sort(rows,function(a,b) return a.id<b.id end)
        if scope then
            labels[4]=FS.L.M_WORKBENCH_BACK_TO_JOURNAL
            self.status=scope..(#rows>0 and FS.L.M_WORKBENCH_PRIVATE_BOSS_NOTES or FS.L.M_WORKBENCH_NO_NOTES_YET_USE_ADD_NOTE)
        else
            self.status=FS.L.M_WORKBENCH_PRIVATE_NOTES_CAN_APPEAR_WHEN_THE
        end
    elseif view=='Gear Planner' then
        owner='GearAdvisor'
        local milestone=self.plannerLevel or 1
        local advisor=FS.modules.GearAdvisor
        local current=T:Call(UnitLevel,'player')
        local level=milestone==1 and current or plannerLevels[milestone]
        labels={FS.L.M_WORKBENCH_ITEM_DETAILS,FS.L.M_WORKBENCH_LEVEL..(milestone==1 and FS.L.WORD_NOW or tostring(level)),FS.L.M_WORKBENCH_TRACK_ITEM,FS.L.WORD_GEAR_ADVISOR}
        self.plannerPending=nil
        if FS:IsModuleEnabled('GearAdvisor') and T:Number(level) and level>0 then
            local build,scanning,progress
            rows,self.plannerPending,build,scanning,progress=advisor:PlannerRows(level,T:Text(self.window and self.window.search:GetText()))
            if self.contextSlot then
                local selected={}; for _,item in ipairs(rows) do if item.slot==self.contextSlot then selected[#selected+1]=item end end
                rows=selected
            end
            local _,scale=advisor:Weights()
            local source=build and (FS.L.M_WORKBENCH_FOREVER_CATALOG..build) or FS.L.M_WORKBENCH_LOCAL_SOURCES
            local status
            if scanning or progress.waiting>0 then
                status=('Scanned %d/%d'):format(progress.scanned,progress.total)
                if progress.waiting>0 then status=status..(' | %d waiting for item data'):format(progress.waiting) end
            else
                status=#rows==0 and FS.L.M_WORKBENCH_NO_MATCHING_SCORED_ITEMS or FS.L.M_WORKBENCH_CHECK_EQUIP_REQUIREMENTS
            end
            self.status=(FS.L.M_WORKBENCH_LEVEL_D_S_S_S):format(level,scale,source,status)
            if scanning and self.window and self.window:IsShown() then
                advisor:QueuePlannerRefresh(self)
            end
        else
            self.status=FS.L.M_WORKBENCH_ENABLE_GEAR_ADVISOR_AND_OPEN_THE
        end
    elseif view=='Gear Wishlist' then
        owner='Gear'; labels={FS.L.M_WORKBENCH_ADD_ITEM,FS.L.M_WORKBENCH_TOGGLE_ACQUIRED,FS.L.M_WORKBENCH_REMOVE_GOAL,FS.L.M_WORKBENCH_DUNGEON_JOURNAL}
        for key,goal in pairs(d.wishlist) do
            local name,link=T:Call(C_Item and C_Item.GetItemInfo,goal.item)
            local source=goal.instance..(goal.boss~='' and ' / '..goal.boss or '')
            rows[#rows+1]=row(key,'['..(goal.acquired and 'Acquired' or 'Wanted')..'] '..(name or FS.L.M_WORKBENCH_ITEM..goal.item)..' | '..source,
                'wishlist',{goal=goal,link=link})
        end
        table.sort(rows,function(a,b)
            if a.goal.instance~=b.goal.instance then return a.goal.instance<b.goal.instance end
            if a.goal.acquired~=b.goal.acquired then return not a.goal.acquired end
            if a.goal.boss~=b.goal.boss then return a.goal.boss<b.goal.boss end
            return a.id<b.id
        end)
        self.status=FS.L.M_WORKBENCH_MATCHING_BOSS_LOOT_IS_MARKED_ACQUIRED
    elseif view=='Dungeon & Raid Journal' then
        owner='Map'
        local instance=self.journalInstance
        if instance then
            labels={FS.L.M_WORKBENCH_BOSS_DETAILS,FS.L.WORD_PREPARATION,FS.L.M_WORKBENCH_BACK_TO_INSTANCES,FS.L.M_WORKBENCH_ADD_LOOT_GOAL}
            if self.selected and self.selected.kind=='journal-notes' then labels[1]=FS.L.M_WORKBENCH_OPEN_NOTES end
            rows=E:JournalEncounters(instance)
            local hasBosses=#rows>0
            local loot={}
            for _,boss in ipairs(rows) do
                local ids={}
                for id in pairs(boss.items) do ids[#ids+1]=id end
                table.sort(ids)
                for _,id in ipairs(ids) do
                    local name,link=T:Call(C_Item and C_Item.GetItemInfo,id)
                    local goal,key=E:WishlistGoalForDrop(instance.name,boss.name,id)
                    local state=goal and (goal.acquired and 'Acquired' or 'Wanted') or 'Observed'
                    local rowID='loot:'..boss.id..':'..id
                    local detail=goal and goal.boss=='' and FS.L.M_WORKBENCH_WISHLIST_GOAL_COVERS_ANY_BOSS_IN or nil
                    loot[#loot+1]=row(rowID,'['..state..'] '..(name or FS.L.M_WORKBENCH_ITEM..id)..' | '..boss.name,
                        'journal-loot',{item=id,boss=boss.name,link=link,goalKey=key,detailLine=detail})
                    if key and self.selected and self.selected.id==rowID then labels[4]=FS.L.M_WORKBENCH_VIEW_GOAL end
                end
            end
            for _,drop in ipairs(loot) do rows[#rows+1]=drop end
            rows[#rows+1]=row('run-notes',FS.L.M_WORKBENCH_OPEN_RUN_NOTES_FOR_THIS_INSTANCE,'journal-notes')
            self.status=instance.name..' | '..instance.source..
                (hasBosses and FS.L.M_WORKBENCH_SELECT_A_BOSS_FOR_DETAILS or FS.L.M_WORKBENCH_BOSS_DATA_IS_UNAVAILABLE_FOR_THIS)..
                (#loot>0 and FS.L.M_WORKBENCH_LISTED_LOOT_WAS_OBSERVED_IN_GAME or FS.L.M_WORKBENCH_NO_OBSERVED_LOOT_FOR_THIS_INSTANCE)
        else
            labels={FS.L.M_WORKBENCH_OPEN_INSTANCE,FS.L.WORD_PREPARATION,FS.L.M_WORKBENCH_FILTER..(self.journalFilter or FS.L.WORD_ALL),FS.L.WORD_WISHLIST}
            for _,entry in ipairs(E:JournalInstances()) do
                if not self.journalFilter or self.journalFilter=='All' or entry.kind==self.journalFilter then
                    local levels=entry.minimum and entry.maximum and (' | Lv '..entry.minimum..'-'..entry.maximum) or ''
                    rows[#rows+1]=row(entry.id,'['..entry.kind..'] '..entry.name..levels,'journal-instance',{instance=entry})
                end
            end
            self.status=#rows>0 and FS.L.M_WORKBENCH_BROWSE_INSTANCES_REPORTED_BY_THE_GAME
                or FS.L.M_WORKBENCH_THE_CLIENT_RETURNED_NO_INSTANCES_FOR
        end
    elseif view=='Dungeon preparation' then
        owner='Gear'
        local activity=self.prepActivity
        if activity and (d.preparation[activity] or d.checklists[activity]) then
            labels={FS.L.WORD_REFRESH,FS.L.M_WORKBENCH_EDIT_TARGETS,FS.L.M_WORKBENCH_ADD_EDIT_SUPPLY,FS.L.WORD_ACTIVITIES}
            rows=E:PreparationRows(activity)
            local review=0
            for _,entry in ipairs(rows) do if entry.status=='Check' or entry.status=='Unknown' then review=review+1 end end
            self.status=activity..' | '..review..FS.L.M_WORKBENCH_CHECKS_NEED_ATTENTION_SUPPLIES_COUNT_CARRIED
        else
            self.prepActivity=nil
            labels={FS.L.M_WORKBENCH_OPEN_CREATE,'','',''}
            local names,seen={},{}
            for name in pairs(d.preparation) do names[#names+1]=name; seen[name]=true end
            for name in pairs(d.checklists) do if not seen[name] then names[#names+1]=name end end
            table.sort(names)
            for _,name in ipairs(names) do rows[#rows+1]=row(name,name,'prep',{name=name}) end
            self.status=FS.L.M_WORKBENCH_SELECT_AN_ACTIVITY_OR_ENTER_A
        end
    elseif view=='Trainer preview' then
        owner='Professions'; labels={FS.L.M_WORKBENCH_REFRESH_PREVIEW,FS.L.M_WORKBENCH_TRAIN_ALL,self.training and FS.L.WORD_STOP or ''}
        self.status=self:TrainerPreview(rows)
    elseif view=='Alt Tracker' then
        owner='Bags'; labels={FS.L.M_WORKBENCH_RECORD_CHARACTER,FS.L.M_WORKBENCH_SHOW_RECORD,FS.L.M_WORKBENCH_FORGET_RECORD,FS.L.M_WORKBENCH_SORT..(self.altSort or FS.L.WORD_NAME)}
        local totals
        rows,totals=self:AltTrackerRows()
        self.status=totals..FS.L.M_WORKBENCH_SEARCH_BY_NAME_REALM_CLASS_OR
    elseif view=='Layout presets' then
        owner='Profiles'; labels={FS.L.M_WORKBENCH_SAVE_CURRENT,FS.L.M_WORKBENCH_USE_PRESET,FS.L.M_WORKBENCH_DELETE_PRESET}
        local names={}
        for name in pairs(d.contexts) do names[#names+1]=name end
        table.sort(names)
        for _,name in ipairs(names) do rows[#rows+1]=row(name,name,'context') end
        self.status=FS.L.M_WORKBENCH_NAME_A_PRESET_SUCH_AS_LEVELING
    elseif view=='Accessibility' then
        labels={FS.L.M_WORKBENCH_APPLY_PRESET,FS.L.M_WORKBENCH_NEXT_PALETTE,FS.L.WORD_UNDO}
        rows={row('readable',FS.L.M_WORKBENCH_READABLE_TEXT_SIZE_18_AND_THIN,'preset',{name='Readable text'}),row('compact',FS.L.M_WORKBENCH_COMPACT_SCREEN_SIZE_12_UNIT_FRAMES,'preset',{name='Compact screen'}),row('palette',FS.L.M_WORKBENCH_PALETTE..d.palette..FS.L.M_WORKBENCH_LABELS_REMAIN_VISIBLE,'palette')}
        self.status=FS.L.M_WORKBENCH_PRESET_CHANGES_AFFECT_SUITE_TEXT_UNIT
    elseif view=='Alerts' then
        labels={FS.L.M_WORKBENCH_NEXT_SOUND,FS.L.M_WORKBENCH_NEXT_CHANNEL,FS.L.M_WORKBENCH_TEST_SOUND,FS.L.M_WORKBENCH_DISPLAY_OPTIONS}
        for _,name in ipairs(E.alertCategories) do
            local a=E:AlertOptions(name)
            rows[#rows+1]=row(name,name..' | '..a.sound..' | '..a.channel..FS.L.M_WORKBENCH_POPUP..(a.popup and FS.L.WORD_ON or FS.L.WORD_OFF)..FS.L.M_WORKBENCH_HISTORY..(a.history and FS.L.WORD_ON or FS.L.WORD_OFF),'alert',{name=name})
        end
        self.status=FS.L.M_WORKBENCH_SELECT_A_NOTIFICATION_TYPE_TO_CHOOSE
    elseif view=='Rare sightings' then
        local options=d.discovery
        labels={options.enabled and FS.L.M_WORKBENCH_DISABLE_TRACKING or FS.L.M_WORKBENCH_ENABLE_TRACKING,options.elites and FS.L.M_WORKBENCH_ELITES_ON or FS.L.M_WORKBENCH_ELITES_OFF,
            FS.L.M_WORKBENCH_VIEW_DETAILS,options.portrait and FS.L.M_WORKBENCH_PORTRAIT_ON or FS.L.M_WORKBENCH_PORTRAIT_OFF}
        for i,sighting in ipairs(E.sightings) do
            rows[#rows+1]=row(i,sighting.kind..': '..sighting.name..' | '..sighting.source,'sighting',{sighting=sighting})
        end
        self.status=FS.L.M_WORKBENCH_DETECTS_NPCS_THE_GAME_EXPOSES_THROUGH
    elseif view==FS.ProfileBackups.view then
        owner='Profiles'
        rows,labels,self.status=FS.ProfileBackups:Report()
    elseif view=='Notification Center' then
        rows,labels,self.status=FS.Notifications:Report(self)
    elseif view=='NPC rules' then
        owner='Nameplates'; labels={FS.L.M_WORKBENCH_SAVE_TARGET,FS.L.M_WORKBENCH_UPDATE_RULE,FS.L.M_WORKBENCH_REMOVE_RULE}
        for id in pairs(d.npcRules) do rows[#rows+1]=row(id,'NPC '..id..FS.L.M_WORKBENCH_SAVED_NAMEPLATE_DESIGN,'npc',{npc=id}) end
        self.status=FS.L.M_WORKBENCH_SET_A_DESIGN_IN_NAMEPLATES_FIRST
    elseif view=='Important casts' then
        owner='Nameplates'; labels={FS.L.M_WORKBENCH_ADD_SPELL_ID,FS.L.M_WORKBENCH_SHOW_SETTINGS,FS.L.WORD_REMOVE}
        for id in pairs(d.importantSpells) do
            rows[#rows+1]=row(id,FS.L.M_WORKBENCH_SPELL..id..FS.L.M_WORKBENCH_ORANGE_EMPHASIS_AND_LABEL,'spell',{spell=id,displaySpell=id})
        end
        self.status=FS.L.M_WORKBENCH_ENTER_A_SPELL_ID_BELOW_EMPHASIS
    elseif view=='Chat keywords' then
        owner='Chat'; labels={FS.L.M_WORKBENCH_ADD_KEYWORD,d.keywordsEnabled and FS.L.WORD_DISABLE or FS.L.WORD_ENABLE,FS.L.WORD_REMOVE}
        for i,word in ipairs(d.keywords) do rows[#rows+1]=row(i,word,'keyword',{index=i}) end
        self.status=FS.L.M_WORKBENCH_ENTER_A_LITERAL_KEYWORD_BELOW_2
    elseif view=='Chat history' then
        owner='Chat'; labels={d.captureChat and FS.L.M_WORKBENCH_STOP_CAPTURE or FS.L.M_WORKBENCH_START_CAPTURE,FS.L.M_WORKBENCH_COPY_HISTORY,FS.L.M_WORKBENCH_CLEAR_HISTORY}
        rows={row('capture',FS.L.M_WORKBENCH_SESSION_CAPTURE..(d.captureChat and FS.L.WORD_ON or FS.L.WORD_OFF)..' | '..#E.chat..FS.L.M_WORKBENCH_200_MESSAGES,'capture')}
        self.status=FS.L.M_WORKBENCH_OPT_IN_SESSION_ONLY_CAPTURE_COPY
    elseif view=='Guild notes' then
        owner='Guild'; labels={FS.L.M_WORKBENCH_STAR_UNSTAR,FS.L.M_WORKBENCH_SAVE_NOTE,FS.L.M_WORKBENCH_CLEAR_NOTE}
        if entered then T:Call(C_GuildInfo and C_GuildInfo.GuildRoster or GuildRoster) end
        FS.modules.Guild:Build()
        for _,r in ipairs(FS.modules.Guild.rows) do rows[#rows+1]=row(r.localKey,r.text..(not d.showPrivateNotes and d.guildNotes[r.localKey] and FS.L.M_WORKBENCH_PRIVATE..d.guildNotes[r.localKey] or ''),'guild',{key=r.localKey}) end
        self.status=FS.L.M_WORKBENCH_SELECT_A_GUILD_MEMBER_AND_ENTER
    elseif view=='Recent groups' then
        owner='Social'; labels={d.trackGroups and FS.L.M_WORKBENCH_STOP_TRACKING or FS.L.M_WORKBENCH_START_TRACKING,FS.L.M_WORKBENCH_CLEAR_HISTORY,FS.L.M_WORKBENCH_FORGET_MEMBER}
        for key,r in pairs(d.recentGroups) do rows[#rows+1]=row(key,r.name..FS.L.M_WORKBENCH_LAST_SEEN..(T:Call(date,'%d %b %H:%M',r.time) or tostring(r.time)),'group',{key=key,time=r.time}) end
        table.sort(rows,function(a,b) return a.time>b.time end)
        self.status=FS.L.M_WORKBENCH_OPTIONAL_GROUP_ROSTER_HISTORY_UP_TO
    elseif view=='Item checklists' then owner='Bags'; labels={FS.L.M_WORKBENCH_ADD_ITEM,FS.L.M_WORKBENCH_EDIT_GOAL,FS.L.M_WORKBENCH_REMOVE_ITEM}; rows=E:ChecklistRows(); for _,r in ipairs(rows) do r.id=r.list..':'..r.id; r.item=tonumber(r.id:match(':(%d+)$')); r.kind='checklist' end
        self.status=FS.L.M_WORKBENCH_LISTS_SHOW_CARRIED_MISSING_STOCK_GOALS
    elseif view=='Buyback' then
        owner='Vendor'; labels={FS.L.M_WORKBENCH_BUY_BACK,FS.L.M_WORKBENCH_OPEN_MERCHANT_TOOLS,FS.L.WORD_REFRESH}
        if FS.modules.Vendor.merchantOpen then for i=1,(T:Call(GetNumBuybackItems) or 0) do local name,_,price,count=T:Call(GetBuybackItemInfo,i); if T:Text(name)~='' and T:Number(price) then rows[#rows+1]=row(i,name..' x'..tostring(count or 1)..' | '..FS.modules.Vendor:Money(price),'buyback',{index=i}) end end end
        self.status=FS.L.M_WORKBENCH_VISIT_A_MERCHANT_SELECT_AN_ITEM
    elseif view=='Loot session' then
        owner='Loot'; labels={FS.L.M_WORKBENCH_RESET_SESSION,FS.L.M_WORKBENCH_OPEN_LOOT,FS.L.WORD_REFRESH}
        rows={row('count',FS.L.M_WORKBENCH_ITEMS_RECEIVED..E.loot.items),row('value',FS.L.M_WORKBENCH_KNOWN_VENDOR_VALUE..FS.modules.Vendor:Money(E.loot.value)),row('unknown',FS.L.M_WORKBENCH_ITEMS_WITH_UNKNOWN_VENDOR_VALUE..E.loot.unknown)}
        self.status=FS.L.M_WORKBENCH_SESSION_ONLY_SUMMARY_OF_YOUR_OWN
    elseif view=='Gathering runs' then
        owner='Map'; labels={FS.L.M_WORKBENCH_START_RUN,FS.L.M_WORKBENCH_FINISH_RECORDING,FS.L.M_WORKBENCH_VIEW_REPORT,FS.L.WORD_ROUTE_LIBRARY}
        local names={}
        for name in pairs(d.routes) do names[#names+1]=name end
        table.sort(names)
        for _,name in ipairs(names) do rows[#rows+1]=row('route:'..name,FS.L.M_WORKBENCH_START_ROUTE..name,'gathering-route',{name=name}) end
        for i,run in ipairs(d.gatheringRuns) do
            if type(run)=='table' and type(run.route)=='string' and T:Number(run.duration) and T:Number(run.total) then
                rows[#rows+1]=row('run:'..i,(FS.L.M_WORKBENCH_S_DM_02DS_D_LOOTED):format(run.route,math.floor(run.duration/60),run.duration%60,run.total),'gathering-history',{run=run,index=i})
            end
        end
        local active=E.gathering
        self.status=active and (FS.L.M_WORKBENCH_RECORDING..active.route..FS.L.M_WORKBENCH_FINISH_RECORDING_SAVES_THE_RUN_AND)
            or FS.L.M_WORKBENCH_SELECT_A_SAVED_ROUTE_AND_START
    elseif view=='Profession recommendations' then
        owner='Map'; labels={FS.L.M_WORKBENCH_READ_GUIDE,FS.L.WORD_ROUTE_LIBRARY}
        for i,entry in ipairs(professionRecommendations) do
            local title=entry.profession..' '..entry.skill..' | '..entry.zone
            rows[#rows+1]=row('recommendation:'..i,title,'profession-recommendation',{
                recommendation=entry,searchText=title..' '..entry.tip,detailLine=entry.tip,
            })
        end
        self.status=FS.L.M_WORKBENCH_SEARCH_BY_PROFESSION_ZONE_OR_MATERIAL
    elseif view=='Route Library' and self.gatherFilter then
        owner='Map'
        self.gatherRecording=E.gathering~=nil
        labels={"Filter · "..self.gatherFilter,FS.L.M_WORKBENCH_LOAD_ROUTE,FS.L.M_WORKBENCH_START_RUN,"Back to library"}
        rows,self.status=gatherRows(self.gatherFilter)
    elseif view=='Route Library' then
        owner='Map'; labels={FS.L.M_WORKBENCH_SAVE_QUEUE,FS.L.M_WORKBENCH_LOAD_ROUTE,FS.L.M_WORKBENCH_SHARE_IMPORT,FS.L.M_WORKBENCH_MANAGE_ROUTE_2}
        if self.selected and self.selected.kind=='route-recommendations' then labels[2]=FS.L.M_WORKBENCH_BROWSE_GUIDES end
        local names={}
        for name in pairs(d.routes) do names[#names+1]=name end
        table.sort(names)
        rows[1]=row('import',FS.L.M_WORKBENCH_IMPORT_A_ROUTE_CODE,'route-import')
        rows[2]=row('gather',FS.L.M_WORKBENCH_OPEN_GATHERING_RUNS,'route-gathering')
        rows[3]=row('import-waypoints',FS.L.M_WORKBENCH_IMPORT_WAY_COORDINATES_2,'route-waypoints')
        rows[4]=row('recommendations',FS.L.M_WORKBENCH_BROWSE_PROFESSION_RECOMMENDATIONS,'route-recommendations')
        local mapNames={}
        for _,name in ipairs(names) do
            local stops=d.routes[name]
            local zones,seen,terms={},{},{}
            for _,stop in ipairs(stops) do
                local map=stop.map
                if not mapNames[map] then
                    local info=T:Call(C_Map and C_Map.GetMapInfo,map)
                    local zone=type(info)=='table' and T:Text(info.name) or ''
                    mapNames[map]=zone~='' and zone or (FS.L.M_WORKBENCH_MAP..map)
                end
                local zone=mapNames[map]
                if not seen[zone] then zones[#zones+1]=zone; seen[zone]=true end
                terms[#terms+1]=stop.name
            end
            local caption=name..' | '..#stops..FS.L.M_WORKBENCH_STOPS..(zones[1] or FS.L.M_WORKBENCH_UNKNOWN_ZONE)
            if #zones>1 then caption=caption..' +'..(#zones-1)..FS.L.M_WORKBENCH_MORE end
            local details=d.routeDetails[name]
            local tags=E:RouteTags(details)
            if tags~='' then caption=caption..' | '..tags end
            terms[#terms+1]=table.concat(zones,' ')
            if details then terms[#terms+1]=details.source end
            terms[#terms+1]=caption
            local source=details and details.source~='' and (FS.L.M_WORKBENCH_SOURCE..details.source) or nil
            rows[#rows+1]=row('route:'..name,caption,'route',{name=name,searchText=table.concat(terms,' '),detailLine=source})
        end
        self.status="Choose Gather routes for built-in paths, or search your saved routes by zone, stop or profession."
    elseif view=='Waypoint queue' then
        owner='Map'; labels={FS.L.M_WORKBENCH_START_ADD,FS.L.M_WORKBENCH_MOVE_UP,FS.L.M_WORKBENCH_REMOVE_STOP,FS.L.WORD_ROUTE_LIBRARY}
        for i,p in ipairs(d.waypointQueue) do rows[#rows+1]=row('queue:'..i,i..'. '..p.name,'queue',{index=i}) end
        for i,p in ipairs(FS.db.map.pins) do rows[#rows+1]=row('pin:'..i,FS.L.M_WORKBENCH_SAVED_PIN..p.name,'pin',{index=i}) end
        self.status=FS.L.M_WORKBENCH_SELECT_A_SAVED_PIN_AND_START
    elseif view=='Leveling session' then
        owner='QoL'; labels={FS.L.M_WORKBENCH_RESET_SESSION,FS.L.M_WORKBENCH_OPEN_LEVELING,FS.L.WORD_REFRESH}
        local gained,rate,eta=E:XPStats(); rows={row('gained',FS.L.M_WORKBENCH_SESSION_XP_GAINED..gained),row('rate',rate and (FS.L.M_WORKBENCH_XP_PER_HOUR..math.floor(rate)) or FS.L.M_WORKBENCH_XP_PER_HOUR_WAITING_FOR_OBSERVED),row('eta',eta and (FS.L.M_WORKBENCH_ESTIMATED_MINUTES_TO_LEVEL..math.ceil(eta/60)) or FS.L.M_WORKBENCH_TIME_TO_LEVEL_INSUFFICIENT_READABLE_XP)}
        self.status=FS.L.M_WORKBENCH_RATES_USE_OBSERVED_XP_GAINS_AND
    elseif view=='Reputation Tracker' then
        owner='Character'
        local filter=self.repFilter or 'All'
        local sourceLabel=self.repChar and self.repChar or 'Live'
        labels={FS.L.M_WORKBENCH_RECORD_SNAPSHOT,FS.L.M_WORKBENCH_FILTER..filter,FS.L.M_WORKBENCH_CHAR..sourceLabel,FS.L.WORD_REFRESH}
        local snap,watchedName,snapTime
        if self.repChar then
            local rec=E:StockRecords()[self.repChar]
            if type(rec)=='table' and type(rec.reputations)=='table' then
                snap=rec.reputations.items; watchedName=rec.reputations.watched; snapTime=rec.reputations.time
            end
        else
            local live=E:ObservedReputations()
            if live and #live.items>0 then
                snap=live.items; watchedName=live.watched
            else
                local currentKey=E:CharacterKey()
                local rec=currentKey and E:StockRecords()[currentKey]
                if type(rec)=='table' and type(rec.reputations)=='table' then
                    snap=rec.reputations.items; watchedName=rec.reputations.watched; snapTime=rec.reputations.time
                end
            end
        end
        for _,item in ipairs(type(snap)=='table' and snap or {}) do
            local label=reputationLine(item,watchedName,filter)
            if label then rows[#rows+1]=row('rep:'..tostring(item.id or item.name),label,'reputation',{item=item}) end
        end
        local stampNote=T:Number(snapTime) and snapTime>0 and (FS.L.M_WORKBENCH_SAVED..(T:Call(date,'%d %b %H:%M',snapTime) or tostring(snapTime))) or ''
        self.status=#rows>0 and (FS.L.M_WORKBENCH_SHOWING..#rows..FS.L.M_WORKBENCH_FACTIONS..sourceLabel..', '..filter..')'..stampNote..'.')
            or (self.repChar and (FS.L.M_WORKBENCH_NO_SAVED_REPUTATION_SNAPSHOT_FOR..self.repChar..'.') or FS.L.M_WORKBENCH_NO_REPUTATION_FACTIONS_MATCHED_CLICK_RECORD)
    elseif view=='Legacy Challenges' then
        owner='ActionBars'
        local filter=self.achFilter or 'All'
        labels={FS.L.M_WORKBENCH_RECORD_SNAPSHOT,FS.L.M_WORKBENCH_FILTER..filter,FS.L.WORD_DETAILS,FS.L.WORD_REFRESH}
        local data=E:ObservedAchievements()
        if data and #data.items>0 then
            local hasLegacy=false
            for _,item in ipairs(data.items) do if item.legacy then hasLegacy=true; break end end
            for _,item in ipairs(data.items) do
                local keep=filter=='All'
                    or (filter=='Legacy' and (item.legacy or not hasLegacy))
                    or (filter=='Completed' and item.completed)
                    or (filter=='In progress' and not item.completed)
                if keep then
                    local badge=item.completed and FS.L.M_WORKBENCH_DONE or (item.totalCriteria>0 and ('['..item.doneCriteria..'/'..item.totalCriteria..'] ') or FS.L.M_WORKBENCH_OPEN)
                    rows[#rows+1]=row('ach:'..item.id,badge..item.name..' | '..item.category..' | '..item.points..FS.L.M_WORKBENCH_PTS,'achievement',{item=item})
                end
            end
            self.status=FS.L.M_WORKBENCH_SHOWING..#rows..FS.L.M_WORKBENCH_ENTRIES..data.completed..' / '..data.total..FS.L.M_WORKBENCH_COMPLETED..data.points..FS.L.M_WORKBENCH_PTS_FILTER..filter..').'
        else
            for key,rec in pairs(E:StockRecords()) do
                local summary=type(rec)=='table' and achievementSummary(rec.achievements)
                if summary then
                    rows[#rows+1]=row('ach-char:'..key,key..' | '..summary,'achievement-summary',{char=key,data=rec.achievements})
                end
            end
            self.status=#rows>0 and FS.L.M_WORKBENCH_SHOWING_RECORDED_ACHIEVEMENT_SUMMARIES_FROM_DATAHU
                or FS.L.M_WORKBENCH_NO_READABLE_LEGACY_CHALLENGES_OR_ACHIEVEMENTS
        end
    elseif view=='Guild Tools' then
        owner='Guild'
        rows,labels,self.status=FS.GuildTools:Report(self,entered)
    elseif view=='Statistics Dashboard' then
        rows,labels,self.status=FS.Statistics:Report(self)
    elseif view==FS.DeathRecap.view then
        owner='Combat'
        rows,labels,self.status=FS.DeathRecap:Report(self)
    elseif view==FS.InventoryReview.view then
        owner='Bags'
        rows,labels,self.status=FS.InventoryReview:Report(self)
    elseif view==FS.InstanceAssistant.view then
        owner='Workbench'
        rows,labels,self.status=FS.InstanceAssistant:Report(self)
    elseif view=='Best in slot' then
        owner='GearAdvisor'
        rows,labels,self.status=FS.modules.GearAdvisor:PlanReport(self)
    elseif view=='Smart Farming' then
        owner='GearAdvisor'
        rows,labels,self.status=FS.Farming:Report(self)
    elseif view==FS.SmartTooltips.view then
        owner='QoL'
        rows,labels,self.status=FS.SmartTooltips:Report()
    elseif view==FS.DungeonProgress.view then
        owner='LootFeed'
        rows,labels,self.status=FS.DungeonProgress:Report(self)
    elseif view=='Smart Visibility' then
        rows,labels,self.status=FS.Visibility:Report()
    elseif view=='Dynamic Performance' then
        self.lastReduced=FS.Performance.reduced
        rows,labels,self.status=FS.Performance:DynamicReport()
    elseif view=='Performance' then
        rows,labels,self.status=FS.Performance:Report()
        if not labels[4] then labels[4]="Memory Inspector" end
    elseif view==FS.MemoryInspector.view then
        rows,labels,self.status=FS.MemoryInspector:Report()
    else
        labels={FS.L.M_WORKBENCH_SUPPORT_REPORT,FS.L.M_WORKBENCH_CLEAR_AUDIT,FS.L.WORD_UNDO}
        for i,r in ipairs(E.audit) do rows[#rows+1]=row(i,r.text,'audit') end
        for _,capability in ipairs(FS:ClientCapabilities()) do rows[#rows+1]=row('API:'..capability.label,capability.label..': '..(capability.available and 'Available' or FS.Text.unavailable),'capability') end
        for _,definition in ipairs(FS.NativeWindows.definitions) do if not _G[definition[1]] then rows[#rows+1]=row(definition[1],definition[4]..FS.L.M_WORKBENCH_WINDOW_NOT_LOADED_GAME_FALLBACK_REMAINS,'missing') end end
        self.status=FS.L.M_WORKBENCH_PREVIEW_A_SUPPORT_REPORT_FOR_TROUBLESHOOTING
    end
    self.rows=rows; self.activeOwner=owner
    self.actionLabels=labels
    if self.window then
        self.window.section:SetText(FS.L.M_WORKBENCH_BROWSE_TOOLS)
        for i,b in ipairs(self.window.actionButtons) do local label=labels[i] or ''; b:SetText(label); b:SetShown(label~='') end
        self.window.input:SetShown(view=='Profiles' or view=='Layout presets' or (view=='Route Library' and not self.gatherFilter) or (view=='Dungeon preparation' and not self.prepActivity) or view=='NPC rules' or view=='Important casts' or view=='Chat keywords' or view=='Guild notes')
        self.window.input:SetMaxLetters(({Profiles=32,['Layout presets']=32,['Route Library']=40,['Dungeon preparation']=32,['NPC rules']=10,['Important casts']=10,['Chat keywords']=64,['Guild notes']=256})[view] or 256)
        if self.window.fsViewIcon~=view then
            self.window.fsViewIcon=view
            FS.Eclipse:StyleButton(self.window.section,viewIcon(view))
        end
    end
end
function W:OnSelect(selected)
    if not selected or not self.window then return end
    if self:Data().view=='Statistics Dashboard' then FS.Statistics:Select(self,selected); return end
    if selected.kind=='guild' then self.window.input:SetText(E:Data().guildNotes[selected.key] or '') end
    if self:Data().view=='Dungeon & Raid Journal' and self.journalInstance then
        self.window.actionButtons[1]:SetText(selected.kind=='journal-notes' and FS.L.M_WORKBENCH_OPEN_NOTES or FS.L.M_WORKBENCH_BOSS_DETAILS)
        self.window.actionButtons[4]:SetText(selected.goalKey and FS.L.M_WORKBENCH_VIEW_GOAL or FS.L.M_WORKBENCH_ADD_LOOT_GOAL)
    end
end
local function showLoadedRoute()
    if FS:IsModuleEnabled(W.name) and W.window and W.window:IsShown() then W:Choose('Waypoint queue') end
end
function W:Perform(action,text)
    if not E:Allowed() then self.status=FS.Text.leaveCombat; return end
    local r; for _,v in ipairs(self.rows) do if self.selected and v.id==self.selected.id then r=v; break end end
    local view=self:Data().view; local d=E:Data(); text=T:Text(text)
    if view=='Settings' or view=='Favorites' then
        if not r then return end
        if action==3 then toggle(d.settingFavorites,r.id)
        elseif action==1 then
            if r.owner=='Typography' then FS.Typography.scope='All modules'; FS.Typography:Show()
            elseif r.id=='Workbench:nativeWindows' then FS:ShowGameWindowSettings()
            elseif r.owner=='Workbench' then self:Choose('Maintenance') else FS:ConfigureModule(r.owner) end
        else
            local o=r.option; local current=r.ref[r.key]
            if r.owner=="Map" and r.key=="navigation" and not FS.Compatibility:RequestWaypointToggle() then return end
            if r.key=='enabled' then
                if FS:SetModuleEnabled(r.owner,not FS:IsModuleEnabled(r.owner))==false then return end
            elseif o.values then local next=o.values[1]; for i,v in ipairs(o.values) do if current==v then next=o.values[i%#o.values+1]; break end end; r.ref[r.key]=next
            elseif o.min then r.ref[r.key]=current+(o.step or 1); if r.ref[r.key]>o.max then r.ref[r.key]=o.min end
            elseif type(current)=='boolean' then
                if not FS.Compatibility:ToggleWindowOption(r.owner,r.key) then r.ref[r.key]=not current end
            else self.status=FS.L.M_WORKBENCH_OPEN_THE_MODULE_TO_EDIT_THIS; return end
            if r.key~='enabled' then
                if r.owner=='Typography' then FS.Typography:Apply()
                else FS.modules[r.owner]:SettingsChanged() end
            end
            if r.key=='nativeWindows' then FS:RefreshGameWindows() end
        end
    elseif view=='Profiles' then
        if action==4 then self:Choose(FS.ProfileBackups.view,nil,""); return end
        local P=FS.modules.Profiles; if not r then return end
        if r.kind=='backup' then FS.ProfileBackups:Action(self,action==1 and 2 or 3,r); return end
        if r.kind=='communityPreset' then
            local entry=P:CommunityPresetNames(); local preset
            for _,candidate in ipairs(entry) do if candidate.id==r.presetId then preset=candidate.preset; break end end
            if not preset then return end
            if action==3 then
                if P:RemoveCommunityPreset(r.presetId) then P:SettingsChanged(); self.status=FS.L.M_WORKBENCH_COMMUNITY_PRESET_REMOVED end
            elseif action==1 then
                local incoming,metadata=P:PreviewCommunityImport(preset.code)
                if not incoming then self.status=metadata or FS.L.M_WORKBENCH_THIS_PRESET_COULD_NOT_BE_PREVIEWED; return end
                local review,message=P:ReviewSections(incoming,'This preset matches your current settings.',metadata.scope)
                if not review and message~='This preset matches your current settings.' then self.status=message or FS.L.M_WORKBENCH_THIS_PRESET_COULD_NOT_BE_PREVIEWED; return end
                local lines={FS.L.M_WORKBENCH_NAME..preset.name,FS.L.M_WORKBENCH_DESCRIPTION..(preset.description~='' and preset.description or 'None'),FS.L.M_WORKBENCH_AUTHOR..(preset.author~='' and preset.author or FS.L.M_WORKBENCH_NOT_SPECIFIED),FS.L.M_WORKBENCH_VERSION..(preset.version~='' and preset.version or FS.L.M_WORKBENCH_NOT_SPECIFIED)}
                if review then
                    for _,section in ipairs(review.sections) do
                        local fields={}
                        for i,key in ipairs(section.changes) do fields[i]=settingLabel(key) end
                        lines[#lines+1]=settingLabel(section.key)..': '..(#fields>0 and table.concat(fields,", ") or FS.L.M_WORKBENCH_VALUE_CHANGED)
                    end
                else
                    lines[#lines+1]=FS.L.M_WORKBENCH_MATCHES_YOUR_CURRENT_SETTINGS
                end
                E:TextDialog(FS.L.M_WORKBENCH_COMMUNITY_PRESET_PREVIEW,table.concat(lines,'\n'),true)
            elseif action==2 then
                E:TextDialog(FS.L.M_WORKBENCH_APPLY_COMMUNITY_PRESET..preset.name,'',false,function(code) return P:ReviewCommunityImport(code) end,
                    function(review)
                        local presetName=review.preset and review.preset.name or preset.name
                        return P:ImportSelected(presetName,review)
                    end,nil,true)
                local dialog=E.dialog
                if dialog then dialog.edit:SetText(preset.code); dialog.preview:Click() end
            end
        elseif action==3 then P:AssignCharacter(r.kind=='profile' and r.name or nil)
        elseif action==2 then if r.kind=='profile' then P:Load(r.name) end
        elseif r.kind=='export' then local ok,code=pcall(P.Export,P); if ok then E:TextDialog(FS.L.M_WORKBENCH_EXPORT_PROFILE,code,true) else self.status=tostring(code) end
        elseif r.kind=='import' then
            local name=text:match('^%s*(.-)%s*$'); if name=='' then name='Imported' end
            E:TextDialog(FS.L.M_WORKBENCH_IMPORT_INTO_PROFILE..name,'',false,function(code) return P:ReviewImport(code) end,
                function(review) return P:ImportSelected(name,review) end,nil,true)
        elseif r.kind=='communityExport' then
            local name=text:match('^%s*(.-)%s*$')
            E:Form(FS.L.M_WORKBENCH_EXPORT_COMMUNITY_PRESET,{
                {label=FS.L.M_WORKBENCH_PRESET_NAME,value=name~='' and name or FS.db.profiles.current,limit=32},
                {label=FS.L.M_WORKBENCH_DESCRIPTION_OPTIONAL,limit=256},
                {label=FS.L.M_WORKBENCH_AUTHOR_OPTIONAL,limit=64},
                {label=FS.L.M_WORKBENCH_VERSION_OPTIONAL,limit=32},
            },function(presetName,description,author,version)
                local code,message=P:ExportCommunity(presetName,description,author,version)
                if not code then return false,message end
                local saved,saveMessage=P:SaveCommunityPreset(code)
                if not saved then FS:Print(FS.L.M_WORKBENCH_PRESET_EXPORTED_BUT_NOT_ADDED_TO..tostring(saveMessage)) end
                E:TextDialog(FS.L.M_WORKBENCH_COMMUNITY_PRESET..presetName,code,true)
                return true
            end,FS.L.M_WORKBENCH_EXPORT_PRESET)
        elseif r.kind=='communityImport' then
            local name=text:match('^%s*(.-)%s*$'); if name=='' then name='Community preset' end
            local pastedCode
            E:TextDialog(FS.L.M_WORKBENCH_IMPORT_COMMUNITY_PRESET..name,'',false,function(code)
                pastedCode=code
                return P:ReviewCommunityImport(code)
            end,
                function(review)
                    local presetName=review.preset and review.preset.name or name
                    local applied,reason=P:ImportSelected(presetName,review)
                    if not applied then return false,reason end
                    if pastedCode then
                        local saved,saveMessage=P:SaveCommunityPreset(pastedCode)
                        if not saved then FS:Print(FS.L.M_WORKBENCH_PRESET_IMPORTED_BUT_NOT_ADDED_TO..tostring(saveMessage)) end
                    end
                    return true,reason
                end,nil,true)
        elseif r.kind=='profile' then
            local review,message=P:ReviewSaved(r.name)
            if not review then self.status=message; return end
            local lines={}
            for _,section in ipairs(review.sections) do
                local fields={}
                for i,key in ipairs(section.changes) do fields[i]=settingLabel(key) end
                lines[#lines+1]=settingLabel(section.key)..": "..(#fields>0 and table.concat(fields,", ") or FS.L.M_WORKBENCH_VALUE_CHANGED)
            end
            E:TextDialog(FS.L.M_WORKBENCH_DIFFERENCES_FROM_ACTIVE_PROFILE..r.name,table.concat(lines,'\n'),true)
        end
    elseif view=='Next steps' then
        if action==1 and r then
            if r.module then
                local module=FS.modules[r.module]
                module:ShowWindow()
                if r.item and module.window and module.window:IsShown() then
                    for _,entry in ipairs(module.rows) do if entry.id==r.item then module.selected=entry; break end end
                    module:Render()
                end
            elseif r.view then
                if r.activity then self.prepActivity=r.activity end
                if r.goalKey then
                    self:FocusWishlistGoal(r.goalKey)
                else
                    self:Choose(r.view)
                end
            end
        elseif action==2 and r and r.goal then
            r.goal.acquired=true; self.selected=nil
        elseif action==4 and r and r.goal then
            self.journalInstance=nil; self.journalFilter=nil
            for _,instance in ipairs(E:JournalInstances()) do
                if instance.name:lower()==r.goal.instance:lower() then self.journalInstance=instance; break end
            end
            self:Choose('Dungeon & Raid Journal')
            if not self.journalInstance then self.window.search:SetText(r.goal.instance); self:Render() end
        end
    elseif view=='Run Notes' then
        local scope=self.notesInstance
        if action==1 then
            local fields={
                {label=FS.L.M_WORKBENCH_BOSS_NAME_AS_SHOWN_IN_GAME,limit=80},
                {label=FS.L.M_WORKBENCH_REMINDER_OR_ASSIGNMENT,limit=200},
            }
            if scope then
                E:Form(FS.L.M_WORKBENCH_ADD_RUN_NOTE_2..scope.name,fields,
                    function(boss,note) return E:SaveRunNote(scope.name,boss,note) end,FS.L.M_WORKBENCH_SAVE_NOTE)
            else
                table.insert(fields,1,{label=FS.L.M_WORKBENCH_DUNGEON_OR_RAID,limit=80})
                E:Form(FS.L.M_WORKBENCH_ADD_RUN_NOTE,fields,
                    function(instance,boss,note) return E:SaveRunNote(instance,boss,note) end,FS.L.M_WORKBENCH_SAVE_NOTE)
            end
        elseif action==2 and r then
            local note=r.note
            E:Form(note.instance..' / '..note.boss,{{label=FS.L.M_WORKBENCH_REMINDER_OR_ASSIGNMENT,value=note.note,limit=200}},
                function(text) return E:SaveRunNote(note.instance,note.boss,text) end,FS.L.M_WORKBENCH_SAVE_NOTE)
        elseif action==3 and r then
            E:Form(FS.L.M_WORKBENCH_DELETE_NOTE_FOR..r.note.boss..'?',{},function() d.runNotes[r.id]=nil; self.selected=nil; return true end,FS.L.M_WORKBENCH_DELETE_NOTE)
        elseif action==4 then
            self.journalInstance=scope
            self:Choose('Dungeon & Raid Journal')
        end
    elseif view=='Gear Planner' then
        local advisor=FS.modules.GearAdvisor
        if action==1 and r then
            local lines={(FS.L.M_WORKBENCH_SLOT_S_REQUIRED_LEVEL_D_STAT):format(r.slotName,r.required,r.score)}
            if r.equipped then lines[#lines+1]=FS.L.M_WORKBENCH_CURRENTLY_EQUIPPED end
            local comparison=advisor:Compare(r.link)
            if comparison then
                lines[#lines+1]=(FS.L.M_WORKBENCH_COMPARED_WITH_EQUIPPED_GEAR_1F_POINTS):format(comparison.delta)
            end
            lines[#lines+1]=''
            lines[#lines+1]=#r.sources>0 and FS.L.M_WORKBENCH_KNOWN_SOURCES or FS.L.M_WORKBENCH_SOURCE_UNKNOWN
            for _,source in ipairs(r.sources) do lines[#lines+1]=source.label end
            lines[#lines+1]=FS.L.M_WORKBENCH_NCHECK_CLASS_REQUIREMENTS_SET_BONUSES_AND
            E:TextDialog(r.name,table.concat(lines,'\n'),true)
        elseif action==2 then
            self.plannerLevel=(self.plannerLevel or 1)%#plannerLevels+1
            self.selected=nil; self.page=1
        elseif action==3 and r then
            for _,source in ipairs(r.sources) do
                local goal,key=E:WishlistGoalForDrop(source.instance,source.boss,r.id)
                if goal then self:FocusWishlistGoal(key); return end
            end
            local source=r.sources[1]
            if source then self:WishlistForm(source.instance,source.boss,r.id)
            else self.status=FS.L.M_WORKBENCH_THIS_EQUIPPED_ITEM_HAS_NO_RECORDED end
        elseif action==4 then
            if r then advisor:EditPick(r.slot,r.id) else advisor:ShowWindow() end
        end
    elseif view=='Gear Wishlist' then
        if action==1 then self:WishlistForm()
        elseif action==2 and r then r.goal.acquired=not r.goal.acquired
        elseif action==3 and r then d.wishlist[r.id]=nil; self.selected=nil
        elseif action==4 then self:Choose('Dungeon & Raid Journal') end
    elseif view=='Dungeon & Raid Journal' then
        local instance=self.journalInstance or (r and r.instance)
        if action==1 and r and r.kind=='journal-loot' then
            local goal=E:WishlistGoalForDrop(instance.name,r.boss,r.item)
            local hint=goal and FS.L.M_WORKBENCH_USE_VIEW_GOAL_TO_OPEN_THIS or FS.L.M_WORKBENCH_USE_ADD_LOOT_GOAL_TO_SAVE
            if r.detailLine then hint=r.detailLine..'\n'..hint end
            E:TextDialog(FS.L.M_WORKBENCH_OBSERVED_LOOT,r.text..FS.L.M_WORKBENCH_NITEM_ID..r.item..'\n'..hint,true)
        elseif action==1 and r and r.kind=='journal-notes' then
            self:Choose('Run Notes',instance)
        elseif action==1 and self.journalInstance and r and r.name then
            local note=E:RunNote(instance.name,r.name)
            local description=r.description~='' and r.description or FS.L.M_WORKBENCH_THE_CLIENT_SUPPLIED_A_BOSS_NAME
            if note then description=description..FS.L.M_WORKBENCH_N_NYOUR_RUN_NOTE_N..note.note end
            E:TextDialog(r.name,description,true)
        elseif action==1 and instance then
            self.journalInstance=instance; self.selected=nil; self.page=1; self.window.search:SetText('')
        elseif action==2 and instance then
            local name=instance.name:sub(1,32)
            local d=E:Data()
            if not d.preparation[name] and not d.checklists[name] then
                local target=E:PreparationTargets(name)
                local ok,message=E:SavePreparation(name,target.durability,target.slots,target.itemLevel)
                if not ok then self.status=message; return end
            end
            self.prepActivity=name; self:Choose('Dungeon preparation')
        elseif action==3 then
            if self.journalInstance then self.journalInstance=nil
            else self.journalFilter=({All='Dungeon',Dungeon='Raid',Raid='All'})[self.journalFilter or 'All'] end
            self.selected=nil; self.page=1; self.window.search:SetText('')
        elseif action==4 then
            if self.journalInstance then
                local _,key
                if r and r.kind=='journal-loot' then _,key=E:WishlistGoalForDrop(instance.name,r.boss,r.item) end
                if key then self:FocusWishlistGoal(key)
                else self:WishlistForm(instance.name,r and (r.boss or r.name),r and r.item) end
            else self:Choose('Gear Wishlist') end
        end
    elseif view=='Dungeon preparation' then
        local activity=self.prepActivity
        if not activity and action==1 then
            local name=text:match('^%s*(.-)%s*$')
            if name=='' and r then name=r.name end
            if name and (d.preparation[name] or d.checklists[name]) then
                self.prepActivity=name
            else
                local defaults=E:PreparationTargets(name)
                local ok,message=E:SavePreparation(name,defaults.durability,defaults.slots,defaults.itemLevel)
                if not ok then self.status=message; return end
                self.prepActivity=name
            end
            self.selected=nil; self.page=1; self.window.input:SetText('')
        elseif activity and action==2 then
            local target=E:PreparationTargets(activity)
            E:Form(FS.L.M_WORKBENCH_PREPARATION_TARGETS..activity,{
                {label=FS.L.M_WORKBENCH_MINIMUM_DURABILITY,value=target.durability,limit=5},
                {label=FS.L.M_WORKBENCH_MINIMUM_FREE_GENERAL_BAG_SLOTS,value=target.slots,limit=3},
                {label=FS.L.M_WORKBENCH_MINIMUM_ITEM_LEVEL_0_NO_GOAL,value=target.itemLevel,limit=6},
            },function(durability,slots,itemLevel) return E:SavePreparation(activity,durability,slots,itemLevel) end)
        elseif activity and action==3 then
            E:Form(FS.L.M_WORKBENCH_SUPPLIES_FOR..activity,{
                {label=FS.L.M_WORKBENCH_ITEM_ID,value=r and r.item or '',limit=9},
                {label=FS.L.M_WORKBENCH_CARRIED_QUANTITY_TO_AIM_FOR_0,value=r and r.required or 1,limit=6},
            },function(id,count)
                id,count=tonumber(id),tonumber(count)
                local list=d.checklists[activity]
                if count==0 and id and list and list[id] then list[id]=nil; return true end
                local ok,reason=E:Checklist(activity,id,count)
                return ok,reason or FS.L.M_WORKBENCH_ENTER_A_VALID_ITEM_ID_AND
            end)
        elseif activity and action==4 then
            self.prepActivity=nil; self.selected=nil; self.page=1
        end
    elseif view=='Trainer preview' then
        if action==1 then self:Refresh() end
        if action==2 then self:ConfirmTraining() end
        if action==3 then self:StopTraining(FS.L.M_WORKBENCH_STOPPED_BY_PLAYER) end
    elseif view=='Alt Tracker' then
        if action==1 then
            local _,message=E:RecordCharacter()
            FS.Alts:RefreshCurrent()
            self.status=message
        elseif action==2 and r then
            E:TextDialog(r.id,self:CharacterRecordText(r.record),true)
        elseif action==3 and r then
            if not FS.Hub:Writable() then self.status=FS.L.M_WORKBENCH_CHARACTER_DATA_IS_READ_ONLY_UPDATE;return end
            local key,record=r.id,r.record
            E:Form(FS.L.M_WORKBENCH_FORGET..key..FS.L.M_WORKBENCH_ALL_SAVED_CHARACTER_RECORDS_FOR_THIS,{},function()
                if FS.Hub:Characters()[key]~=record then return false,FS.L.M_WORKBENCH_THIS_RECORD_CHANGED_CANCEL_AND_SELECT end
                local ok,message=FS.Hub:RemoveCharacter(key)
                if not ok then return false,message end
                self.selected=nil;self.notice=FS.L.M_WORKBENCH_CHARACTER_RECORD_REMOVED;self.noticeUntil=GetTime()+6
                return true
            end,FS.L.M_WORKBENCH_FORGET_RECORD)
        elseif action==4 then
            self.altSort=altSortNext[self.altSort or 'Name']; self.page=1
        end
    elseif view=='Layout presets' then
        if action==1 then
            local name=text:match('^%s*(.-)%s*$')
            if E:SaveContext(name) then self.window.input:SetText('') else self.status=FS.L.M_WORKBENCH_ENTER_A_PRESET_NAME_YOU_CAN end
        elseif r and action==2 then
            if not E:UseContext(r.id) then self.status=FS.L.M_WORKBENCH_THIS_PRESET_COULD_NOT_BE_APPLIED end
        elseif r and action==3 then
            d.contexts[r.id]=nil; FS.modules.Profiles:PersistCurrent()
        end
    elseif view=='Accessibility' then
        if action==3 then E:Undo() elseif action==2 then local values={'Original','Color-friendly','High contrast'}; for i,v in ipairs(values) do if d.palette==v then d.palette=values[i%3+1]; break end end; E:Refresh(); FS.modules.Nameplates:RefreshPlates()
        elseif r and r.kind=='preset' then E:ApplyPreset(r.name); FS.Typography:Apply(); FS.modules.UnitFrames:SettingsChanged() end
    elseif view=='Rare sightings' then
        local options=d.discovery
        if action==1 then options.enabled=not options.enabled; E:SyncDiscovery()
        elseif action==2 then options.elites=not options.elites
        elseif action==4 then options.portrait=not options.portrait
        elseif action==3 and r and r.sighting then
            local sighting=r.sighting
            local stamp=T:Call(date,'%d %b %Y %H:%M:%S',sighting.time) or FS.L.M_WORKBENCH_TIME_UNAVAILABLE
            local lines={sighting.kind,'NPC ID: '..sighting.id,FS.L.M_WORKBENCH_DETECTED_VIA..sighting.source,stamp}
            if sighting.level and sighting.level>0 then lines[#lines+1]=FS.L.M_WORKBENCH_LEVEL..sighting.level end
            E:TextDialog(sighting.name,table.concat(lines,'\n'),true)
        end
    elseif view==FS.ProfileBackups.view then
        FS.ProfileBackups:Action(self,action,r)
    elseif view=='Notification Center' then
        FS.Notifications:Action(self,action,r)
    elseif view=='Alerts' and r then
        local a=E:AlertOptions(r.name,true)
        if action==3 then self.status=E:Alert(r.name,true) and FS.L.M_WORKBENCH_PLAYED_ON..a.channel..FS.L.M_WORKBENCH_VOLUME_FOLLOWS_THE_GAME_CHANNEL or FS.L.M_WORKBENCH_SILENT_OR_AUDIO_API_UNAVAILABLE
        elseif action==4 then
            if a.popup then a.history=not a.history end
            a.popup=not a.popup
        else local key=action==1 and 'sound' or 'channel'; local values=action==1 and {'Silent','Bell','Ready','Warning'} or {'SFX','Master','Dialog'}; for i,v in ipairs(values) do if a[key]==v then a[key]=values[i%#values+1]; break end end end
    elseif view=='NPC rules' then
        if action==1 then E:SaveNPCRule(tonumber(text) or E:NPCID('target')) elseif r and action==2 then E:SaveNPCRule(r.npc) elseif r then d.npcRules[r.npc]=nil; FS.modules.Nameplates:RefreshPlates() end
    elseif view=='Important casts' then
        if action==1 then local id=tonumber(text); if T:Number(id) and id>0 then d.importantSpells[math.floor(id)]=true end
        elseif action==2 then FS:ConfigureModule('Nameplates') elseif r then d.importantSpells[r.spell]=nil end
    elseif view=='Chat keywords' then
        if action==1 then if not E:AddKeyword(text) then self.status=FS.L.M_WORKBENCH_ENTER_A_UNIQUE_KEYWORD_OF_2 end
        elseif action==2 then d.keywordsEnabled=not d.keywordsEnabled elseif r then table.remove(d.keywords,r.index) end; E:UpdateFilters()
    elseif view=='Chat history' then
        if action==1 then d.captureChat=not d.captureChat; E:UpdateFilters()
        elseif action==2 then E:TextDialog(FS.L.M_WORKBENCH_COPY_CHAT_HISTORY,table.concat(E.chat,'\n'),true)
        else E.chat={}; E.lastChatKey=nil end
    elseif view=='Guild notes' and r then
        if action==1 then toggle(d.guildFavorites,r.key) elseif action==2 then d.guildNotes[r.key]=text~='' and text:sub(1,256) or nil else d.guildNotes[r.key]=nil end
    elseif view=='Recent groups' then
        if action==1 then d.trackGroups=not d.trackGroups; E:GroupChanged() elseif action==2 then d.recentGroups={} elseif r then d.recentGroups[r.key]=nil end
    elseif view=='Item checklists' then
        if action==3 and r then d.checklists[r.list][r.item]=nil
        else E:Form(action==1 and FS.L.M_WORKBENCH_ADD_CHECKLIST_ITEM or FS.L.M_WORKBENCH_EDIT_CHECKLIST_GOAL,{{label=FS.L.M_WORKBENCH_CHECKLIST_NAME,value=r and r.list or '',limit=32},{label=FS.L.M_WORKBENCH_ITEM_ID,value=(action==1 and FS.modules.Bags.selected and FS.modules.Bags.selected.id) or (r and r.item) or ''},{label=FS.L.M_WORKBENCH_REQUIRED_QUANTITY,value=r and r.required or 1}},function(name,id,count) return E:Checklist(name,tonumber(id),tonumber(count)) end) end
    elseif view=='Buyback' then
        if action==1 and r then if not E:Buyback(r.index) then self.status=FS.L.M_WORKBENCH_BUYBACK_UNAVAILABLE_ITEM_CHANGED_OR_INSUFFICIENT end elseif action==2 then FS.modules.Bags:ShowTools() end
    elseif view=='Loot session' then if action==1 then E.loot={items=0,value=0,unknown=0} elseif action==2 then FS.modules.Loot:ShowWindow() end
    elseif view=='Gathering runs' then
        if action==1 and r and r.kind=='gathering-route' then
            local ok,message=FS.modules.Professions:LoadPersonalRoute(r.name,true,showLoadedRoute)
            if not ok then self.status=message end
        elseif action==2 then
            if E:FinishGathering(FS.L.M_WORKBENCH_FINISHED_MANUALLY) then self.status=FS.L.M_WORKBENCH_RUN_SAVED end
        elseif action==3 and r and r.run then
            local run=r.run
            local stamp=T:Call(date,'%d %b %Y %H:%M',run.time) or FS.L.M_WORKBENCH_DATE_UNAVAILABLE
            local lines={stamp,r.text,T:Text(run.result)}
            if not run.partial and run.duration>0 then
                lines[#lines+1]=(FS.L.M_WORKBENCH_LOOT_PER_HOUR_1F_ITEMS):format(run.total*3600/run.duration)
            end
            local comparison
            for i=r.index+1,#d.gatheringRuns do
                local previous=d.gatheringRuns[i]
                if not run.partial and type(previous)=='table' and not previous.partial
                    and previous.route==run.route and previous.result==run.result
                    and T:Number(previous.duration) and T:Number(previous.total) then
                    comparison=previous
                    lines[#lines+1]=(FS.L.M_WORKBENCH_COMPARED_WITH_PREVIOUS_RUN_0F_SEC):format(run.duration-previous.duration,run.total-previous.total)
                    break
                end
            end
            if run.partial then lines[#lines+1]=FS.L.M_WORKBENCH_SOME_ITEMS_WERE_OMITTED_AFTER_THE end
            local items,counts={},{}
            if type(run.items)=='table' then
                for id,count in pairs(run.items) do
                    if T:Number(id) and T:Number(count) then counts[id]=count end
                end
            end
            local priorItems=comparison and type(comparison.items)=='table' and comparison.items
            if priorItems then
                for id,count in pairs(priorItems) do
                    if T:Number(id) and T:Number(count) and not counts[id] then counts[id]=0 end
                end
            end
            for id,count in pairs(counts) do
                local name=T:Text(T:Call(C_Item and C_Item.GetItemInfo,id))
                local prior=priorItems and priorItems[id]
                local delta=priorItems and (' (%+.0f)'):format(count-(T:Number(prior) and prior or 0)) or ''
                items[#items+1]=(name~='' and name or FS.L.M_WORKBENCH_ITEM..id)..' x'..count..delta
            end
            table.sort(items)
            for _,line in ipairs(items) do lines[#lines+1]=line end
            E:TextDialog(FS.L.M_WORKBENCH_GATHERING_RUN..run.route,table.concat(lines,'\n'),true)
        elseif action==4 then self:Choose('Route Library') end
    elseif view=='Profession recommendations' then
        if action==1 and r then
            local entry=r.recommendation
            E:TextDialog(r.text,entry.tip..FS.L.M_WORKBENCH_N_NSOURCE_WOW_PROFESSIONS_WOW_FOREVER..guideRoot..entry.guide,true)
        elseif action==2 then self:Choose('Route Library') end
    elseif view=='Route Library' and self.gatherFilter then
        if action==4 then changeGatherFilter(self,nil)
        elseif action==1 then
            local nextFilter='All'
            local order=FS.modules.Professions.gatheringOrder
            if self.gatherFilter=='All' then nextFilter=order[1]
            else
                for i,prof in ipairs(order) do
                    if self.gatherFilter==prof then nextFilter=order[i+1] or 'All'; break end
                end
            end
            changeGatherFilter(self,nextFilter)
        elseif (action==2 or action==3) and r and r.kind=='gather-preset' then
            local ok,message=FS.modules.Professions:LoadGatheringPreset(r.profession,r.route,action==3,showLoadedRoute)
            if not ok then self.status=message end
        end
    elseif view=='Route Library' then
        local name=r and r.name
        if action==4 and not name then
            if not FS:IsModuleEnabled('Professions') then FS.Beginner:ShowModule('Professions'); return end
            changeGatherFilter(self,'All')
        elseif action==1 then
            local newName=text:match('^%s*(.-)%s*$')
            local ok,message=E:SaveRoute(newName,d.waypointQueue,newName==name)
            self.status=ok and (FS.L.M_WORKBENCH_SAVED_ROUTE..newName) or message
        elseif action==2 then
            if r and r.kind=='route-recommendations' then self:Choose('Profession recommendations')
            elseif name then
                local ok,message=FS.modules.Professions:LoadPersonalRoute(name,false,showLoadedRoute)
                if not ok then self.status=message end
            end
        elseif action==3 then
            if name then
                local code=E:Encode({kind='route',version=1,name=name,stops=d.routes[name],details=d.routeDetails[name]})
                E:TextDialog(FS.L.M_WORKBENCH_SHARE_ROUTE..name,code,true)
            elseif r and r.kind=='route-import' then
                E:TextDialog(FS.L.M_WORKBENCH_IMPORT_ROUTE,'',false,function(code) return E:PreviewRoute(code) end,
                    function(data) return E:SaveRoute(data.name,data.stops,false,data.details) end)
            elseif r and r.kind=='route-waypoints' then
                local newName=text:match('^%s*(.-)%s*$')
                if newName=='' then self.status=FS.L.M_WORKBENCH_ENTER_A_ROUTE_NAME_BEFORE_IMPORTING; return end
                local dialog=E:TextDialog(FS.L.M_WORKBENCH_IMPORT_WAY_COORDINATES..newName,'',false,
                    function(waypoints) return E:PreviewWaypointText(waypoints,newName) end,
                    function(data) return E:SaveRoute(data.name,data.stops) end)
                dialog.status:SetText(FS.L.M_WORKBENCH_PASTE_ONE_WAY_WAYPOINT_PER_LINE)
                dialog:Layout()
            elseif r and r.kind=='route-gathering' then self:Choose('Gathering runs')
            end
        elseif action==4 and name then
            local details=d.routeDetails[name] or {}
            E:Form(FS.L.M_WORKBENCH_MANAGE_ROUTE..name,{
                {label=FS.L.M_WORKBENCH_ROUTE_NAME_CLEAR_TO_DELETE_THIS,value=name,limit=40},
                {label=FS.L.M_WORKBENCH_PROFESSION_OPTIONAL,value=details.profession,limit=32},
                {label=FS.L.M_WORKBENCH_MINIMUM_SKILL_OPTIONAL,value=details.minimum,limit=4},
                {label=FS.L.M_WORKBENCH_MAXIMUM_SKILL_OPTIONAL,value=details.maximum,limit=4},
                {label=FS.L.M_WORKBENCH_SOURCE_OR_AUTHOR_INCLUDED_IN_SHARED,value=details.source,limit=100},
            },function(newName,profession,minimum,maximum,source)
                return E:RenameRoute(name,newName,{profession=profession,minimum=minimum,maximum=maximum,source=source})
            end)
        end
    elseif view=='Waypoint queue' then
        if action==4 then self:Choose('Route Library')
        elseif E.gathering and action~=1 then self.status=FS.L.M_WORKBENCH_FINISH_RECORDING_THE_RUN_BEFORE_EDITING
        elseif E.gathering and r and r.kind=='pin' then self.status=FS.L.M_WORKBENCH_FINISH_RECORDING_THE_RUN_BEFORE_ADDING
        elseif action==1 then if r and r.kind=='pin' then if #d.waypointQueue<50 then d.waypointQueue[#d.waypointQueue+1]=E.Copy(FS.db.map.pins[r.index]) end else E:StartQueue() end
        elseif action==2 and r and r.kind=='queue' and r.index>1 then local p=table.remove(d.waypointQueue,r.index); table.insert(d.waypointQueue,r.index-1,p); E.queueActive=false
        elseif action==3 then if r and r.kind=='queue' then table.remove(d.waypointQueue,r.index) end; E.queueActive=false; FS.modules.Map:ClearNavigation() end
    elseif view=='Leveling session' then if action==1 then E:ResetXP() elseif action==2 then FS.modules.QoL:ShowWindow() end
    elseif view=='Reputation Tracker' then
        if action==1 then
            local _,message=E:RecordReputations(); self.status=message
        elseif action==2 then
            local order={'All','Watched','Exalted','In progress'}; local nextFilter='All'
            for i,name in ipairs(order) do if (self.repFilter or 'All')==name then nextFilter=order[i%#order+1]; break end end
            self.repFilter=nextFilter
        elseif action==3 then
            local chars={}
            for key,rec in pairs(E:StockRecords()) do
                if type(rec)=='table' and type(rec.reputations)=='table' and type(rec.reputations.items)=='table' and #rec.reputations.items>0 then
                    chars[#chars+1]=key
                end
            end
            table.sort(chars)
            if #chars==0 then
                self.repChar=nil; self.status=FS.L.M_WORKBENCH_NO_SAVED_CHARACTER_REPUTATION_SNAPSHOTS_YET
            elseif not self.repChar then
                self.repChar=chars[1]
            else
                local idx
                for i,k in ipairs(chars) do if k==self.repChar then idx=i; break end end
                self.repChar=(idx and idx<#chars) and chars[idx+1] or nil
            end
        end
    elseif view=='Legacy Challenges' then
        if action==1 then
            local _,message=E:RecordAchievements(); self.status=message
        elseif action==2 then
            local order={'All','Legacy','In progress','Completed'}; local nextFilter='All'
            for i,name in ipairs(order) do if (self.achFilter or 'All')==name then nextFilter=order[i%#order+1]; break end end
            self.achFilter=nextFilter
        elseif action==3 and r and r.kind=='achievement' and r.item then
            local item=r.item
            local lines={
                item.name,
                FS.L.M_WORKBENCH_CATEGORY..item.category..FS.L.M_WORKBENCH_POINTS..item.points,
                FS.L.M_WORKBENCH_STATUS..(item.completed and 'Completed' or (item.totalCriteria>0 and (item.doneCriteria..' / '..item.totalCriteria..FS.L.M_WORKBENCH_CRITERIA_COMPLETE) or 'In progress')),
            }
            if item.description and item.description~='' then lines[#lines+1]=''; lines[#lines+1]=item.description end
            E:TextDialog(FS.L.M_WORKBENCH_LEGACY_CHALLENGE_DETAILS,table.concat(lines,'\n'),true)
        end
    elseif view=='Guild Tools' then
        FS.GuildTools:Action(self,action,r)
    elseif view=='Statistics Dashboard' then
        FS.Statistics:Action(self,action)
    elseif view==FS.DeathRecap.view then
        FS.DeathRecap:Action(self,action,r)
    elseif view==FS.InventoryReview.view then
        FS.InventoryReview:Action(self,action,r)
    elseif view==FS.InstanceAssistant.view then
        FS.InstanceAssistant:Action(self,action,r)
    elseif view=='Best in slot' then
        FS.modules.GearAdvisor:PlanAction(action,r)
    elseif view=='Smart Farming' then
        FS.Farming:Action(self,action,r)
    elseif view==FS.SmartTooltips.view then
        FS.SmartTooltips:Action(self,action,r)
    elseif view==FS.DungeonProgress.view then
        FS.DungeonProgress:Action(self,action,r)
    elseif view=='Smart Visibility' then
        FS.Visibility:Action(action,r)
    elseif view=='Dynamic Performance' then
        FS.Performance:DynamicAction(action,r)
    elseif view=='Performance' then
        if action==4 and self.actionLabels[4]=="Memory Inspector" then self:Choose(FS.MemoryInspector.view,nil,"")
        else FS.Performance:Action(action) end
    elseif view==FS.MemoryInspector.view then
        FS.MemoryInspector:Action(action,r)
        self.page=1; self.selected=nil
    elseif view=='Maintenance' then if action==1 then E:TextDialog(FS.L.M_WORKBENCH_SUPPORT_REPORT,FS:SupportReport(),true) elseif action==2 then E.audit={} else E:Undo() end end
end

local trainerEvents=CreateFrame('Frame')
FS:RegisterClientEvent(trainerEvents,'TRAINER_SHOW')
FS:RegisterClientEvent(trainerEvents,'TRAINER_UPDATE')
FS:RegisterClientEvent(trainerEvents,'TRAINER_CLOSED')
trainerEvents:SetScript('OnEvent',function(_,event)
    if event~='TRAINER_UPDATE' then
        W.trainerRevision=(W.trainerRevision or 0)+1
        if W.training then W:StopTraining(FS.L.M_WORKBENCH_TRAINER_CHANGED_OR_CLOSED) end
    end
    if W.window and W.window:IsShown() and W:Data().view=='Trainer preview' then
        C_Timer.After(0,function()
            if W.window:IsShown() and W:Data().view=='Trainer preview' then W:Refresh() end
        end)
    end
end)
