local FS=ForeverSuite
ForeverSuiteDB={schemaVersion=version,profiles=manager,extras={checklists={Raid={[123]=1}},guildNotes={Me="private"}},vendor={alwaysKeep={[42]=true}}}
local event=FS.events:GetScript("OnEvent")
FS.Style.events:GetScript("OnEvent")(FS.Style.events,"ADDON_LOADED","ForeverSuite")
event(FS.events,"ADDON_LOADED","ForeverSuite")
Drain()
event(FS.events,"PLAYER_LOGIN")
Drain()
event(FS.events,"PLAYER_LOGOUT")
Drain()
local d=ForeverSuiteDB
local m=d.profiles
local P=FS.modules.Profiles
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
assert(d==FS.db and d.schemaVersion==4 and not FS.databaseReadOnly)
assert(d.extras.checklists.Raid and d.extras.checklists.Raid[123]==1 and d.extras.guildNotes.Me=="private")
assert(d.vendor.alwaysKeep[42])
if version~=4 then
    assert(#m.backups==1 and m.backups[1].migrationFrom==3)
    local original=m.backups[1].data
    assert(original.vendor.alwaysKeep[42] and original.extras.checklists.Raid[123]==1)
    assert(original.extras.guildNotes.Me=="private" and not original.profiles)
    if not normal then
        d.extras.checklists.Raid=nil
        d.extras.guildNotes.Me=nil
        assert(P:RestorePersonalLists())
        assert(d.extras.checklists.Raid[123]==1 and d.extras.guildNotes.Me=="private")
        assert(not P:RestorePersonalLists())
    end
    FS:InitializeDatabase()
    assert(#m.backups==1 and P:RestoreBackup(1))
    assert(FS.db.vendor.alwaysKeep[42] and FS.db.extras.guildNotes.Me=="private")
    assert(FS.db.extras.checklists.Raid[123]==1)
else
    assert(not m.personalBackup)
end
local snapshot=P:Snapshot()
assert(not snapshot.extras.guildNotes and not snapshot.extras.checklists and not snapshot.profiles)
local incoming={schemaVersion=3,extras={checklists={Foreign={[1]=1}},guildNotes={Other="foreign"}}}
assert(FS:MigrateData(incoming))
assert(not incoming.profiles and not incoming.extras.checklists and not incoming.extras.guildNotes)
assert(not P:Export():find("private",1,true))
assert(#(FS.runtimeErrors or {})==0)
local foreign=P:Snapshot()
foreign.schemaVersion=3
foreign.extras.guildNotes={Me="overwrite",Other="injected"}
foreign.extras.checklists={Foreign={[1]=1}}
local _,_,reviewed=P:ReviewImport(FS.Extensions:Encode({format=1,settings=foreign}))
assert(reviewed and not reviewed.profiles)
assert(not (reviewed.extras.guildNotes and reviewed.extras.guildNotes.Other))
assert(not (reviewed.extras.checklists and reviewed.extras.checklists.Foreign))
assert(P:Import("Imported", {schemaVersion=3,extras={guildNotes={Me="overwrite",Other="injected"}}}))
assert(FS.db.extras.guildNotes.Me=="private" and not FS.db.extras.guildNotes.Other)
assert(FS.db.vendor.alwaysKeep[42] and FS.db.extras.checklists.Raid[123]==1)
assert(not FS.db.profiles.saved.Imported.extras.guildNotes)
