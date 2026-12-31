local _,FS=...
local T,B,V,G=FS.Tools,FS.modules.Bags,FS.modules.Vendor,FS.modules.GearAdvisor
local I={view="Inventory Intelligence"}
FS.InventoryReview=I

local function now()
    local t=T:Call(GetServerTime or time)
    if T:Number(t) and t>0 then return t end
end
local function active(w)
    return w.window and w.window:IsShown() and w:Data().view==I.view
end
function I:Invalidate()
    local w=FS.modules.Workbench
    if w.inventory and active(w) then
        w.inventory=nil; w.inventoryStale=true
        w.rows={}; w.selected=nil; w.page=1
        w.status="Inventory changed. Refresh for a new snapshot."
        if not InCombatLockdown() then w:Render() end
    end
end
-- Track item IDs, never a list of bag contents or individual equip events.
-- A single equipped copy resets the observation for all variants of that ID.
function I:Equipped(slot)
    if self.watch and not FS.databaseReadOnly and FS.Hub:Writable() and T:Number(slot) then
        local id=T:Call(GetInventoryItemID,"player",slot)
        if T:Number(id) then self.watch[id]=nil end
    end
    self:Invalidate()
end
function I:Resume()
    local record=G:PersonalRecord(false)
    self.watch=record and type(record.spareSince)=="table" and record.spareSince or nil
    if self.watch and not FS.databaseReadOnly and FS.Hub:Writable() then
        for slot=1,19 do
            local id=T:Call(GetInventoryItemID,"player",slot)
            if T:Number(id) then self.watch[id]=nil end
        end
    end
end

local function reserved(item,pinned)
    if FS.db.bags.favorites[item.id] then return "Favorite" end
    if pinned[item.id] then return "Planned or wishlisted" end
    local why,reserve=V:Protection(item)
    if why then return why end
    if reserve>0 then return "Stock reserve" end
end
local function plans()
    local ids={}
    local d=G:Plans(false)
    if d then
        for _,set in ipairs({d.A,d.B}) do for _,id in pairs(set) do ids[id]=true end end
    end
    for _,goal in pairs(FS.Extensions:Data().wishlist) do
        if not goal.acquired then ids[goal.item]=true end
    end
    return ids
end
local function value(item,count)
    local feed=FS.modules.LootFeed
    local price,source,age
    if item.bound==false then
        price,source,age=feed:ItemValue(item)
    elseif feed:Data().prices=="Automatic" or feed:Data().prices=="Vendor" then
        price,source,age=item.price,"Vendor","Unit sell value"
    end
    if not T:Number(price) or price<=0 or price*count>100000000000 then return end
    if source=="Vendor" and item.noValue then return end
    return price*count,source.."  |  "..V:Money(price).." each  |  "..T:Text(age),source
end

local order={Space=1,Copies=2,Gear=3,Materials=4}
local function add(report,group,kind,title,detail,rank)
    local item=group.item
    local where=table.concat(group.slots,", ")
    report.rows[#report.rows+1]={id=kind.."/"..group.key,kind=kind,rank=rank or 0,
        text=title.."  |  "..item.name,link=item.link,item=item.id,name=item.name,
        detailLine=detail,locations=where,protection=group.protection}
