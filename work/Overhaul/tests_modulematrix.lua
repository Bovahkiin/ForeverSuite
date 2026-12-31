local order=FS.window.moduleOrder
local profiles=FS.modules.Profiles
local function check(name,on)
    local m=assert(FS.modules[name],name)
    assert(FS:IsModuleEnabled(name)==on,name.." state")
    assert(FS.window.cards[name].displayedEnabled==on,name.." card")
    if not on then
        assert(not (m.window and m.window:IsShown()),name.." window")
        if m.ticker and m.events then
            assert(not m.events:GetScript("OnUpdate"),name.." timer")
            for event,v in pairs(m.events.events) do
                assert(not v or event=="PLAYER_REGEN_ENABLED",name.." "..event)
            end
        end
    end
end
local seen={}
for _,name in ipairs(order) do
    assert(not seen[name]); seen[name]=true
    local card=FS.window.cards[name]
    if not FS:IsModuleEnabled(name) then card.toggle:Click() end
    check(name,true)
    for i=1,2 do
        card.toggle:Click(); Drain(); check(name,false)
        card.toggle:Click(); Drain(); check(name,true)
    end
end
for name in FS:EachModule() do assert(name=="Profiles" or name=="Workbench" or seen[name], name) end
assert(profiles:Save("All enabled"))
assert(FS:SettingAction(FS.DisableAllModules,FS)); Drain()
for _,name in ipairs(order) do check(name,false) end
assert(FS.Extensions:Undo()); Drain()
for _,name in ipairs(order) do check(name,true) end
assert(FS.db.profiles.saved["All enabled"].bags.enabled)
assert(profiles:Save("Inactive"))
assert(FS:DisableAllModules()); Drain()
assert(profiles:Save("Inactive"))
assert(profiles:Load("All enabled")); Drain()
for _,name in ipairs(order) do check(name,true) end
assert(profiles:Load("Inactive")); Drain()
for _,name in ipairs(order) do check(name,false) end
assert(profiles:Load("All enabled")); Drain()
for _,name in ipairs(order) do check(name,true) end
TEST.combat=true
for _,name in ipairs(order) do FS.window.cards[name].toggle:Click(); check(name,true) end
TEST.combat=false
assert(not FS:SetModuleEnabled("Missing",true))
print("PASS: "..#order.." module cards, two off/on cycles each, Disable All, undo, profile restoration, combat lock")
