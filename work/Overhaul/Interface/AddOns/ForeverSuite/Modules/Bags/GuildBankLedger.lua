local _,FS=...
local G,B=FS.GuildBank,FS.modules.Bags
local T,H=FS.Tools,FS.HUD
local pageSize=6
local actions={
    deposit="Deposit", withdraw="Withdrawal", move="Transfer", repair="Repair",
    withdrawForTab="Tab withdrawal", buyTab="Tab purchase", depositSummary="Guild rewards",
    buyRename="Guild rename", refundRename="Rename refund",
}

local function label(parent,x,y,w,size)
    local t=H:Label(parent,"",x,-y,w)
    B:StorageText(t); FS:ApplyFont(t,size or 12,""); t:SetWordWrap(false)
    return t
end
local function button(f,title,x,w,action)
    local b=H:Button(f,title,x,-300,w,action)
    B:StorageSkin(b,"button")
    return b
end
local function accessible(mode,tab)
    if not G:Ready() then return false end
    if mode=="money" then return true end
    return tab and tab==G.tab and G:Permissions(tab).view
end
local function tabName(tab)
    if not T:Number(tab) then return "?" end
    local name=T:Text(T:Call(_G.GetGuildBankTabInfo,tab))
    return name~="" and name or "Tab "..tab
end
local function transaction(tab,index,money)
    local kind,name,detail,count,source,dest,year,month,day,hour
    if money then
        kind,name,detail,year,month,day,hour=T:Call(_G.GetGuildBankMoneyTransaction,index)
    else
        kind,name,detail,count,source,dest,year,month,day,hour=T:Call(_G.GetGuildBankTransaction,tab,index)
    end
    local action=actions[kind] or "Unknown transaction"
    local who=T:Text(name)
    local value=""
    if money then
        if kind=="buyTab" and detail==0 then action="Tab unlocked"
        elseif T:Number(detail) and detail>=0 then
            value=string.format("%.0fg %ds %dc",math.floor(detail/10000),math.floor(detail/100)%100,detail%100)
        end
    else
        value=T:Text(detail)
        if T:Number(count) and count>1 then value=count.." x  "..value end
        if kind=="move" then action=action.."   /   "..tabName(source).."  >  "..tabName(dest) end
    end
    local link=not money and T:Text(detail):find("|Hitem:",1,true) and detail or nil
    local title=value~="" and value or action
    local subtitle=value=="" and who or who=="" and action or action.."   /   "..who
    return title,subtitle,link,year,month,day,hour
end
local function leaveRow(row)
    if GameTooltip and GameTooltip.IsOwned and GameTooltip:IsOwned(row) then GameTooltip:Hide() end
    B:StorageHighlight(row,false,false)
end
local function clearRow(row)
    leaveRow(row)
    row.link=nil; row.title:SetText(""); row.subtitle:SetText(""); row.time:SetText(""); row:Hide()
end
local function makeHistory(f)
    local h=CreateFrame("Frame",nil,f)
    h:SetAllPoints(f); f.history=h; h.rows={}
    local function turn(step)
        if h:IsShown() and f.mode==G.mode then
            h.page=math.max(1,h.page+step)
            G:ShowLedger(f.mode,false)
        end
    end
    h:EnableMouseWheel(true); h:SetScript("OnMouseWheel",function(_,d) turn(d>0 and -1 or 1) end)
    for i=1,pageSize do
        local r=CreateFrame("Button",nil,h,"BackdropTemplate")
        h.rows[i]=r; r:SetPoint("TOPLEFT",0,-(i-1)*49); r:SetSize(582,45); B:StorageSkin(r,"section")
        r.glyph=FS.Eclipse:Icon(r,"Clock",18); r.glyph:SetPoint("LEFT",12,0)
        r.title=label(r,42,7,385,13); r.subtitle=label(r,42,25,518,11)
        r.subtitle:SetTextColor(.72,.74,.85)
        r.time=label(r,432,8,138,11); r.time:SetJustifyH("RIGHT")
        r:SetScript("OnEnter",function(row)
            if not row.link then return end
            B:StorageHighlight(row,false,true)
            GameTooltip:SetOwner(row,"ANCHOR_RIGHT"); GameTooltip:SetHyperlink(row.link); GameTooltip:Show()
        end)
        r:SetScript("OnLeave",leaveRow)
        r:SetScript("OnClick",function(row) if row.link then T:Call(_G.HandleModifiedItemClick,row.link) end end)
    end
    h.search=T:Edit(h,0,-300,197); T:SearchField(h.search); h.search:SetMaxLetters(80)
    h.placeholder=label(h.search,38,8,147)
    h.placeholder:SetTextColor(.72,.74,.85)
    h.search:SetScript("OnTextChanged",function(edit,user)
        h.placeholder:SetShown(edit:GetText()=="")
        if user and f.mode and f.mode==G.mode then h.page=1; G:ShowLedger(f.mode,false) end
    end)
    h.search:SetScript("OnEscapePressed",function(edit)
        edit:ClearFocus(); edit:SetText(""); h.page=1; G:ShowLedger(f.mode,false)
    end)
    h.status=label(h,208,309,193)
    h.prev=button(h,"Previous",406,90,function() turn(-1) end)
    h.next=button(h,"Next",504,78,function() turn(1) end)
