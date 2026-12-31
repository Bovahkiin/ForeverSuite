local _,FS=...
local T=FS.Tools
local A=T:Module('TalentAdvisor','talentAdvisor',FS.L.M_TALENTADVISOR_TALENT_ADVISOR,FS.L.M_TALENTADVISOR_PLAN_TALENTS_COMPARE_YOUR_CURRENT_BUILD,
    {goal='All',library='All',selected='',activeBundle='',includeLayout=false,nativeHighlights=true},
    {'PLAYER_LEVEL_UP','PLAYER_TALENT_UPDATE','TRAIT_CONFIG_UPDATED','TRAIT_NODE_CHANGED','ACTIVE_TALENT_GROUP_CHANGED','PLAYER_EQUIPMENT_CHANGED','ADDON_LOADED','PLAYER_ENTERING_WORLD','PLAYER_REGEN_DISABLED'})
FS.TalentCatalogLoaders={}
A.options={{key='goal',label=FS.L.M_TALENTADVISOR_ACTIVITY,values={'All','Leveling','Dungeons','Raids','PvP'}},
    {key='library',label=FS.L.M_TALENTADVISOR_BUILD_LIBRARY,values={'All','Guides','My builds','Community'}},
    {key='includeLayout',label=FS.L.M_TALENTADVISOR_INCLUDE_LAYOUT_WHEN_SAVING_BUILD_PROFILES,help=FS.L.M_TALENTADVISOR_OPTIONAL_SAVE_FRAME_POSITIONS_WITH_A},
    {key='nativeHighlights',label=FS.L.M_TALENTADVISOR_SHOW_BUILD_HIGHLIGHTS_IN_GAME_TALENTS,help=FS.L.M_TALENTADVISOR_MARKS_THE_SELECTED_BUILD_IN_THE}}
A.current={}; A.dirty=true
local function copy(v) if type(v)~='table' then return v end; local out={}; for k,x in pairs(v) do out[k]=copy(x) end; return out end
A.Copy=copy
function A:Allowed()
    return FS.modules.Profiles:Allowed() and FS:IsModuleEnabled(self.name)
end
function A:Catalog()
    local _,class=T:Call(UnitClass,'player')
    if self.catalog and self.catalog.class==class then return self.catalog end
    local load=FS.TalentCatalogLoaders[class]
    self.catalog=load and load() or nil
    self.dirty=true; self.gearWeights=nil
    return self.catalog
end
function A:Normalize()
    local d=self:Data()
    if type(d.selected)~='string' then d.selected='' end
    if type(d.activeBundle)~='string' then d.activeBundle='' end
end
function A:Library()
    local hub=FS.Hub:Data()
    local lib=hub.talents
    if type(lib)~='table' or type(lib.builds)~='table' or type(lib.profiles)~='table' then
        if not FS.Hub:Writable() then self.emptyLibrary=self.emptyLibrary or {builds={},profiles={}}; return self.emptyLibrary end
        lib={builds={},profiles={}}; hub.talents=lib
    end
    return lib
end
function A:Ranks(order,limit)
    local out={}; for i,id in ipairs(order or {}) do if not limit or i<=limit then out[id]=(out[id] or 0)+1 end end; return out
end
local function canAdd(c,id,ranks,groups)
    local n=c and c.nodes[id]
    if not n then return false,FS.L.M_TALENTADVISOR_TALENT_IS_NOT_IN_THIS_CLASS end
    if (ranks[id] or 0)>=n.max then return false,FS.L.M_TALENTADVISOR_MAXIMUM_RANK_REACHED end
    local spent=groups and groups[n.group] or 0
    if not groups then
        for nid,r in pairs(ranks) do
            local other=c.nodes[nid]
            if other and other.group==n.group then spent=spent+r end
        end
    end
    if spent<n.gate then return false,FS.L.M_TALENTADVISOR_REQUIRES..n.gate..FS.L.M_TALENTADVISOR_POINTS_IN..c.groups[n.group]..'.' end
    if (ranks[n.pre] or 0)<n.preRank then return false,FS.L.M_TALENTADVISOR_REQUIRES..n.preRank..FS.L.M_TALENTADVISOR_RANKS_IN..c.nodes[n.pre].name..'.' end
    return true
