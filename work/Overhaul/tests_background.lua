local f,V,P,G=FS.window,FS.Visibility,FS.modules.Profiles,FS.Guide
local function toggle(name,on)
    assert(FS:SetModuleEnabled(name,on))
    assert(FS:IsModuleEnabled(name)==on)
    Drain()
end
local function asleep(frame)
    assert(not next(frame.events) and not frame:GetScript("OnUpdate"))
end
local function noTicker()
    for _,frame in ipairs(TEST.frames) do
        if frame.GetScript and frame:GetScript("OnUpdate") and frame:IsShown() then
            error("Unexpected OnUpdate "..debug.getinfo(frame:GetScript("OnUpdate"),"S").short_src)
        end
    end
end
local rules=P:SwitchRules(true)
asleep(P.switchEvents)
rules.enabled=true; P:QueueSwitch()
assert(P.switchEvents.events.GROUP_ROSTER_UPDATE and P.switchQueued)
rules.enabled=false; P:QueueSwitch()
asleep(P.switchEvents); Drain()
assert(not P.switchPending and not P.switchQueued)
rules.enabled=true; P:QueueSwitch()
rules.locked=FS.db.profiles.current; P:QueueSwitch(); Drain(); asleep(P.switchEvents)
rules.locked=nil; P:QueueSwitch(); Drain()
assert(P.switchEvents.events.PLAYER_REGEN_ENABLED)
rules.enabled=false; P:QueueSwitch()
print("PASS: inactive or locked automatic profiles cancel queued work and resume their own listeners")

local native=CreateFrame("Frame",nil,UIParent)
native:EnableMouse(true)
local character=FS.modules.Character
for _,hide in ipairs({true,false}) do
    TEST.combat=true
    character:NativeMouse(native,hide)
    local flush=character.nativeMouseEvents
    assert(flush.events.PLAYER_REGEN_ENABLED and native:IsMouseEnabled()==hide)
    TEST.combat=false
    flush:GetScript("OnEvent")(flush,"PLAYER_REGEN_ENABLED")
    assert(native:IsMouseEnabled()~=hide)
    asleep(flush)
end
local panels=FS.GamePanels
assert(panels.serviceEvents.events.MERCHANT_SHOW and panels.events.events.CRAFT_SHOW)
FS.db.extras.nativeWindows=false; FS:RefreshGameWindows()
asleep(panels.serviceEvents)
assert(not panels.events.events.CRAFT_SHOW)
FS.db.extras.nativeWindows=true; FS:RefreshGameWindows()
assert(panels.serviceEvents.events.MERCHANT_SHOW and panels.events.events.CRAFT_SHOW)
toggle("Vendor",false); assert(not panels.serviceEvents.events.MERCHANT_SHOW)
toggle("Vendor",true); assert(panels.serviceEvents.events.MERCHANT_SHOW)
print("PASS: game window subscriptions sleep by owner, combat cleanup detaches and rearms")

local visibility=FS.db.visibility
visibility.QuestTracker="hover"; V:Configure()
assert(V.events:GetScript("OnUpdate") and V.hover.QuestTracker)
toggle("Quests",false)
assert(not V.events:GetScript("OnUpdate") and not V.hover.QuestTracker and visibility.QuestTracker=="hover")
asleep(G.offerEvents)
G:Open("level",false); Drain()
assert(G.events.events.QUEST_TURNED_IN and G.offerEvents.events.GOSSIP_OPTIONS_REFRESHED)
G:Close(); Drain()
asleep(G.events); asleep(G.offerEvents)
toggle("Quests",true)
assert(G.offerEvents.events.QUEST_TURNED_IN and V.hover.QuestTracker and V.events:GetScript("OnUpdate"))
visibility.QuestTracker="target"; V:Configure()
assert(V.events.events.PLAYER_TARGET_CHANGED)
toggle("Quests",false); asleep(V.events)
toggle("Quests",true); assert(V.events.events.PLAYER_TARGET_CHANGED)
visibility.QuestTracker=nil; V:Configure()
print("PASS: smart visibility and daily observer stop and resume with the tracker, independent guide remains usable")

assert(FS:DisableAllModules())
f:Hide(); Drain()
noTicker()
for _,m in FS:EachModule() do
    if m.ticker and not FS:IsModuleEnabled(m.name) then
        asleep(m.events)
        assert(not next(FS.client.frameEvents[m.events] or {}),m.name)
    end
end
asleep(FS.Training.events)
asleep(FS.NativeWindows.guildEvents)
assert(not FS.WindowManager.events.events.PLAYER_XP_UPDATE and not FS.Context.events.events.CRAFT_UPDATE)
assert(not FS.modules.Vendor.events.events.MERCHANT_SHOW and not FS.Style.events.events.ZONE_CHANGED)
assert(not FS.Style.events:GetScript("OnUpdate"))
toggle("ActionBars",true)
assert(FS.WindowManager.events.events.PLAYER_XP_UPDATE and FS.Style.events:GetScript("OnUpdate"))
toggle("ActionBars",false)
f:Hide(); Drain(); noTicker()
print("PASS: no active OnUpdate after Disable All, no dormant tool subscriptions and clean action-bar restart")
