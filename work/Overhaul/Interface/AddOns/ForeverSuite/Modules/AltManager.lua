local _,FS=...
local A,T={},FS.Tools
FS.Alts=A

local function whole(n)
    return T:Number(n) and n>=0 and n%1==0
end
local function clock()
    local now=T:Call(time)
    if whole(now) and now>0 then return now end
end
local function current(create)
    if FS.databaseReadOnly or not FS.Hub:Writable() or InCombatLockdown() then return end
    return FS.modules.GearAdvisor:PersonalRecord(create)
end

-- The guide belongs to this character. The Hub keeps only confirmed counts,
-- never quest IDs, quest titles, map offers or a guessed number left to do.
local function recordTurnIns(record,field,history,key,now)
    if type(history)~="table" or key=="unknown" or history.reset~=key or type(history.done)~="table" then return end
    local count=0
    for id,title in pairs(history.done) do
        if not whole(id) or id==0 or type(title)~="string" then return end
        count=count+1
    end
    if count==0 then return end
    local old=record[field]
    if type(old)=="table" and old.reset==key and old.count==count and whole(old.time) and old.time>0 and old.time<=now then return end
    record[field]={reset=key,count=count,time=now}
end
function A:RecordActivities(record)
    local db=_G.ForeverSuiteGuideDB
    local now=clock()
    if not now or type(db)~="table" or FS.databaseReadOnly or not FS.Hub:Writable() or InCombatLockdown() then return end
    -- Current GuideDB is unversioned. Never infer progress from an unsupported schema.
    if FS.Guide.readOnly or db.readOnly or (db.schemaVersion~=nil and db.schemaVersion~=0) then return end
    record=record or current(false)
    if not record then return end
    if db.dailyHistory then recordTurnIns(record,"dailyTurnIns",db.dailyHistory,FS.Guide:DailyResetKey(),now) end
    if db.weeklyHistory then recordTurnIns(record,"weeklyTurnIns",db.weeklyHistory,FS.Guide:WeeklyResetKey(),now) end
end

-- Keep independent dates. A failed read must not make an older value look new.
function A:Vitals(record)
    local now=clock()
    if not now or FS.databaseReadOnly or not FS.Hub:Writable() then return end
    self:RecordActivities(record)
    local money=T:Call(GetMoney)
    if whole(money) then record.wallet={copper=money,time=now} end
    local maximum=T:Call(UnitXPMax,"player")
    if whole(maximum) and maximum>0 and type(GetXPExhaustion)=="function" then
        local ok,value=pcall(GetXPExhaustion)
        if ok and FS.HUD:Safe(value) and (value==nil or whole(value)) then
            record.rest={xp=value or 0,maximum=maximum,time=now}
        end
    end
end