end
function A:CanAdd(id,ranks)
    return canAdd(self:Catalog(),id,ranks)
end
function A:ValidatePlan(plan)
    local c=self:Catalog()
    if not c then return nil,FS.L.M_TALENTADVISOR_THIS_CLASS_IS_NOT_SUPPORTED_BY end
    if type(plan)~='table' or plan.class~=c.class then return nil,FS.L.M_TALENTADVISOR_THIS_BUILD_BELONGS_TO_ANOTHER_CLASS end
    -- These catalogs have identical nodes, ranks and prerequisites across all nine classes.
    local compatible=c.version=='71542-f80bf3f8' and plan.version=='71427-116dcc74'
    if plan.version~=c.version and not compatible then return nil,FS.L.M_TALENTADVISOR_THIS_BUILD_USES_DIFFERENT_TALENT_DATA end
    if type(plan.order)~='table' or #plan.order>51 then return nil,FS.L.M_TALENTADVISOR_A_BUILD_MAY_CONTAIN_UP_TO end
    local ranks,count={},0
    for k,id in pairs(plan.order) do
        count=count+1
        if not T:Number(k) or k%1~=0 or k<1 or k>#plan.order or not T:Number(id) or not c.nodes[id] then return nil,FS.L.M_TALENTADVISOR_INVALID_TALENT_POINT_LIST end
    end
    if count~=#plan.order then return nil,FS.L.M_TALENTADVISOR_THE_TALENT_POINT_LIST_IS_INCOMPLETE end
    -- Validate a whole plan in one pass without querying UnitClass or
    -- recounting all earlier talents for every point in both columns.
    local groups={0,0,0}
    for _,id in ipairs(plan.order) do
        local ok,why=canAdd(c,id,ranks,groups)
        if not ok then return nil,why end
        local group=c.nodes[id].group
        groups[group]=groups[group]+1
        ranks[id]=(ranks[id] or 0)+1
    end
    return ranks
