local K,V=FS.modules.Bank,FS.modules.Vendor
MerchantFrame:Hide()
TEST.bagSizes={[0]=2,[-1]=2,[6]=1,[11]=1}
TEST.data[101]={maxStack=20}; TEST.data[102]={maxStack=1}
TEST.bags={[0]={},[-1]={},[6]={},[11]={}}
-- Both custom windows, stock cursor bindings and no unintended item use.
BankFrame=CreateFrame("Frame",nil,UIParent); BankFrame:SetSize(500,500)
do
    local first=AddItem(1,101,6)
    K:Event("BANKFRAME_OPENED")
    assert(K:IsCustomOpen())
    for _,c in ipairs(FS.modules.Bags.window.cells) do
        if c.row and c.row.id==101 then
            c.scripts.PreClick(c,"RightButton",false)
            assert(not c:GetAttribute("type2"))
            c.scripts.OnClick(c,"RightButton",false)
            break
        end
    end
    assert(TEST.bags[-1][1]==first and not TEST.bags[0][1] and not TEST.cursor)
    Drain()
    for _,c in ipairs(K.window.grid) do
        if c.row and c.row.id==101 then c.scripts.OnClick(c,"RightButton"); break end
    end
    assert(TEST.bags[0][1]==first and not TEST.bags[-1][1] and not TEST.cursor)
    Drain()
    K:Event("BANKFRAME_CLOSED")
    assert(not K:IsCustomOpen())
end
print("PASS: live bank and bag cells deposit and withdraw without activating items")

K.open=true; K.guildOpen=false; K.activeBag=nil; K:Data().account=false
local available,partial,refreshes,renders=true,false,0,0
function K:IsCustomOpen() return available end
function K:BagIDs() return self:Data().account and {11} or {-1,6},partial end
function K:QueueBankRefresh() refreshes=refreshes+1 end
function K:Render() renders=renders+1 end
local function read(bag,slot) return V:ReadItem(bag,slot,true) end
local function empty(bag,slot) return {bag=bag,slot=slot,empty=true} end
local api=C_Container
local pickup=api.PickupContainerItem
local attempts=0
api.PickupContainerItem=function(bag,slot)
    attempts=attempts+1
    local old=TEST.bags[bag][slot]
    if old and TEST.cursor and TEST.cursor.itemID==old.itemID then
        local n=old.stackCount+TEST.cursor.stackCount
        assert(n<=TEST.data[old.itemID].maxStack)
        old.stackCount=n; TEST.cursor=nil
    else pickup(bag,slot) end
end
api.UseContainerItem=function() error("Unexpected item use") end
local first=AddItem(1,101,6)
local row=read(0,1)
K.activeBag=6
assert(K:Transfer(row,false) and TEST.bags[6][1]==first and not TEST.bags[-1][1] and not TEST.cursor)
assert(not K:Transfer(row,false))
assert(K:Transfer(read(6,1),true) and TEST.bags[0][1]==first and not TEST.cursor)
assert(refreshes==2 and renders==1)
K.activeBag=nil
local second=AddItem(2,101,15)
TEST.bags[6][1]=second; TEST.bags[0][2]=nil
assert(K:Transfer(read(0,1),false))
assert(TEST.bags[-1][1]==first and second.stackCount==15)
local carried=AddItem(1,101,4)
assert(K:Transfer(read(0,1),false))
assert(first.stackCount==10 and not TEST.bags[0][1])
assert(K:Transfer(read(-1,1),true) and TEST.bags[0][1]==first)
local old=read(0,1); local before=attempts
first.isLocked=true; assert(not K:Transfer(old,false)); first.isLocked=false
first.stackCount=7; assert(not K:Transfer(old,false)); first.stackCount=10
first.guid="another"; assert(not K:Transfer(old,false)); first.guid=old.guid
K.guildOpen=true; assert(not K:Transfer(old,false)); K.guildOpen=false
K.open=false; assert(not K:Transfer(old,false)); K.open=true
TEST.combat=true; assert(not K:Transfer(old,false)); TEST.combat=false
TEST.targeting=true; assert(not K:Transfer(old,false)); TEST.targeting=false
TEST.cursor=carried; assert(not K:Transfer(old,false) and TEST.cursor==carried); TEST.cursor=nil
available=false; assert(not K:Transfer(old,false)); available=true
partial=true; assert(not K:Transfer(old,false)); partial=false
K.activeBag=9; assert(not K:Transfer(old,false)); K.activeBag=nil
assert(not K:Transfer(old,true) and not K:Transfer(read(6,1),false))
assert(before==attempts and TEST.bags[0][1]==first)
-- A selected bank tab with no room must not redirect to another tab.
K.activeBag=6
assert(not K:Transfer(old,false) and attempts==before)
TEST.bags[6][1]=nil
local free=api.GetContainerNumFreeSlots
api.GetContainerNumFreeSlots=function(bag) if bag==6 then return 1,8 end return free(bag) end
C_Item.GetItemFamily=function() return 2 end
bit={band=function(a,b) return a==b and a or 0 end}
assert(not K:Transfer(old,false) and attempts==before)
C_Item.GetItemFamily=function() return 8 end
assert(K:Transfer(old,false) and TEST.bags[6][1]==first)
assert(K:Pickup(read(6,1),false) and TEST.cursor==first)
assert(not K:Pickup(empty(-1,1),true) and TEST.cursor==first)
assert(K:Pickup(empty(6,1),true) and not TEST.cursor)
assert(K:Transfer(read(6,1),true))
K.activeBag=nil
-- The destination changed while an item was on the cursor. Roll it back.
local actual=api.PickupContainerItem
api.PickupContainerItem=function(bag,slot)
    actual(bag,slot)
    if bag==0 and TEST.cursor then TEST.bags[-1][1]=second end
