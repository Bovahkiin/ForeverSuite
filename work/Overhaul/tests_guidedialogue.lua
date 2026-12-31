local FS=ForeverSuiteBeta
local G,C,Q=FS.Guide,FS.Compatibility,FS.modules.Quests
local enabled={}
C.Loaded=function(_,name) return enabled[name]==true end
local combat,shift=false,false
InCombatLockdown=function() return combat end
IsShiftKeyDown=function() return shift end
local auto={accept=true,turnin=true,gossip=true}
local current,other={questID=711},{questID=722}
local ctx={step=current,steps={current,other},byID={}}
G.active,G.ctx,G.db=true,ctx,{auto=auto}
local npc="Creature-0-0-0-0-8-004"
UnitGUID=function(unit) if unit=="npc" then return npc end end
local id,full=711,false
local calls={}
local function record(action,value) calls[#calls+1]={action,value} end
local function check(action,value)
    assert(#calls==1 and calls[1][1]==action and calls[1][2]==value,"unexpected action, wanted "..action)
    calls={}
end
local function quiet()
    assert(#calls==0,"unexpected automated quest action")
end
local function event(key,...) G:DialogueEvent(key,...) end
GetQuestID=function() return id end
AcceptQuest=function() record("accept",id) end
GetQuestReward=function(choice) record("reward",choice) end
CompleteQuest=function() record("complete",id) end
C_QuestLog={
    IsOnQuest=function(k) return ctx.byID[k]~=nil end,
    IsComplete=function(k) return ctx.byID[k] and ctx.byID[k].complete==true end,
    IsQuestFlaggedCompleted=function() return false end,
    GetMaxNumQuestsCanAccept=function() return 20 end,
    GetNumQuestLogEntries=function() return 24,full and 20 or 4 end,
}
local choices,money,items,currencies=0,0,0,0
GetNumQuestChoices=function() return choices end
GetQuestMoneyToGet=function() return money end
GetNumQuestItems=function() return items end
GetNumQuestCurrencies=function() return currencies end
IsQuestCompletable=function() return true end
QuestGetAutoAccept=function() return false end
QuestIsFromAdventureMap=function() return false end
QuestIsFromAreaTrigger=function() return false end
local data=Q:Data()
data.enabled,data.accept,data.turnIn=true,false,false

-- Opt-in, scope, Shift, pauses, combat and offers from non-NPC sources.
G.active=false
assert(not G:OwnsDialogue("QUEST_DETAIL"))
event("QUEST_DETAIL")
G.active=true
auto.accept=false
event("QUEST_DETAIL")
assert(not G:OwnsDialogue("QUEST_DETAIL") and G:OwnsDialogue("QUEST_COMPLETE"))
auto.accept=true
auto.paused=true
assert(G:OwnsDialogue("QUEST_DETAIL"))
event("QUEST_DETAIL")
auto.paused=false
shift=true; event("QUEST_DETAIL"); shift=false
combat=true; event("QUEST_DETAIL"); combat=false
data.enabled=false; event("QUEST_DETAIL"); data.enabled=true
npc="Player-001"; event("QUEST_DETAIL"); npc="Creature-111"
event("QUEST_DETAIL",123)
QuestGetAutoAccept=function() return true end
event("QUEST_DETAIL")
QuestGetAutoAccept=function() return false end
QuestIsFromAreaTrigger=function() return true end
event("QUEST_DETAIL")
QuestIsFromAreaTrigger=function() return false end
full=true; event("QUEST_DETAIL"); full=false
id=nil; event("QUEST_DETAIL")
id=722; event("QUEST_DETAIL")
auto.chapter=true
other.later=true; event("QUEST_DETAIL"); other.later=nil
other.finished=true; event("QUEST_DETAIL"); other.finished=nil
id=723; event("QUEST_DETAIL")
quiet()
id=722; event("QUEST_DETAIL"); event("QUEST_DETAIL")
check("accept",722)
event("QUEST_FINISHED")
id=711; auto.chapter=false

-- The global Quests automation switches are off. Other addons can still own the features.
C.featureOff.accept=true; event("QUEST_DETAIL"); C.featureOff.accept=nil
C.featureReload.accept="ForeverSuite"; event("QUEST_DETAIL"); C.featureReload.accept=nil
enabled.Murgle=true
MurgleDB={automation={autoQuest=true}}
event("QUEST_DETAIL")
enabled.Murgle=false
enabled.AllInOneForever=true
AllInOne={modules={questauto={enabled=true,db={accept=true}}}}
event("QUEST_DETAIL")
enabled.AllInOneForever=false
enabled.ZygorGuidesViewerClassic=true; event("QUEST_DETAIL"); enabled.ZygorGuidesViewerClassic=false
enabled.RXPGuides=true; LibStub=nil; event("QUEST_DETAIL")
local rxp={isHidden=false,settings={profile={enableQuestAutomation=true,enableGossipAutomation=true}}}
LibStub=function() return {GetAddon=function() return rxp end} end
event("QUEST_DETAIL")
quiet()
rxp.settings.profile.enableQuestAutomation=false
assert(not G:DialogueBlock("accept") and G:DialogueBlock("gossip"))
rxp.isHidden=true
assert(not G:DialogueBlock("accept"))
enabled.RXPGuides=false

-- Localized and duplicate titles are irrelevant. Gossip uses the exact ID,
-- and even chapter mode must not open another step automatically.
local available={{questID=722,title="Gleich"},{questID=711,title="Gleich"}}
local active={}
C_GossipInfo={
    GetAvailableQuests=function() return available end,
    GetActiveQuests=function() return active end,
    SelectAvailableQuest=function(k) record("offer",k) end,
    SelectActiveQuest=function(k) record("turnin",k) end,
    SelectOption=function() record("unsafe") end,
}
auto.chapter=true
current.later=true; event("GOSSIP_SHOW"); current.later=nil
available[3]={questID=711}; event("GOSSIP_SHOW"); available[3]=nil
available[2].isIgnored=true; event("GOSSIP_SHOW"); available[2].isIgnored=false
quiet()
event("GOSSIP_SHOW"); event("GOSSIP_SHOW")
check("offer",711)
event("GOSSIP_CLOSED")
id=722; event("QUEST_DETAIL"); quiet()
id=711; event("QUEST_DETAIL",0); check("accept",711)
event("QUEST_FINISHED")
auto.chapter=false

-- Legacy greeting indices must be resolved from IDs, never titles.
GetNumAvailableQuests=function() return #available end
GetNumActiveQuests=function() return #active end
GetActiveQuestID=function(i) return active[i].questID end
GetActiveTitle=function(i) return "Même titre",active[i].isComplete end
SelectAvailableQuest=function(i) record("legacy offer",i) end
SelectActiveQuest=function(i) record("legacy active",i) end
GetAvailableQuestInfo=nil
event("QUEST_GREETING"); quiet()
GetAvailableQuestInfo=function(i) return false,0,false,false,available[i].questID end
event("QUEST_GREETING"); event("QUEST_GREETING"); check("legacy offer",2)
event("QUEST_FINISHED")
available={}
active={{questID=711,isComplete=false}}
ctx.byID[711]={complete=false}
event("GOSSIP_SHOW"); event("QUEST_GREETING"); event("QUEST_PROGRESS"); quiet()
ctx.byID[711].complete=true
active[1].isComplete=true
event("QUEST_GREETING"); check("legacy active",1)
event("QUEST_FINISHED")
event("GOSSIP_SHOW"); check("turnin",711)
event("GOSSIP_CLOSED")
event("QUEST_PROGRESS"); event("QUEST_PROGRESS"); check("complete",711)
event("QUEST_COMPLETE"); event("QUEST_COMPLETE"); check("reward",0)
event("QUEST_TURNED_IN",711)
assert(not G.dialogue)

-- Payment and uncertain API results stay manual, including one reward option.
local function manual()
    event("QUEST_PROGRESS"); event("QUEST_COMPLETE"); quiet()
    event("QUEST_FINISHED")
end
choices=1; manual(); choices=0
money=1; manual(); money=0
items=1; manual(); items=0
currencies=1; manual(); currencies=0
currencies=nil; manual(); currencies=0
items=3; event("QUEST_PROGRESS"); items=0
event("QUEST_COMPLETE"); quiet(); event("QUEST_FINISHED")
shift=true; event("QUEST_PROGRESS"); shift=false
event("QUEST_COMPLETE"); quiet(); event("QUEST_FINISHED")
enabled.Murgle=true; MurgleDB.automation.autoTurnIn=true; manual(); enabled.Murgle=false
local moneyAPI=GetQuestMoneyToGet
GetQuestMoneyToGet=nil; manual()
GetQuestMoneyToGet=function() error("unavailable") end; manual()
GetQuestMoneyToGet=moneyAPI
local read=0
GetQuestID=function() read=read+1; return read==1 and 711 or 722 end
event("QUEST_COMPLETE"); quiet()
GetQuestID=function() return 711 end
-- Re-entrant dispatch from the UI must not repeat a transition.
GetQuestReward=function(choice) record("reward",choice); event("QUEST_COMPLETE") end
event("QUEST_COMPLETE"); check("reward",0)
G:StopDialogue()
assert(not G.dialogue)

-- A paused guide must still intercept the matching generic module action.
-- Closing the guide hands control back without changing its settings.
Q.Apply=function() end
Q.NativeTracker=function() end
data.accept,data.turnIn=true,true
auto.paused=true
Q:Event("QUEST_DETAIL"); Q:Event("QUEST_PROGRESS"); Q:Event("QUEST_COMPLETE")
quiet()
G.active=false
Q:Event("QUEST_DETAIL"); check("accept",711)
assert(data.accept and data.turnIn)
