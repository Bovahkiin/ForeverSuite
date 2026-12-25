-- TEST: Daily activity captures personal loot, gains across level-up, turn-ins and successful encounters once
local FS,F=LootFeedFixture()
local S,E=FS.Statistics,FS.Extensions
local old={ForeverSuiteHub,GetServerTime,UnitXP,UnitXPMax,UnitLevel,E.xp}
ForeverSuiteHub={schemaVersion=2,characters={}}
GetServerTime=function() return 1798113600 end
local xp,level=950,8
UnitXP=function() return xp end; UnitXPMax=function() return 1000 end; UnitLevel=function() return level end
S:Checkpoint()
E:ResetXP(); level=9; xp=30; E:ObserveXP(); E:ObserveXP(); E:ResetXP()
local owner=FS.Hub:Characters()[E:CharacterKey()]
local today=S:Today()
FS.events.scripts.OnEvent(FS.events,'QUEST_TURNED_IN',555)
FS.events.scripts.OnEvent(FS.events,'QUEST_TURNED_IN',0)
E.events.scripts.OnEvent(E.events,'ENCOUNTER_END',1,'Boss',2,5,0)
E.events.scripts.OnEvent(E.events,'ENCOUNTER_END',1,'Boss',2,5,1)
F:Data().showInCombat=false; TEST.combat=true
F:Event('CHAT_MSG_LOOT',FeedItem(33,3)); F:Event('CHAT_MSG_LOOT',FeedItem(33,2))
F:Event('CHAT_MSG_LOOT','Friend receives loot: |Hitem:33|h[Other]|hx3.')
F:Event('CHAT_MSG_LOOT','You create: |Hitem:33|h[Crafted]|hx8.')
F:Event('CHAT_MSG_MONEY','You loot 2 Gold, 1 Silver.')
TEST.combat=false; F:Event('GET_ITEM_INFO_RECEIVED',33,true)
local row=owner.activity[today]
assert(row.xp==80 and row.quests==1 and row.bosses==1 and row.items==5 and row.money==20100)
assert(#F.history==0 and E.xp.gained==0)
assert(not FS.modules.Profiles:Snapshot().activity)
FS.modules.Profiles:PersistCurrent()
assert(FS.modules.Profiles:Save('Stats fixture') and FS.modules.Profiles:Load('Default'))
assert(FS.Hub:Characters()[E:CharacterKey()].activity[today].items==5)
S:Checkpoint(true); F:StopCapture()
ForeverSuiteHub,GetServerTime,UnitXP,UnitXPMax,UnitLevel,E.xp=unpack(old,1,6)

-- TEST: Statistics online time splits at UTC midnight, excludes offline time and handles locked hubs and retention
ResetTest(); local FS=ForeverSuite; local S=FS.Statistics
local old={ForeverSuiteHub,GetServerTime,GetTime}
local day=20800; local now=day*86400-20; local cursor=1000
GetServerTime=function() return now end; GetTime=function() return cursor end
local key=FS.Extensions:CharacterKey()
local alt={activity={[day-90]={xp=25},[day-89]={xp=40},bad=2}}
ForeverSuiteHub={schemaVersion=2,characters={Alt=alt}}
S:Checkpoint()
local owner=FS.Hub:Characters()[key]
now=now+50; cursor=cursor+50; S:Checkpoint(); S:Checkpoint()
assert(owner.activity[day-1].online==20 and owner.activity[day].online==30)
assert(not alt.activity[day-90] and alt.activity[day-89].xp==40 and not alt.activity.bad)
S:Checkpoint(true); now=now+500; cursor=cursor+500; S:Checkpoint()
now=now+30; cursor=cursor+30; S:Checkpoint(true)
assert(owner.activity[day].online==60)
FS.Hub.locked=true
S:Record('money',9000); S:Checkpoint()
assert(not owner.activity[day].money)
FS.Hub.locked=nil; S:Record('xp',-1); assert(not owner.activity[day].xp)
assert(S:Aggregate(0,day+2,nil,false).Alt.xp==40)
S:Checkpoint(true); ForeverSuiteHub,GetServerTime,GetTime=unpack(old,1,3)

-- TEST: Statistics Dashboard filters account, realm, character, day and exact UTC dates and restores other tools
ResetTest(); local FS=ForeverSuite; local S,W=FS.Statistics,FS.modules.Workbench
local old={ForeverSuiteHub,GetServerTime,date}
date=os.date; GetServerTime=function() return 1798113600 end
local day=S:Today(); local key=FS.Extensions:CharacterKey()
ForeverSuiteHub={schemaVersion=2,characters={
    [key]={activity={[day]={online=30,xp=20},[day-1]={online=20,xp=5},[day-18]={xp=10}}},
    ['Pilot-West']={activity={[day-1]={online=20,xp=90,quests=2,items=4,money=20202},[day]={xp=-5,quests='bad'}}},
    ['Pilot-East']={activity={[day]={online=5,xp=10}}},Unknown={level=10}}}
S.first=nil; S.last=nil; S.character=nil; S.byDay=false; S.period=7; S.metric='online'
SlashCmdList.FOREVERSUITE('stats')
local f=W.window; local p=f.statistics
assert(f:IsShown() and p:IsShown() and #W.rows==3 and S.totals.xp==125 and W.rows[1].character==key)
p.buttons[2]:Click()
assert(W.rows[1].character=='Pilot-West' and W.rows[1].fraction==1 and W.rows[2].fraction<1)
assert(f.cells[1].statsBar:IsShown() and p.buttons[2].mark:IsShown() and not p.buttons[1].mark:IsShown())
f.search:SetText('West'); f.search.scripts.OnTextChanged(f.search)
assert(#W.rows==1 and S.totals.xp==90 and S.totals.quests==2)
f.cells[1]:Click()
assert(S.character=='Pilot-West' and #W.rows==1 and W.rows[1].day==day-1 and f.search:GetText()=='')
f.actionButtons[3]:Click(); assert(not S.character and S.byDay)
f.actionButtons[4]:Click(); assert(not S.byDay and #W.rows==3)
f.actionButtons[4]:Click(); assert(S.byDay and #W.rows==2 and W.rows[1].day==day)
f.actionButtons[1]:Click(); assert(S.period==30 and #W.rows==3 and S.totals.xp==135)
f.actionButtons[2]:Click()
local form=FS.Extensions.form
assert(form:IsShown() and form.edits[2]:GetText()=='2026-12-24')
form.edits[1]:SetText('2026-02-31'); form.save:Click(); assert(form:IsShown() and not S.first)
form.edits[1]:SetText('2026-12-24'); form.edits[2]:SetText('2026-12-23'); form.save:Click(); assert(form:IsShown())
form.edits[2]:SetText('2026-12-24'); form.save:Click()
assert(not form:IsShown() and f:IsShown() and S.totals.xp==30 and #W.rows==1)
f.actionButtons[3]:Click(); assert(S.character==key and S.totals.xp==20)
assert(not S:SetDates('2026-12-25','2026-12-25'))
assert(S:SetDates('2026-12-20','2026-12-21')); W:Refresh(); assert(#W.rows==0 and f.emptyTitle:IsShown())
W:Choose('Performance'); assert(not p:IsShown() and not f.cells[1].statsBar:IsShown())
W.window:Hide(); S:Checkpoint(true)
S.first=nil; S.last=nil; S.character=nil; S.byDay=false; S.period=7; S.metric='online'
ForeverSuiteHub,GetServerTime,date=unpack(old,1,3)

-- TEST: Statistics dashboard scales under maximum typography and uses paginated bars without combat polling
ResetTest()
local FS=ForeverSuite; local S,W=FS.Statistics,FS.modules.Workbench
local old={ForeverSuiteHub,GetServerTime,date}
local width,height=UIParent:GetWidth(),UIParent:GetHeight()
date=os.date; GetServerTime=function() return 1798113600 end
local day=S:Today()
ForeverSuiteHub={schemaVersion=2,characters={}}
for i=1,49 do
    local daily={}
    for offset=0,89 do daily[day-offset]={online=i*30,xp=i,quests=1,items=1,money=22788,bosses=1} end
    ForeverSuiteHub.characters['Stats'..i..'-Realm']={activity=daily,lastSeen=GetServerTime()}
end
S.period=90; S.metric='xp'; S.character=nil; S.byDay=false
FS:ShowWorkspacePage('home'); FS:ClearModuleFilter()
local d=FS.Workspace.dashboard
d.edit:Click(); d.cards.statistics.add:Click(); d.edit:Click()
d.cards.statistics:Click()
local f=W.window
assert(W:Data().view=='Statistics Dashboard' and #W.rows==49 and S.totals.quests==49*90)
assert(S.totals.xp==110250 and f.next:IsShown())
f.next:Click(); assert(W.page==2 and f.cells[1].row.value==40*90)
for _,size in ipairs({12,18,24}) do
    UIParent:SetSize(800,450); FS.db.typography.global.size=size; FS.Typography:Apply(); W:Refresh()
    local p=f.statistics
    assert(f:GetScale()*f:GetHeight()<=450 and -p.point[3]+p:GetHeight()<-f.search.point[3])
    for i,b in ipairs(p.buttons) do
        assert(b.point[2]+b:GetWidth()<=p:GetWidth() and -b.point[3]+b:GetHeight()<=p:GetHeight())
        if i>3 then local above=p.buttons[i-3]; assert(-above.point[3]+above:GetHeight()<-b.point[3]) end
    end
end
S.dirty=true; S.refreshed=GetTime()-6; TEST.combat=true
assert(not W:RefreshOnTick()); TEST.combat=false; assert(W:RefreshOnTick())
W:Refresh(); assert(not W:RefreshOnTick())
f:Hide(); S:Checkpoint(true)
S.period=7; S.metric='online'
ForeverSuiteHub,GetServerTime,date=unpack(old,1,3)
UIParent:SetSize(width,height); FS.db.typography.global.size=0; FS.Typography:Apply()
