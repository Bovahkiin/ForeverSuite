local _,FS=...
local C,T=FS.Compatibility,FS.Tools

-- Inspect only the active options of loaded integrations. Unknown profile
-- shapes must never stop login or give an addon control of an FS2 feature.
local function field(t,...)
    for i=1,select("#",...) do
        if type(t)~="table" then return end
        t=t[select(i,...)]
    end
    return t
end
local function aio(key)
    local m=field(_G.AllInOne,"modules",key)
    return field(m,"enabled")==true and m
end
local function aioSetting(key)
    return field(_G.AllInOneForeverDB,"settings",key)==true
end
local function automation(module,option,setting)
    local section=module=="questauto" and "automation" or "lootVendors"
    return function(id)
        if id=="Murgle" then return field(_G.MurgleDB,section,setting)==true end
        local m=aio(module)
        return m and (not option or field(m,"db",option)==true)
    end
end
local function tracker(id)
    if id=="Questie" then return field(_G.Questie,"db","profile","trackerEnabled")==true end
    if id=="NQT" then
        return field(_G.AutoTrackDB,"questHUDEnabled")==true and _G.AutoTrackDB.enabled~=false
    end
    local m=field(_G.AllInOne,"modules","questtracker")
    -- This tracker resumes automatically as soon as Questie stops.
    return aio("questtracker") or field(m,"blockedBy")=="Questie" and field(m,"db","enabled")==true
        and C:Loaded("Questie") and C:Enabled("Questie") and field(_G.Questie,"db","profile","trackerEnabled")==true
end
local function ratings()
    local db=field(_G.RatingBuster,"db")
    return FS.db.gearAdvisor.tooltips and field(db,"global","calcDiff")~=false
end
local function hunter()
    local _,class=T:Call(UnitClass,"player")
    return class=="HUNTER" and FS.db.combat.swingTimer and field(_G.HunterSuiteDB,"profile","shotTimer","enabled")==true
end
local function vital()
    local bars=field(_G.VitalFrameDB,"profiles","Default","bars","enabled")
    local mode=FS.WindowManager:ExperienceMode()
    if not mode then return false end
    local flag=field(bars,mode)
    return flag==true or flag==1 or flag=="1" or flag=="true"
end
local function meter()
    if not FS.db.combat.report or not _G.C_DamageMeter then return false end
    local db=_G.RCombatMeterProfiles
    local name,realm=T:Call(_G.UnitFullName,"player")
    local who=name and realm and realm~="" and (name.." - "..realm) or C:Character()
    local profile=field(db,"profiles",field(db,"active",who) or who)
    return type(profile)=="table" and not profile.hidden
end
local titles={
    AuctionDB="AHDB",CraftJournal="Craft Journal",ForeverProfessionPlanner="Forever Profession Trainer",
    NQT="Nexus Quest Tools",shupaz_ForeverQuestLog="shupaz ForeverQuestLog",
    BetterVendorPrice="Better Vendor Price",VitalFrame="Vital Frame",
}

