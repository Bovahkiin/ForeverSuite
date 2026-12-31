local P=FS.GamePanels
local view=P.views.Guild
local function yes() return true end
local function no() return false end
local function event(key,...)
    assert(view.events.events[key],key)
    view.events.scripts.OnEvent(view.events,key,...)
    Drain()
end
local s
local function action(title)
    for _,button in ipairs(s.actions) do
        if button:IsShown() and button:GetText()==title then return button end
    end
end
local function click(title)
    assert(action(title),"Missing "..title):Click()
end
local function search(text)
    s.search:SetText(text); s.search.scripts.OnTextChanged(s.search)
end
local function submit(value)
    assert(s.prompt.overlay:IsShown())
    if value then s.prompt.edit:SetText(value) end
    s.prompt.confirm:Click(); Drain()
end
local native=0
ToggleGuildFrame=function() native=native+1 end
assert(P:Show("Guild"))
s=view.guild
assert(view.page.key=="finder" and not s.invite:IsShown() and not s.search:IsShown())
local term,joined
C_ClubFinder={
    RequestClubsList=function(guild,query) assert(guild); term=query end,
    ReturnMatchingGuildList=function() return {{name="Aurora",clubFinderGUID="A",numActiveMembers=4,comment="Welcome"}} end,
    RequestMembershipToClub=function(guid,text,specs) joined={guid,text,specs[1]} end
}
C_SpecializationInfo={GetSpecialization=function() return 1 end,GetSpecializationInfo=function() return 12,"Frost" end}
view:Render(); search("Aurora"); s.option:Click()
assert(term=="Aurora" and s.body:GetText()=="Welcome")
click("Apply"); assert(not joined); submit("Raid")
assert(joined[1]=="A" and joined[2]=="Raid" and joined[3]==12)
local roster={}
for i=1,23 do
    roster[i]={name="Member"..i.."-Realm",guid="Player-"..i,order=i==1 and 0 or 2,
        online=i%2==1,note="Note "..i,officer="Restricted "..i}
end
local guild="Northern Lights"
local ranks={"Leader","Officer","Member","Recruit"}
local permissions={{true,true},{true,false},{false,false},{false,false}}
local invites,notes,kicks,rankChanges,requests=0,0,0,0,0
local chat,group,lastTell,permission,recent
local info,motd="Welcome","Tonight"
TEST.inGuild=true
UnitGUID=function() return roster[1].guid end
GetGuildInfo=function() return guild,ranks[1],0,"Realm" end
GetNumGuildMembers=function() return #roster end
GetGuildRosterInfo=function(i)
    local r=roster[i]
    if r then return r.name,ranks[r.order+1],r.order,50,"Mage","Town",r.note,r.officer,r.online,0,"MAGE",nil,nil,nil,nil,nil,r.guid end
