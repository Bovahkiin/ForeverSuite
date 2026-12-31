local _,FS=...
local G,T,E,M=FS.modules.GearAdvisor,FS.Tools,FS.Extensions,FS.modules.Map
local F={}
FS.Farming=F

-- Loot Feed already observes instance changes and actual money drops.
-- Keep totals, never a second history of individual loot events.
function F:Stop()
    self.live=nil
    if self.owner and FS.Hub:Writable() then self.owner.farmCurrent=nil end
    self.owner=nil
end
function F:Zone(name,kind,difficulty)
    if FS.databaseReadOnly then self.live=nil;self.owner=nil;return end
    local record=G:PersonalRecord(true)
    self.live=nil
    self.owner=record
    if not record then return end
    if kind~="party" and kind~="raid" then self:Stop(); return end
    if name=="" then return end
    local key=name:lower()
    local current=key.."|"..tostring(difficulty or 0)
    if type(record.farm)~="table" then record.farm={} end
    local farm=record.farm
    if type(farm[key])~="table" then
        local count,oldest,stamp=0,nil,math.huge
        for k,r in pairs(farm) do
            count=count+1
            local when=type(r)=="table" and tonumber(r.last) or 0
            if when<stamp then oldest,stamp=k,when end
        end
        if count>=100 and oldest then farm[oldest]=nil end
        farm[key]={visits=0,gold=0}
    end
    self.live=farm[key]
    local entered=record.farmCurrent~=current or (self.live.kind and self.live.kind~=kind)
    FS.DungeonProgress:Zone(self.live,name,kind,entered)
    self.live.kind=kind
    if entered then self.live.visits=(tonumber(self.live.visits) or 0)+1 end
    self.live.last=T:Call(time) or 0
    record.farmCurrent=current
end
function F:Money(amount)
    if self.live and FS.Hub:Writable() and T:Number(amount) and amount>0 then
        self.live.gold=(tonumber(self.live.gold) or 0)+amount
    end
end

local function valid(p)
    return type(p)=="table" and T:Number(p.map) and p.map>0 and p.map%1==0 and
        T:Number(p.x) and p.x>=0 and p.x<=1 and T:Number(p.y) and p.y>=0 and p.y<=1
end
local function saved(name)
    local record=G:PersonalRecord(false)
    local key=name:lower()
    local p=record and type(record.entrances)=="table" and record.entrances[key]
    if valid(p) then return p end
    for _,pin in ipairs(M:Data().pins) do
        if valid(pin) and T:Text(pin.name):lower()==key then return pin end
    end
end
-- Called only on an explicit Navigate click. The journal only knows discovered entrances.
function F:Entrance(name)
    local p=saved(name)
    if p then return p end
    local journal=_G.C_EncounterJournal
    local lookup=journal and journal.GetDungeonEntrancesForMap
    if not lookup or not C_Map then return end
    local key=name:lower()
    local function onMap(map)
        local entries=T:Call(lookup,map)
        if type(entries)~="table" then return end
        for _,info in ipairs(entries) do
            if T:Text(info.name):lower()==key and info.position then
                local x,y=T:Call(info.position.GetXY,info.position)
                local point={name=name,map=map,x=x,y=y}
                if valid(point) then return point end
            end
        end
    end
    local here=T:Call(C_Map.GetBestMapForUnit,"player")
    if here then p=onMap(here); if p then return p end end
    local zones=T:Call(C_Map.GetMapChildrenInfo,947,3,true)
    if type(zones)~="table" or #zones==0 then zones=T:Call(C_Map.GetMapChildrenInfo,946,3,true) end
    if type(zones)=="table" then
        for _,zone in ipairs(zones) do
            if zone.mapID~=here then p=onMap(zone.mapID); if p then return p end end
        end
    end
