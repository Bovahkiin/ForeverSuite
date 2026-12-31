local E,M=FS.Extensions,FS.modules
local function toggle(name,on)
    assert(FS:SetModuleEnabled(name,on))
    assert(FS:IsModuleEnabled(name)==on)
end
local function listening(module,event)
    return module.events.events[event]==true
end
local function fire(module,event,...)
    assert(listening(module,event),module.name or event)
    module.events:GetScript("OnEvent")(module.events,event,...)
end
local data=E:Data()
data.discovery.enabled=true; E:SyncDiscovery()
assert(E.discoveryEnabled)
toggle("Map",false); assert(not E.discoveryEnabled and data.discovery.enabled)
toggle("Map",true); assert(E.discoveryEnabled)
toggle("ActionBars",false)
assert(not listening(E,"PLAYER_TARGET_CHANGED") and not listening(E,"PLAYER_REGEN_DISABLED"))
local before=#E.audit
E.events:GetScript("OnEvent")(E.events,"PLAYER_REGEN_ENABLED")
assert(#E.audit==before)
toggle("ActionBars",true)
fire(E,"PLAYER_TARGET_CHANGED")
assert(E.audit[#E.audit].text:find("PLAYER_TARGET_CHANGED",1,true))

local xp=10
UnitLevel=function() return 12 end
UnitXP=function() return xp end
UnitXPMax=function() return 100 end
E:ResetXP()
TEST.now=TEST.now+30; xp=20; fire(E,"PLAYER_XP_UPDATE","player")
local gained,rate=E:XPStats()
assert(gained==10 and math.abs(rate-1200)<.01)
toggle("QoL",false); assert(not listening(E,"PLAYER_XP_UPDATE"))
TEST.now=TEST.now+60; xp=70
toggle("QoL",true)
xp=80; TEST.now=TEST.now+30; fire(E,"PLAYER_XP_UPDATE","player")
gained,rate=E:XPStats()
assert(gained==20 and math.abs(rate-1200)<.01)
print("PASS: Map discovery, action-bar audit and XP collection pause and resume without counting skipped XP or time")

for _,entry in ipairs({{"Social","FRIENDLIST_UPDATE"},{"Guild","GUILD_ROSTER_UPDATE"},
    {"Loot","GET_ITEM_INFO_RECEIVED"},{"QoL","PLAYER_XP_UPDATE"},{"GearAdvisor","GET_ITEM_INFO_RECEIVED"},
    {"Bags","SPELL_UPDATE_COOLDOWN"}}) do
    local m,event=M[entry[1]],entry[2]
    assert(not listening(m,event),m.name)
    m:ShowWindow(); assert(listening(m,event),m.name)
    m.window:Hide(); assert(not listening(m,event),m.name)
end
M.Workbench:Choose("Gear Planner")
assert(listening(M.GearAdvisor,"GET_ITEM_INFO_RECEIVED"))
M.Workbench.window:Hide()
assert(not listening(M.GearAdvisor,"GET_ITEM_INFO_RECEIVED"))
for _,enabled in ipairs({true,false}) do
    M.QoL:Data().autoDismount=enabled; M.QoL:SettingsChanged()
    assert(listening(M.QoL,"UI_ERROR_MESSAGE")==enabled)
    M.Loot:Data().fast=enabled; M.Loot:SettingsChanged()
    assert(listening(M.Loot,"LOOT_OPENED")==enabled)
    toggle("TalentAdvisor",enabled)
    assert(listening(M.TalentAdvisor,"PLAYER_TALENT_UPDATE")==enabled)
end
toggle("TalentAdvisor",true); M.TalentAdvisor:ShowWindow()
assert(not M.TalentAdvisor.events:GetScript("OnUpdate"))
M.TalentAdvisor.window:Hide()
local bank=M.Bank
assert(not listening(bank,"GET_ITEM_INFO_RECEIVED") and not listening(bank,"GUILD_ROSTER_UPDATE"))
fire(bank,"BANKFRAME_OPENED")
assert(listening(bank,"GET_ITEM_INFO_RECEIVED") and not listening(bank,"GUILD_ROSTER_UPDATE"))
fire(bank,"BANKFRAME_CLOSED")
assert(not listening(bank,"GET_ITEM_INFO_RECEIVED"))
fire(bank,"GUILDBANKFRAME_OPENED")
assert(listening(bank,"GUILD_ROSTER_UPDATE"))
fire(bank,"GUILDBANKFRAME_CLOSED")
assert(not listening(bank,"GUILD_ROSTER_UPDATE"))
toggle("Bank",false); assert(not listening(bank,"ADDON_LOADED"))
toggle("Bank",true)
print("PASS: closed tools, bags, bank sessions and option-specific subscriptions wake only when needed")

local A=M.AuctionHouse
assert(not listening(A,"AUCTION_ITEM_LIST_UPDATE") and not listening(A,"REPLICATE_ITEM_LIST_UPDATE"))
fire(A,"AUCTION_HOUSE_SHOW"); assert(listening(A,"AUCTION_ITEM_LIST_UPDATE"))
A:Data().record=false; A:SettingsChanged()
assert(not listening(A,"AUCTION_ITEM_LIST_UPDATE"))
C_AuctionHouse={ReplicateItems=function() end,GetNumReplicateItems=function() return 0 end,GetReplicateItemInfo=function() end}
C_Timer.NewTimer=nil
assert(A:StartFullScan() and listening(A,"REPLICATE_ITEM_LIST_UPDATE"))
local refs=setmetatable({job=A.fullScan},{__mode="v"})
A:StopCapture(); collectgarbage("collect")
assert(not refs.job and not listening(A,"REPLICATE_ITEM_LIST_UPDATE"))
local canceled=0
C_Timer.NewTimer=function(_,fn)
    return {fn=fn,Cancel=function() canceled=canceled+1 end}
end
FS.Hub:Data().auctionScanRequests[A:Scope()]=nil
assert(A:StartFullScan()); Drain()
assert(A.fullScan and canceled==0)
fire(A,"REPLICATE_ITEM_LIST_UPDATE")
assert(not A.fullScan and canceled==1 and not listening(A,"REPLICATE_ITEM_LIST_UPDATE"))
fire(A,"AUCTION_HOUSE_CLOSED")
toggle("AuctionHouse",false); assert(not listening(A,"SPELLS_CHANGED"))
toggle("AuctionHouse",true); assert(listening(A,"SPELLS_CHANGED"))
print("PASS: auction result subscriptions and scan memory released on stop, cancellation and completion")
