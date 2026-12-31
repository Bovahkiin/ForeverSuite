local c=FS.Compatibility
local live={Baganator=true}
local reads,writes=0,0
C_AddOns.DoesAddOnExist=function(name) reads=reads+1; return live[name]==true end
C_AddOns.IsAddOnLoaded=C_AddOns.DoesAddOnExist
C_AddOns.GetAddOnEnableState=function(name) return live[name] and 2 or 0 end
C_AddOns.GetAddOnDependencies=function() end
local function changed() writes=writes+1 end
C_AddOns.DisableAddOn=changed; C_AddOns.EnableAddOn=changed; FS.RequestReload=changed
TomTom={db={profile={arrow={enable=true}}},ShowHideCrazyArrow=changed}
local setup=FS.db.setup
setup.completed=false; setup.dismissed=false; setup.controlCenterIntroduced=false
FS.window:Hide()
c:Scan()
assert(c.waiting and not c.conflictWindow)
local function idle()
    local tick=assert(c.events:GetScript("OnUpdate"))
    local before=reads
    for _=1,10 do tick(c.events,1.3) end
    assert(before==reads and c.waiting and not c.conflictWindow)
end
idle()
-- Closing the first overview is enough. Never require a manual wizard run.
FS:ShowConfig(); setup.controlCenterIntroduced=true
idle()
FS.window:Hide()
local previous=FS.settingsScreen
FS.settingsScreen=CreateFrame("Frame")
FS.settingsScreen:Show(); idle()
FS.settingsScreen=previous
c.events:GetScript("OnUpdate")(c.events,1.3)
local f=assert(c.conflictWindow)
assert(f:IsShown() and f.automatic and f.list[f.index].key=="bags")
assert(not c.waiting and not c.events:GetScript("OnUpdate"))
f.later:Click(); Drain()
assert(not f:IsShown() and writes==0)
print("PASS: optional setup, no repeated scans behind open windows, one automatic choice after closing overview")

-- Quick start can happen before the scheduled scan sees newly loaded addons.
FS:ShowConfig()
live.Chattynator=true; live.Platynator=true; live.TomTom=true
local data=c:Data()
assert(not data.nameplates and not data.waypoints and not next(data.conflicts))
c:QueueConflictScan()
assert(FS.window.home.play:IsShown())
FS.window.home.play:Click(); Drain()
assert(not FS.window:IsShown() and FS.db.setup.dismissed and not FS.db.setup.completed)
assert(not c.waiting and not c.events:GetScript("OnUpdate") and not f:IsShown() and not c.window)
assert(c.conflictIndex.chat.pending and not c:PendingConflict())
assert(not c:NeedsChoice("nameplates",true) and not c:NeedsChoice("waypoints",true))
assert(c:NeedsChoice("waypoints") and TomTom.db.profile.arrow.enable)
assert(not data.nameplates and not data.waypoints and not next(data.conflicts) and not next(data.seen.waypoints))
-- A different provider or another feature in this session still gets a prompt.
live.RXPGuides=true
c:Scan()
assert(c.window:IsShown() and c.category=="waypoints" and c.window.automatic)
local rows=c.window.rows
assert(rows[1]:GetText()=="ForeverSuite (selected)" and rows[2]:GetText()=="RestedXP" and rows[3]:GetText()=="TomTom")
rows[2]:Click()
assert(rows[1]:GetText()=="ForeverSuite" and rows[2]:GetText()=="RestedXP (selected)" and rows[3]:GetText()=="TomTom")
assert(not data.waypoints and writes==0 and TomTom.db.profile.arrow.enable)
c.window.later:Click(); Drain()
assert(not data.waypoints and writes==0)
print("PASS: waypoint prompt marks only one selection without changing enabled addons before Apply")
live.MBB=true
c:Scan()
assert(f:IsShown() and f.automatic and #f.list==1 and f.list[1].key=="buttons")
f.later:Click(); Drain()
-- A reload drops session deferrals without needing to edit the saved profile.
c.deferredConflicts={}; c.snoozed={}
assert(c:PendingConflict() and c:NeedsChoice("waypoints",true) and c:NeedsChoice("nameplates",true))
assert(writes==0 and not setup.completed and setup.dismissed)
print("PASS: quick start defers only present conflicts and never changes providers, profiles or addon flags")
