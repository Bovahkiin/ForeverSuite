local G=FS.Guide
G:LoadCatalog()
local data=assert(G.catalog,"Load ForeverSuiteBeta_GuideData before the catalog checks")
local oldDB,oldFaction,oldCache=G.db,G.faction,G.cache
local oldRace,oldClass,oldFactionGroup,oldLog,oldRead=UnitRace,UnitClass,UnitFactionGroup,C_QuestLog,FS.modules.Quests.ReadLog
local raceID,raceName,classID,className,faction
UnitRace=function() return raceName,raceName,raceID end
UnitClass=function() return className,className,classID end
UnitFactionGroup=function() return faction end
FS.modules.Quests.ReadLog=function() return {},{} end
local completed={}
C_QuestLog={IsQuestFlaggedCompleted=function(id) return completed[id]==true end}
local function player(id,name,side,level,class,token)
    raceID,raceName,faction,classID,className=id,name,side,class or 1,token or "WARRIOR"
    G.db={mode="speed",tab="level",turned={}}
    local ctx=G:Context()
    ctx.level=level or 1
    return ctx
end

local expected,unique={},{}
local function point(id,map,x,y,name)
    if not map then
        assert(not x and not y and name=="",id)
        return
    end
    assert(map>0 and map%1==0 and x>0 and x<1 and y>0 and y<1 and name~="",id)
end
local function validate(id,raw)
    local q=assert(G:QuestInfo(id),id)
    local _,separators=raw:gsub("|","")
    assert(separators==18 and q.id==id and id>0 and q.title~="",id)
    assert(q.level>=-1 and q.min>=1 and q.min<=60 and (q.max==0 or q.max>=q.min),id)
    assert(q.races>=0 and q.classes>=0 and q.requires>=0 and q.untilDone>=0 and q.blockedBy>=0,id)
    for _,list in ipairs({q.all,q.any,q.exclude}) do
        assert(list=="" or (","..list..","):gsub(",%d+", "")==",",id)
    end
    point(id,q.map,q.x,q.y,q.starter)
    point(id,q.finishMap,q.finishX,q.finishY,q.finisher)
    point(id,q.targetMap,q.targetX,q.targetY,q.target)
    if q.map and not q.logOnly then
        expected[q.map]=expected[q.map] or {}
        expected[q.map][id]=true
        unique[id]=true
    end
end
local n,overrides,regions,pickups=0,0,0,0
player(1,"Human","Alliance")
for id,raw in pairs(data.quests) do validate(id,raw); n=n+1 end
assert(n==data.count and n==4678 and G:QuestInfo(5050).map==1453)
player(2,"Orc","Horde")
for id,raw in pairs(data.horde) do
    assert(data.quests[id] and data.quests[id]~=raw,id)
    validate(id,raw); overrides=overrides+1
end
assert(overrides==29 and G:QuestInfo(5050).map==1458)
for map,ids in pairs(data.regions) do
    local index=assert(expected[map],map)
    for _,id in ipairs(ids) do
        assert(index[id],"Duplicate or invalid pickup #"..id.." on map "..map)
        index[id]=nil
    end
    assert(not next(index),map)
    expected[map]=nil; regions=regions+1
end
for _ in pairs(unique) do pickups=pickups+1 end
assert(not next(expected) and pickups==3842 and regions==51)
print("PASS: 4678 guide quests, 29 Horde variants, 3842 mapped pickups across 51 regions")

