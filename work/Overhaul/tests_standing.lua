local C=FS.modules.Character
local function run(row,label)
    for _,a in ipairs(row.actions) do if a.label==label then return a.run() end end
    error("Unknown action "..label)
end
local secret={}
issecretvalue=function(v) return v==secret end
local entries={
    {name="Alliance",factionID=0,isHeader=true,isCollapsed=false},
    {name="North",description="Northern lands",factionID=11,isHeader=false,reaction=3,
        currentStanding=-1200,currentReactionThreshold=-3000,nextReactionThreshold=0,isWatched=false,
        canSetInactive=true,atWarWith=false,canToggleAtWar=true},
    {name="Secret",factionID=secret},
    {name="South",factionID=12,isHeader=false,currentStanding=secret,canToggleAtWar=secret,
        reaction=8,description=secret,atWarWith=secret,isWatched=secret},
    {name="Dragons",factionID=13,isHeader=false,reaction=5},
    {name="Alliance",factionID=0,isHeader=true,isCollapsed=true}
}
local active,calls=true,0
C_Reputation={
    GetNumFactions=function() return #entries end,
    GetFactionDataByIndex=function(i) return entries[i] end,
    SetWatchedFactionByIndex=function(i) calls=calls+1; entries[2].isWatched=i==2 end,
    ToggleFactionAtWar=function(i) calls=calls+1; entries[i].atWarWith=not entries[i].atWarWith end,
    IsFactionActive=function(i) return active end,
    SetFactionActive=function(i,v) calls=calls+1; active=v end,
    CollapseFactionHeader=function(i) entries[i].isCollapsed=true end,
    ExpandFactionHeader=function(i) entries[i].isCollapsed=false end,
    IsFactionParagonForCurrentPlayer=function(id) return id==12 end,
    GetFactionParagonInfo=function() return 12500,10000,777,true end,
    IsMajorFaction=function(id) return id==13 end
}
C_MajorFactions={GetMajorFactionData=function() return {renownLevel=2,renownReputationEarned=100,renownLevelThreshold=400} end}
local list=C:ReputationRows()
assert(#list==5 and list[1].key~=list[5].key)
assert(list[2].progress==.6 and list[2].progressText=="1800 / 3000" and #list[2].actions==3)
assert(list[3].progress==.25 and #list[3].actions==0 and list[3].description:find("Reward"))
assert(list[4].progress==.25 and list[4].value=="Renown 2")
C_MajorFactions.HasMaximumRenown=function() return true end
assert(C:ReputationRows()[4].progress==1)
C_GossipInfo={GetFriendshipReputation=function(id)
    if id==11 then return {friendshipFactionID=11,standing=300,reactionThreshold=200,nextThreshold=400,reaction="Friend"} end
end}
assert(C:ReputationRows()[2].progress==.5 and C:ReputationRows()[2].value=="Friend")
run(list[1],"Collapse"); run(list[5],"Expand")
assert(entries[1].isCollapsed and not entries[6].isCollapsed)
run(list[2],"Track reputation"); assert(calls==1 and entries[2].isWatched)
assert(run(list[2],"Track reputation") and calls==1)
run(C:ReputationRows()[2],"Stop tracking"); assert(calls==2 and not entries[2].isWatched)
run(list[2],"Move to inactive"); assert(calls==3 and active==false)
run(C:ReputationRows()[2],"Make active"); assert(calls==4 and active)
entries[2].canToggleAtWar=false; assert(run(list[2],"At war") and calls==4)
entries[2].canToggleAtWar=true; entries[2].factionID=22; assert(run(list[2],"At war") and calls==4)
entries[2].factionID=11; TEST.combat=true; assert(run(list[2],"At war") and calls==4)
TEST.combat=false; run(list[2],"At war"); assert(calls==5 and entries[2].atWarWith)
local tokens={
    {name="Raid",isHeader=true,isHeaderExpanded=false},
    {name="Marks",currencyID=101,isHeader=false,quantity=1220,maxQuantity=2000,isTypeUnused=false,
        quantityEarnedThisWeek=10,maxWeeklyQuantity=400,iconFileID=456,isShowInBackpack=false},
    {name="Honor",currencyID=102,isHeader=false,quantity=25,quantityEarnedThisWeek=10,maxWeeklyQuantity=50},
    {name="Hidden",currencyID=103,isHeader=false,quantity=secret,maxQuantity=secret,isShowInBackpack=secret},
}
C_CurrencyInfo={
    GetCurrencyListInfo=function(i) return tokens[i] end,
    GetCurrencyListSize=function() return #tokens end,
    GetCurrencyListLink=function(i) if i==2 then return "|Hcurrency:101|h[Marks]|h" end end,
    ExpandCurrencyList=function(i,expanded) tokens[i].isHeaderExpanded=expanded end,
    SetCurrencyBackpack=function(i,v) tokens[i].isShowInBackpack=v end,
    SetCurrencyUnused=function(i,v) tokens[i].isTypeUnused=v end
}
list=C:CurrencyRows()
assert(#list==4 and list[2].progress==.61 and list[2].icon==456 and list[2].link:find("Marks"))
assert(list[3].progress==.2 and list[3].progressText:find("Weekly") and not list[4].progress and #list[4].actions==0)
run(list[1],"Expand"); assert(tokens[1].isHeaderExpanded)
tokens[2].currencyID=991; assert(run(list[2],"Track in bags") and not tokens[2].isShowInBackpack)
tokens[2].currencyID=101
BackpackTokenFrame={GetMaxTokensWatched=function() return 3 end}; GetNumWatchedTokens=function() return 3 end
assert(run(list[2],"Track in bags") and not tokens[2].isShowInBackpack)
GetNumWatchedTokens=function() return 2 end
run(list[2],"Track in bags"); assert(tokens[2].isShowInBackpack)
run(list[2],"Mark as unused"); assert(tokens[2].isTypeUnused)
C_CurrencyInfo=nil; C_Reputation=nil
GetNumFactions=function() return 1 end
GetFactionInfo=function() return "Old",nil,4,0,500,125,nil,true,nil,nil,nil,nil,nil,110 end
SetWatchedFactionIndex=function(i) calls=calls+i end
list=C:ReputationRows()
assert(#list==1 and list[1].progress==.25)
run(list[1],"Track reputation"); assert(calls==6)
GetCurrencyListSize=function() return 1 end
GetCurrencyListInfo=function() return "Badge",nil,nil,nil,true,5,123,40 end
SetCurrencyBackpack=function(i,v) assert(i==1 and not v); calls=calls+1 end
list=C:CurrencyRows()
assert(#list==1 and list[1].progress==.125)
run(list[1],"Stop tracking"); assert(calls==7)
GetCurrencyListSize=nil; GetNumFactions=nil
assert(#C:CurrencyRows()==0 and #C:ReputationRows()==0)
print("PASS: reputation and currency entries, current and legacy APIs, tracking, headers, weekly caps, combat and stale actions")
