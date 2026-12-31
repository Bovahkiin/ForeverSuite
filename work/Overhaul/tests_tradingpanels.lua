local P,V,M=FS.GamePanels,FS.modules.Vendor,FS.modules.Mail
local function route(event)
    P.serviceEvents.scripts.OnEvent(P.serviceEvents,event)
    Drain()
end
local function fire(view,event,...)
    assert(view.events.events[event],event)
    view.events.scripts.OnEvent(view.events,event,...)
    Drain()
end
MerchantFrame:Hide()
local native,tab=false,false
MailFrame=CreateFrame("Frame",nil,UIParent); MailFrame:Hide()
MailFrameTab2=CreateFrame("Button",nil,MailFrame)
MailFrameTab2:SetScript("OnClick",function() tab=true end)
SendMailNameEditBox=CreateFrame("EditBox",nil,MailFrame)
SendMailSubjectEditBox=CreateFrame("EditBox",nil,MailFrame)
SendMailBodyEditBox=CreateFrame("EditBox",nil,MailFrame)
local inbox={{sender="Rae",body="Welcome",gold=99},{sender="Dawn",cod=500,item=17},{sender="Joe",item=22}}
local calls,out={},{}
GetInboxNumItems=function() return #inbox end
GetInboxHeaderInfo=function(i)
    local r=inbox[i]
    if r then return nil,nil,r.sender,"Letter",r.gold or 0,r.cod or 0,1.8,r.item and 1,true,false,false,true,r.gm end
