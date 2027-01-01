local _,FS=...
local T=FS.Tools
local G=T:Module('GearAdvisor','gearAdvisor',FS.L.M_GEARADVISOR_GEAR_ADVISOR,FS.L.M_GEARADVISOR_COMPARE_STAT_SCORES_AND_CHECK_YOUR,
    {preset='Auto',role='Class default',view='Upgrades',tooltips=true,ratingChanges=false,minimum=1,showAll=false,weights={},talentBuild=false}, {'BAG_UPDATE_DELAYED','PLAYER_EQUIPMENT_CHANGED','GET_ITEM_INFO_RECEIVED','ITEM_DATA_LOAD_RESULT','PLAYER_LEVEL_UP','ADDON_LOADED'})
G.options={{key='preset',label=FS.L.M_GEARADVISOR_STAT_SCALE,values={'Auto','Strength','Agility','Caster','Healer','Tank','Custom'}},
    {key='role',label=FS.L.M_GEARADVISOR_MY_BUILD,values={'Class default','Physical damage','Spell damage','Healer','Tank'}},
    {key='view',label=FS.L.M_GEARADVISOR_VIEW_2,values={'Upgrades','Class guide','Weights','Gear check'}},{key='tooltips',label=FS.L.M_GEARADVISOR_SHOW_SCORES_ON_ITEM_TOOLTIPS},
    {key='ratingChanges',label=FS:Tr('QOL_RATINGS'),help=FS:Tr('QOL_RATINGS_HELP')},
    {key='minimum',label=FS.L.M_GEARADVISOR_MINIMUM_IMPROVEMENT_PERCENT,values={0,1,3,5,10}},{key='showAll',label=FS.L.M_GEARADVISOR_ALSO_SHOW_COMPARABLE_NON_UPGRADES},
    {key='talentBuild',label=FS.L.M_GEARADVISOR_FOLLOW_SELECTED_TALENT_ADVISOR_PLAN,help=FS.L.M_GEARADVISOR_APPLIES_TO_AUTO_SCALES_CUSTOM_AND}}
G.stats={{'Strength','ITEM_MOD_STRENGTH_SHORT'},{'Agility','ITEM_MOD_AGILITY_SHORT'},{'Stamina','ITEM_MOD_STAMINA_SHORT'},
    {'Intellect','ITEM_MOD_INTELLECT_SHORT'},{'Spirit','ITEM_MOD_SPIRIT_SHORT'},{'Armor','RESISTANCE0_NAME'},
    {'AttackPower','ITEM_MOD_ATTACK_POWER_SHORT'},{'RangedAttackPower','ITEM_MOD_RANGED_ATTACK_POWER_SHORT'},
    {'SpellPower','ITEM_MOD_SPELL_POWER_SHORT'},{'Healing','ITEM_MOD_SPELL_HEALING_DONE_SHORT'},
    {'CritRating','ITEM_MOD_CRIT_RATING_SHORT'},{'HitRating','ITEM_MOD_HIT_RATING_SHORT'},
    {'HasteRating','ITEM_MOD_HASTE_RATING_SHORT'},{'DodgeRating','ITEM_MOD_DODGE_RATING_SHORT'},
    {'ParryRating','ITEM_MOD_PARRY_RATING_SHORT'},{'DefenseRating','ITEM_MOD_DEFENSE_SKILL_RATING_SHORT'},
    {'ManaRegen','ITEM_MOD_MANA_REGENERATION_SHORT'},{'Dps','ITEM_MOD_DAMAGE_PER_SECOND_SHORT'},
    {'ExpertiseRating','ITEM_MOD_EXPERTISE_RATING_SHORT'},{'SpellPenetration','ITEM_MOD_SPELL_PENETRATION_SHORT'}}
G.presets={Strength={Strength=2,Agility=.6,Stamina=.2,AttackPower=1,CritRating=.8,HitRating=1,HasteRating=.7,Dps=5},
    Agility={Agility=2,Strength=.3,Stamina=.2,AttackPower=1,RangedAttackPower=1,CritRating=.8,HitRating=1,HasteRating=.7,Dps=5},
    Caster={Intellect=1,Spirit=.2,Stamina=.15,SpellPower=2,CritRating=.7,HitRating=1,HasteRating=.8},
    Healer={Intellect=1,Spirit=.8,Stamina=.15,SpellPower=1,Healing=2,CritRating=.5,HasteRating=.6,ManaRegen=2},
    Tank={Stamina=2,Armor=.05,Strength=.5,Agility=.5,DefenseRating=2,DodgeRating=1.5,ParryRating=1.5}}