-- A supported integration names a specific feature and exact addon folders.
-- Never infer a conflict from a similar title, a library or a general UI suite.
local groups={
    {key="auction",title="Auction house",modules={"AuctionHouse"},addons={"Auctionator","AuctionDB","Goldwright"},
        option="customWindow",view="Auction",
        help="Choose the auction window. The WoW window includes your auction addons' controls. FS2 price tracking stays available with either choice."},
    {key="craft",title="Crafting recipes",modules={"Professions"},addons={"CraftJournal","ForeverProfessionPlanner"},
        option="customRecipes",view="Professions",
        help="Choose the recipe window. The WoW window includes your profession addons' controls. You keep the FS2 profession book."},
    {key="world",title="World map",modules={"Map"},addons={"OpenMap"},view="WorldMap",
        help="Choose what the map key and FS2 shortcuts open. OpenMap keeps control of the native map. FS2 pins and navigation stay available."},
    {key="fast",title="Fast loot",modules={"Loot"},addons={"AllInOneForever","Murgle"},switch="fast",
        automation=true,feature=automation("loot","fast","fastLoot"),
        help="Two fast loot handlers can try to collect the same item. Loot history, rolls and the loot feed are separate."},
    {key="fishing",title="Fast fishing loot",modules={"Loot"},addons={"ForeverFishing"},other="Forever Fishing",
        help="Only one addon should collect each catch. FS2 keeps ordinary fast loot. While Forever Fishing fast loot is on, FS2 skips fishing loot."},
    {key="bags",title="Bags and bank",modules={"Bags","Bank"},addons={"Baganator","Bagnon","BetterBags","ArkInventory"}},
    {key="chat",title="Chat",modules={"Chat"},addons={"Chattynator","Prat-3.0","Chatter"}},
    {key="bars",title="Action bars",modules={"ActionBars"},addons={"Bartender4","Dominos"}},
    {key="units",title="Unit frames",modules={"UnitFrames"},addons={"ShadowedUnitFrames","PitBull4"}},
    {key="buttons",title="Minimap button tray",modules={"MinimapButtons"},addons={"MinimapButtonButton","MBB"}},
    -- Scans are read-only. Changes require a verified adapter and explicit review.
    {key="tracker",title="Quest tracker",modules={"Quests"},addons={"Questie","NQT","AllInOneForever"},
        switch="tracker",feature=tracker,
        help="Choose whether FS2 shows its own objectives. Map pins, party progress and the quest log keep working."},
    {key="questlog",title="Quest log",modules={"Quests"},addons={"shupaz_ForeverQuestLog"},view="QuestLog",
        feature=function() return type(field(_G.shupaz_ForeverQuestLog,"Toggle"))=="function" end,
        help="Choose whether FS2 takes over the quest log key. Your objective tracker is a separate choice."},
    {key="ratings",title="Stat comparisons",modules={"GearAdvisor"},addons={"RatingBuster"},switch="ratingChanges",feature=ratings,
        help="Choose whether to show FS2 rating changes in item tooltips. Gear scores, set warnings and recommendations stay available."},
    {key="prices",title="Auction prices in tooltips",modules={"AuctionHouse"},addons={"AuctionDB"},switch="tooltips",
        feature=function() return field(_G.AuctionDBForeverSaved,"settings","tooltip")~=false end,
        help="Choose whether FS2 adds its auction price and timestamp. Disenchant estimates and the auction window are separate."},
    {key="counts",title="Items on other characters",modules={"QoL"},addons={"AllInOneForever"},switch="altItems",
        feature=function() return aioSetting("tooltipCounts") end,
        help="Avoid duplicate item counts in tooltips. Alt Manager, search, crafting uses and wishlist matches stay available."},
    {key="ranged",title="Hunter Auto Shot timer",modules={"Combat"},addons={"HunterSuite"},switch="swingRanged",feature=hunter,
        help="Choose whether to show the FS2 ranged swing bar. The melee timers and combat history stay available."},
    {key="experience",title="Experience and reputation bar",modules={"ActionBars"},addons={"VitalFrame"},feature=vital,
        help="Choose whether to show the FS2 progress bar. Your action bars and key bindings stay available."},
    {key="meter",title="Damage meter",modules={"Combat"},addons={"R-CombatMeter"},feature=meter,
        help="Choose whether FS2 enables, styles and positions the WoW meter. An independently enabled WoW meter can stay visible. Combat history stays available."},
    {key="inventory",title="Bag window",modules={"Bags"},addons={"AllInOneForever"},pauseModule=true,
        feature=function() return aioSetting("replaceBags") end,
        help="Choose whether FS2 manages your bags. The bank is a separate choice."},
    -- Check this only after both bag ownership choices have been resolved.
    {key="stack",title="Vendor prices in bags",modules={"QoL"},addons={"BetterVendorPrice"},switch="stackPrices",
        requires="Bags",feature=function() return true end,
        help="Avoid duplicate prices for one item, the current stack and a full stack. Vendor rules are unchanged."},
    {key="storage",title="Personal bank window",modules={"Bank"},addons={"AllInOneForever"},switch="customWindow",
        feature=function() return aioSetting("replaceBank") end,
        help="Choose whether FS2 opens its personal bank window. The guild bank is unchanged."},
    {key="tray",title="Collect minimap buttons",modules={"MinimapButtons"},addons={"AllInOneForever"},pauseModule=true,
        feature=function() return aio("buttonbag") end,
        help="Choose whether FS2 collects addon buttons. The minimap itself is unchanged."},
    {key="accept",title="Accept quests automatically",modules={"Quests"},addons={"AllInOneForever","Murgle"},switch="accept",
        automation=true,feature=automation("questauto","accept","autoQuest"),
        help="Choose who accepts quests when you talk to a quest giver. This does not change automatic turn-ins."},
    {key="turnin",title="Turn in quests automatically",modules={"Quests"},addons={"AllInOneForever","Murgle"},switch="turnIn",
        automation=true,feature=automation("questauto","turnin","autoTurnIn"),
        help="FS2 turns in completed quests without a reward choice. This does not change automatic acceptance."},
    {key="repair",title="Automatic repairs",modules={"Vendor"},addons={"AllInOneForever","Murgle"},switch="autoRepair",
        automation=true,feature=automation("repair",nil,"autoRepair"),
        help="Only one addon should pay for repairs. Other addons use their own spending limits and guild repair rules."},
    {key="junk",title="Automatic junk sales",modules={"Vendor"},addons={"AllInOneForever","Murgle"},
        automation=true,feature=automation("junk",nil,"sellJunk"),
        help="Pause FS2 automatic sales, including custom rules. Manual sales stay available. Other addons do not use FS2 item protections."},
}
local byKey,options,switches={},{},{}
C.featureOff={}
C.conflictModules={}
C.conflictAddons={}
C.windowChoices={}
C.deferredConflicts={}
for _,g in ipairs(groups) do
    byKey[g.key]=g
    g.exclusive=not g.feature and not g.view and g.key~="fishing"
    local owner=g.modules[1]
    if g.option then options[owner]=g end
    if g.switch then
        switches[owner]=switches[owner] or {}
        switches[owner][g.switch]=g
    end
    for _,id in ipairs(g.addons) do C.conflictAddons[id]=true end
    for _,name in ipairs(g.modules) do C.conflictModules[name]=C.conflictModules[name] or g end
