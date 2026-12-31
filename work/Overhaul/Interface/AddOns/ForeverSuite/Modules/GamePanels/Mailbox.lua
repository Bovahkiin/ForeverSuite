local _,FS=...
local P,T,H=FS.GamePanels,FS.Tools,FS.HUD
local B,V,M=FS.modules.Bags,FS.modules.Vendor,FS.modules.Mail
local lower=_G.strlower or string.lower
local pages={{key="inbox",title="Inbox",icon="Mail"},{key="send",title="Write mail",icon="Chat"}}
local changed="Mail changed. Select the message again."
local function valid(n) return T:Number(n) and n>=0 and n%1==0 end
local function request(fn,...)
    if type(fn)~="function" then return false end
    local ok,result=pcall(fn,...)
    return ok and H:Safe(result) and result~=false
end
local function panel(host,x,y,w,h)
    local f=CreateFrame("Frame",nil,host,"BackdropTemplate")
    f:SetPoint("TOPLEFT",x,-y); f:SetSize(w,h)
    B:StorageSkin(f,"panel")
    return f
end

-- A common picker for stock, bag stacks and mail. Page or filter changes
-- only repaint seven buttons and never issue a transaction.
function P:TradeList(v,choose)
    local h=v.host
    local s={v=v,buttons={},number=1}
    s.detail=panel(h,390,12,478,406)
    s.notice=P:Label(h,"",16,437,848,13,15,true)
    s.notice:SetTextColor(unpack(FS.Themes:Palette().secondary))
    s.search=T:Edit(h,12,-12,278); T:SearchField(s.search)
    s.clear=P:Button(h,"Clear",298,12,80,function()
        s.search:SetText(""); s.search:ClearFocus(); s.number=1; s:list()
    end)
    function s:list()
        local query=lower(self.search:GetText())
        local visible={}
        for _,r in ipairs(self.data or {}) do
            if query=="" or lower(r.title.." "..r.sub):find(query,1,true) then visible[#visible+1]=r end
        end
        local n=math.max(1,math.ceil(#visible/7))
        self.number=math.max(1,math.min(self.number,n))
        for i,b in ipairs(self.buttons) do
            local r=visible[(self.number-1)*7+i]
            b.row=r; b:SetShown(r~=nil)
            if r then
                b.title:SetText(r.title); b.sub:SetText(r.sub)
                b.icon:SetTexture(r.icon or 134400)
                B:StorageHighlight(b,r==self.selected)
            end
        end
        self.count:SetText(#visible.."   ·   "..self.number.." / "..n)
        self.prev:SetEnabled(self.number>1); self.next:SetEnabled(self.number<n)
    end
    s.search:SetScript("OnTextChanged",function() s.number=1; s:list() end)
    for i=1,7 do
        local b=P:Button(h,"",12,50+(i-1)*47,366,function(btn)
            if btn.row and v:IsShown() and not InCombatLockdown() and not s.pending then choose(s,btn.row) end
        end)
        b:SetHeight(44)
        b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetSize(34,34); b.icon:SetPoint("LEFT",6,0)
        b.title=P:Label(b,"",49,4,308,14,15,true)
        b.sub=P:Label(b,"",49,23,308,12,13)
        b.sub:SetTextColor(unpack(FS.Themes:Palette().secondary))
        b:SetScript("OnEnter",function(btn)
            local r=btn.row
            if not r then return end
            GameTooltip:SetOwner(btn,"ANCHOR_RIGHT")
            if r.shop and GameTooltip.SetMerchantItem then GameTooltip:SetMerchantItem(r.index)
            elseif r.link and GameTooltip.SetHyperlink then GameTooltip:SetHyperlink(r.link)
            else GameTooltip:AddLine(r.title); GameTooltip:AddLine(r.sub,1,1,1,true) end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        s.buttons[i]=b
    end
    s.prev=P:Button(h,"Previous",12,386,110,function() s.number=s.number-1; s:list() end)
    s.next=P:Button(h,"Next",268,386,110,function() s.number=s.number+1; s:list() end)
    s.count=P:Label(h,"",123,394,144,13); s.count:SetJustifyH("CENTER")
    local cover=CreateFrame("Frame",nil,v.frame)
    cover:SetAllPoints(v.frame); cover:SetFrameLevel(v.frame:GetFrameLevel()+80); cover:EnableMouse(true)
    local shade=cover:CreateTexture(nil,"BACKGROUND"); shade:SetAllPoints(); shade:SetColorTexture(0,0,0,.68)
    s.cover=cover; cover:Hide()
    local confirm=panel(cover,180,185,552,256)
    s.question=P:Label(confirm,"",24,26,504,16,17,true); s.question:SetWordWrap(true); s.question:SetHeight(144)
    function s:cancel()
        self.pending=nil; self.cover:Hide(); self.question:SetText("")
    end
    function s:ask(text,action,run)
        if self.pending then return end
        self.question:SetText(text); self.confirm:SetText(action); self.pending=run; self.cover:Show()
    end
    s.dismiss=P:Button(confirm,"Cancel",24,196,224,function() s:cancel() end)
    s.confirm=P:Button(confirm,"Confirm",280,196,248,function()
        local execute=s.pending; s:cancel()
        if execute and not InCombatLockdown() and v:IsShown() and P:Enabled(v.name) then execute() end
    end)
    function s:reset()
        self:cancel(); self.selected=nil; self.data=nil; self.number=1
        self.search:SetText(""); self.search:ClearFocus(); self.notice:SetText(""); self:list()
    end
    return s
end

local function open(s)
    return s.v:IsShown() and P:Enabled("Mailbox") and P:HasSession("Mailbox") and not InCombatLockdown() and M.atMailbox
        and _G.MailFrame and MailFrame:IsShown() and not M.collecting and not s.wait
        and not T:Call(C_Mail and C_Mail.IsCommandPending) and not T:Call(_G.SpellIsTargeting)
end
local function same(a,b)
    return a and b and a.index==b.index and a.identity==b.identity and a.count==b.count
        and a.money==b.money and a.cod==b.cod and a.gm==b.gm
end
local function current(s,r)
    if not open(s) or s.key~="inbox" or not r or r.gm or CursorHasItem() then return false end
    return same(r,M:Header(r.index)) and T:Text(T:Call(_G.GetInboxText,r.index))==s.message
end
local function busy(s,kind,fn,...)
    s.wait=kind; s.notice:SetText("Waiting for the mailbox…")
    if not request(fn,...) then
        s.wait=nil; s.notice:SetText("The game declined this request. Check the mailbox and try again.")
    end
end
local function incoming(r,i)
    local link=T:Text(T:Call(_G.GetInboxItemLink,r.index,i))
    local name,_,icon,n=T:Call(_G.GetInboxItem,r.index,i)
    if link~="" and T:Text(name)~="" and valid(n) then return link,icon,n,name end
end
local function collect(s,b)
    local r=s.selected
    if not current(s,r) then s.notice:SetText(changed); return end
    local link,_,n,name=incoming(r,b.slot)
    if not link or b.link~=link or b.amount~=n then s.notice:SetText(changed); return end
    local function take()
        if not current(s,r) then s.notice:SetText(changed); return end
        local live,_,count=incoming(r,b.slot)
        if live~=link or count~=n then s.notice:SetText(changed); return end
        if r.cod>0 then
            local funds=T:Call(GetMoney)
            if not valid(funds) or funds<r.cod then s.notice:SetText("Insufficient funds for this delivery."); return end
        end
        busy(s,"receive",_G.TakeInboxItem,r.index,b.slot)
    end
    if r.cod>0 then
        s:ask("Pay "..V:Money(r.cod).." to "..r.sender.." for this C.O.D. delivery?\n\n"..name.." × "..n,"Pay and collect",take)
    else take() end
end
local function remove(s,delete)
    local r=s.selected
    local function allowed()
        if not current(s,r) then return false end
        local can=T:Call(_G.InboxItemCanDelete,r.index)
        if delete then return (can==true or can==1) and r.count==0 and r.money==0 and r.cod==0 end
        local _,_,_,_,_,_,_,_,_,returned,_,reply=T:Call(_G.GetInboxHeaderInfo,r.index)
        return can==false and not returned and reply
    end
    if not allowed() then s.notice:SetText(changed); return end
    local title=delete and "Delete permanently" or "Return to sender"
    local summary=delete and "This message cannot be recovered." or
        ("Returning "..r.count.." attachments and "..V:Money(r.money)..".")
    s:ask(title.."?\n"..r.sender.."   ·   "..r.subject.."\n\n"..summary,title,function()
        if not allowed() then s.notice:SetText(changed); return end
        if delete then busy(s,"receive",_G.DeleteInboxItem,r.index)
        else busy(s,"receive",_G.ReturnInboxItem,r.index) end
    end)
end
local function dataSlots()
    local rows,n={},0
    for i=1,(_G.ATTACHMENTS_MAX_SEND or 12) do
        local name,id,icon,count=T:Call(_G.GetSendMailItem,i)
        if name or T:Call(_G.HasSendMailItem,i) then
            local link=T:Text(T:Call(_G.GetSendMailItemLink,i))
            if not valid(count) or not valid(id) or link=="" or T:Text(name)=="" then return end
            rows[i]={link=link,name=name,icon=icon,count=count}; n=n+1
        end
    end
    return rows,n
end
local function draft(s)
    local rows,n=dataSlots()
    local cost=T:Call(_G.GetSendMailPrice)
    local money,cod=T:Call(_G.GetSendMailMoney),T:Call(_G.GetSendMailCOD)
    if not rows or not valid(cost) or not valid(money) or not valid(cod) then return end
    local recipient=s.recipient:GetText():match("^%s*(.-)%s*$")
    local subject=s.subject:GetText():match("^%s*(.-)%s*$")
    local body=s.body:GetText()
    if recipient=="" or recipient:find("[%s|%c]") or subject=="" then return end
    local stamp=FS.Extensions:Encode({recipient,subject,body,rows,cost,money,cod})
    return stamp,recipient,subject,body,n,cost,money,cod
end
local function send(s)
    if not open(s) or s.key~="send" or CursorHasItem() then return end
    local stamp,to,subject,body,n,cost,money,cod=draft(s)
    if not stamp then s.notice:SetText("Check the recipient, subject and all attachments."); return end
    if money>0 or cod>0 then s.notice:SetText("Review gold or C.O.D. in the game's payment window."); return end
    s.recipient:ClearFocus(); s.subject:ClearFocus(); s.body:ClearFocus()
    s:ask("Send to "..to.."?\n"..subject.."\n\n"..n.." attachments   ·   Postage "..V:Money(cost),"Send mail",function()
        if not open(s) or s.key~="send" or CursorHasItem() or draft(s)~=stamp then
            s.notice:SetText("Draft or attachments changed. Review before sending."); return
        end
        local funds=T:Call(GetMoney)
        if not valid(funds) or funds<cost then s.notice:SetText("Not enough money for postage."); return end
        busy(s,"send",_G.SendMail,to,subject,body)
    end)
end
-- Never set protected money fields. Hand the actual draft to Blizzard's
-- Send Mail tab, with no synthetic send click or transfer of funds.
local function payment(s)
    if not open(s) or s.key~="send" or CursorHasItem() then return end
    local to,subject,body=s.recipient:GetText(),s.subject:GetText(),s.body:GetText()
    if not P:Native(s.v,"MailFrame") then return end
    if _G.MailFrameTab2 then _G.MailFrameTab2:Click() end
    if _G.SendMailNameEditBox then _G.SendMailNameEditBox:SetText(to) end
    if _G.SendMailSubjectEditBox then _G.SendMailSubjectEditBox:SetText(subject) end
    if _G.SendMailBodyEditBox then _G.SendMailBodyEditBox:SetText(body) end
end
local function attach(s,i,item)
    if not open(s) or s.key~="send" or s.pending then return end
    local rows=dataSlots()
    if not rows then return end
    if item then
        if CursorHasItem() then return end
        local live=V:ReadItem(item.bag,item.slot,true)
        if not live or live.locked or live.pending or live.id~=item.id or live.guid~=item.guid
            or live.count~=item.count or live.bagLink~=item.bagLink then
            s.notice:SetText("Bag contents changed. Select the item again."); return
        end
        for slot=1,#s.outgoing do if not rows[slot] then i=slot; break end end
        if not i then s.notice:SetText("All attachment slots are full."); return end
        if not request(C_Container.PickupContainerItem,item.bag,item.slot) or not CursorHasItem() then return end
    end
    if rows[i] and not CursorHasItem() then
        if s.outgoing[i].link==rows[i].link then request(_G.ClickSendMailItemButton,i,true) end
    elseif not rows[i] and CursorHasItem() then
        request(_G.ClickSendMailItemButton,i)
    end
    if item and CursorHasItem() then ClearCursor() end
    s.v:Refresh()
end
local function choose(s,r)
    if s.key=="send" then attach(s,nil,r); return end
    if not open(s) or not same(r,M:Header(r.index)) then s.notice:SetText(changed); return end
    s.selected=r
    s.message=T:Text(T:Call(_G.GetInboxText,r.index))
    s.notice:SetText(""); s.readScroll:SetVerticalScroll(0)
    s.v:Render()
end
local function slots(s,host,outgoing)
    local buttons={}
    local n=outgoing and (_G.ATTACHMENTS_MAX_SEND or 12) or (_G.ATTACHMENTS_MAX_RECEIVE or 16)
    local width=math.min(52,math.floor(450/math.ceil(n/2)))
    for i=1,n do
        local b=P:Button(host,"",14+(i-1)%math.ceil(n/2)*width,242+math.floor((i-1)/math.ceil(n/2))*46,width-4,function(btn)
            if outgoing then attach(s,btn.slot) elseif btn.link then collect(s,btn) end
        end)
        b.slot=i; b:SetHeight(42); buttons[i]=b
        b.art=b:CreateTexture(nil,"ARTWORK"); b.art:SetSize(35,35); b.art:SetPoint("CENTER")
        b.stack=P:Label(b,"",1,22,width-8,13,14,true); b.stack:SetJustifyH("RIGHT")
        if outgoing then b:SetScript("OnReceiveDrag",function(btn) attach(s,btn.slot) end) end
        b:SetScript("OnEnter",function(btn)
            if btn.link and GameTooltip.SetHyperlink then
                GameTooltip:SetOwner(btn,"ANCHOR_RIGHT"); GameTooltip:SetHyperlink(btn.link); GameTooltip:Show()
            end
        end)
        b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    end
    return buttons
end
local function paint(b,link,icon,n)
    b.link=link; b.amount=n; b.art:SetTexture(icon); b.stack:SetText(n and n>1 and n or "")
end
local function clearDraft(s)
    for _,field in ipairs({s.recipient,s.subject,s.body}) do field:ClearFocus(); field:SetText("") end
end
local function letter(host,y,height,edit)
    local pane=panel(host,14,y,450,height)
    local scroll=T:ScrollFrame(pane); scroll:SetPoint("TOPLEFT",8,-6); scroll:SetSize(420,height-12)
    local child=CreateFrame(edit and "EditBox" or "Frame",nil,scroll)
    child:SetSize(420,height-12); scroll:SetScrollChild(child)
    local text=P:Label(child,"",0,0,420,14,16); text:SetWordWrap(true)
    if not edit then return scroll,child,text end
    text:Hide(); child:SetMultiLine(true); child:SetMaxLetters(500); child:SetAutoFocus(false)
    FS:ApplyFont(child,14)
    child:SetScript("OnEscapePressed",function(e) e:ClearFocus() end)
    child:SetScript("OnTextChanged",function(e)
        text:SetText(e:GetText()); e:SetHeight(math.max(height-12,text:GetStringHeight()+20)); T:SyncTextScroll(scroll,nil,e)
    end)
    child:SetScript("OnCursorChanged",function(e,_,top,_,line)
        local offset=scroll:GetVerticalScroll()
        if -top<offset then T:SyncTextScroll(scroll,-top,e)
        elseif -top+line>offset+height-12 then T:SyncTextScroll(scroll,-top+line-height+12,e) end
    end)
    return child
end
local function create(v)
    local s=P:TradeList(v,choose)
    local r=CreateFrame("Frame",nil,s.detail); s.read=r; r:SetAllPoints()
    s.from=P:Label(r,"",14,12,448,17,18,true); s.topic=P:Label(r,"",14,39,448,14,16)
    s.readScroll,s.readChild,s.text=letter(r,65,136)
    s.enclosed=P:Label(r,"",14,214,450,13,15,true)
    s.incoming=slots(s,r,false)
    s.gold=P:Button(r,"Take gold",14,354,144,function()
        local a=s.selected
        if current(s,a) and a.money>0 and a.cod==0 then busy(s,"receive",_G.TakeInboxMoney,a.index) end
    end)
    s.reply=P:Button(r,"Reply",166,354,120,function()
        local a=s.selected
        if not current(s,a) then return end
        local _,_,_,_,_,_,_,_,_,_,_,reply=T:Call(_G.GetInboxHeaderInfo,a.index)
        if not reply then return end
        local _,n=dataSlots()
        if n~=0 or s.recipient:GetText()~="" or s.subject:GetText()~="" or s.body:GetText()~="" then
            s.notice:SetText("Finish the current draft before replying."); return
        end
        s.recipient:SetText(a.sender); s.subject:SetText("Re: "..a.subject); v:Select("send"); s.body:SetFocus()
    end)
    s.remove=P:Button(r,"Delete",294,354,170,function() remove(s,s.canDelete) end)
    local w=CreateFrame("Frame",nil,s.detail); s.write=w; w:SetAllPoints()
    P:Label(w,"To",14,23,74,14,16,true); P:Label(w,"Subject",14,63,74,14,16,true)
    s.recipient=T:Edit(w,90,-14,372); s.recipient:SetMaxLetters(64)
    s.subject=T:Edit(w,90,-54,372); s.subject:SetMaxLetters(64)
    s.body=letter(w,93,110,true)
    s.recipient:SetScript("OnTabPressed",function() s.subject:SetFocus() end)
    s.subject:SetScript("OnTabPressed",function() s.body:SetFocus() end)
    s.postage=P:Label(w,"",14,214,450,13,15,true)
    s.outgoing=slots(s,w,true)
    s.payment=P:Button(w,"Gold / C.O.D.",14,354,166,function() payment(s) end)
    H:SetHelp(s.payment,"Continue in the game's protected payment form with this draft and its attachments.")
    s.discard=P:Button(w,"Discard",188,354,102,function()
        if not open(s) then return end
        s:ask("Discard this draft and return attachments to your bags?","Discard",function()
            if open(s) and request(_G.ClearSendMail) then clearDraft(s); v:Refresh() end
        end)
    end)
    s.send=P:Button(w,"Review and send",298,354,166,function() send(s) end)
    return s
end
local function render(v,_,page)
    local s=v.mailbox or create(v); v.mailbox=s
    local write=page.key=="send"
    if s.key~=page.key then
        s:reset(); s.key=page.key
        s.notice:SetText(write and "Choose a bag stack to attach it. Click an attachment to remove it." or "Select a message to read it. Click an attachment to collect it.")
    end
    s.write:SetShown(write); s.read:SetShown(not write)
    local ready=open(s)
    if write then
        local rows,n=dataSlots()
        s.data=V:Snapshot(true)
        for _,item in ipairs(s.data) do
            item.title=item.name; item.sub="× "..item.count.."   ·   Bag "..item.bag.."   ·   Slot "..item.slot
        end
        for i,b in ipairs(s.outgoing) do
            local slot=rows and rows[i]
            paint(b,slot and slot.link,slot and slot.icon,slot and slot.count)
        end
        local price=T:Call(_G.GetSendMailPrice)
        s.postage:SetText((n or 0).." attachments    ·    Postage "..(valid(price) and V:Money(price) or "—"))
        s.send:SetEnabled(ready and rows~=nil); s.payment:SetEnabled(ready); s.discard:SetEnabled(ready)
    else
        local selected
        s.data=M:Inbox()
        local db=M:Data()
        for _,item in ipairs(s.data) do
            item.title=(item.unread and "●  " or "")..item.sender.."   ·   "..item.subject
            item.sub=item.count.." items"..(item.cod>0 and "   C.O.D. "..V:Money(item.cod) or item.money>0 and "   "..V:Money(item.money) or "")
                ..(db.showExpiry and "   ·   "..math.ceil(item.days).."d" or "")
            item.icon=T:Call(_G.GetInboxHeaderInfo,item.index) or 133469
            if same(item,s.selected) then selected=item end
        end
        if db.sort~="Newest" then
            table.sort(s.data,function(a,b)
                if db.sort=="Sender" and a.sender~=b.sender then return a.sender<b.sender end
                if db.sort=="Expiry" and a.days~=b.days then return a.days<b.days end
                return a.index<b.index
            end)
        end
        local a=selected; s.selected=a
        local _,_,_,_,_,_,_,_,_,returned,_,reply
        if a then _,_,_,_,_,_,_,_,_,returned,_,reply=T:Call(_G.GetInboxHeaderInfo,a.index) end
        local can=a and T:Call(_G.InboxItemCanDelete,a.index)
        s.canDelete=can==true or can==1
        local eligible=ready and a and not a.gm
        s.from:SetText(a and a.sender or #s.data.." messages")
        s.topic:SetText(a and a.subject or "Inbox")
        s.text:SetText(a and (s.message~="" and s.message or "No message text") or "Select a message on the left.")
        s.readChild:SetHeight(math.max(124,s.text:GetStringHeight()+12)); T:SyncTextScroll(s.readScroll,nil,s.readChild)
        s.enclosed:SetText(a and (a.gm and "Open game mail to manage a support message." or a.sub) or "")
        for i,b in ipairs(s.incoming) do
            if a and a.count>0 then paint(b,incoming(a,i)) else paint(b) end
            b:SetShown(b.link~=nil)
        end
        s.gold:SetEnabled(not not (eligible and a.money>0 and a.cod==0))
        s.reply:SetEnabled(not not (eligible and reply))
        s.remove:SetText(s.canDelete and "Delete" or "Return to sender")
        s.remove:SetEnabled(not not (eligible and ((s.canDelete and a.count==0 and a.cod==0 and a.money==0)
            or (can==false and reply and not returned))))
    end
    s:list()
end
local function event(v,key,index)
    local s=v.mailbox
    if not s then return end
    if key=="MAIL_SEND_SUCCESS" and s.wait=="send" then
        clearDraft(s); s.wait=nil; s.notice:SetText("Mail sent.")
    elseif key=="MAIL_FAILED" then s.wait=nil; s.notice:SetText("Mail request failed. Check your draft and mailbox.")
    elseif key=="MAIL_SUCCESS" and s.wait=="receive" then s.wait=nil; s.notice:SetText("Mailbox updated.")
    elseif key=="CLOSE_INBOX_ITEM" and s.selected and s.selected.index==index then s.selected=nil; s:cancel()
    elseif key=="MAIL_INBOX_UPDATE" and s.key=="inbox" then s:cancel() end
end
P:Register("Mailbox",{owner="Mail",option="styleWindow",title="Mailbox",icon="Mail",
    accept=function() return M.atMailbox end,
    available=function() return type(_G.GetInboxHeaderInfo)=="function" and type(_G.GetInboxNumItems)=="function"
        and type(_G.GetInboxText)=="function" and type(_G.SendMail)=="function" and type(_G.GetSendMailItem)=="function" end,
    pages=function() return pages end,custom=render,event=event,
    events={"MAIL_INBOX_UPDATE","MAIL_SEND_INFO_UPDATE","MAIL_SEND_SUCCESS","MAIL_SUCCESS","MAIL_FAILED","CLOSE_INBOX_ITEM","BAG_UPDATE_DELAYED"},
    leave=function(v)
        local s=v.mailbox
        if s then
            s:reset(); clearDraft(s); s.wait=nil; s.key=nil; s.message=nil
            s.text:SetText(""); s.from:SetText(""); s.topic:SetText("")
            for _,button in ipairs(s.buttons) do button.title:SetText(""); button.sub:SetText("") end
            for _,button in ipairs(s.incoming) do paint(button) end
            for _,button in ipairs(s.outgoing) do paint(button) end
        end
    end})