G.classGuides={
    WARRIOR={'Strength',FS.L.M_GEARADVISOR_STRENGTH_HELPS_PHYSICAL_ATTACKS_KEEP_SOME},
    PALADIN={'Strength',FS.L.M_GEARADVISOR_STRENGTH_IS_A_STARTING_POINT_FOR},
    HUNTER={'Agility',FS.L.M_GEARADVISOR_AGILITY_AND_RANGED_ATTACK_POWER_ARE},
    ROGUE={'Agility',FS.L.M_GEARADVISOR_AGILITY_AND_ATTACK_POWER_ARE_A},
    PRIEST={'Caster',FS.L.M_GEARADVISOR_INTELLECT_AND_SPELL_POWER_ARE_A_2},
    DEATHKNIGHT={'Strength',FS.L.M_GEARADVISOR_STRENGTH_AND_ATTACK_POWER_SUPPORT_PHYSICAL},
    SHAMAN={'Caster',FS.L.M_GEARADVISOR_START_WITH_SPELL_POWER_AND_INTELLECT},
    MAGE={'Caster',FS.L.M_GEARADVISOR_SPELL_POWER_AND_INTELLECT_SUPPORT_SPELL},
    WARLOCK={'Caster',FS.L.M_GEARADVISOR_SPELL_POWER_AND_INTELLECT_SUPPORT_CASTING},
    DRUID={'Caster',FS.L.M_GEARADVISOR_START_WITH_INTELLECT_AND_SPELL_POWER},
    MONK={'Agility',FS.L.M_GEARADVISOR_AGILITY_IS_A_STARTING_POINT_FOR_2},
    DEMONHUNTER={'Agility',FS.L.M_GEARADVISOR_AGILITY_IS_A_STARTING_POINT_FOR},
    EVOKER={'Caster',FS.L.M_GEARADVISOR_INTELLECT_AND_SPELL_POWER_ARE_A}}
function G:ClassGuide()
    local localized,class=T:Call(UnitClass,'player')
    return self.classGuides[class],localized or class or FS.L.M_GEARADVISOR_YOUR_CLASS,class
end
G.slots={INVTYPE_HEAD={1},INVTYPE_NECK={2},INVTYPE_SHOULDER={3},INVTYPE_CHEST={5},INVTYPE_ROBE={5},INVTYPE_WAIST={6},
    INVTYPE_LEGS={7},INVTYPE_FEET={8},INVTYPE_WRIST={9},INVTYPE_HAND={10},INVTYPE_FINGER={11,12},INVTYPE_TRINKET={13,14},
    INVTYPE_CLOAK={15},INVTYPE_WEAPON={16},INVTYPE_WEAPONMAINHAND={16},INVTYPE_2HWEAPON={16,17},INVTYPE_WEAPONOFFHAND={17},
    INVTYPE_SHIELD={17},INVTYPE_HOLDABLE={17},INVTYPE_RANGED={18},INVTYPE_RANGEDRIGHT={18},INVTYPE_THROWN={18},INVTYPE_RELIC={18}}
function G:Normalize()
    local d=self:Data(); if type(d.weights)~='table' then d.weights={} end
    for key,value in pairs(d.weights) do
        local known=false; for _,s in ipairs(self.stats) do if s[1]==key then known=true; break end end
        if not known or not T:Number(value) or math.abs(value)>1000 then d.weights[key]=nil end
    end
end
function G:Weights()
    local name=self:Data().preset
    if name=='Custom' then return self:Data().weights,'Custom' end
    if name=='Auto' then
        local advisor=FS.modules.TalentAdvisor
        if self:Data().talentBuild and advisor and FS:IsModuleEnabled('TalentAdvisor') then
            local weights,label,fromPriority=advisor:GearWeights()
            if weights then return weights,label..(fromPriority and FS.L.M_GEARADVISOR_ICY_VEINS_BUILD_WEIGHTS or FS.L.M_GEARADVISOR_PLANNED_BUILD_STARTER_ESTIMATE) end
        end
        local guide,label,class=self:ClassGuide()
        name=guide and guide[1] or 'Strength'
        local role=self:Data().role
        if role=='Healer' or role=='Tank' then name=role
        elseif role=='Spell damage' then name='Caster'
        elseif role=='Physical damage' then name=(class=='WARRIOR' or class=='PALADIN' or class=='DEATHKNIGHT') and 'Strength' or 'Agility' end
        return self.presets[name],label..' - '..(role=='Class default' and name or role)..FS.L.M_GEARADVISOR_BASIC_GUIDE
    end
    return self.presets[name] or self.presets.Strength,name..FS.L.M_GEARADVISOR_STARTER_ESTIMATE
end
function G:Score(link,weights)
    if type(link)~='string' or not C_Item then return end
    local stats=T:Call(C_Item.GetItemStats or GetItemStats,link)
    if type(stats)~='table' then return end
    weights=weights or self:Weights()
    local total=0
    for _,s in ipairs(self.stats) do
        local value=stats[s[2]]; local weight=weights[s[1]] or 0
        if not FS.HUD:Safe(value) then return end
        if value~=nil then
            if not T:Number(value) then return end
            total=total+value*weight
        end
    end
    return total,stats
end
function G:Item(link)
    if (type(link)~='string' and not T:Number(link)) or not C_Item then return end
    local name,full,quality,level,required,kind,subtype,stack,location,icon,price,classID,subclassID,bind,expansion,setID=T:Call(C_Item.GetItemInfo,link)
    if T:Text(name)=='' then return nil,true end
    if not FS.HUD:Safe(location) or not self.slots[location] then return end
    local itemLink=T:Text(full)
    if itemLink=='' then itemLink=type(link)=='number' and 'item:'..link or link end
    return {name=name,link=itemLink,location=location,required=required,setID=setID,subclassID=subclassID,classID=classID}
