local G,V=FS.GuildBank,FS.modules.Vendor
local saved={tab=G.tab,ready=G.Ready,permissions=G.Permissions,read=G.ReadSlot,refresh=G.QueueRefresh,message=G.Message}
local prevTab,prevAuto,prevPickup,prevSplit,prevFrame=GetCurrentGuildBankTab,AutoStoreGuildBankItem,PickupGuildBankItem,SplitGuildBankItem,StackSplitFrame
local active,ready,refreshes,requests=1,true,0,0
local permissions={view=true,deposit=true,withdraw=true,remaining=-1}
local slots={}
G.tab=active
function G:Ready() return ready and not InCombatLockdown() end
function G:Permissions(tab) assert(tab==active); return permissions end
function G:Message(text) assert(type(text)=="string" and text~="") end
function G:QueueRefresh(bags) assert(bags); refreshes=refreshes+1 end
function G:ReadSlot(tab,slot)
    assert(tab==active and slot>=1 and slot<=98)
    local stack=slots[slot]
    if not stack then return {tab=tab,slot=slot,empty=true} end
    return {tab=tab,slot=slot,id=stack.itemID,count=stack.stackCount,link=stack.hyperlink,locked=stack.isLocked}
end
function GetCurrentGuildBankTab() return active end
local function cell(slot) return G:ReadSlot(1,slot) end
function PickupGuildBankItem(tab,slot)
    requests=requests+1
    assert(tab==active)
    local stack=slots[slot]
    if TEST.cursor and stack then
        assert(TEST.cursor.itemID==stack.itemID)
        stack.stackCount=stack.stackCount+TEST.cursor.stackCount
        TEST.cursor=nil
    else
        slots[slot],TEST.cursor=TEST.cursor,stack
    end
end
function AutoStoreGuildBankItem(tab,slot)
    requests=requests+1
    assert(tab==active and not TEST.cursor)
    local stack=slots[slot]
    stack.isLocked=true
    After(0.1,function()
        assert(slots[slot]==stack and not TEST.bags[0][1])
        TEST.bags[0][1]=stack; slots[slot]=nil; stack.isLocked=false
    end)
end
MerchantFrame:Hide()
TEST.data[101]={name="Ore",quality=1,maxStack=20,classID=7}
TEST.data[102]={name="Blade",quality=3,maxStack=1,classID=2,equippable=true}
local ore=AddItem(1,101,6)
local blade=AddItem(2,102,1)
local bag=V:ReadItem(0,1,true)
local previousMoney=G.money
G.money={action="withdraw"}
assert(not G:CanDeposit() and not G:Transfer(bag,false) and not TEST.cursor)
G.money=previousMoney
permissions.deposit=false
assert(not G:Transfer(bag,false))
permissions.deposit=true
local mode=G.mode
G.mode="log"; assert(not G:Transfer(bag,false)); G.mode="items"
TEST.combat=true; assert(not G:Transfer(bag,false)); TEST.combat=false
TEST.targeting=true; assert(not G:Transfer(bag,false)); TEST.targeting=false
active=2; assert(not G:Transfer(bag,false)); active=1
ready=false; assert(not G:Transfer(bag,false)); ready=true
local isBound=C_Item.IsBound
C_Item.IsBound=function(location) return location.slot==1 end
assert(not G:Transfer(bag,false)); C_Item.IsBound=isBound
ore.isBound=true; assert(not G:Transfer(bag,false)); ore.isBound=false
ore.quest=true; assert(not G:Transfer(bag,false)); ore.quest=false
ore.isLocked=true; assert(not G:Transfer(bag,false)); ore.isLocked=false
ore.stackCount=7; assert(not G:Transfer(bag,false)); ore.stackCount=6
local guid=ore.guid
ore.guid="changed"; assert(not G:Transfer(bag,false)); ore.guid=guid
TEST.cursor=blade; assert(not G:Transfer(bag,false) and TEST.cursor==blade); TEST.cursor=nil
for i=1,98 do slots[i]=blade end
assert(not G:Transfer(bag,false) and TEST.bags[0][1]==ore and not TEST.cursor)
slots={}
assert(requests==0 and refreshes==0)
-- Prefer a compatible partial stack even if an empty slot comes first.
slots[98]={itemID=101,stackCount=11,hyperlink="item:101"}
assert(G:Transfer(bag,false) and slots[98].stackCount==17 and not slots[1] and not TEST.cursor)
local row=cell(98)
permissions.remaining=0
assert(not G:Transfer(row,true) and not G:Pickup(row,false) and not G:SplitStack(row,{}))
permissions.remaining=2; permissions.withdraw=false
assert(not G:Transfer(row,true) and not G:Pickup(row))
permissions.withdraw=true; permissions.view=false
assert(not G:Transfer(row,true))
permissions.view=true
slots[98].stackCount=16; assert(not G:Transfer(row,true)); slots[98].stackCount=17
assert(requests==1 and refreshes==1)
assert(G:Pickup(row,false) and TEST.cursor)
permissions.deposit=false; assert(not G:Pickup(cell(5),true) and TEST.cursor)
permissions.deposit=true
slots[4]=blade
assert(not G:Pickup(cell(4),true) and TEST.cursor and slots[4]==blade)
assert(G:Pickup(cell(5)) and slots[5].stackCount==17 and not TEST.cursor)
assert(not G:Pickup(cell(4),true))
assert(G:Transfer(cell(5),true) and not TEST.bags[0][1] and slots[5].isLocked)
assert(not G:Transfer(cell(5),true) and requests==4 and refreshes==4)
Drain()
assert(TEST.bags[0][1].stackCount==17 and not slots[5] and requests==4)
-- Revalidate a recycled button, changed tab and withdrawn permissions.
assert(G:Transfer(V:ReadItem(0,1,true),false) and slots[1].stackCount==17)
local button={row=cell(1)}
StackSplitFrame={OpenStackSplitFrame=function(_,count,owner) assert(owner==button and count==17) end}
function SplitGuildBankItem(tab,slot,n)
    assert(tab==1 and slot==1 and n==5)
    slots[1].stackCount=slots[1].stackCount-n
    TEST.cursor={itemID=101,hyperlink="item:101",stackCount=n}
