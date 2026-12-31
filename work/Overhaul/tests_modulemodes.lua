local B,f,P=FS.Beginner,FS.window,FS.modules.Profiles
local function list()
    FS:ShowWorkspacePage("modules")
    assert(f.basicMode:IsShown() and f.advancedMode:IsShown() and not f.embeddedPage)
end
local function basic(name)
    local p=f.embeddedPage
    assert(f.basicMode.selected and not f.advancedMode.selected and p==B.moduleWindow and p.owner==name,name)
    assert(not f.advancedBar or not f.advancedBar:IsShown() and not f.advancedBar.footer:IsShown())
    assert(p.rows[1].fsEclipseOn==FS:IsModuleEnabled(name) and f.scrollMaximum==0,name)
    return p
end
local function advanced(name)
    local a,p=f.advancedBar,f.embeddedPage
    assert(f.advancedMode.selected and not f.basicMode.selected and p.fsSettingsName==name,name)
    assert(a:IsShown() and a.owner==name and a.page==p and a.footer:IsShown(),name)
    assert(a.toggle:IsShown()==(name~="Nameplates"),name)
    if a.toggle:IsShown() then assert(a.toggle.fsEclipseOn==FS:IsModuleEnabled(name),name) end
    for _,button in ipairs(a.related) do
        if button:IsShown() then assert(button.fsEclipseSelected==(button.moduleKey==name),name) end
    end
    local points={a:GetPoint()}
    local edge=-points[#points]+a:GetHeight()-4
    for _,control in ipairs({p:GetChildren()}) do
        local kind=control:GetObjectType()
        if control:IsShown() and (kind=="Button" or kind=="CheckButton" or kind=="EditBox")
            and control~=p.back and (not p.fsForm or control~=p.fsForm.back) then
            local anchor={control:GetPoint()}
            assert(-anchor[#anchor]>=edge,name.." under header: "..control:GetText())
        end
    end
    return a
end
assert(f.basicMode:IsShown() and f.basicMode.selected and f.advancedMode:IsShown())
local count=0
for _,name in ipairs(f.moduleOrder) do
    list()
    assert(f.basicMode.selected and not FS.db.setup.advancedModules)
    f.cards[name].card:Click()
    local p=basic(name)
    local options=B:Options(name)
    if name=="Character" or name=="Bindings" then
        assert(#options==0 and p.rows[2]:IsShown() and p.rows[3]:IsShown(),name)
    else
        assert(#options>0 and #options<=4,name)
    end
    for i,o in ipairs(options) do
        local id=name.."."..o.key
        assert(o.key~="autoRepair" and o.key~="autoSell" and o.key~="autoBuy" and o.key~="autoAccept",id)
        local button=p.rows[i+1]
        local ref,old=o.ref,o.ref[o.key]
        assert(button:IsShown() and button:IsEnabled(),id)
        if type(old)=="boolean" then assert(button.fsEclipseOn==old,id)
        else assert(button.value:IsShown() and button.value:GetText()~="",id) end
        button:Click()
        assert(ref[o.key]~=old,id)
        for _=1,100 do
            if ref[o.key]==old then break end
            button:Click()
        end
        assert(ref[o.key]==old,id.." could not restore")
        count=count+1
    end
    local enabled=FS:IsModuleEnabled(name)
    local undo=FS.Extensions.undo[1]
    f.advancedMode:Click()
    advanced(name)
    assert(FS.db.setup.advancedModules)
    f.basicMode:Click()
    basic(name)
    assert(FS:IsModuleEnabled(name)==enabled and FS.Extensions.undo[1]==undo,name.." changed on mode switch")
end
assert(count==88 and #f.moduleOrder==26)
list()
f.advancedMode:Click()
f.cards.Bags.card:Click()
advanced("Bags").related[3]:Click()
advanced("Vendor").related[2]:Click()
advanced("Bank").related[1]:Click()
advanced("Bags")
FS:ShowWorkspacePage("tools")
assert(f.basicMode:IsShown() and f.advancedMode.selected and not f.advancedBar:IsShown())
assert(P:Snapshot().setup==nil and P:Load("Test",nil,P:Snapshot()))
FS:InitializeDatabase()
B:ShowModule("Chat")
local a=advanced("Chat")
local enabled=FS:IsModuleEnabled("Chat")
a.toggle:Click()
assert(FS:IsModuleEnabled("Chat")~=enabled and f.embeddedPage.open:IsEnabled()==not enabled)
a.toggle:Click()
assert(FS:IsModuleEnabled("Chat")==enabled and f.embeddedPage.open:IsEnabled()==enabled)
local row=a.footer.rows[1]
local previous=FS.db.extras.captureChat
row:Click()
assert(FS.db.extras.captureChat~=previous and row.fsEclipseOn==not previous)
row:Click()
assert(FS.db.extras.captureChat==previous and row.fsEclipseOn==previous)
f.basicMode:Click()
basic("Chat")
TEST.combat=true
f.advancedMode:Click()
TEST.combat=false
assert(not FS.db.setup.advancedModules)
basic("Chat")
-- A deep link into the full form and navigation from there are temporary.
FS:ConfigureModule("Chat")
a=advanced("Chat")
a.footer.rows[#a.entries]:Click()
assert(f.embeddedPage==B.moduleReset and not f.basicMode:IsShown())
B.moduleReset.rows[2]:Click()
advanced("Chat").related[3]:Click()
advanced("Guild")
assert(not FS.db.setup.advancedModules)
list()
f.cards.Guild.card:Click()
basic("Guild")
-- An automatic profile switch must rebind the open buttons and text fields.
B:ShowModule("Bags")
local previousBags=FS.db.bags
local originalValue=previousBags.showNewLoot
local nextProfile=P:Snapshot()
nextProfile.bags.showNewLoot=not originalValue
assert(P:Load("Travel","automatic",nextProfile))
local bags=basic("Bags")
assert(bags.rows[2].fsEclipseOn==not originalValue)
bags.rows[2]:Click()
assert(FS.db.bags.showNewLoot==originalValue and previousBags.showNewLoot==originalValue)
FS:ConfigureModule("Vendor")
nextProfile=P:Snapshot()
nextProfile.vendor.repairLimit=5012300
assert(P:Load("Trade","automatic",nextProfile))
advanced("Vendor")
assert(tonumber(f.settings.fields.repairLimit:GetText())==501.23)
assert(not f.settings:HasPendingEdits() and not FS.db.setup.advancedModules)
local rules=P:SwitchRules(true)
rules.enabled=true
rules.assign[P:SwitchContext()]="Travel"
f.settings.fields.repairLimit:SetText("1337")
P:EvaluateSwitch()
assert(P.switchPending and FS.db.profiles.current=="Trade")
TEST.combat=true
local mode=FS.db.vendor.mode
f.settings.save:Click()
f.settings.mode:Click()
TEST.combat=false
assert(FS.db.vendor.repairLimit==5012300 and FS.db.vendor.mode==mode)
f.settings.save:Click()
assert(FS.db.vendor.repairLimit==13370000 and not f.settings:HasPendingEdits())
local events=P.switchEvents
events:GetScript("OnUpdate")(events,.6)
assert(FS.db.profiles.current=="Travel" and not P.switchPending)
assert(FS.db.profiles.saved.Trade.vendor.repairLimit==13370000)
assert(tonumber(f.settings.fields.repairLimit:GetText())==FS.db.vendor.repairLimit/10000)
advanced("Vendor").related[1]:Click()
assert(not f.settings:HasPendingEdits())
f.settings.intensity:SetText("")
assert(f.settings:HasPendingEdits())
f:Hide()
assert(not a.db and not a.entries and not a.page and not a.footer.rows[1].action)
print("PASS: 26 module mode switches, 88 basic controls, related tabs, profile preference, combat guard and deep links")
