local C=FS.Compatibility
local live={}
for id in pairs(C.conflictAddons) do live[id]=true end
for _,kind in ipairs({"waypoints","nameplates"}) do
    for _,p in ipairs(C[kind]) do live[p.addons[1]]=true end
end
local writes=0
local function write() writes=writes+1 end
local function noop() end
C_AddOns.DoesAddOnExist=function(id) return live[id]==true end
C_AddOns.IsAddOnLoaded=C_AddOns.DoesAddOnExist
C_AddOns.GetAddOnEnableState=function(id) return live[id] and 2 or 0 end
C_AddOns.GetAddOnDependencies=noop
C_AddOns.EnableAddOn=write; C_AddOns.DisableAddOn=write; FS.RequestReload=write
FS.db.setup.completed=true
local function check(f,chosen)
    for i,b in ipairs(f.rows) do
        if b:IsShown() then
            local label=b:GetText()
            local marked=label:find(" (selected)",1,true)~=nil
            assert(marked==(i==chosen) and b.fsEclipseSelected==marked,label)
            assert(b.fsEclipseIconName==(marked and "Check" or "Chevron"),label)
            for _,tag in ipairs({"(saved)","(active now)","(after reload)","(enabled)"}) do
                assert(not label:find(tag,1,true),label)
            end
        end
    end
    assert(writes==0)
end

for _,kind in ipairs({"nameplates","waypoints"}) do
    C:Show(kind,true)
    local f=C.window
    for i,b in ipairs(f.rows) do
        if b:IsShown() then b:Click(); check(f,i) end
    end
    if kind=="nameplates" then
        assert(f.status:GetText():find("Plater",1,true) and f.status:GetText():find("Platynator",1,true))
    end
    f:Hide()
end
assert(not C:Data().waypoints and not C:Data().nameplates)
print("PASS: waypoint and nameplate choices have one matching label, highlight and checkmark even with multiple addons loaded")

-- Simulate all supported conflict categories together. Only preview choices.
FS.db.extras.nativeWindows=true
FS.db.loot.fast=true
FS.db.quests.accept=true; FS.db.quests.turnIn=true; FS.db.quests.tracker=true
FS.db.gearAdvisor.tooltips=true; FS.db.gearAdvisor.ratingChanges=true
FS.db.auctionHouse.tooltips=true; FS.db.qol.stackPrices=true; FS.db.qol.altItems=true
FS.db.combat.report=true; FS.db.combat.swingTimer=true; FS.db.combat.swingRanged=true
FS.db.bank.customWindow=true; FS.db.vendor.autoRepair=true; FS.db.vendor.mode="auto"; FS.db.vendor.includeGray=true
OpenMapAPI={major=1,IsStitched=function() return false end}
C_Map=C_Map or {}; C_Map.GetMapInfo=noop; C_Map.GetBestMapForUnit=function() return 12 end
C_Map.GetMapArtLayers=noop; C_Map.GetMapArtLayerTextures=noop
C_QuestLog={GetInfo=noop,GetNumQuestLogEntries=function() return 0 end,GetQuestWatchType=noop,AddQuestWatch=noop,RemoveQuestWatch=noop}
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
shupaz_ForeverQuestLog={Toggle=noop}
ForeverFishing={db={},IsFastNativeAutoLootEnabled=function() return true end,SetFastNativeAutoLoot=write}
IsFishingLoot=function() return false end
Questie={db={profile={trackerEnabled=true}}}
AutoTrackDB={enabled=true,questHUDEnabled=true}
AllInOneForeverDB={settings={tooltipCounts=true,replaceBags=true,replaceBank=true}}
AllInOne={modules={},SetModuleEnabled=write}
for _,name in ipairs({"questtracker","buttonbag","questauto","loot","repair","junk"}) do
    AllInOne.modules[name]={enabled=true,db={enabled=true,fast=true,accept=true,turnin=true}}
end
MurgleDB={automation={autoQuest=true,autoTurnIn=true},lootVendors={fastLoot=true,autoRepair=true,sellJunk=true}}
HunterSuiteDB={profile={shotTimer={enabled=true}}}
UnitClass=function() return "Hunter","HUNTER" end
UnitXPMax=function() return 1000 end; UnitXP=function() return 300 end
VitalFrameDB={profiles={Default={bars={enabled={xpFill=true,reputation=true}}}}}
RCombatMeterProfiles={active={[C:Character()]="raid"},profiles={raid={hidden=false}}}
C_DamageMeter={}
C:SyncConflicts()
local prefs=C:Data().conflicts
prefs.chat="Chattynator"
C:ShowConflicts(false,"chat")
local f=C.conflictWindow
assert(f.list[f.index].key=="chat")
check(f,2)
f.rows[1]:Click(); check(f,1)
assert(f.current:GetText():find("Chattynator",1,true) and prefs.chat=="Chattynator")
local groups={}
for _,row in ipairs(f.list) do groups[#groups+1]=row.key end
assert(#f.list==26,table.concat(groups,", "))
local checked={}
for _=1,#f.list do
    local r=f.list[f.index]
    assert(not checked[r.key]); checked[r.key]=true
    for i,b in ipairs(f.rows) do
        if b:IsShown() then b:Click(); check(f,i) end
    end
    f.next:Click()
end
assert(writes==0 and prefs.chat=="Chattynator" and not prefs.tracker and not prefs.accept)
print("PASS: all 26 conflict categories separate pending selection from saved and active providers without applying changes")

-- One wizard, all categories. Walking the list and changing a draft must
-- never execute another addon's API or silently accept a high-impact change.
local I=FS.Installer
assert(I:Show())
local ui=I.window
for _=1,3 do ui.next:Click() end
ui.choices[1]:Click(); ui.next:Click()
assert(I.step==8 and #I.draft.addons==24 and not I.draft.index.ranged and not I.draft.index.meter)
ui.previous:Click(); ui.choices[2]:Click(); ui.next:Click()
assert(I.step==8 and #I.draft.addons==26)
local p=assert(ui.addonPanel)
local n=0
repeat
    for _,feature in ipairs(p.features) do
        if feature:IsShown() then
            feature:Click()
            local r=I.draft.addons[I.draft.focus]
            assert(r and feature:GetText()==r.group.title and checked[r.key])
            checked[r.key]=nil
            n=n+1
            for i,b in ipairs(p.rows) do
                if b:IsShown() then
                    assert(b.provider==(i==1 and "ForeverSuite" or r.alternative or r.addons[i-1]))
                    b:Click()
                    if I.draft.proposal then
                        assert(not ui.next:IsEnabled() and p.confirm:IsShown())
                        p.clear:Click()
                    elseif I.draft.staged[r.key] then
                        assert(I.draft.staged[r.key].id==b.provider)
                        p.clear:Click()
                    else assert(I.draft.notice) end
                    assert(not I.draft.proposal and ui.next:IsEnabled() and not next(I.draft.staged))
                end
            end
        end
    end
    if not p.next:IsEnabled() then break end
    p.next:Click()
until n>26
assert(n==26 and not next(checked))
ui.later:Click()
assert(writes==0 and prefs.chat=="Chattynator" and not prefs.tracker and not prefs.accept)
print("PASS: every detected feature and provider is reachable in setup, skipping or cancelling never applies a choice")
