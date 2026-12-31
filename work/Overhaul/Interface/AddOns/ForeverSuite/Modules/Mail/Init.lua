local _,FS=...
local T=FS.Tools
local M=T:Module('Mail','mail',FS.L.M_MAIL_MAIL,FS.L.M_MAIL_READ_YOUR_INBOX_AND_COLLECT_MAIL,
    {styleWindow=true,collectMoney=true,collectItems=true,sort='Newest',showExpiry=true},
    {'MAIL_SHOW','MAIL_CLOSED','MAIL_INBOX_UPDATE','MAIL_FAILED','PLAYER_REGEN_DISABLED'})
M.options={{key='styleWindow',label=FS.L.M_MAIL_THEME_THE_GAME_MAILBOX},
    {key='collectMoney',label=FS.L.M_MAIL_COLLECT_ATTACHED_MONEY},{key='collectItems',label=FS.L.M_MAIL_COLLECT_ATTACHED_ITEMS},
    {key='sort',label=FS.L.M_MAIL_INBOX_ORDER,values={'Newest','Sender','Expiry'}},{key='showExpiry',label=FS.L.M_MAIL_SHOW_DAYS_UNTIL_EXPIRY}}
local function num(value) return T:Number(value) and value>=0 and value or 0 end
function M:Header(index)
    local _,_,sender,subject,money,cod,days,count,read,returned,created,reply,gm=T:Call(GetInboxHeaderInfo,index)
    if type(sender)~='string' or type(subject)~='string' then return end
    if not T:Number(money) or not T:Number(cod) or not T:Number(days) then return end
    if count~=nil and not T:Number(count) then return end
    return {index=index,sender=sender,subject=subject,money=money,cod=cod,days=days,count=num(count),gm=gm==true,
        identity=sender..'\031'..subject..'\031'..math.floor(days*24),unread=not read}
