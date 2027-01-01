local B,V=FS.modules.Bags,FS.modules.Vendor
TEST.bagSizes={}
for bag=0,4 do
    TEST.bagSizes[bag]=16
    TEST.bags[bag]={}
    for slot=1,12 do
        local id=1000+bag*16+slot
        TEST.data[id]={name="Copper "..id,quality=1}
        TEST.bags[bag][slot]=AddItem(99,id,2)
        TEST.bags[0][99]=nil
    end
end
local plans,slots,lookups=0,0,0
local build,getSlot,getInfo=V.BuildPlan,C_Container.GetContainerItemInfo,C_Item.GetItemInfo
V.BuildPlan=function(...) plans=plans+1; return build(...) end
C_Container.GetContainerItemInfo=function(...) slots=slots+1; return getSlot(...) end
C_Item.GetItemInfo=function(...) lookups=lookups+1; return getInfo(...) end
local function search(text)
    local box=B.window.search
    box:SetText(text)
    box:GetScript("OnTextChanged")(box,true)
end
local function event(name,id)
    assert(B.events.events[name])
    B.events:GetScript("OnEvent")(B.events,name,id,true)
end
B:ShowWindow()
Drain()
assert(#B.view.rows==60 and B.view.free==20 and B.view.capacity==80)
plans,slots,lookups=0,0,0
for _,q in ipairs({"c","co","cop","copp","coppe","copper"}) do search(q) end
assert(plans==0 and lookups==0 and slots<=120 and #B.view.rows==60)
B.window.organize:Click()
B:SelectView("categories","All")
B.window:GetScript("OnMouseWheel")(B.window,-1)
assert(plans==0 and lookups==0)
local function result()
    local rows={}
    for i,r in ipairs(B.view.rows) do
        rows[i]=table.concat({r.id or "-",r.bag,r.slot,r.count or "-",r.sellCount or "-",r.reason or "-"},":")
    end
    return table.concat(rows,",").."/"..B.view.free.."/"..B.view.unknown
end
for _,q in ipairs({"copper 10","copper 102","iron","#1001",""}) do
    search(q)
    local cached=result()
    B:Refresh()
    assert(result()==cached,q)
end
print("PASS: six search keystrokes, sorting, categories and paging reuse a display plan with identical rows")

local function changed()
    local before=plans
    search("#1001")
    assert(plans==before+1)
    return B.view.plan.bySlot["0:1"]
end
local first=TEST.bags[0][1]
plans=0
event("GET_ITEM_INFO_RECEIVED",999999)
event("ITEM_DATA_LOAD_RESULT",999999)
search("#1001")
assert(plans==0)
event("GET_ITEM_INFO_RECEIVED",1001)
event("ITEM_DATA_LOAD_RESULT",1001)
assert(plans==0)
changed()
event("ITEM_DATA_LOAD_RESULT",1001)
changed()
first.isLocked=true
event("ITEM_LOCK_CHANGED",0)
assert(changed().locked)
first.isLocked=false
event("ITEM_LOCK_CHANGED",0)
assert(not changed().locked)
first.stackCount=7
event("BAG_UPDATE",0)
assert(changed().count==7)
first.stackCount=8
event("BAG_UPDATE_DELAYED")
assert(B.view.plan.totals[1001]==8)
local db=V:Settings()
db.rules[1001]={keep=1,target=0,junk=true}
assert(changed().sellCount==7)
db.rules[1001].target=5
assert(changed().sellCount==3)
db.rules[1001].keep=6
assert(changed().sellCount==2)
db.alwaysKeep[1001]=true
assert(changed().sellCount==0)
db.alwaysKeep[1001]=nil
assert(changed().sellCount==2)
local profile={}
for key,value in pairs(FS.db) do profile[key]=value end
FS.db=profile
changed()
local protected=true
V:RegisterProtectionProvider("test",function() if protected then return "Hold" end end)
assert(changed().sellCount==0)
protected=false
assert(changed().sellCount==2)
V:UnregisterProtectionProvider("test")
Drain()
TEST.data[1001].pending=true
event("BAG_UPDATE",0)
assert(changed().pending)
TEST.data[1001].pending=false
assert(not changed().pending)
B.window:Hide()
assert(not B.view and not B.events.events.ITEM_LOCK_CHANGED and not B.events.events.ITEM_DATA_LOAD_RESULT)
print("PASS: bag snapshots expire on locks, inventory, data, profile, rule, reserve and provider changes")

ResetTest()
TEST.data[1001]={quality=0,price=10}
local item=AddItem(1,1001,3)
B:ShowWindow()
search("#1001")
local row=B.view.rows[1]
assert(row.sellCount==3)
Open()
B:ShowWindow()
-- Protection changes after selection, while an old row still says sell.
V:Settings().alwaysKeep[1001]=true
B:Action("sell",row)
Drain()
assert(#TEST.actions==0 and TEST.bags[0][1]==item)
V:Settings().alwaysKeep[1001]=nil
local before=plans
search("#1001"); search("")
assert(plans==before+2)
item.isLocked=true
B:Action("sell",row)
Drain()
assert(#TEST.actions==0 and TEST.bags[0][1]==item)
item.isLocked=false
B:Action("sell",row)
Drain()
assert(#TEST.actions==1 and TEST.actions[1].count==3)
print("PASS: merchant actions never sell from a displayed plan and still allow a verified sale")