-- Real starting quests and faction changes exercise both cache invalidation and
-- masks above the 32-bit range. IDs 95 and 96 must use UnitRace's third result.
local simulations,authored=0,{}
for _,row in ipairs({
    {1,"Human","Alliance",783,1429,"A Threat Within"},
    {2,"Orc","Horde",4641,1411,"Your Place In The World"},
    {3,"Dwarf","Alliance",179,1426,"Dwarven Outfitters"},
    {4,"NightElf","Alliance",456,1438,"The Balance of Nature"},
    {5,"Scourge","Horde",363,1420,"Rude Awakening"},
    {6,"Tauren","Horde",747,1412,"The Hunt Begins"},
    {7,"Gnome","Alliance",179,1426,"Dwarven Outfitters"},
    {8,"Troll","Horde",4641,1411,"Your Place In The World"},
    {95,"UnknownToken","Alliance",92460,2521,"Coming of Age"},
    {96,"UnknownToken","Horde",92460,2521,"Coming of Age"},
}) do
    local ctx=player(row[1],row[2],row[3])
    local q=G:QuestInfo(row[4])
    local bit=row[1]==95 and 2^32 or row[1]==96 and 2^33 or 2^(row[1]-1)
    assert(ctx.raceBit==bit and q.map==row[5] and q.title==row[6] and G:Available(ctx,q.id),row[2])
    assert(G:Available(ctx,783)==(row[3]=="Alliance") and G:Available(ctx,4641)==(row[3]=="Horde"))
    assert(G:Available(ctx,363)==(row[1]==5))
    if G.Chapters and G.LevelSteps then
        ctx.map,ctx.x,ctx.y=q.map,q.x,q.y
        local steps=G:LevelSteps(ctx,G:Chapters(ctx)[1])
        assert(steps[1].questID==q.id and steps[1].action=="Accept",row[2])
        G:AutomationSettings(ctx.db)
        for _,mode in ipairs({"speed","dungeon","explore"}) do
            ctx.mode=mode
            local chapters=G:Chapters(ctx)
            assert(#chapters==14)
            for _,c in ipairs(chapters) do
                ctx.map,ctx.x,ctx.y=c.map,c.x,c.y
                for _,step in ipairs(c.steps) do
                    if step.questID then
                        assert(G:QuestInfo(step.questID),step.title)
                        authored[step.questID]=true
                    end
                end
                for level=c.min,c.max do
                    ctx.level=level; ctx.checked={}
                    local ids={}
                    local raw=G:LevelSteps(ctx,c)
                    assert(#raw>0,mode.."/"..c.id.."/"..level)
                    for _,s in ipairs(raw) do
                        assert(not ids[s.key] and s.title and s.detail,mode.."/"..c.id.."/"..s.key)
                        ids[s.key]=true
                    end
                    simulations=simulations+1
                end
            end
        end
    end
end
local authoredCount=0
for _ in pairs(authored) do authoredCount=authoredCount+1 end
assert(simulations==1800 and authoredCount==70)
print("PASS: 1800 level, race and mode cases yield distinct usable steps, with 70 authored quest IDs")
local a=player(95,"Skyborne","Alliance",10,3,"HUNTER")
assert(G:Available(a,94007) and not G:Available(a,94006) and not G:Available(a,92598))
assert(not G:Available(a,92597))
a.db.turned[92461]=true
a.checked={}
assert(G:Available(a,92597))
local h=player(96,"Skyborne","Horde",10,11,"DRUID")
h.db.turned[92461]=true
assert(G:Available(h,94006) and not G:Available(h,94007) and G:Available(h,92598) and not G:Available(h,92597))
local orc=player(nil,"Orc","Horde",10,3,"HUNTER")
assert(orc.raceBit==2 and not G:Available(orc,94007) and not G:Available(orc,92598))
print("PASS: 10 starting races, Forever masks, classic fallback and class restrictions")

local function available(ctx,id,active,done)
    ctx.byID,ctx.checked,completed={},{},{}
    for _,qid in ipairs(active or {}) do ctx.byID[qid]={id=qid} end
    for _,qid in ipairs(done or {}) do completed[qid]=true end
    return G:Available(ctx,id)
end
local human=player(1,"Human","Alliance",25)
assert(not available(human,19,nil,{20}) and available(human,19,nil,{20,98387}))
assert(not available(human,334,{333}) and available(human,334,nil,{333}))
assert(available(a,92464,{92465}) and not available(a,92464,nil,{92465}))
assert(not available(h,92595) and available(h,92595,{92514}) and available(h,92595,nil,{92514}))
assert(not available(a,93963,nil,{94947}) and available(a,93963,{93963}))
assert(not available(orc,4641,{788}) and not available(orc,4641,nil,{788}))
assert(not available(orc,788,nil,{788}) and available(orc,788,{788},{788}))
for _,level in ipairs({9,10,19,20}) do
    orc.level=level
    assert(available(orc,8368)==(level==10 or level==19))
end
local warlock=player(1,"Human","Alliance",40,9,"WARLOCK")
assert(not available(warlock,4961,nil,{1799}))
assert(available(warlock,4961,nil,{1799,4962}) and available(warlock,4961,nil,{1799,4963}))
assert(not available(warlock,4964,nil,{4976}) and not available(warlock,4975,nil,{4976}))
assert(available(warlock,4964,nil,{4962,4976}) and not available(warlock,4975,nil,{4962,4976}))
assert(available(warlock,4975,nil,{4963,4976}) and not available(warlock,4964,nil,{4963,4976}))
G.db,G.faction,G.cache=oldDB,oldFaction,oldCache
UnitRace,UnitClass,UnitFactionGroup,C_QuestLog,FS.modules.Quests.ReadLog=oldRace,oldClass,oldFactionGroup,oldLog,oldRead
print("PASS: prerequisites, alternatives, exclusions, level limits, active and completed gates, quest-log precedence")
