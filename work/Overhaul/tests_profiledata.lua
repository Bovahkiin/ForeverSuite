local P,E=FS.modules.Profiles,FS.Extensions
local manager=FS.db.profiles
local original=manager.current
local fake="ExampleMember-ExampleRealm"
FS.db.extras.guildFavorites[fake]=true
FS.db.extras.guildNotes[fake]="Example note"
FS.db.extras.recentGroups[fake]={time=123,name=fake}
for _,export in ipairs({P:Export(),P:ExportCommunity("Example","","",FS.version)}) do
    assert(not export:find(fake,1,true),"Private guild identity in settings export")
end
local exported=assert(E:Decode(P:Export()))
local extras=exported.settings.extras
extras.guildFavorites={["Unrelated-ExampleRealm"]=true}
extras.guildNotes={[fake]="Foreign note"}
assert(not P:ReviewImport(E:Encode(exported)))
extras.checklists={Supplies={[123]=3}}
local review=assert(P:ReviewImport(E:Encode(exported)))
assert(#review.sections==1 and review.sections[1].key=="extras")
review.selected.extras=true
assert(P:ImportSelected("Supplies",review))
assert(FS.db.extras.checklists.Supplies[123]==3 and FS.db.extras.guildNotes[fake]=="Example note")
assert(FS.db.extras.guildFavorites[fake] and not FS.db.extras.guildFavorites["Unrelated-ExampleRealm"])
assert(not P:ReviewImport(P:Export()))
assert(not manager.saved.Supplies.extras.checklists)
print("PASS: profile exports keep guild identities local and imports expose list-only additions without empty changes")

local function change() FS:SettingAction(function() FS.db.welcome=not FS.db.welcome end) end
change()
assert(E:Undo())
change()
local previous=FS.db.welcome
assert(P:Save("Working copy"))
assert(not E:Undo() and FS.db.welcome==previous)
assert(P:Load("Supplies") and FS.db.welcome==previous)
change()
manager.saved[original].window.x=137
assert(P:Load(original,"automatic"))
assert(not E:Undo() and FS.db.window.x==137)
change()
FS:SettingAction(function() assert(P:Load("Working copy")) end)
assert(not E:Undo() and FS.db.window.x~=137)
print("PASS: save copy preserves outgoing edits and manual or automatic switches isolate undo history")

FS.window:Hide()
local getName=UnitName
local character=assert(E:CharacterKey())
manager.characters[character]=original
UnitName=function() return nil end
P:StartSwitching()
UnitName=getName
local event=FS.events:GetScript("OnEvent")
TEST.combat=true
event(FS.events,"PLAYER_LOGIN")
assert(manager.current=="Working copy")
TEST.combat=false
event(FS.events,"PLAYER_REGEN_ENABLED")
Drain()
assert(manager.current==original and not next(P.switchEvents.events))
assert(P:Load("Working copy"))
event(FS.events,"PLAYER_ENTERING_WORLD"); Drain()
assert(manager.current=="Working copy")
local rule=P:SwitchRules(true)
rule.enabled=true
rule.assign[P:SwitchContext()]="Supplies"
UnitName=function() return nil end
P:StartSwitching()
UnitName=getName
event(FS.events,"PLAYER_ENTERING_WORLD"); Drain()
assert(manager.current=="Supplies" and P.watchingSwitch)
rule.enabled=false; P:QueueSwitch()
print("PASS: delayed player identity loads character assignment once after combat and arms contextual switching")

FS.db.vendor.history={{date="Today",text="Test",count=7}}
FS.db.window.x=126
FS:ResetDatabase()
assert(FS.db.window.x==FS.defaults.window.x and FS.db.profiles==manager)
assert(manager.current=="Supplies" and manager.saved[original] and manager.characters[character]==original)
assert(FS.db.extras.checklists.Supplies[123]==3 and FS.db.extras.guildNotes[fake]=="Example note")
assert(FS.db.vendor.history[1].count==7)
assert(manager.backups[1].reason=="Before settings reset" and manager.backups[1].data.window.x==126)
assert(P:RestoreBackup(1) and FS.db.window.x==126)
print("PASS: reset affects only current settings and keeps personal data, profiles, assignments and a working restore point")