end
assert(not K:Transfer(old,false))
assert(TEST.bags[0][1]==first and not TEST.cursor and TEST.bags[-1][1]==second)
api.PickupContainerItem=actual
TEST.bags[-1][1]=nil
K:Data().account=true
first.isBound=true
assert(not K:Transfer(old,false))
first.isBound=false
assert(K:Transfer(old,false) and TEST.bags[11][1]==first)
local button={row=read(11,1)}
local owner
StackSplitFrame={OpenStackSplitFrame=function(_,count,cell) assert(count==10); owner=cell end}
assert(K:SplitStack(button.row,button))
K.open=false; assert(not owner:SplitStack(3) and not TEST.cursor); K.open=true
local selected=button.row
button.row=nil; assert(not owner:SplitStack(3) and not TEST.cursor)
button.row=selected; assert(not owner.SplitStack({row=selected},3) and not TEST.cursor)
assert(K:SplitStack(button.row,button))
assert(owner:SplitStack(3) and TEST.cursor.stackCount==3 and first.stackCount==7)
assert(not K:Transfer(button.row,true))
ClearCursor()
assert(first.stackCount==10 and K:Transfer(read(11,1),true) and not TEST.cursor)
print("PASS: verified bank deposits, withdrawals, merges, bag family, stale cells, rollback, account and split actions")

-- A single click reserves each bank slot until the next live bank update.
K:Data().account=false; K.activeBag=6
TEST.bagSizes={[0]=4,[-1]=1,[6]=2}
TEST.bags={[0]={},[-1]={},[6]={}}
TEST.data[101].classID=7
local ore1,ore2,ore3=AddItem(1,101,2),AddItem(2,101,3),AddItem(3,101,5)
local B=FS.modules.Bags
TEST.targeting=true; assert(B:DepositMaterials()==0); TEST.targeting=false
assert(TEST.bags[0][1]==ore1 and not TEST.cursor)
local targetSlots={}
api.GetContainerNumFreeSlots=free
api.PickupContainerItem=function(bag,slot)
    if bag==6 then
        assert(TEST.cursor)
        targetSlots[#targetSlots+1]=slot
        TEST.cursor=nil -- the server reports both destinations empty for now
    else pickup(bag,slot) end
end
assert(B:DepositMaterials()==2 and targetSlots[1]==1 and targetSlots[2]==2)
assert(not TEST.cursor and TEST.bags[0][3]==ore3 and not TEST.bags[-1][1])
api.PickupContainerItem=function(bag,slot)
    pickup(bag,slot)
    if bag==0 and TEST.cursor then K.activeBag=nil end
end
assert(B:DepositMaterials()==0 and not TEST.cursor and TEST.bags[0][3]==ore3 and not TEST.bags[-1][1])
api.PickupContainerItem=pickup; K.activeBag=6
local unknown={}
local secret=issecretvalue
issecretvalue=function(v) return v==unknown end
local getter=api.GetContainerItemInfo
api.GetContainerItemInfo=function(bag,slot)
    if bag==6 and slot==1 then return unknown end
    return getter(bag,slot)
end
local item,restricted=V:ReadItem(6,1,true)
assert(not item and restricted)
assert(B:DepositMaterials()==1 and TEST.bags[6][2]==ore3 and not TEST.cursor)
issecretvalue=secret; api.GetContainerItemInfo=getter
assert(ore2.stackCount==3)
print("PASS: bulk personal deposits, selected tab, delayed slots, restricted reads and action cancellation")
