local P=FS.GamePanels
local v=P.views.Sockets
local function route(event)
    P.serviceEvents.scripts.OnEvent(P.serviceEvents,event)
    Drain()
end
local function fire(event,...)
    assert(v.events.events[event],event)
    v.events.scripts.OnEvent(v.events,event,...)
    Drain()
end
MerchantFrame:Hide()
ItemSocketingFrame=CreateFrame("Frame",nil,UIParent); ItemSocketingFrame:Hide()
local old={101,nil,103}
local new={}
local name="Dawnweaver Helm"
local slots=3
local kind={"Red","Blue","Yellow"}
local staged,applied=0,0
local refundable,tradeable,binding=false,false,false
local secret={}
issecretvalue=function(value) return value==secret end
local function gem(id)
    if id then return "Gem "..id,130000+id,id~=104 end
    return nil,nil,false
end
local function link(id) return id and "item:"..id end
local api={
    GetCurrUIType=function() return 0 end,
    GetSocketItemInfo=function() return name,134400,4 end,
    GetNumSockets=function() return slots end,
    GetSocketTypes=function(i) return kind[i] end,
    GetExistingSocketInfo=function(i) return gem(old[i]) end,
    GetExistingSocketLink=function(i) return link(old[i]) end,
    GetNewSocketInfo=function(i) return gem(new[i]) end,
    GetNewSocketLink=function(i) return link(new[i]) end,
    GetSocketItemRefundable=function() return refundable end,
    GetSocketItemBoundTradeable=function() return tradeable end,
    HasBoundGemProposed=function() return binding end,
    ClickSocketButton=function(i)
        staged=staged+1
        local prior=new[i]
        new[i]=TEST.cursor and TEST.cursor.itemID
        TEST.cursor=prior and {itemID=prior} or nil
    end,
    AcceptSockets=function() applied=applied+1 end,
}
C_ItemSocketInfo=api
local function open()
    ItemSocketingFrame:Show(); route("SOCKET_INFO_UPDATE")
    assert(v:IsShown() and P:HasSession("Sockets") and ItemSocketingFrame:GetAlpha()==0)
    return v.sockets
end
local function close()
    ItemSocketingFrame:Hide(); route("SOCKET_INFO_CLOSE")
end
for i=1,9 do
    TEST.data[103+i]={classID=3,name="Gem "..(103+i),quality=3,price=10}
    AddItem(i,103+i,1)
end
TEST.data[120]={classID=7,name="Linen Cloth",quality=1,price=10}; AddItem(10,120,2)
local s=open()
assert(#s.data==9 and s.state.slots[1].old.name=="Gem 101" and not s.apply:IsEnabled())
local original=s.data
fire("GET_ITEM_INFO_RECEIVED",9999)
assert(s.data==original)
s.next:Click(); assert(s.buttons[1].row.id==111)
s.search:SetText("105"); s.search.scripts.OnTextChanged(s.search); assert(s.buttons[1].row.id==105)
s.clear:Click()
s.slots[2]:Click(); assert(s.focus==2)
TEST.bags[0][1].guid="replaced"; s.buttons[1]:Click(); assert(staged==0 and not TEST.cursor)
Drain(); s.buttons[1]:Click(); Drain()
assert(staged==1 and new[2]==104 and s.apply:IsEnabled() and s.slots[2].kind:GetText():find("Different color"))
s.slots[2]:Click("RightButton"); Drain(); assert(not new[2] and not TEST.cursor and not s.apply:IsEnabled())
TEST.cursor={itemID=105}; s.slots[1].scripts.OnReceiveDrag(s.slots[1]); Drain()
assert(new[1]==105 and not TEST.cursor)
s.apply:Click(); assert(s.pending and applied==0 and s.question:GetText():find("destroys"))
s.dismiss:Click(); assert(not s.pending and applied==0)
s.apply:Click(); name="Different helm"; s.confirm:Click(); Drain(); assert(applied==0)
name="Dawnweaver Helm"; v:Render(); s.apply:Click()
old[1]=111; s.confirm:Click(); Drain(); assert(applied==0)
local guid="guid-a"
C_TooltipInfo={GetSocketedItem=function() return {guid=guid} end}
v:Render(); s.apply:Click(); guid="identical-item-other-guid"; s.confirm:Click(); Drain(); assert(applied==0)
s.apply:Click(); new[1]=109; s.confirm:Click(); Drain(); assert(applied==0)
s.apply:Click(); fire("SOCKET_INFO_UPDATE"); s.confirm:Click(); assert(applied==0 and not s.pending)
s.apply:Click(); TEST.combat=true; s.confirm:Click(); TEST.combat=false; assert(applied==0)
s.apply:Click(); s.confirm:Click(); s.confirm:Click(); assert(applied==1 and s.wait)
fire("SOCKET_INFO_ACCEPT"); assert(not s.slots[1]:IsEnabled())
fire("SOCKET_INFO_FAILURE"); assert(not s.wait and s.apply:IsEnabled())
s.apply:Click(); s.confirm:Click(); old[1]=new[1]; new[1]=nil
fire("SOCKET_INFO_SUCCESS"); assert(applied==2 and not s.wait and not s.apply:IsEnabled())
slots=1; fire("SOCKET_INFO_UPDATE"); assert(not s.slots[2]:IsShown())
local allocated=#TEST.frames
for i=1,6 do fire("SOCKET_INFO_UPDATE") end
assert(#TEST.frames==allocated)
new[1]=110; refundable=true; fire("SOCKET_INFO_UPDATE")
s.apply:Click(); assert(s.pending and s.confirm:GetText()=="Review in WoW")
s.confirm:Click(); assert(applied==2 and ItemSocketingFrame:IsShown() and ItemSocketingFrame:GetAlpha()==1 and not v:IsShown())
close()
refundable=false; tradeable=true; binding=true
s=open(); s.apply:Click(); assert(s.confirm:GetText()=="Review in WoW")
close(); s.confirm:Click(); assert(applied==2 and not s.pending and not s.state and not s.data)
tradeable=false; binding=false
s=open(); fire("SOCKET_INFO_BIND_CONFIRM"); assert(not v:IsShown() and ItemSocketingFrame:IsShown())
close()
name=secret; ItemSocketingFrame:Show(); route("SOCKET_INFO_UPDATE")
assert(not v:IsShown() and ItemSocketingFrame:GetAlpha()==1 and applied==2)
close(); name="Helmet"
api.GetExistingSocketInfo=function() return secret end
ItemSocketingFrame:Show(); route("SOCKET_INFO_UPDATE"); assert(not v:IsShown() and ItemSocketingFrame:GetAlpha()==1)
close(); C_ItemSocketInfo=nil; assert(not P:Enabled("Sockets"))
print("PASS: socket selection, stale gem guards, drag, undo, replacement review, native binding, combat, pooling and session cleanup")
