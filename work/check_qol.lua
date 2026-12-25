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
