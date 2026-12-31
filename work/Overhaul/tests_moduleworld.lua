local M,Q,B=FS.modules.Map,FS.modules.Quests,FS.modules.MinimapButtons
local E=FS.Extensions
local function toggle(name,on)
    FS:SetModuleEnabled(name,on)
    assert(FS:IsModuleEnabled(name)==on,name)
end
local world=CreateFrame("Frame",nil,UIParent); world:SetSize(460,420)
local canvas=CreateFrame("Frame",nil,world); canvas:SetSize(320,240)
world.ScrollContainer={Child=canvas}
world.GetMapID=function() return 12 end
WorldMapFrame=world; world:Show()
local callbacks,toggles={},{}
OpenMapAPI={
    major=1, IsStitched=function() return false end,
    RegisterCallback=function(owner,event,callback)
        assert(owner==M and not callbacks[event])
        callbacks[event]=callback
    end,
    UnregisterAllCallbacks=function(owner) assert(owner==M); callbacks={} end,
    RegisterMenuToggle=function(owner,spec) assert(owner==FS.name); toggles[spec.id]=spec end,
}
FS.db.map.pins={{map=12,x=.4,y=.3,name="Test"}}
M:UpdatePins()
assert(M.pinFrames[1]:IsShown() and M.worldControls:IsShown())
local callback=callbacks.OpenMap_ViewChanged
assert(type(callback)=="function" and toggles.worldPins.get())
FS.db.map.navigation=true
assert(E:SaveRoute("Test",{{map=12,x=.8,y=.5,name="Finish"}}))
assert(E:StartGathering("Test"))
world:Hide()
toggle("Map",false)
assert(not E.gathering and not E.queueActive and #E:Data().waypointQueue==1)
assert(E:Data().gatheringRuns[1].route=="Test")
assert(not M.pinFrames[1]:IsShown() and not M.worldControls:IsShown())
assert(not M.events.events.QUEST_ACCEPTED and not M.events.events.ADDON_LOADED)
assert(not next(callbacks) and not toggles.worldPins.get())
toggles.worldPins.set(false)
assert(FS.db.map.worldPins)
world:Show(); callback()
assert(not next(callbacks) and not M.pinFrames[1]:IsShown())
toggle("Map",true)
assert(not M.manualTarget)
assert(M.events.events.QUEST_ACCEPTED and M.events.events.ADDON_LOADED and callbacks.OpenMap_ViewChanged)
assert(M.pinFrames[1]:IsShown() and M.worldControls:IsShown())
-- An OpenMap projection change must not wake a disabled quest module.
ObjectiveTrackerFrame=CreateFrame("Frame",nil,UIParent)
local tracker=ObjectiveTrackerFrame
tracker:SetAlpha(.6); tracker:EnableMouse(true)
Q:SettingsChanged()
assert(tracker:GetAlpha()==0 and not tracker:IsMouseEnabled())
toggle("Quests",false)
assert(tracker:GetAlpha()==.6 and tracker:IsMouseEnabled())
local update,called=Q.UpdateWorldPins,false
Q.UpdateWorldPins=function() called=true end
callbacks.OpenMap_StitchedChanged()
assert(not called); Q.UpdateWorldPins=update
tracker:SetAlpha(.4)
Q:SettingsChanged()
assert(tracker:GetAlpha()==.4)
toggle("Quests",true)
assert(tracker:GetAlpha()==0)
toggle("Quests",false)
assert(tracker:GetAlpha()==.4)
-- Releasing a minimap icon already claimed by another collector must leave
-- its new parent and geometry untouched, including a queued AddOn load scan.
local button=CreateFrame("Button","ThirdPartyMinimapButton",Minimap)
button:SetSize(24,24); button:SetPoint("CENTER",Minimap,"CENTER",5,15)
B:Scan()
assert(button:GetParent()==B.tray)
local foreign=CreateFrame("Frame",nil,UIParent)
button:SetParent(foreign); button:SetSize(40,40)
B:Scan()
assert(button:GetParent()==foreign and button:GetWidth()==40 and not B.collected[button])
local another=CreateFrame("Button","AnotherMinimapButton",Minimap)
another:SetSize(26,26); another:SetPoint("CENTER",Minimap,"CENTER",10,10)
B:Scan()
assert(another:GetParent()==B.tray)
another:SetParent(foreign)
B:Event("ADDON_LOADED")
toggle("MinimapButtons",false); Drain()
assert(another:GetParent()==foreign and not B.collected[another])
assert(button:GetParent()==foreign and button:GetWidth()==40 and not B.collected[button])
assert(not B.button:IsShown() and not B.tray:IsShown())
-- Chat options are restored once per ownership period. External changes win.
local timestamp,writes="one",0
C_CVar={
    GetCVar=function(key) if key=="showTimestamps" then return timestamp end end,
    SetCVar=function(key,value) if key=="showTimestamps" then timestamp=value; writes=writes+1 end end,
}
local chat=CreateFrame("ScrollingMessageFrame","ChatFrame1",UIParent)
chat:SetFont("NativeChat",15,"")
chat.history=127
function chat:GetMaxLines() return self.history end
function chat:SetMaxLines(lines) self.history=lines end
FS.db.chat.timestamps=false; FS.db.chat.historyLines=512
local C=FS.modules.Chat
C:SettingsChanged(); C:SettingsChanged()
assert(timestamp=="none" and writes==1 and chat.history==512)
toggle("Chat",false)
assert(timestamp=="one" and writes==2 and chat.history==127)
timestamp="two"; chat.history=190
toggle("Chat",true)
assert(timestamp=="none" and writes==3 and chat.history==512)
timestamp="manual"; chat.history=200
toggle("Chat",false)
assert(timestamp=="manual" and writes==3 and chat.history==200)
toggle("Chat",true); toggle("Chat",false)
assert(timestamp=="manual" and writes==5 and chat.history==200)
local loot,feed=FS.modules.Loot,FS.modules.LootFeed
loot:Event("START_LOOT_ROLL",17,60000)
assert(loot.rolls[17])
loot.selected={roll=17}
toggle("Loot",false); toggle("Loot",true)
assert(not loot.rolls[17] and not loot.selected)
local changes=0
ChatFrameUtil={
    AddMessageEventFilter=function() changes=changes+1 end,
    RemoveMessageEventFilter=function() changes=changes-1 end
}
FS.db.lootFeed.hideChat=true
feed:SettingsChanged()
assert(changes==#feed.chatEvents)
toggle("LootFeed",false)
assert(changes==0 and not feed.events.events.CHAT_MSG_LOOT)
toggle("LootFeed",true)
assert(changes==#feed.chatEvents and feed.events.events.CHAT_MSG_LOOT)
local config=feed:Data()
config.items=false; config.currencies=false; config.skills=false; config.reputation=false; config.dungeonRuns=false
feed:SettingsChanged()
assert(changes==1 and feed.filteredEvents.CHAT_MSG_MONEY)
for _,event in ipairs({"CHAT_MSG_LOOT","GET_ITEM_INFO_RECEIVED","BAG_UPDATE_DELAYED","CHAT_MSG_SKILL","UPDATE_FACTION","CURRENCY_DISPLAY_UPDATE","LFG_COMPLETION_REWARD","ZONE_CHANGED_NEW_AREA"}) do
    assert(not feed.events.events[event],event)
end
config.items=true; config.owned=false; config.dungeonRuns=true
feed:SettingsChanged()
assert(changes==2 and feed.events.events.GET_ITEM_INFO_RECEIVED and not feed.events.events.BAG_UPDATE_DELAYED)
assert(feed.events.events.ZONE_CHANGED_NEW_AREA and feed.events.events.LFG_COMPLETION_REWARD)
toggle("LootFeed",false); assert(changes==0)
print("PASS: Loot Feed unsubscribes individual channels, count refreshes, chat filters and dungeon summaries")
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: OpenMap disconnect, hidden map controls, quest tracker, minimap handoff, chat ownership, loot and feed lifecycle")
