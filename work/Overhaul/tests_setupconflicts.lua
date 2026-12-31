local I,C=FS.Installer,FS.Compatibility
local names={"Auctionator","Baganator","Platynator","RXPGuides","Questie","Murgle","BetterVendorPrice","Chattynator"}
local flags,running,writes,reloads={},{},0,0
for _,name in ipairs(names) do flags[name]=0; running[name]=true end
local function noop() end
C_AddOns.GetNumAddOns=function() return #names end
C_AddOns.GetAddOnInfo=function(i) return names[i],names[i],"",true,nil,"INSECURE" end
C_AddOns.DoesAddOnExist=function(name) return flags[name]~=nil end
C_AddOns.IsAddOnLoaded=function(name) return running[name]==true end
C_AddOns.GetAddOnEnableState=function(name) return flags[name] or 0 end
C_AddOns.GetAddOnDependencies=noop
C_AddOns.DisableAddOn=function(name) writes=writes+1; flags[name]=0 end
C_AddOns.EnableAddOn=function(name) writes=writes+1; flags[name]=2 end
FS.RequestReload=function() assert(not I.window:IsShown() and FS.db.setup.completed); reloads=reloads+1 end
FS.db.setup.completed=false; FS.db.setup.dismissed=false
FS.db.extras.nativeWindows=true
FS.db.auctionHouse.customWindow=true; FS.db.quests.tracker=true; FS.db.quests.accept=true
FS.db.qol.stackPrices=true
C_AuctionHouse={SendBrowseQuery=noop,SendSearchQuery=noop,GetBrowseResults=noop,GetItemKeyInfo=noop,
    GetNumOwnedAuctions=noop,PostItem=noop,PlaceBid=noop}
Questie={db={keys={profile="Solo"},profile={trackerEnabled=true}}}
MurgleDB={automation={autoQuest=true}}
local data=C:Data()
data.conflicts={}
local function enter()
    assert(I:Show())
    local f=I.window
    for _=1,4 do f.next:Click() end
    assert(I.step==8 and f.addonPanel:IsShown())
    return f,f.addonPanel
end
local f,p=enter()
assert(#I.draft.addons==0 and p.title:GetText():find("No other"))
assert(not C:NeedsChoice("waypoints") and not C:NeedsChoice("nameplates"))
assert(not f.arrowAction:IsShown() and not f.plateAction:IsShown())
f.choices[2]:Click()
assert(I.draft.nameplates~="Platynator")
f.plateAction:Click()
assert(not I.draft.nameplatesChosen and writes==0)
flags.RXPGuides=2; p.refresh:Click()
assert(f.arrowAction:IsShown() and f.choices[1]:GetText():find("Keep current"))
f.arrowAction:Click()
assert(I.draft.waypointsChosen and I.draft.waypoints=="ForeverSuite" and not data.waypoints)
f.arrowAction:Click()
assert(not I.draft.waypointsChosen and not data.waypoints)
flags.RXPGuides=0
f.later:Click()
flags.Platynator=2; flags.Auctionator=2; flags.Baganator=2; flags.Questie=2; flags.Murgle=2
assert(I:Show()); f.recommended:Click()
assert(I.step==8 and I.draft.index.tracker and I.draft.index.auction)
local function choose(key,id,review)
    local d=I.draft
    for i,r in ipairs(d.addons) do
        if r.key==key then
            d.focus=i; I:Refresh()
            for _,b in ipairs(p.rows) do
                if b:IsShown() and b.provider==id then
                    b:Click()
                    if review then
                        assert(d.proposal and not f.next:IsEnabled() and p.message:GetText():find(review,1,true),p.message:GetText())
                        p.confirm:Click()
                    end
                    assert(d.staged[key] and d.staged[key].id==id and f.next:IsEnabled(),key)
                    return
                end
            end
        end
    end
    error("Missing choice "..key.." "..id)
end
choose("auction","Auctionator")
choose("bags","ForeverSuite","Disable Baganator")
choose("tracker","ForeverSuite","Solo")
choose("accept","ForeverSuite","ALL characters")
assert(writes==0 and not next(data.conflicts) and Questie.db.profile.trackerEnabled and MurgleDB.automation.autoQuest)
f.next:Click()
assert(I.step==6 and not p:IsShown() and f.status:GetText():find("4 selected") and f.status:GetText():find("reload"))
f.previous:Click()
assert(p:IsShown() and I.draft.staged.tracker and I.draft.staged.accept)
local theme=FS.db.appearance.theme
I.draft.theme=theme==FS.Themes.names[1] and FS.Themes.names[2] or FS.Themes.names[1]
-- A reviewed external profile changed after clicking Confirm.
Questie.db.keys.profile="Raid"
f.next:Click(); f.next:Click()
assert(I.step==8 and I.draft.notice and f:IsShown() and not FS.db.setup.completed)
assert(writes==0 and not next(data.conflicts) and FS.db.appearance.theme==theme and MurgleDB.automation.autoQuest)
choose("tracker","ForeverSuite","Raid")
f.choices[2]:Click()
assert(I.draft.nameplates=="Blizzard" and writes==0)
f.next:Click(); f.next:Click()
assert(not f:IsShown() and FS.db.setup.completed and reloads==1 and writes==2,I.draft.notice)
assert(flags.Baganator==0 and flags.Platynator==0 and flags.Auctionator==2 and flags.RXPGuides==0)
assert(data.conflicts.auction=="Auctionator" and data.conflicts.bags=="ForeverSuite")
assert(not Questie.db.profile.trackerEnabled and not MurgleDB.automation.autoQuest)
assert(not data.waypoints and data.nameplates=="Blizzard")
print("PASS: wizard preflight rejects changed profiles before any writes and commits multiple reviewed switches with one reload")

running.Baganator=false; running.Platynator=false
flags.Baganator=2; running.Baganator=true; flags.BetterVendorPrice=2
data.conflicts.bags=nil
C:SyncConflicts()
enter()
choose("bags","Baganator")
choose("stack","ForeverSuite","ENTIRE")
assert(not I:Apply() and I.draft.notice:find("Vendor prices") and writes==2)
assert(I.draft.addons[I.draft.focus].key=="stack")
p.clear:Click()
flags.Baganator=0
assert(not I:Apply() and f:IsShown() and not I.draft.staged.bags and writes==2)
f.later:Click()
assert(not data.conflicts.bags and flags.BetterVendorPrice==2 and reloads==1)
assert(I:ShowThemes() and not p:IsShown()); f.later:Click()
assert(I:ShowLayouts() and not p:IsShown()); f.later:Click()
print("PASS: linked ownership, stale selections and standalone theme/layout dialogs keep user settings intact")
