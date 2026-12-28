-- TEST: Forever PLAYER_SWING shows only active weapons, tracks both hands and leaves previews clean
ResetTest()
local FS=ForeverSuite
local C,L=FS.modules.Combat,FS.Layout
local old,instant,speed=C_SwingTimer,C_Item.GetItemInfoInstant,UnitAttackSpeed
C_SwingTimer={}
local loc={"INVTYPE_WEAPONMAINHAND","INVTYPE_SHIELD","INVTYPE_RANGEDRIGHT","INVTYPE_WEAPONOFFHAND"}
local lookups=0
C_Item.GetItemInfoInstant=function(id) lookups=lookups+1; return id,nil,nil,loc[id],nil,id==2 and 4 or 2 end
TEST.equipment={[16]={id=1},[17]={id=2},[18]={id=3}}
C:Data().swingTimer=true; C:SettingsChanged()
local f,e=C.swingFrame,C.swingEvents
local function fire(...) e:GetScript("OnEvent")(e,...) end
assert(e.events.PLAYER_SWING and not e.events.COMBAT_LOG_EVENT_UNFILTERED)
TEST.combat=true
fire("PLAYER_REGEN_DISABLED"); fire("PLAYER_SWING",1.7,1)
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
fire("PLAYER_SWING",2.4,0)
local before=lookups
fire("PLAYER_SWING",2.4,0); assert(lookups==before)
fire("PLAYER_EQUIPMENT_CHANGED",16,true)
fire("PLAYER_SWING",2.4,0); assert(lookups==before+1)
assert(f:IsShown() and f.mainBar:IsShown() and not f.offBar:IsShown() and not f.rangedBar:IsShown())
TEST.now=TEST.now+.6; f:GetScript("OnUpdate")(f,.6)
assert(f.mainBar.timer:GetText()=="1.8")
UnitAttackSpeed=function() return 1.2,1.4 end
fire("UNIT_ATTACK_SPEED","player"); assert(f.mainBar.timer:GetText()=="0.9")
TEST.equipment[17]={id=4}; fire("PLAYER_EQUIPMENT_CHANGED",17,true)
fire("PLAYER_SWING",1400,1)
assert(f.offBar.timer:GetText()=="1.4" and f.mainBar.timer:GetText()=="0.9")
TEST.now=TEST.now+1; f:GetScript("OnUpdate")(f,1)
assert(not f.mainBar:IsShown() and f.offBar:IsShown() and f:GetHeight()==28)
fire("PLAYER_SWING",2.8,2)
assert(not f.offBar:IsShown() and f.rangedBar:IsShown())
fire("STOP_AUTOREPEAT_SPELL"); assert(not f:IsShown())
fire("PLAYER_SWING",2.8,2); assert(f.rangedBar:IsShown())
TEST.equipment[18]=nil; fire("PLAYER_EQUIPMENT_CHANGED",18,false); fire("PLAYER_SWING",2.8,2)
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
fire("PLAYER_SWING",2.1,0); TEST.now=TEST.now+3; f:GetScript("OnUpdate")(f,3)
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
TEST.combat=false; C:Data().swingTimer=false; C:SettingsChanged()
L:Start(); assert(f:IsShown() and f.mainBar:IsShown() and f.offBar:IsShown() and f.rangedBar:IsShown() and not f:GetScript("OnUpdate"))
for _,mode in ipairs({"solo","party","raid"}) do
    L:SetStudioMode(mode)
    assert(f:IsShown() and L.handles.SwingTimer:IsShown() and f:GetHeight()==66)
end
L:Stop(); assert(not f:IsShown() and not e.events.PLAYER_SWING)
local p=FS.LayoutPresets:CreatePreview(UIParent)
p:Show(); FS.LayoutPresets:Preview(p,"Minimal")
assert(p.parts.SwingTimer.frame:IsShown() and p.parts.SwingTimer.frame.visual.rangedBar)
FS.LayoutPresets:PreviewSettings(p,{layout={preset="Compact"}})
assert(p.parts.SwingTimer.frame:IsShown())
C_SwingTimer,C_Item.GetItemInfoInstant,UnitAttackSpeed=old,instant,speed

-- TEST: Gear ratings use the compared ring and both replaced weapon slots, raw fallback and no bag scan conversions
ResetTest()
local G=ForeverSuite.modules.GearAdvisor
TEST.units.player={name="Iris",class="WARRIOR",level=60}
local info,stats,rating,bonus,index=C_Item.GetItemInfo,C_Item.GetItemStats,GetCombatRating,GetCombatRatingBonusForCombatRatingValue,CR_CRIT_MELEE
local savedLink=GetInventoryItemLink
GetInventoryItemLink=function(_,slot)
    local item=TEST.equipment[slot]
    return item and "item:"..item.id
end
local calls=0
CR_CRIT_MELEE=41
GetCombatRating=function(i) assert(i==41); return 20 end
GetCombatRatingBonusForCombatRatingValue=function(i,r) calls=calls+1; return r*r/100 end
local slot="INVTYPE_FINGER"
C_Item.GetItemInfo=function(link) return "Test",link,2,1,1,"","",1,slot end
C_Item.GetItemStats=function(link)
    local n=tonumber(link:match("%d+"))
    return {ITEM_MOD_STRENGTH_SHORT=n,ITEM_MOD_CRIT_RATING_SHORT=n}
end
TEST.equipment={[11]={id=8},[12]={id=3},[16]={id=8},[17]={id=3}}
G:Data().preset="Strength"; G:Data().ratingChanges=true
assert(G:Compare("item:10").stats==nil and calls==0)
local tip=CreateFrame("Frame")
tip.GetItem=function() return "Test","item:10" end
G:Tooltip(tip)
assert(calls==2 and table.concat(tip.lines):find("Crit  +7  (+3.29%)",1,true),calls.." "..table.concat(tip.lines," / "))
slot="INVTYPE_2HWEAPON"; tip.lines={}; tip.fsAdvisorLink=nil
G:Tooltip(tip)
assert(table.concat(tip.lines):find("Crit  -1  (-0.39%)",1,true))
GetCombatRatingBonusForCombatRatingValue=nil; tip.lines={}; tip.fsAdvisorLink=nil
G:Tooltip(tip); assert(table.concat(tip.lines):find("Crit  -1",1,true) and not table.concat(tip.lines):find("-0.39",1,true))
GetInventoryItemLink=savedLink
C_Item.GetItemInfo,C_Item.GetItemStats,GetCombatRating,GetCombatRatingBonusForCombatRatingValue,CR_CRIT_MELEE=info,stats,rating,bonus,index

-- TEST: Party markers require a known friendly dispel and skip restricted data and raid events
ResetTest()
local FS=ForeverSuite
local U=FS.modules.UnitFrames
local old,known,auras,secret=IsInRaid,IsPlayerSpell,C_UnitAuras,issecretvalue
local raid,learned,kind,scans=false,false,"Magic",0
local marker={}
issecretvalue=function(x) return x==marker end
IsInRaid=function() return raid end
IsPlayerSpell=function(id) return learned and id==527 end
C_UnitAuras={GetAuraDataByIndex=function(unit,i,filter)
    scans=scans+1; if i==1 and filter=="HARMFUL" then return {dispelName=kind} end
end}
TEST.units.party1={name="Iris",health=90,maxHealth=100}
FS.db.unitFrames.dispelMarkers=true; U:SettingsChanged()
local e=U.dispelEvents
assert(not e.events.UNIT_AURA)
learned=true; e.scripts.OnEvent(e,"SPELLS_CHANGED")
local label=U.frames.party1.dispelMarker
assert(e.events.UNIT_AURA and label:GetText()=="M" and label.shown)
TEST.combat=true; scans=0
e.scripts.OnEvent(e,"UNIT_AURA","raid1"); assert(scans==0)
kind=marker; e.scripts.OnEvent(e,"UNIT_AURA","party1"); assert(not label.shown)
kind="Poison"; e.scripts.OnEvent(e,"UNIT_AURA","party1"); assert(not label.shown)
kind="Magic"; e.scripts.OnEvent(e,"UNIT_AURA","party1"); assert(label.shown)
raid=true; e.scripts.OnEvent(e,"GROUP_ROSTER_UPDATE"); assert(not label.shown and not e.events.UNIT_AURA)
TEST.combat=false; FS.db.unitFrames.dispelMarkers=false; U:SettingsChanged()
IsInRaid,IsPlayerSpell,C_UnitAuras,issecretvalue=old,known,auras,secret