end
function F:EditEntrance(name,navigate)
    local record=G:PersonalRecord(true)
    if not record then return end
    local map,x,y=M:Position()
    local p=saved(name)
    if p then map,x,y=p.map,p.x,p.y end
    E:Form((navigate and "Entrance unknown  |  " or "Set entrance  |  ")..name,{
        {label="Map ID (clear to remove your override)",value=map,limit=6},
        {label="X (0–100)",value=x and ("%.3f"):format(x*100),limit=8},
        {label="Y (0–100)",value=y and ("%.3f"):format(y*100),limit=8},
    },function(raw,a,b)
        if not FS.Hub:Writable() then return false end
        local key=name:lower()
        if type(record.entrances)~="table" then record.entrances={} end
        if raw=="" then record.entrances[key]=nil; return true end
        local pin={name=name,map=tonumber(raw),x=(tonumber(a) or -1)/100,y=(tonumber(b) or -1)/100}
        if not valid(pin) or (C_Map and C_Map.GetMapInfo and not T:Call(C_Map.GetMapInfo,pin.map)) then
            return false,"Enter a valid map ID and coordinates between 0 and 100."
        end
        record.entrances[key]=pin
        if navigate then M:SetNavigation(pin) end
        return true
    end)
end

local function lockouts()
    local count=T:Call(GetNumSavedInstances)
    if not T:Number(count) or not GetSavedInstanceInfo then return end
    local locks={}
    for i=1,count do
        local name,_,reset,_,locked,_,_,_,_,mode=T:Call(GetSavedInstanceInfo,i)
        if locked and T:Text(name)~="" then
            local key=name:lower()
            local label=T:Text(mode)~="" and mode or "Saved"
            if T:Number(reset) then label=label.." ("..math.ceil(reset/60).." min)" end
            locks[key]=(locks[key] and locks[key]..", " or "")..label
        end
    end
    return locks