end
function A:Builds()
    local c=self:Catalog(); if not c then return {} end
    local out={}; for _,b in ipairs(c.builds) do out[#out+1]=b end
    for id,b in pairs(self:Library().builds) do if type(b)=='table' and b.id==id and b.class==c.class then out[#out+1]=b end end
    return out
end
function A:Selected()
    if self.draft then return self.draft end
    local active=self:Library().profiles[self:Data().activeBundle]
    if type(active)=='table' and type(active.plan)=='table' and self:Catalog() and active.plan.class==self.catalog.class then return active.plan end
    local id=self:Data().selected
    local c=self:Catalog()
    for _,b in ipairs(c and c.builds or {}) do if b.id==id then return b end end
    local b=self:Library().builds[id]
    if type(b)=='table' and b.id==id and c and b.class==c.class then return b end
end
function A:AsDraft(plan)
    plan=copy(plan)
    plan.reference=plan.source or plan.reference;plan.source=nil;plan.checked=nil;plan.reviewedAt=nil;plan.updated=nil
    if plan.origin~='personal' then plan.author=T:Text(T:Call(UnitName,'player')) end
    plan.origin='personal'
    return plan
end
function A:Select(id)
    if not self:Allowed() then return false end
    for _,b in ipairs(self:Builds()) do if b.id==id then
        local valid,why=self:ValidatePlan(b); if not valid then self.message=why; return false end
        self:Data().selected=id; self:Data().activeBundle=''; self.draft=nil; self.gearWeights=nil
        local G=FS.modules.GearAdvisor
        if G and FS:IsModuleEnabled('GearAdvisor') and G:Data().preset=='Auto' then
            G:Data().talentBuild=true
            G:SettingsChanged()
            self.message=FS.L.M_TALENTADVISOR_SELECTED..b.name..FS.L.M_TALENTADVISOR_GEAR_ADVISOR_NOW_USES_THIS_BUILD
        else
            self.message=FS.L.M_TALENTADVISOR_SELECTED..b.name..'.'
        end
        self:Refresh(); return true
    end end
    return false
end
function A:NewDraft()
    local c=self:Catalog(); if not c or not self:Allowed() then return false end
    local guide=FS.modules.GearAdvisor.classGuides[c.class]
    self.draft={name=FS.L.M_TALENTADVISOR_MY_TALENT_BUILD,class=c.class,version=c.version,goal='Leveling',order={},optional={},scale=guide and guide[1] or 'Caster',origin='personal',author=T:Text(T:Call(UnitName,'player'))}
    self.gearWeights=nil; self.tab='Talents'; return true
end
function A:EditTalent(id,remove,optional)
    if not self:Allowed() then return false end
    local selected=self:Selected(); if not selected then self:NewDraft(); selected=self.draft end
    if not selected then return false end
    local plan=self:AsDraft(selected); plan.optional=plan.optional or {}; local ranks=self:Ranks(plan.order)
    if optional then
        if not ranks[id] then self.message=FS.L.M_TALENTADVISOR_ADD_THIS_TALENT_BEFORE_MARKING_IT; return false end
        plan.optional[id]=not plan.optional[id] or nil
    elseif remove then
        local at; for i=#plan.order,1,-1 do if plan.order[i]==id then at=i; break end end
        if not at then return false end
        table.remove(plan.order,at)
        local valid,why=self:ValidatePlan(plan); if not valid then self.message=FS.L.M_TALENTADVISOR_KEEP_REQUIRED_POINTS..why; return false end
        if not valid[id] then plan.optional[id]=nil end
    else
        if #plan.order>=51 then self.message=FS.L.M_TALENTADVISOR_ALL_51_POINTS_ARE_PLANNED; return false end
        local ok,why=self:CanAdd(id,ranks); if not ok then self.message=why; return false end
        plan.order[#plan.order+1]=id
    end
    plan.orderKind=FS.L.M_TALENTADVISOR_YOUR_POINT_ORDER
    self.draft=plan; self.gearWeights=nil; self.message=FS.L.M_TALENTADVISOR_DRAFT_UPDATED_SAVE_IT_TO_KEEP; return true
end
function A:SavePlan(name,author,notes)
    if not self:Allowed() then return false,FS.L.M_TALENTADVISOR_LEAVE_COMBAT_OR_FINISH_THE_CURRENT end
    if not FS.Hub:Writable() then return false,FS.L.M_TALENTADVISOR_CHARACTER_DATA_IS_READ_ONLY_UPDATE end
    local p=self:Selected(); local valid,why=self:ValidatePlan(p); if not valid then return false,why end
    name=T:Text(name):match('^%s*(.-)%s*$'); author=T:Text(author); notes=T:Text(notes)
    if name=='' or #name>64 or #author>64 or #notes>600 or (name..author..notes):find('[|%c]') then return false,FS.L.M_TALENTADVISOR_USE_A_SHORT_NAME_AUTHOR_AND end
    local saved=self:Library().builds; local id='my:'..p.class..':'..name
    local count=0; for _ in pairs(saved) do count=count+1 end
    if not saved[id] and count>=40 then return false,FS.L.M_TALENTADVISOR_KEEP_UP_TO_40_SAVED_BUILDS end
    p=self:AsDraft(p); p.id=id; p.name=name; p.author=author; p.notes=notes
    saved[id]=p; self:Data().selected=id; self:Data().activeBundle=''; self.draft=nil; self.gearWeights=nil; return true
end
function A:ReadCurrent()
    self.currentReady=false
    local c=self:Catalog(); if not c then return nil,FS.L.M_TALENTADVISOR_TALENT_DATA_IS_UNAVAILABLE_FOR_THIS end
    local api=C_Traits; local spec=C_SpecializationInfo
    local group=T:Call(spec and spec.GetActiveSpecGroup)
    local config=group and T:Call(spec and spec.GetCombatConfigIDForSpecGroup,group) or T:Call(C_ClassTalents and C_ClassTalents.GetActiveConfigID)
    if not T:Number(config) or not api then return nil,FS.L.M_TALENTADVISOR_OPEN_THE_GAME_TALENTS_WINDOW_ONCE end
    if T:Call(api.ConfigHasStagedChanges,config)~=false then return nil,FS.L.M_TALENTADVISOR_APPLY_OR_CANCEL_PENDING_CHANGES_IN end
    local info=T:Call(api.GetConfigInfo,config)
    if type(info)~='table' or type(info.treeIDs)~='table' then return nil,FS.L.M_TALENTADVISOR_THE_ACTIVE_TALENT_TREE_IS_NOT end
    local ranks,known,spent,available={}, {},0,0; local seenTree={}
    for _,tree in ipairs(info.treeIDs) do
        if not T:Number(tree) or seenTree[tree] then return nil,FS.L.M_TALENTADVISOR_TALENT_TREE_DATA_IS_INCOMPLETE end; seenTree[tree]=true
        local nodes=T:Call(api.GetTreeNodes,tree); if type(nodes)~='table' or #nodes>256 then return nil,FS.L.M_TALENTADVISOR_TALENT_NODES_ARE_UNAVAILABLE end
        for _,id in ipairs(nodes) do
            if not T:Number(id) or id%1~=0 then return nil,FS.L.M_TALENTADVISOR_A_TALENT_ID_COULD_NOT_BE end
            local n=T:Call(api.GetNodeInfo,config,id)
            if type(n)~='table' or not T:Number(n.ranksPurchased) or not T:Number(n.maxRanks) or n.ranksPurchased<0 or n.ranksPurchased>n.maxRanks then return nil,FS.L.M_TALENTADVISOR_A_TALENT_NODE_COULD_NOT_BE end
            if c.nodes[id] then
                if n.maxRanks~=c.nodes[id].max then return nil,FS.L.M_TALENTADVISOR_TALENT_RANKS_CHANGED_IN_THE_CLIENT end
                local matches=false
                for _,entryID in ipairs(type(n.entryIDs)=='table' and n.entryIDs or {}) do
                    local entry=T:Call(api.GetEntryInfo,config,entryID)
                    local definition=type(entry)=='table' and T:Call(api.GetDefinitionInfo,entry.definitionID)
                    if type(definition)=='table' then for _,spell in ipairs(c.nodes[id].spells) do
                        if T:Number(definition.spellID) and definition.spellID==spell or T:Number(definition.overriddenSpellID) and definition.overriddenSpellID==spell then matches=true end
                    end end
                end
                if not matches then return nil,FS.L.M_TALENTADVISOR_A_LIVE_TALENT_SPELL_DIFFERS_FROM end
                ranks[id]=n.ranksPurchased; known[id]=true; spent=spent+n.ranksPurchased
            elseif n.ranksPurchased>0 then return nil,FS.L.M_TALENTADVISOR_YOUR_BUILD_CONTAINS_NEW_TALENTS_OUTSIDE end
        end
        local currencies=T:Call(api.GetTreeCurrencyInfo,config,tree,true)
        if type(currencies)=='table' then for _,currency in ipairs(currencies) do if T:Number(currency.quantity) then available=available+math.max(0,currency.quantity) end end end
    end
    for id in pairs(c.nodes) do if not known[id] then return nil,FS.L.M_TALENTADVISOR_THE_LIVE_TREE_DIFFERS_FROM_THIS end end
    self.current=ranks; self.currentSpent=spent; self.available=available; self.currentConfig=config; self.currentReady=true; self.currentError=nil; self.dirty=false
    return ranks
end
function A:NextPoint()
    local p=self:Selected(); if not p or not self.currentReady then return nil end
    local target=self:ValidatePlan(p); if not target then return nil end
    return self:NextPlanPoint(p,self.current,target)
end
-- The FS2 tree already has a verified snapshot for the displayed spec.
-- Use those ranks directly instead of reading the active tree twice.
function A:NextPlanPoint(p,current,target)
    for id,r in pairs(current) do if r>(target[id] or 0) then return nil,FS.L.M_TALENTADVISOR_YOUR_CURRENT_BUILD_DIFFERS_COMPARE_IT end end
    local used={}; for _,id in ipairs(p.order) do
        used[id]=(used[id] or 0)+1
        if used[id]>(current[id] or 0) then
            local ok,why=self:CanAdd(id,current)
            return ok and id or nil,ok and (p.optional and p.optional[id] and FS.L.M_TALENTADVISOR_FLEXIBLE_CHOICE_IN_YOUR_SELECTED_PLAN or FS.L.M_TALENTADVISOR_NEXT_LEGAL_POINT_IN_YOUR_SELECTED) or why
        end
    end
    return nil,FS.L.M_TALENTADVISOR_YOUR_CURRENT_TALENTS_MATCH_THE_COMPLETE
end
local priorityStatPatterns={
    {FS.L.M_TALENTADVISOR_WEAPON_DPS,'Dps'},{FS.L.M_TALENTADVISOR_WEAPON_DAMAGE,'Dps'},
    {FS.L.M_TALENTADVISOR_RANGED_ATTACK_POWER,'RangedAttackPower'},{FS.L.M_TALENTADVISOR_ATTACK_POWER,'AttackPower'},
    {FS.L.M_TALENTADVISOR_SPELL_POWER,'SpellPower'},{FS.L.M_TALENTADVISOR_HEALING_POWER,'Healing'},{'healing','Healing'},
    {FS.L.M_TALENTADVISOR_HIT_CHANCE,'HitRating'},{FS.L.M_TALENTADVISOR_HIT_RATING,'HitRating'},
    {'expertise','ExpertiseRating'},{FS.L.M_TALENTADVISOR_WEAPON_SKILL,'ExpertiseRating'},
    {FS.L.M_TALENTADVISOR_CRITICAL_STRIKE,'CritRating'},{'crit','CritRating'},
    {'haste','HasteRating'},{'mp5','ManaRegen'},{'mana','ManaRegen'},
    {FS.L.M_TALENTADVISOR_SPELL_PIERCE,'SpellPenetration'},{FS.L.M_TALENTADVISOR_SPELL_PENETRATION,'SpellPenetration'},
    {'defense','DefenseRating'},{'dodge','DodgeRating'},{'parry','ParryRating'},{'armor','Armor'},
    {'strength','Strength'},{'agility','Agility'},{'stamina','Stamina'},{'intellect','Intellect'},{'spirit','Spirit'},
}
local priorityRankValues={3.0,2.5,2.1,1.75,1.45,1.2,1.0,0.85}
local priorityUnitScale={Dps=2.2,Armor=0.04,AttackPower=0.55,RangedAttackPower=0.55}
local function priorityToStatKey(label)
    if type(label)~='string' then return nil end
    local low=label:lower()
    for _,pair in ipairs(priorityStatPatterns) do
        if low:find(pair[1],1,true) then return pair[2] end
    end
end
function A:BuildPriorityWeights(plan)
    local G=FS.modules.GearAdvisor
    local base=copy(G.presets[plan.scale] or G.presets.Caster)
    local priority=type(plan.priority)=='table' and plan.priority or nil
    if not priority or #priority==0 then return base,false end
    -- Keep secondary base stats damped below ranked guide priorities so Icy Veins priority order drives upgrades.
    local weights={}
    for stat,val in pairs(base) do weights[stat]=math.floor(val*40+0.5)/100 end
    local matched=false
    for rank,label in ipairs(priority) do
        local key=priorityToStatKey(label)
        if key then
            matched=true
            local raw=(priorityRankValues[rank] or math.max(0.5,0.85-(rank-#priorityRankValues)*0.1))*(priorityUnitScale[key] or 1)
            local rounded=math.floor(raw*100+0.5)/100
            if not weights[key] or rounded>weights[key] then weights[key]=rounded end
            -- Melee Strength/Agility builds also benefit from AttackPower when not listed separately.
            if (key=='Strength' or key=='Agility') and not weights.AttackPower then
                weights.AttackPower=math.floor(rounded*0.5*100+0.5)/100
            elseif key=='Agility' and plan.class=='HUNTER' and not weights.RangedAttackPower then
                weights.RangedAttackPower=math.floor(rounded*0.5*100+0.5)/100
            end
        end
    end
    if not matched then return base,false end
    return weights,true
end
function A:GearWeights()
    local p=self:Selected(); if not p then return end
    if self.gearWeights and self.gearPlan==p then return self.gearWeights,p.name,self.gearFromPriority end
    if not self:ValidatePlan(p) then return end
    local weights,fromPriority
    if type(p.weights)=='table' then
        weights,fromPriority=copy(p.weights),false
    else
        weights,fromPriority=self:BuildPriorityWeights(p)
    end
    self.gearWeights=weights; self.gearPlan=p; self.gearFromPriority=fromPriority
    return weights,p.name,fromPriority
end
function A:LinkGear()
    if not self:Allowed() or not self:Selected() then return false end
    local G=FS.modules.GearAdvisor; local d=G:Data()
    if d.preset=='Custom' then return false,FS.L.M_TALENTADVISOR_CUSTOM_WEIGHTS_ARE_PRESERVED_CHOOSE_AUTO end
    d.preset='Auto'; d.talentBuild=true; self.gearWeights=nil; G:SettingsChanged(); self.message=FS.L.M_TALENTADVISOR_GEAR_ADVISOR_NOW_USES_THE_SELECTED; return true
end
function A:GearNotes()
    local p=self:Selected(); local c=self:Catalog(); local out={}
    if not p or not c then return out end
    local ranks=self:Ranks(p.order)
    local rules={['Mental Dexterity']=FS.L.M_TALENTADVISOR_INTELLECT_CAN_CONTRIBUTE_TO_MELEE_ATTACK,
        ['Elemental Weapons']=FS.L.M_TALENTADVISOR_WEAPON_IMBUES_MATTER_ALONGSIDE_RAW_ITEM, ['Dagger Specialization']=FS.L.M_TALENTADVISOR_COMPARE_DAGGERS_AS_WELL_AS_THEIR,
        ['Shield Specialization']=FS.L.M_TALENTADVISOR_THIS_TALENT_DEPENDS_ON_USING_A, ['Dual Wield Specialization']=FS.L.M_TALENTADVISOR_OFF_HAND_WEAPONS_MATTER_TO_THIS,
        ['Two-Handed Weapon Specialization']=FS.L.M_TALENTADVISOR_COMPARE_SUITABLE_TWO_HANDED_WEAPONS, ['Ranged Weapon Specialization']=FS.L.M_TALENTADVISOR_COMPARE_RANGED_WEAPONS_FOR_THIS_BUILD,
        ['Nature\'s Swiftness']=FS.L.M_TALENTADVISOR_KEEP_AN_ACCESSIBLE_BINDING_FOR_THE}
    for id in pairs(ranks) do local n=c.nodes[id]; if n and rules[n.name] then out[#out+1]=n.name..': '..rules[n.name] end end
    table.sort(out); return out
end
function A:Event(event)
    if self.InstallNative and (event=='ADDON_LOADED' or event=='PLAYER_ENTERING_WORLD') then self:InstallNative() end
    self.dirty=true
    if event=='PLAYER_EQUIPMENT_CHANGED' then self.gearWeights=nil end
    local visible=self.window and self.window:IsShown() or self.NativeVisible and self:NativeVisible()
    if visible and not self.readPending then
        self.readPending=true; C_Timer.After(0,function()
            self.readPending=nil
            if FS:IsModuleEnabled(self.name) and (self.window and self.window:IsShown() or self.NativeVisible and self:NativeVisible()) then self:Refresh() end
        end)
    end
end
local function refreshTalentTree()
    local view=FS.GamePanels and FS.GamePanels.views.Talents
    if view and view:IsShown() and not InCombatLockdown() then view:Refresh() end
end
function A:Refresh()
    if self.dirty then local data,why=self:ReadCurrent(); if not data then self.currentReady=false; self.currentError=why; self.dirty=false end end
    if self.RenderAdvisor then self:RenderAdvisor() end
    if self.RefreshNative then self:RefreshNative() end
    refreshTalentTree()
end
-- This module has event-driven updates only, including while its window is open.
A.noWindowTick=true
local initialize=A.Initialize
local settingsChanged=A.SettingsChanged
function A:SettingsChanged(...)
    if self.profileData~=self:Data() then
        self.picking=nil;self.compareKeys=nil;self.showShared=nil;self.comparing=nil
        self.profileData=self:Data();self.draft=nil;self.bundleUndo=nil;self.profileSelected=nil;self.gearWeights=nil;self.message=nil;self.dirty=true
    end
    settingsChanged(self,...)
    if self.InstallNative then self:InstallNative();self:RefreshNative() end
    refreshTalentTree()
end
function A:Initialize()
    initialize(self)
    self.events:SetScript('OnEvent',function(_,event,...)
        if event=='PLAYER_REGEN_ENABLED' and self.pending then self:SettingsChanged() end
        if FS:IsModuleEnabled(self.name) then self:Event(event,...) end
    end)
end
