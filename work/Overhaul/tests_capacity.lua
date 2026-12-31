local E,P=FS.Extensions,FS.modules.Profiles
E:Form("Add",{},function() return E:Checklist("Mine",123,1) end,nil,function() end)
E.form.save:Click()
assert(FS.db.extras.checklists.Mine)
FS.db.profiles.personalBackup={lists={Old={checklists={Restored={[456]=2}}}}}
SlashCmdList.FOREVERSUITE("restore lists")
assert(FS.db.extras.checklists.Restored)
SlashCmdList.FOREVERSUITE("undo")
assert(not FS.db.extras.checklists.Mine and FS.db.extras.checklists.Restored[456]==2)
print("PASS: form undo reverts only the edited checklist and keeps restored lists")

for i=100,199 do assert(E:Checklist("Raid",i,1)) end
local list=FS.db.extras.checklists.Raid
local before=FS.CopySettings(list)
assert(not E:Checklist("Raid",1,1) and FS.SameSettings(before,list))
assert(E:Checklist("Raid",199,3) and list[199]==3)
print("PASS: a full checklist accepts updates and rejects extra entries atomically")

for _,kind in ipairs({"waypointQueue","checklists"}) do
    local extras={waypointQueue={},checklists={Big={}}}
    if kind=="waypointQueue" then
        for i=1,51 do extras.waypointQueue[i]={map=1,x=.5,y=.5,name="Stop "..i} end
    else
        for i=1,101 do extras.checklists.Big[i]=1 end
    end
    local data={schemaVersion=4,extras=extras}
    local code=E:Encode({format=1,settings=data})
    local original=FS.CopySettings(FS.db)
    assert(not P:Import("Overflow",data))
    FS:ShowWorkspacePage("profiles")
    P.bar.import:Click()
    local panel=P.panel
    panel.edit:SetText(code); panel.preview:Click()
    assert(not panel.candidate and not panel.apply:IsEnabled())
    panel.close:Click()
    assert(not FS.db.profiles.saved.Overflow and FS.db.profiles.current==original.profiles.current)
    assert(FS.SameSettings(original.extras,FS.db.extras))
    print("PASS: oversized "..kind.." rejected in direct import and UI preview")
end
