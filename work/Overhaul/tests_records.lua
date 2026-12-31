local C=FS.modules.Character
local wasForever=FS.client.isForever
FS.client.isForever=true
local function index(rows)
    local map={}
    for _,row in ipairs(rows) do
        assert(type(row.title)=="string" and type(row.value)=="string" and not map[row.key],row.key)
        assert(not row.progress or (row.progress>=0 and row.progress<=1))
        map[row.key]=row
    end
    return map
end
local secret={}
issecretvalue=function(v) return v==secret end
local skills={
    {name="Class",skillID=7,isHeader=true},
    {name="Class talent",skillID=1,skillLineCategoryID=7},
    {name="Weapon skills",skillID=6,isHeader=true,isCollapsed=false},
    {name="Swords",skillID=43,rank=289,maxRank=300,modifier=5,tempPoints=2,description="Sword training"},
    {name="Bows",skillID=45,rank=300,maxRank=300},
    {name="Child",skillID=777,parentSkillLineID=43},
    {name="Defense",skillID=95,rank=290,maxRank=300},
    {name=secret,skillID=500},
    {name="Unknown",skillID=secret},
}
UnitDefenseSkill=function() return 290,8 end
UnitLevel=function() return 60 end
local glances=0
GetGlancingBlowChance=function(s,d) assert(s==294 and d==315); glances=glances+1; return .4 end
GetGlancingBlowPenalty=function() return .15 end
C_SkillInfo={
    GetNumSkillLines=function() return skills[3].isCollapsed and 3 or #skills end,
    GetSkillLineInfo=function(i) return skills[i] end,
    CollapseSkillHeader=function(i) assert(i==3); skills[i].isCollapsed=true end,
    ExpandSkillHeader=function(i) assert(i==3); skills[i].isCollapsed=false end,
}
local rows=C:SkillRows()
assert(#rows==4 and glances==1)
local map=index(rows)
local sword=map["skill:43"]
assert(sword.progress==289/300 and sword.description:find("296") and sword.description:find("40%",1,true))
assert(sword.description:find("-0.84%",1,true) and sword.description:find("Sword training"))
assert(not map["skill:45"].description:find("Glancing") and map["skill:95"].description:find("298"))
sword.actions[1].run()
local pinned=C:SkillRows()[1]
assert(pinned.key==sword.key and pinned.subtitle:find("Pinned"))
pinned.actions[1].run()
local toggle=rows[1].actions[1].run
skills[3].skillID=9
assert(toggle() and not skills[3].isCollapsed)
skills[3].skillID=6
TEST.combat=true
assert(toggle() and not skills[3].isCollapsed)
TEST.combat=false
assert(not toggle() and #C:SkillRows()==1)
assert(toggle() and skills[3].isCollapsed)
C:SkillRows()[1].actions[1].run()
assert(#C:SkillRows()==4)
C_SkillInfo=nil
GetNumSkillLines=function() return 2 end
GetSkillLineInfo=function(i)
    if i==1 then return "Professions",1,1 end
    return "Herbalism",nil,nil,45,0,1,100,nil,nil,nil,nil,nil,"Gather herbs"
end
local collapsed
CollapseSkillHeader=function(i) collapsed=i end
rows=C:SkillRows()
assert(#rows==2 and rows[2].progress==.45 and rows[2].description:find("Gather herbs"))
rows[1].actions[1].run()
assert(collapsed==1)

local season={renownLevel=2,renownReputationEarned=150,renownLevelThreshold=500,
    maxLevel=14,currentWeekProgressiveMaxLevel=5,previousWeekProgressiveMaxLevel=3}
local rewardChecks=0
C_MajorFactions={
    GetMajorFactionProgressionInfo=function(faction) if faction==2800 then return season end end,
    GetTotalReputationForRenownLevel=function(faction,level) if faction==2800 then return level*500 end end,
    GetRenownRewardsForLevel=function(_,level)
        rewardChecks=rewardChecks+1
        if level==4 then return {{description="Shield",icon=127},{description="Armor"},{description=secret}} end
    end,
}
C_SeasonInfo={GetTimeUntilCurrentPVPSeasonEnd=function() return 90000 end}
GetCurrentArenaSeason=function() return 3 end
Enum=Enum or {}
Enum.PvPRanks={Rank_1=5}
UnitFactionGroup=function() return "Alliance" end
GetText=function(key) if key=="PVP_RANK_6_1" then return "Corporal" end end
map=index(C:PvPRows())
assert(map["pvp:rank"].title=="Corporal" and map["pvp:rank"].progress==.3)
assert(map["pvp:rank"].description:find("1d 1h") and map["pvp:rank"].subtitle=="Season 3")
assert(map["pvp:points"].progress==1150/2500 and map["pvp:points"].description:find("1000"))
local reward=map["pvp:rewards"]
assert(rewardChecks==2 and reward.icon==127 and reward.description:find("Shield") and reward.description:find("Armor"))
season.renownLevel=14
assert(index(C:PvPRows())["pvp:rank"].progress==1 and rewardChecks==2)
season.renownLevel=secret
UnitHonor=function() return 50 end
UnitHonorMax=function() return 100 end
UnitPVPRank=function() return 5 end
GetPVPRankInfo=function() return "Private",1 end
GetPVPRankProgress=function() return .2 end
GetPVPLifetimeStats=function() return 1700,0,6 end
GetPVPSessionStats=function() return 42 end
GetPVPThisWeekStats=function() return 100 end
map=index(C:PvPRows())
assert(map["pvp:rank"].progress==.2 and map["pvp:honor"].progress==.5)
assert(map["pvp:lifetime"].value=="1700" and map["pvp:session"].value=="42" and map["pvp:week"].value=="100")

GetStatisticsCategoryList=function() return {[1]=2,[4]=3,[5]=1,[8]=3,[11]=secret,[12]=4,[13]=5} end
local names={"Combat","PvP","Arena","Crafting","Cycle"}
GetCategoryInfo=function(id) return names[id],({-1,1,2,-1,5})[id] end
local reads=0
GetCategoryNumAchievements=function(id) if id==3 then return 5 end return 0 end
GetStatistic=function(id,i)
    reads=reads+1
    if i==4 then return secret,false,104 end
    return i==5 and "Best" or (i==1 and 0 or i),i==2,100+i
end
GetAchievementInfo=function(id) return id,"Stat "..id,nil,nil,nil,nil,nil,"Details",nil,134400 end
rows=C:StatisticRows()
assert(#rows==7 and reads==5 and rows[1].key=="category:1" and rows[7].title=="Crafting")
map=index(rows)
assert(not map["stat:3:102"] and not map["stat:3:104"] and map["stat:3:101"].value=="--")
assert(map["stat:3:103"].subtitle=="Combat / PvP / Arena" and map["stat:3:105"].value=="Best")
assert(map["stat:3:103"].description=="Details" and map["stat:3:103"].icon==134400)
local collapse=rows[1].actions[1].run
names[1]="Changed"
assert(collapse())
names[1]="Combat"
assert(not collapse() and collapse())
rows=C:StatisticRows()
assert(#rows==2 and reads==5)
rows[1].actions[1].run()
assert(#C:StatisticRows()==7 and reads==10)
GetStatisticsCategoryList=nil
assert(#C:StatisticRows()==0)
FS.client.isForever=wasForever
