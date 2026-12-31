local _,FS=...
local C,H,T,B=FS.modules.Character,FS.HUD,FS.Tools,FS.modules.Bags
local paper={.94,.94,1}
local lower=_G.strlower or string.lower
local readers={[2]="ReputationRows",[3]="SkillRows",[4]="PvPRows",[5]="CurrencyRows",[6]="StatisticRows"}
local empty={[2]="No factions discovered.",[3]="No skills available.",[4]="No PvP records available.",[5]="No currencies discovered.",[6]="No statistics available."}
local function position(f,x,y,w,h)
    f:ClearAllPoints(); f:SetPoint("TOPLEFT",x,-y); f:SetSize(w,h)
end
local function label(host,x,y,width,size,bold)
    local f=H:Label(host,"",x,-y,width)
    if bold then f.fsFace=FS.boldFont end
    f.fsFontLimit=bold and 22 or 18; FS:ApplyFont(f,size,""); B:StorageText(f)
    return f
end
local function art(icon,row)
    if row.icon then
        FS:ClearMenuIcon(icon); icon:SetTexture(row.icon); icon:SetTexCoord(.07,.93,.07,.93)
    else FS:SetMenuIcon(icon,C.pages[C.page].icon) end
end
local function hint(button)
    local row=button.entry
    if not row then return end
    GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
    if row.link and GameTooltip.SetHyperlink then GameTooltip:SetHyperlink(row.link)
    else
        GameTooltip:AddLine(row.title,1,1,1,true)
        if row.subtitle and row.subtitle~="" then GameTooltip:AddLine(row.subtitle,.74,.72,.84,true) end
        if row.value and row.value~="" then GameTooltip:AddLine(row.value,.65,.82,1,true) end
    end
    GameTooltip:Show()
end

function C:PaintRecords(p)
    local r=self.records
    if not r then return end
    r.progress:SetStatusBarColor(unpack(p.accent))
    r.subtitle:SetTextColor(unpack(p.secondary)); r.value:SetTextColor(unpack(p.accent))
    r.counter:SetTextColor(unpack(p.secondary)); r.divider:SetColorTexture(unpack(p.border))
    for _,b in ipairs(r.rows) do
        b.amount:SetTextColor(unpack(p.secondary))
        b.fsLabel:SetTextColor(unpack(b.fsStorageSelected and p.accent or b.entry and b.entry.header and p.secondary or paper))
    end
end

function C:CreateRecords()
    if self.records then return self.records end
    local host=self.content
    local r={rows={},actions={}}
    self.records=r
    local list=CreateFrame("Frame",nil,host); r.list=list
    list:EnableMouseWheel(true); list:SetScript("OnMouseWheel",function(_,delta) self:TurnRecords(delta>0 and -1 or 1) end)
    r.search=T:Edit(list,0,0,260); T:SearchField(r.search)
    r.search.fsFontLimit=20; FS:ApplyFont(r.search,14)
    r.placeholder=label(r.search,38,7,210,12); r.placeholder:SetTextColor(.65,.65,.77)
    r.search:SetScript("OnTextChanged",function(box)
        r.placeholder:SetShown(box:GetText()=="")
        if r.data then self:FilterRecords(true) end
    end)
    r.search:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    r.clear=H:Button(list,"",0,0,32,function()
        r.search:SetText(""); r.search:ClearFocus(); self:FilterRecords(true)
    end)
    local cross=FS.Eclipse:Icon(r.clear,"Close",14); cross:SetPoint("CENTER"); H:SetHelp(r.clear,"Clear search")
    for i=1,8 do
        local b=H:Button(list,"",0,0,320,function()
            local row=r.rows[i].entry
            if row then r.key=row.key; r.status=nil; self:DrawRecords() end
        end)
        r.rows[i]=b; B:StorageSkin(b,"button")
        b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetSize(22,22); b.icon:SetPoint("LEFT",9,0)
        b.fsLabel:ClearAllPoints(); b.fsLabel:SetPoint("LEFT",39,0); b.fsLabel:SetJustifyH("LEFT")
        b.fsLabel:SetWordWrap(false); FS:ApplyFont(b.fsLabel,13,"")
        b.amount=label(b,0,0,92,12,true); b.amount:ClearAllPoints(); b.amount:SetPoint("RIGHT",-10,0)
        b.amount:SetJustifyH("RIGHT"); b.amount:SetWordWrap(false)
        b:HookScript("OnEnter",hint); b:HookScript("OnLeave",function() GameTooltip:Hide() end)
    end
    r.prev=H:Button(list,"",0,0,36,function() self:TurnRecords(-1) end)
    r.next=H:Button(list,"",0,0,36,function() self:TurnRecords(1) end)
    for _,b in ipairs({r.prev,r.next}) do
        local icon=FS.Eclipse:Icon(b,"Chevron",16); icon:SetPoint("CENTER")
        if b==r.prev then icon:SetTexCoord(1,0,0,1) end
        H:SetHelp(b,b==r.prev and "Previous page" or "Next page")
    end
    r.counter=label(list,0,0,200,12,true); r.counter:SetJustifyH("CENTER")
    r.divider=host:CreateTexture(nil,"ARTWORK")
    local detail=CreateFrame("Frame",nil,host); r.detail=detail
    r.empty=label(host,0,0,320,15,true); r.empty:SetJustifyH("CENTER")
    r.icon=detail:CreateTexture(nil,"ARTWORK"); r.icon:SetSize(46,46); r.icon:SetPoint("TOPLEFT",0,0)
    r.title=label(detail,58,0,290,18,true); r.title:SetWordWrap(true)
    r.subtitle=label(detail,58,26,290,12)
    r.value=label(detail,0,65,344,16,true)
    r.progress=CreateFrame("StatusBar",nil,detail,"BackdropTemplate")
    B:StorageSkin(r.progress,"slot"); r.progress:SetStatusBarTexture(H.eclipseBar); r.progress:SetMinMaxValues(0,1)
    r.track=CreateFrame("Frame",nil,detail,"BackdropTemplate")
    r.scroll=T:ScrollFrame(r.track)
    r.child=CreateFrame("Frame",nil,r.scroll)
    r.child:SetSize(280,1); r.scroll:SetScrollChild(r.child)
    r.description=label(r.child,0,0,280,14); r.description:SetWordWrap(true)
    for i=1,5 do
        r.actions[i]=H:Button(detail,"",0,0,150,function() self:RunRecordAction(i) end)
        r.actions[i].fsLabel.fsFontLimit=16; FS:ApplyFont(r.actions[i].fsLabel,13)
    end
    return r