end
-- Unfiltered pages read only six records. Build a search index only on the
-- first keystroke, then invalidate it when the bank sends a new log.
local function matches(h,tab,count,money)
    local query=string.lower(h.search:GetText())
    if query=="" then return end
    if not h.index or #h.index~=count then
        h.index={}
        for i=1,count do
            local title,subtitle=transaction(tab,i,money)
            h.index[i]=string.lower(title.." "..subtitle)
        end
    end
    local ids={}
    for i=1,count do
        if h.index[i]:find(query,1,true) then ids[#ids+1]=i end
    end
    return ids
end
local function showHistory(f,request)
    if not f.history then makeHistory(f) end
    local h,money=f.history,f.mode=="money"
    h:Show()
    if request then
        h.page=1; h.index=nil
        h.placeholder:SetText(money and "Player or action" or "Player or item")
        -- The guild-wide money log follows the last possible item tab.
        local ok,result=pcall(_G.QueryGuildBankLog,money and ((_G.MAX_GUILDBANK_TABS or 8)+1) or f.tab)
        h.failed=not ok or result==false
    end
    local count
    if money then count=T:Call(_G.GetNumGuildBankMoneyTransactions)
    else count=T:Call(_G.GetNumGuildBankTransactions,f.tab) end
    local available=not h.failed and T:Number(count) and count>=0
    count=available and count or 0
    local ids=matches(h,f.tab,count,money)
    if ids then count=#ids end
    local pages=math.max(1,math.ceil(count/pageSize))
    h.page=math.min(h.page or 1,pages)
    local first=count-(h.page-1)*pageSize
    for i,row in ipairs(h.rows) do
        local id=first-i+1
        if id>0 then
            local title,subtitle,link,y,m,d,hour=transaction(f.tab,ids and ids[id] or id,money)
            if row.link~=link then leaveRow(row) end
            row.link=link; row.title:SetText(title); row.subtitle:SetText(subtitle)
            row.time:SetText(T:Text(T:Call(_G.RecentTimeDate,y,m,d,hour)))
            row:Show()
        else clearRow(row) end
    end
    h.status:SetText(not available and "History unavailable" or count==0 and (ids and "No matches" or "No transactions")
        or count==1 and "1 entry"
        or string.format("%d entries   /   Page %d of %d",count,h.page,pages))
    h.prev:SetEnabled(h.page>1); h.next:SetEnabled(h.page<pages)
end

-- Tab notes use their own guild rank permission, independent of deposits and
-- of the permission to rename a tab or change its icon.
local function canEdit(tab)
    local allowed=T:Call(_G.CanEditGuildTabInfo,tab)
    return type(_G.SetGuildBankText)=="function" and (allowed==true or allowed==1)
end
local function readNote(tab)
    local ok,value=pcall(_G.GetGuildBankText,tab)
    if ok and H:Safe(value) and (value==nil or type(value)=="string") then return value or "" end
end
local function syncNote(n)
    local dirty=n.original~=nil and n.edit:GetText()~=n.original
    n.save:SetShown(n.writable); n.save:SetEnabled(dirty and not n.conflict and not n.waiting and not n.failed)
    n.reset:SetShown(n.failed or n.waiting or (n.writable and dirty))
    n.status:SetText(n.waiting and "Loading tab information..." or (n.failed or n.original==nil) and "Tab information unavailable"
        or not n.writable and "Read only" or n.conflict and "Tab changed. Reload to see the latest text."
        or dirty and "Unsaved changes" or "Tab information")
end
local function resizeNote(n)
    n.measure:SetText(n.edit:GetText())
    n.edit:SetHeight(math.max(n.scroll:GetHeight(),n.measure:GetStringHeight()+20))
    if n.scroll.UpdateScrollChildRect then n.scroll:UpdateScrollChildRect() end
    T:SyncTextScroll(n.scroll,nil,n.edit)
end
local function saveNote(f,n)
    local tab=f.tab
    if f.mode~="info" or G.mode~=f.mode or not accessible("info",tab) then return end
    if not n.writable or n.waiting or n.conflict or n.failed or not canEdit(tab) then return end
    local text=n.edit:GetText()
    if not n.original or text==n.original then return end
    if n.original~=readNote(tab) then n.conflict=true; syncNote(n); return end
    local ok,result=pcall(_G.SetGuildBankText,tab,text)
    if not ok or result==false then G:Message("Could not save tab information."); return end
    n.edit:ClearFocus()
    G:Message("Tab update sent.")
    G:ShowLedger("info",true)
end
local function makeNote(f)
    local n=CreateFrame("Frame",nil,f)
    f.note=n; n:SetAllPoints(f)
    local box=CreateFrame("Frame",nil,n,"BackdropTemplate")
    box:SetPoint("TOPLEFT"); box:SetSize(582,290); box:SetClipsChildren(true)
    local scroll=T:ScrollFrame(box); n.scroll=scroll
    scroll:SetPoint("TOPLEFT",12,-10); scroll:SetSize(546,270); scroll:SetClipsChildren(true)
    local edit=CreateFrame("EditBox",nil,scroll)
    n.edit=edit; edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:SetSize(544,270)
    -- Inherit the client's own note limit when the Blizzard module is loaded.
    local info=_G.GuildBankFrame and _G.GuildBankFrame.Info
    local native=info and info.ScrollFrame and info.ScrollFrame.EditBox or _G.GuildBankTabInfoEditBox
    if native then
        local letters=T:Call(native.GetMaxLetters,native)
        local bytes=T:Call(native.GetMaxBytes,native)
        if T:Number(letters) and letters>0 then edit:SetMaxLetters(letters) end
        if T:Number(bytes) and bytes>0 and edit.SetMaxBytes then edit:SetMaxBytes(bytes) end
    end
    FS:ApplyFont(edit,14,""); scroll:SetScrollChild(edit)
    n.measure=n:CreateFontString(nil,"OVERLAY"); n.measure:Hide(); n.measure:SetWidth(544)
    n.measure:SetFont(edit:GetFont())
    edit:SetScript("OnEscapePressed",function(e) e:ClearFocus() end)
    edit:SetScript("OnTextChanged",function() resizeNote(n); syncNote(n) end)
    edit:SetScript("OnCursorChanged",function(_,_,y,_,height)
        local top=scroll:GetVerticalScroll()
        if -y<top then T:SyncTextScroll(scroll,-y)
        elseif -y+height>top+scroll:GetHeight() then T:SyncTextScroll(scroll,-y+height-scroll:GetHeight()) end
    end)
    scroll:EnableMouse(true)
    scroll:SetScript("OnMouseDown",function() if n.writable then edit:SetFocus() end end)
    n.status=label(n,4,309,344)
    n.reset=button(n,"Reload",358,100,function()
        if f.mode=="info" and f.tab==G.tab then n.reload=true; G:ShowLedger("info",true) end
    end)
    n.save=button(n,"Save",466,116,function() saveNote(f,n) end)
end
local function showNote(f,request)
    if not f.note then makeNote(f) end
    local n=f.note
    n:Show()
    if request then
        n.waiting=true; n.failed=false
        local ok,result=pcall(_G.QueryGuildBankText,f.tab)
        if not ok or result==false then n.waiting=false; n.failed=true end
    end
    local text=readNote(f.tab)
    -- Preserve edits during refreshes, but never let a stale draft overwrite
    -- another member's update. Reload explicitly discards the draft.
    if text==nil then n.failed=true; n.waiting=false end
    local writable=canEdit(f.tab) and (not n.failed or n.original~=nil)
    local dirty=n.original~=nil and n.edit:GetText()~=n.original
    if not writable or (not n.failed and (not dirty or n.edit:GetText()==text or (n.reload and not n.waiting))) then
        if not n.waiting then n.reload=nil end
        n.original=text; n.conflict=false
        if n.edit:GetText()~=(text or "") then
            n.edit:SetText(text or "")
            if n.edit.SetCursorPosition then n.edit:SetCursorPosition(0) end
            resizeNote(n); T:SyncTextScroll(n.scroll,0)
        end
    elseif not n.waiting then n.conflict=text~=n.original end
    n.writable=writable
    if not writable then n.edit:ClearFocus() end
    n.edit:SetEnabled(writable); n.edit:EnableMouse(writable)
    syncNote(n)
end

function G:ShowLedger(mode,request)
    local f=self.window and self.window.ledger
    if not f then return end
    if (mode~="info" and mode~="log" and mode~="money") or not accessible(mode,self.tab) then mode=nil end
    if not mode or f.mode~=mode or f.tab~=self.tab then
        if f.history and f.mode then
            f.history:Hide()
            f.history.index=nil; f.history.search:ClearFocus(); f.history.search:SetText("")
            f.history.placeholder:Show()
            for _,row in ipairs(f.history.rows) do clearRow(row) end
        end
        local n=f.note
        if n and f.mode then
            n:Hide(); n.edit:ClearFocus(); n.original=nil; n.waiting=false; n.writable=false; n.reload=nil
            n.edit:SetText(""); n.measure:SetText("")
        end
        f.mode=mode; f.tab=mode and self.tab or nil
        request=true
    end
    if not mode then f:Hide(); return end
    f:Show()
    if mode=="info" then showNote(f,request) else showHistory(f,request) end
end
function G:LedgerEvent(event,tab)
    local f=self.window and self.window.ledger
    if not f or not f.mode or f.mode~=self.mode then return end
    if event=="GUILDBANKLOG_UPDATE" then
        if f.mode~="info" then f.history.index=nil; f.history.failed=false; self:ShowLedger(f.mode,false) end
    elseif f.mode=="info" and f.tab==self.tab and H:Safe(tab) and (not tab or tonumber(tab)==self.tab) then
        if event=="GUILDBANK_UPDATE_TEXT" then
            f.note.waiting=false; f.note.failed=false
            self:ShowLedger("info",false)
        elseif event=="GUILDBANK_TEXT_CHANGED" then self:ShowLedger("info",true) end
    end
end