end
function M:Inbox()
    local rows={}; local count=num(T:Call(GetInboxNumItems))
    for i=1,math.min(100,count) do local row=self:Header(i); if row then rows[#rows+1]=row end end
    return rows
end
-- Collecting gold or an item changes that delivery's money or attachment
-- count, or removes it. Unrelated mail and expiry ticks are not a receipt.
-- Count indistinguishable deliveries so identical auction letters can drain.
local function matchesDelivery(rows,target)
    local count=0
    for _,r in ipairs(rows) do
        if r.sender==target.sender and r.subject==target.subject and r.gm==target.gm
            and r.money==target.money and r.cod==target.cod and r.count==target.count then
            count=count+1
        end
    end
    return count
end
function M:Matches(row,query)
    return (row.sender..' '..row.subject):lower():find((query or ''):lower(),1,true)~=nil
end
function M:Build()
    self.rows={}
    if not self.atMailbox then self.status=FS.L.M_MAIL_VISIT_A_MAILBOX_TO_READ_OR; return end
    self.rows=self:Inbox()
    table.sort(self.rows,function(a,b)
        local sort=self:Data().sort
        if sort=='Sender' and a.sender~=b.sender then return a.sender<b.sender end
        if sort=='Expiry' and a.days~=b.days then return a.days<b.days end
        return a.index<b.index
    end)
    for _,r in ipairs(self.rows) do
        r.text=(r.unread and '* ' or '')..r.sender..' - '..r.subject..' | '..r.count..FS.L.M_MAIL_ITEMS
        if r.money>0 then r.text=r.text..' | '..FS.modules.Vendor:Money(r.money) end
        if r.cod>0 then r.text=r.text..FS.L.M_MAIL_COD_MANUAL end
        if r.gm then r.text=r.text..FS.L.M_MAIL_GM_MANUAL end
        if self:Data().showExpiry then r.text=r.text..' | '..math.floor(r.days)..FS.L.M_MAIL_DAYS end
    end
    self.status=self.collecting and FS.L.M_MAIL_COLLECTING_STOP_CANCELS_THE_REMAINING_QUEUE or FS.L.M_MAIL_SELECT_MAIL_TO_READ_COLLECT_ALL
end
function M:SelectedHeader()
    if not self.selected then return end
    local matches={}
    for _,r in ipairs(self:Inbox()) do
        if r.identity==self.selected.identity then matches[#matches+1]=r end
    end
    if #matches==1 then return matches[1] end
    if #matches>1 then
        for _,r in ipairs(matches) do
            if r.index==self.selected.index and r.money==self.selected.money and r.count==self.selected.count and r.cod==self.selected.cod then
                return r
            end
        end
    end
end
function M:OnSelect()
    local row=self:SelectedHeader(); if not row then return end
    local body=T:Text(T:Call(GetInboxText,row.index))
    if FS.Extensions.TextDialog then
        FS.Extensions:TextDialog(row.sender..' - '..row.subject,body~='' and body or FS.L.M_MAIL_NO_MESSAGE_TEXT,true,nil,nil,function() if self.atMailbox then self:ShowWindow() end end)
    end
end
function M:Stop(message)
    self.collecting=nil; self.waiting=nil; self.scheduled=nil; self.pendingSince=nil; self.generation=(self.generation or 0)+1
    if message then self.notice=message; self.noticeUntil=GetTime()+8 end
end
function M:Schedule()
    if not self.collecting or self.scheduled==self.generation then return end
    local generation=self.generation; self.scheduled=generation
    C_Timer.After(.4,function()
        if self.scheduled==generation then self.scheduled=nil end
        if generation==self.generation and self.collecting then self:Step() end
    end)
end
function M:Step()
    if not self.collecting then return end
    if not self.atMailbox or InCombatLockdown() or not FS:IsModuleEnabled(self.name) then self:Stop(FS.L.M_MAIL_MAIL_COLLECTION_STOPPED); return end
    local now=GetTime()
    if self.waiting and now-self.waiting.at>10 then self:Stop(FS.L.M_MAIL_MAIL_DID_NOT_UPDATE_TRY_AGAIN); return end
    if T:Call(C_Mail and C_Mail.IsCommandPending) then
        self.pendingSince=self.pendingSince or now
        if now-self.pendingSince>10 then self:Stop(FS.L.M_MAIL_THE_MAILBOX_IS_STILL_BUSY_TRY)
        else self:Schedule() end
        return
    end
    self.pendingSince=nil
    local rows=self:Inbox()
    if self.waiting then
        if matchesDelivery(rows,self.waiting.target)>=self.waiting.matches then self:Schedule(); return end
        self.waiting=nil
    end
    local candidates=rows
    if self.collecting.identity then
        local matches={}; for _,r in ipairs(rows) do if r.identity==self.collecting.identity then matches[#matches+1]=r end end
        if #matches~=1 then self:Stop(FS.L.M_MAIL_SELECTED_MAIL_CHANGED_OR_IS_AMBIGUOUS); return end
        candidates=matches
    end
    for i=#candidates,1,-1 do
        local r=candidates[i]
        if not r.gm and r.cod==0 and self:Matches(r,self.collecting.query) then
            local action,slot
            if self:Data().collectMoney and r.money>0 then action=TakeInboxMoney
            elseif self:Data().collectItems and r.count>0 then
                local free=T:Call(C_Container and C_Container.CalculateTotalNumberOfFreeBagSlots)
                if not T:Number(free) then self:Stop(FS.L.M_MAIL_FREE_BAG_SPACE_IS_UNAVAILABLE); return end
                if free<=0 then self:Stop(FS.L.M_MAIL_YOUR_BAGS_ARE_FULL_FREE_SPACE); return end
                for j=16,1,-1 do if T:Call(GetInboxItemLink,r.index,j) then action=TakeInboxItem; slot=j; break end end
            end
            if type(action)=='function' then
                self.waiting={at=now,target=r,matches=matchesDelivery(rows,r)}
                local ok,accepted=pcall(action,r.index,slot)
                if not ok or accepted==false then self:Stop(FS.L.M_MAIL_THE_GAME_COULD_NOT_COLLECT_THIS); return end
                self:Schedule(); return
            end
        end
    end
    self:Stop(FS.L.M_MAIL_COLLECTION_FINISHED_COD_AND_GM_MAIL); self:Refresh()
end
function M:Collect(all)
    if not self.atMailbox or InCombatLockdown() or not FS:IsModuleEnabled(self.name) then self.status=FS.L.M_MAIL_VISIT_A_MAILBOX_OUTSIDE_COMBAT_FIRST; return end
    if self.collecting then return end
    local r=not all and self:SelectedHeader()
    if not all and not r then self.status=FS.L.M_MAIL_SELECT_AN_UNAMBIGUOUS_MAIL_FIRST; return end
    self.generation=(self.generation or 0)+1
    self.collecting={identity=r and r.identity,query=all and (self.window and self.window.search:GetText() or '') or ''}
    self:Step()
end
M.actions={{label=FS.L.M_MAIL_COLLECT,run=function(self) self:Collect(false) end},{label=FS.L.M_MAIL_COLLECT_ALL,run=function(self) self:Collect(true) end},{label=FS.L.M_MAIL_STOP,run=function(self) self:Stop(FS.L.M_MAIL_COLLECTION_STOPPED) end}}
-- Shows money as gold, silver and copper with the game's coin icons. Amounts are in copper.
local function coinText(copper)
    copper=math.floor(tonumber(copper) or 0)
    local gold,silver,cu=math.floor(copper/10000),math.floor((copper%10000)/100),copper%100
    return gold.." |TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t  "..silver.." |TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t  "..cu.." |TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t"
end
-- Add non-blocking tooltips to native send controls; no visible overlays are created.
function M:DecorateSend()
    local function hover(frame,title,getText)
        if not frame or not frame.HookScript or InCombatLockdown() then return end
        if frame.IsMouseEnabled and not frame:IsMouseEnabled() then
            M.sendMouse=M.sendMouse or {}
            M.sendMouse[frame]=true
            frame:EnableMouse(true)
        end
        if frame.fsExplained then return end
        frame.fsExplained=true
        frame:HookScript("OnEnter",function(self)
            if not M.atMailbox or not FS:IsModuleEnabled("Mail") then return end
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:AddLine(title,1,.82,0); GameTooltip:AddLine(getText(),1,1,1,true); GameTooltip:Show()
            M.sendTooltip=self
        end)
        frame:HookScript("OnLeave",function(self) if M.sendTooltip==self then M:HideSendTooltip() end end)
    end
    local function price() return type(_G.GetSendMailPrice)=="function" and GetSendMailPrice() or 0 end
    local function money() return type(_G.GetMoney)=="function" and GetMoney() or 0 end
    local cost,amount=_G.SendMailCostMoneyFrame,_G.SendMailMoneyFrame
    local function removeOldLabel(frame,key)
        local label=frame and frame[key]
        if label and label.Hide then label:Hide() end
        if frame then frame[key]=nil end
    end
    removeOldLabel(amount,"fsMoneyLabel")
    removeOldLabel(cost,"fsPostageLabel")
    hover(cost,"Postage",function() return FS.L.M_MAIL_THE_FEE_FOR_SENDING_THIS_MAIL..coinText(price())..". " end)
    hover(amount,FS.L.M_MAIL_AMOUNT_TO_SEND,function() return FS.L.M_MAIL_GOLD_SILVER_AND_COPPER_YOU_ATTACH..coinText(money())..". " end)
    -- Keep Blizzard's native money labels. Extra text under these frames collided with
    -- the subject row and the mailbox tabs at the bottom of the send panel.
end
function M:HideSendTooltip()
    if self.sendTooltip and T:Call(GameTooltip.GetOwner,GameTooltip)==self.sendTooltip then GameTooltip:Hide() end
    self.sendTooltip=nil
end
function M:ReleaseSend()
    self:HideSendTooltip()
    if not self.sendMouse or InCombatLockdown() then return end
    for frame in pairs(self.sendMouse) do frame:EnableMouse(false) end
    self.sendMouse=nil
end
function M:Event(event)
    if event=='MAIL_SHOW' then self.atMailbox=true; self:Apply(); self.selected=nil
    elseif event=='MAIL_CLOSED' then self:StopCapture(); if self.window then self.window:Hide() end
    elseif event=='PLAYER_REGEN_ENABLED' and not self.atMailbox then self:ReleaseSend()
    elseif event=='MAIL_FAILED' or event=='PLAYER_REGEN_DISABLED' then self:Stop(FS.L.M_MAIL_COLLECTION_STOPPED_CHECK_MAILBOX_BAG_SPACE)
    elseif event=='MAIL_INBOX_UPDATE' then self:Schedule() end
end
function M:Apply()
    self.atMailbox=MailFrame and MailFrame:IsShown() or self.atMailbox
    if self.atMailbox then self:DecorateSend() end
end
function M:StopCapture()
    self:Stop(); self.atMailbox=false; self:ReleaseSend()
    -- Release sender names and subjects also held by the pooled tool rows.
    self.rows={}; self.selected=nil
    if self.window then
        for _,cell in ipairs(self.window.cells) do cell.row=nil; cell:SetText("") end
        self.window.search:SetText("")
    end
end
local render=M.Render
function M:Render() render(self); if self.window then self.window.input:Hide() end end