end
function I:Scan()
    if InCombatLockdown() or V.busy or V.pending or not FS:IsModuleEnabled("Bags") then return end
    local ok,items,_,unknown=pcall(V.Snapshot,V,true)
    if not ok then return end
    local groups,pinned,worn={},plans(),{}
    local report={rows={},saved=0,unknown=unknown,duplicates=0,gear=0,materials=0}
    local stamp=now()
    local record=stamp and not FS.databaseReadOnly and G:PersonalRecord(true)
    local previous=record and type(record.spareSince)=="table" and record.spareSince or {}
    local watch={}
    for slot=1,19 do
        local id=T:Call(GetInventoryItemID,"player",slot)
        if T:Number(id) then worn[id]=true end
    end
    for _,item in ipairs(items) do
        if item.pending or item.locked or T:Text(item.link)=="" then report.unknown=report.unknown+1
        else
            local key=item.id.."|"..(item.bagLink or item.link).."|"..tostring(item.bound)
            local g=groups[key]
            if not g then
                g={key=key,item=item,count=0,slots={},partial=0,units=0}
                groups[key]=g
            end
            g.count=g.count+item.count
            g.slots[#g.slots+1]=item.bag..":"..item.slot.." (x"..item.count..")"
            if item.quest or item.inSet or item.refundable or item.lootable then g.protection=reserved(item,pinned) end
            if T:Number(item.maxStack) and item.maxStack>1 and item.maxStack==g.item.maxStack
                and item.count<item.maxStack and item.bagLink and item.bound~=nil then
                g.partial=g.partial+1; g.units=g.units+item.count
            end
        end
    end
    for _,group in pairs(groups) do
        local item=group.item
        local id=item.id
        local category=B:Category(item,true)
        group.protection=group.protection or reserved(item,pinned)
        if group.partial>1 then
            local slots=group.partial-math.ceil(group.units/item.maxStack)
            if slots>0 then
                report.saved=report.saved+slots
                add(report,group,"Space","Space  |  +"..slots..(slots==1 and " slot" or " slots"),
                    group.units.." units in "..group.partial.." partial stacks. Stack size "..item.maxStack..".",slots)
            end
        end
        if item.maxStack==1 and #group.slots>1 then
            report.duplicates=report.duplicates+1
            add(report,group,"Copies","Copies  |  x"..#group.slots,
                group.protection or "Matching non-stackable items. Check any use for extra copies.",#group.slots)
        end
        if (item.classID==2 or item.classID==4) and not worn[id] and not group.protection
            and T:Call(C_Item and C_Item.IsEquippableItem or IsEquippableItem,item.link) then
            local since=previous[id]
            if record then
                if not T:Number(since) or since<=0 or since>stamp then since=stamp end
                watch[id]=since
            end
            local days=record and math.floor((stamp-since)/86400)
            local comparison=FS:IsModuleEnabled("GearAdvisor") and G:Compare(item.link)
            local aged=days and days>=7
            if (comparison and comparison.delta<0) or (aged and (not comparison or comparison.delta==0)) then
                report.gear=report.gear+1
                local label=aged and "Not seen equipped for "..days.."d" or "Spare gear"
                local score=comparison and ("Gear Advisor %+.1f points."):format(comparison.delta) or "No score comparison."
                add(report,group,"Gear",label,score.." Check other builds, set bonuses and special effects.",days)
            end
        end
        if category=="Materials" and not item.quest then
            local total,detail,source=value(item,group.count)
            if total then
                report.materials=report.materials+1
                add(report,group,"Materials","Materials  |  "..source.." ~"..V:Money(total).."  (x"..group.count..")",detail,total)
            end
        end
    end
    if record then
        record.spareSince=watch
        self.watch=watch
    end
    table.sort(report.rows,function(a,b)
        if a.kind~=b.kind then return order[a.kind]<order[b.kind] end
        if a.rank~=b.rank then return a.rank>b.rank end
        return a.id<b.id
    end)
    return report
end

local filters={All="Space",Space="Copies",Copies="Gear",Gear="Materials",Materials="All"}
function I:Report(w)
    local mode=w.inventoryFilter or "All"
    local labels={"Details","Find in bags","Show: "..mode,"Refresh"}
    if not FS:IsModuleEnabled("Bags") then return {},{},"Enable Bags to review inventory." end
    if w.inventoryStale then return {},labels,"Inventory changed. Refresh for a new snapshot." end
    if InCombatLockdown() then return {},labels,FS.Text.leaveCombat end
    if not w.inventory and active(w) then w.inventory=self:Scan() end
    local report=w.inventory
    if not report then return {},labels,"Inventory unavailable. Refresh after any active transaction." end
    local rows=report.rows
    if mode~="All" then
        rows={}
        for _,r in ipairs(report.rows) do if r.kind==mode then rows[#rows+1]=r end end
    end
    return rows,labels,("Potential slots %d  |  Duplicate groups %d  |  Spare gear %d  |  Materials %d  |  Skipped %d"):format(
        report.saved,report.duplicates,report.gear,report.materials,report.unknown)
end
function I:FindInBags(id)
    if not B:Guard() or not FS:IsModuleEnabled("Bags") then return end
    local frame=B:CreateWindow()
    FS.db.bags.category="All"; FS.db.bags.viewMode="categories"
    B.page,B.selected,B.inspectOpen=1,nil,false
    B.search="#"..id; frame.search:SetText(B.search)
    B:ShowWindow(FS.window and FS.window:IsShown())
end
function I:Action(w,action,r)
    if action==3 or action==4 then
        w.selected=nil; w.page=1
        if action==3 then w.inventoryFilter=filters[w.inventoryFilter or "All"]
        else w.inventory=nil; w.inventoryStale=nil end
    elseif r and not w.inventoryStale then
        if action==1 then
            local lines={r.detailLine,"Bag and slot  |  "..r.locations}
            if r.protection and r.protection~=r.detailLine then lines[#lines+1]=r.protection end
            if r.kind=="Materials" then lines[#lines+1]="Estimated stack value. Market prices can change." end
            if r.kind=="Space" then lines[#lines+1]="Combine compatible partial stacks manually to recover space." end
            FS.Extensions:TextDialog(r.text,table.concat(lines,"\n\n"),true)
        elseif action==2 and B:Guard() and FS:IsModuleEnabled("Bags") then
            w.window:Hide()
            self:FindInBags(r.item)
        end
    end
end
