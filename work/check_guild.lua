-- TEST: Guild planner validates realm dates, keeps records apart and never silently evicts events
function GuildFixture()
    ResetTest()
    local FS=ForeverSuite
    local W,G=FS.modules.Workbench,FS.GuildTools
    local globals={"ForeverSuiteHub","GetGuildInfo","GetNormalizedRealmName","GetNumGuildMembers","GetGuildRosterInfo","GetNumGroupMembers","IsInRaid","UnitFullName","UnitIsConnected","C_DateAndTime","SendChatMessage","C_GuildInfo","GuildRoster"}
    local old={}
    for _,k in ipairs(globals) do old[k]=_G[k] end
    local f={guild="Night Guard",realm="Wild Realm",names={"Aria","Owl-WildRealm","Owl-Other","Vale"},reads=0,units={}}
    function f:restore()
        W.window:Hide(); W.guildRoster=nil; W.guildEvent=nil; W.guildPage=nil; W.guildPreview=nil
        for _,k in ipairs(globals) do _G[k]=old[k] end
        TEST.inGuild=false
    end
    ForeverSuiteHub={schemaVersion=2,characters={}}
    TEST.inGuild=true
    GetGuildInfo=function() return f.guild,"Officer",1,f.realm end
    C_DateAndTime={GetCurrentCalendarTime=function() return {year=2028,month=2,monthDay=28} end}
    GetNormalizedRealmName=function() return "WildRealm" end
    GetNumGuildMembers=function() return #f.names end
    GetGuildRosterInfo=function(i) f.reads=f.reads+1; return f.names[i],"Member",1,70,"Mage","City","PublicNote","OfficerSecret",true end
    GetNumGroupMembers=function() return f.size end
    IsInRaid=function() return f.raid or false end
    UnitFullName=function(unit) if f.units[unit] then return unpack(f.units[unit]) end end
    UnitIsConnected=function(unit) return unit~=f.offline end
    SendChatMessage=function() f.sent=true end
    C_GuildInfo=nil; GuildRoster=nil
    W.lastView=nil
    SlashCmdList.FOREVERSUITE("guild")
    assert(W.guildPage=="events" and W:Data().view=="Guild Tools" and W.activeOwner=="Guild")
    return f,FS,G,W,G:Identity()
end
local f,FS,G,W,key=GuildFixture()
assert(key=="WildRealm|Night Guard" and not FS.Hub:Data().guildEvents)
for _,bad in ipairs({"2027-02-29","2100-02-29","2027-13-01","2027-11-31","2027-1-01","2027-01-00"}) do
    assert(not G:Save(key,nil,"Raid",bad,"20:00",""))
