local P=FS.GamePanels
local contacts,ach,journal=P.views.Contacts,P.views.Achievements,P.views.Journal
local names={{guid="1",name="Friend",className="Hunter",notes="secret",level=15,connected=true},
    {guid="2",name="Other",connected=false}}
local tell,invite,removed,added,ignored,who,note
C_FriendList={
    GetNumFriends=function() return #names end,GetFriendInfoByIndex=function(i) return names[i] end,
    AddFriend=function(n) added=n end, RemoveFriend=function(n) removed=n end,
    SetFriendNotes=function(n,value) note={n,value} end,
    GetNumWhoResults=function() return 1 end,GetWhoInfo=function() return {fullName="Scout",classStr="Mage"} end,
    SendWho=function(value) who=value end,GetNumIgnores=function() return 1 end,GetIgnoreName=function() return "Ignored" end,
    DelIgnore=function(n) ignored=n end,
}
ChatFrameUtil={SendTell=function(n) tell=n end,SendBNetTell=function(n) tell=n end}
C_PartyInfo={InviteUnit=function(n) invite=n end}
BNGetNumFriends=function() return 1 end
C_BattleNet={GetFriendAccountInfo=function()
    return {accountName="Private name",bnetAccountID=18,battleTag="Scout#123",gameAccountInfo={isOnline=true}}
end}
FS.modules.Social:Data().showNotes=false
assert(P:Show("Contacts"))
local c,s=contacts.catalog,contacts.contacts
assert(c.selected.name=="Friend" and not c.description:GetText():find("secret"))
c.main:Click(); c.extra:Click(); assert(tell=="Friend" and invite=="Friend")
s.note:Click(); assert(s.input:GetText()=="secret")
s.input:SetText("Changed"); s.save:Click(); assert(note[1]=="Friend" and note[2]=="Changed")
s.remove:Click(); names[1],names[2]=names[2],names[1]
s.save:Click(); Drain(); assert(not removed)
s.remove:Click(); s.save:Click(); assert(removed=="Friend")
s.add:Click(); s.input:SetText("  Alt  "); s.save:Click(); assert(added=="Alt")
contacts:Select("who"); s.add:Click(); s.input:SetText("15-20"); s.save:Click(); assert(who=="15-20")
contacts:Select("ignore"); c.main:Click(); assert(c.confirm and not ignored)
c.extra:Click(); assert(not ignored); c.main:Click(); c.main:Click(); assert(ignored=="Ignored")
contacts:Select("bnet"); assert(c.selected.name=="Scout" and not c.description:GetText():find("Private"))
c.main:Click(); assert(tell=="Private name")
contacts:Close(); assert(not c.selected and not c.data and c.title:GetText()=="" and s.input:GetText()=="")
C_FriendList=nil; C_BattleNet=nil; GetNumFriends=function() return 1 end
GetFriendInfo=function() return "Old",15,"Mage","Hills",true end
assert(P:Show("Contacts") and c.selected.name=="Old"); contacts:Close()

local watching=false
GetCategoryList=function() return {5} end
GetCategoryNumAchievements=function() return 15,1 end
GetCategoryInfo=function() return "Exploration" end
GetAchievementCategory=function() return 5 end
GetAchievementInfo=function(id,i)
    id=i and 100+i or id
    return id,"Goal "..id,10,id==102,3,7,26,"Details",0,1234,"Reward"
end
GetAchievementNumCriteria=function() return 1 end
GetAchievementCriteriaInfo=function() return "Explore",nil,false,2,7 end
GetLatestCompletedAchievements=function() return 102 end
GetTrackedAchievements=function() if watching then return watching end end
AddTrackedAchievement=function(id) watching=id end
RemoveTrackedAchievement=function(id) assert(watching==id); watching=false end
assert(P:Show("Achievements"))
local a=ach.catalog
a.main:Click(); assert(a.selected.key==101 and a.description:GetText():find("2 / 7"))
TEST.combat=true; a.main:Click(); TEST.combat=false; assert(not watching)
a.main:Click(); assert(watching==101); ach:Select("tracked"); assert(#a.data==1)
a.main:Click(); assert(not watching and #a.data==0)
ach:Select("recent"); assert(a.selected.key==102 and not a.main:IsShown())
assert(P:Show("Achievements",115)); assert(a.selected.key==115 and a.page==2)
ach:Close(); assert(not a.data)
Constants={LegacyConsts={LEGACY_POINTS_TRAIT_CURRENCY_ID=88}}
C_Traits={GetTraitCurrencyForAchievement=function(currency,id) assert(currency==88 and id==102); return 42 end}
Enum=Enum or {}; Enum.ContentTrackingType={Achievement=2}; Enum.ContentTrackingStopType={Manual=2}
GetAchievementInfo=function() return 102,"Legacy goal",3,true,3,7,26,"Details",0,1234,"Reward",nil,false end
C_ContentTracking={
    GetTrackedIDs=function() return watching and {watching} or {} end,
    StartTracking=function(k,id) assert(k==2); watching=id end,
    StopTracking=function(k,id,how) assert(k==2 and how==2 and id==watching); watching=false end,
}
assert(P:Show("Achievements","recent"))
assert(not a.selected.complete and a.selected.sub:find("42 points") and a.description:GetText():find("another character"))
a.main:Click(); assert(watching==102); a.main:Click(); assert(not watching)
ach:Close()
GetCategoryList=nil; assert(not P:Enabled("Achievements"))

FS.GearCatalog={sources={{"Boss","Cavern","Sentinel",0,1}},items={[404]={10,-1,{1}}}}
local loaded=false
C_Item=C_Item or {}
C_Item.GetItemInfo=function(id) if loaded then return "Drop "..id,"item:"..id end end
EJ_GetInstanceByIndex=function(i,raid) if raid and i==1 then return 21,"Citadel" end end
EJ_GetEncounterInfoByIndex=function(i,id) if i==1 and id==21 then return "Captain","Strategy",11 end end
EJ_GetEncounterInfo=function() return "Captain","Strategy",11,10 end
C_EncounterJournal={GetSectionInfo=function(id)
    return {title="Attack "..id,description="Move",firstChildSectionID=id==10 and 11 or 10}
end}
assert(P:Show("Journal","dungeons"))
local j=journal.catalog
assert(j.selected.name=="Cavern"); j.main:Click(); assert(j.selected.name=="Sentinel")
j.main:Click(); assert(j.selected.name=="Item 404")
loaded=true
journal.events.scripts.OnEvent(journal.events,"GET_ITEM_INFO_RECEIVED",404,true); Drain()
assert(j.selected.name=="Drop 404")
j.main:Click(); assert(FS.Extensions:WishlistGoalForDrop("Cavern","Sentinel",404))
journal:Select("raids"); j.main:Click(); assert(j.selected.name=="Captain")
j.extra:Click(); assert(#j.data==2 and j.description:GetText()=="Move")
local frames=#TEST.frames
for i=1,3 do journal:Select("bosses"); j.extra:Click() end
assert(#TEST.frames==frames)
journal:Close(); assert(not journal.journal and not j.data and not journal.events.events.GET_ITEM_INFO_RECEIVED)
print("PASS: contacts, notes, stale removals, Battle.net privacy, search, achievements, tracking, journal, gear catalog and wishlist")
