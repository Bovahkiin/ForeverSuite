local FS=ForeverSuite
local localLists={}
for i=1,20 do localLists[string.format("Z%02d",i)]={[42]=i} end
ForeverSuiteDB={schemaVersion=3,extras={checklists=localLists},profiles={current="Default",saved={Old={extras={checklists={A={[5]=1}}}}}}}
FS.Style.events:GetScript("OnEvent")(FS.Style.events,"ADDON_LOADED","ForeverSuite")
FS.events:GetScript("OnEvent")(FS.events,"ADDON_LOADED","ForeverSuite")
Drain()
local P=FS.modules.Profiles
local d=FS.db
assert(d.schemaVersion==4 and d.extras.checklists.Z20 and not d.extras.checklists.A)
assert(d.profiles.personalBackup.lists.Old.checklists.A)
assert(not P:RestorePersonalLists() and not P:RestoreBackup(1))
assert(d.extras.checklists.Z20[42]==20)
d.extras.checklists.Z01=nil
assert(P:RestorePersonalLists() and d.extras.checklists.A[5]==1)
assert(not P:RestorePersonalLists())
P:Save("Reload");assert(P:Load("Default"))
assert(FS.db.extras.checklists.A and FS.db.extras.checklists.Z20)
print("PASS: schema 3 migration and recovery retain all local checklists at capacity")