end
local plannerSlots={[1]='Head',[2]='Neck',[3]='Shoulders',[5]='Chest',[6]='Waist',[7]='Legs',
    [8]='Feet',[9]='Wrists',[10]='Hands',[11]='Ring',[13]='Trinket',[15]='Back',[16]=FS.L.M_GEARADVISOR_MAIN_HAND,
    [17]=FS.L.M_GEARADVISOR_OFF_HAND,[18]='Ranged'}
function G:LoadGearCatalog()
    if not FS.GearCatalog and not self.catalogAttempted and not InCombatLockdown() then
        self.catalogAttempted=true
        T:Call(C_AddOns and C_AddOns.LoadAddOn or LoadAddOn,'ForeverSuite_GearData')
    end
    return FS.GearCatalog
end
local function planning(w)
    local view=w:Data().view
    return view=='Gear Planner' or view=='Smart Farming' or view=='Best in slot' or view=='Raid & Dungeon Assistant'
end
function G:QueuePlannerRefresh(w)
    if self.plannerRefresh then return end
    self.plannerRefresh=true
    C_Timer.After(FS.Performance.reduced and 1 or .2,function()
        self.plannerRefresh=nil
        if FS:IsModuleEnabled(self.name) and w.window:IsShown() and planning(w)
            and (not InCombatLockdown() or w:Data().view=='Gear Planner') then w:Refresh() end
    end)
end
-- Workbench can stay open while the advisor stops receiving item replies.
local settingsChanged=G.SettingsChanged
function G:SettingsChanged()
    local active=self.lifecycleActive
    if not FS:IsModuleEnabled(self.name) then self.plannerItemCache=nil end
    settingsChanged(self)
    if active==nil or active==self.lifecycleActive then return end
    local w=FS.modules.Workbench
    if w and w.window and w.window:IsShown() and FS:IsModuleEnabled(w.name) and planning(w) then w:Refresh() end
end
-- The window and background instance checks own separate item caches. Keep
-- their cursors private and let closing the window release the entire index.
local plannerStates=setmetatable({},{__mode='k'})
local function sameInputs(a,b)
    if not a or #a~=#b then return false end
    for i=1,#a do if a[i]~=b[i] then return false end end
    return true
end
local function plannerWeights(advisor,previous)
    local current=advisor:Weights()
    -- Custom weights may change in place. Compare values before reusing scores.
    if previous then
        local same=true
        for _,stat in ipairs(advisor.stats) do
            if previous[stat[1]]~=current[stat[1]] then same=false; break end
        end
        if same then return previous end
    end
    local copy={}
    for _,stat in ipairs(advisor.stats) do copy[stat[1]]=current[stat[1]] end
    return copy
end

