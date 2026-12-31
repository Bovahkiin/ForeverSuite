local K=FS.modules.Bank
MerchantFrame:Hide()
Enum={BankType={Character=0,Account=1},BagIndex={Characterbanktab=-5,Accountbanktab=-6,
    CharacterBankTab_1=6,CharacterBankTab_2=7,AccountBankTab_1=15,AccountBankTab_2=16}}
local physical,permitted=true,true
local tabs={[0]={{ID=6},{ID=7,bankType=0}},[1]={{ID=15},{ID=16,bankType=1}}}
C_Bank={ShouldUsePlayerBagsInBank=function() return physical end,
    FetchPurchasedBankTabData=function(t) return tabs[t] end}
function C_Item.GetItemInfoInstant(id) return id,nil,nil,id==333 and "INVTYPE_HEAD" or "INVTYPE_BAG" end
TEST.bagSizes={[7]=0,[16]=0}
TEST.bags={[-5]={},[-6]={},[7]={},[16]={}}
local refreshes,actions=0,0
local old=C_Container.PickupContainerItem
function C_Container.PickupContainerItem(container,slot)
    actions=actions+1
    assert(slot==2 and container==(K:Data().account and -6 or -5))
    old(container,slot)
end
function K:IsCustomOpen() return permitted and not TEST.combat end
function K:Render() self:UpdateBagSlot() end
function K:QueueBankRefresh(moved) if moved then refreshes=refreshes+1 end end
K.session=1; K.activeBag=7
K.bagUsage={[6]={bag=6,ordinal=1,capacity=32},[7]={bag=7,ordinal=2,capacity=0},
    [16]={bag=16,ordinal=2,capacity=0}}
local host=CreateFrame("Frame",nil,UIParent); host:SetSize(138,30)
K:CreateBagSlot(host); K:UpdateBagSlot()
local slot=K.bagSlot
assert(host:IsShown() and slot:IsEnabled())
K.activeBag=6; K:UpdateBagSlot(); assert(not host:IsShown())
K.activeBag=nil; K:UpdateBagSlot(); assert(not host:IsShown())
physical=false; K.activeBag=7; K:UpdateBagSlot(); assert(not host:IsShown())
physical=true; K:UpdateBagSlot()
local function drop() slot:GetScript("OnReceiveDrag")(slot) end
slot:Click(); drop(); assert(actions==0)
TEST.cursor={itemID=333}; drop(); assert(TEST.cursor.itemID==333 and actions==0)
local first={itemID=111,guid="bag-1",iconFileID=1234}
local second={itemID=222,guid="bag-2",iconFileID=4444}
TEST.cursor=first
K.session=2; drop(); assert(actions==0)
tabs[0][2].ID=8; drop(); assert(actions==0)
tabs[0][2].ID=7
K.tabDialog={action="edit"}; drop(); K.tabDialog=nil
K.money={action="deposit"}; drop(); K.money=nil
TEST.combat=true; drop(); TEST.combat=false
assert(actions==0 and TEST.cursor==first)
drop(); assert(actions==1 and refreshes==1 and TEST.bags[-5][2]==first and not TEST.cursor)
TEST.bagSizes[7]=12; K.bagUsage[7].capacity=12; K:UpdateBagSlot()
assert(slot.row.id==111 and slot.icon:GetTexture()==1234)
TEST.bags[7][1]={itemID=888}; slot:Click()
assert(not TEST.cursor and actions==1)
TEST.bags[7][1]=nil
first.isLocked=true; slot:Click(); assert(actions==1)
first.isLocked=false
function C_Item.DoesItemExist(loc) return TEST.bags[loc.bag][loc.slot]~=nil end
function C_Item.GetItemID(loc) return TEST.bags[loc.bag][loc.slot].itemID end
function C_Item.IsLocked(loc) return TEST.bags[loc.bag][loc.slot].isLocked end
K:UpdateBagSlot()
first.guid="another"; slot:Click(); assert(actions==1)
TEST.cursor=second; drop()
assert(TEST.cursor==first and TEST.bags[-5][2]==second and actions==2)
K:Data().account=true; K.activeBag=16; K:UpdateBagSlot()
assert(slot.row.container==-6 and not slot.row.id)
drop(); assert(actions==3 and not TEST.cursor and TEST.bags[-6][2]==first)
TEST.bagSizes[16]=12; K.bagUsage[16].capacity=12; K:UpdateBagSlot()
permitted=false; slot:Click(); permitted=true
assert(actions==3)
slot:GetScript("OnDragStart")(slot)
assert(actions==4 and refreshes==4 and TEST.cursor==first and not TEST.bags[-6][2])
assert(TEST.bags[-5][2]==second)
K.activeBag=nil; K:UpdateBagSlot(); assert(not host:IsShown() and not slot.row)
print("PASS: physical bank bags, first tab guard, empty slot, swap, drag, account isolation, stale data and combat")