end
assert(not G:Save(key,nil,"Raid","2028-02-29","24:00",""))
assert(not G:Save(key,nil,"Raid","2028-02-29","20:60",""))
assert(not G:Save(key,nil,"|Hlink","2028-02-29","20:00",""))
assert(not G:Save(key,nil,"    ","2028-02-29","20:00",""))
assert(not G:Save(key,nil,"Raid","2028-02-29","20:00","|cFF000000"))
assert(not FS.Hub:Data().guildEvents)
local ok,e=G:Save(key,nil,"Beta","2028-02-29","19:00","Gate")
assert(ok and G:Save(key,nil,"Old","2028-01-31","20:00",""))
assert(G:Save(key,nil,"Alpha","2028-02-28","20:00",""))
W:Refresh()
assert(W.rows[1].event.title=="Alpha" and W.rows[2].event==e and W.rows[3].past)
f.realm="Other"; W:Refresh()
assert(#W.rows==0 and not G:Save(key,e,"Stale",e.day,e.start,""))
f.realm="Wild Realm"; f.guild="Other"; W:Refresh(); assert(#W.rows==0)
f.guild="Night Guard"; W:Refresh(); assert(#W.rows==3)
for i=4,G.eventLimit do assert(G:Save(key,nil,"Raid"..i,e.day,e.start,"")) end
assert(not G:Save(key,nil,"Overflow",e.day,e.start,"") and G:Events(key)[1]==e)
assert(G:Save(key,e,"Changed",e.day,e.start,""))
FS.Hub.locked=true; assert(not G:Delete(key,e)); FS.Hub.locked=nil
assert(G:Delete(key,e)); assert(G:Save(key,nil,"Reuse",e.day,e.start,"")); assert(not G:Delete(key,e))
TEST.inGuild=false; W:Refresh()
assert(#W.rows==0 and not W.window.actionButtons[1]:IsShown())
f:restore()

-- TEST: Guild Tools forms, searchable sign-ups, attendance, private notes and event-only announcements
local f,FS,G,W,key=GuildFixture()
local E=FS.Extensions
local buttons=W.window.actionButtons
assert(buttons[1]:IsEnabled() and not buttons[2]:IsEnabled())
buttons[1]:Click()
local form=E.form
assert(form.edits[2]:GetText()=="2028-02-28")
form.edits[1]:SetText("Citadel"); form.edits[4]:SetText("Gate")
form.save:Click()
local event=W.guildEvent
assert(W.guildPage=="details" and event.title=="Citadel")
E:Data().guildNotes["Aria-WildRealm"]="MyPrivateNote"; E:Data().showPrivateNotes=true
buttons[1]:Click(); buttons[1]:Click()
assert(W.guildPage=="roster" and #W.rows==4 and f.reads==4)
for i=1,5 do W.ticker(nil,1) end
assert(f.reads==4)
W.window.search:SetText("Aria"); W.window.search.scripts.OnTextChanged()
assert(W.window.visibleRows==1)
W.window.cells[1]:Click()
buttons[1]:Click(); buttons[2]:Click(); buttons[3]:Click()
local member=event.members["Aria-WildRealm"]
assert(member.response=="yes" and member.role=="tank" and member.attendance=="present")
assert(G:Totals(event).tank==1 and not W.rows[1].text:find("Note"))
buttons[4]:Click(); assert(W.guildPage=="members" and W.window.search:GetText()=="")
W.window.cells[1]:Click(); buttons[3]:Click()
assert(member.attendance=="absent" and member.response=="yes")
buttons[4]:Click(); buttons[3]:Click()
assert(E.dialog:IsShown() and E.dialog.readOnly)
assert(E.dialog.edit:GetText()=="Citadel - 2028-02-28 at 20:00 realm time - Gate")
assert(not f.sent)
E.dialog.cancel:Click()
local exported=assert(FS.modules.Profiles:Export())
assert(not exported:find("Citadel") and not exported:find("MyPrivateNote") and not exported:find("Aria"))
buttons[4]:Click(); W.window.cells[1]:Click(); buttons[3]:Click()
form.edits[1]:SetText("New Citadel"); form.save:Click()
assert(event.title=="New Citadel" and event.members["Aria-WildRealm"]==member)
buttons[4]:Click(); W.window.cells[1]:Click(); buttons[4]:Click()
form.edits[1]:SetText("yes"); form.save:Click(); assert(form:IsShown() and G:Events(key)[event.id])
form.edits[1]:SetText("DELETE"); form.save:Click()
assert(not next(G:Events(key)) and E:Data().guildNotes["Aria-WildRealm"]=="MyPrivateNote")
f:restore()

-- TEST: Guild group preview only records connected guild members after a matching party or raid confirmation
local f,FS,G,W,key=GuildFixture()
local ok,e=G:Save(key,nil,"Raid","2028-03-01","21:00","")
assert(ok and G:Cycle(key,e,"Owl-Other","response"))
assert(G:Cycle(key,e,"Vale-WildRealm","response"))
f.size=4
f.units={player={"Aria",""},party1={"Owl","Other"},party2={"Guest","WildRealm"},party3={"Vale","WildRealm"}}
f.offline="party3"
W:Refresh(); W.window.cells[1]:Click()
local buttons=W.window.actionButtons
buttons[2]:Click(); buttons[1]:Click(); buttons[2]:Click()
assert(W.guildPage=="preview" and #W.rows==2 and not e.members["Aria-WildRealm"])
W.window.search:SetText("Aria"); W.window.search.scripts.OnTextChanged()
assert(W.window.visibleRows==1 and not buttons[1]:IsEnabled())
W:Perform(1); assert(G:Totals(e).present==0)
W.window.search:SetText(""); W.window.search.scripts.OnTextChanged()
assert(buttons[1]:IsEnabled())
f.units.party1={"Owl","Wild Realm"}
buttons[1]:Click()
assert(W.guildPage=="preview" and G:Totals(e).present==0)
buttons[2]:Click(); buttons[1]:Click()
assert(W.guildPage=="members" and G:Totals(e).present==2)
assert(e.members["Owl-WildRealm"].attendance=="present" and not e.members["Owl-Other"].attendance)
assert(not e.members["Guest-WildRealm"] and not e.members["Vale-WildRealm"].attendance)
f.raid=true; f.units={raid1={"Owl","Other"},raid2={"Guest"},raid3={"Owl","Other"}}
buttons[2]:Click()
assert(#W.rows==1)
TEST.combat=true
W:Perform(1); assert(not e.members["Owl-Other"].attendance and not W:RefreshOnTick())
TEST.combat=false; buttons[1]:Click()
assert(G:Totals(e).present==3 and e.members["Owl-Other"].response=="yes")
f.raid=false; f.size=1; assert(not next(G:Group()))
f:restore()

-- TEST: Raid preparation stays with its event, rejects stale saves and shares the normal readiness checks
local f,FS,G,W,key=GuildFixture()
local E=FS.Extensions
local ok,e=G:Save(key,nil,"Citadel","2028-03-02","19:00","")
assert(ok and E:SavePreparation("Citadel",25,1,100))
W:Refresh(); W.window.cells[1]:Click()
local buttons=W.window.actionButtons
buttons[2]:Click(); buttons[2]:Click()
assert(#W.rows==3 and W.guildPage=="prep" and e.targets.durability==75)
buttons[2]:Click()
local form=E.form
form.edits[1]:SetText("101"); form.save:Click()
assert(form:IsShown() and e.targets.durability==75)
form.edits[1]:SetText("90"); form.save:Click()
assert(e.targets.durability==90 and E:PreparationTargets("Citadel").durability==25)
buttons[3]:Click(); form.edits[1]:SetText("88"); form.edits[2]:SetText("5"); form.save:Click()
assert(e.supplies[88]==5 and W.rows[4].item==88 and not E:Data().checklists.Citadel)
W.window.cells[4]:Click(); buttons[3]:Click(); form.edits[2]:SetText("0"); form.save:Click()
assert(#W.rows==3 and not e.supplies[88])
assert(not G:Supply(key,e,"-4",1) and not G:Supply(key,e,1,1.5))
buttons[3]:Click(); form.edits[1]:SetText("88")
f.guild="Changed"; form.save:Click(); assert(form:IsShown() and not e.supplies[88])
form.cancel:Click(); assert(W.guildPage=="events" and #W.rows==0)
f:restore()

-- TEST: Guild Tools bounds member and item records, drops cleared entries and invalidates roster on demand
local f,FS,G,W,key=GuildFixture()
local ok,e=G:Save(key,nil,"Raid","2028-03-01","21:00","")
assert(ok and not G:Cycle(key,e,"Guest-WildRealm","role"))
local name="Aria-WildRealm"
for i=1,4 do assert(G:Cycle(key,e,name,"response")) end
assert(not next(e.members))
for i=1,G.memberLimit do e.members["Player"..i]={response="yes"} end
assert(not G:Cycle(key,e,name,"role"))
f.size=2; f.units={player={"Aria"},party1={"Owl","Other"}}
e.members.Player1=nil
assert(not G:MarkGroup(key,e,G:Group()) and G:Totals(e).present==0)
for i=1,G.supplyLimit do assert(G:Supply(key,e,i,1)) end
assert(not G:Supply(key,e,101,2) and G:Supply(key,e,1,2))
W:Refresh(); W.window.cells[1]:Click()
local buttons=W.window.actionButtons
buttons[2]:Click(); buttons[1]:Click(); buttons[1]:Click()
local reads=f.reads
f.names[5]="New"
FS.modules.Guild:Event("GUILD_ROSTER_UPDATE")
assert(f.reads==reads)
W.ticker(nil,1)
assert(f.reads==reads+5 and W.guildRoster["New-WildRealm"])
f:restore()

-- TEST: A 1000-member roster rechecks one name per new entry, reuses rows and avoids combat scans
local f,FS,G,W,key=GuildFixture()
for i=1,1000 do f.names[i]=("Player%04d"):format(i) end
local ok,e=G:Save(key,nil,"Raid","2028-03-01","21:00","")
assert(ok)
W:Refresh(); W.window.cells[1]:Click()
local buttons=W.window.actionButtons
buttons[2]:Click(); buttons[1]:Click(); buttons[1]:Click()
local rows=W.rows
assert(#rows==1000 and f.reads==1000)
W.window.cells[1]:Click(); buttons[1]:Click(); buttons[2]:Click(); buttons[3]:Click()
assert(f.reads==1001 and rows==W.rows and rows[1].text:find("Going") and rows[1].text:find("Present"))
f.names[2],f.names[3]=f.names[3],f.names[2]
W.window.cells[2]:Click(); buttons[1]:Click()
assert(not e.members["Player0002-WildRealm"] and not e.members["Player0003-WildRealm"])
local before=f.reads
TEST.combat=true
FS.modules.Guild:Event("GUILD_ROSTER_UPDATE")
for i=1,30 do W.ticker(nil,1) end
assert(f.reads==before)
TEST.combat=false; W:Event("PLAYER_REGEN_ENABLED")
assert(f.reads==before+1000 and W.guildRoster)
W.window:Hide(); assert(not W.guildRoster and #W.rows==0)
W:ShowWindow(); assert(#W.rows==1000)
W:Choose("Guild notes")
assert(not W.guildRoster and not W.guildEvent)
f:restore()