function A:Lockouts(record,confirmed)
    local now=clock()
    if not record or not now or InCombatLockdown() or FS.databaseReadOnly or not FS.Hub:Writable() then return end
    local count=T:Call(GetNumSavedInstances)
    if not whole(count) or count>500 or (count==0 and not confirmed and _G.RequestRaidInfo) then return end
    local items={}
    for i=1,count do
        local name,_,reset,_,locked,_,_,_,_,mode=T:Call(GetSavedInstanceInfo,i)
        if T:Text(name)=="" or type(locked)~="boolean" or (locked and not whole(reset)) then return end
        if locked and reset>0 then
            items[#items+1]={name=name,mode=T:Text(mode),expires=now+reset}
        end
    end
    table.sort(items,function(a,b) return a.expires<b.expires end)
    record.lockouts={items=items,time=now}
    return true
end
function A:RefreshCurrent()
    local record=current(false)
    if not record then return end
    self:Vitals(record)
    self:Lockouts(record)
    T:Call(_G.RequestRaidInfo)
end
function A:InstanceUpdate(w)
    if self:Lockouts(current(false),true) and w.window and w.window:IsShown() and w:Data().view=="Alt Tracker" then
        w:Refresh()
    end
end

-- Only personal storage, while readable at the banker. Never mix in shared tabs.
function A:ReadBank(bank)
    local now=clock()
    if not now or not bank.open or bank.guildOpen or bank:Data().account or not FS:IsModuleEnabled("Bank")
        or InCombatLockdown() or not C_Container or not C_Container.GetContainerItemInfo then return end
    local ids,invalid=bank:BagIDs()
    if invalid or #ids==0 then return end
    local counts,seen={},{}
    for i,bag in ipairs(ids) do
        local slots=T:Call(C_Container.GetContainerNumSlots,bag)
        if seen[bag] or not whole(slots) or slots>500 or (slots==0 and (i==1 or ids[1]~=(BANK_CONTAINER or -1))) then return end
        seen[bag]=true
        for slot=1,slots do
            local ok,item=pcall(C_Container.GetContainerItemInfo,bag,slot)
            if not ok or not FS.HUD:Safe(item) then return end
            if item~=nil then
                if type(item)~="table" then return end
                local id,n=item.itemID,item.stackCount
                if not whole(id) or id==0 or not whole(n) or n==0 then return end
                counts[id]=(counts[id] or 0)+n
            end
        end
    end
    local record=current(true)
    if record then record.bank={counts=counts,time=now} end
end
function A:QueueBank(bank)
    if self.bankPending or bank:Data().account or InCombatLockdown() or FS.databaseReadOnly or not FS.Hub:Writable() then return end
    self.bankPending=true
    C_Timer.After(0.25,function()
        A.bankPending=nil
        A:ReadBank(bank)
    end)
end

local function coins(n)
    return ("%dg %ds %dc"):format(math.floor(n/10000),math.floor(n/100)%100,n%100)
end
local function activity(label,snapshot,key,parts,details,account,stamp)
    if type(snapshot)=="table" and type(key)=="string" and key~="unknown" and snapshot.reset==key
        and whole(snapshot.count) and snapshot.count>0 and whole(snapshot.time) and snapshot.time>0
        and account.now and snapshot.time<=account.now then
        parts[#parts+1]=label.." "..snapshot.count
        details[#details+1]=label.." turn-ins | "..snapshot.count.." confirmed | "..stamp(snapshot.time)
    else
        details[#details+1]=label.." turn-ins | unknown for this reset"
    end
end
function A:Overview(record,parts,details,account,stamp)
    activity("Daily",record.dailyTurnIns,account.daily,parts,details,account,stamp)
    activity("Weekly",record.weeklyTurnIns,account.weekly,parts,details,account,stamp)
    local wallet,rest,locks,bank=record.wallet,record.rest,record.lockouts,record.bank
    if type(wallet)=="table" and whole(wallet.copper) then
        parts[#parts+1]=wallet.copper>=10000 and math.floor(wallet.copper/10000).."g"
            or wallet.copper>=100 and math.floor(wallet.copper/100).."s" or wallet.copper.."c"
        account.gold=account.gold+wallet.copper
        account.known=account.known+1
        details[#details+1]="Gold | "..coins(wallet.copper).." | "..stamp(wallet.time)
    else details[#details+1]="Gold | not recorded" end
    if type(rest)=="table" and whole(rest.xp) and whole(rest.maximum) and rest.maximum>0 then
        local percent=("%.0f%%"):format(100*rest.xp/rest.maximum)
        parts[#parts+1]="Rest "..percent
        details[#details+1]="Rested XP | "..rest.xp.." ("..percent.." of a level) | "..stamp(rest.time)
    else details[#details+1]="Rested XP | not recorded" end
    if type(bank)=="table" and type(bank.counts)=="table" then
        local total=0
        for _,n in pairs(bank.counts) do if whole(n) then total=total+n end end
        parts[#parts+1]="Bank "..total
        details[#details+1]="Personal bank | "..total.." items | "..stamp(bank.time)
    else details[#details+1]="Personal bank | not recorded" end
    if type(locks)=="table" and type(locks.items)=="table" and account.now then
        local start=#details+1
        details[start]="Lockouts | "..stamp(locks.time)
        for _,entry in ipairs(locks.items) do
            if type(entry)=="table" and whole(entry.expires) and entry.expires>account.now and T:Text(entry.name)~="" then
                local mode=T:Text(entry.mode)
                details[#details+1]=entry.name..(mode~="" and " ("..mode..")" or "").." | resets "..stamp(entry.expires)
            end
        end
        local n=#details-start
        parts[#parts+1]="Locks "..n
        if n==0 then details[start]="No active lockouts | "..stamp(locks.time) end
    else details[#details+1]="Lockouts | not recorded" end
end
function A:Account()
    return {now=clock(),gold=0,known=0,daily=FS.Guide:DailyResetKey(),weekly=FS.Guide:WeeklyResetKey()}
end
function A:Status(account,total)
    return ("Saved gold (%d/%d) | %s. "):format(account.known,total,account.known>0 and coins(account.gold) or "unknown")
end
function A:Report(record,lines,stamp)
    self:Overview(record,{},lines,self:Account(),stamp)
    local bank=record.bank
    if type(bank)~="table" or type(bank.counts)~="table" then return end
    local items={}
    for id,n in pairs(bank.counts) do
        if whole(id) and whole(n) then
            local name=T:Text(T:Call(C_Item and C_Item.GetItemInfo,id))
            items[#items+1]=(name~="" and name or "Item").." #"..id.." x"..n
        end
    end
    table.sort(items)
    if #items>0 then lines[#lines+1]="Personal bank stock" end
    for _,item in ipairs(items) do lines[#lines+1]=item end
end
