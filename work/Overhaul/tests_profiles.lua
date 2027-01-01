local version=FS.version
local oldBackups=FS.db.profiles.backups
local manager=FS.db.profiles
manager.backups={}
manager.lastAddonVersion="2.0.0-beta.1"
local function reload(nextVersion,expectedCount)
    FS.version=nextVersion
    FS:InitializeDatabase()
    assert(manager.lastAddonVersion==nextVersion and #manager.backups==expectedCount,nextVersion)
end
reload("2.0.0-beta.1",0)
reload("2.0.0-beta.2",1)
local item=manager.backups[1]
assert(item.version=="2.0.0-beta.1" and not item.data.profiles and not item.data.extras.wishlist)
assert(FS.ProfileBackups:Report()[1].detailLine:find("v2.0.0-beta.1",1,true))
reload("2.0.0-beta.2",1)
reload("2.0.0-beta.10",2)
assert(not FS:AvailableVersion({updateAddonsList={ForeverSuite={"","2.0.0-beta.11"}}}))
assert(FS:AvailableVersion({updateAddonsList={ForeverSuite={"","2.0.0"}}})=="2.0.0")
reload("2.0.0",3)
assert(not FS:AvailableVersion({updateAddonsList={ForeverSuite={"","2.0.0"}}}))
reload("2.0.0-beta.9",3)
manager.lastAddonVersion="2.0.0"
FS.version="2.0.0"
local managerData={updateAddonsList={ForeverSuite={"","ForeverSuite-2.0.1-forever.zip"}}}
assert(FS:AvailableVersion(managerData)=="2.0.1")
reload("2.0.1",4)
assert(manager.backups[1].version=="2.0.0" and not FS:AvailableVersion(managerData))
reload("2.0.1",4)
print("PASS: WowUp patch detection and one profile backup for the 2.0.0 to 2.0.1 upgrade")
local nextData={updateAddonsList={ForeverSuite={"","ForeverSuite-2.0.2-forever.zip"}}}
assert(FS:AvailableVersion(nextData)=="2.0.2")
reload("2.0.2",5)
assert(manager.backups[1].version=="2.0.1" and not FS:AvailableVersion(nextData))
reload("2.0.2",5)
assert(manager.backups[2].version=="2.0.0")
print("PASS: upgrading from 2.0.1 to 2.0.2 adds one restore point and keeps earlier backups")
manager.backups=oldBackups
manager.lastAddonVersion=version
FS.version=version
print("PASS: beta upgrade backups, version display, stable update check and reload deduplication")

local records=FS.db.extras
records.wishlist={a={time=3},b={time="9"},c={time=15}}
FS.db.profiles.personalBackup={lists={broken=true,old={guildNotes=false,wishlist={a={time="20"},b={time="10"},c={time="8"}}}}}
TEST.combat=true; SlashCmdList.FOREVERSUITE("restore lists"); assert(records.wishlist.a.time==3)
TEST.combat=false; SlashCmdList.FOREVERSUITE("restore lists")
assert(records.wishlist.a.time=="20" and records.wishlist.b.time=="10" and records.wishlist.c.time==15)
assert(records.wishlist.a~=FS.db.profiles.personalBackup.lists.old.wishlist.a)
FS.db.profiles.personalBackup={lists={broken=true,old={guildNotes=false}}}
assert(not FS.modules.Profiles:RestorePersonalLists())
FS.db.profiles.personalBackup=nil
records.wishlist={}
print("PASS: restore lists with mixed timestamps, unreadable lists and independent saved values")

local originalSecret=issecretvalue
local secret=setmetatable({},{__tostring=function() error("private") end})
issecretvalue=function(value) return value==secret end
local event=FS.events:GetScript("OnEvent")
event(FS.events,"ADDON_ACTION_BLOCKED",secret,secret)
assert(FS.runtimeErrors[1]:find("unknown addon | unknown action",1,true))
event(FS.events,"ADDON_ACTION_FORBIDDEN","OtherAddon","SetPoint")
assert(FS.runtimeErrors[2]:find("OtherAddon | SetPoint",1,true))
issecretvalue=originalSecret
FS.runtimeErrors=nil
print("PASS: diagnostics keep public action details and skip private strings")

local api=FS:GetAPI(1)
issecretvalue=function(value) return value==secret end
local called=false
local removeBad=api:On("theme",function() error(secret) end)
local removeGood=api:On("theme",function() called=true end)
FS.Plugins:Emit("theme")
assert(called and #FS.runtimeErrors==1 and FS.runtimeErrors[1]=="PLUGIN_ERROR | Restricted error")
removeBad(); removeGood()
issecretvalue=originalSecret
FS.runtimeErrors=nil
local rejected={RegisterEvent=function() return false end}
assert(not FS:RegisterClientEvent(rejected,"TEST_EVENT") and not FS.client.frameEvents[rejected])
rejected.RegisterEvent=function() return true end
assert(FS:RegisterClientEvent(rejected,"TEST_EVENT") and not FS.client.unsupportedEvents.TEST_EVENT)
local sample={schemaVersion=1,value=5}
FS:RegisterMigrationStore("sample",{version=2},"version",1)
FS:RegisterMigration(2,"Interrupted upgrade",function(d) d.value=10; error(secret) end,"sample")
local migrated,info=FS:MigrateData(sample,nil,"sample")
assert(migrated==false and sample.value==5 and sample.schemaVersion==1)
assert(info.message=="Unknown error (table)")
print("PASS: protected diagnostics, independent plugin callbacks, event retries and failed migration rollback")

local p=FS.modules.Profiles
local rule=assert(p:SwitchRules(true))
local original=FS.db.profiles.current
FS.db.profiles.saved["Test"]=p:Snapshot()
rule.enabled=true
rule.assign[p:SwitchContext()]="Test"
local function verifyBusy()
    p:EvaluateSwitch()
    assert(p.switchPending and FS.db.profiles.current==original and p.switchEvents:GetScript("OnUpdate"))
end
FS.window:Hide()
local bank=FS.modules.Bank
bank.open=true;verifyBusy();bank.open=false
bank.guildOpen=true;verifyBusy();bank.guildOpen=false
FS.ThemeEditor:Show(); verifyBusy();FS:ShowWorkspacePage("tools")
for _,name in ipairs({"Professions","Guild","Talents"}) do
    assert(FS.GamePanels:Show(name))
    verifyBusy()
    FS.GamePanels.active:Close()
end
local f=p.switchEvents
f:GetScript("OnUpdate")(f,.6);Drain()
assert(FS.db.profiles.current=="Test" and not p.switchPending and not f:GetScript("OnUpdate"))
print("PASS: automatic profiles wait for bank, guild bank, theme, crafting, guild and talent changes")