end

-- A guide-only preference can be active with the global option turned off.
-- Inspect the provider directly without editing its saved options.
function C:ExternalAutomationActive(key)
    local g=byKey[key]
    if g and g.automation and g.feature then
        for _,id in ipairs(g.addons) do
            if self:Loaded(id) and T:Call(g.feature,id) then return true end
        end
    end
    return false
end
local function preferences()
    local data=C:Data()
    if type(data.conflicts)~="table" then data.conflicts={} end
    return data.conflicts
end
local function enabled(name,modules)
    if modules and modules[name]~=nil then return modules[name]==true end
    return FS.db[FS.modules[name].key].enabled~=false
end
local function configured(g,modules)
    for _,name in ipairs(g.modules) do
        if enabled(name,modules) then return true end
    end
    return false
end
local function fishing()
    local ff=_G.ForeverFishing
    if type(ff)=="table" and ff.db and not ff.fishingLootFilterAddon and type(ff.SetFastNativeAutoLoot)=="function" then
        local on=T:Call(ff.IsFastNativeAutoLootEnabled,ff)
        if type(on)=="boolean" then return ff,on end
    end
end
function C:YieldFishingLoot()
    if T:Call(_G.IsFishingLoot)~=true then return false end
    local _,on=fishing()
    return on==true
end
-- Per-character overrides are separate from profile data. Removing the other
-- addon immediately exposes the original profile setting again.
function C:WindowOption(name,key,value)
    local feature=switches[name] and switches[name][key]
    if feature and self.featureOff[feature.key] then return false end
    local g=options[name]
    if g and g.option==key and self.windowChoices[name]~=nil then return self.windowChoices[name] end
    return value
end
function C:ToggleWindowOption(name,key)
    local feature=switches[name] and switches[name][key]
    if feature and self.featureOff[feature.key] then
        if not InCombatLockdown() and not FS.databaseReadOnly then
            self:ShowConflicts(false,feature.key)
        end
        return true
    end
    local g=options[name]
    if not g or g.option~=key then return false end
    local other
    for _,id in ipairs(g.addons) do if self:Loaded(id) and self:Enabled(id) then other=id; break end end
    if not other then return false end
    if InCombatLockdown() or FS.databaseReadOnly then return true end
    local use=not self:WindowOption(name,key,FS.modules[name]:Data()[key])
    preferences()[g.key]=use and "ForeverSuite" or other
    self.windowChoices[name]=use
    self:QueueConflictScan()
    return true
end
local function supported(g)
    if g.view then
        local v=FS.GamePanels.views[g.view]
        if FS.db.extras.nativeWindows==false or not v or v.def.available and not v.def.available() then return false end
        if g.key=="world" and not FS.Layout:IsExternallyManaged("WorldMapFrame") then return false end
    elseif g.key=="fishing" then
        if not FS.db.loot.fast or not _G.IsFishingLoot or not fishing() then return false end
    end
    return true