end

local function drawDetails(r,row)
    local width,height=r.detail:GetWidth(),r.detail:GetHeight()
    art(r.icon,row)
    r.title:SetText(row.title)
    local y=H:TextHeight(r.title,width-58,2)+5
    local sub=row.subtitle or ""
    r.subtitle:SetText(sub); r.subtitle:SetShown(sub~="")
    if sub~="" then
        local h=H:TextHeight(r.subtitle,width-58,2)
        position(r.subtitle,58,y,width-58,h); y=y+h
    end
    y=math.max(y,46)+12
    local value=tostring(row.value or "")
    local meter=row.progressText or ""
    if meter~="" and meter~=value then value=(value~="" and value.."   ·   " or "")..meter end
    r.value:SetText(value); r.value:SetShown(value~="")
    if value~="" then
        local h=H:TextHeight(r.value,width,2)
        position(r.value,0,y,width,h); y=y+h+8
    end
    r.progress:SetShown(row.progress~=nil)
    if row.progress then
        position(r.progress,0,y,width,8); r.progress:SetValue(math.max(0,math.min(1,row.progress))); y=y+18
    end
    local actions=row.actions or {}
    local bottom=height
    local count=math.min(#actions,#r.actions)
    local buttonWidth=math.floor((width-8)/2)
    for i,b in ipairs(r.actions) do
        local a=actions[i]
        b:SetShown(a~=nil)
        if a then
            local w=i==count and i%2==1 and width or buttonWidth
            b:SetWidth(w); b:SetText(a.label); b:SetEnabled(a.enabled~=false)
            H:FitButton(b,2,30)
        end
    end
    for i=math.ceil(count/2)*2-1,1,-2 do
        local a,b=r.actions[i],i<count and r.actions[i+1]
        local h=math.max(a:GetHeight(),b and b:GetHeight() or 0)
        bottom=bottom-h
        position(a,0,bottom,a:GetWidth(),h)
        if b then position(b,buttonWidth+8,bottom,buttonWidth,h) end
        bottom=bottom-7
    end
    local description=row.description or ""
    if r.status then description=r.status.."\n\n"..description end
    r.track:SetShown(description~="")
    local viewport=math.max(40,bottom-y-20)
    position(r.track,0,y,width,viewport+20)
    position(r.scroll,12,10,width-34,viewport)
    r.child:SetWidth(width-34)
    r.description:SetWidth(width-34); r.description:SetText(description)
    r.description:SetHeight(0)
    local textHeight=r.description:GetStringHeight()+6
    r.description:SetHeight(textHeight); r.child:SetHeight(textHeight)
    T:SyncTextScroll(r.scroll,r.lastKey~=row.key and 0 or nil,r.child)
    r.lastKey=row.key
end

function C:DrawRecords()
    local r=self.records
    if not r or not r.filtered then return end
    local count=#r.filtered
    local first=(r.page-1)*r.perPage
    local pages=math.max(1,math.ceil(count/r.perPage))
    r.prev:SetEnabled(r.page>1); r.next:SetEnabled(r.page<pages)
    r.counter:SetText(r.page.." / "..pages.."   ·   "..count)
    local detail
    for i,b in ipairs(r.rows) do
        local row=i<=r.perPage and r.filtered[first+i] or nil
        b.entry=row; b:SetShown(row~=nil)
        if row then
            local selected=row.key==r.key
            if selected then detail=row end
            art(b.icon,row)
            b:SetText(row.title)
            local amount=row.header and "" or tostring(row.value or "")
            b.amount:SetText(amount); b.amount:SetShown(amount~="")
            local w=math.floor(b:GetWidth()*.33)
            H:TextHeight(b.amount,w,1); H:TextHeight(b.fsLabel,b:GetWidth()-53-(amount~="" and w or 0),1)
            B:StorageHighlight(b,selected,false)
        end
    end
    r.detail:SetShown(detail~=nil); r.empty:SetShown(not detail)
    if detail then drawDetails(r,detail)
    else r.empty:SetText(r.search:GetText()~="" and "No matches. Try another search." or empty[self.page]) end
    r.selected=detail
    self:PaintRecords(FS.Themes:Palette())
end

function C:LayoutRecords()
    local r=self.records
    if not r or self.page==1 then return end
    local left=math.floor(self.content:GetWidth()*.46)-14
    local right=self.content:GetWidth()-left-48
    position(r.list,12,12,left,408); position(r.divider,left+24,12,1,408)
    position(r.detail,left+36,14,right,404); position(r.empty,left+36,170,right,90)
    position(r.search,0,0,left-38,32); position(r.clear,left-32,0,32,32)
    position(r.prev,0,378,36,30); position(r.next,left-36,378,36,30); position(r.counter,40,380,left-80,26)
    local _,size=r.rows[1].fsLabel:GetFont()
    r.perPage=math.max(1,math.min(8,math.floor(332/math.max(40,(size or 14)+20))))
    local stride=math.floor(332/r.perPage)
    for i,b in ipairs(r.rows) do position(b,0,41+(i-1)*stride,left,stride-4) end
    if r.filtered then
        for i,row in ipairs(r.filtered) do if row.key==r.key then r.page=math.ceil(i/r.perPage); break end end
        self:DrawRecords()
    end
end

function C:TurnRecords(delta)
    local r=self.records
    if not r or not r.filtered then return end
    local page=r.page+delta
    if page<1 or page>math.ceil(#r.filtered/r.perPage) then return end
    r.page=page; r.key=r.filtered[(page-1)*r.perPage+1].key; r.status=nil
    self:DrawRecords()
end

function C:FilterRecords(reset)
    local r=self.records
    if not r or not r.data then return end
    local query=lower(r.search:GetText()):match("^%s*(.-)%s*$")
    if reset then r.status=nil; r.key=nil end
    local filtered,index={},nil
    for _,row in ipairs(r.data) do
        if query=="" or lower(row.title):find(query,1,true) or lower(row.subtitle or ""):find(query,1,true) then
            filtered[#filtered+1]=row
            if row.key==r.key then index=#filtered end
        end
    end
    r.filtered=filtered
    r.page=index and math.ceil(index/r.perPage) or 1
    r.key=filtered[index or 1] and filtered[index or 1].key
    r.placeholder:SetShown(query=="")
    self:DrawRecords()
end

function C:RefreshRecords()
    local r=self.records
    if not r or r.index~=self.page or not self:IsOpen() then return end
    r.pending=nil
    r.data=self[readers[self.page]](self)
    self:FilterRecords(false)
end

function C:QueueRecordRefresh()
    local r=self.records
    if not r or r.pending or not r.index then return end
    local token={}
    r.pending=token
    C_Timer.After(.08,function()
        if token==r.pending and self:CanOpen() then self:RefreshRecords() end
    end)
end

function C:RunRecordAction(index)
    local r=self.records
    local row=r and r.selected
    local action=row and row.actions and row.actions[index]
    if not action or action.enabled==false or not self:IsOpen() or not self:CanOpen() then return end
    local ok,message=pcall(action.run)
    r.status=ok and type(message)=="string" and message or (not ok and "This action is unavailable." or nil)
    self:RefreshRecords()
end

function C:ClearRecords()
    local r=self.records
    if not r then return end
    r.index=nil; r.key=nil; r.lastKey=nil; r.pending=nil; r.status=nil
    r.data=nil; r.filtered=nil; r.selected=nil
    for _,b in ipairs(r.rows) do b.entry=nil end
end

function C:OpenRecords(index)
    local r=self:CreateRecords()
    if r.index==index then return end
    r.index=index; r.search:SetText(""); r.placeholder:SetText("Search "..self.pages[index].name)
    self:LayoutRecords(); self:RefreshRecords()
end
