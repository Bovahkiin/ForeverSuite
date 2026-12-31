local f,P=FS.window,FS.modules.Profiles
local bar=P.bar
local function mode(advanced)
    assert(f.section=="profiles" and not f.embeddedPage and bar:IsShown())
    assert(f.basicMode:IsShown() and f.advancedMode:IsShown())
    assert(f.advancedMode.selected==advanced and f.basicMode.selected==not advanced)
    assert((FS.db.setup.advancedModules==true)==advanced and P:Snapshot().setup==nil)
    for _,button in ipairs({bar.switch,bar.guild,bar.export,bar.backups,bar.library}) do
        assert(button:IsShown()==advanced,button:GetText())
    end
    for _,control in ipairs({bar.name,bar.save,bar.import,bar.browse}) do assert(control:IsShown()) end
    if not advanced then assert(not bar.rules:IsShown()) end
    local boxes={}
    for _,control in ipairs({bar:GetChildren()}) do
        if control:IsShown() and (control==bar.rules or control:GetObjectType()~="Frame") then
            local anchor={control:GetPoint()}
            local x,y=anchor[#anchor-1],-anchor[#anchor]
            local right,bottom=x+control:GetWidth(),y+control:GetHeight()
            assert(x>=0 and y>=0 and right<=bar:GetWidth() and bottom<=bar:GetHeight())
            for _,other in ipairs(boxes) do
                assert(x>=other.right or right<=other.x or y>=other.bottom or bottom<=other.y,"overlap")
            end
            boxes[#boxes+1]={x=x,right=right,y=y,bottom=bottom}
        end
    end
end
local function typeText(box,value)
    box:SetText(value)
    local update=box:GetScript("OnTextChanged")
    if update then update(box,true) end
end
local original=FS.db.profiles.current
f.current:Click()
mode(false)
assert(not bar.choice:IsShown() and not bar.use:IsShown() and not bar.save:IsEnabled())
typeText(bar.name,"Raid")
assert(bar.save:IsEnabled())
f.advancedMode:Click()
mode(true)
f.basicMode:Click()
mode(false)
assert(bar.name:GetText()=="Raid")
bar.save:Click()
assert(FS.db.profiles.current=="Raid" and f.current.name:GetText()=="Raid")
assert(bar.choice:IsEnabled() and bar.choice:IsShown() and bar.use:IsShown() and not bar.use:IsEnabled())
local manager=FS.db.profiles
local previous=manager.saved[original]
typeText(bar.name," "..original.." ")
assert(not bar.save:IsEnabled())
bar.name:GetScript("OnEnterPressed")(bar.name)
assert(manager.current=="Raid" and manager.saved[original]==previous)
local backups=#(manager.backups or {})
typeText(bar.name,"")
bar.choice:Click()
assert(P.selected==original and bar.use:IsEnabled() and bar.use:GetAlpha()==1)
bar.use:Click()
assert(FS.db.profiles.current==original and f.current.name:GetText()==original)
assert(#FS.db.profiles.backups==backups+1 and not bar.use:IsEnabled())
assert(not bar.autoStatus:IsShown())
FS:ConfigureModule("Profiles")
mode(false)
FS.Beginner:ShowModule("Profiles")
mode(false)
f.advancedMode:Click()
for _,key in ipairs({"modules","widgets","settings","tools","library","profiles"}) do
    f.tabs[key]:Click()
    assert(f.advancedMode.selected and f.advancedMode:IsShown() and f.section==key)
end
mode(true)
TEST.combat=true; f.basicMode:Click(); TEST.combat=false
mode(true)
bar.switch:Click()
mode(true)
assert(bar.rules:IsShown())
bar.choice:Click()
assert(P.selected=="Raid")
bar.rules.rows[4]:Click()
local rules=P:SwitchRules()
assert(rules.assign.raid=="Raid")
bar.rules.enable:Click()
assert(rules.enabled)
f.basicMode:Click()
mode(false)
assert(bar.autoStatus:IsShown() and not bar.switch.fsEclipseSelected)
assert(rules.enabled and rules.assign.raid=="Raid")
typeText(bar.name,"My draft")
P.manualContext=nil
rules.assign[P:SwitchContext()]="Raid"
P:EvaluateSwitch()
assert(P.switchPending and FS.db.profiles.current==original)
typeText(bar.name,"")
local events=P.switchEvents
events:GetScript("OnUpdate")(events,.6)
assert(not P.switchPending and FS.db.profiles.current=="Raid")
mode(false)
rules.enabled=false
print("PASS: profile name, copy safety, active choice, shared mode on six pages, automatic rules and deferred switching")

f.quickLinks[5]:Click()
local p=assert(P.panel)
mode(false)
assert(p:IsShown() and p.url==P.presetDirectory and p.address:IsShown() and p.selectInvite:IsShown())
assert(not p.publicName:IsShown() and not p.share:IsShown() and not p.apply:IsEnabled())
typeText(p.edit,"unfinished import")
f.advancedMode:Click()
mode(true)
assert(p.share:IsShown() and p.publicVersion:IsShown() and p.publicName:IsShown())
typeText(p.publicName,"Travel")
typeText(p.publicVersion,"2")
f.basicMode:Click()
mode(false)
assert(not p.share:IsShown() and not p.publicVersion:IsShown() and not p.publicName:IsShown())
assert(p.edit:GetText()=="unfinished import")
f.advancedMode:Click()
assert(p.publicName:GetText()=="Travel" and p.publicVersion:GetText()=="2")
p.close:Click()
f.basicMode:Click()
bar.import:Click()
assert(not p.share:IsShown() and not p.address:IsShown() and not p.url)
local oldWelcome=FS.db.welcome
local oldMinimap=FS.db.minimap.show
local incoming=P:Snapshot()
incoming.welcome=not oldWelcome
incoming.minimap.show=not oldMinimap
local code=FS.Extensions:Encode({format=1,settings=incoming})
typeText(p.edit,code)
p.preview:Click()
local review=assert(p.candidate)
assert(#review.sections==2 and review.sections[1].key=="minimap" and p.layoutPreview:IsShown())
assert(not p.apply:IsEnabled() and not p.apply.fsEclipseSelected)
p.reviewButtons[2]:Click()
p.reviewButtons[3]:Click()
assert(review.selected.minimap and p.apply:IsEnabled() and p.apply.fsEclipseSelected)
typeText(bar.name,"Imported test")
local frames=#TEST.frames
for i=1,3 do
    f.advancedMode:Click(); mode(true)
    assert(not p.share:IsShown())
    f.basicMode:Click(); mode(false)
    assert(p.candidate==review and p.sectionIndex==2 and p.edit:GetText()==code)
    assert(review.selected.minimap and not review.selected.welcome and p.layoutPreview:IsShown() and p.apply:IsEnabled())
end
assert(#TEST.frames==frames and bar.name:GetText()=="Imported test")
p.apply:Click()
assert(not p:IsShown() and FS.db.profiles.current=="Imported test")
assert(FS.db.minimap.show~=oldMinimap and FS.db.welcome==oldWelcome)
mode(false)
f.advancedMode:Click()
bar.export:Click()
assert(p.mode=="export" and p.edit:GetText():find("^FS1:"))
p.close:Click()
bar.backups:Click()
assert(FS.modules.Workbench:Data().view==FS.ProfileBackups.view)
FS:ShowWorkspacePage("profiles")
bar.library:Click()
assert(FS.modules.Workbench:Data().view=="Profiles")
FS:ShowWorkspacePage("profiles")
bar.guild:Click()
assert(f.embeddedPage and f.embeddedSection=="profiles" and not f.basicMode:IsShown())
print("PASS: Discord presets, review selection, import scope, sharing draft, export, guild and backup access")