end
function G:InstanceUpgrades(name,scan)
    local rows,level={},T:Call(UnitLevel,"player")
    if not T:Number(level) or level<1 then return rows,{},false,"Player level unavailable." end
    local items,pending,build,more=self:PlannerRows(level,"",name:lower(),scan)
    for _,item in ipairs(items) do
        local comp=not item.equipped and G:Compare(item.link)
        if comp and comp.upgrade then
            item.slot=comp.slot
            item.text=("%s  |  %s  |  +%.1f"):format(item.slotName,item.name,comp.delta)
            item.warning=G:SetWarning(comp)
            item.detailLine=item.warning or item.sources[1].label
            rows[#rows+1]=item
        end
    end
    return rows,pending,more,not build and "Using local sources only." or nil
end
local function upgrades(w)
    local rows,pending,more,note=G:InstanceUpgrades(w.farmInstance)
    local labels={"Pin to BiS","Track item","Details","Back"}
    w.plannerPending=pending
    if more and w.window and w.window:IsShown() then G:QueuePlannerRefresh(w) end
    return rows,labels,w.farmInstance..(note and "  |  "..note or "").."  |  "..((more or next(pending)) and "Loading gear…" or
        "Top drops above your Gear Advisor threshold, compared with equipped gear before caps and effects.")
end

function F:Report(w)
    w.plannerPending={}
    if InCombatLockdown() or not FS:IsModuleEnabled(G.name) then return {},{},"Enable Gear Advisor and open this tool outside combat." end
    if w.farmInstance then return upgrades(w) end
    local extras,d=E:Data(),G:Plans(false)
    local wanted,rows,seen={},{},{}
    for _,goal in pairs(extras.wishlist) do
        if not goal.acquired then
            local targets=wanted[goal.item] or {}
            targets[#targets+1]=goal
            wanted[goal.item]=targets
        end
    end
    if d then
        for slot,id in pairs(d[d.current]) do
            if T:Number(id) and T:Call(GetInventoryItemID,"player",slot)~=id then wanted[id]=wanted[id] or {} end
        end
    end
    local labels={"Details","Navigate","Set entrance","Upgrades"}
    if not next(wanted) then return rows,labels,"Add an item to Gear Wishlist or pin a target in Best in slot." end
    local catalog,locks,record=G:LoadGearCatalog(),lockouts(),G:PersonalRecord(false)
    local observed={}
    for _,drop in pairs(extras.encounterLoot) do
        if type(drop)=="table" and type(drop.items)=="table" then
            for id in pairs(drop.items) do
                if wanted[id] then
                    local sources=observed[id] or {}
                    sources[#sources+1]=drop
                    observed[id]=sources
                end
            end
        end
    end
    local unknown=0
    for id,targets in pairs(wanted) do
        local entry=catalog and catalog.items[id]
        local found,instances=false,{}
        local item,loading=G:Item(id)
        if loading then w.plannerPending[id]=true end
        local label=item and item.name or T:Text(T:Call(C_Item and C_Item.GetItemInfo,id))
        if label=="" then label="Item "..id end
        local function add(name,boss)
            if T:Text(name)=="" then return end
            boss=T:Text(boss)
            local key=name:lower()
            local uid=id.."|"..key.."|"..boss:lower()
            if seen[uid] or (boss=="" and instances[key]) then return end
            seen[uid],instances[key],found=true,true,true
            local history=record and type(record.farm)=="table" and record.farm[key]
            local visits=type(history)=="table" and tonumber(history.visits) or 0
            local gold=type(history)=="table" and tonumber(history.gold) or 0
            local lock=locks and locks[key] or (locks and "No saved lockout reported" or "Lockout data unavailable")
            local source=name..(boss~="" and " / "..boss or "")
            rows[#rows+1]={id=uid,instance=name,boss=boss,link=item and item.link,
                text=source.."  |  "..label,detailLine=lock.."  |  "..visits.." visits  |  "..FS.modules.Vendor:Money(gold).." looted"}
        end
        if entry then
            for _,index in ipairs(entry[3]) do
                local source=catalog.sources[index]
                if source[1]=="Boss" then add(source[2],source[3]) end
            end
        end
        if observed[id] then
            for _,drop in ipairs(observed[id]) do add(drop.instance,drop.boss) end
        end
        for _,goal in ipairs(targets) do add(goal.instance,goal.boss) end
        if not found then unknown=unknown+1 end
    end
    table.sort(rows,function(a,b) return a.text<b.text end)
    return rows,labels,"Wishlist and active BiS targets  |  "..unknown.." without a known boss. Visits and money use Loot Feed run tracking."
end
function F:Action(w,action,r)
    if not E:Allowed() or not FS:IsModuleEnabled(G.name) then return end
    if action==4 then
        if w.farmInstance then w.farmInstance=nil
        elseif r then w.farmInstance=r.instance else return end
        w.selected=nil; w.page=1; G.plannerItemCache=nil
        if w.window then w.window.search:SetText("") end
    elseif not r then return
    elseif w.farmInstance then
        local source=r.sources[1]
        if action==1 then G:EditPick(r.slot,r.id)
        elseif action==2 then w:WishlistForm(source.instance,source.boss,r.id)
        elseif action==3 then
            local lines={}
            for _,s in ipairs(r.sources) do lines[#lines+1]=s.label end
            if r.warning then lines[#lines+1]=r.warning end
            E:TextDialog(r.text,table.concat(lines,"\n"),true)
        end
    elseif action==1 then
        local p=saved(r.instance)
        local hint=p and ("Map %d  |  %.2f, %.2f"):format(p.map,p.x*100,p.y*100) or "Navigate checks discovered entrances. You can also save your own coordinates."
        E:TextDialog(r.text,r.detailLine.."\n"..hint.."\nVisits count entries, including unfinished runs. A saved instance does not identify which bosses remain.",true)
    elseif action==2 then
        if not FS:IsModuleEnabled("Map") or not M:Data().navigation then
            E:TextDialog(r.instance,"Enable Map and waypoint navigation first.",true)
            return
        end
        local pin=self:Entrance(r.instance)
        if pin then M:SetNavigation(pin) else self:EditEntrance(r.instance,true) end
    elseif action==3 then self:EditEntrance(r.instance) end
end
