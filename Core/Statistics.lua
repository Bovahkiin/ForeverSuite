local _,FS=...
local S={days=90,metrics={"online","xp","quests","items","money","bosses"}}
FS.Statistics=S
local DAY=86400
local function clock()
    local stamp=FS.Tools:Call(GetServerTime or time)
    if FS.Tools:Number(stamp) and stamp>0 then return math.floor(stamp) end
end

function S:Today()
    local stamp=clock()
    if stamp then return math.floor(stamp/DAY) end
end

local function valid(n)
    return FS.Tools:Number(n) and n>=0 and n%1==0
end

-- Activity is sparse. Trim the account once per day, never scan it on a
-- loot burst or while the player is fighting.
function S:Prune(today)
    local hub=FS.Hub
    if not today or not hub:Writable() or InCombatLockdown() then return end
    local characters=hub:Characters()
    if self.trimmed==characters and self.trimDay==today then return end
    for _,record in pairs(characters) do
        if type(record)=="table" and type(record.activity)=="table" then
            for day,totals in pairs(record.activity) do
                if not valid(day) or day<=today-self.days or type(totals)~="table" then
                    record.activity[day]=nil
                end
            end
        end
    end
    self.trimmed=characters; self.trimDay=today
end

local function add(record,day,metric,amount)
    if type(record.activity)~="table" then record.activity={} end
    local totals=record.activity[day]
    if type(totals)~="table" then totals={}; record.activity[day]=totals end
    local current=valid(totals[metric]) and totals[metric] or 0
    if valid(current+amount) then totals[metric]=current+amount end
end

local function owner()
    local hub=FS.Hub
    if not hub:Writable() then return end
    local key=FS.Extensions:CharacterKey()
    if not key then return end
    local characters=hub:Characters()
    if type(characters[key])~="table" then hub:RecordIdentity() end
    if type(characters[key])=="table" then return characters[key],key end
end

function S:Record(metric,amount)
    if not FS.initialized or not FS.Hub:Writable() or not valid(amount) or amount==0 then return end
    local today=self:Today()
    if not today then return end
    local record=self.sessionRecord
    if not record or FS.Hub:Characters()[self.sessionKey]~=record then record=owner() end
    if not record then return end
    add(record,today,metric,amount)
    self.dirty=true
end

-- The session cursor lives only in memory. GetTime measures elapsed time,
-- while wall time places each part of the interval on the correct UTC day.
function S:Checkpoint(closing)
    local stamp=clock()
    local record,key
    if stamp then record,key=owner() end
    local now=math.floor(GetTime())
    if record then
        local today=math.floor(stamp/DAY)
        self:Prune(today)
        if self.sessionRecord==record and self.cursor and now>self.cursor then
            local first=math.max(stamp-(now-self.cursor),(today-self.days+1)*DAY)
            while first<stamp do
                local day=math.floor(first/DAY)
                local last=math.min(stamp,(day+1)*DAY)
                add(record,day,"online",last-first)
                first=last
            end
        end
    end
    self.sessionRecord=record; self.sessionKey=key
    self.cursor=now
    if closing then self.sessionRecord=nil; self.sessionKey=nil; self.cursor=nil end
end

-- Only read valid counters from the selected interval. Unknown future fields
-- and old character snapshots are never interpreted as historical activity.
function S:Aggregate(first,last,character,byDay)
    local groups={}
    local today=self:Today()
    if not today or not valid(first) or not valid(last) or first>last then return groups end
    first=math.max(first,today-self.days+1)
    last=math.min(last,today)
    for key,record in pairs(FS.Hub:Characters()) do
        if type(key)=="string" and (not character or key==character)
            and type(record)=="table" and type(record.activity)=="table" then
            for day=first,last do
                local stored=record.activity[day]
                if type(stored)=="table" then
                    local group=byDay and day or key
                    for _,metric in ipairs(self.metrics) do
                        local n=stored[metric]
                        if valid(n) and n>0 and (metric~="online" or n<=DAY) then
                            local sums=groups[group]
                            if not sums then sums={}; groups[group]=sums end
                            sums[metric]=(sums[metric] or 0)+n
                        end
                    end
                end
            end
        end
    end
    return groups
end
