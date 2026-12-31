local _,FS=...
local W,H,T=FS.Workspace,FS.HUD,FS.Tools
local function tr(key,...) return FS:Tr("DASH_"..key,...) end
local function at(f,x,y) f:ClearAllPoints(); f:SetPoint("TOPLEFT",x,-y) end

-- Only read small summaries here. The underlying modules own all scans,
-- quest planning, combat reporting and price lookups.
local widgets={
    {id="character",icon="User",read=function()
        local level=T:Call(UnitLevel,"player")
        local name=T:Text(T:Call(UnitName,"player"))
        return T:Number(level) and (name.." · "..tr("LEVEL",level)) or name
    end,open=function() FS.Beginner:ShowCharacterOverview() end},
    {id="quests",icon="Scroll",owner="Quests",read=function()
        local q=FS.modules.Quests
        local first=q.tracker and q.tracker:IsShown() and q.tracker.cards[1].row
        return first and first.title or tr("LOG",#q.rows)
    end,open=function() FS.modules.Quests:ShowWindow() end},
    {id="gear",icon="Shield",owner="GearAdvisor",read=function()
        local gear=FS.modules.Gear.data
        if FS:IsModuleEnabled("Gear") and gear and gear.percent then return tr("DURABILITY",gear.percent) end
    end,open=function()
        local g=FS.modules.GearAdvisor; g:ChooseAdvisorView("Gear check"); g:ShowWindow()
    end},
    {id="loot",icon="Star",owner="LootFeed",read=function()
        local f=FS.modules.LootFeed
        local run=f.run or f.runs[1]
        if run then return run.name.." · "..tr("ITEMS",run.quantity) end
    end,open=function() FS.modules.LootFeed:ShowRuns() end},
    {id="combat",icon="Sword",owner="Combat",read=function()
        local char=FS.Hub:Characters()[FS.Extensions:CharacterKey()]
        local fight=type(char)=="table" and type(char.fights)=="table" and char.fights[1]
        if type(fight)=="table" then
            return T:Text(fight.name)..(T:Number(fight.dps) and " · "..H:Number(fight.dps).." DPS" or "")
        end
    end,open=function() FS.modules.Combat:ShowHistory() end},
    {id="performance",icon="Activity",owner="Workbench",read=function()
        local fps=T:Call(GetFramerate)
        if T:Number(fps) then return ("%.0f FPS"):format(fps) end
    end,open=function() FS.modules.Workbench:Choose("Performance") end},
    {id="statistics",icon="Chart",owner="Workbench",read=function()
        local today=FS.Statistics:Today()
        local record=FS.Hub:Characters()[FS.Extensions:CharacterKey()]
        local totals=type(record)=="table" and type(record.activity)=="table" and record.activity[today]
        if type(totals)=="table" then
            return FS:Tr("STATS_TODAY").." · "..FS:Tr("STATS_QUESTS").." "..(T:Number(totals.quests) and totals.quests or 0)
        end
    end,open=function() FS.modules.Workbench:Choose("Statistics Dashboard") end},
    {id="map",icon="Map",owner="Map",read=function()
        local p=FS.modules.Map.destination
        return p and p.name or T:Call(GetZoneText)
    end,open=function() FS.modules.Map:ShowWindow() end},
    {id="talents",icon="Layers",owner="TalentAdvisor",read=function()
        local a=FS.modules.TalentAdvisor
        if a:Data().selected~="" then local plan=a:Selected(); return plan and plan.name end
    end,open=function() FS.modules.TalentAdvisor:ShowWindow() end},
    {id="bags",icon="Bag",owner="Bags",read=function()
        local free=0
        for bag=0,FS.modules.Vendor:BagLimit() do
            local slots=T:Call(C_Container and C_Container.GetContainerNumFreeSlots or GetContainerNumFreeSlots,bag)
            if not T:Number(slots) then return end
            free=free+slots
        end
        return tr("FREE",free)
    end,open=function() FS:OpenModule("Bags") end},
}
local known={}
for _,spec in ipairs(widgets) do known[spec.id]=spec end

local function usable(spec)
    return not spec.owner or FS:IsModuleEnabled(spec.owner)
end

-- Basic is a view of the current profile, never a new saved widget order.
local function order(compact)
    local value=FS.db.window.widgets
    if type(value)~="string" or #value>160 then value=FS.defaults.window.widgets end
    local ids,shown={},{}
    for id in value:gmatch("[^,]+") do
        if known[id] and not shown[id] and (not compact or usable(known[id])) then
            ids[#ids+1]=id; shown[id]=true
            if compact and #ids==3 then break end
        end
    end
    return ids,shown
end

function W:ChangeWidget(id,target)
    local d=self.dashboard
    if not d.editing or FS.db.setup.advancedModules~=true or d.profile~=FS.db.window or not FS.modules.Profiles:Allowed() then return end
    local ids,shown=order()
    if target=="reset" then
        FS.db.window.widgets=FS.defaults.window.widgets
    else
        if not known[id] then return end
        if target=="add" and not shown[id] then
            ids[#ids+1]=id
        elseif shown[id] then
            if target~="hide" and (not T:Number(target) or target%1~=0 or target<1 or target>#ids) then return end
            for i,current in ipairs(ids) do if current==id then table.remove(ids,i); break end end
            if target~="hide" then table.insert(ids,target,id) end
        else return end
        FS.db.window.widgets=table.concat(ids,",")
    end
    FS.modules.Profiles:PersistCurrent()
    FS:LayoutConfigText()
end

local function endDrag(d)
    if d.drag then d.drag:SetAlpha(1); d.drag=nil end
end

local function finishEditing(d)
    endDrag(d)
    d.editing=false
end

local actions={
    gear="Review equipment",loot="Review dungeon runs",combat="View recent fights",
    performance="Check performance",statistics="Review activity",
    talents=FS.L.M_TALENTADVISOR_CHOOSE_A_BUILD,map=FS.L.M_WORKSPACE_OPEN_MAP_TOOLS,
}

local function makeCard(d,spec)
    local id=spec.id
    local card=H:Button(d,"",0,0,276,function()
        if d.editing or InCombatLockdown() or not usable(spec) then return end
        spec.open()
    end)
    card.spec=spec
    card.fallback=actions[id] or FS.L.M_BEGINNER_OPEN..tr(id:upper())
    card.icon=FS.Eclipse:Icon(card,spec.icon,25)
    card.icon:SetPoint("TOPLEFT",16,-16)
    card.fsLabel:SetJustifyH("LEFT"); at(card.fsLabel,54,13)
    FS:ApplyFont(card.fsLabel,15)
    card.value=H:Label(card,"",54,-37,207)
    card.value:SetTextColor(.69,.7,.8)
    FS:ApplyFont(card.value,13)
    card:RegisterForDrag("LeftButton")
    card:SetScript("OnDragStart",function()
        if not d.editing or InCombatLockdown() then return end
        endDrag(d); d.drag=card; card:SetAlpha(.5)
    end)
    card:SetScript("OnDragStop",function()
        if d.drag~=card then return end
        endDrag(d)
        for _,other in pairs(d.cards) do
            if other~=card and other:IsShown() and other:IsMouseOver() then
                FS:SettingAction(function() W:ChangeWidget(id,other.index) end)
                break
            end
        end
    end)
    card.earlier=H:Button(d,"",0,0,68,function() W:ChangeWidget(id,card.index-1) end)
    card.later=H:Button(d,"",0,0,68,function() W:ChangeWidget(id,card.index+1) end)
    local left=FS.Eclipse:Icon(card.earlier,"Chevron",16)
    left:SetPoint("CENTER"); left:SetTexCoord(1,0,0,1)
    FS.Eclipse:Icon(card.later,"Chevron",16):SetPoint("CENTER")
    H:SetHelp(card.earlier,tr("EARLIER")); H:SetHelp(card.later,tr("LATER"))
    card.hide=H:Button(d,tr("HIDE"),0,0,128,function() W:ChangeWidget(id,"hide") end)
    card.add=H:Button(d,tr("ADD",tr(id:upper())),0,0,276,function() W:ChangeWidget(id,"add") end)
    FS.Eclipse:StyleButton(card.add,"Plus")
    FS.Eclipse:StyleButton(card.hide,"Eye")
    return card
end

function W:BuildDashboard(host)
    local d=CreateFrame("Frame",nil,host)
    self.dashboard=d
    d:SetSize(852,1)
    d.title=FS.Widgets:Label(d,"ForeverSuiteFontLarge"); d.title:SetJustifyH("LEFT")
    d.title.fsFace=FS.boldFont; FS:ApplyFont(d.title,18)
    d.title:SetText(tr("TITLE")); at(d.title,0,5)
    d.edit=H:Button(d,tr("EDIT"),634,0,218,function()
        if FS.db.setup.advancedModules~=true then return end
        if not d.editing and not FS.modules.Profiles:Allowed() then return end
        d.editing=not d.editing; endDrag(d); FS:LayoutConfigText()
    end)
    d.reset=H:Button(d,tr("RESET"),406,0,218,function() self:ChangeWidget(nil,"reset") end)
    FS.Eclipse:StyleButton(d.reset,"Reset")
    d.hint=H:Label(d,tr("HINT"),0,0,852); d.hint:SetTextColor(.69,.7,.8)
    d.cards={}
    d:SetScript("OnHide",finishEditing)
    host:HookScript("OnHide",function() finishEditing(d) end)
end

local function update(card,editing)
    local spec=card.spec
    local enabled=usable(spec)
    local value=enabled and T:Text(spec.read()) or tr("DISABLED")
    if value=="" then value=card.fallback end
    card:SetEnabled(enabled or editing)
    if card.value:GetText()~=value then
        card.value:SetText(value)
        H:SetHelp(card,value)
    end
end

function W:RefreshDashboard()
    local d=self.dashboard
    if not d or not d:IsShown() or not self.host:IsShown() or d.editing or InCombatLockdown() then return end
    for _,card in pairs(d.cards) do if card:IsShown() then update(card,false) end end
end

function W:LayoutDashboard(visible,y)
    local d=self.dashboard
    d:SetShown(visible)
    if not visible then return y end
    local advanced=FS.db.setup.advancedModules==true
    if not advanced or d.profile~=FS.db.window then finishEditing(d); d.profile=FS.db.window end
    at(d,24,y)
    local ids,shown=order(not advanced)
    local top=H:TextHeight(d.title,advanced and 390 or 852,1)+8
    d.edit:SetShown(advanced)
    d.reset:SetShown(d.editing)
    if advanced then
        d.edit:SetText(tr(d.editing and "DONE" or "EDIT"))
        FS.Eclipse:StyleButton(d.edit,d.editing and "Check" or "Sliders")
        FS.Eclipse:Selected(d.edit,d.editing)
        top=math.max(top,H:FitButton(d.edit,2,36),H:FitButton(d.reset,2,36))
    end
    top=top+16
    d.hint:SetShown(d.editing or #ids==0)
    if d.editing or #ids==0 then
        d.hint:SetText(d.editing and tr("HINT") or advanced and "Choose Edit widgets to add a card." or
            "Choose Advanced, then Edit widgets to add a card from an enabled module.")
        at(d.hint,0,top); top=top+H:TextHeight(d.hint,852,3)+10
    end
    local cardHeight,controls,addHeight=88,34,36
    local available={}
    for _,spec in ipairs(widgets) do
        local id=spec.id
        local card=d.cards[id]
        if not card and (shown[id] or d.editing) then
            card=makeCard(d,spec); d.cards[id]=card
        end
        if card then
            local edit=d.editing and shown[id] or false
            card:SetShown(shown[id] or false)
            card.earlier:SetShown(edit); card.later:SetShown(edit); card.hide:SetShown(edit)
            card.add:SetShown(d.editing and not shown[id])
            if shown[id] then
                card:SetText(tr(id:upper())); update(card,d.editing)
                local titleHeight=H:TextHeight(card.fsLabel,207,2)
                at(card.value,54,titleHeight+19)
                local _,size=card.value:GetFont()
                card.value:SetHeight(((size or 14)+3)*2)
                if card.value.SetMaxLines then card.value:SetMaxLines(2) end
                cardHeight=math.max(cardHeight,titleHeight+card.value:GetHeight()+30)
                if edit then controls=math.max(controls,H:FitButton(card.earlier,1),H:FitButton(card.later,1),H:FitButton(card.hide,2)) end
            elseif d.editing then
                available[#available+1]=card.add
                addHeight=math.max(addHeight,H:FitButton(card.add,2))
            end
        end
    end
    local stride=cardHeight+12+(d.editing and controls+4 or 0)
    for i,id in ipairs(ids) do
        local card=d.cards[id]; card.index=i
        local x=(i-1)%3*288; local row=top+math.floor((i-1)/3)*stride
        at(card,x,row); card:SetHeight(cardHeight)
        if d.editing then
            card.earlier:SetEnabled(i>1); card.later:SetEnabled(i<#ids)
            for k,button in ipairs({card.earlier,card.later,card.hide}) do
                at(button,x+(k-1)*74,row+cardHeight+4); button:SetHeight(controls)
            end
        end
    end
    top=top+math.ceil(#ids/3)*stride
    for i,button in ipairs(available) do
        at(button,(i-1)%3*288,top+math.floor((i-1)/3)*(addHeight+8)); button:SetHeight(addHeight)
    end
    top=top+math.ceil(#available/3)*(addHeight+8)
    d:SetHeight(top)
    return y+top+6
end
