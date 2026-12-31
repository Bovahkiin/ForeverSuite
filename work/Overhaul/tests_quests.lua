local Q,T=FS.modules.Quests,FS.Themes
local function matches(a,b) return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local db=Q:Data()
db.tracker=true; db.nearby=false; db.smartRoute=false; db.hideComplete=false; db.collapsed={}
Q.rows={
    {id=411,index=1,title="Long journey",distance=682,objectives={"Talk","Collect"},
        details={{text="Talk",done=true},{text="Collect",have=1,need=4}}},
    {id=412,index=2,title="Delivered",distance=23,details={},complete=true},
    {id=413,index=3,title="No location",details={}},
    {index=4,title="Legacy quest",details={{text=string.rep("Explore ",14)}},distance=1600},
}
Q.focusID=411; Q.trackerPage=1; Q:UpdateTracker(true)
local f=Q.tracker
local a,b,c=unpack(f.cards)
assert(f.total==4 and f.page:IsShown() and a.focused and a.icon.texture:find("Pin.png",1,true))
assert(a.heading.row==Q.rows[1] and a.lines[1].done and not a.lines[2].done)
assert(a.progress.value==.625 and a.percent:GetText()=="63%" and a.distance:GetText()=="682y")
assert(b.progress.value==1 and b.lines[1]:GetText()==FS.L.M_QUESTS_READY_TO_TURN_IN)
assert(not c.progress:IsShown() and not c.distance:IsShown() and not c.percent:IsShown())
assert(a.title:GetWidth()+a.title.point[4]<a.map.point[4])
local height=f:GetHeight()
Click(a.fold)
assert(db.collapsed[411] and f:GetHeight()<height and not a.progress:IsShown() and not a.lines[1]:IsShown() and not a.map:IsShown())
Click(a.fold)
assert(f:GetHeight()==height and a.map:IsShown() and a.progress:IsShown())
Click(f.next)
assert(f.current==2 and not b:IsShown() and not a.map:IsShown() and not a.fold:IsShown())
assert(a.distance:GetText()=="1.6k" and a.lines[1]:GetHeight()>22)
f.scripts.OnMouseWheel(f,1)
assert(f.current==1 and b:IsShown() and c:IsShown())
local frames=#TEST.frames
local previous=a.title.point
Q.rows[1].distance=1400
for _=1,25 do Q:UpdateTracker(true) end
assert(a.distance:GetText()=="1.4k" and previous==a.title.point and #TEST.frames==frames)
Q.rows[1].details[2].have=3; Q:UpdateTracker(true)
assert(a.progress.value==.875 and a.percent:GetText()=="88%")
TEST.combat=true
Click(b.heading); Click(b.map)
assert(Q.focusID==411)
TEST.combat=false
db.hideComplete=true; Q:UpdateTracker(true)
assert(f.total==3 and not f.page:IsShown() and b.row==Q.rows[3])
db.nearby=true; db.smartRoute=true; Q.focusID=nil; Q:UpdateTracker(true)
assert(f.route.active and a.rank:IsShown() and not a.icon:IsShown())
local host=CreateFrame("Frame",nil,UIParent); host:SetSize(154,176)
local function shaded(c) return {.84+.16*c[1],.84+.16*c[2],.84+.16*c[3]} end
local sample=Q:DrawTrackerSample(host,false)
assert(not sample.mouse and not sample.route.mouse and not sample.cards[1].heading:GetScript("OnClick"))
assert(sample:GetHeight()*sample:GetScale()<=176 and sample:GetWidth()*sample:GetScale()<=154)
assert(sample.cards[1].progress.value==.75 and sample.cards[3].progress.value==1)
local total=#TEST.frames
for _,theme in ipairs({1,3,false,T:Palette(4)}) do
    assert(Q:DrawTrackerSample(host,theme)==sample)
    assert(matches(sample.icon.color,shaded(T:Palette(theme).accent)))
    assert(matches(sample.cards[2].progress.barColor,T:Palette(theme).accent))
end
assert(#TEST.frames==total and Q.tracker==f and Q.rows[1].id==411)
local old=T.custom
T.custom=T:Palette(2); Q:RefreshTrackerTheme()
assert(matches(f.icon.color,shaded(T.custom.accent)) and matches(a.progress.barColor,T.custom.accent))
assert(matches(sample.icon.color,shaded(T:Palette(4).accent)))
T.custom=old; Q:RefreshTrackerTheme()
Q.rows={}; Q:UpdateTracker(true)
assert(f.empty:IsShown() and not a:IsShown() and not f.next:IsShown())
print("PASS: Eclipse quest cards, progress, controls, combat, cache and isolated scaled preview")
local layout=FS.LayoutPresets:CreatePreview(UIParent)
local visual=layout.parts.QuestTracker.frame.visual
for i=1,4 do
    FS.LayoutPresets:Preview(layout,"Minimal",i)
    local tracker=visual.art.trackerSample
    assert(matches(tracker.cards[2].progress.barColor,T:Palette(i).accent))
    assert(visual:GetHeight()==352 and visual:GetWidth()==308)
end
print("PASS: quest tracker samples in layout presets")

-- Unknown ownership, a stale request or a disconnected member must not
-- trigger transmission of live objective data.
local replies,matching,online={},nil,true
C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,
    SendAddonMessage=function(_,body) replies[#replies+1]=body end}
IsInRaid=function() return false end; IsInGroup=function() return false end
UnitExists=function(unit) return unit=="party1" end
UnitFullName=function() return "Scout","Home" end
UnitIsConnected=function() return online end
C_QuestLog={IsUnitOnQuest=function(unit,id)
    if matching=="error" then error("unavailable") end
    if unit=="party1" and id==201 then return matching end
end}
db.partyProgress=true; Q:SyncParty()
Q.byID={[201]={id=201,details={{have=2,need=3}}}}
local evt=Q.partyEvents
local function receive()
    TEST.now=TEST.now+2
    evt:GetScript("OnEvent")(evt,"CHAT_MSG_ADDON","FSQuest1","Q:201","PARTY","Scout-Home")
end
receive(); matching=false; receive(); matching="error"; receive(); assert(#replies==0)
matching=true; receive(); assert(#replies==1 and replies[1]=="P:201:2/3")
TEST.now=TEST.now+2; matching=nil; Q.byID[201].complete=true; Q:PartyChanges(); assert(#replies==1)
matching=true; receive(); assert(#replies==2 and replies[2]=="P:201:D")
TEST.now=TEST.now+2; online=false; Q.byID[201].complete=false; Q:PartyChanges(); assert(#replies==2)
online=true; receive(); assert(#replies==3)
TEST.now=TEST.now+2; Q.byID[201].complete=true; Q:PartyChanges(); assert(#replies==4)
print("PASS: party progress requires verified matching quests on request and follow-up")
