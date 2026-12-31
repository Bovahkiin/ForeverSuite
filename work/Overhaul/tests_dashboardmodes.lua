local f,W,P=FS.window,FS.Workspace,FS.modules.Profiles
local d=W.dashboard
local function compact(expected)
    assert(f.basicMode.selected and d:IsShown() and not d.editing and not d.drag)
    assert(not d.edit:IsShown() and not d.reset:IsShown())
    local ids={}
    for id,card in pairs(d.cards) do
        assert(not card.add:IsShown() and not card.earlier:IsShown() and not card.later:IsShown() and not card.hide:IsShown())
        if card:IsShown() then
            assert(card:IsEnabled() and not ids[card.index] and card.index<=3)
            assert(card.value:GetText()~="" and card.value:GetText()~=FS:Tr("DASH_EMPTY"))
            ids[card.index]=id
        end
    end
    assert(table.concat(ids,",")==expected,table.concat(ids,","))
end
FS:ShowWorkspacePage("widgets")
compact("character,quests,gear")
local original="quests,talents,map,character,bags,statistics"
FS.db.window.widgets=original
FS:SetModuleEnabled("Quests",false)
compact("talents,map,character")
f.advancedMode:Click()
assert(d.edit:IsShown() and d.cards.quests:IsShown() and not d.cards.quests:IsEnabled())
assert(d.cards.bags:IsShown() and d.cards.statistics:IsShown() and not d.cards.gear:IsShown())
d.edit:Click()
assert(d.editing and d.hint:IsShown() and d.reset:IsShown() and d.cards.gear.add:IsShown())
local map=d.cards.map
map:GetScript("OnDragStart")(map)
assert(d.drag==map and map:GetAlpha()<1)
f.basicMode:Click()
compact("talents,map,character")
assert(map:GetAlpha()==1)
map:GetScript("OnDragStop")(map)
W:ChangeWidget("map","hide")
assert(FS.db.window.widgets==original)
f.advancedMode:Click()
d.edit:Click()
map.earlier:Click()
assert(FS.db.window.widgets=="quests,map,talents,character,bags,statistics")
map.later:Click()
map.hide:Click()
assert(FS.db.window.widgets=="quests,talents,character,bags,statistics")
map.add:Click()
local modified="quests,talents,character,bags,statistics,map"
assert(FS.db.profiles.saved[FS.db.profiles.current].window.widgets==modified)
map:GetScript("OnDragStart")(map)
f.tabs.settings:Click()
f.basicMode:Click()
assert(not d.drag and not d.editing and map:GetAlpha()==1)
f.tabs.widgets:Click()
compact("talents,character,bags")
assert(FS.db.window.widgets==modified)
FS.db.window.widgets="quests"
FS:LayoutConfigText()
compact("")
assert(d.hint:IsShown() and d.hint:GetText():find("Advanced"))
FS.db.window.widgets=""
FS:LayoutConfigText()
compact("")
assert(d.hint:IsShown() and FS.db.window.widgets=="")
f.advancedMode:Click()
d.edit:Click()
d.reset:Click()
assert(FS.db.window.widgets==FS.defaults.window.widgets)
local nextProfile=P:Snapshot()
nextProfile.window.widgets="map,bags"
assert(P:Load("Travel","automatic",nextProfile))
assert(not d.editing and d.edit:IsShown() and d.cards.map.index==1)
f.basicMode:Click()
compact("map,bags")
local frames=#TEST.frames
for _=1,3 do
    f.advancedMode:Click(); d.edit:Click(); f.basicMode:Click()
    compact("map,bags")
end
assert(#TEST.frames==frames and FS.db.window.widgets=="map,bags")
print("PASS: compact dashboard order, disabled and hidden widgets, empty state, drag cancellation, edits and profile swaps")
