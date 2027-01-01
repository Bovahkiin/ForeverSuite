local _,FS=...
local B,H,T=FS.Beginner,FS.HUD,FS.Tools
local categories={"All","Settings","Modules","Items","Talents","Presets"}
local categoryIcons={All="Grid",Settings="Sliders",Modules="Layers",Items="Bag",Talents="Sparkles",Presets="Layout"}

local function focus(view,id)
    local w=FS.modules.Workbench
    if not FS:IsModuleEnabled("Workbench") then B:ShowModule("Workbench");return end
    w:Choose(view,nil,"")
    for i,row in ipairs(w.rows) do
        if row.id==id then
            w.selected=row
            w.page=math.ceil(i/math.min(#w.window.cells,w.window.fsContextRows or #w.window.cells))
            w:Render()
            return
        end
    end
end

local function presets(add)
    local profiles=FS.db.profiles
    for name in pairs(FS.db.extras.contexts) do
        add("Presets",name,"Layout preset",function() focus("Layout presets",name) end)
    end
    for name in pairs(profiles.saved) do
        add("Presets",name,"Profile",function() focus("Profiles","profile:"..name) end)
    end
    for id,p in pairs(profiles.communityPresets) do
        if type(p)=="table" and T:Text(p.name)~="" then
            local by=T:Text(p.author)
            add("Presets",p.name,"Community preset"..(by~="" and " by "..by or ""),
                function() focus("Profiles","communityPreset:"..id) end,T:Text(p.description))
        end
    end
end

local function details(key,title,entries,description)
    local f=B:Window(key,title)
    local search=B.searchWindow
    if search then
        f.back:SetText("Back to search results")
        FS.Widgets:ClickOnce(f.back,function() B:Search(search.search:GetText(),search.page,search.category) end)
    end
    B:Present(f,entries,description)
end
local function compare(plan)
    local a=FS.modules.TalentAdvisor
    if not FS:IsModuleEnabled(a.name) then B:ShowModule(a.name);return end
    a.compareKeys={a:Selected()==plan and "active" or "build:"..plan.id}
    a.tab="Compare";a.picking=nil;a.message=nil;a.page=1
    a:ShowWindow()
end
local function talentInfo(c,n)
    local a=FS.modules.TalentAdvisor
    local lines={c.groups[n.group].." | Max rank "..n.max}
    if n.gate>0 then lines[#lines+1]="Requires "..n.gate.." points in this tree." end
    if n.pre~=0 then lines[#lines+1]="Requires "..c.nodes[n.pre].name.." at rank "..n.preRank.."." end
    local effect=T:Text(T:Call(C_Spell and C_Spell.GetSpellDescription,n.spells[1]))
    if effect~="" then lines[#lines+1]=effect end
    local entries={{text="Open talent tree",enabled=FS:IsModuleEnabled(a.name),run=function()
        a.tab="Talents";a.page=1;a.message=nil;a:ShowWindow()
    end}}
    for _,plan in ipairs(a:Builds()) do
        local ranks=a:ValidatePlan(plan)
        if ranks and ranks[n.id] then
            entries[#entries+1]={text="Compare | "..T:Text(plan.name).." | "..ranks[n.id].."/"..n.max,
                help=a:TalentReason(plan,n.id,ranks),run=function() compare(plan) end}
        end
    end
    details("talentResult",n.name,entries,table.concat(lines,"\n"))
end
local function talents(add)
    local a=FS.modules.TalentAdvisor
    local c=a:Catalog()
    if not c then return end
    for _,n in pairs(c.nodes) do
        add("Talents",n.name,c.groups[n.group].." | "..c.class,function() talentInfo(c,n) end,
            n.id.." "..table.concat(n.spells," "))
    end
    local function build(p)
        if type(p)=="table" and p.class==c.class and T:Text(p.id)~="" and T:Text(p.name)~="" then
            add("Talents",p.name,"Build | "..T:Text(p.goal).." | "..T:Text(p.origin),
                function() compare(p) end,c.class.." "..T:Text(p.author))
        end
    end
    for _,plan in ipairs(c.builds) do build(plan) end
    local library=FS.Hub:Data().talents
    if type(library)=="table" and type(library.builds)=="table" then
        for _,plan in pairs(library.builds) do build(plan) end
    end
end

local function itemName(id)
    return T:Text(T:Call(C_Item and C_Item.GetItemInfo or GetItemInfo,id))
end
-- Keep just names and IDs for the open search session. Do not request
-- thousands of uncached item records, or load either external data pack.
local function itemIndex()
    local items={}
    local cached=C_Item and C_Item.IsItemDataCachedByID
    local canCheck=type(cached)=="function"
    local function add(id,name,localItem)
        if not T:Number(id) or id<=0 or id%1~=0 or id>100000000 then return end
        if T:Text(name)~="" then items[id]=name
        elseif items[id]==nil and (localItem or (canCheck and T:Call(cached,id))) then items[id]=itemName(id)
        elseif items[id]==nil then items[id]="" end
    end
    local bags=C_Container
    if bags then
        for bag=0,FS.modules.Vendor:BagLimit() do
            local slots=T:Call(bags.GetContainerNumSlots,bag)
            if T:Number(slots) and slots<=500 then
                for slot=1,slots do
                    local info=T:Call(bags.GetContainerItemInfo,bag,slot)
                    if type(info)=="table" then add(info.itemID,T:Text(info.hyperlink):match("%[(.-)%]"),true) end
                end
            end
        end
    end
    for slot=1,19 do add(T:Call(GetInventoryItemID,"player",slot),nil,true) end
    for _,goal in pairs(FS.db.extras.wishlist) do add(goal.item,nil,true) end
    local function counts(section)
        if type(section)=="table" and type(section.counts)=="table" then
            for id in pairs(section.counts) do add(id) end
        end
    end
    for _,record in pairs(FS.Hub:Characters()) do
        if type(record)=="table" then
            counts(record.bags);counts(record.bank)
            if type(record.bis)=="table" then
                for _,set in ipairs({"A","B"}) do
                    local picks=record.bis[set]
                    if type(picks)=="table" then for _,id in pairs(picks) do add(id) end end
                end
            end
            if type(record.gear)=="table" and type(record.gear.items)=="table" then
                for _,item in pairs(record.gear.items) do
                    if type(item)=="table" then add(item.id,item.name) end
                end
            end
        end
    end
    for _,drop in pairs(FS.db.extras.encounterLoot) do
        if type(drop)=="table" and type(drop.items)=="table" then
            for id in pairs(drop.items) do add(id) end
        end
    end
    for _,list in pairs(FS.db.extras.checklists) do
        if type(list)=="table" then for id in pairs(list) do add(id) end end
    end
    for id,entry in pairs(FS.modules.GearAdvisor.plannerItemCache or {}) do
        if type(entry)=="table" and entry.item then add(id,entry.item.name) end
    end
    return items
end

-- Only a deliberate visit to Items can load the gear pack. Skip uncached
-- names rather than scheduling an item download for every catalog entry.
local function addCatalog(session)
    if session.catalog then return end
    local cached=C_Item and C_Item.IsItemDataCachedByID
    if type(cached)~="function" then return end
    local catalog=FS.modules.GearAdvisor:LoadGearCatalog()
    if not catalog then return end
    session.catalog=catalog
    for id in pairs(catalog.items) do
        if (not session.items[id] or session.items[id]=="") and T:Call(cached,id) then
            local name=itemName(id)
            if name~="" then session.items[id]=name end
        end
    end
end

local function itemInfo(id,label)
    local name=itemName(id)
    local title=(name~="" and name or label).." #"..id
    local lines,entries={},{}
    local function action(text,run,enabled)
        entries[#entries+1]={text=text,run=run,enabled=enabled}
    end
    local carried=T:Call(C_Item and C_Item.GetItemCount or GetItemCount,id,false)
    if T:Number(carried) then lines[#lines+1]="Carried | "..carried end
    local alts=FS.SmartTooltips:AltLine(id)
    if alts then lines[#lines+1]=alts end
    for key,goal in pairs(FS.db.extras.wishlist) do
        if goal.item==id then
            action((goal.acquired and "Acquired" or "Wishlist").." | "..goal.instance.." / "..goal.boss,
                function() focus("Gear Wishlist",key) end)
        end
    end
    local catalog=FS.modules.GearAdvisor:LoadGearCatalog()
    local item=catalog and catalog.items[id]
    if item then
        for _,index in ipairs(item[3]) do
            local source=catalog.sources[index]
            if source and source[1]=="Boss" and #lines<5 then
                lines[#lines+1]=source[2].." / "..source[3]
            end
        end
    end
    if #lines==0 then lines[1]="No local quantity or boss source available." end
    action("Find in Bags",function() FS.InventoryReview:FindInBags(id) end,FS:IsModuleEnabled("Bags"))
    action("Add to Gear Wishlist",function() FS.modules.Workbench:WishlistForm(nil,nil,id) end)
    details("itemResult",title,entries,table.concat(lines,"\n"))
end
local function items(add,query,session,filter)
    local function offer(id,name)
        if name=="" then name="Item" end
        add("Items",name,"#"..id,function() itemInfo(id,name) end,nil,nil,true)
    end
    local exact=query:match("^#?(%d+)$") or query:match("item:(%d+)")
    if exact then
        local id=tonumber(exact)
        if id and id>0 and id<=100000000 then
            local name=itemName(id)
            if name=="" then session.waitingID=id end
            offer(id,name)
        end
        return
    end
    if #query==1 then return end
    if not session.items then session.items=itemIndex() end
    if filter=="Items" or FS.GearCatalog then addCatalog(session) end
    -- Tokenize once per search, not once per known item. Cache lowercase
    -- names only for this open window, and preserve the original labels.
    local tokens={}
    for word in query:gmatch("%S+") do tokens[#tokens+1]=word end
    local lower=session.itemKeys or {}
    session.itemKeys=lower
    for id,name in pairs(session.items) do
        if name~="" then
            local key=lower[id] or name:lower()
            lower[id]=key
            local matched=true
            for i=1,#tokens do
                if not key:find(tokens[i],1,true) then matched=false; break end
            end
            if matched then offer(id,name) end
        end
    end
end

local function modules(add)
    for name in FS:EachModule() do
        add("Modules",B:Title(name),FS:IsModuleEnabled(name) and "Enabled" or "Disabled",
            function() B:ShowModule(name) end,name.." "..B:SearchText(name))
    end
    for _,tool in ipairs(FS.Workspace.tools or {}) do
        if tool.view or not tool.owner or tool.id=="history" or tool.id=="dungeonLoot" then
            add("Modules",tool.title,"Tool",function() FS.Workspace:OpenTool(tool) end,tool.searchText or tool.description,tool.guide)
        end
    end
end

function B:Find(query,filter,session)
    if InCombatLockdown() or FS.databaseReadOnly then return {} end
    query=T:Text(query):lower():match("^%s*(.-)%s*$")
    filter=filter or "All"
    session=session or {}
    session.waitingID=nil
    local results,seen={},{}
    local function wants(group) return filter=="All" or group==filter end
    local function add(group,name,detail,run,keywords,original,matched)
        if not wants(group) then return end
        local text=name..(detail~="" and " | "..detail or "")
        if not matched and (not original or group=="Modules") and not self:Matches(text.." "..(keywords or ""),query) then return end
        if original and original.id and not original.row then
            if seen[original.id] then return end
            seen[original.id]=true
        end
        local lower=name:lower()
        local rank=lower==query and 1 or lower:find(query,1,true)==1 and 2 or lower:find(query,1,true) and 3 or 4
        if original and not original.row or group=="Items" and query:find("%d") then rank=0 end
        results[#results+1]={text=name,sub=detail,icon=categoryIcons[group],value=group,run=run,group=group,rank=rank,row=original and original.row}
    end
    if wants("Settings") then
        if query=="" and filter=="All" then
            for _,task in ipairs(self.tasks) do add("Settings",task.text,"",task.run,nil,task) end
        else
            session.settings=session.settings or FS.Extensions:SettingsIndex()
            local grouped={}
            for _,result in ipairs(self:FindSettings(query,session.settings)) do
                local row=result.row
                -- A broad search like "bags" should lead to its module once.
                -- Keep specific controls ("bags height") and the full Settings filter.
                if row and filter=="All" and grouped[row.owner]==nil then
                    local module=FS.modules[row.owner]
                    grouped[row.owner]=module and self:Matches(module.title or row.owner,query)
                        and self:Matches(self:Title(row.owner).." "..row.owner.." "..self:SearchText(row.owner),query) or false
                end
                if not row or row.key~="" and not grouped[row.owner] then
                    add("Settings",result.text,"",result.run,nil,result)
                end
            end
        end
        add("Settings","Quick Settings","Control Center",function() FS.Workspace:ShowQuickSettings() end,
            "minimap button performance gear scores waypoints loot in combat quest tracker")
        add("Settings","Welcome message","Control Center",function() FS:ShowWorkspacePage("settings") end)
    end
    if query~="" or filter~="All" then
        if wants("Modules") then modules(add) end
        if wants("Talents") then talents(add) end
        if wants("Presets") then presets(add) end
        if wants("Items") then items(add,query,session,filter) end
    end
    table.sort(results,function(a,b)
        if a.rank~=b.rank then return a.rank<b.rank end
        if a.group~=b.group then
            if a.group=="Settings" then return true end
            if b.group=="Settings" then return false end
            return a.group<b.group
        end
        if a.text~=b.text then return a.text<b.text end
        return a.sub<b.sub
    end)
    return results
end

local function cancelSearch(f)
    f.pendingSearch=nil
    f.editDeadline=nil
    FS:SetClientEventEnabled(f,"PLAYER_REGEN_ENABLED",false)
end

-- Keep one wake-up for a burst of edits or item arrivals. A direct search,
-- category change or closed window invalidates the callback.
local function queueSearch(f,edited)
    if edited then
        if not f.editDeadline then
            for _,row in ipairs(f.rows) do row.action=nil; row:SetEnabled(false) end
        end
        f.editDeadline=GetTime()+.12
    end
    if f.pendingSearch then return end
    local function refresh()
        if f.pendingSearch~=refresh then return end
        if not f:IsShown() or not FS.window or FS.window.embeddedPage~=f then return cancelSearch(f) end
        local remaining=f.editDeadline and f.editDeadline-GetTime()
        if remaining and remaining>.001 then return C_Timer.After(remaining,refresh) end
        if InCombatLockdown() then
            FS:SetClientEventEnabled(f,"PLAYER_REGEN_ENABLED",true)
            return
        end
        local page=f.editDeadline and 1 or f.page
        local offset=not f.editDeadline and FS.window.scrollOffset
        cancelSearch(f)
        if B:Search(f.search:GetText(),page,f.category) and offset and offset>0 then FS:ScrollConfig(offset) end
    end
    f.pendingSearch=refresh
    C_Timer.After(edited and .12 or .08,refresh)
end

local function itemReady(f,event,id,success)
    if event=="PLAYER_REGEN_ENABLED" then
        if f.pendingSearch then f.pendingSearch() end
        return
    end
    if not f:IsShown() or not T:Number(id) or not H:Safe(success) or success~=true then return end
    local index=f.index
    if not index then return end
    local exact=index.waitingID==id
    local old=index.items and index.items[id]
    local missing=old=="" or (old==nil and index.catalog and index.catalog.items[id])
    if not exact and not missing then return end
    local name=itemName(id)
    if name=="" then return end
    if exact then index.waitingID=nil end
    if index.items then
        index.items[id]=name
        if index.itemKeys then index.itemKeys[id]=nil end
    end
    if f.category~="Items" and f.category~="All" then return end
    -- Gear Planner can emit many events. Keep the index current
    -- without repainting the visible page for unrelated names.
    local query=T:Text(f.search:GetText()):match("^%s*(.-)%s*$")
    if exact or (query=="" and f.category=="Items") or (#query>1 and B:Matches(name,query)) then
        queueSearch(f,false)
    end
end

local function watchItems(f,active)
    FS:SetClientEventEnabled(f,"ITEM_DATA_LOAD_RESULT",active)
    FS:SetClientEventEnabled(f,"GET_ITEM_INFO_RECEIVED",active)
end

local function buildSearch(f)
    f.search=T:Edit(f,24,0,852)
    T:SearchField(f.search)
    f.search:SetMaxLetters(100)
    f.search:SetScript("OnTextChanged",function(_,user)
        if user then queueSearch(f,true) end
    end)
    f.search:SetScript("OnEnterPressed",function(input) B:Search(input:GetText(),1,f.category) end)
    f:SetScript("OnEvent",itemReady)
    f.search:SetScript("OnEscapePressed",function(input) input:ClearFocus();FS:ClearEmbedded(true) end)
    f:HookScript("OnHide",function()
        cancelSearch(f)
        watchItems(f,false)
        f.index=nil
    end)
    f.filters={}
    for i,category in ipairs(categories) do
        f.filters[i]=H:Button(f,category,0,0,132,function() B:Search(f.search:GetText(),1,category) end)
        FS.Eclipse:StyleButton(f.filters[i],categoryIcons[category])
    end
    function f:LayoutFilters(y)
        local height=36
        for i,b in ipairs(self.filters) do
            local name=categories[i]
            FS.Eclipse:Selected(b,name==self.category)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT",24+(i-1)*144,-y)
            height=math.max(height,H:FitButton(b,2))
        end
        for _,b in ipairs(self.filters) do b:SetHeight(height) end
        return y+height+14
    end
end

function B:Search(query,page,category)
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat);return false end
    if not self:Allowed() then return false end
    FS:CreateConfigWindow()
    local f=self:Window("searchWindow","Global Search")
    if not f.search then buildSearch(f) end
    cancelSearch(f)
    local raw=T:Text(query)
    query=raw:match("^%s*(.-)%s*$")
    f.category=category or "All"
    if f.search:GetText()~=raw then f.search:SetText(raw) end
    local index=f.index or {}
    local results=self:Find(query,f.category,index)
    local pages=math.max(1,math.ceil(#results/7))
    page=math.max(1,math.min(pages,page or 1))
    f.page=page
    local entries={}
    for i=(page-1)*7+1,math.min(page*7,#results) do entries[#entries+1]=results[i] end
    if pages>1 then
        entries[#entries+1]={text=FS.L.M_BEGINNER_PREVIOUS_RESULTS,enabled=page>1,run=function() self:Search(raw,page-1,f.category) end}
        entries[#entries+1]={text=FS.L.M_BEGINNER_NEXT_RESULTS,enabled=page<pages,run=function() self:Search(raw,page+1,f.category) end}
    end
    local hint="Choose Settings for individual options. Use #123 for an item ID."
    if f.category=="Items" then hint="Search known items by name (two or more characters), item link or exact ID."
    elseif f.category=="Talents" then hint="Search this character's class talents and builds. Opening a build starts a comparison."
    elseif f.category=="Presets" then hint="Select a saved layout, profile or community preset to review it before applying."
    elseif query=="" and f.category=="All" then hint="Search settings, modules, items, class talents and saved presets. Try one of these shortcuts." end
    local status=(#results==0 and "No matches. " or #results.." results   /   "..page.." / "..pages.."\n")..hint
    local shown=self:Present(f,entries,status)
    if shown then
        f.index=index
        watchItems(f,index.items~=nil or index.waitingID~=nil)
        if not category then f.search:SetFocus() end
    end
    return shown
end