end
GetGuildRosterLastOnline=function() return 0,0,3,0 end
ChatFrame_OpenChat=function(text) chat=text end
ChatFrame_SendTell=function(name) lastTell=name end
C_PartyInfo={InviteUnit=function(name) group=name end}
CanGuildInvite=yes; CanEditPublicNote=yes; CanGuildDemote=yes; CanGuildPromote=yes; CanGuildRemove=yes
CanEditMOTD=yes; CanEditGuildInfo=yes; IsGuildLeader=yes
GuildControlGetNumRanks=function() return #ranks end
GuildControlGetRankName=function(i) return ranks[i] end
GUILDCONTROL_OPTION1="Invite"
GUILDCONTROL_OPTION2="Remove"
GuildControlSetRank=function(i) permission=i end
GuildControlSetRankFlag=function(i,value) permissions[permission][i]=value end
GuildControlSaveRank=function(title) ranks[permission]=title end
GuildControlDelRank=function(i) table.remove(ranks,i) end
GetNumMembersInRank=function(i) return i==4 and 0 or 1 end
C_GuildInfo={
    GuildRoster=function() requests=requests+1 end,
    CanViewOfficerNote=no, CanEditOfficerNote=yes,
    Invite=function(name) invites=invites+1; assert(name=="New-Realm") end,
    SetNote=function(guid,text,public)
        notes=notes+1
        assert(guid=="Player-3")
        roster[3][public and "note" or "officer"]=text
    end,
    SetGuildRankOrder=function(guid,index)
        assert(guid=="Player-3" and index==2)
        rankChanges=rankChanges+1; roster[3].order=index-1
    end,
    IsGuildRankAssignmentAllowed=function(_,index) return index~=4 end,
    RemoveFromGuild=function(guid) assert(guid=="Player-3"); kicks=kicks+1 end,
    GuildControlGetRankFlags=function(i) return permissions[i] end,
    GetInfoText=function() return info end, SetInfoText=function(text) info=text end,
    GetMOTD=function() return motd end,SetMOTD=function(text) motd=text end,
    GetGuildNewsInfo=function() return {whoText="Scout",whatText="A treasure",day=4,month=5,year=2026} end,
}
event("PLAYER_GUILD_UPDATE")
assert(view.page.key=="roster" and #s.data==23 and not action("Officer note"))
assert(not s.body:GetText():find("Restricted") and not s.rows[1].data.officer)
s.next:Click(); assert(s.number==2)
s.option:Click(); assert(#s.data==12); s.option:Click(); assert(#s.data==23)
search("member3-"); assert(s.selected=="Player-3" and #s.filtered==1)
click("Whisper"); click("Invite to group"); s.chat:Click()
assert(lastTell==roster[3].name and group==lastTell and chat=="/g ")
s.invite:Click(); submit("New-Realm"); assert(invites==1)
click("Public note"); roster[3].note="Fresh"; submit("Overwrite"); assert(notes==0 and s.prompt.overlay:IsShown())
s.prompt.cancel:Click(); view:Render(); click("Public note"); submit("Verified"); assert(notes==1 and roster[3].note=="Verified")
C_GuildInfo.CanViewOfficerNote=yes; event("GUILD_ROSTER_UPDATE",true); assert(requests>0)
click("Officer note"); assert(s.prompt.edit:GetText()=="Restricted 3")
C_GuildInfo.CanViewOfficerNote=no; event("GUILD_RANKS_UPDATE")
assert(not s.prompt.overlay:IsShown() and s.prompt.edit:GetText()=="" and not s.body:GetText():find("Restricted"))
C_GuildInfo.CanViewOfficerNote=yes; view:Render(); click("Officer note"); submit("Watch"); assert(notes==2 and roster[3].officer=="Watch")
click("Change rank")
local menu=s.detail.storageMenu
assert(menu.rows[1]:IsShown() and menu.rows[1]:GetText()=="Officer" and not menu.rows[2])
menu.rows[1]:Click(); assert(rankChanges==0)
submit(); assert(rankChanges==1 and roster[3].order==1)
click("Remove member"); roster[3],roster[4]=roster[4],roster[3]; submit()
assert(kicks==0); s.prompt.cancel:Click()
roster[3],roster[4]=roster[4],roster[3]; view:Render()
click("Remove member"); CanGuildRemove=no; submit(); assert(kicks==0); s.prompt.cancel:Click()
CanGuildRemove=yes; view:Render(); click("Remove member"); submit(); assert(kicks==1)
GetNumGuildChallenges=function() return 1 end
GetGuildChallengeInfo=function(i) if i==1 then return 2,3,7,"Guild runs" end end
view:Select("info"); assert(s.body:GetText()=="Tonight" and s.data[4].caption=="3 / 7")
click("Edit"); submit("Raid"); assert(motd=="Raid")
s.rows[2]:Click(); click("Edit"); submit("A long\nannouncement"); assert(info=="A long\nannouncement")
click("Edit"); guild="Changed"; submit("Overwrite"); assert(info=="A long\nannouncement")
GetNumGuildEvents=function() return 2 end
GetGuildEventInfo=function(i) return i==1 and "join" or "promote","Player","Player2","Officer",2026,1,1,2 end
GetNumGuildNews=function() return 1 end
QueryGuildEventLog=function() recent=true end
view:Select("history"); assert(recent and #s.filtered==2 and s.filtered[1].name:find("Promote"))
s.option:Click(); assert(s.body:GetText()=="A treasure")
view:Select("ranks"); s.rows[2]:Click(); click("Permissions"); assert(#s.filtered==2)
click("Revoke"); submit(); assert(permissions[2][1]==false and permissions[1][1]==true)
s.option:Click(); assert(#s.filtered==4)
s.rows[3]:Click(); assert(not action("Delete rank"))
s.rows[4]:Click(); click("Rename"); submit("Learner"); assert(ranks[4]=="Learner")
click("Delete rank"); GetNumMembersInRank=function() return 1 end
submit("Learner"); assert(#ranks==4); s.prompt.cancel:Click()
GetNumMembersInRank=function() return 0 end
view:Render(); click("Delete rank"); submit("Wrong"); assert(#ranks==4)
submit("Learner"); assert(#ranks==3)
view:Select("roster"); search("member3-"); click("Officer note"); view:Close()
assert(not s.data and not s.filtered and not s.prompt.execute and not s.rows[1].data and s.body:GetText()=="")
assert(not view.events.events.GUILD_ROSTER_UPDATE and native==0)
assert(P:Show("Guild"))
local total=#TEST.frames
for i=1,5 do view:Select("ranks"); view:Select("info"); view:Select("roster") end
assert(#TEST.frames==total)
view:Close()
print("PASS: standalone guild membership, rank permissions, notes, invites, log, search, stale actions and privacy")
assert(P:Show("Guild"))
-- The player can see every tab. The selected rank may have different rights.
view:Select("ranks"); s.rows[2]:Click(); assert(not action("Bank permissions"))
local bankNames={"Crafting","Raid"}
local access={{view=false,deposit=false,limit=1},{view=true,deposit=false,limit=6}}
local gold,writes,saves=125,0,0
permissions[2][15]=true; permissions[2][16]=false
C_GuildBank={IsGuildBankEnabled=yes}
GetNumGuildBankTabs=function() return #bankNames end
GetGuildBankTabInfo=function(tab) return bankNames[tab],123,true,true,999,999 end
GetGuildBankTabPermissions=function(tab)
    assert(permission==2)
    local p=access[tab]
    if tab==1 then return p.view and 1 or nil,p.deposit and 1 or nil,false,p.limit end
    return p.view,p.deposit,false,p.limit
end
SetGuildBankTabPermissions=function(tab,flag,value)
    assert(permission==2 and (flag==1 or flag==2)); writes=writes+1
    access[tab][flag==1 and "view" or "deposit"]=value
end
SetGuildBankTabItemWithdraw=function(tab,n)
    assert(permission==2); writes=writes+1; access[tab].limit=n
end
GetGuildBankWithdrawGoldLimit=function() return gold end
SetGuildBankWithdrawGoldLimit=function(n) assert(permission==2); writes=writes+1; gold=n end
view:Render(); assert(action("Bank permissions"))
local save=GuildControlSaveRank; GuildControlSaveRank=nil
view:Render(); assert(not action("Bank permissions"))
GuildControlSaveRank=function(name)
    if name then save(name); return end
    assert(permission==2); saves=saves+1
end
IsGuildLeader=no; view:Render(); assert(not action("Bank permissions"))
IsGuildLeader=yes; C_GuildBank.IsGuildBankEnabled=no; view:Render(); assert(not action("Bank permissions"))
C_GuildBank.IsGuildBankEnabled=yes; s.rows[1]:Click(); assert(not action("Bank permissions"))
s.rows[2]:Click(); click("Bank permissions")
assert(s.bankMode and #s.data==3 and s.inspectRank==2 and writes==0 and saves==0)
assert(action("Disable repairs") and action("Allow gold") and action("Gold per day"))
click("Gold per day"); submit("3.4"); assert(writes==0)
submit("10000000"); assert(writes==0)
submit("250"); assert(writes==0 and s.prompt.confirm:GetText()=="Confirm limit")
gold=135; submit(); assert(writes==0 and saves==0); s.prompt.cancel:Click()
view:Render(); click("Gold per day"); submit("250"); permission=3; submit()
assert(writes==1 and saves==1 and gold==250)
click("Disable repairs"); submit(); assert(not permissions[2][15] and not action("Gold per day"))
click("Allow gold"); submit(); assert(permissions[2][16] and action("Gold per day"))
s.rows[2]:Click(); assert(action("Allow view") and not action("Allow deposits") and not action("Stacks per day"))
click("Allow view"); assert(writes==1); permission=3; submit()
assert(access[1].view and writes==2 and not access[1].deposit)
click("Allow deposits"); s.prompt.cancel:Click(); assert(writes==2 and not access[1].deposit)
click("Allow deposits"); submit(); assert(access[1].deposit and writes==3)
s.rows[3]:Click(); click("Stacks per day"); submit("7"); assert(access[2].limit==6)
submit(); assert(access[2].limit==7 and writes==4 and saves==1)
click("Disable view"); bankNames[2]="Different"; submit(); assert(writes==4 and access[2].view)
s.prompt.cancel:Click(); view:Render(); click("Disable view")
TEST.combat=true; submit(); TEST.combat=false; assert(writes==4)
IsGuildLeader=no; submit(); assert(writes==4)
event("GUILD_RANKS_UPDATE"); assert(not s.bankMode and not s.prompt.execute)
IsGuildLeader=yes; s.rows[2]:Click(); click("Bank permissions"); s.rows[3]:Click()
click("Disable view"); ranks[2]="Renamed"; submit(); assert(writes==4)
event("GUILD_RANKS_UPDATE"); assert(not s.bankMode and not s.prompt.execute)
view:Close()
print("PASS: guild bank rank access, separate daily limits, confirmations, leader and identity checks")