function G:PlannerRows(targetLevel,query,instanceFilter,scan)
    local cache=scan or self.plannerItemCache or {}
    if not scan then self.plannerItemCache=cache end
    local state=plannerStates[cache]
    local candidates,details,inputs={},{},{}
    local equipped={}
    for slot=1,18 do
        local id=T:Call(GetInventoryItemID,'player',slot)
        if T:Number(id) then equipped[id]=true end
    end
    local eligible
    local function matchesSource(source)
        return source[4]<=targetLevel and (not eligible or eligible[source])
    end
    local function add(id,instance,boss,kind)
        if instanceFilter and T:Text(instance):lower()~=instanceFilter then return end
        if not T:Number(id) or id<1 or id>100000000 or id%1~=0 or T:Text(instance)=='' then return end
        boss=T:Text(boss)
        if not kind then
            inputs[#inputs+1],inputs[#inputs+2],inputs[#inputs+3]=id,instance,boss
        end
        local candidate=details[id]
        if not candidate then
            candidate={sources={},seen={}}
            details[id]=candidate
            if not candidates[id] then candidates[id]=true end
        end
        local key=(instance..(boss~='' and (' / '..boss) or '')):lower()
        if not candidate.seen[key] then
            candidate.seen[key]=true
            local label=(kind=='Boss' and FS.L.M_GEARADVISOR_BOSS or '')..instance..(boss~='' and (' / '..boss) or '')
            candidate.sources[#candidate.sources+1]={instance=instance,boss=boss,label=label}
        end
    end
    local extras=FS.Extensions:Data()
    for _,drop in pairs(extras.encounterLoot) do
        if type(drop)=='table' and type(drop.items)=='table' then
            for id in pairs(drop.items) do add(id,drop.instance,drop.boss) end
        end
    end
    for _,goal in pairs(extras.wishlist) do
        if not instanceFilter or not goal.acquired then add(goal.item,goal.instance,goal.boss) end
    end
    inputs[#inputs+1]=false
    for id in pairs(equipped) do
        inputs[#inputs+1]=id
        if not instanceFilter then candidates[id]=true end
    end
    local catalog=self:LoadGearCatalog()
    local _,_,classID=T:Call(UnitClass,'player')
    local classBit=T:Number(classID) and classID>=1 and classID<=32 and 2^(classID-1)
    local weights=plannerWeights(self,state and state.weights)
    if state and state.catalog==catalog and state.level==targetLevel and state.classBit==classBit
        and state.instance==instanceFilter and state.profile==FS.db and sameInputs(state.inputs,inputs)
        and (not catalog or (state.items==catalog.items and state.sources==catalog.sources and state.build==catalog.build)) then
        candidates,eligible=state.candidates,state.eligible
    else
        state={catalog=catalog,level=targetLevel,classBit=classBit,instance=instanceFilter,
            profile=FS.db,inputs=inputs,candidates=candidates}
        plannerStates[cache]=state
        if catalog then
            state.items,state.sources,state.build=catalog.items,catalog.sources,catalog.build
        end
    end
    if catalog and not state.indexed then
        if instanceFilter then
            -- Many drops share a boss. Match each source just once per scan.
            eligible={}
            for _,source in ipairs(catalog.sources) do
                if source[1]=='Boss' and source[2]:lower()==instanceFilter then eligible[source]=true end
            end
        end
        local sources,floor=catalog.sources,math.floor
        for id,item in pairs(catalog.items) do
            if item[1]<=targetLevel and (not classBit or floor(item[2]/classBit)%2==1) then
                local refs=item[3]
                for i=1,#refs do
                    if matchesSource(sources[refs[i]]) then
                        candidates[id]=item
                        break
                    end
                end
            else
                -- Wishlists and recorded drops must obey class and level
                -- restrictions in both the general and the instance planner.
                candidates[id]=nil
            end
        end
        state.indexed,state.eligible=true,eligible
    end
    -- Keep catalog references intact during incremental loading. Expand source
    -- labels only for a source search or for the six visible rows per slot.
    local function sourcesFor(id)
        local entry=candidates[id]
        local detail=details[id]
        if entry~=true and not (detail and detail.expanded) then
            for _,index in ipairs(entry[3]) do
                local source=catalog.sources[index]
                if matchesSource(source) then
                    local kind,name,boss=source[1],source[2],source[3]
                    add(id,kind=='Boss' and name or (kind..': '..name),boss,kind)
                end
            end
            detail=details[id]
            detail.expanded=true
        end
        return detail and detail.sources or {}
    end
    query=(query or ''):lower()
    local rerank=state.query~=query or state.weights~=weights
    if rerank then
        state.query,state.weights=query,weights
        state.slots,state.pending,state.replies={},{},{}
        state.queue,state.cursor,state.total,state.waiting={},1,0,0
        if not scan then self.plannerPass=(self.plannerPass or 0)+1 end
    end
    local slots,pending=state.slots,state.pending
    local function rankItem(id,record)
        if record.failedPass and not scan then record.failedPass=self.plannerPass end
        local item,loading=record.item,record.loading
        if loading then
            pending[id]=true
            state.waiting=state.waiting+1
        elseif item and T:Number(item.required) and item.required>=0 and item.required<=targetLevel then
            if record.weights~=weights then
                record.score=self:Score(item.link,weights)
                record.weights=weights
            end
            local score=record.score
            local slot=self.slots[item.location][1]
            if T:Number(score) and (score>0 or equipped[id]) and plannerSlots[slot] then
                local slotName=plannerSlots[slot]
                local matches=query=='' or (slotName..' | '..item.name):lower():find(query,1,true)
                if not matches then
                    for _,source in ipairs(sourcesFor(id)) do
                        if source.label:lower():find(query,1,true) then matches=true; break end
                    end
                end
                if matches then
                    local best=slots[slot]
                    if not best then best={}; slots[slot]=best end
                    local rank=#best+1
                    while rank>1 do
                        local prev=best[rank-1]
                        if prev.score>score or (prev.score==score and prev.id<id) then break end
                        rank=rank-1
                    end
                    if rank<=6 then
                        local row=best[6] or {slot=slot,slotName=slotName}
                        for i=math.min(6,#best+1),rank+1,-1 do best[i]=best[i-1] end
                        row.id,row.score,row.item=id,score,item
                        best[rank]=row
                    end
                end
            end
        end
    end
    local queue=state.queue
    if rerank then
        -- Search and scale changes reuse the filtered IDs and already loaded items.
        local priority=0
        for id in pairs(candidates) do
            state.total=state.total+1
            if cache[id] then
                rankItem(id,cache[id])
            else
                queue[#queue+1]=id
                -- Keep equipped items and local goals ahead of catalog-only drops.
                if equipped[id] or details[id] then
                    priority=priority+1
                    queue[priority],queue[#queue]=id,queue[priority]
                end
            end
        end
    elseif scan then
        -- Background entry jobs explicitly clear pending records before retrying.
        for id in pairs(pending) do if not cache[id] then state.replies[id]=true end end
    end
    local remaining=FS.Performance.reduced and 12 or scan and 32 or 72
    local function process(id)
        if not cache[id] then
            local item,loading=self:Item(id)
            cache[id]={item=item,loading=loading}
            remaining=remaining-1
        end
        rankItem(id,cache[id])
    end
    -- Only previously unranked requests can be retried. A late success never
    -- inserts a duplicate, and shares the item-read budget with the main queue.
    for id in pairs(state.replies) do
        if remaining<=0 then break end
        state.replies[id]=nil
        if pending[id] then pending[id]=nil; state.waiting=state.waiting-1 end
        process(id)
    end
    while remaining>0 and state.cursor<=#queue do
        process(queue[state.cursor])
        state.cursor=state.cursor+1
    end
    local more=state.cursor<=#queue or next(state.replies)~=nil
    local rows={}
    for slot=1,18 do
        local items=slots[slot]
        if items then
            for rank,best in ipairs(items) do
                -- Instance views annotate rows; never expose the persistent top six.
                local row={slot=slot,slotName=best.slotName,id=best.id,item=best.item,score=best.score}
                row.sources=sourcesFor(row.id)
                row.name,row.link,row.required=row.item.name,row.item.link,row.item.required
                row.equipped=equipped[row.id]
                row.text=row.slotName..' | '..(rank==1 and FS.L.M_GEARADVISOR_TOP_PICK or (FS.L.M_GEARADVISOR_ALT..(rank-1)))..' | '..row.name
                    ..(row.equipped and FS.L.M_GEARADVISOR_EQUIPPED or '')
                table.sort(row.sources,function(a,b) return a.label<b.label end)
                local terms={row.text}
                for _,source in ipairs(row.sources) do terms[#terms+1]=source.label end
                row.searchText=table.concat(terms,' ')
                local source=row.sources[1]
                row.detailLine=(FS.L.M_GEARADVISOR_REQUIRES_LEVEL_D_1F_POINTS_S):format(row.required,row.score,source and source.label or FS.L.M_GEARADVISOR_SOURCE_UNKNOWN)
                rows[#rows+1]=row
            end
        end
    end
    local progress={scanned=state.total-(#queue-state.cursor+1),total=state.total,waiting=state.waiting}
    if state.cursor>#queue and #queue>0 then state.queue,state.cursor={},1 end
    return rows,pending,catalog and catalog.build,more,progress
end
function G:Compare(link,withRatings)
    if type(GetInventoryItemLink)~='function' then return end
    local item=self:Item(link); if not item then return end
    local score,stats=self:Score(link); if not T:Number(score) then return end
    local playerLevel=T:Call(UnitLevel,'player')
    if T:Number(item.required) and T:Number(playerLevel) and item.required>playerLevel then return end
    local base,bestSlot,first,second
    local main=T:Call(GetInventoryItemLink,'player',16); local mainItem=main and self:Item(main)
    if item.location~='INVTYPE_2HWEAPON' and (self.slots[item.location][1]==16 or self.slots[item.location][1]==17)
        and mainItem and mainItem.location=='INVTYPE_2HWEAPON' then return end
    local unique=T:Call(C_Item.GetItemUniquenessByID,link)
    for _,slot in ipairs(self.slots[item.location]) do
        local equipped=T:Call(GetInventoryItemLink,'player',slot)
        if equipped==link then base=score; bestSlot=slot; first=stats; break end
        if unique and equipped and equipped:match('item:(%d+)')==link:match('item:(%d+)') then return end
        local current,values=0,nil; if equipped then current,values=self:Score(equipped) end
        if not T:Number(current) then return end
        if item.location=='INVTYPE_2HWEAPON' then
            base=(base or 0)+current; bestSlot=16
            if slot==16 then first=values else second=values end
        elseif base==nil or current<base then base=current; bestSlot=slot; first=values end
    end
    if withRatings then item.stats,item.first,item.second=stats,first,second end
    local delta=score-base; local percent=base>0 and delta/base*100 or nil
    item.score=score; item.base=base; item.delta=delta; item.percent=percent; item.slot=bestSlot
    item.upgrade=delta>0 and (percent==nil or percent>=self:Data().minimum)
    return item
end
function G:Indicator(row)
    if not row or not T:Number(row.delta) then return '' end
    local tolerance=.000001*math.max(1,math.abs(row.score or 0),math.abs(row.base or 0))
    if math.abs(row.delta)<=tolerance then return '|cff999999-|r','Equal',.6,.6,.6 end
    if row.delta>0 then return '|TInterface\\AddOns\\ForeverSuite\\Assets\\Indicators\\Gear-Up.png:16:16|t','Upgrade',.2,1,.35 end
    return '|TInterface\\AddOns\\ForeverSuite\\Assets\\Indicators\\Gear-Down.png:16:16|t','Downgrade',1,.25,.25
end
function G:Build()
    if self:Data().view=='Gear check' then self:BuildGearCheck(); return end
    self.rows={}; local weights,scale=self:Weights()
    if self:Data().view=='Class guide' then
        local guide,label=self:ClassGuide()
        local advisor=FS.modules.TalentAdvisor
        local plan=self:Data().preset=='Auto' and self:Data().talentBuild and advisor and FS:IsModuleEnabled('TalentAdvisor') and advisor:Selected() or nil
        if plan then
            self.rows={{text=FS.L.M_GEARADVISOR_SELECTED_BUILD..plan.name..(plan.author and plan.author~='' and (' by '..plan.author) or '')}}
            if type(plan.priority)=='table' and #plan.priority>0 then
                self.rows[#self.rows+1]={text=FS.L.M_GEARADVISOR_ICY_VEINS_STAT_PRIORITY..table.concat(plan.priority,' > ')}
            end
            for _,note in ipairs(advisor:GearNotes()) do self.rows[#self.rows+1]={text=note} end
            if plan.source and plan.source~='' then self.rows[#self.rows+1]={text=FS.L.M_GEARADVISOR_GUIDE_SOURCE..plan.source} end
            self.rows[#self.rows+1]={text=FS.L.M_GEARADVISOR_ITEM_TOOLTIPS_AND_GEAR_PLANNER_USE}
            self.rows[#self.rows+1]={text=FS.L.M_GEARADVISOR_USE_GEAR_CHECK_FOR_EQUIPPED_GEMS}
        else
            self.rows={{text=label..': '..(guide and guide[2] or FS.L.M_GEARADVISOR_SELECT_A_ROLE_IN_SETTINGS_TO)},
                {text=FS.L.M_GEARADVISOR_AUTOMATIC_CLASS_ADVICE_IS_ON_BY},
                {text=FS.L.M_GEARADVISOR_A_PERCENTAGE_COMPARES_ONLY_THE_STATS},
                {text=FS.L.M_GEARADVISOR_CHECK_REQUIRED_LEVEL_CLASS_AND_ARMOR},
                {text=FS.L.M_GEARADVISOR_GEAR_CHECK_REVIEWS_GEMS_ENCHANTS_AND},
                {text=FS.L.M_GEARADVISOR_YOU_CAN_USE_THIS_BASIC_GUIDE}}
        end
        self.status=scale; return
    end
    if self:Data().view=='Weights' then
        for _,s in ipairs(self.stats) do self.rows[#self.rows+1]={id=s[1],stat=s[1],text=s[1]..' = '..(weights[s[1]] or 0)} end
        self.status=scale..FS.L.M_GEARADVISOR_SELECT_A_STAT_ENTER_A_WEIGHT; return
    end
    local V=FS.modules.Vendor; local unknown=0; local seen={}
    for bag=0,V:BagLimit() do
        local count=T:Call(C_Container and C_Container.GetContainerNumSlots,bag)
        if T:Number(count) then for slot=1,count do
            local info=T:Call(C_Container.GetContainerItemInfo,bag,slot)
            if type(info)=='table' and FS.HUD:Safe(info.hyperlink) and type(info.hyperlink)=='string' and not seen[info.hyperlink] then
                seen[info.hyperlink]=true
                if T:Call(C_Item and C_Item.IsEquippableItem,info.hyperlink) then
                    local row=self:Compare(info.hyperlink)
                    if row and (row.upgrade or self:Data().showAll) then
                        row.id=info.hyperlink; row.bag=bag; row.bagSlot=slot
                        local indicator=self:Indicator(row)
                        row.text=indicator..' '..row.name..' | '..string.format('%.1f',row.score)..FS.L.M_GEARADVISOR_POINTS..
                            (row.percent and string.format('%+.1f%%',row.percent) or (row.delta>0 and FS.L.M_GEARADVISOR_EMPTY_SLOT or FS.L.M_GEARADVISOR_NO_IMPROVEMENT))
                        local warning=self:SetWarning(row)
                        if warning then row.detailLine=warning; row.text=row.text..' | '..warning end
                        self.rows[#self.rows+1]=row
                    elseif not row then unknown=unknown+1 end
                end
            end
        end end
    end
    table.sort(self.rows,function(a,b) if a.delta~=b.delta then return a.delta>b.delta end; return a.name<b.name end)
    self.status=scale..'. '..unknown..FS.L.M_GEARADVISOR_ITEMS_NEED_DATA_OR_MANUAL_COMPARISON
end
function G:SetWeight(stat,text)
    local known=false; for _,s in ipairs(self.stats) do if s[1]==stat then known=true; break end end
    local value=tonumber(text)
    if not known or not T:Number(value) or math.abs(value)>1000 then self.status=FS.L.M_GEARADVISOR_SELECT_A_STAT_AND_ENTER_A; return false end
    if InCombatLockdown() then return false end
    local weights=self:Weights(); local copy={}; for key,v in pairs(weights) do copy[key]=v end
    copy[stat]=value; self:Data().weights=copy; self:Data().preset='Custom'; self:SettingsChanged(); return true
end
function G:ParseWeights(text)
    if type(text)~='string' or #text>12000 then return false,FS.L.M_GEARADVISOR_SCALE_TEXT_IS_TOO_LONG end
    local weights={}; local known={}; for _,s in ipairs(self.stats) do known[s[1]]=true end
    local count=0
    for part in (text:gsub('\r','')..','):gmatch('(.-)[,\n]') do
        if part:match('%S') then
        local key,value=part:match('^%s*([%a]+)%s*=%s*([+-]?[%d%.]+)%s*$')
        if not key then return false,FS.L.M_GEARADVISOR_USE_ONLY_STAT_NUMBER_ENTRIES_SEPARATED end
        if not known[key] then return false,FS.L.M_GEARADVISOR_UNSUPPORTED_STAT..key end
        value=tonumber(value)
        if not T:Number(value) or math.abs(value)>1000 then return false,FS.L.M_GEARADVISOR_INVALID_WEIGHT end
        if weights[key]~=nil then return false,FS.L.M_GEARADVISOR_DUPLICATE_STAT..key end
        weights[key]=value; count=count+1
        end
    end
    if count==0 then return false,FS.L.M_GEARADVISOR_USE_STAT_NUMBER_ENTRIES_FOR_EXAMPLE end
    return weights
end
function G:ImportWeights(text)
    if InCombatLockdown() then return false,FS.L.M_GEARADVISOR_LEAVE_COMBAT_FIRST end
    local weights,message=self:ParseWeights(text); if not weights then return false,message end
    self:Data().weights=weights; self:Data().preset='Custom'; self:SettingsChanged(); return true
end
function G:EditScale()
    local weights=self:Weights(); local values={}
    for _,s in ipairs(self.stats) do values[#values+1]=s[1]..'='..(weights[s[1]] or 0) end
    if not FS.Extensions.TextDialog then return end
    local embedded=self.window and self.window.fsEmbeddedInConfig==true
    FS.Extensions:TextDialog(FS.L.M_GEARADVISOR_GEAR_ADVISOR_STAT_WEIGHTS,table.concat(values,'\n'),false,function(text)
        local weights,message=self:ParseWeights(text)
        return weights and text or nil,message or FS.L.M_GEARADVISOR_WEIGHTS_ARE_VALID_APPLY_TO_SAVE
    end,function(text) return self:ImportWeights(text) end,function() self:ShowWindow(embedded) end)
end
G.actions={{label=FS.L.M_GEARADVISOR_VIEW_2,run=function(self) local nextView={Upgrades='Class guide',['Class guide']='Weights',Weights='Upgrades',['Gear check']='Upgrades'}; self:ChooseAdvisorView(nextView[self:Data().view]) end},
    {label=FS.L.M_GEARADVISOR_SAVE_WEIGHT,run=function(self,text) self:SetWeight(self.selected and self.selected.stat,text) end},
    {label=FS.L.M_GEARADVISOR_EDIT_SCALE,run=function(self) self:EditScale() end},
    {label=FS.L.M_GEARADVISOR_GEAR_PLANNER,run=function() FS.modules.Workbench:Choose('Gear Planner') end}}
-- Reuse the comparison's actual replacement slots. No extra item lookups
-- or client rating conversions during inventory / planner scans.
local ratings={'CRIT','HIT','HASTE'}
function G:RatingLines(tooltip,row)
    if not row.stats then return end
    local guide,_,class=self:ClassGuide()
    local data=self:Data()
    local preset=data.preset
    if preset=='Auto' then
        if data.role=='Spell damage' or data.role=='Healer' then preset='Caster'
        elseif data.role=='Class default' then preset=guide and guide[1] end
    end
    local mode=(preset=='Caster' or preset=='Healer') and 'SPELL' or class=='HUNTER' and 'RANGED' or 'MELEE'
    for _,name in ipairs(ratings) do
        local field='ITEM_MOD_'..name..'_RATING_SHORT'
        local delta=(row.stats[field] or 0)-(row.first and row.first[field] or 0)-(row.second and row.second[field] or 0)
        if delta~=0 then
            local line=FS:Tr('QOL_'..name)..string.format('  %+.0f',delta)
            local index=_G['CR_'..name..'_'..mode]
            local current=T:Number(index) and T:Call(GetCombatRating,index)
            if T:Number(current) and current>=0 and current+delta>=0 then
                local before=T:Call(GetCombatRatingBonusForCombatRatingValue,index,current)
                local after=T:Call(GetCombatRatingBonusForCombatRatingValue,index,current+delta)
                if T:Number(before) and T:Number(after) and (after-before)*delta>0 then
                    line=line..string.format('  (%+.2f%%)',after-before)
                end
            end
            tooltip:AddLine(line,delta>0 and .5 or 1,delta>0 and .9 or .52,.52)
        end
    end
end
function G:Tooltip(tooltip)
    if not FS:IsModuleEnabled(self.name) or not self:Data().tooltips or not tooltip or not tooltip.GetItem then return end
    local _,link=T:Call(tooltip.GetItem,tooltip)
    if type(link)~='string' or tooltip.fsAdvisorLink==link then return end
    local ratings=self:Data().ratingChanges and not FS.Compatibility.featureOff.ratings
    local row=self:Compare(link,ratings); if not row then return end
    if tooltip.IsForbidden and tooltip:IsForbidden() then return end
    if not tooltip.fsAdvisorClearHook and tooltip.HasScript and tooltip:HasScript('OnTooltipCleared') then
        tooltip.fsAdvisorClearHook=true
        tooltip:HookScript('OnTooltipCleared',function(t) t.fsAdvisorLink=nil end)
    end
    tooltip.fsAdvisorLink=link
    local _,scale=self:Weights()
    tooltip:AddLine(FS.L.M_GEARADVISOR_FOREVERSUITE..scale..': '..string.format(FS.L.M_GEARADVISOR_1F_POINTS,row.score),.71,.87,.49)
    local indicator,label,r,g,b=self:Indicator(row)
    tooltip:AddLine(indicator..' '..label..(row.percent and string.format(FS.L.M_GEARADVISOR_1F_STAT_SCORE,row.percent) or ''),r,g,b)
    if ratings then self:RatingLines(tooltip,row) end
    local warning=self:SetWarning(row)
    if warning then tooltip:AddLine(warning,1,.75,.2,true) end
    tooltip:AddLine(FS.L.M_GEARADVISOR_ESTIMATE_ONLY_CHECK_REQUIREMENTS_PROCS_AND,.7,.7,.7,true)
end
function G:InstallTooltip()
    if self.tooltipInstalled or not self:Data().tooltips then return end
    if TooltipDataProcessor and type(TooltipDataProcessor.AddTooltipPostCall)=='function' and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,function(t) self:Tooltip(t) end)
    elseif GameTooltip and GameTooltip.HasScript and GameTooltip:HasScript('OnTooltipSetItem') then
        GameTooltip:HookScript('OnTooltipSetItem',function(t) self:Tooltip(t) end)
    else return end
    self.tooltipInstalled=true
    for _,tip in ipairs({GameTooltip,ItemRefTooltip,ShoppingTooltip1,ShoppingTooltip2}) do
        if tip and tip.HasScript and tip:HasScript('OnTooltipCleared') and not tip.fsAdvisorClearHook then
            tip.fsAdvisorClearHook=true
            tip:HookScript('OnTooltipCleared',function(t) t.fsAdvisorLink=nil end)
        end
    end
end
function G:Apply() self:InstallTooltip() end
-- Gear Planner and related Workbench pages also receive asynchronous
-- item data through this module, even with the Advisor window closed.
function G:WantsEvent(event,shown)
    if event=='ADDON_LOADED' then return self:Data().tooltips end
    if event=='BAG_UPDATE_DELAYED' then return shown end
    local w=FS.modules.Workbench
    local workbenchShown=w and w.window and w.window:IsShown()
    if event=='ITEM_DATA_LOAD_RESULT' then return workbenchShown end
    return shown or workbenchShown
end
function G:Event(event,id,success)
    if self:Data().view=='Gear check' and self.window and self.window:IsShown() then
        if event=='PLAYER_REGEN_ENABLED' then self:Refresh()
        elseif event=='GET_ITEM_INFO_RECEIVED' and T:Number(id) and success~=false and self.checkPending and self.checkPending[id] then
            self:QueueGearCheck()
        end
    end
    if event=='ADDON_LOADED' then self:InstallTooltip(); return end
    local w=FS.modules.Workbench
    if event=='GET_ITEM_INFO_RECEIVED' and w and w.progressWaiting and T:Number(id) and w.progressWaiting[id]
        and FS.HUD:Safe(success) and success==true then
        w.progressWaiting[id]=nil
        FS.DungeonProgress:Changed()
    end
    if not w or not w.window or not w.window:IsShown() or not planning(w) then return end
    if event=='PLAYER_REGEN_ENABLED' or event=='PLAYER_LEVEL_UP' or event=='PLAYER_EQUIPMENT_CHANGED' then
        self:QueuePlannerRefresh(w)
    elseif (event=='GET_ITEM_INFO_RECEIVED' or event=='ITEM_DATA_LOAD_RESULT') and T:Number(id) and FS.HUD:Safe(success) then
        local cache=self.plannerItemCache
        local record=cache and cache[id]
        local visible=w.plannerPending and w.plannerPending[id]
        -- An earlier level or instance may have requested the item. Invalidate it
        -- even when it is no longer visible, but leave the next lookup to the planner.
        if success==true then
            -- Smart Farming, BiS and instance wishlists can request a name
            -- without ranking the item. Share the timer, never enqueue a rank.
            if not record then
                if visible then self:QueuePlannerRefresh(w) end
                return
            end
            if not (record.loading or record.failedPass) then return end
            visible=visible or record.failedPass==self.plannerPass
            cache[id]=nil
        elseif success==false and record and record.loading then
            cache[id]={failedPass=visible and self.plannerPass or 0}
        else return end
        if visible then
            local state=plannerStates[cache]
            if state and state.candidates[id] then state.replies[id]=true end
            self:QueuePlannerRefresh(w)
        end
    end
end
function G:OnSelect(row)
    if self:Data().view=='Class guide' and row and FS.Extensions.TextDialog then
        local embedded=self.window and self.window.fsEmbeddedInConfig==true
        FS.Extensions:TextDialog(FS.L.M_GEARADVISOR_GEAR_ADVISOR_CLASS_GUIDE,row.text,true,nil,nil,function() self:ShowWindow(embedded) end)
    end
end