end
assert(G:SplitStack(button.row,button))
local session=G.session
G.session=(session or 0)+1; assert(not button:SplitStack(5)); G.session=session
button.row=nil; assert(not button:SplitStack(5))
button.row=cell(2); assert(not button:SplitStack(5)); button.row=cell(1)
permissions.remaining=0; assert(not button:SplitStack(5)); permissions.remaining=-1
G.tab=2; assert(not button:SplitStack(5)); G.tab=1
slots[1].isLocked=true; assert(not button:SplitStack(5)); slots[1].isLocked=false
assert(not button:SplitStack(17) and not button:SplitStack(0) and not TEST.cursor)
assert(button:SplitStack(5) and TEST.cursor.stackCount==5 and slots[1].stackCount==12)
assert(G:Pickup(cell(2),true) and not TEST.cursor and slots[2].stackCount==5)
-- If the bank target changes during pickup, do not replace the new occupant.
local pickup=C_Container.PickupContainerItem
function C_Container.PickupContainerItem(bagID,slot)
    pickup(bagID,slot)
    slots[3]=ore
end
assert(not G:Transfer(V:ReadItem(0,2,true),false) and TEST.bags[0][2]==blade and not TEST.cursor and slots[3]==ore)
assert(#TEST.actions==0 and not TEST.equippedItem)
C_Container.PickupContainerItem=pickup
-- Server data can still show the previous slot as empty during bulk deposits.
local batch,targets={},{}
local stored=PickupGuildBankItem
function PickupGuildBankItem(tab,slot)
    assert(tab==1 and TEST.cursor)
    targets[#targets+1]=slot
    TEST.cursor=nil
end
slots={}
AddItem(3,101,2); AddItem(4,101,3)
assert(G:Transfer(V:ReadItem(0,3),false,batch))
assert(G:Transfer(V:ReadItem(0,4),false,batch))
assert(targets[1]==1 and targets[2]==2 and not slots[1])
PickupGuildBankItem=stored
local item=AddItem(5,101,3)
PickupGuildBankItem=function() end
assert(not G:Transfer(V:ReadItem(0,5,true),false) and TEST.cursor==item)
PickupGuildBankItem=stored
GetCurrentGuildBankTab,AutoStoreGuildBankItem,PickupGuildBankItem,SplitGuildBankItem,StackSplitFrame=prevTab,prevAuto,prevPickup,prevSplit,prevFrame
G.tab,G.Ready,G.Permissions,G.ReadSlot,G.QueueRefresh,G.Message=saved.tab,saved.ready,saved.permissions,saved.read,saved.refresh,saved.message
G.mode=mode
print("PASS: guild deposits, asynchronous withdrawals, drag/drop, stack splitting, permissions and stale rows")