end
local function inspect(g,saved,blocked,who,modules,pausedAddons)
    local managed=C.featureSwitches[g.key]~=nil
    local restoreOnly=false
    if g.feature then
        local owner=g.modules[1]
        restoreOnly=blocked[owner]~=nil or g.switch and not FS.db[FS.modules[owner].key][g.switch] or not configured(g,modules)
        if g.requires and (blocked[g.requires] or not enabled(g.requires,modules)) then restoreOnly=true end
    end
    if g.key=="junk" and (FS.db.vendor.mode=="manual" or not FS.db.vendor.includeGray) then restoreOnly=true end
    local r,state
    local external=false
    for _,id in ipairs(g.addons) do
        local live=C:Loaded(id)
        -- A disabled addon can still report loaded until the next /reload.
        -- Only expose an inactive replacement when FS2 switched it explicitly.
        local installed=g.exclusive and C:Installed(id)
        local on=(live or installed) and C:Enabled(id)
        local paused=installed and pausedAddons and pausedAddons[id]==true
        live=live and (on or paused)
        local owned=managed and (live or id=="BetterVendorPrice") and C:FeatureOwned(g.key,id) or false
        if live and g.feature then live=not restoreOnly and not owned and not not T:Call(g.feature,id) end
        if live or owned or paused or installed and on and saved==id then
            -- The normal case is no match. Build display and signature tables
            -- only after an exact addon and feature have been found.
            if not r then
                r={group=g,key=g.key,addons={},loaded={},enabled={},saved=saved,configured=configured(g,modules),
                    managed=managed,owned={},restoreOnly=restoreOnly}
                state={who or C:Character(),g.key,r.configured and "on" or "off",restoreOnly and "restore" or "choose"}
            end
            r.owned[id]=owned
            if saved==id and (live or on) then external=true end
            r.addons[#r.addons+1]=id
            if live then r.loaded[#r.loaded+1]=id end
            if on then r.enabled[#r.enabled+1]=id end
            state[#state+1]=id..(owned and "*" or live and "+" or "-")..(on and "+" or "-")
        end
    end
    if not r then return end
    local id=r.addons[1]
    if g.exclusive then
        local live,on=r.loaded[1],r.enabled[1]
        -- Never give FS2 the same frames while the old owner is still loaded.
        r.blocked=external or saved=="ForeverSuite" and live and not on or false
        r.active=live or (r.configured and not r.blocked and "ForeverSuite" or "Blizzard")
        r.nextOwner=on or (r.configured and "ForeverSuite" or "Blizzard")
        r.reload=table.concat(r.loaded,",")~=table.concat(r.enabled,",")
        r.pending=r.configured and #r.loaded>0 and #r.enabled>0 and
            (#r.enabled>1 or saved~=on) and not r.reload
    else
        if not supported(g) or not r.configured and not restoreOnly then return end
        local owner=g.modules[1]
        if g.feature or g.option then
            local names={}
            for _,addon in ipairs(r.addons) do names[#names+1]=titles[addon] or addon end
            r.names=table.concat(names,", ")
            -- One decision per feature even when several addons share a window.
            -- Keep the original single-addon IDs for existing characters.
            r.other=(g.option and "WoW + " or "")..r.names
            if g.option then
                for _,addon in ipairs(g.addons) do if saved==addon then r.saved=id end end
            end
        end
        if g.feature then
            id=table.concat(r.addons,"+")
            r.paused=saved==id or g.automation and type(saved)=="string" and saved~="ForeverSuite"
            r.active=r.paused and id or "ForeverSuite"
            r.pending=saved~=id and saved~="ForeverSuite"
            if managed then
                -- Older builds remembered "keep both". Ask once before changing
                -- external preferences, including after a manual reactivation.
                r.pending=#r.loaded>0 and saved~=id and not restoreOnly
                if C.featureReload[g.key] then
                    r.nextOwner=C.featureReload[g.key]
                    r.reload=true; r.paused=true; r.pending=false
                end
                if restoreOnly then r.pending=false; r.paused=false end
            end
        elseif g.key=="fishing" then
            local _,on=fishing()
            r.active=on and id or "ForeverSuite"
            r.pending=on and saved~=id
        elseif g.key=="world" then
            r.active=saved=="ForeverSuite" and "ForeverSuite" or id
            r.pending=saved~=id and saved~="ForeverSuite"
        else
            local use=FS.modules[owner]:Data()[g.option]~=false
            if r.saved==id or saved=="ForeverSuite" then use=saved=="ForeverSuite" end
            r.active=use and "ForeverSuite" or id
            r.pending=use and saved~="ForeverSuite"
        end
        r.alternative=id
        if #r.enabled==0 then r.pending=false end
        state[#state+1]=r.active
    end
    state[#state+1]=type(saved)=="string" and saved or ""
    r.signature=table.concat(state,"|")
    return r
end
-- A wizard draft can enable/disable modules without changing the live profile.
-- Reuse the same ordering, ownership and prerequisite checks as the live scan.
function C:SetupConflicts(modules)
    local who=self:Character()
    local data=FS.db.compatibility.characters[who]
    if type(data)~="table" then data={} end
    local prefs=type(data.conflicts)=="table" and data.conflicts or {}
    local pausedAddons=type(data.pausedAddons)=="table" and data.pausedAddons
    local list,index,blocked={},{},{}
    for _,g in ipairs(groups) do
        local r
        if g.key~="fishing" or not (index.fast and index.fast.paused) then
            r=inspect(g,prefs[g.key],blocked,who,modules,pausedAddons)
        end
        if r then
            index[g.key]=r; list[#list+1]=r
            if g.exclusive and r.blocked or g.pauseModule and r.paused then
                for _,name in ipairs(g.modules) do blocked[name]=blocked[name] or g.key end
            end
        end
    end
    return list,index,blocked
end
function C:SyncConflicts(startup)
    if not FS.db or InCombatLockdown() and not startup then return end
    preferences()
    local list,index,blocked=self:SetupConflicts()
    local refresh={}
    local oldWorld,oldQuest=self.fsWorldMap,self.preferQuestLog
    self.fsWorldMap=index.world and index.world.active=="ForeverSuite" or false
    self.preferQuestLog=index.questlog and index.questlog.saved=="ForeverSuite" or false
    for _,g in ipairs(groups) do
        local r=index[g.key]
        if g.feature then
            local name=g.modules[1]
            local paused=r and r.paused or nil
            if self.featureOff[g.key]~=paused and not startup then refresh[name]=true end
            self.featureOff[g.key]=paused
        elseif g.option then
            local name=g.modules[1]
            local old=self.windowChoices[name]
            self.windowChoices[name]=nil
            if r and (r.saved==r.addons[1] or r.saved=="ForeverSuite") then
                self.windowChoices[name]=r.saved=="ForeverSuite"
            end
            if old~=self.windowChoices[name] and not startup then refresh[name]=true end
        end
    end
    for name in pairs(self.conflictModules) do
        local m=FS.modules[name]
        if m.conflictKey~=blocked[name] then
            m.conflictKey=blocked[name]
            refresh[name]=true
        end
    end
    self.conflicts,self.conflictIndex=list,index
    if startup or not FS.initialized then return end
    if next(refresh) or oldWorld~=self.fsWorldMap or oldQuest~=self.preferQuestLog then
        for name in pairs(refresh) do
            local m=FS.modules[name]
            -- A read-only rescan must never interrupt a sale already in progress.
            if name=="Vendor" then
                if m.window and m.window:IsShown() then m:RefreshWindow() end
            elseif m.SettingsChanged then m:SettingsChanged() end
            FS:PaintModuleCard(name)
        end
        if refresh.ActionBars then FS.WindowManager:UpdateExperience() end
        if refresh.Combat then FS.Layout:SyncNativeTargets() end
        FS.GamePanels:Sync()
        FS.Style:Refresh()
        FS.Extensions:UpdateFilters(); FS.Extensions:SyncEvents()
        FS.Context:Discover(); FS:RefreshConfig()
    end
end
function C:PendingConflict()
    if FS.databaseReadOnly then return end
    for _,r in ipairs(self.conflicts or {}) do
        if r.pending and self.deferredConflicts[r.key]~=r.signature then return r end
    end
end
function C:ModuleConflict(name)
    if not self.conflictModules[name] or not self.conflictIndex then return end
    local key=FS.modules[name].conflictKey
    if key then return self.conflictIndex[key] end
    local first
    for _,r in ipairs(self.conflicts) do
        for _,owner in ipairs(r.group.modules) do
            if name==owner then
                if r.pending or r.reload then return r end
                if not first or r.paused then first=r end
            end
        end
    end
    return first
end
function C:ModuleConflictStatus(name)
    local r=self:ModuleConflict(name)
    if not r then return end
    if r.reload then
        local nextName=r.nextOwner=="ForeverSuite" and "FS2" or r.nextOwner=="Blizzard" and "WoW" or r.nextOwner
        return "After /reload: "..nextName..". Open Addon conflicts to review."
    end
    if r.blocked then return "Managed by "..r.active..". Click the switch to change." end
    if r.paused then return r.group.title.." managed by "..r.names..". Change in Addon conflicts." end
    if r.pending then return "Also active: "..(r.names or table.concat(r.loaded,", "))..". Review in Addon conflicts." end
end
function C:QueueConflictScan()
    if self.scanQueued or not self.events then return end
    self.scanQueued=true
    C_Timer.After(1,function() self.scanQueued=nil; self:Scan() end)
end
function C:ConflictPlan(r,choice)
    local plan,reload,actions={},false,{}
    if r.group.exclusive then
        for _,id in ipairs(r.addons) do
            local want=choice==id
            if self:Enabled(id)~=want then
                plan[id]=want
                actions[#actions+1]=(want and "Enable " or "Disable ")..id
            end
            if self:Loaded(id)~=want then reload=true end
        end
    end
    return plan,reload,table.concat(actions,", ")
end
local function processConflict(self,row,choice,review,validateOnly,modules)
    if InCombatLockdown() then return false,"Leave combat to change addons." end
    if FS.databaseReadOnly or FS.modules.Vendor.busy then return false,"Settings cannot be changed right now." end
    if not row or not byKey[row.key] or T:Text(T:Call(UnitName,"player"))=="" then return false,"Character unavailable." end
    local g=byKey[row.key]
    local _,index=self:SetupConflicts(modules)
    local r=index[row.key]
    if not r or r.signature~=row.signature then return false,"The addon list or settings changed. Refresh the list and choose again." end
    local known=choice=="ForeverSuite" or choice and choice==r.alternative
    if g.exclusive then for _,id in ipairs(r.addons) do if choice==id then known=true end end end
    if not known then return false,"Select a provider first." end
    local reload=false
    if g.exclusive then
        local plan,needsReload=self:ConflictPlan(r,choice)
        local ok,reason=self:ChangeAddonFlags(plan,validateOnly)
        if not ok then return false,reason end
        if not validateOnly then
            local data=self:Data()
            if next(plan) and type(data.pausedAddons)~="table" then data.pausedAddons={} end
            if type(data.pausedAddons)=="table" then
                for id,want in pairs(plan) do if not want then data.pausedAddons[id]=true end end
                data.pausedAddons[choice]=nil
            end
        end
        reload=needsReload
    elseif r.managed then
        if r.reload then return false,"Reload the interface before switching again." end
        if r.restoreOnly and choice=="ForeverSuite" then return false,"Enable the FS2 feature first." end
        local ok,reason,needsReload=self:SwitchFeatures(r,choice,review,validateOnly)
        if not ok then return false,reason end
        reload=needsReload
    elseif not validateOnly and g.key=="fishing" then
        local ff,on=fishing()
        local desired=choice~="ForeverSuite"
        if on~=desired then
            local ok=pcall(ff.SetFastNativeAutoLoot,ff,desired)
            if not ok or T:Call(ff.IsFastNativeAutoLootEnabled,ff)~=desired then
                pcall(ff.SetFastNativeAutoLoot,ff,on)
                return false,"Forever Fishing could not change fast loot. Check its settings."
            end
        end
    end
    if validateOnly then return true,nil,r end
    preferences()[r.key]=choice
    self.deferredConflicts[r.key]=nil
    self:SyncConflicts()
    if g.exclusive and choice=="ForeverSuite" then
        local name=row.requestedModule or not r.configured and g.modules[1]
        if name and self.conflictModules[name]==g and FS.db[FS.modules[name].key].enabled==false then
            FS:CommitModuleEnabled(name,true)
            FS.modules.Profiles:PersistCurrent()
        end
    end
    return true,nil,reload
end
function C:ValidateConflict(row,choice,review,modules)
    return processConflict(self,row,choice,review,true,modules)
end
function C:ApplyConflict(row,choice,review)
    return processConflict(self,row,choice,review,false)
end
