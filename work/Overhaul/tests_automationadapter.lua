local registry=FS.Compatibility.featureSwitches
local function resolve(feature,id)
    return registry[feature][id]()
end
local function check(feature,id,db,key,reload)
    local plan=assert(resolve(feature,id))
    assert(plan.scope=="account" and plan.reload==reload and #plan.fields==1)
    local field=plan.fields[1]
    assert(field.ref==db and field.key==key and field.off==false and db[key]==true)
    db[key]=field.off
    if plan.after then assert(plan.after(true)) end
    assert(db[key]==false)
    -- Restoring on a later login must work even when the setting is off.
    local restore=assert(resolve(feature,id))
    db[key]=true
    if restore.after then assert(restore.after(false)) end
    assert(db[key]==true)
end
local settings={replaceBags=true,replaceBank=true,tooltipCounts=true,modules={}}
AllInOneForeverDB={settings=settings}
AllInOne={settings=settings,modules={},calls=0}
function AllInOne:SetModuleEnabled(key,on)
    self.calls=self.calls+1
    local m=self.modules[key]
    assert(m.db.enabled==on)
    if self.refuse then return end
    m.enabled=on and not m.blockedBy
end
for _,name in ipairs({"loot","questauto","questtracker","buttonbag","junk","repair"}) do
    local db={enabled=true}
    settings.modules[name]=db
    AllInOne.modules[name]={db=db,enabled=true}
end
local q,loot=settings.modules.questauto,settings.modules.loot
q.accept=true; q.turnin=true; loot.fast=true; loot.bopSolo=true
local aio="AllInOneForever"
check("inventory",aio,settings,"replaceBags",true)
check("storage",aio,settings,"replaceBank",true)
check("counts",aio,settings,"tooltipCounts",false)
check("fast",aio,loot,"fast",false)
check("accept",aio,q,"accept",false)
check("turnin",aio,q,"turnin",false)
assert(loot.bopSolo and loot.enabled and q.enabled and AllInOne.calls==0)
for feature,name in pairs({repair="repair",junk="junk",tray="buttonbag",tracker="questtracker"}) do
    check(feature,aio,settings.modules[name],"enabled",false)
    assert(AllInOne.modules[name].enabled)
end
assert(AllInOne.calls==8)
local tracker=AllInOne.modules.questtracker
tracker.enabled=false; tracker.blockedBy="Questie"
check("tracker",aio,tracker.db,"enabled",false)
assert(not tracker.enabled and tracker.db.enabled)
tracker.enabled=nil
check("tracker",aio,tracker.db,"enabled",false)
tracker.blockedBy=nil; tracker.enabled=nil; tracker.db.enabled=false
local dormant=assert(resolve("tracker",aio))
tracker.db.enabled=true
assert(dormant.after(false) and tracker.enabled)
AllInOne.refuse=true
local repair=assert(resolve("repair",aio))
settings.modules.repair.enabled=false
assert(not repair.after(true))
settings.modules.repair.enabled=true
assert(repair.after(false))
AllInOne.modules.questauto.db={}
assert(not resolve("accept",aio))
AllInOne.settings={}
assert(not resolve("inventory",aio))
print("PASS: verified AllInOneForever fields, scoped live toggles, reload-only hooks and rollback")

local a,v=0,0
local quests={autoQuest=true,autoTurnIn=true}
local vendor={fastLoot=true,sellJunk=true,autoRepair=true,guildRepair=true}
MurgleDB={automation=quests,lootVendors=vendor}
Murgle={Automation={ApplyAll=function() a=a+1 end},LootVendors={ApplyAll=function() v=v+1 end}}
check("fast","Murgle",vendor,"fastLoot",false)
check("repair","Murgle",vendor,"autoRepair",false)
check("junk","Murgle",vendor,"sellJunk",false)
assert(a==0 and v==6 and vendor.guildRepair)
check("accept","Murgle",quests,"autoQuest",false)
check("turnin","Murgle",quests,"autoTurnIn",false)
assert(a==4 and v==6)
Murgle.Automation.ApplyAll=function() return false end
assert(not resolve("accept","Murgle").after(true))
Murgle.Automation=nil
check("accept","Murgle",quests,"autoQuest",true)
quests.autoQuest="yes"
assert(not resolve("accept","Murgle"))
quests.autoQuest=nil
assert(not resolve("accept","Murgle"))
assert(quests.autoQuest==nil and quests.autoTurnIn)
print("PASS: Murgle automation and loot sections, isolated settings, missing API and rejected refresh")
