local _,FS=...
local G,T,E=FS.modules.GearAdvisor,FS.Tools,FS.Extensions
local names=FS.modules.Gear.slotNames
local ratings={"HitRating","ExpertiseRating","CritRating","HasteRating","DefenseRating"}
local function validID(id)
    return T:Number(id) and id>=1 and id<=100000000 and id%1==0
end
function G:PersonalRecord(create)
    local hub,key=FS.Hub,E:CharacterKey()
    if not key or (create and not hub:Writable()) then return end
    local record=hub:Characters()[key]
    if create and not record then hub:RecordIdentity(); record=hub:Characters()[key] end
    if type(record)=="table" then return record end
end
function G:Plans(create)
    local record=self:PersonalRecord(create)
    if not record then return end
    if type(record.bis)~="table" then
        if not create then return end
        record.bis={current="A",A={},B={},caps={}}
    end
    local d=record.bis
    if d.current~="A" and d.current~="B" or type(d.A)~="table" or type(d.B)~="table" or type(d.caps)~="table" then return end
    for _,plan in ipairs({d.A,d.B}) do
        for slot,id in pairs(plan) do
            if not names[slot] or slot==4 or slot>18 or not validID(id) then return end
        end
    end
    for _,cap in pairs(d.caps) do if not T:Number(cap) or cap<=0 then return end end
    return d
end

local function fits(item,slot)
    if not item or not G.slots[item.location] then return false end
    if item.location=="INVTYPE_2HWEAPON" then return slot==16 end
    if item.location=="INVTYPE_WEAPON" and slot==17 then return true end
    for _,s in ipairs(G.slots[item.location]) do if s==slot then return true end end
    return false
end

function G:SavePick(plan,slot,id)
    if not E:Allowed() or not FS:IsModuleEnabled(self.name) then return false end
    local d=self:Plans(true)
    if not d or (plan~="A" and plan~="B") or not names[slot] or slot==4 or slot>18 then return false end
    if not id then d[plan][slot]=nil; return true end
    if not validID(id) then return false,"Enter an item ID or link." end
    local item,loading=self:Item(id)
    if loading then return false,"Waiting for item data. Try Apply again." end
    if not fits(item,slot) then return false,"Choose a compatible equipment slot." end
    local other=({[11]=12,[12]=11,[13]=14,[14]=13,[16]=17,[17]=16})[slot]
    if other and d[plan][other]==id and T:Call(C_Item and C_Item.GetItemUniquenessByID,id) then
        return false,"This item is unique."
    end
    d[plan][slot]=id
    return true
end
function G:EditPick(slot,id)
    local d=self:Plans(true)
    if not d then return end
    local plan=d.current
    local target=slot
    if id and (slot==11 or slot==13) and d[plan][slot] and not d[plan][slot+1] then target=slot+1 end
    E:Form("Best in slot  |  Set "..plan.."  |  "..names[target],{
        {label="Item ID or link (clear to use equipped gear)",value=id or d[plan][target]},
        {label="Slot number (rings 11/12, trinkets 13/14, hands 16/17)",value=target,limit=2},
    },function(raw,n)
        raw=raw:match("^%s*(.-)%s*$")
        local value=tonumber(raw) or tonumber((raw:match("item:(%d+)")))
        if raw~="" and not value then return false,"Enter a numeric item ID or link." end
        return self:SavePick(plan,tonumber(n),value)
    end)
end

-- Compare the full gear totals. Applying a cap separately to every item
-- would overvalue the same last few points in multiple slots.
function G:Project(plan,caps,weights,readEffects)
    local out={items={},stats={},sets={},score=0,missing=0}
    for slot=1,18 do
        if slot~=4 and not (slot==17 and out.twoHand) then
            local pick=plan[slot]
            local link=not pick and T:Call(GetInventoryItemLink,"player",slot)
            local ref=pick or link or T:Call(GetInventoryItemID,"player",slot)
            if ref then
                local item,loading=self:Item(ref)
                if loading then
                    local id=pick or T:Call(GetInventoryItemID,"player",slot)
                    if validID(id) then out.pending=out.pending or {}; out.pending[id]=true end
                end
                if not item or (pick and not fits(item,slot)) then out.missing=out.missing+1
                else
                    out.items[slot]=item
                    if slot==16 and item.location=="INVTYPE_2HWEAPON" then out.twoHand=true end
                    local score,stats=self:Score(link or item.link,weights)
                    if score==nil or not stats then out.missing=out.missing+1
                    else
                        for _,s in ipairs(self.stats) do
                            out.stats[s[1]]=(out.stats[s[1]] or 0)+(stats[s[2]] or 0)
                        end
                    end
                    local sid=item.setID
                    if validID(sid) then
                        local set=out.sets[sid] or {count=0,effects={},active={}}
                        out.sets[sid]=set; set.count=set.count+1
                        if readEffects then self.ReadSetBonuses(set,not pick and slot or nil,item.link) end
                    end
                end
            end
        end
    end
    for stat,value in pairs(out.stats) do
        local limit=caps[stat]
        if T:Number(limit) and limit>0 then value=math.min(limit,value) end
        out.score=out.score+value*(weights[stat] or 0)
    end
    if out.missing>0 then out.score=nil end
    return out
