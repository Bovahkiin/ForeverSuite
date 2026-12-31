local P,E,V=FS.modules.Profiles,FS.Extensions,FS.modules.Vendor
FS.events:GetScript("OnEvent")(FS.events,"PLAYER_LOGIN"); Drain()
local function preview()
    FS:ShowWorkspacePage("profiles")
    P.bar.import:Click()
    local panel=P.panel
    panel.edit:SetText(E:Encode({format=1,preset={name="Imported"},settings={vendor={
        mode="custom",protectRare=false,autoRepair=true,autoRestock=true,
        rules={[12345]={junk=true},[12346]={junk=true}}
    }}}))
    panel.preview:Click(); panel.selectAll:Click()
    assert(panel.vendorConsent:IsShown() and not panel.candidate.vendorConsent)
    return panel
end
TEST.data[12345]={quality=4,price=100}
AddItem(1,12345,1)
FS.db.vendor.alwaysKeep[12345]=true
FS.db.vendor.rules[12346]={junk=true,keep=3,target=0}
local panel=preview()
FS.db.vendor.alwaysKeep[12347]=true
panel.apply:Click(); Drain()
local v=FS.db.vendor
assert(FS.db.profiles.current=="Imported" and v.mode=="manual" and v.protectRare)
assert(not v.autoRepair and not v.autoRestock and v.alwaysKeep[12345] and v.alwaysKeep[12347])
assert(v.rules[12346].keep==3)
FS.window:Hide(); MerchantFrame:Show(); Open()
assert(#TEST.buyback==0 and TEST.bags[0][1])
V:CloseMerchant()
panel=preview(); panel.vendorConsent:Click(); assert(panel.candidate.vendorConsent)
panel.selectAll:Click(); panel.selectAll:Click(); assert(not panel.candidate.vendorConsent)
panel.vendorConsent:Click(); panel.apply:Click(); Drain()
v=FS.db.vendor
assert(v.mode=="custom" and v.autoRepair and v.autoRestock and not v.protectRare)
assert(v.alwaysKeep[12345] and v.rules[12346].keep==3)
FS.window:Hide(); MerchantFrame:Show(); Open()
assert(#TEST.buyback==0 and TEST.bags[0][1])
V:CloseMerchant()
assert(P:Import("Direct",{vendor={mode="auto",autoRepair=true}}))
assert(FS.db.vendor.mode=="manual" and not FS.db.vendor.autoRepair and FS.db.vendor.alwaysKeep[12345])
print("PASS: vendor consent, keep rules, direct and interactive import and merchant visit")

local lists=FS.db.extras.checklists
for i=1,20 do lists[string.format("Z%02d",i)]={[123]=i} end
FS.db.profiles.personalBackup={lists={Old={checklists={A={[123]=9}},guildNotes={Friend="note"}}}}
SlashCmdList.FOREVERSUITEBETA("restore lists")
assert(not lists.A and not FS.db.extras.guildNotes.Friend)
assert(P:Save("Other")); assert(P:Load("Default")); Drain()
assert(FS.db.extras.checklists.Z20 and not FS.db.extras.checklists.A)
print("PASS: full restore is atomic across lists and profile switches")

FS.db.extras.checklists.Z01=nil
FS:ShowWorkspacePage("modules")
local was=FS:IsModuleEnabled("Bags")
FS.window.cards.Bags.toggle:Click(); Drain()
assert(FS:IsModuleEnabled("Bags")~=was)
SlashCmdList.FOREVERSUITEBETA("restore lists")
assert(FS.db.extras.checklists.A)
SlashCmdList.FOREVERSUITEBETA("undo")
assert(FS:IsModuleEnabled("Bags")==was and FS.db.extras.checklists.A and FS.db.extras.guildNotes.Friend)
print("PASS: undo restores the module and keeps newly recovered personal data")

TEST.data[12348]={quality=0,price=10}; AddItem(2,12348,3)
local calls=0
V:RegisterProtectionProvider("Audit",function(item)
    if item.id==12348 then calls=calls+1; assert(calls==1); return nil,3 end
end)
local plan=V:BuildPlan()
assert(calls==1 and plan.reserves[12348]==3 and plan.units==0)
V:RegisterProtectionProvider("Audit",function() error("offline") end)
assert(V:BuildPlan().units==0)
V:RegisterProtectionProvider("Audit",function() return nil,-1 end)
assert(V:BuildPlan().units==0)
V:UnregisterProtectionProvider("Audit"); Drain()
assert(V:BuildPlan().units==3)
print("PASS: one provider evaluation per stack and fail-closed errors and invalid reserves")

local c=FS.Compatibility
local installed=true
C_AddOns.GetNumAddOns=function() return installed and 1 or 0 end
C_AddOns.GetAddOnInfo=function() return "Baganator","Baganator","",true,nil,"INSECURE" end
C_AddOns.DoesAddOnExist=function(name) return installed and name=="Baganator" end
C_AddOns.GetAddOnEnableState=function(name) return installed and name=="Baganator" and 2 or 0 end
C_AddOns.IsAddOnLoaded=function(name) return installed and name=="Baganator" end
C_AddOns.GetAddOnDependencies=function() end
FS.db.setup.completed=true
FS.window:Hide(); c:Scan()
local f=assert(c.conflictWindow)
f.rows[2]:Click(); f.apply:Click(); f.later:Click()
assert(FS.db.bags.enabled and FS.db.bank.enabled and not FS:IsModuleEnabled("Bags"))
FS:ShowWorkspacePage("modules"); FS.window.disableAll:Click(); Drain()
assert(not FS.db.bags.enabled and not FS.db.bank.enabled)
installed=false; c:SyncConflicts(); Drain()
assert(not FS:IsModuleEnabled("Bags") and not FS:IsModuleEnabled("Bank"))
print("PASS: Disable All also persists suppressed Bags and Bank choices")
