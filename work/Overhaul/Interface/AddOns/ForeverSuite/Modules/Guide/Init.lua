local _,FS=...
local T=FS.Tools
local G={
    tabs={{key="level",title="Leveling Guide",icon="Compass"},{key="daily",title="Daily Guide",icon="Calendar"},
        {key="rep",title="Reputation Guide",icon="Medal"}},
    modes={{key="speed",title="Speed"},{key="dungeon",title="Dungeons"},{key="explore",title="Explore"}},
}
FS.Guide=G

function G:Settings()
    local db=_G.ForeverSuiteGuideDB
    if type(db)~="table" then db={}; _G.ForeverSuiteGuideDB=db end
    for _,k in ipairs({"history","done","skip","chapter","focus","turned"}) do
        if type(db[k])~="table" then db[k]={} end
    end
    if db.tab~="daily" and db.tab~="rep" then db.tab="level" end
    if db.mode~="dungeon" and db.mode~="explore" then db.mode="speed" end
    db.share=db.share==true
    self:AutomationSettings(db)
    return db
end

function G:LoadCatalog()
    if not _G.ForeverSuiteGuideCatalog then
        T:Call(C_AddOns and C_AddOns.LoadAddOn or LoadAddOn,"ForeverSuite_GuideData")
    end
    local data=_G.ForeverSuiteGuideCatalog
    if type(data)=="table" and data.version==1 and type(data.quests)=="table" then self.catalog=data end
end

local races={Human=1,Orc=2,Dwarf=3,NightElf=4,Scourge=5,Tauren=6,Gnome=7,Troll=8}
local classes={WARRIOR=1,PALADIN=2,HUNTER=3,ROGUE=4,PRIEST=5,SHAMAN=7,MAGE=8,WARLOCK=9,DRUID=11}
function G:Position(ctx)
    local map=T:Call(C_Map and C_Map.GetBestMapForUnit,"player")
    local pos=T:Number(map) and T:Call(C_Map.GetPlayerMapPosition,map,"player")
    local x,y
    if pos and pos.GetXY then x,y=T:Call(pos.GetXY,pos)
    elseif pos then x,y=pos.x,pos.y end
    ctx.map=T:Number(map) and map or nil
    if T:Number(x) and T:Number(y) and x>=0 and x<=1 and y>=0 and y<=1 then ctx.x,ctx.y=x,y
    else ctx.x,ctx.y=nil,nil end
end
function G:Context()
    local db=self.db
    local className,class,classID=T:Call(UnitClass,"player")
    local raceName,race,raceID=T:Call(_G.UnitRace,"player")
    local level=T:Call(UnitLevel,"player")
    local faction=T:Call(UnitFactionGroup,"player")
    local rows,byID,_,used=FS.modules.Quests:ReadLog()
    classID=classID or classes[class]
    local ctx={db=db,tab=db.tab,mode=db.mode,log=rows,byID=byID,used=used,level=T:Number(level) and math.max(1,level) or 1,
        class=class,className=className,race=race,raceName=raceName,raceID=raceID or races[race],faction=faction,
        classBit=T:Number(classID) and classID>0 and classID<32 and 2^(classID-1) or nil,
        raceBit=self.catalog and self.catalog.races[raceID or races[race]],checked={}}
    ctx.scope=ctx.tab=="level" and ctx.mode or ctx.tab
    if self.faction~=faction then self.faction=faction; self.cache=nil end
    self:Position(ctx)
    return ctx
end

local function unpackPoint(str)
    local m,x,y=str:match("^(%d+),(%d+),(%d+)$")
    if m then return tonumber(m),tonumber(x)/10000,tonumber(y)/10000 end
end
function G:QuestInfo(id)
    local data=self.catalog
    if not id or not data then return end
    local cache=self.cache
    if cache and cache[id] then return cache[id] end
    local raw=self.faction=="Horde" and data.horde[id] or data.quests[id]
    if not raw then return end
    local fields={}
    for v in (raw.."|"):gmatch("(.-)|") do fields[#fields+1]=v end
    local flags=tonumber(fields[6])
    if not flags or not fields[17] then return end
    local q={id=id,level=tonumber(fields[1]),min=tonumber(fields[2]),max=tonumber(fields[3]),
        races=tonumber(fields[4]),classes=tonumber(fields[5]),dungeon=flags%2==1,logOnly=flags%4>=2,daily=flags>=4,
        all=fields[10],any=fields[11],exclude=fields[12],requires=tonumber(fields[13]),
        starter=fields[14],finisher=fields[15],target=fields[16],title=fields[17],
        untilDone=tonumber(fields[18]) or 0,blockedBy=tonumber(fields[19]) or 0}
    q.map,q.x,q.y=unpackPoint(fields[7])
    q.finishMap,q.finishX,q.finishY=unpackPoint(fields[8])
    q.targetMap,q.targetX,q.targetY=unpackPoint(fields[9])
    -- Cache only the current chapter. Never materialise thousands of records on login.
    if not cache then cache={}; self.cache=cache end
    cache[id]=q
    return q
end
function G:DailyIDs() return self.catalog and self.catalog.daily or {} end

function G:Completed(ctx,id)
    if ctx.byID[id] then return false end
    if ctx.checked[id]==nil then
        local done=T:Call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or _G.IsQuestFlaggedCompleted,id)
        ctx.checked[id]=done==true or ctx.db.turned[id]==true
    end
    return ctx.checked[id]
end
-- Some Forever masks use bits above 32. Do not truncate them with bit.band.
local function allowed(mask,flag)
    return mask==0 or flag and mask%(2*flag)>=flag
end
function G:Eligible(ctx,id)
    if ctx.byID[id] then return true end
    local q=self:QuestInfo(id)
    if not q or q.logOnly or ctx.level<q.min or q.max>0 and ctx.level>q.max or not allowed(q.races,ctx.raceBit)
        or not allowed(q.classes,ctx.classBit) or self:Completed(ctx,id) then return false end
    if q.requires>0 and not ctx.byID[q.requires] and not self:Completed(ctx,q.requires) then return false end
    if q.untilDone>0 and self:Completed(ctx,q.untilDone) or q.blockedBy>0 and ctx.byID[q.blockedBy] then return false end
    for s in q.exclude:gmatch("%d+") do
        if ctx.byID[tonumber(s)] or self:Completed(ctx,tonumber(s)) then return false end
    end
    return true
end
function G:Available(ctx,id)
    if ctx.byID[id] then return true end
    if not self:Eligible(ctx,id) then return false end
    local q=self:QuestInfo(id)
    for s in q.all:gmatch("%d+") do if not self:Completed(ctx,tonumber(s)) then return false end end
    if q.any~="" then
        for s in q.any:gmatch("%d+") do if self:Completed(ctx,tonumber(s)) then return true end end
        return false
    end
    return true
end