end
local function total(set)
    if set.score then return ("%.1f"):format(set.score) end
    return ("pending (%d)"):format(set.missing)
end
function G:ComparePlans(d)
    local weights,scale=self:Weights()
    local a=self:Project(d.A,d.caps,weights,true)
    local b=self:Project(d.B,d.caps,weights,true)
    local worn=self:Project({},d.caps,weights,true)
    local lines={scale,"Equipped  "..total(worn).."   |   A  "..total(a).."   |   B  "..total(b)}
    if a.score and b.score then lines[#lines+1]=("B compared with A  %+.1f points"):format(b.score-a.score) end
    lines[#lines+1]="\nGear stats   |   Equipped / A / B"
    for _,s in ipairs(self.stats) do
        local key=s[1]
        local x,y,z=worn.stats[key] or 0,a.stats[key] or 0,b.stats[key] or 0
        if x~=0 or y~=0 or z~=0 or d.caps[key] then
            lines[#lines+1]=("%s   %g / %g / %g"):format(key,x,y,z)..(d.caps[key] and "   cap "..d.caps[key] or "")
        end
    end
    local ids={}
    for _,set in ipairs({worn,a,b}) do for id in pairs(set.sets) do ids[id]=true end end
    for id in pairs(ids) do
        local x,y,z=worn.sets[id] or {},a.sets[id] or {},b.sets[id] or {}
        lines[#lines+1]=("\n%s   %d / %d / %d pieces"):format(self.SetName(id),x.count or 0,y.count or 0,z.count or 0)
        for _,text in ipairs(x.active or {}) do lines[#lines+1]="Equipped  "..text end
        for n=1,18 do
            local text=(x.effects or {})[n] or (y.effects or {})[n] or (z.effects or {})[n]
            if text then
                local function active(set,plan)
                    if (set.count or 0)>=n then return "yes" end
                    return plan.missing>0 and "?" or "no"
                end
                lines[#lines+1]=active(x,worn).." / "..active(y,a).." / "..active(z,b).."   "..text
            end
        end
    end
    lines[#lines+1]="\nSet bonuses are shown separately when readable. Scores use gear stats only. Check proficiency, restrictions, gems and enchants in game."
    E:TextDialog("Compare full sets",table.concat(lines,"\n"),true)
end

function G:PlanReport(w)
    if w then w.plannerPending=nil end
    local d=self:Plans(true)
    if not d or InCombatLockdown() or not FS:IsModuleEnabled(self.name) then return {},{},"Open Gear Advisor outside combat with writable character data." end
    local rows,plan={},d[d.current]
    local weights=self:Weights()
    local result=self:Project(plan,d.caps,weights)
    if w then w.plannerPending=result.pending end
    for slot=1,18 do
        if slot~=4 then
            local item=result.items[slot]
            local label=item and item.name or plan[slot] and ("Item "..plan[slot]) or "Empty"
            if slot==17 and result.twoHand then label="Inactive with two-handed weapon" end
            rows[#rows+1]={id=slot,link=item and item.link,text=names[slot].."  |  "..label..
                (plan[slot] and "  [BiS]" or "  [Equipped]"),detailLine="Edit the item ID or paste an item link. A blank entry follows your equipment."}
        end
    end
    return rows,{"Edit slot","Switch A/B","Compare sets","Stat caps"},
        "Set "..d.current.."  |  "..total(result).." points. Unpinned slots follow equipped gear. Plans are private to this character."
end
function G:PlanAction(action,row)
    local d=self:Plans(true)
    if not d or not E:Allowed() then return end
    if action==1 and row then self:EditPick(row.id)
    elseif action==2 then d.current=d.current=="A" and "B" or "A"
    elseif action==3 then self:ComparePlans(d)
    elseif action==4 then
        local fields={}
        for i,k in ipairs(ratings) do fields[i]={label=k.." (gear rating points)",limit=6,value=d.caps[k]} end
        E:Form("Both sets  |  Leave blank for no cap",fields,function(...)
            local caps={}
            for i,key in ipairs(ratings) do
                local raw=select(i,...)
                if raw~="" then
                    local n=tonumber(raw)
                    if not T:Number(n) or n<=0 or n>100000 then return false,"Enter a positive rating or leave blank." end
                    caps[key]=n
                end
            end
            d.caps=caps; return true
        end)
    end
end
