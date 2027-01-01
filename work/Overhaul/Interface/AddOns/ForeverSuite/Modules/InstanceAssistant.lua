local _,FS=...
local A={view="Raid & Dungeon Assistant"}
FS.InstanceAssistant=A
local T,E,G=FS.Tools,FS.Extensions,FS.modules.GearAdvisor

local function instance()
    local name,kind,difficulty,_,_,_,_,map=T:Call(GetInstanceInfo)
    if T:Text(name)=="" or (kind~="party" and kind~="raid") then return end
    return name,kind.."|"..name.."|"..tostring(map or 0).."|"..tostring(difficulty or 0)
end

local function quests(name,rows)
    if not FS:IsModuleEnabled("Quests") then return end
    local Q=FS.modules.Quests
    local log,_,available=Q:ReadLog()
    if not available then return end
    local map=T:Call(C_Map and C_Map.GetBestMapForUnit,"player")
    local locations=map and T:Call(C_QuestLog and C_QuestLog.GetQuestsOnMap,map)
    local here={}
    if type(locations)=="table" then
        for _,p in ipairs(locations) do
            if FS.HUD:Safe(p) and type(p)=="table" and T:Number(p.questID) then here[p.questID]=true end
        end
    end
    local count,key=0,name:lower()
    for _,q in ipairs(log) do
        if not q.complete and (here[q.id] or q.section:lower()==key or q.text:lower():find(key,1,true)
            or (map and q.id and T:Call(C_QuestLog and C_QuestLog.GetNextWaypoint,q.id)==map)) then
            count=count+1
            rows[#rows+1]={id="quest:"..(q.id or q.index),text="Quest  |  "..q.title,quest=q,
                detailLine=#q.objectives>0 and table.concat(q.objectives," / ") or q.title}
        end
    end
    return count
end

local function buffs(rows)
    local B=FS.modules.Buffs
    if not FS:IsModuleEnabled("Buffs") then return end
    local reminders=B:Data().reminders
    if not next(reminders) then return nil,"No reminders configured" end
    if not (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex or UnitBuff)
        or (C_Secrets and C_Secrets.ShouldAurasBeSecret and T:Call(C_Secrets.ShouldAurasBeSecret)~=false) then return end
    local present={}
    for i=1,40 do
        local aura=B:Aura("player",i,"HELPFUL")
        if not aura then break end
        if type(aura)~="table" or not T:Number(aura.spellId) then return end
        present[aura.spellId]=true
    end
    local missing=B:MissingReminders(reminders,present)
    table.sort(missing)
    for i,label in ipairs(missing) do rows[#rows+1]={id="buff:"..i,text="Missing buff  |  "..label} end
    return #missing
end

local function wishlist(name,rows,pending)
    local count,key=0,name:lower()
    for id,goal in pairs(E:Data().wishlist) do
        if not goal.acquired and goal.instance:lower()==key then
            count=count+1
            local item,link
            if pending then
                item,link=T:Call(C_Item and C_Item.GetItemInfo,goal.item)
                if T:Text(item)=="" then pending[goal.item]=true end
            end
            local boss=goal.boss~="" and goal.boss or name
            rows[#rows+1]={id="wish:"..id,goal=id,link=link,
                text="Wishlist  |  "..boss.."  |  "..(T:Text(item)~="" and item or "Item "..goal.item)}
        end
    end
    return count
end
local function summary(name,items,partial,reason,pending)
    local rows,parts={},{name}
    local function add(label,n)
        if n~=nil then parts[#parts+1]=label.." "..n end
    end
    if FS:IsModuleEnabled("Gear") then
        local gear=FS.modules.Gear:Snapshot()
        local limit=E:PreparationTargets(name).durability
        local value=gear.lowest and math.floor(gear.lowest).."%" or "Unknown"
        local warning=gear.lowest and (gear.lowest<limit or gear.broken>0)
        rows[#rows+1]={id="gear",text=(warning and "Repair recommended" or "Lowest durability").."  |  "..value,
            detailLine="Durability goal "..limit.."%  |  "..gear.broken.." broken"}
        add(warning and "Repair" or "Durability",value)
    end
    local missing,why=buffs(rows)
    if not missing and FS:IsModuleEnabled("Buffs") then
        rows[#rows+1]={id="buffs",text="Buffs  |  "..(why or "Aura data unavailable")}
    end
    add("Missing buffs",missing)
    local count=quests(name,rows)
    if not count and FS:IsModuleEnabled("Quests") then rows[#rows+1]={id="quests",text="Quest log unavailable"} end
    add("Quests",count)
    add("Wishlist",wishlist(name,rows,pending))
    if items then
        add("Upgrades",partial and (#items>0 and #items.."+" or "pending") or reason and #items==0 and "?" or #items)
        for _,item in ipairs(items) do
            rows[#rows+1]={id="upgrade:"..item.id,text="Upgrade  |  "..item.text,link=item.link,upgrade=item,
                detailLine=item.sources[1].label..(item.warning and "  |  "..item.warning or "")}
        end
        if reason then rows[#rows+1]={id="sources",text=reason} end
    end
    return rows,table.concat(parts,"  |  ")
end

function A:Report(w)
    local labels={"Open","Refresh","Preparation",w:Data().entrySummary and "On entry: On" or "On entry: Off"}
    local name=instance()
    if InCombatLockdown() then return {},labels,FS.Text.leaveCombat end
    if not name then return {},labels,"Enter a raid or dungeon for an overview. On entry sends one line to your own chat." end
    local items,pending,more,reason=nil,{}
    if FS:IsModuleEnabled("GearAdvisor") then
        local requests
        items,requests,more,reason=G:InstanceUpgrades(name)
        -- The planner owns its pending set across scans. The instance
        -- summary adds independent wishlist requests, including off-level IDs.
        for id in pairs(requests) do pending[id]=true end
        if more and w.window and w.window:IsShown() then G:QueuePlannerRefresh(w) end
    end
    w.plannerPending=pending
    local rows,status=summary(name,items,more or next(pending),reason,pending)
    return rows,labels,status
end
function A:Action(w,action,r)
    if action==4 then
        local d=w:Data()
        d.entrySummary=not d.entrySummary
        self.job=nil
    elseif action==3 then
        local name=instance()
        w.prepActivity=name and E:Data().preparation[name] and name or nil
        w:Choose("Dungeon preparation")
        if name and not w.prepActivity then w.window.input:SetText(name:sub(1,32)) end
    elseif action==2 then
        G.plannerItemCache=nil
    elseif action==1 and r then
        if r.quest then FS.modules.Quests:OnSelect(r.quest)
        elseif r.goal then w:FocusWishlistGoal(r.goal)
        elseif r.upgrade then G:EditPick(r.upgrade.slot,r.upgrade.id)
        elseif r.id=="gear" then FS:ConfigureModule("Gear")
        elseif r.id=="sources" then w:Choose("Gear Planner")
        elseif r.id=="quests" then FS.modules.Quests:ShowWindow()
        else FS.modules.Buffs:ShowWindow() end
    end
end

-- Coalesce world and area events. Jobs own their cache so an open Gear
-- Planner never loses its pending requests to the background entry check.
local function visible(w)
    return w.window and w.window:IsShown() and w:Data().view==A.view
end
local function run()
    local w=FS.modules.Workbench
    local job=A.job
    A.queued=nil
    if not job or not FS:IsModuleEnabled(w.name) or not w:Data().entrySummary then A.job=nil; return end
    if InCombatLockdown() then job.waiting=true; return end
    local name,key=instance()
    if key~=job.key then A.job=nil; return end
    local items,pending,more,reason
    if FS:IsModuleEnabled("GearAdvisor") then
        items,pending,more,reason=G:InstanceUpgrades(name,job.cache)
        if (more or next(pending)) and job.attempt<3 then
            job.attempt=job.attempt+1
            for id in pairs(pending) do job.cache[id]=nil end
            A.queued=true; C_Timer.After(.65,run)
            return
        end
    end
    A.job=nil
    local _,text=summary(name,items,more or pending and next(pending),reason)
    FS:Print(text.."  |  /fs assistant")
end
function A:Event(w,event,login,reload)
    if event=="PLAYER_REGEN_ENABLED" then
        if self.job and self.job.waiting then self.job.waiting=nil; run() end
        if visible(w) then w:Refresh() end
        return
    end
    if not w:Data().entrySummary and not visible(w) then self.job=nil; self.key=nil; return end
    local _,key=instance()
    local loading=event=="PLAYER_ENTERING_WORLD" and (login or reload)
    if loading then self.job=nil end
    if key==self.key then return end
    self.key=key; self.job=nil
    if visible(w) then w.selected=nil; w.page=1; G.plannerItemCache=nil; w:Refresh() end
    if not key or not w:Data().entrySummary or loading then return end
    self.job={key=key,cache={},attempt=1}
    if not self.queued then self.queued=true; C_Timer.After(.8,run) end
end
