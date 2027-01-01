GetItemQualityColor=function(q) if q==3 then return .1,.52,1 end end
local B,K=FS.modules.Bags,FS.modules.Bank;FS.db.bags.storageLayout='Vault'
TEST.data[1]={quality=3,price=1,classID=2,name='Sword'}; TEST.data[2]={quality=1,price=1,classID=7,name='Ore'}
AddItem(1,1,1); AddItem(2,2,20); B:ShowWindow();local f=B.window

local T=FS.Themes
local function matches(a,b) return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
assert(f.storageHeader.counter:GetText()=="2 / 16")
assert(f.storageHeader.fill:GetWidth()==16 and f.storageHeader.logo.texture:match("Bag.png"))
assert(f.headers[1].fsTotal:GetText()=="1" and f.headers[1].fsGroup:IsShown())
local cell=f.cells[1]
assert(cell.row.id==1 and cell.fsQuality[2]==.52 and cell.fsSlotEdge.color[2]==.52)
local badge=cell.fsSlotEdge
FS.db.vendor.alwaysKeep[1]=true; B:Refresh()
assert(cell.fsState:IsShown() and cell.fsState.texture:match("Shield.png"))
cell:GetScript("OnEnter")(cell); assert(cell.fsStorageHover and GameTooltip:IsShown())
cell:GetScript("OnLeave")(cell); assert(not cell.fsStorageHover)
local function query(s)
    f.search:SetText(s); f.search:GetScript("OnTextChanged")(f.search)