-- TEST: Quest objective sharing is opt-in, party-only, throttled and does not travel in a profile
ResetTest()
local FS=ForeverSuite
local Q=FS.modules.Quests
local oldChat,oldRaid,oldFull,oldLog,owned=C_ChatInfo,IsInRaid,UnitFullName,C_QuestLog,GameTooltip.IsOwned
local messages={}
C_ChatInfo={RegisterAddonMessagePrefix=function() return true end,SendAddonMessage=function(tag,body,channel)
    assert(tag=="FSQuest1" and channel=="PARTY"); messages[#messages+1]=body
end}
UnitFullName=function(unit) return UnitName(unit),"Realm" end
IsInRaid=function() return false end
TEST.units.party1={name="Iris"}
local row={id=101,details={{have=2,need=6},{done=true}}}
local b={row=row}
GameTooltip.IsOwned=function() return false end
local e=Q.partyEvents
local function receive(body,sender,channel)
    e.scripts.OnEvent(e,"CHAT_MSG_ADDON","FSQuest1",body,channel or "PARTY",sender or "Iris-Realm")
end
Q:PartyTooltip(b); assert(#messages==0 and not e.events.CHAT_MSG_ADDON)
Q:Data().partyProgress=true; Q:SettingsChanged()
assert(FS.modules.Profiles:Snapshot().quests.partyProgress==nil)
C_QuestLog={IsUnitOnQuest=function() return true end}
Q.byID={[101]=row}
Q:PartyTooltip(b); Q:PartyTooltip(b); assert(#messages==1 and messages[1]=="Q:101")
receive("Q:101","Iris-Other"); receive("Q:101",nil,"RAID"); receive("Q:999"); assert(#messages==1)
receive("Q:101"); receive("Q:101"); assert(#messages==2 and messages[2]=="P:101:2/6,D")
receive("P:101:|cffeeddcc"); assert(not e.received[101])
receive("P:101:3/6,D"); GameTooltip.lines={}; Q:PartyTooltip(b)
assert(table.concat(GameTooltip.lines):find("1. 3/6   2. Done",1,true))
TEST.now=TEST.now+2; Q:PartyChanges(); assert(#messages==2)
row.details[1].have=4; Q:PartyChanges(); assert(messages[3]=="P:101:4/6,D")
TEST.combat=true; TEST.now=TEST.now+6; Q:PartyTooltip(b); receive("Q:101"); assert(#messages==3)
TEST.combat=false; IsInRaid=function() return true end; Q:PartyTooltip(b); receive("Q:101"); assert(#messages==3)
e.scripts.OnEvent(e,"GROUP_ROSTER_UPDATE"); assert(not next(e.received))
Q:Data().partyProgress=false; Q:SyncParty(); assert(not e.events.CHAT_MSG_ADDON)
C_ChatInfo,IsInRaid,UnitFullName,C_QuestLog,GameTooltip.IsOwned=oldChat,oldRaid,oldFull,oldLog,owned

-- TEST: Target interrupt feedback follows learned usable spells, cast locks, channels and restricted data
ResetTest()
local FS=ForeverSuite
local C,U=FS.modules.Cooldowns,FS.modules.UnitFrames
assert(not C:RefreshOnEvent("SPELL_UPDATE_USABLE") and C:RefreshOnEvent("SPELL_UPDATE_COOLDOWN"))
local oldSpell,cast,channel,player,secret,attack,oldClass=C_Spell,UnitCastingInfo,UnitChannelInfo,IsPlayerSpell,issecretvalue,UnitCanAttack,UnitClass
TEST.units.target={name="Enemy",enemy=true,health=90,maxHealth=100}
UnitCanAttack=function() return true end
UnitClass=function() return "Rogue","ROGUE" end
local expire,learned,locked,channeling,marker=0,true,false,false,{}
issecretvalue=function(x) return x==marker end
UnitCastingInfo=function() if not channeling then return "Bolt",nil,1,TEST.now*1000,TEST.now*1000+3000,nil,nil,locked,20 end end
UnitChannelInfo=function() return "Rain",nil,2,TEST.now*1000,TEST.now*1000+3000,nil,locked,21 end
IsPlayerSpell=function(id) return learned and id==1766 end
C_Spell={GetSpellCooldown=function() return {startTime=TEST.now,duration=expire,isEnabled=true} end,
    IsSpellUsable=function() return learned end, GetSpellTexture=function() return 123 end}
local f=U.frames.target; f:Show()
C:Data().interruptReady=true
U:RefreshCast("target"); assert(f.cast.kick and f.cast.kick:IsShown() and f.cast.kick.texture==123)
expire=3; C:Event("SPELL_UPDATE_COOLDOWN"); assert(not f.cast.kick:IsShown())
expire=0; C:Event("SPELL_UPDATE_COOLDOWN"); assert(f.cast.kick:IsShown())
locked=true; U:RefreshCast("target"); assert(not f.cast.kick:IsShown())
channeling=true; locked=false; U:RefreshCast("target"); assert(f.cast.kick:IsShown())
locked=marker; U:RefreshCast("target"); assert(not f.cast.kick:IsShown())
locked=false; expire=marker; U:RefreshCast("target"); assert(not f.cast.kick:IsShown())
learned=false; expire=0; U:RefreshCast("target"); assert(not f.cast.kick:IsShown())
C:Data().interruptReady=false
C_Spell,UnitCastingInfo,UnitChannelInfo,IsPlayerSpell,issecretvalue,UnitCanAttack,UnitClass=oldSpell,cast,channel,player,secret,attack,oldClass

-- TEST: Aura priority respects the limit, stable ties, overlapping rules, secret indices and the Designer example
ResetTest()
local FS=ForeverSuite
local N=FS.modules.Nameplates
local db=FS.db.nameplates
local old,secret,access=C_UnitAuras,issecretvalue,C_Secrets
local marker={}; issecretvalue=function(x) return x==marker end
local calls,blocked=0,0
C_Secrets={ShouldUnitAuraIndexBeSecret=function(_,i) return i==2 end}
C_UnitAuras={GetAuraDataByIndex=function(_,i)
    calls=calls+1
    if i==2 then blocked=blocked+1 end
    return {spellId=i==1 and marker or i,icon=100+i,isStealable=i==3,sourceUnit=i>=4 and i<=6 and "player" or "target"}
end}
FS.db.extras.importantSpells[5]=true
db.auraType="Buffs"; db.auraPriority="Important > Mine > Dispel"; db.auraStrict=true; db.auraCount=4
local f=N:CreateCanvas(UIParent)
N:RefreshAuras(f,"target",db,true)
assert(blocked==0 and calls==39 and f.visibleAuras==4)
assert(f.auras[1].icon.texture==105 and f.auras[1].rule=="Important")
assert(f.auras[2].icon.texture==104 and f.auras[3].icon.texture==106 and f.auras[4].rule=="Dispel")
db.auraPriority="Dispel > Mine > Important"; db.auraCount=1
N:RefreshAuras(f,"target",db,true); assert(f.visibleAuras==1 and f.auras[1].icon.texture==103)
local before=calls; N:RefreshAuras(f,"target",db,false); assert(f.visibleAuras==0 and calls==before)
local editor=N:CreateDesigner(); editor:Show(); N:EditorGroup(4)
assert(editor.ruleSample:GetText():find("Dispel") and editor.preview.auras[1]:IsShown() and not editor.preview.auras[2]:IsShown())
editor:Hide(); C_UnitAuras,issecretvalue,C_Secrets=old,secret,access

-- TEST: Frame pairs match width, reject cycles, follow resized anchors and survive save and cancel
ResetTest()
local FS=ForeverSuite; local L=FS.Layout
local a,b="Unit:player","SwingTimer"
L:Start()
L.draft[a]={x=20,y=550,scale=1}; L.draft[b]={x=0,y=220,scale=.8}
L:Apply(a); L:Apply(b); L:Select(b); L:Select(a,true)
assert(L:PairAction("width") and math.abs(L.draft[b].scale*240-L.targets[a].frame:GetWidth())<.01)
assert(L:PairAction("link"))
L:PairAction("gap",1); local gap=L.draftLinks[b].gap
assert(gap==12)
L:Select(a); L:Select(b,true); assert(not L:PairAction("link") and not L.draftLinks[a])
L.draft[a].x=110; L:FollowLinks(); assert(L.draft[b].x==110)
assert(L:SaveChanges(false) and FS.db.layout.links[b].anchor==a)
L:Select(b); assert(L:PairAction("link") and not L.draftLinks[b]); L:Stop()
assert(FS.db.layout.links[b].gap==gap)
local layout={frames=FS.db.layout.frames,viewport={width=1600,height=900},links=FS.db.layout.links}
local fit=L:FitLayout(layout,1920,1080)
local _,height=L:HudSize(a)
assert(fit[b].x==fit[a].x and math.abs(fit[a].y-height*fit[a].scale/2-fit[b].y-33*fit[b].scale-gap)<.01)
assert(not next(L:CopyLinks({[b]={anchor=a},[a]={anchor=b}},layout.frames)))
TEST.combat=true; assert(not L:PairAction("width")); TEST.combat=false

-- TEST: Cooldown strip suppresses global cooldowns and idles on expiry, removal or disable
ResetTest()
local FS=ForeverSuite; local C=FS.modules.Cooldowns; local d=C:Data()
local old,player,secret=C_Spell,IsPlayerSpell,issecretvalue
local marker={}; issecretvalue=function(x) return x==marker end
IsPlayerSpell=function() return true end
local start=TEST.now
local durations={[61304]=1.5,[1]=1.5,[2]=10,[3]=marker,[4]=20,[5]=0,[6]=0}
C_Spell={GetSpellCooldown=function(id) return {startTime=start,duration=durations[id]} end,GetSpellTexture=function(id) return id+100 end}
for i=1,7 do d.spells[i]="General"; C.selected={id=i}; C.actions[4].run(C) end
local f=C.stripFrame
assert(d.strip and #d.pins==6 and f.count==2 and f.cells[1].id==2 and f.cells[2].id==4)
assert(tostring(f.cells[1].text:GetText())=="10" and f:GetScript("OnUpdate"))
TEST.now=start+11; f:GetScript("OnUpdate")(f,11)
assert(f.count==1 and f.cells[1].id==4 and not f.cells[2]:IsShown())
TEST.now=start+22; f:GetScript("OnUpdate")(f,11)
assert(not f:IsShown() and not f:GetScript("OnUpdate"))
start=TEST.now; C:Event("SPELL_UPDATE_COOLDOWN"); assert(f:IsShown())
C.selected={id=4}; C.actions[3].run(C); assert(f.count==1 and #d.pins==5)
d.strip=false; C:SettingsChanged(); assert(not f:IsShown() and not f:GetScript("OnUpdate"))
C_Spell,IsPlayerSpell,issecretvalue=old,player,secret

-- TEST: Unit text presets show an example, leave full health blank in deficit mode and protect restricted values
ResetTest()
local FS=ForeverSuite; local U=FS.modules.UnitFrames
local oldHealth,maximum,power,maxPower,secret=UnitHealth,UnitHealthMax,UnitPower,UnitPowerMax,issecretvalue
local hp,marker=7500,{}
issecretvalue=function(v) return v==marker end
UnitHealth=function() return hp end; UnitHealthMax=function() return 10000 end
UnitPower=function() return 4000 end; UnitPowerMax=function() return 5000 end
TEST.units.player={name="Iris",level=60}
U:SettingsChanged()
local d=FS.db.unitFrames; local f=U.frames.player
FS:ConfigureModule("UnitFrames")
U.settings.healthText:Click(); U.settings.powerText:Click()
assert(U.settings.healthText:GetText():find("75%%") and f.value:GetText()=="75%" and f.powerValue:GetText()=="80%")
U.settings.healthText:Click()
assert(f.value:GetText()=="-2.5K")
hp=10000; U:RefreshUnit("player","UNIT_HEALTH"); assert(f.value:GetText()=="")
hp=marker; U:RefreshUnit("player","UNIT_HEALTH"); assert(f.value:GetText()=="")
hp=7500; U.settings.healthText:Click(); assert(f.value:GetText()=="7.5K")
d.healthText="invalid"; U:NormalizeSettings(); assert(d.healthText=="Default")
UnitHealth,UnitHealthMax,UnitPower,UnitPowerMax,issecretvalue=oldHealth,maximum,power,maxPower,secret

-- TEST: Raid samples switch between 10, 20 and 40, live sizing defers until lockdown ends
ResetTest()
local FS=ForeverSuite; local U,L=FS.modules.UnitFrames,FS.Layout
local raid,count=IsInRaid,GetNumGroupMembers
local n=9
IsInRaid=function() return true end; GetNumGroupMembers=function() return n end
local d=FS.db.unitFrames; d.autoRaidSize=true; U:SettingsChanged()
assert(U.groups.raid:GetHeight()==68 and U.frames.raid40.watched)
L.previewCount=40; L:Start()
local o=L.overlay; o.modes[4]:Click()
local sample=o.samples["UnitGroup:raid"]
assert(sample.cells[40].label:IsShown())
o.modes[4]:Click(); assert(sample.rows==2 and sample.cells[10].label:IsShown() and not sample.cells[11].label:IsShown())
o.modes[4]:Click(); assert(sample.rows==4 and sample.cells[20].label:IsShown() and not sample.cells[21].label:IsShown())
assert(U.groups.raid:GetHeight()==68); L:Stop()
local e=U.events
local settings=U.SettingsChanged
U.SettingsChanged=function() error("Roster update rebuilt unchanged raid layout") end
n=10; e.scripts.OnEvent(e,"GROUP_ROSTER_UPDATE")
TEST.combat=true; e.scripts.OnEvent(e,"GROUP_ROSTER_UPDATE"); assert(not U.pending)
U.SettingsChanged=settings
n=16; e.scripts.OnEvent(e,"GROUP_ROSTER_UPDATE")
assert(U.pending and U.groups.raid:GetHeight()==68)
TEST.combat=false; e.scripts.OnEvent(e,"PLAYER_REGEN_ENABLED")
assert(U.groups.raid:GetHeight()==136)
n=21; e.scripts.OnEvent(e,"GROUP_ROSTER_UPDATE"); assert(U.groups.raid:GetHeight()==272)
IsInRaid,GetNumGroupMembers=raid,count

-- TEST: Eight layouts keep linked HUD frames in bounds across six viewports
ResetTest()
local FS=ForeverSuite
local L=FS.Layout
for _,size in ipairs({{1024,768},{1280,720},{1600,900},{1920,1080},{2560,1440},{3440,1440}}) do
    local w,h=unpack(size)
    for _,preset in ipairs({"Minimal","Classic","Compact","Advanced","PvP","Questing","Immersive","Layout 1"}) do
        local plan=FS.LayoutPresets:Plan(preset,1600,900)
        local layout={frames=plan.frames,viewport={width=1600,height=900},links={SwingTimer={anchor="Unit:player",gap=12}}}
        local p=L:FitLayout(layout,w,h)
        for id,f in pairs(p) do
            local bw,bh=L:HudSize(id)
            if bw then
                assert(math.abs(f.x)+bw*f.scale/2<=w/2+.1 and f.y>=bh*f.scale/2-.1 and f.y+bh*f.scale/2<=h+.1,id)
            end
        end
        assert(p.SwingTimer and p["Unit:player"])
    end
end

-- TEST: Smart Visibility supports eight widgets and removes hidden hitboxes without reviving disabled elements
ResetTest()
local FS=ForeverSuite
local V,W,G=FS.Visibility,FS.modules.Workbench,FS.modules.Gear
G:Refresh()
local gear=G.indicator
assert(gear:IsShown() and not next(V.events.events) and not V.events:GetScript("OnUpdate"))
SlashCmdList.FOREVERSUITE("visibility")
local w=W.window
assert(W:Data().view=="Smart Visibility" and #W.rows==8 and not w.actionButtons[1]:IsEnabled())
w.cells[3]:Click(); w.actionButtons[1]:Click()
assert(FS.db.visibility.GearButton=="combat" and not gear:IsShown())
G:Refresh(); assert(not gear:IsShown())
local function fire(event) V.events.scripts.OnEvent(V.events,event) end
TEST.combat=true; fire("PLAYER_REGEN_DISABLED"); assert(gear:IsShown())
V:Action(3,{id="GearButton"}); assert(FS.db.visibility.GearButton=="combat")
TEST.combat=false; fire("PLAYER_REGEN_ENABLED"); assert(not gear:IsShown())
FS.db.gear.showButton=false; G:Refresh()
fire("PLAYER_REGEN_DISABLED"); assert(not gear:IsShown())
fire("PLAYER_REGEN_ENABLED"); FS.db.gear.showButton=true; G:Refresh()
w.actionButtons[3]:Click(); assert(gear:IsShown() and not next(V.events.events))
w.actionButtons[2]:Click(); assert(FS.db.visibility.GearButton=="combatHover")
local sensor=V.hover.GearButton
assert(sensor and not sensor:IsMouseEnabled())
local over=false; sensor.IsMouseOver=function() return over end
local function hover() V.events.scripts.OnUpdate(V.events,.11) end
hover(); assert(not gear:IsShown())
over=true; hover(); assert(gear:IsShown())
over=false; fire("PLAYER_REGEN_DISABLED"); hover(); assert(gear:IsShown())
fire("PLAYER_REGEN_ENABLED"); assert(not gear:IsShown())
w.actionButtons[3]:Click()
assert(gear:IsShown() and not sensor:IsShown() and not V.events:GetScript("OnUpdate"))
sensor.IsMouseOver=nil; w:Hide()

-- TEST: Visibility updates target, raid and party rules and lets Layout Studio temporarily override them
ResetTest()
local FS=ForeverSuite
local V,L=FS.Visibility,FS.Layout
local group,raid,target=IsInGroup,IsInRaid,UnitExists
local inGroup,inRaid,hasTarget=false,false,false
IsInGroup=function() return inGroup end
IsInRaid=function() return inRaid end
UnitExists=function(unit) if unit=="target" then return hasTarget end; return target(unit) end
FS.modules.Gear:Refresh()
local timer=FS.modules.Combat:EnsureSwingFrame()
timer:SetAlpha(.72)
FS.modules.Quests:UpdateTracker()
local tracker=FS.modules.Quests.tracker
FS.db.visibility={GearButton="target",SwingTimer="raid",QuestTracker="group",Minimap="combat",Clock="bogus"}
V:Configure()
assert(not FS.db.visibility.Minimap and not FS.db.visibility.Clock)
local function fire(event) V.events.scripts.OnEvent(V.events,event) end
assert(not tracker:IsShown() and not FS.modules.Gear.indicator:IsShown() and timer:GetAlpha()==0)
L:Start(); assert(tracker:IsShown() and timer:IsShown() and timer:GetAlpha()==.72)
L:Stop(); assert(not tracker:IsShown() and not timer:IsShown() and timer:GetAlpha()==0)
hasTarget=true; fire("PLAYER_TARGET_CHANGED"); assert(FS.modules.Gear.indicator:IsShown())
inGroup=true; fire("GROUP_ROSTER_UPDATE"); assert(tracker:IsShown() and timer:GetAlpha()==0)
inRaid=true; fire("GROUP_ROSTER_UPDATE"); assert(timer:GetAlpha()==.72 and not timer:IsShown())
FS.db.visibility={}; V:Configure(); assert(not next(V.events.events))
timer:SetAlpha(1)
IsInGroup,IsInRaid,UnitExists=group,raid,target

-- TEST: Dynamic Performance samples only in adaptive combat and rejects isolated dips and invalid FPS
ResetTest()
local FS=ForeverSuite; local P,W=FS.Performance,FS.modules.Workbench
local e=P.dynamicEvents
assert(not next(e.events) and not e.scripts.OnUpdate and not P.reduced)
SlashCmdList.FOREVERSUITE("dynamic")
local w=W.window
assert(W:Data().view=="Dynamic Performance" and not w.actionButtons[1]:IsEnabled())
w.cells[4]:Click(); w.actionButtons[1]:Click()
assert(FS.db.dynamicPerformance.mode=="adaptive" and not e.scripts.OnUpdate)
w.actionButtons[2]:Click(); assert(FS.db.dynamicPerformance.threshold==60)
w.actionButtons[2]:Click(); w.actionButtons[2]:Click(); assert(FS.db.dynamicPerformance.threshold==45)
local old=GetFramerate
local fps,calls=44,0
GetFramerate=function() calls=calls+1; return fps end
TEST.combat=true; e.scripts.OnEvent(e,"PLAYER_REGEN_DISABLED")
local function tick(value,elapsed) fps=value; e.scripts.OnUpdate(e,elapsed or 1) end
tick(20,.4); assert(calls==0)
tick(20,.6); tick(45); tick(44); tick(nil); tick(44)
assert(not P.reduced and calls==5)
tick(44); assert(P.reduced)
tick(60); tick(60); tick(49); tick(50); tick(50); assert(P.reduced)
tick(50); assert(not P.reduced)
tick(10); tick(10); assert(P.reduced)
TEST.combat=false; e.scripts.OnEvent(e,"PLAYER_REGEN_ENABLED")
assert(not P.reduced and not e.scripts.OnUpdate)
GetFramerate=old; w:Hide()

-- TEST: Dynamic Performance changes background work in raid combat and restores normal item batches on exit
ResetTest()
local FS=ForeverSuite; local P,Q,G=FS.Performance,FS.modules.Quests,FS.modules.GearAdvisor
local raid,oldCatalog,oldItem,oldCache,oldPins=IsInRaid,FS.GearCatalog,G.Item,G.plannerItemCache,Q.UpdateQuestPins
local inRaid=false
IsInRaid=function() return inRaid end
P:DynamicAction(1,{id="raid"})
local e=P.dynamicEvents
TEST.combat=true; e.scripts.OnEvent(e,"PLAYER_REGEN_DISABLED")
assert(not P.reduced and not e.scripts.OnUpdate)
inRaid=true; e.scripts.OnEvent(e,"GROUP_ROSTER_UPDATE")
assert(P.reduced and not e.scripts.OnUpdate)
local pins,items=0,0
Q.UpdateQuestPins=function() pins=pins+1 end
local tracker=Q:CreateTracker()
Q.pinElapsed=0
for i=1,3 do tracker.scripts.OnUpdate(tracker,.2) end
assert(pins==0); tracker.scripts.OnUpdate(tracker,.2); assert(pins==1)
FS.GearCatalog={sources={{"Vendor","Quartermaster","",0,1}},items={}}
for i=1,180 do FS.GearCatalog.items[70000+i]={0,-1,{1}} end
G.Item=function(_,id) if id>70000 then items=items+1 end end
G.plannerItemCache=nil
G:PlannerRows(60,""); assert(items==12)
TEST.combat=false; e.scripts.OnEvent(e,"PLAYER_REGEN_ENABLED")
tracker.scripts.OnUpdate(tracker,.2); assert(pins==2)
G:PlannerRows(60,""); assert(items==84 and not P.reduced)
IsInRaid,FS.GearCatalog,G.Item,G.plannerItemCache,Q.UpdateQuestPins=raid,oldCatalog,oldItem,oldCache,oldPins

-- TEST: A hidden waypoint clears the trail and reduced updates recover after combat
ResetTest()
local FS=ForeverSuite
local V,M,P=FS.Visibility,FS.modules.Map,FS.Performance
local f=M:CreateNavigator()
local dest,waiting,vector=M.destination,M.waitingRow,M.navVector
M:Data().navigation=true; M:Data().navHideCombat=false
M.destination=nil; M.waitingRow={title="Waypoint test"}
M:RenderNavigation(); assert(f:IsShown())
FS.db.visibility.Waypoint="peace"; V:Configure()
M.navVector={east=1,north=1}
TEST.combat=true; V.events.scripts.OnEvent(V.events,"PLAYER_REGEN_DISABLED")
assert(not f:IsShown() and not M.navVector and M.visibleTrailDots==0)
M:RenderNavigation(); assert(not f:IsShown())
TEST.combat=false; V.events.scripts.OnEvent(V.events,"PLAYER_REGEN_ENABLED")
assert(f:IsShown() and f.fsHudWanted)
local render,animate,trail=M.RenderNavigation,M.AnimateNavigation,M.UpdateTrail
local renders,animations,trails=0,0,0
M.RenderNavigation=function() renders=renders+1 end
M.AnimateNavigation=function() animations=animations+1 end
M.UpdateTrail=function() trails=trails+1 end
P:DynamicAction(1,{id="combat"})
local function simulate(combat)
    TEST.combat=combat
    local e=P.dynamicEvents
    e.scripts.OnEvent(e,combat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    renders,animations,trails=0,0,0
    M.navElapsed,M.animationElapsed=0,0
    for i=1,600 do f.scripts.OnUpdate(f,1/60) end
    assert(trails==animations)
end
simulate(false); assert(renders>=199 and animations==600)
simulate(true); assert(renders<=50 and renders>=49 and animations==200)
simulate(false); assert(renders>=199 and animations==600)
M.RenderNavigation,M.AnimateNavigation,M.UpdateTrail=render,animate,trail
M.destination,M.waitingRow,M.navVector=dest,waiting,vector
M:RenderNavigation()
ResetTest()

-- TEST: Profiles and undo restore visibility and performance settings without leaking dynamic state
ResetTest()
local FS=ForeverSuite
local P,A,V,E=FS.Performance,FS.modules.Profiles,FS.Visibility,FS.Extensions
local gear=FS.modules.Gear.indicator
FS.modules.Gear:Refresh()
assert(A:Save("Standard"))
FS:SettingAction(function()
    V:Action(1,{id="GearButton"})
    P:DynamicAction(1,{id="combat"})
end)
assert(not gear:IsShown() and P.dynamicEvents.events.PLAYER_REGEN_DISABLED)
assert(E:Undo() and gear:IsShown() and not next(P.dynamicEvents.events))
V:Action(1,{id="GearButton"}); P:DynamicAction(1,{id="combat"})
assert(A:Save("Raid HUD"))
local exported=assert(A:PreviewImport(assert(A:Export())))
assert(exported.visibility.GearButton=="combat" and exported.dynamicPerformance.mode=="combat")
assert(A:Load("Standard") and gear:IsShown() and not next(P.dynamicEvents.events))
assert(A:Load("Raid HUD") and not gear:IsShown())
TEST.combat=true; local e=P.dynamicEvents; e.scripts.OnEvent(e,"PLAYER_REGEN_DISABLED")
assert(P.reduced and not e.scripts.OnUpdate)
TEST.combat=false; e.scripts.OnEvent(e,"PLAYER_REGEN_ENABLED"); assert(not P.reduced)
FS.db.dynamicPerformance={mode="invalid",threshold=-1}; P:ConfigureDynamic()
assert(not next(e.events) and FS.db.dynamicPerformance.threshold==45)
ResetTest()

-- TEST: Load message accepts only newer stable ForeverSuite versions in local manager data
ResetTest()
local FS=ForeverSuite
local old=FS.version
FS.version="1.0.9"
local data={updateAddonsList={ForeverSuite={"1.0.9","v1.0.10"},Other={"1.0.9","5.0.0"}}}
assert(FS:AvailableVersion(data)=="1.0.10")
data.updateAddonsList.ForeverSuite[2]="ForeverSuite-1.0.11-forever.zip"
assert(FS:AvailableVersion(data)=="1.0.11")
data.updateAddonsList["ForeverSuite by DeluxiZ"]={"1.0.9","ForeverSuite 1.1.0"}
assert(FS:AvailableVersion(data)=="1.1.0")
data.updateAddonsList["ForeverSuite by DeluxiZ"]=nil
for _,v in ipairs({"1.0.9","1.0.8","0.20.100","2.0.0-beta","|cffff0000","v1.2.3|r",false,{}}) do
    data.updateAddonsList.ForeverSuite[2]=v
    assert(not FS:AvailableVersion(data))
end
assert(not FS:AvailableVersion() and not FS:AvailableVersion({updateAddonsList="invalid"}))
FS.version=old
ResetTest()

-- TEST: Layout Studio groups preserve offsets and history restores precise positions and snapping
ResetTest()
local FS=ForeverSuite
local L=FS.Layout
L:Start()
local a,b="Unit:player","SwingTimer"
L:Pick(a); assert(L:MoveSelection(a,-100,300))
L:Pick(b); assert(L:MoveSelection(b,60,280))
L:Pick(a,false,true)
assert(L.multi[a] and L.multi[b])
local o=L.overlay
o.editX:SetText("-120.5"); o.editY:SetText("310")
o.editX.scripts.OnEnterPressed()
assert(L.draft[a].x==-120.5 and L.draft[b].x==39.5 and L.draft[b].y==290)
L:HistoryStep(-1)
assert(L.draft[a].x==-100 and L.draft[b].x==60)
L:HistoryStep(1); assert(L.draft[b].y==290)
L:HistoryStep(-1)
L.draftSnap=true; L.draftGrid=16; L:RecordEdit()
assert(L.editIndex==#L.edits)
local cx,cy=L:SnapPoint(a,29,UIParent:GetHeight()/2+7,1)
assert(cx==32 and cy==UIParent:GetHeight()/2)
L:Pick(b,false,true)
assert(not L.multi[b])
L:Pick(b,false,true); L:Pick(b,false,true)
assert(L.selected==a and not next(L.multi))
L.draftMagnet=true
assert(L:SnapPoint(a,61,280,1)==60)
for i=1,25 do assert(L:MoveSelection(a,i,300)) end
assert(#L.edits==21)
TEST.combat=true
assert(not L:MoveSelection(a,100,100))
L:HistoryStep(-1); assert(L.draft[a].x==25)
TEST.combat=false
L:Stop()
assert(not L.edits and not L.multi and not FS.db.layout.magnet)
ResetTest()

-- TEST: Personal sets cap combined ratings, count set effects and ignore an inactive off hand
ResetTest()
local FS=ForeverSuite
local G,W=FS.modules.GearAdvisor,FS.modules.Workbench
local info,stats,tooltip=C_Item.GetItemInfo,C_Item.GetItemStats,C_TooltipInfo
local link,equipped=GetInventoryItemLink,GetInventoryItemID
GetInventoryItemID=function(_,slot) if slot==1 then return 1 end end
GetInventoryItemLink=function(_,slot) if slot==1 then return "item:1" end end
local locations={"INVTYPE_HEAD","INVTYPE_CHEST","INVTYPE_2HWEAPON","INVTYPE_SHIELD"}
C_Item.GetItemInfo=function(ref)
    local id=tonumber(ref) or tonumber((ref:match("item:(%d+)")))
    if locations[id] then return "Piece "..id,"item:"..id,2,15,10,nil,nil,nil,locations[id],nil,nil,4,0,nil,nil,777 end
end
C_Item.GetItemStats=function() return {ITEM_MOD_HIT_RATING_SHORT=6} end
C_TooltipInfo={GetHyperlink=function() return {lines={{leftText="(2) Set: Damage"}}} end}
SlashCmdList.FOREVERSUITE("bis")
assert(#W.rows==17 and not W:RefreshOnTick())
assert(G:SavePick("A",1,1) and G:SavePick("A",5,2))
assert(not G:SavePick("A",5,1) and not G:SavePick("A",4,1))
local d=G:Plans(false)
d.A[1]=99; W:Refresh()
assert(W.plannerPending[99] and W.status:find("pending"))
local timers=#TEST.timers
for i=1,20 do G:Event("GET_ITEM_INFO_RECEIVED",99,true) end
assert(#TEST.timers==timers+1)
d.A[1]=1; Drain()
assert(not W.plannerPending)
local result=G:Project(d.A,{HitRating=10},{HitRating=2},true)
assert(result.stats.HitRating==12 and result.score==20)
assert(result.sets[777].count==2 and result.sets[777].effects[2]=="(2) Set: Damage")
W:Perform(2); assert(d.current=="B")
assert(G:SavePick("B",16,3) and G:SavePick("B",17,4))
result=G:Project(d.B,{},{HitRating=2})
assert(result.twoHand and not result.items[17] and result.items[1].name=="Piece 1" and result.score==24)
W:Perform(4)
local form=FS.Extensions.form
assert(not form.saveAction("-1","","","",""))
assert(form.saveAction("8","","","","") and d.caps.HitRating==8)
form:Hide()
G:ComparePlans(d); assert(FS.Extensions.dialog:IsShown()); FS.Extensions.dialog:Hide()
assert(G:SavePick("B",16,nil) and not d.B[16])
TEST.combat=true; assert(not G:SavePick("A",1,nil)); TEST.combat=false
local locked=FS.Hub.locked; FS.Hub.locked=true
assert(not G:SavePick("A",1,nil))
FS.Hub.locked=locked
G:PersonalRecord(true).bis=nil
GetInventoryItemLink,GetInventoryItemID=link,equipped
C_Item.GetItemInfo,C_Item.GetItemStats,C_TooltipInfo=info,stats,tooltip
ResetTest()

-- TEST: Smart Farming joins loot sources, ignores acquired goals, tracks visits, saves entrances and filters upgrades
ResetTest()
local FS=ForeverSuite
local F,E,W,G=FS.Farming,FS.Extensions,FS.modules.Workbench,FS.modules.GearAdvisor
local old,level,info,stats=FS.GearCatalog,UnitLevel,C_Item.GetItemInfo,C_Item.GetItemStats
local journal,map,count,saved=C_EncounterJournal,C_Map,GetNumSavedInstances,GetSavedInstanceInfo
local instance,link,equipped=GetInstanceInfo,GetInventoryItemLink,GetInventoryItemID
GetInventoryItemLink=function() end
GetInventoryItemID=function() end
UnitLevel=function() return 60 end
local lookups={}
C_Item.GetItemInfo=function(id)
    id=tonumber(id) or tonumber((id:match("item:(%d+)")))
    lookups[id]=true
    return "Item "..id,"item:"..id,2,15,10,nil,nil,nil,"INVTYPE_HEAD",nil,nil,4,0
end
C_Item.GetItemStats=function() return {ITEM_MOD_STRENGTH_SHORT=9} end
G:Data().preset="Strength"
FS.GearCatalog={items={[11]={1,65535,{1}},[12]={1,65535,{1}},[13]={1,65535,{2}}},
    sources={{"Boss","Cavern","Lord",1},{"Boss","Castle","King",1}}}
GetNumSavedInstances=function() return 1 end
GetSavedInstanceInfo=function() return "Cavern",1,3600,1,true,nil,nil,false,nil,"Heroic" end
GetInstanceInfo=function() return "Cavern","party",1 end
local loot=FS.modules.LootFeed
loot:CheckDungeon(); loot:CheckDungeon()
F:Money(900); F.live=nil; F.owner=nil
loot:CheckDungeon()
assert(F.live.visits==1 and F.live.gold==900)
F:Zone("","none"); F:Money(999)
F:Zone("Cavern","raid",2)
assert(F.live.visits==2 and F.live.gold==900)
assert(E:AddWishlistItem("Cavern","",11))
assert(E:AddWishlistItem("Castle","King",13))
E:WishlistGoalForDrop("Castle","King",13).acquired=true
assert(G:SavePick("A",1,11))
E:Data().encounterLoot.test={instance="Cavern",boss="Lord",items={[11]=true}}
SlashCmdList.FOREVERSUITE("farm")
assert(not W:RefreshOnTick() and #W.rows==1)
local r=W.rows[1]
assert(r.boss=="Lord" and r.detailLine:find("Heroic") and r.detailLine:find("2 visits"))
C_Map={GetBestMapForUnit=function() return 42 end}
C_EncounterJournal={GetDungeonEntrancesForMap=function() return {{name="Cavern",position={GetXY=function() return .1,.2 end}}} end}
assert(F:Entrance("Cavern").x==.1)
F:EditEntrance("Cavern")
assert(not E.form.saveAction("42","110","20"))
assert(E.form.saveAction("42","40","30"))
E.form:Hide()
assert(F:Entrance("Cavern").x==.4)
W:Choose("Smart Farming"); W.selected=W.rows[1]
W:Perform(2); assert(FS.modules.Map.manualTarget.x==.4)
W:Perform(4); W:Refresh()
assert(W.farmInstance=="Cavern" and #W.rows==2 and lookups[12] and not lookups[13])
W:Perform(4); W:Refresh(); assert(not W.farmInstance and #W.rows==1)
W.window:Hide(); F:Stop()
local record=G:PersonalRecord(true)
record.farm,record.entrances,record.bis=nil,nil,nil
FS.GearCatalog,UnitLevel,C_Item.GetItemInfo,C_Item.GetItemStats=old,level,info,stats
C_EncounterJournal,C_Map,GetNumSavedInstances,GetSavedInstanceInfo=journal,map,count,saved
GetInstanceInfo,GetInventoryItemLink,GetInventoryItemID=instance,link,equipped
ResetTest()

-- TEST: Smart enemy plates keep priority signals visible and update health without recasting or rescanning auras
ResetTest()
local FS=ForeverSuite
local N=FS.modules.Nameplates
local old={C_NamePlate,C_UnitAuras,UnitThreatSituation,UnitIsUnit,UnitCastingInfo,UnitChannelInfo,UnitGroupRolesAssigned,UnitClassification,issecretvalue}
local token="nameplate72"
local mob={name="Enemy",health=70,maxHealth=100,enemy=true}
TEST.units[token]=mob
local plate=CreateFrame("Frame")
plate.namePlateUnitToken=token; plate.UnitFrame=CreateFrame("Button",nil,plate)
local threat,role,focus,target=3,"TANK",false,false
local casts,auras,spell,locked=0,0,nil,false
C_NamePlate={GetNamePlates=function() return {plate} end,GetNamePlateForUnit=function() return plate end}
C_UnitAuras={GetAuraDataByIndex=function() auras=auras+1 end}
UnitGroupRolesAssigned=function() return role end
UnitClassification=function() return "normal" end
UnitIsUnit=function(_,which) return which=="target" and target or which=="focus" and focus end
UnitThreatSituation=function() return threat end
UnitCastingInfo=function()
    casts=casts+1
    if spell then return "Bolt",nil,1,TEST.now*1000,TEST.now*1000+1000,nil,nil,locked,spell end
end
UnitChannelInfo=nil
local db=FS.db.nameplates
db.smartThreat="Auto"; db.executeAt=20; db.smartFade=true; db.fadeOpacity=.4; db.smartCasts="Important"
FS.Extensions:Data().importantSpells[987]=true
N:SettingsChanged()
local f=N.custom[plate].canvas
local function fire(event) N.events.scripts.OnEvent(N.events,event,token) end
assert(f.health.barColor[2]==.75 and f:GetAlpha()==.4)
TEST.combat=true; casts,auras=0,0
threat=2; fire("UNIT_THREAT_LIST_UPDATE")
assert(f.health.barColor[2]==.46 and f:GetAlpha()==1)
threat=0; fire("UNIT_THREAT_SITUATION_UPDATE")
assert(f.health.barColor[1]==.85 and f:GetAlpha()==1)
threat=3; fire("UNIT_THREAT_SITUATION_UPDATE")
focus=true; fire("PLAYER_FOCUS_CHANGED"); assert(f:GetAlpha()==1)
focus=false; fire("PLAYER_FOCUS_CHANGED"); assert(f:GetAlpha()==.4)
target=true; fire("PLAYER_TARGET_CHANGED"); assert(f:GetAlpha()==1)
target=false; fire("PLAYER_TARGET_CHANGED")
mob.health=20; fire("UNIT_HEALTH")
assert(f.executeLine:IsShown() and f:GetAlpha()==1)
local frames=#TEST.frames
for i=1,200 do mob.health=i%100; fire("UNIT_HEALTH") end
assert(#TEST.frames==frames and auras==0 and casts==0)
assert(not f.executeLine:IsShown() and f:GetAlpha()==.4)
local marker={}
issecretvalue=function(x) return x==marker end
mob.health=marker; fire("UNIT_HEALTH"); assert(not f.executeLine:IsShown())
issecretvalue=old[9]; mob.health=70
spell=876; fire("UNIT_SPELLCAST_START"); assert(f:GetAlpha()==.4)
spell=987; fire("UNIT_SPELLCAST_START")
assert(f:GetAlpha()==1 and f.cast.label:GetText():find("Interrupt",1,true))
locked=true; fire("UNIT_SPELLCAST_NOT_INTERRUPTIBLE")
assert(f.cast.label:GetText():find("!",1,true) and not f.cast.label:GetText():find("Interrupt"))
f.cast:Hide(); assert(f:GetAlpha()==.4)
spell=nil; fire("UNIT_SPELLCAST_STOP")
role="HEALER"; fire("PLAYER_ROLES_ASSIGNED"); Drain()
assert(f.health.barColor[1]==.85 and f:GetAlpha()==1)
mob.enemy=false; mob.health=10; fire("UNIT_FACTION")
assert(not f.executeLine:IsShown() and f:GetAlpha()==1)
fire("NAME_PLATE_UNIT_REMOVED"); assert(not f:IsShown() and plate.UnitFrame:GetAlpha()==1)
TEST.combat=false; TEST.units[token]=nil
C_NamePlate,C_UnitAuras,UnitThreatSituation,UnitIsUnit,UnitCastingInfo,UnitChannelInfo,UnitGroupRolesAssigned,UnitClassification,issecretvalue=unpack(old,1,9)
ResetTest()

-- TEST: Smart designer previews execute, interrupt and fade settings without activating them by default
ResetTest()
local FS=ForeverSuite
local N=FS.modules.Nameplates
local db=FS.db.nameplates
assert(not db.smartFade and db.executeAt==0 and db.smartThreat=="Standard" and db.smartCasts=="Standard")
SlashCmdList.FOREVERSUITE("plates")
local editor=N.editor
assert(N.editorGroup==5 and #editor.optionCells==5 and editor.important:IsShown())
local cells=editor.optionCells
cells[1]:Click(); cells[2]:Click(); cells[4]:Click()
assert(db.smartThreat=="Auto" and db.smartCasts=="Important" and db.smartFade)
assert(N:SetDesignOption(cells[3].option,25))
assert(not N:SetDesignOption(cells[3].option,95))
assert(editor.preview.executeLine:IsShown() and editor.preview.health.value==2500)
assert(editor.preview.cast.label:GetText():find("Interrupt",1,true))
editor.reactionPreview:Click()
assert(not editor.preview.executeLine:IsShown() and editor.preview:GetAlpha()==.45)
N:EditorGroup(1)
assert(editor.preview:GetAlpha()==1 and editor.preview.health.value==7200 and not editor.important:IsShown())
editor.previewDisposition=1; editor:Hide()
ResetTest()

-- TEST: Instance entry is opt-in, local, deduplicated and deferred outside combat with isolated gear data
ResetTest()
local FS=ForeverSuite
local W,A,E=FS.modules.Workbench,FS.InstanceAssistant,FS.Extensions
local old={FS.Print,GetInstanceInfo,UnitLevel,GetInventoryItemLink,GetInventoryItemID,GetInventoryItemDurability,
    C_Item.GetItemInfo,C_Item.GetItemStats,FS.GearCatalog,C_QuestLog,C_Map,C_UnitAuras,C_Secrets,C_Spell}
local lines,kind,reads={},"party",0
local function fire(event,...) W.events.scripts.OnEvent(W.events,event,...) end
FS.Print=function(_,text) lines[#lines+1]=text end
GetInstanceInfo=function() return "Vault",kind,1,nil,nil,nil,nil,44 end
UnitLevel=function() return 60 end
GetInventoryItemID=function(_,slot) if slot==1 then return 101 end end
GetInventoryItemLink=function(_,slot) if slot==1 then return "item:101" end end
GetInventoryItemDurability=function(slot) if slot==1 then return 22,100 end end
C_Item.GetItemInfo=function(ref)
    reads=reads+1
    local id=tonumber(ref) or tonumber((ref:match("item:(%d+)")))
    return "Piece "..id,"item:"..id,2,15,10,nil,nil,nil,"INVTYPE_HEAD",nil,nil,4,0
end
C_Item.GetItemStats=function(link) return {ITEM_MOD_STRENGTH_SHORT=link=="item:101" and 1 or 15} end
FS.modules.GearAdvisor:Data().preset="Strength"
FS.GearCatalog={build="mock",items={[102]={1,65535,{1}},[103]={1,65535,{2}}},sources={{"Boss","Vault","Watcher",1},{"Boss","Castle","Dragon",1}}}
local log={{isHeader=true,title="Vault"},{title="Find the key",questID=20},{title="Finished",questID=21,isComplete=true},
    {isHeader=true,title="Outside"},{title="Defeat the watcher",questID=22},{title="Unrelated",questID=23}}
C_QuestLog={GetNumQuestLogEntries=function() return #log end,GetInfo=function(i) return log[i] end,
    GetQuestsOnMap=function(id) assert(id==55); return {{questID=22}} end}
C_Map={GetBestMapForUnit=function() return 55 end}
C_Secrets=nil
C_UnitAuras={GetAuraDataByIndex=function(_,i,filter)
    assert(filter=="HELPFUL"); if i==1 then return {name="Armor",spellId=1} end
end}
C_Spell={GetSpellName=function(id) return id==2 and "Intellect" or "Armor" end}
FS.db.buffs.reminders={[1]=true,[2]=true}
assert(E:AddWishlistItem("Vault","Watcher",102))
assert(E:AddWishlistItem("Vault","Warden",104))
E:WishlistGoalForDrop("Vault","Warden",104).acquired=true
assert(E:AddWishlistItem("Castle","Dragon",103))
W.window=W:CreateWindow(); W.window:Hide()
fire("PLAYER_ENTERING_WORLD"); Drain()
assert(reads==0 and #lines==0 and not A.job)
W:Choose(A.view)
assert(not W:RefreshOnTick() and not W:Data().entrySummary)
local found={}
for _,r in ipairs(W.rows) do found[r.id]=r end
assert(found["quest:20"] and found["quest:22"] and not found["quest:21"] and not found["quest:23"])
assert(found["buff:1"].text:find("Intellect") and not found["buff:2"])
assert(found["upgrade:102"] and not found["upgrade:103"])
assert(W.status:find("Wishlist 1") and W.status:find("Repair 22%%") and W.status:find("Quests 2"))
W:Perform(4); W.window:Hide()
assert(W:Data().entrySummary)
local cache={}; FS.modules.GearAdvisor.plannerItemCache=cache
kind="none"; fire("ZONE_CHANGED_NEW_AREA")
kind="raid"; TEST.combat=true; reads=0
fire("PLAYER_ENTERING_WORLD"); fire("ZONE_CHANGED_NEW_AREA"); Drain()
assert(reads==0 and #lines==0)
TEST.combat=false; fire("PLAYER_REGEN_ENABLED"); Drain()
assert(#lines==1 and lines[1]:find("Upgrades 1") and lines[1]:find("Missing buffs 1"))
assert(FS.modules.GearAdvisor.plannerItemCache==cache)
fire("PLAYER_ENTERING_WORLD"); fire("ZONE_CHANGED_NEW_AREA"); Drain(); assert(#lines==1)
kind="none"; fire("ZONE_CHANGED_NEW_AREA")
kind="party"; fire("PLAYER_ENTERING_WORLD")
kind="none"; fire("ZONE_CHANGED_NEW_AREA"); Drain(); assert(#lines==1)
kind="party"; fire("ZONE_CHANGED_NEW_AREA"); fire("PLAYER_ENTERING_WORLD",false,true); Drain(); assert(#lines==1)
kind="none"; fire("ZONE_CHANGED_NEW_AREA")
kind="raid"; fire("PLAYER_ENTERING_WORLD"); Drain(); assert(#lines==2)
C_Secrets={ShouldAurasBeSecret=function() return true end}
SlashCmdList.FOREVERSUITE("assistant")
assert(not W.status:find("Missing buffs") and W:Data().view==A.view)
W.window:Hide()
kind="none"; fire("ZONE_CHANGED_NEW_AREA")
local attempts=0
C_Item.GetItemInfo=function(ref) if ref==102 then attempts=attempts+1 end end
kind="party"; fire("ZONE_CHANGED_NEW_AREA"); Drain()
assert(attempts==3 and #lines==3 and lines[3]:find("pending") and not A.job)
W:Perform(4); W.window:Hide()
FS.Print,GetInstanceInfo,UnitLevel,GetInventoryItemLink,GetInventoryItemID,GetInventoryItemDurability,
    C_Item.GetItemInfo,C_Item.GetItemStats,FS.GearCatalog,C_QuestLog,C_Map,C_UnitAuras,C_Secrets,C_Spell=unpack(old,1,14)
ResetTest()

-- TEST: Death Recap retains only player events near death, honors hidden values and never adds native and observed damage
ResetTest()
local FS=ForeverSuite
local D,W,C=FS.DeathRecap,FS.modules.Workbench,FS.modules.Combat
local old,secret,clock=C_DeathRecap,issecretvalue,TEST.now
local marker={}; issecretvalue=function(x) return x==marker end
local queries=0
C_DeathRecap={GetRecapEvents=function()
    queries=queries+1
    return {{timestamp=112,event="SPELL_DAMAGE",spellName="Cleave",sourceName="Guard",amount=130,overkill=55,currentHP=75},
        {timestamp=109,event="SWING_DAMAGE",sourceName="Other",amount=510},{timestamp=108,spellName=marker,amount=marker}}
end}
SlashCmdList.FOREVERSUITE("history")
assert(C.window.actionButtons[7]:IsShown())
C.window.actionButtons[7]:Click()
assert(W:Data().view==D.view and #W.rows==3 and not D.live and not W:RefreshOnTick())
assert(W.rows[1].text:find("Fatal hit") and W.rows[1].text:find("Cleave") and W.rows[1].detailLine:find("Overkill  55"))
assert(W.rows[2].text:find("3.0s before",1,true) and W.status:find("640+",1,true))
W:Perform(4); assert(D.live and D.frame.events.PLAYER_DEAD)
local function send(...) D.frame.scripts.OnEvent(D.frame,"UNIT_COMBAT",...) end
local function die() D.frame.scripts.OnEvent(D.frame,"PLAYER_DEAD") end
TEST.now=100
send("player","HEAL","",71)
TEST.now=111
send("party1","HEAL","",777)
send("player","DODGE","",110)
send("player","WOUND","",900)
send("player","HEAL","",marker)
send("player","HEAL","",86)
die()
send("player","HEAL","",24)
W:Refresh()
assert(#W.rows==4 and W.status:find("640+",1,true) and W.status:find("86") and W.status:find("Partial sample"))
assert(W.rows[4].text:find("86") and not W.status:find("900"))
W:Perform(2); W:Refresh(); assert(#W.rows==3)
W:Perform(2); W:Refresh(); assert(#W.rows==1)
local before=queries
TEST.combat=true; W:Refresh(); assert(queries==before and #W.rows==0)
TEST.combat=false; W:Perform(2)
C_DeathRecap=nil; W:Refresh()
assert(#W.rows==2 and W.status:find("Cause unknown") and W.status:find("900"))
for i=1,200 do send("player","WOUND","",1) end
die(); W:Refresh()
assert(#D.last==64 and #W.rows==64 and W.status:find("Partial sample"))
C:Data().report=false; C:SettingsChanged()
assert(not D.live and not D.last and not D.frame.events.UNIT_COMBAT)
C:Data().recapTracking=false; C:Data().report=true; C:SettingsChanged()
W.window:Hide(); C_DeathRecap,issecretvalue,TEST.now=old,secret,clock
ResetTest()

-- TEST: Inventory Intelligence only counts compatible stacks, respects protected gear and never mutates bag contents
ResetTest()
local FS=ForeverSuite
local I,W,V=FS.InventoryReview,FS.modules.Workbench,FS.modules.Vendor
local old={C_Item.GetItemInfo,C_Item.GetItemStats,GetInventoryItemID,GetInventoryItemLink,GetServerTime,C_Item.IsEquippableItem,GetInventoryItemTexture,UnitLevel,V.Snapshot}
local clock,reads=2000000,0
GetServerTime=function() return clock end
local worn=501
UnitLevel=function() return 60 end
GetInventoryItemID=function(_,slot) if slot==1 then return worn end end
GetInventoryItemLink=function(_,slot) if slot==1 then return "item:"..worn end end
GetInventoryItemTexture=function() end
local function bag(n,id,quantity,bound,locked,variant)
    TEST.bags[0][n]={itemID=id,stackCount=quantity,isBound=bound,isLocked=locked,hyperlink="item:"..id..(variant or "")}
end
bag(1,111,8,false); bag(2,111,12,false); bag(3,111,2,true); bag(4,111,5,false,true)
bag(5,222,2,false); bag(6,222,1,false,nil,":2"); bag(7,222,20,false)
bag(8,333,1,true); bag(9,333,1,true); bag(10,334,1,true); bag(11,335,1,true)
bag(12,336,1,true); bag(13,337,1,true); bag(14,338,1,true); bag(15,339,1,true); bag(16,501,1,true)
TEST.bags[0][11].inSet=true
TEST.bags[0][12].refundable=true
FS.db.bags.favorites[334]=true
V:Settings().alwaysKeep[337]=true
local G=FS.modules.GearAdvisor
G:Data().preset="Strength"
G:Plans(true).A[1]=338
local function itemID(ref) return tonumber(ref) or tonumber((ref:match("item:(%d+)"))) end
C_Item.GetItemInfo=function(ref)
    local id=itemID(ref)
    if id==339 then return end
    return "Item "..id,"item:"..id,1,1,1,"Type","Subtype",id<300 and 20 or 1,
        id>=300 and "INVTYPE_HEAD" or "",134400,10,id<300 and 7 or 4,0
end
C_Item.GetItemStats=function(ref) return {ITEM_MOD_STRENGTH_SHORT=itemID(ref)==501 and 10 or 3} end
C_Item.IsEquippableItem=function(ref) return itemID(ref)>=300 end
FS.modules.AuctionHouse:Prices()[111]=500
V.Snapshot=function(...) reads=reads+1; return old[9](...) end
SlashCmdList.FOREVERSUITE("inventory")
local result=assert(W.inventory)
assert(result.saved==1 and result.duplicates==1 and result.unknown==2)
assert(result.gear==1 and result.materials>=2 and not W:RefreshOnTick())
assert(#TEST.actions==0 and TEST.bags[0][1].stackCount==8 and reads==1)
local function row(kind,id)
    for _,r in ipairs(W.inventory.rows) do if r.kind==kind and r.item==id then return r end end
end
assert(row("Gear",333) and not row("Gear",334) and not row("Gear",338))
assert(row("Materials",111).detailLine:find("AH") and row("Materials",111).rank==10000)
local bound=false
for _,r in ipairs(W.rows) do
    if r.kind=="Materials" and r.item==111 and r.rank==20 then bound=r.detailLine:find("Vendor") end
end
assert(bound)
W:Perform(3); W:Refresh(); assert(#W.rows==1 and W.rows[1].kind=="Space" and reads==1)
clock=clock+8*86400
W:Perform(4); W:Refresh(); assert(row("Gear",333).text:find("8d") and reads==2)
worn=333; I:Equipped(1); worn=501
assert(not W.inventory and W.inventoryStale and not next(W.rows))
W:Perform(4); W:Refresh()
assert(not row("Gear",333).text:find("8d"))
TEST.combat=true
local before=reads
assert(not I:Scan() and reads==before)
TEST.combat=false
W.selected=W.rows[1]; W:Perform(2)
assert(not W.window:IsShown() and FS.modules.Bags.window:IsShown() and FS.modules.Bags.search=="#111")
assert(not FS.modules.Bags:Matches({id=1110,name="Item 1110"}))
assert(#TEST.actions==0 and not W.inventory)
G:PersonalRecord(true).spareSince=nil; G:PersonalRecord(true).bis=nil; I.watch=nil
C_Item.GetItemInfo,C_Item.GetItemStats,GetInventoryItemID,GetInventoryItemLink,GetServerTime,C_Item.IsEquippableItem,GetInventoryItemTexture,UnitLevel,V.Snapshot=unpack(old,1,9)
ResetTest()

-- TEST: Alt Manager separates characters and expires locks while keeping unavailable snapshots
ResetTest()
local FS=ForeverSuite
local W=FS.modules.Workbench
local old={ForeverSuiteHub,time,UnitName,GetNormalizedRealmName,GetMoney,UnitXPMax,GetXPExhaustion,GetNumSavedInstances,GetSavedInstanceInfo,RequestRaidInfo,date}
local now=1000000
ForeverSuiteHub={schemaVersion=1,characters={},legacy={imported=true}}
FS.Hub:Initialize()
time=function() return now end
date=function(_,stamp) return tostring(stamp) end
UnitName=function() return "Mage" end
GetNormalizedRealmName=function() return "Realm" end
GetMoney=function() return 12505 end
UnitXPMax=function() return 1000 end
GetXPExhaustion=function() return 1350 end
GetNumSavedInstances=function() return 2 end
GetSavedInstanceInfo=function(i) return "Test"..i,10,3600,1,i==1,false,0,true,10,"Heroic" end
local requests=0
RequestRaidInfo=function() requests=requests+1 end
FS.Hub:RecordIdentity()
local chars=FS.Hub:Characters()
local me=chars["Mage-Realm"]
assert(me.wallet.copper==12505 and me.rest.xp==1350)
me.professions={items={{name="Mining",skill=50,maximum=75}}}
chars["Alt-Realm"]={wallet={copper=7500,time=now},bank={counts={[17]=3},time=now}}
SlashCmdList.FOREVERSUITE("alts")
assert(W.window.heading:GetText()=="Alt Manager" and requests==1 and not W:RefreshOnTick())
assert(#W.rows==2 and W.status:find("2g 0s 5c",1,true))
local report=W:CharacterRecordText(me)
assert(report:find("135%",1,true) and report:find("Heroic",1,true) and report:find("1003600",1,true))
assert(not report:find("Test2") and W:CharacterRecordText(chars["Alt-Realm"]):find("#17 x3",1,true))
for _,term in ipairs({"Test1","mining"}) do
    W.window.search:SetText(term); W:Render()
    assert(W.window.visibleRows==1 and W.window.cells[1].row.record==me)
end
local before=me.lockouts
GetMoney=function() error("unknown") end
GetXPExhaustion=function() error("unknown") end
GetSavedInstanceInfo=function() return nil end
now=now+3601
FS.Alts:RefreshCurrent()
assert(me.lockouts==before and me.wallet.time==1000000 and me.rest.time==1000000)
assert(not W:CharacterRecordText(me):find("Test1"))
GetXPExhaustion=function() return nil end
GetNumSavedInstances=function() return 0 end
FS.Alts:RefreshCurrent()
assert(me.lockouts==before and me.rest.xp==0)
W:Event("UPDATE_INSTANCE_INFO")
assert(#me.lockouts.items==0 and me.lockouts.time==now)
FS.Hub.locked=true
GetMoney=function() return 12 end
FS.Alts:RefreshCurrent();assert(me.wallet.copper==12505)
FS.Hub.locked=false
W.window:Hide()
ForeverSuiteHub,time,UnitName,GetNormalizedRealmName,GetMoney,UnitXPMax,GetXPExhaustion,GetNumSavedInstances,GetSavedInstanceInfo,RequestRaidInfo,date=unpack(old,1,11)
FS.Hub:Initialize();ResetTest()

-- TEST: Alt Manager coalesces personal bank reads and rejects closed, shared or partial storage
ResetTest()
local FS=ForeverSuite
local K=FS.modules.Bank
local old={ForeverSuiteHub,time,UnitName,GetNormalizedRealmName,C_Bank,Enum,C_Container.GetContainerNumSlots,C_Container.GetContainerItemInfo,K.open,K.guildOpen}
ForeverSuiteHub={schemaVersion=1,characters={},legacy={imported=true}}
FS.Hub:Initialize()
time=function() return 500 end
UnitName=function() return "Mage" end
GetNormalizedRealmName=function() return "Realm" end
Enum={BankType={Character=0,Account=1}}
C_Bank={FetchPurchasedBankTabData=function(kind) assert(kind==0);return {{ID=12},{ID=13}} end}
local reads=0
C_Container.GetContainerNumSlots=function() return 2 end
C_Container.GetContainerItemInfo=function(bag,slot)
    reads=reads+1
    if slot==1 then return {itemID=123,stackCount=bag==12 and 2 or 3} end
end
K.open=true;K.guildOpen=false;K:Data().account=false
K:Event("BANK_TABS_CHANGED"); K:Event("BAG_UPDATE_DELAYED"); Drain()
local me=FS.Hub:Characters()["Mage-Realm"]
assert(me.bank.counts[123]==5 and reads==4)
local prev=me.bank
K:Event("BAG_UPDATE_DELAYED");K.open=false;Drain()
K.open=true;K:Data().account=true;K:Event("BAG_UPDATE_DELAYED");Drain()
K:Data().account=false;TEST.combat=true;K:Event("BAG_UPDATE_DELAYED");Drain();TEST.combat=false
assert(reads==4 and me.bank==prev)
C_Container.GetContainerItemInfo=function(_,slot) if slot==2 then error("partial") end end
K:Event("BAG_UPDATE_DELAYED");Drain();assert(me.bank==prev)
C_Container.GetContainerItemInfo=function() end
K:Event("BAG_UPDATE_DELAYED");Drain();assert(me.bank~=prev and not next(me.bank.counts))
ForeverSuiteHub,time,UnitName,GetNormalizedRealmName,C_Bank,Enum,C_Container.GetContainerNumSlots,C_Container.GetContainerItemInfo,K.open,K.guildOpen=unpack(old,1,10)
FS.Hub:Initialize();ResetTest()

-- TEST: Smart Tooltips uses opt-in controls, the real crafting index and only other characters' recorded stock
ResetTest()
local FS=ForeverSuite
local S,E,Q,W=FS.SmartTooltips,FS.Extensions,FS.modules.QoL,FS.modules.Workbench
local prior={ForeverSuiteHub,UnitName,GetNormalizedRealmName,FS.ProfessionCatalog,FS.GatheringCatalog,TooltipDataProcessor,Enum,S.installed,C_AddOns}
local P=FS.modules.Professions
local attempted=P.professionCatalogAttempted
ForeverSuiteHub={schemaVersion=1,legacy={imported=true},characters={
    ["Me-Home"]={bags={counts={[2589]=99}},bank={counts={[2589]=100}}},
    ["Me-Away"]={bags={counts={[2589]=2}},bank={counts={[2589]=3}}},
    ["Other-Home"]={bank={counts={[2589]=5}}},
    ["Third-Home"]={bags={counts={[2589]=7}}},
}}
FS.Hub:Initialize()
UnitName=function() return "Me" end
GetNormalizedRealmName=function() return "Home" end
local loads,hooks,callback=0,0
FS.ProfessionCatalog,FS.GatheringCatalog,P.professionCatalogAttempted=nil,nil,nil
C_AddOns={LoadAddOn=function(name)
    assert(name=="ForeverSuite_ProfessionData");loads=loads+1;LoadProfessionCatalogFixture()
end}
Enum={TooltipDataType={Item=0}}
TooltipDataProcessor={AddTooltipPostCall=function(kind,fn) assert(kind==0); hooks=hooks+1;callback=fn end}
S.installed=nil
local lines,clear={},nil
local tip={GetItem=function() return "Item","item:2589" end,AddLine=function(_,line) lines[#lines+1]=line end,
    HasScript=function() return true end,HookScript=function(_,name,fn) assert(name=="OnTooltipCleared");clear=fn end}
assert(E:AddWishlistItem("Cavern","Lord",2589))
assert(E:AddWishlistItem("Grotto","Hero",2589))
E:WishlistGoalForDrop("Grotto","Hero",2589).acquired=true
SlashCmdList.FOREVERSUITE("tooltips")
assert(W:Data().view==S.view and not W:RefreshOnTick() and #W.rows==3)
S:Tooltip(tip)
assert(#lines==0 and loads==0)
for i=1,3 do
    W.selected=W.rows[i]; W:Perform(1,"");W:Refresh()
end
local expected=0
for _,profession in pairs(FS.ProfessionCatalog.professions) do
    for _,recipe in ipairs(profession.recipes) do
        for i=1,#recipe[8],2 do if recipe[8][i]==2589 then expected=expected+1 end end
    end
end
assert(hooks==1 and loads==1 and expected>2 and S.uses[2589]:find(" +"..(expected-2).." recipes",1,true))
callback(tip,{id=2589});callback(tip)
assert(#lines==3 and lines[1]:find("Cavern / Lord",1,true) and not lines[1]:find("Hero"))
assert(lines[2]:find("9 in bags, 8 in banks",1,true) and lines[2]:find("Me-Away x5",1,true))
assert(not lines[2]:find("Me-Home",1,true) and lines[3]==S.uses[2589] and lines[3]:find("recipes",1,true))
clear(tip);lines={}
TEST.combat=true;callback(tip);TEST.combat=false
tip.IsForbidden=function() return true end;callback(tip);tip.IsForbidden=nil
callback(tip,{id=9999999});assert(#lines==0)
E:WishlistGoalForDrop("Cavern","Lord",2589).acquired=true
Q:Data().craftUses=false;Q:SettingsChanged()
callback(tip);assert(#lines==1 and not S.uses and loads==1)
clear(tip);Q:Data().altItems=false;callback(tip);assert(#lines==1)
W.window:Hide()
ForeverSuiteHub,UnitName,GetNormalizedRealmName,FS.ProfessionCatalog,FS.GatheringCatalog,TooltipDataProcessor,Enum,S.installed,C_AddOns=unpack(prior,1,9)
P.professionCatalogAttempted=attempted
FS.Hub:Initialize();ResetTest()

-- TEST: Dungeon Progress shares the run token, counts each kill once and keeps wishlist loot personal
ResetTest()
local FS=ForeverSuite
local D,F,E,W,L=FS.DungeonProgress,FS.Farming,FS.Extensions,FS.modules.Workbench,FS.modules.LootFeed
local old={ForeverSuiteHub,GetInstanceInfo,UnitName,GetNormalizedRealmName,UnitFullName,GetNumGroupMembers,FS.GearCatalog,C_Item.GetItemInfo,EJ_GetInstanceByIndex,EJ_GetEncounterInfoByIndex,C_LFGList,L.run,L.runs,F.live,F.owner,E.recentEncounters}
L.run,L.runs,F.live,F.owner,E.recentEncounters=nil,{},nil,nil,{}
ForeverSuiteHub={schemaVersion=1,characters={},legacy={imported=true}}
FS.Hub:Initialize()
local player,zone,kind="Me","Cavern","party"
GetInstanceInfo=function() return zone,kind,1,"Normal",nil,nil,nil,777 end
UnitName=function() return player end
GetNormalizedRealmName=function() return "Realm" end
UnitFullName=function() return player,"Realm" end
GetNumGroupMembers=function() return 0 end
FS.GearCatalog={sources={{"Boss","Cavern","Lord"},{"Boss","Cavern","Witch"},{"Boss","Raid","King"}},items={}}
C_Item.GetItemInfo=function() end
C_LFGList=nil
EJ_GetInstanceByIndex=function(i,raid) if i==1 then return raid and 20 or 10,raid and "Raid" or "Cavern" end end
EJ_GetEncounterInfoByIndex=function(i,id) if i==1 and id==10 then return "Lord","",33 end end
assert(E:AddWishlistItem("Cavern","Lord",4242))
local function fire(event,...) E.events.scripts.OnEvent(E.events,event,...) end
L:CheckDungeon();L:CheckDungeon()
local d=F.live.dungeon
assert(d.runs==1 and not next(d.bosses))
fire("ENCOUNTER_END",11,"Lord",1,5,0)
assert(not next(d.bosses))
TEST.combat=true
fire("ENCOUNTER_END",11,"Lord",1,5,1)
fire("BOSS_KILL",11,"Lord alternate name")
TEST.combat=false
assert(d.bosses.lord.kills==1 and d.bosses.lord.run==1)
L.run=nil;F.live=nil;F.owner=nil;L:CheckDungeon()
fire("ENCOUNTER_END",11,"Lord",1,5,1)
assert(d.runs==1 and d.bosses.lord.kills==1)
L:CompleteDungeon();L:CompleteDungeon();D:Completed(zone);assert(d.completions==1)
fire("ENCOUNTER_LOOT_RECEIVED",11,4242,"item:4242",1,"Someone")
SlashCmdList.FOREVERSUITE("dungeons")
assert(W:Data().view==D.view and #W.rows==1 and W.rows[1].missing==1 and not W:RefreshOnTick())
W.selected=W.rows[1];W:Perform(1,"");W:Refresh()
assert(#W.rows==3 and W.rows[1].goal and W.rows[1].text:find("#4242",1,true))
assert(W.rows[2].text:find("Defeated",1,true) and W.rows[3].text:find("No kill recorded",1,true))
assert(W.progressWaiting[4242])
C_Item.GetItemInfo=function(id) if id==4242 then return "Crown","item:4242" end end
FS.modules.GearAdvisor:Event("GET_ITEM_INFO_RECEIVED",4242,true);Drain()
assert(W.rows[1].text:find("Crown",1,true) and not W.progressWaiting[4242])
fire("ENCOUNTER_LOOT_RECEIVED",11,4242,"item:4242",1,"Me");Drain()
assert(E:WishlistGoalForDrop(zone,"Lord",4242).acquired and #W.rows==2)
kind="none";L:CheckDungeon();kind="party";L:CheckDungeon();Drain()
assert(d.runs==2 and W.rows[1].text:find("No kill recorded",1,true))
fire("BOSS_KILL",11,"Lord");Drain()
assert(d.bosses.lord.kills==2 and W.rows[1].text:find("Defeated",1,true))
W:Perform(4,"");W:Refresh();assert(not W.progressKey and W.rows[1].missing==0)
kind="raid";zone="Raid";L:CheckDungeon();fire("BOSS_KILL",12,"King")
assert(not F.live.dungeon)
player="Alt";zone="Cavern";kind="party";L:CheckDungeon()
local other=F.live.dungeon
assert(other~=d and other.runs==1 and not next(other.bosses))
FS.Hub.locked=true;fire("BOSS_KILL",11,"Lord");FS.Hub.locked=false
assert(not next(other.bosses))
L:Data().dungeonRuns=false;L:CheckDungeon()
fire("BOSS_KILL",11,"Lord");Drain()
assert(not next(other.bosses) and W.status:find("paused",1,true))
W.window:Hide()
ForeverSuiteHub,GetInstanceInfo,UnitName,GetNormalizedRealmName,UnitFullName,GetNumGroupMembers,FS.GearCatalog,C_Item.GetItemInfo,EJ_GetInstanceByIndex,EJ_GetEncounterInfoByIndex,C_LFGList,L.run,L.runs,F.live,F.owner,E.recentEncounters=unpack(old,1,16)
FS.Hub:Initialize();ResetTest()

-- TEST: Missing optional data packs preserve legacy tooltip hooks and observed dungeon history
ResetTest()
local FS=ForeverSuite
local S,Q,W,P,G=FS.SmartTooltips,FS.modules.QoL,FS.modules.Workbench,FS.modules.Professions,FS.modules.GearAdvisor
local old={ForeverSuiteHub,GameTooltip,TooltipDataProcessor,S.installed,FS.ProfessionCatalog,FS.GearCatalog,P.professionCatalogAttempted,G.catalogAttempted,UnitName,GetNormalizedRealmName,GetInstanceInfo}
local scripts,lines={},{}
GameTooltip={HasScript=function() return true end,HookScript=function(_,name,fn) scripts[name]=fn end,
    GetItem=function() return "Hat","item:123" end,AddLine=function(_,line) lines[#lines+1]=line end}
TooltipDataProcessor,S.installed,FS.ProfessionCatalog,FS.GearCatalog=nil,nil,nil,nil
P.professionCatalogAttempted,G.catalogAttempted=true,true
ForeverSuiteHub={schemaVersion=2,characters={["Me-Realm"]={farm={den={visits=4,dungeon={name="Den",runs=4,bosses={king={name="King",kills=2,run=4}}}}}}},legacy={imported=true}}
FS.Hub:Initialize()
UnitName=function() return "Me" end
GetNormalizedRealmName=function() return "Realm" end
GetInstanceInfo=function() return "Town","none" end
assert(FS.Extensions:AddWishlistItem("Den","King",123))
Q:Data().craftUses=true;Q:Data().wishlistItems=true;Q:SettingsChanged()
assert(not S.uses and scripts.OnTooltipSetItem)
scripts.OnTooltipSetItem(GameTooltip)
assert(#lines==1 and lines[1]:find("Den",1,true))
scripts.OnTooltipCleared(GameTooltip)
local legacy=GameTooltip
GameTooltip=old[2]
Q:Data().enabled=false;Q:SettingsChanged()
scripts.OnTooltipSetItem(legacy);assert(#lines==1)
W:Choose("Dungeon Progress Tracker")
local found
for _,r in ipairs(W.rows) do if r.id=="den" then found=r end end
assert(found and found.runs==4 and found.missing==1)
W.selected=found;W:Perform(1,"");W:Refresh()
assert(#W.rows==2 and W.rows[2].text:find("Defeated",1,true))
W.window:Hide()
ForeverSuiteHub,GameTooltip,TooltipDataProcessor,S.installed,FS.ProfessionCatalog,FS.GearCatalog,P.professionCatalogAttempted,G.catalogAttempted,UnitName,GetNormalizedRealmName,GetInstanceInfo=unpack(old,1,11)
FS.Hub:Initialize();ResetTest()

-- TEST: Quick Settings applies current profile options, respects disabled modules and scales with the Control Center
ResetTest()
local FS=ForeverSuite
local db=FS.db
SlashCmdList.FOREVERSUITE("quick")
local quick,f=FS.Workspace.quickSettings,FS.window
assert(f:IsShown() and f.workspacePage=="tools" and quick:IsShown() and #quick.buttons==6)
local before=#TEST.frames
local fields={{"minimap","show"},{"quests","tracker"},{"map","navigation"},{"gearAdvisor","tooltips"},{"lootFeed","showInCombat"}}
for i,field in ipairs(fields) do
    local ref,key=db[field[1]],field[2]
    local value=ref[key]
    quick.buttons[i]:Click()
    assert(ref[key]~=value and db.profiles.saved[db.profiles.current][field[1]][key]==ref[key],field[1])
    quick.buttons[i]:Click();assert(ref[key]==value)
end
local p=quick.buttons[6]
p:Click();assert(db.dynamicPerformance.mode=="raid" and p:GetText():find("Raid",1,true))
assert(db.profiles.saved[db.profiles.current].dynamicPerformance.mode=="raid")
for i=1,3 do p:Click() end
assert(db.dynamicPerformance.mode=="off")
local value=db.quests.tracker
FS:SetModuleEnabled("Quests",false);FS:RefreshConfig()
assert(not quick.buttons[2]:IsEnabled())
quick.buttons[2]:Click();assert(db.quests.tracker==value)
FS:SetModuleEnabled("Quests",true)
TEST.combat=true;p:Click();TEST.combat=false;assert(db.dynamicPerformance.mode=="off")
FS.databaseReadOnly=true;p:Click();FS.databaseReadOnly=nil;assert(db.dynamicPerformance.mode=="off")
db.typography.global.size=24;db.typography.global.scale=1.5;FS.Typography:Apply()
FS:LayoutConfigText()
for i,b in ipairs(quick.buttons) do
    assert(b.point[2]+b:GetWidth()<=quick:GetWidth() and -b.point[3]+b:GetHeight()<=quick:GetHeight())
    if i>3 then assert(-b.point[3]>-quick.buttons[i-3].point[3]+quick.buttons[i-3]:GetHeight()) end
end
assert(-quick.point[3]+quick:GetHeight()<-FS.Workspace.dashboard.point[3])
db.typography.global.size=0;db.typography.global.scale=1;FS.Typography:Apply()
FS:SetModuleFilter("gear")
assert(not quick:IsShown() and FS.Workspace.browse:IsShown())
FS.Workspace.browse:Click()
assert(FS.Beginner.searchWindow:IsShown() and FS.Beginner.searchWindow.search:GetText()=="gear")
FS.Workspace:ShowQuickSettings()
assert(quick:IsShown() and f.scrollOffset==0 and f.moduleQuery=="")
local count=#TEST.frames;for i=1,4 do FS:LayoutConfigText() end;assert(#TEST.frames==count and count>=before)
FS:CloseOtherWindows();ResetTest()

-- TEST: Global Search groups five sources, keeps focus and only indexes inventory once per open session
ResetTest()
local FS=ForeverSuite
local B,A,W=FS.Beginner,FS.modules.TalentAdvisor,FS.modules.Workbench
local old={UnitClass,A.catalog,A.draft,A.compareKeys,A.tab,FS.GearCatalog,C_Item.GetItemInfo,C_Item.IsItemDataCachedByID,C_Container.GetContainerItemInfo,C_Container.GetContainerNumSlots,ForeverSuiteHub,A.current,A.currentReady}
UnitClass=function() return "Mage","MAGE" end
A.catalog=nil
ForeverSuiteHub={schemaVersion=2,characters={["Alt-Realm"]={bank={counts={[101]=3}}}},legacy={imported=true}}
FS.Hub:Initialize()
local reads=0
C_Container.GetContainerNumSlots=function(bag) return bag==0 and 1 or 0 end
C_Container.GetContainerItemInfo=function() reads=reads+1;return {itemID=101} end
local names={[101]="Frost Silk",[102]="Frost Circlet"}
C_Item.GetItemInfo=function(id) if names[id] then return names[id],"item:"..id end end
C_Item.IsItemDataCachedByID=function(id) return names[id]~=nil end
FS.GearCatalog={sources={{"Boss","Cavern","Mage"}},items={[102]={1,1,{1}},[333]={1,1,{1}}}}
local current=FS.db.profiles.current
FS.db.extras.contexts["Frost test"]={}
FS.db.profiles.communityPresets["tester"]={name="Frost raid",author="Example",version="1",description="Test layout",code="untouched"}
local p=assert(A:Catalog().builds[1])
A.draft=A:AsDraft(p);local draft=A.draft
local selected=A:Data().selected
SlashCmdList.FOREVERSUITE("search frost")
local f=B.searchWindow
assert(f:IsShown() and f.index.items and f.index.settings and f.search:HasFocus() and f.category=="All")
local index=f.index
local groups={}
for _,r in ipairs(B:Find("frost","All",index)) do groups[r.group]=true end
assert(groups.Items and groups.Presets and groups.Talents)
local before=reads
for _,query in ipairs({"fros","frost","frost silk"}) do
    f.search:SetText(query);f.search.scripts.OnTextChanged(f.search,true)
    assert(f.index==index and f.search:HasFocus() and reads==before)
end
assert(f.rows[1]:GetText():find("Frost Silk",1,true))
f.rows[1]:Click()
assert(B.itemResult:IsShown() and B.itemResult.description:GetText():find("Alt-Realm x3",1,true) and not f.index)
B.itemResult.back:Click()
assert(f:IsShown() and f.search:GetText()=="frost silk")
B:Search("frost");f.filters[4]:Click()
assert(f.category=="Items" and f.rows[1]:GetText():find("Circlet") and not f.rows[3]:IsShown())
f.rows[1]:Click();assert(B.itemResult.description:GetText():find("Cavern / Mage",1,true))
B:Search("item:102");assert(f.rows[1]:GetText():find("#102",1,true))
B:Search("#999999");assert(f.rows[1]:GetText():find("#999999",1,true))
B:Search("frost test");f.filters[6]:Click();f.rows[1]:Click()
assert(W:Data().view=="Layout presets" and W.selected.id=="Frost test")
B:Search("example")
f.filters[6]:Click();f.rows[1]:Click()
assert(W:Data().view=="Profiles" and W.selected.id=="communityPreset:tester" and FS.db.profiles.current==current)
B:Search("frostbolt");f.filters[5]:Click();f.rows[1]:Click()
assert(B.talentResult:IsShown() and B.talentResult.title:GetText():find("Frostbolt"))
B.talentResult.back:Click();assert(f.category=="Talents")
B:Search("Frost Leveling");f.rows[1]:Click()
assert(A.comparing[1].plan.name=="Frost Leveling" and A.draft==draft and A:Data().selected==selected)
B:Search("map");f.filters[3]:Click();f.rows[1]:Click()
assert(B.moduleWindow.owner=="Map")
B:Search("chat timestamp");f.filters[2]:Click();assert(f.rows[1]:GetText():lower():find("timestamp"))
B:Search("nomatchzzzz");assert(not f.rows[1]:IsShown() and f.description:GetText():find("No matches"))
B:Search("",1,"Modules");assert(f.rows[9]:IsShown());f.rows[9]:Click();assert(f.page==2)
f.search.scripts.OnEscapePressed(f.search)
assert(not f:IsShown() and f.index==nil)
TEST.combat=true;assert(not B:Search("frost") and not f:IsShown());TEST.combat=false
FS:CloseOtherWindows()
UnitClass,A.catalog,A.draft,A.compareKeys,A.tab,FS.GearCatalog,C_Item.GetItemInfo,C_Item.IsItemDataCachedByID,C_Container.GetContainerItemInfo,C_Container.GetContainerNumSlots,ForeverSuiteHub,A.current,A.currentReady=unpack(old,1,13)
A.comparing=nil;A.dirty=true;FS.Hub:Initialize();ResetTest()

-- TEST: Notification Center retains distinct details, collapses repeats and searches across grouped notices
ResetTest()
local FS=ForeverSuite
local E,W,N=FS.Extensions,FS.modules.Workbench,FS.Notifications
local old={E.notifications,E.alerts,E.noticeTimes,W.noticeByType,GetTime,time,date}
local now=1000
GetTime=function() return now end
time=function() return 5000+now end
date=function(_,t) return tostring(t) end
E.notifications,E.alerts,E.noticeTimes,W.noticeByType={},{},{},nil
SlashCmdList.FOREVERSUITE("notifications")
assert(W:Data().view==N.view and not W:RefreshOnTick())
E:Alert("Low stock",false,"Ore")
local first=E.notifications[1]
for i=1,20 do E:Alert("Low stock",false,"Ore") end
assert(first.count==21 and not first.more and #E.notifications==1 and N.pending)
E:Alert("Keyword")
now=1009
E:Alert("Low stock",false,"Silk")
E:Alert("Low stock",false,"Silk")
Drain()
assert(#W.rows==2 and W.rows[1].id==first.id and W.rows[1].count==23)
assert(W.rows[1].detailLine:find("Ore  x21",1,true) and W.rows[1].detailLine:find("Silk  x2",1,true))
W.window.search:SetText("silk");W:Render();assert(W.window.visibleRows==1)
W.window.search:SetText("");W.selected=W.rows[1]
now=1010
E:Alert("Low stock",false,"Cloth");Drain()
assert(#W.rows==3 and W.selected.id==first.id)
W:Perform(4,"");W:Refresh()
assert(#W.rows==2 and W.rows[1].count==24 and W.rows[1].category=="Low stock")
W.selected=W.rows[1];W:Perform(3,"")
local details=E.dialog.edit:GetText()
assert(details:find("Cloth") and details:find("Silk") and details:find("6000 - 6009",1,true))
E.dialog.cancel:Click();W.selected=W.rows[1];W:Perform(1,"")
assert(W:Data().view=="Alerts" and W.selected.name=="Low stock")
W:Choose(N.view);W:Perform(2,"");W:Refresh()
assert(not next(E.notifications) and #W.rows==0)
TEST.combat=true
for i=1,200 do E:Alert("Important cast",false,"Spell "..i) end
assert(not N.pending and #E.notifications==1 and E.notifications[1].count==200)
assert(#E.notifications[1].more==7 and E.notifications[1].overflow==192)
TEST.combat=false;W:Event("PLAYER_REGEN_ENABLED")
assert(#W.rows==1 and W.rows[1].count==200)
W.window:Hide()
E.notifications,E.alerts,E.noticeTimes,W.noticeByType,GetTime,time,date=unpack(old,1,7)
ResetTest()

-- TEST: AFK Mode keeps alert history quiet, reuses the clock and drops every active-only listener on return
ResetTest()
local FS=ForeverSuite
local A,Q,E=FS.AFK,FS.modules.QoL,FS.Extensions
local old={UnitIsAFK,GetZoneText,GetSubZoneText,GetGameTime,date,PlaySound,E.notifications,E.alerts,E.noticeTimes,C_Timer.NewTicker}
local away,zone,sounds=false,"Ironforge",0
UnitIsAFK=function(unit) assert(unit=="player");return away end
GetZoneText=function() return zone end
GetSubZoneText=function() return "The Commons" end
date=function() return "14:09" end
PlaySound=function() sounds=sounds+1;return true end
C_Timer.NewTicker=nil
E.notifications,E.alerts,E.noticeTimes={},{},{}
Q:SettingsChanged()
local function fire(event,unit) A.events.scripts.OnEvent(A.events,event,unit) end
assert(not Q:Data().afkMode and not A.events.events.PLAYER_FLAGS_CHANGED and not A.active)
SlashCmdList.FOREVERSUITE("afk settings")
local panel=FS.Beginner.afkSettings
assert(panel:IsShown())
panel.rows[1]:Click()
local f=A.frame
assert(A.active and f:IsShown() and f.clock:GetText()=="14:09" and f.zone:GetText()=="The Commons  /  Ironforge")
assert(A.events.events.PLAYER_REGEN_DISABLED and f.scripts.OnUpdate)
local alert=E:AlertOptions("Low stock",true)
alert.sound="Bell";alert.popup=true
E:Alert("Low stock",false,"Ore")
assert(sounds==0 and #E.notifications==1 and not (E.alertPopup and E.alertPopup:IsShown()))
TEST.now=TEST.now+65
f.scripts.OnUpdate(f,1)
assert(f.duration:GetText():find("00:01:05",1,true))
zone="Dun Morogh";fire("ZONE_CHANGED_NEW_AREA")
assert(f.zone:GetText():find(zone,1,true))
f.back:Click()
assert(not f:IsShown() and not A.active and not f.scripts.OnUpdate and not next(A.events.events))
E:Alert("Low stock",false,"Cloth");assert(sounds==1 and E.alertPopup:IsShown())
SlashCmdList.FOREVERSUITE("afk");assert(A.active and A.frame==f and not E.alertPopup:IsShown())
SlashCmdList.FOREVERSUITE("afk");assert(not A.active)
panel.rows[2]:Click()
assert(A.automatic and A.events.events.PLAYER_FLAGS_CHANGED and not A.events.events.READY_CHECK)
assert(FS.db.profiles.saved[FS.db.profiles.current].qol.afkMode)
away=true;fire("PLAYER_FLAGS_CHANGED","party1");assert(not A.active)
fire("PLAYER_FLAGS_CHANGED","player");assert(A.active)
f:Hide();fire("PLAYER_FLAGS_CHANGED","player");assert(not A.active)
away=false;fire("PLAYER_FLAGS_CHANGED","player")
away=true;fire("PLAYER_FLAGS_CHANGED","player");assert(A.active)
TEST.combat=true;fire("PLAYER_REGEN_DISABLED");assert(not A.active and not A:Open())
TEST.combat=false;fire("PLAYER_FLAGS_CHANGED","player");assert(not A.active)
away=false;fire("PLAYER_FLAGS_CHANGED","player")
for _,event in ipairs({"PLAYER_STARTED_MOVING","READY_CHECK","LFG_PROPOSAL_SHOW","RESURRECT_REQUEST","PLAYER_LEAVING_WORLD"}) do
    assert(A:Open() and A.events.events[event]);fire(event);assert(not A.active and not A.events.events[event])
end
away=true;fire("PLAYER_FLAGS_CHANGED","player");assert(A.active)
away=false;fire("PLAYER_FLAGS_CHANGED","player");assert(not A.active)
local cancelled=false
C_Timer.NewTicker=function(seconds,run)
    assert(seconds==1 and type(run)=="function")
    return {Cancel=function() cancelled=true end}
end
date=nil;GetGameTime=function() return 7,3 end
assert(A:Open() and f.clock:GetText()=="07:03" and not f.scripts.OnUpdate)
Q:Data().enabled=false;Q:SettingsChanged()
assert(cancelled and not A:Open() and not A.timer and not next(A.events.events))
Q:Data().afkMode=false;Q:Data().enabled=true;Q:SettingsChanged()
FS:CloseOtherWindows();Drain()
UnitIsAFK,GetZoneText,GetSubZoneText,GetGameTime,date,PlaySound,E.notifications,E.alerts,E.noticeTimes,C_Timer.NewTicker=unpack(old,1,10)
ResetTest()

-- TEST: Backup Manager stages one snapshot before release upgrades and reuses schema backups
ResetTest()
local FS=ForeverSuite
local version=FS.version
local m=FS.db.profiles
FS.Extensions:Normalize()
assert(#m.backups==0)
m.lastAddonVersion=nil
FS.db.patchLog.lastSeenVersion="1.0.9"
FS.db.gear.warn=nil
assert(FS.Extensions:AddWishlistItem("Raid","Boss",123))
FS.version="1.0.10"
FS:InitializeDatabase()
local item=m.backups[1]
assert(#m.backups==1 and item.version=="1.0.9" and m.lastAddonVersion==FS.version)
assert(item.data.gear.warn==nil and FS.db.gear.warn==true and not item.data.profiles and not item.data.extras.wishlist)
FS:InitializeDatabase()
assert(#m.backups==1)
FS.db.schemaVersion=3
FS.version="1.1.0"
FS:InitializeDatabase()
assert(#m.backups==2 and m.backups[1].data.schemaVersion==3 and m.backups[1].version=="1.0.10")
FS:InitializeDatabase()
assert(#m.backups==2)
FS.version=version
ResetTest()

-- TEST: Backup Manager protects the overwritten profile once and keeps current personal settings
ResetTest()
local FS=ForeverSuite
local P,m=FS.modules.Profiles,FS.db.profiles
FS.Extensions:Normalize()
local point=P:Backup("Raid",nil,"Ready")
m.saved.Raid=P:Snapshot()
m.saved.Raid.gear.warn=false
FS.db.gear.warningPercent=18
FS.db.quests.partyProgress=true
assert(FS.Extensions:AddWishlistItem("Raid","Boss",123))
point.data.schemaVersion=FS.schemaVersion+1
assert(not P:RestoreBackup(1) and not m.saved.Raid.gear.warn and #m.backups==1 and m.current=="Default")
point.data.schemaVersion=FS.schemaVersion
assert(P:RestoreBackup(1) and m.current=="Raid" and FS.db.gear.warn)
assert(#m.backups==2 and m.backups[1].name=="Raid" and not m.backups[1].data.gear.warn)
assert(m.saved.Default.gear.warningPercent==18 and FS.db.quests.partyProgress and FS.Extensions:WishlistGoalForDrop("Raid","Boss",123))
assert(P:RestoreBackup(1) and not FS.db.gear.warn and #m.backups==3)
assert(P:Load("Default","automatic") and #m.backups==3)
FS:ResetDatabase()
assert(#FS.db.profiles.backups==4 and FS.db.profiles.backups[1].reason=="Before settings reset")
assert(P:RestoreBackup(1) and FS.db.gear.warningPercent==18)
ResetTest()

-- TEST: Backup Manager creates, compares and confirms by identity even when the list changes
ResetTest()
local FS=ForeverSuite
local P,E,W=FS.modules.Profiles,FS.Extensions,FS.modules.Workbench
SlashCmdList.FOREVERSUITE(" BACKUPS ")
local f=W.window
assert(f:IsShown() and W:Data().view==FS.ProfileBackups.view and not W:RefreshOnTick())
assert(f.actionButtons[1]:IsEnabled() and not f.actionButtons[2]:IsEnabled())
f.actionButtons[1]:Click()
E.form.edits[1]:SetText("Raid layout")
E.form.save:Click()
local list=FS.db.profiles.backups
assert(#list==1 and list[1].reason=="Raid layout" and f:IsShown())
FS.db.gear.warn=false
f.search:SetText("raid lay")
f.cells[1]:Click()
f.actionButtons[2]:Click()
assert(E.dialog:IsShown() and E.dialog.edit:GetText():find("warn") and not FS.db.gear.warn)
E.dialog:Hide()
W:Choose("Profiles",nil,"")
f.actionButtons[4]:Click()
assert(W:Data().view==FS.ProfileBackups.view)
f.cells[1]:Click()
f.actionButtons[3]:Click()
assert(E.form:IsShown() and #list==1)
E.form.cancel:Click()
assert(#list==1 and not FS.db.gear.warn)
f.cells[1]:Click()
f.actionButtons[3]:Click()
E.form.save:Click()
assert(#list==2 and FS.db.gear.warn)
f.cells[1]:Click()
f.actionButtons[4]:Click()
for i=1,5 do P:Backup("Default",nil,"Replacement "..i) end
E.form.save:Click()
assert(E.form:IsShown() and #list==5 and list[1].reason=="Replacement 5")
E.form.cancel:Click()
f.cells[1]:Click()
f.actionButtons[4]:Click()
TEST.combat=true
E.form.save:Click()
assert(#list==5)
TEST.combat=false
E.form.save:Click()
assert(#list==4 and list[1].reason=="Replacement 4")
FS:CloseOtherWindows()
ResetTest()

-- TEST: Theme Editor validates isolated previews, paints windows and reverts the entire edit
ResetTest()
local FS=ForeverSuite
local D,T,P,E=FS.ThemeEditor,FS.Themes,FS.modules.Profiles,FS.Extensions
E:Normalize();T:Refresh()
local global=FS.db.typography.global
local original=FS.db.appearance.theme
FS.db.typography.modules.Map=E.Copy(global)
FS.db.typography.modules.Map.scale=1.3
local before=#FS.db.profiles.backups
FS:ShowThemePicker().editor:Click()
local f=D.panel
local c=f.controls
assert(f:IsShown() and FS.window.embeddedPage==f)
c.base:Click()
c.surface:SetText("#FFFFFF"); c.surface.scripts.OnTextChanged(c.surface)
assert(not D:Apply() and not f.apply:IsEnabled() and FS.db.appearance.theme==original)
c.surface:SetText("112233"); c.accent:SetText("#28DFE8"); c.border:SetText("DEAB70")
c.family:Click(); c.family:Click(); c.scale:Click(); c.outline:Click(); c.outline:Click()
c.opacity:Click(); c.trim:Click(); c.background:Click()
assert(f.apply:IsEnabled() and not FS.db.appearance.editor and global.scale==1 and T.frames[f.sample].edge==3)
assert(f.sample.backdropColor[4]==.4 and T.frames[f.sample].parts[5]:GetAlpha()==0)
TEST.combat=true;assert(not D:Apply());TEST.combat=false
assert(#FS.db.profiles.backups==before)
f.apply:Click()
assert(FS.db.appearance.theme=="Void Forge" and T:Palette().surface[1]==17/255)
assert(FS.window.backdropColor[4]==.4 and T.frames[FS.window].parts[1]:GetAlpha()==0 and T.frames[FS.window].edge==3)
assert(global.scale==1.1 and global.family=="Friz Quadrata" and global.outline=="Thin")
assert(FS.db.typography.modules.Map.scale==1.3 and FS.db.profiles.saved.Default.appearance.editor.trim=="Bold")
assert(not D:Apply() and #FS.db.profiles.backups==before+1)
f.back:Click()
assert(not D.draft and FS.window.embeddedPage==FS.themePicker)
assert(E:Undo() and not FS.db.appearance.editor and not FS.db.appearance.community and FS.db.typography.global.scale==1)
assert(T.frames[FS.window].parts[1]:GetAlpha()>.8 and T.frames[FS.window].edge==1)
assert(P:RestoreBackup(1) and not T.editor)
FS:CloseOtherWindows()
ResetTest()

-- TEST: Theme Editor persists with its profile and clears window overrides on built-in theme selection
ResetTest()
local FS=ForeverSuite
local D,P,T=FS.ThemeEditor,FS.modules.Profiles,FS.Themes
T:Refresh()
SlashCmdList.FOREVERSUITE("theme")
local f=D.panel
f.reset:Click()
f.controls.opacity:Click()
assert(D:Apply())
local original=FS.db.profiles.current
assert(P:Save("Other"))
assert(not D:Apply())
f.back:Click()
FS.themePicker.cards[3]:Click()
assert(not T.editor and not FS.db.appearance.editor)
assert(P:Load(original) and T.editor and T.editor.opacity==40)
SlashCmdList.FOREVERSUITE("memory")
assert(FS.modules.Workbench.window.backdropColor[4]==.4)
FS.db.appearance.editor={opacity=-100,background="bad",trim="bad"}
T:Refresh()
assert(T.editor.opacity==40 and T.editor.background=="Solid" and T.editor.trim=="Fine")
FS.db.appearance.editor={opacity="bad"}
T:Refresh()
assert(not T.editor and FS.modules.Workbench.window.backdropColor[4]==1)
FS:CloseOtherWindows()
ResetTest();T:Refresh()

-- TEST: Memory Inspector bounds its scans, counts unique data, and separates addon memory from module payloads
ResetTest()
local FS=ForeverSuite
local I,W,G=FS.MemoryInspector,FS.modules.Workbench,FS.modules.GearAdvisor
local update,usage,cache=UpdateAddOnMemoryUsage,GetAddOnMemoryUsage,G.plannerItemCache
local reads=0
UpdateAddOnMemoryUsage=function() reads=reads+1 end
GetAddOnMemoryUsage=function(name) assert(name==FS.name);return 3072 end
I.counts=nil;I.order=1
SlashCmdList.FOREVERSUITE("memory")
local f=W.window
assert(W:Data().view==I.view and not W:RefreshOnTick() and reads==0)
G.plannerItemCache=nil
f.actionButtons[1]:Click()
local initial=I.counts.GearAdvisor
assert(I.memory==3 and reads==1 and not initial.change)
local shared={"distinct test string","distinct test string"}
G.plannerItemCache={shared,shared}
shared[3]=shared
f.actionButtons[1]:Click()
local updated=I.counts.GearAdvisor
assert(updated.strings-initial.strings==#"distinct test string" and updated.change==5 and updated.tables-initial.tables==2)
f.search:SetText("GearAdvisor");f.search.scripts.OnTextChanged(f.search)
f.cells[1]:Click();f.actionButtons[4]:Click()
assert(FS.Extensions.dialog.edit:GetText():find("Additional cache entries: 5",1,true))
FS.Extensions.dialog:Hide()
for i=1,6000 do shared[i]=i end
I:Scan()
assert(I.counts.GearAdvisor.partial and I.counts.GearAdvisor.entries==5000 and not I.counts.GearAdvisor.change)
TEST.combat=true;I:Scan();TEST.combat=false
assert(reads==3)
G.plannerItemCache=cache
UpdateAddOnMemoryUsage,GetAddOnMemoryUsage=update,usage
I.counts=nil;I.memory=nil
FS:CloseOtherWindows()
ResetTest()

-- TEST: Memory Inspector handles negative samples, missing CPU timing and unavailable heap readings without leaving hooks
ResetTest()
local FS=ForeverSuite
local I,P,M,W=FS.MemoryInspector,FS.Performance,FS.modules.Map,FS.modules.Workbench
local oldTick,clock,heap,previous,mode=M.Tick,debugprofilestop,gcinfo,P.lastRun,P.modulesView
local kb=100
debugprofilestop=nil;gcinfo=function() return kb end
local function tick(self,n) kb=kb+n;return n,nil,1 end
M.Tick=tick
SlashCmdList.FOREVERSUITE("memory")
local f=W.window
f.actionButtons[2]:Click()
assert(P.run and M.Tick~=tick and not P.run.clock)
TEST.combat=true
assert(M:Tick(3)==3 and M:Tick(-8)==-8)
TEST.combat=false
f.actionButtons[2]:Click()
assert(M.Tick==tick and not P.run)
local stat=P.lastRun.stats.Map
assert(stat.heapCalls==2 and stat.delta==-5 and stat.largest==3 and stat.drops==1)
f.actionButtons[3]:Click();f.actionButtons[3]:Click()
assert(I.order==3 and W.rows[1].id=="Map" and W.rows[1].text:find("-5.0 KiB",1,true))
f.cells[1]:Click();f.actionButtons[4]:Click()
assert(FS.Extensions.dialog.edit:GetText():find("retained memory",1,true))
FS.Extensions.dialog:Hide()
gcinfo=function() error("unavailable") end
I:Action(2)
assert(P.run and M.Tick==tick and not P.run.heap)
P:StopRun()
local rows,_,status=I:Report()
assert(#rows==0 and status:find("Heap unavailable",1,true))
M.Tick,debugprofilestop,gcinfo,P.lastRun,P.modulesView=oldTick,clock,heap,previous,mode
I.order=1
FS:CloseOtherWindows();Drain();ResetTest()