end
GetInboxText=function(i) return inbox[i].body end
InboxItemCanDelete=function(i) return not inbox[i].item end
GetInboxItemLink=function(i,j) if j==4 and inbox[i].item then return "item:"..inbox[i].item end end
GetInboxItem=function(i,j) if GetInboxItemLink(i,j) then return "Parcel",inbox[i].item,134400,1 end end
TakeInboxMoney=function(i) calls[#calls+1]="gold"; inbox[i].gold=0 end
TakeInboxItem=function(i,j) assert(j==4); calls[#calls+1]="take"; inbox[i].item=nil; inbox[i].cod=nil end
ReturnInboxItem=function(i) calls[#calls+1]="return"..i end
DeleteInboxItem=function(i) calls[#calls+1]="delete"..i end
GetSendMailItem=function(i) local a=out[i]; if a then return "Box",a.itemID,134400,a.stackCount end end
GetSendMailItemLink=function(i) if out[i] then return out[i].hyperlink end end
GetSendMailPrice=function() return 30 end
GetSendMailMoney=function() return 0 end
GetSendMailCOD=function() return 0 end
ClickSendMailItemButton=function(i,take)
    if take then TEST.bags[0][1]=out[i]; out[i]=nil
    else out[i]=assert(TEST.cursor); TEST.cursor=nil end
end
ClearSendMail=function() out={} end
SendMail=function(name,subject,body) calls[#calls+1]=name..subject..body end
M:Event("MAIL_SHOW"); MailFrame:Show(); route("MAIL_SHOW")
local v=P.views.Mailbox
assert(P.active==v and MailFrame:GetAlpha()==0)
local s=v.mailbox
assert(not s.selected and #s.data==3)
s.buttons[1]:Click(); assert(s.text:GetText()=="Welcome" and not s.remove:IsEnabled())
s.gold:Click(); s.gold:Click(); assert(#calls==1 and calls[1]=="gold")
fire(v,"MAIL_SUCCESS")
s.buttons[1]:Click(); s.remove:Click(); assert(s.pending)
inbox[1].body="Changed"; s.confirm:Click(); assert(#calls==1)
s.buttons[1]:Click(); s.remove:Click(); s.confirm:Click(); assert(calls[2]=="delete1")
fire(v,"MAIL_SUCCESS")
s.buttons[2]:Click(); s.incoming[4]:Click(); assert(s.pending and #calls==2)
inbox[2].cod=900; s.confirm:Click(); assert(#calls==2)
v:Render(); s.buttons[2]:Click(); s.incoming[4]:Click(); s.confirm:Click(); assert(calls[3]=="take")
fire(v,"MAIL_SUCCESS")
s.buttons[3]:Click(); s.remove:Click(); s.confirm:Click(); assert(calls[4]=="return3")
fire(v,"MAIL_SUCCESS")
TEST.data[50]={quality=1,price=6}; AddItem(1,50,3)
s.buttons[1]:Click(); s.reply:Click()
assert(s.recipient:GetText()=="Rae" and s.key=="send"); s.body:SetText("Hi")
s.buttons[1]:Click(); Drain(); assert(out[1] and s.outgoing[1].amount==3)
s.outgoing[1]:Click(); Drain(); assert(not out[1])
s.buttons[1]:Click(); Drain()
s.send:Click(); assert(s.pending); out[1].stackCount=1; s.confirm:Click(); assert(#calls==4)
fire(v,"MAIL_SEND_INFO_UPDATE")
s.send:Click(); s.confirm:Click(); assert(calls[5]=="RaeRe: LetterHi")
fire(v,"MAIL_FAILED"); assert(s.body:GetText()=="Hi")
s.send:Click(); s.confirm:Click(); fire(v,"MAIL_SEND_SUCCESS"); assert(s.body:GetText()=="" and #calls==6)
s.recipient:SetText("Alt"); s.subject:SetText("Delivery"); s.body:SetText("Hi again")
s.payment:Click(); native=MailFrame:IsShown() and MailFrame:GetAlpha()==1 and not v:IsShown()
assert(native and tab and SendMailNameEditBox:GetText()=="Alt" and SendMailBodyEditBox:GetText()=="Hi again")
assert(s.buttons[1].title:GetText()=="" and not s.incoming[4].link and not s.outgoing[1].link)
M:ShowWindow(); M.selected=M.rows[1]
assert(M.window.cells[1].row and M.window.cells[1]:GetText()~="")
M:Event("MAIL_CLOSED"); MailFrame:Hide(); route("MAIL_CLOSED")
assert(not next(M.rows) and not M.selected and not M.window.cells[1].row and M.window.cells[1]:GetText()=="")
print("PASS: closing mail clears sender, subject and attachment references from pooled controls")
FS.db.bags.openAtMerchant=false; V:Settings().mode="manual"; V:Settings().moneyReserve=0
TEST.data[71]={quality=0,price=25}; TEST.data[72]={quality=4,price=45}
TEST.merchant={{id=71,price=100,bundle=5,stock=20},{id=72,price=130,extended=true}}
TEST.repair=500
MerchantFrame:Show(); V:OpenMerchant(); route("MERCHANT_SHOW")
local shop=P.views.Merchant; assert(P.active==shop)
local st=shop.merchant
st.buttons[1]:Click(); st.plus:Click(); st.action:Click(); assert(st.pending)
TEST.merchant[1].price=400; st.confirm:Click(); assert(#TEST.actions==0); Drain()
st.buttons[1]:Click(); st.plus:Click(); st.action:Click(); st.confirm:Click(); st.confirm:Click(); Drain()
assert(#TEST.actions==1 and TEST.actions[1].count==10 and V:CountItem(71)==10 and not V.busy)
st.repair:Click(); TEST.repair=600; st.confirm:Click(); Drain(); assert(TEST.repair==600)
st.repair:Click(); st.confirm:Click(); Drain(); assert(TEST.repair==0)
AddItem(3,72,1); shop:Select("sell")
st.buttons[1]:Click(); assert(not st.action:IsEnabled())
st.buttons[2]:Click(); st.max:Click(); st.action:Click(); assert(st.pending)
TEST.bags[0][1].guid="updated"; st.confirm:Click(); Drain(); assert(V:CountItem(71)==10)
st.buttons[2]:Click(); st.max:Click(); st.action:Click(); st.confirm:Click(); Drain(); assert(V:CountItem(71)==0)
shop:Select("back"); st.buttons[1]:Click(); st.action:Click(); st.confirm:Click(); Drain()
assert(V:CountItem(71)==10)
shop:Select("buy"); st.buttons[1]:Click(); st.action:Click()
local n=#TEST.actions
TEST.combat=true; st.confirm:Click(); TEST.combat=false; assert(#TEST.actions==n)
local allocated=#TEST.frames
for i=1,4 do shop:Select("sell"); shop:Select("buy") end
assert(#TEST.frames==allocated)
st.buttons[2]:Click(); st.action:Click(); assert(not shop:IsShown() and MerchantFrame:IsShown() and #TEST.actions==n)
V:CloseMerchant(); MerchantFrame:Hide(); route("MERCHANT_CLOSED")
print("PASS: mail, C.O.D., drafts, attachment reuse, protected payments, stock, price changes, quantities, sell safeguards, repair and buyback")

-- A second message changing while a take action is in flight cannot
-- authorize a duplicate request. Identical deliveries remain collectible.
local updates,lookups,requests=0,0,0
local amount={1000,1000}
GetTime=function() return TEST.now end
GetInboxNumItems=function() return 100 end
GetInboxHeaderInfo=function(i)
    local title=i>98 and "Invoice" or "Notice "..updates
    return nil,nil,"Test sender",title,amount[i-98] or 0,0,1.8,1,true,false,false,true,false
end
TakeInboxMoney=function(i)
    requests=requests+1
    assert(i==101-requests)
end
GetInboxItemLink=function(i,j) lookups=lookups+1; if j==16 then return "item:500" end end
M:Event("MAIL_SHOW"); M:Data().collectItems=false; M:Collect(true)
updates=1; M:Step()
assert(requests==1 and lookups==0 and M.waiting)
amount[2]=0; M:Step(); assert(requests==2 and M.waiting)
amount[1]=0; Drain()
assert(not M.collecting and requests==2 and lookups==0)
M:Event("MAIL_CLOSED")
print("PASS: mass mail collection waits for the intended delivery without polling unrelated attachment links")