end
query("ore"); assert(f.search.clear:IsShown() and #B.view.rows==1)
assert(cell.row.id==2 and cell.fsQuality==nil and not cell.fsState:IsShown())
f.search.clear:Click(); assert(f.search:GetText()=="")
query("")
cell:Click(); f.inspectItem:Click(); assert(f.itemPanel:IsShown() and f.detail:GetText():find("Sword",1,true))
f.inspectItem:Click()
for _,layout in ipairs(B.storageLayouts) do
    B:SetStorageLayout(layout); B:Refresh()
    assert(f.cells[1]==cell and cell.fsSlotEdge==badge and #B.view.rows==2)
    if layout=="Ledger" then
        assert(cell.storageText[1]:IsShown() and matches(cell.storageText[2].textColor,T:Palette().accent))
        f.storageColumns[4]:Click(); assert(cell.row.count==20)
    elseif layout=="Satchels" then
        local h=f.headers[1]
        assert(h.fsTotal:GetText()=="2 / 16" and h.fsStorageArrow:IsShown())
        h:Click(); assert(not cell:IsShown())
        h:Click(); assert(cell:IsShown())
    end
end
local previousIcon=C_Item.GetItemIconByID
local reads=0
C_Item.GetItemIconByID=function(id)
    reads=reads+1
    if id~=2592 then return 80000+id end
end
local canvas=B:CreateStoragePreview(UIParent);canvas:Show()
local countIcons=reads
local demoSlot=canvas.slots[1]
for _,theme in ipairs({1,2,3,4,false,T:Palette(4)}) do
    local p=T:Palette(theme)
    for _,layout in ipairs(B.storageLayouts) do
        B:PreviewStorage(canvas,layout,theme)
        assert(matches(canvas.fill.color,p.accent) and matches(canvas.band.color,p.headerTop))
        assert(canvas.slots[1]==demoSlot and demoSlot.example:IsShown()==(layout=="Ledger"))
        if layout=="Ledger" then
            assert(demoSlot.icon.texture==80929 and canvas.slots[2].icon.texture:find("INV_Fabric_Wool_01",1,true))
            assert(canvas.slots[3].icon.texture==88350)
        elseif layout=="Vault" then
            assert(demoSlot.icon.texture==88350 and canvas.slots[2].icon.texture==99019)
        elseif layout=="Quartermaster" then assert(demoSlot.icon.texture==84238) end
        assert(reads==countIcons)
        assert(not demoSlot:GetScript("OnClick"))
    end
end
C_Item.GetItemIconByID=previousIcon
local old=T.custom
T.custom=T:Palette(3); B:RefreshStorageTheme()
assert(matches(f.storageHeader.fill.color,T.custom.accent))
assert(matches(f.headers[1].fsTotal.textColor,T.custom.accent))
T.custom=old; B:RefreshStorageTheme()
FS.db.bags.showEmpty=true; B:Refresh(); assert(f.cells[3].fsSlotPlus:IsShown())
assert(not f.cells[3].fsSlotEdge:IsShown() and f.cells[3].row.empty)
print("PASS: capacity, headers, quality accents, filtering, item actions, five inventory layouts and six preview palettes")

local originalOpen,originalTransfer=K.IsCustomOpen,K.Transfer
local calls=0
K.IsCustomOpen=function() return true end
K.Transfer=function(_,row,fromBank) assert(row==cell.row and not fromBank); calls=calls+1 end
MerchantFrame:Hide(); K.open=true
cell:SetAttribute("type2","item")
cell:GetScript("PreClick")(cell)
assert(cell:GetAttribute("type2")==nil and cell:GetAttribute("item2")==nil)
cell:Click("RightButton"); assert(calls==1)
TEST.combat=true; cell:Click("RightButton"); TEST.combat=false; assert(calls==1)
K:Data().account=true
assert(B:DepositMaterials()==0)
K:Data().account=false
K.IsCustomOpen,K.Transfer=originalOpen,originalTransfer
K.open=false
print("PASS: custom-bank clicks cannot equip or use, account material deposit blocked")

local function makeBank()
    local root=CreateFrame("Frame",nil,UIParent)
    root.Bg=root:CreateTexture(nil,"BACKGROUND"); root.Bg:SetAlpha(.7)
    root.SearchBox=CreateFrame("EditBox",nil,root)
    root.BankPanel=CreateFrame("Frame",nil,root)
    root.CloseButton=CreateFrame("Button",nil,root)
    root.BankPanel.item=CreateFrame("Button",nil,root.BankPanel)
    root.BankPanel.item.icon=root.BankPanel.item:CreateTexture(nil,"ARTWORK")
    root.BankPanel.item.icon:SetAlpha(.9)
    root:Show()
    return root
end
BankFrame=makeBank(); GuildBankFrame=makeBank()
K:RefreshBankTheme()
for _,root in ipairs({BankFrame,GuildBankFrame}) do
    assert(root.Bg:GetAlpha()==0 and root:GetAlpha()==1)
    assert(FS.Style.plates[root]:IsShown() and FS.Style.plates[root.BankPanel]:IsShown())
    assert(root.BankPanel.item.icon:GetAlpha()==.9 and not FS.Style.plates[root.BankPanel.item])
end
local plate=FS.Style.plates[GuildBankFrame]
FS.db.extras.nativeWindows=false; TEST.combat=true; K:RefreshBankTheme(); TEST.combat=false
assert(plate:IsShown())
K:RefreshBankTheme()
assert(GuildBankFrame.Bg:GetAlpha()==.7 and BankFrame.Bg:GetAlpha()==.7 and not plate:IsShown())
FS.db.extras.nativeWindows=true; K:RefreshBankTheme()
assert(plate==FS.Style.plates[GuildBankFrame] and plate:IsShown())
print("PASS: bank and guild bank fallback chrome, item preservation, combat deferral, restore and reuse")

-- A merchant transaction can only be confirmed by an actual slot read.
ResetTest()
local vendor=FS.modules.Vendor
TEST.data[1001]={quality=0,price=10}
local first=AddItem(1,1001,2)
AddItem(2,1001,3)
Open()
TEST.failSale=true
vendor:StartSelling()
assert(#TEST.actions==1 and vendor.pending)
local secret,oldSecret,getter={},issecretvalue,C_Container.GetContainerItemInfo
issecretvalue=function(v) return v==secret end
C_Container.GetContainerItemInfo=function(bag,slot)
    if bag==0 and (slot==1 or slot==3) then return secret end
    return getter(bag,slot)
end
TEST.money=TEST.money+100
assert(not vendor.pending.check() and vendor.visit.sold==0 and vendor.visit.transactions==0)
local bag,slot=vendor:FindEmptySlot()
assert(bag==0 and slot==4)
C_Container.GetContainerItemInfo,issecretvalue=getter,oldSecret
Drain()
assert(not vendor.busy and #TEST.actions==1 and TEST.bags[0][1]==first)
TEST.failSale=false
vendor:StartSelling(vendor:ReadItem(0,1))
Drain()
assert(not vendor.busy and #TEST.actions==2 and vendor.visit.sold==20 and TEST.bags[0][2])
print("PASS: unreadable merchant slots never confirm sales or accept split stacks, single sale still works")

-- Sorting small stacks first must not steal a staged sale from its reserve.
for _,keep in ipairs({2,5,8}) do
    ResetTest()
    TEST.data[1001]={quality=0,price=10}
    AddItem(1,1001,10)
    vendor:Settings().rules[1001]={junk=false,keep=keep,target=0}
    Open()
    local plan=vendor:BuildPlan()
    vendor:StartSelling(nil,nil,plan.sale)
    Drain()
    assert(#TEST.actions==1 and TEST.actions[1].count==10-keep)
    assert(vendor:CountItem(1001)==keep and vendor.visit.sold==10*(10-keep) and vendor.visit.freed==0)
end
for _,change in ipairs({"rule","reserve","protection","replacement"}) do
    ResetTest()
    TEST.data[1001]={quality=0,price=10}
    AddItem(1,1001,10)
    local db=vendor:Settings()
    db.rules[1001]={junk=false,keep=2,target=0}
    Open()
    vendor:StartSelling()
    assert(vendor.pending and TEST.bags[0][2].stackCount==8)
    if change=="rule" then db.includeGray=false
    elseif change=="reserve" then db.rules[1001].keep=3
    elseif change=="protection" then db.alwaysKeep[1001]=true
    else
        local refresh=vendor.Refresh
        vendor.Refresh=function(self,...)
            self.Refresh=refresh
            AddItem(2,1001,8)
            return refresh(self,...)
        end
    end
    Drain()
    assert(#TEST.actions==0 and vendor:CountItem(1001)==10 and not vendor.busy,change)
end
print("PASS: split sales honor the exact reserve and reject changes to rules, protection or staged stacks")

ResetTest()
local gear=FS.modules.Gear
local oldID,oldInfo=GetInventoryItemID,C_Item.GetItemInfo
GetInventoryItemID=function(_,s) return s end
for i=1,19 do TEST.data[i]={quality=1,price=10} end
gear:Refresh()
local scans,plans,lookups=0,0,0
local snapshot,build=gear.Snapshot,vendor.BuildPlan
gear.Snapshot=function(...) scans=scans+1; return snapshot(...) end
vendor.BuildPlan=function(...) plans=plans+1; return build(...) end
C_Item.GetItemInfo=function(...) lookups=lookups+1; return oldInfo(...) end
for i=1,100 do
    gear.events.scripts.OnEvent(gear.events,"GET_ITEM_INFO_RECEIVED",10000+i,true)
    vendor.events.scripts.OnEvent(vendor.events,"GET_ITEM_INFO_RECEIVED",10000+i,true)
    Drain()
end
assert(scans==0 and plans==0 and lookups==0)
gear.events.scripts.OnEvent(gear.events,"GET_ITEM_INFO_RECEIVED",1,true)
assert(scans==1 and lookups==19 and gear.data.items[1].itemLevel==1)
vendor.requestedItems={[1001]=true}
vendor.events.scripts.OnEvent(vendor.events,"GET_ITEM_INFO_RECEIVED",1001,true)
Drain()
assert(plans==1 and not vendor.requestedItems[1001])
gear.Snapshot,vendor.BuildPlan,GetInventoryItemID,C_Item.GetItemInfo=snapshot,build,oldID,oldInfo
print("PASS: unrelated catalog replies skip gear and vendor rescans, equipped and requested items still refresh")

local advisor=FS.modules.GearAdvisor
UnitClass=function() return "Mage","MAGE",8 end
FS.GearCatalog={sources={{"Boss","Dungeon","Boss",10}},items={
    [401]={1,1,{1}},[402]={1,128,{1}},[403]={61,128,{1}}}}
FS.Extensions:Data().wishlist={{item=401,instance="Dungeon",boss="Boss"}}
FS.Extensions:Data().encounterLoot={{items={[403]=true},instance="Dungeon",boss="Boss"}}
advisor.Item=function(_,id) return {link="item:"..id,location="INVTYPE_HEAD",required=1,name="Helm"} end
advisor.Score=function() return 5 end
for _,filter in ipairs({false,"dungeon"}) do
    local rows=advisor:PlannerRows(60,"",filter)
    assert(#rows==1 and rows[1].id==402)
end
print("PASS: planner excludes restricted wishlist and observed items in general and instance views")

-- The server may reply after a level change, or send a success after a failed request.
ResetTest()
local workbench=FS.modules.Workbench
local ready,reads=false,0
GetInventoryItemID=function() end
UnitLevel=function() return 60 end
FS.GearCatalog.items[402][1]=55
advisor.plannerItemCache=nil
advisor.Item=function(_,id)
    assert(id==402)
    reads=reads+1
    if not ready then return nil,true end
    return {link="item:402",location="INVTYPE_HEAD",required=55,name="Helm"}
end
local function reply(id,success)
    advisor.events.scripts.OnEvent(advisor.events,"GET_ITEM_INFO_RECEIVED",id,success)
end
workbench:Choose("Gear Planner")
Drain()
assert(workbench.plannerPending[402] and reads==1)
local levelButton=workbench.window.actionButtons[2]
levelButton:Click()
assert(workbench.plannerLevel==2 and not workbench.plannerPending[402])
ready=true
reply(402,true)
assert(not advisor.plannerRefresh and reads==1)
for i=1,4 do levelButton:Click() end
Drain()
assert(workbench.plannerLevel==6 and #workbench.rows==1 and workbench.rows[1].id==402 and reads==2)
print("PASS: a late gear reply survives a target level change without fetching hidden items")

workbench.window:Hide()
ready=false
workbench:Choose("Gear Planner",nil,"dungeon")
Drain()
assert(workbench.plannerPending[402] and reads==3)
reply(402,false)
Drain()
assert(not workbench.plannerPending[402] and #workbench.rows==0 and reads==3)
ready=true
reply(402,true)
Drain()
assert(#workbench.rows==1 and workbench.rows[1].id==402 and reads==4)
reply(402,true)
reply(404,true)
assert(not advisor.plannerRefresh and reads==4)
print("PASS: late success after failed gear data restores filtered results and ignores unrelated events")

-- Replies may arrive when the advisor or the window is inactive.
local function reopenWaiting()
    workbench.window:Hide()
    ready=false
    local before=reads
    workbench:Choose("Gear Planner")
    Drain()
    assert(workbench.plannerPending[402] and reads==before+1)
    ready=true
    return reads
end
local function checkReload(before)
    Drain()
    assert(#workbench.rows==1 and workbench.rows[1].id==402 and reads==before+1)
end
local before=reopenWaiting()
FS:SetModuleEnabled("GearAdvisor",false)
Drain()
assert(not advisor.plannerItemCache and not workbench.plannerPending)
FS:SetModuleEnabled("GearAdvisor",true)
checkReload(before)
print("PASS: re-enabling Gear Advisor refreshes an open planner after missing a reply")

before=reopenWaiting()
workbench.window:Hide()
reply(402,true)
Drain()
assert(not advisor.plannerItemCache and not advisor.plannerRefresh and reads==before)
workbench:Choose("Gear Planner")
checkReload(before)
print("PASS: closing the planner discards pending work and reopens with current item data")

before=reopenWaiting()
local oldCombat=InCombatLockdown
InCombatLockdown=function() return true end
FS:SetModuleEnabled("GearAdvisor",false)
reply(402,true)
FS:SetModuleEnabled("GearAdvisor",true)
assert(advisor.pending and reads==before)
InCombatLockdown=oldCombat
advisor.events.scripts.OnEvent(advisor.events,"PLAYER_REGEN_ENABLED")
checkReload(before)
assert(not advisor.pending)
print("PASS: toggling Gear Advisor in combat recovers missing planner data after combat")
