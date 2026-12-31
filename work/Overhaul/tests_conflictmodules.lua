local c=FS.Compatibility
local installed={"Baganator","Chattynator","Dominos","Bartender4","ShadowedUnitFrames","MBB","SomeOtherAddon"}
local on,loaded={},{}
for _,name in ipairs(installed) do on[name]=true; loaded[name]=true end
local writes,reloads=0,0
C_AddOns.GetNumAddOns=function() return #installed end
C_AddOns.GetAddOnInfo=function(i) return installed[i],installed[i],"",true,nil,"INSECURE" end
C_AddOns.DoesAddOnExist=function(name) return on[name]~=nil end
C_AddOns.GetAddOnEnableState=function(name) return on[name] and 2 or 0 end
C_AddOns.IsAddOnLoaded=function(name) return loaded[name] or false end
C_AddOns.GetAddOnDependencies=function() end
local function write(name,who,value)
    assert(not TEST.combat and name~="SomeOtherAddon" and who==UnitName("player"))
    on[name]=value;writes=writes+1
end
C_AddOns.EnableAddOn=function(name,who) write(name,who,true) end
C_AddOns.DisableAddOn=function(name,who) write(name,who,false) end
FS.RequestReload=function() reloads=reloads+1 end
FS.db.setup.completed=true
FS.window:Hide(); FS.databaseReadOnly=true; c:Scan()
assert(not c.conflictWindow and not c:PendingConflict())
FS.databaseReadOnly=false; c:Scan()
local f=assert(c.conflictWindow)
assert(f.automatic and #f.list==5)
f.rows[1]:Click(); f.apply:Click(); assert(f.confirm and reloads==0)
f.later:Click()
assert(FS:IsModuleEnabled("Bags") and writes==0 and reloads==0)
c:Scan(); assert(not f:IsShown())
c:ShowConflicts(false,"bags","Chat")
assert(not f:IsShown() and writes==0)
FS.Beginner:Find("addon conflicts","Settings")[1].run()
assert(f:IsShown() and FS.window.embeddedPage==f)
f.later:Click()
SlashCmdList.FOREVERSUITEBETA("conflicts")
assert(f:IsShown() and FS.window.embeddedPage==f)
f.rows[2]:Click(); f.apply:Click()
assert(not FS:IsModuleEnabled("Bags") and not FS:IsModuleEnabled("Bank"))
assert(FS.db.bags.enabled and FS.db.bank.enabled)
assert(not FS.modules.Bags.active and not FS.modules.Bank.lifecycleActive)
assert(not FS.window.cards.Bags.displayedEnabled)
assert(writes==0 and reloads==0)
f.later:Click()
FS.window.cards.Bags.toggle:Click()
assert(f:IsShown() and f.list[f.index].key=="bags" and f.selected=="ForeverSuite")
f.apply:Click()
assert(f.confirm and f.status:GetText():find("Disable Baganator") and on.Baganator)
f.apply:Click()
assert(not on.Baganator and writes==1 and reloads==1 and not FS:IsModuleEnabled("Bags"))
c:Scan();assert(not FS:IsModuleEnabled("Bags") and c.conflictIndex.bags.reload)
loaded.Baganator=nil; c:SyncConflicts()
assert(FS:IsModuleEnabled("Bags") and FS:IsModuleEnabled("Bank") and FS.modules.Bags.active)
c:ShowConflicts(false,"bags");f.rows[2]:Click();f.apply:Click()
assert(f.confirm and not on.Baganator); f.apply:Click()
assert(on.Baganator and writes==2 and reloads==2 and not FS:IsModuleEnabled("Bags"))
loaded.Baganator=true; c:SyncConflicts()
assert(not FS:IsModuleEnabled("Bags") and not c.conflictIndex.bags.pending)
-- Changing the list between review and confirmation never acts on the stale plan.
c:ShowConflicts(false,"bars"); assert(#f.list[f.index].addons==2)
f.rows[1]:Click(); f.apply:Click()
assert(f.confirm and f.status:GetText():find("Disable Bartender4") and f.status:GetText():find("Disable Dominos"))
on.Dominos=false;f.apply:Click()
assert(writes==2 and on.Bartender4 and not f.confirm and not f.selected)
on.Dominos=true; f.refresh:Click()
for _,key in ipairs({"chat","units","buttons"}) do
    c:ShowConflicts(false,key)
    local name=f.list[f.index].group.modules[1]
    f.rows[2]:Click(); f.apply:Click()
    assert(not FS:IsModuleEnabled(name) and writes==2)
end
assert(FS:IsModuleEnabled("ActionBars"))
c:ShowConflicts(false,"bars"); f.rows[3]:Click(); f.apply:Click()
assert(f.confirm); f.apply:Click()
assert(not FS:IsModuleEnabled("ActionBars") and on.Dominos and not on.Bartender4 and writes==3)
assert(on.SomeOtherAddon and reloads==3)
print("PASS: known replacements, defer, manual chooser, per-character flag review, stale state, multiple providers and reload")
