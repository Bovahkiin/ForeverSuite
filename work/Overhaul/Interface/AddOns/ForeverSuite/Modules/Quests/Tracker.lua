local _,FS=...
local Q,T,H=FS.modules.Quests,FS.Tools,FS.HUD
local function distanceText(row)
    return row.distance and (row.distance>=1000 and string.format("%.1fk",row.distance/1000) or math.floor(row.distance).."y") or ""
end
function Q:Track(row)
    if not row or not row.id or InCombatLockdown() then return end
    T:Call(C_QuestLog and C_QuestLog.AddQuestWatch,row.id)
    T:Call(C_SuperTrack and C_SuperTrack.SetSuperTrackedQuestID,row.id)
    self.focusID=row.id; self.trackerPage=1; self:UpdateTracker()
    if FS.modules.Map.FocusNavigation then FS.modules.Map:FocusNavigation(row.id) end
end
function Q:TrackerRows(lookup)
    local rows,data={},self:Data()
    for _,row in ipairs(self.rows) do if not data.hideComplete or not row.complete then rows[#rows+1]=row end end
    local route=data.smartRoute
    if route or data.nearby then
        local plan=route and self:RouteFor(rows,lookup)
        local focus=self.focusID or FS.Guide:TrackedQuest()
        table.sort(rows,function(a,b)
            if focus and a.id==focus then return b.id~=focus end
            if focus and b.id==focus then return false end
            if plan then
                local left,right=plan.rank[a.id] or math.huge,plan.rank[b.id] or math.huge
                if left~=right then return left<right end
            end
            if (a.distance or math.huge)~=(b.distance or math.huge) then return (a.distance or math.huge)<(b.distance or math.huge) end
            return a.index<b.index
        end)
    end
    return rows
end

-- The live tracker and the passive layout preview share the same three cards.
-- Paint these locally so preview palettes never change the playing character.
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local backdrop={bgFile=H.texture,edgeFile=H.texture,edgeSize=1}
local ink,muted,ready={.95,.94,1},{.8,.8,.89},{.43,.88,.68}
local function at(t,x,y) t:ClearAllPoints(); t:SetPoint("TOPLEFT",t:GetParent(),"TOPLEFT",x,-y) end
local function plate(f,bg,edge,opacity)
    f:SetBackdropColor(bg[1],bg[2],bg[3],opacity or 1)
    f:SetBackdropBorderColor(edge[1],edge[2],edge[3],1)
end
local function glyph(f,id,size)
    local t=f:CreateTexture(nil,"ARTWORK")
    t:SetTexture(icons..id..".png"); t:SetSize(size,size); t:SetPoint("CENTER")
    return t
end
local function label(f,size,bold,justify)
    local t=H:Label(f,"",0,0,100)
    if bold then t.fsFace=FS.boldFont end
    FS:ApplyFont(t,size,""); t:SetJustifyH(justify or "LEFT")
    return t
end
local function panel(parent,click)
    local f=CreateFrame(click and "Button" or "Frame",nil,parent,"BackdropTemplate")
    f:SetBackdrop(backdrop); f.fsThemeTransparent=true
    f:EnableMouse(not not click)
    if click then FS.Widgets:ClickOnce(f,click,{noHighlight=true}) end
    return f
end
local function paintButton(b,p,active)
    b.active=active
    local lit=active or b.hot
    plate(b,lit and p.selected or p.button,lit and p.accent or p.border)
    FS.Eclipse:TintIcon(b.icon,lit and ink or p.accent,b.fsArt)
end
local function button(f,id,click,help,size)
    local b=panel(f,click)
    b:SetSize(size,size); b.icon=glyph(b,id,size-8); b.fsArt=id
    if click then
        b:SetScript("OnEnter",function() b.hot=true; paintButton(b,FS.Themes:Palette(),b.active) end)
        b:SetScript("OnLeave",function() b.hot=nil; paintButton(b,FS.Themes:Palette(),b.active) end)
        if help then H:SetHelp(b,help) end
    end
    return b
end
local function hover(b)
    local row=b.row
    if not row then return end
    local p=FS.Themes:Palette()
    GameTooltip:SetOwner(b,"ANCHOR_LEFT"); GameTooltip:AddLine(row.title,unpack(p.secondary))
    if Q:Data().smartRoute then GameTooltip:AddLine(Q:RouteReason(row),.42,.85,1,true) end
    for _,line in ipairs(row.objectives) do GameTooltip:AddLine(line,1,1,1,true) end
    Q:PartyTooltip(b)
    GameTooltip:AddLine(FS.L.M_QUESTS_CLICK_TO_FOCUS_RIGHT_CLICK_FOR,.4,.8,1,true); GameTooltip:Show()
end
local function makeCard(f,live)
    local c=panel(f)
    c.stripe=c:CreateTexture(nil,"ARTWORK"); c.stripe:SetWidth(2)
    c.stripe:SetPoint("TOPLEFT",1,-1); c.stripe:SetPoint("BOTTOMLEFT",1,1)
    c.heading=CreateFrame(live and "Button" or "Frame",nil,c)
    c.heading:EnableMouse(live)
    if live then
        FS.Widgets:ClickOnce(c.heading,function(b) Q:Track(b.row) end)
        c.heading:SetScript("OnEnter",hover)
        c.heading:SetScript("OnLeave",function() Q.partyHover=nil; GameTooltip:Hide() end)
    end
    c.icon=glyph(c,"Target",17); c.rank=label(c,12,true,"CENTER")
    c.title=label(c,13,true)
    c.fold=button(c,"Minus",live and function()
        if not c.row or not c.row.id then return end
        local state=Q:Data().collapsed
        state[c.row.id]=not state[c.row.id]; Q:UpdateTracker(true)
    end,nil,22)
    c.map=button(c,"Map",live and function() Q:OpenQuestMap(c.row) end,FS.L.M_QUESTS_MAP,22)
    c.lines={}
    for j=1,3 do
        local line=label(c,12); c.lines[j]=line
        line.marker=glyph(c,"Dot",13)
    end
    c.progress=CreateFrame("StatusBar",nil,c)
    c.progress:SetStatusBarTexture(H.eclipseBar); c.progress:SetMinMaxValues(0,1)
    c.progress.bg=c.progress:CreateTexture(nil,"BACKGROUND"); c.progress.bg:SetAllPoints()
    c.percent=label(c,11,true)
    c.distance=label(c,11,true,"RIGHT")
    return c
end
local function populate(f,live)
    f:SetBackdrop(backdrop); f.fsThemeTransparent=true
    f.band=f:CreateTexture(nil,"BACKGROUND",nil,2)
    f.band:SetPoint("TOPLEFT",1,-1); f.band:SetPoint("TOPRIGHT",-1,-1)
    f.icon=glyph(f,"Scroll",22)
    f.title=label(f,14,true)
    f.count=label(f,12,true,"CENTER")
    f.log=button(f,"Book",live and function() Q:ShowWindow() end,FS.L.M_QUESTS_QUEST_LOG,28)
    f.route=button(f,"Compass",live and function() Q:ToggleRoute() end,FS:Tr("Q_ROUTE_HELP"),28)
    f.cards={}
    for i=1,3 do f.cards[i]=makeCard(f,live) end
    f.previous=button(f,"Chevron",live and function() Q.trackerPage=Q.trackerPage-1; Q:UpdateTracker(true) end,nil,26)
    f.previous.icon:SetTexCoord(1,0,0,1)
    f.next=button(f,"Chevron",live and function() Q.trackerPage=Q.trackerPage+1; Q:UpdateTracker(true) end,nil,26)
    f.page=label(f,12,true,"CENTER")
    f.empty=label(f,12,false,"CENTER"); f.empty:SetText(FS.L.M_QUESTS_NO_ACTIVE_QUESTS_EXPLORE_TO_FIND)
end
local function paintCard(c,p)
    local accent=c.row.complete and ready or c.focused and p.secondary or p.accent
    plate(c,c.focused and p.selected or p.card,c.focused and accent or p.border)
    c.stripe:SetColorTexture(unpack(accent))
    FS.Eclipse:TintIcon(c.icon,accent); c.rank:SetTextColor(unpack(accent))
    c.title:SetTextColor(unpack(ink)); c.distance:SetTextColor(unpack(p.secondary))
    c.percent:SetTextColor(unpack(accent))
    c.progress.bg:SetColorTexture(unpack(p.sidebar)); c.progress:SetStatusBarColor(unpack(accent))
    for _,line in ipairs(c.lines) do
        line.marker:SetVertexColor(unpack(line.done and ready or p.accent))
        line:SetTextColor(unpack(line.done and ready or muted))
    end
    paintButton(c.map,p); paintButton(c.fold,p)
end
local function paint(f,p)
    plate(f,p.surface,p.border,FS.Themes.editor and FS.Themes.editor.opacity/100)
    f.band:SetColorTexture(unpack(p.headerTop))
    FS.Eclipse:TintIcon(f.icon,p.accent); f.title:SetTextColor(unpack(ink))
    f.count:SetTextColor(unpack(p.accent)); f.page:SetTextColor(unpack(p.accent))
    f.empty:SetTextColor(unpack(muted))
    paintButton(f.route,p,f.routed); paintButton(f.log,p)
    paintButton(f.next,p); paintButton(f.previous,p)
    for _,c in ipairs(f.cards) do if c.row then paintCard(c,p) end end
end
function Q:RefreshTrackerTheme()
    if self.tracker then paint(self.tracker,FS.Themes:Palette()) end
end
local function progress(row)
    if row.complete then return 1 end
    if #row.details==0 then return end
    local sum=0
    for _,o in ipairs(row.details) do
        sum=sum+(o.done and 1 or o.have and o.need and o.need>0 and math.max(0,math.min(1,o.have/o.need)) or 0)
    end
    return sum/#row.details
end
local function layoutCard(c,width,size,rank)
    local row,folded=c.row,c.folded
    local numbered=rank and not row.complete and not c.focused
    local icon=row.complete and "Check" or c.focused and "Pin" or "Target"
    c.icon:SetTexture(icons..icon..".png"); c.icon:SetShown(not numbered)
    local leading=math.max(32,2*size+4)
    at(c.icon,10,10)
    c.rank:SetShown(not not numbered)
    if numbered then
        c.rank:SetText(rank); at(c.rank,4,9); H:TextHeight(c.rank,leading-6,1)
    end
    c.fold.icon:SetTexture(icons..(folded and "Plus" or "Minus")..".png")
    c.fold:SetShown(row.id~=nil); c.map:SetShown(row.id~=nil and not folded)
    at(c.fold,width-29,7); at(c.map,width-55,7)
    local room=width-(not row.id and 6 or folded and 34 or 60)
    c.title:SetText(row.title); at(c.title,leading,9)
    local y=math.max(35,17+H:TextHeight(c.title,room-leading,2))
    at(c.heading,4,2); c.heading:SetSize(room-4,y-4)
    for j,line in ipairs(c.lines) do
        local detail=row.details[j]
        local show=not folded and (j==1 or detail~=nil)
        line:SetShown(show); line.marker:SetShown(show)
        if show then
            line.done=row.complete or detail and detail.done
            line.marker:SetTexture(icons..(line.done and "Check" or "Dot")..".png")
            line:SetText(detail and detail.text or (row.complete and FS.L.M_QUESTS_READY_TO_TURN_IN or FS.L.M_QUESTS_OPEN_THE_QUEST_LOG_FOR_DETAILS))
            at(line.marker,12,y+math.max(0,(size-12)/2)); at(line,leading,y)
            y=y+H:TextHeight(line,width-leading-10,3)+3
        end
    end
    local bar=not folded and c.fraction~=nil
    c.percent:SetShown(bar); c.progress:SetShown(bar); c.distance:SetShown(not folded and row.distance~=nil)
    if bar or c.distance:IsShown() then
        local left=math.max(39,size*2.9)
        local right=row.distance and math.max(48,size*3.8) or 0
        local height=0
        if row.distance then
            at(c.distance,width-right-10,y+3)
            height=H:TextHeight(c.distance,right,1)
        end
        if bar then
            c.percent:SetText(math.floor(c.fraction*100+.5).."%"); at(c.percent,12,y+3)
            height=math.max(height,H:TextHeight(c.percent,left,1))
            c.progress:SetSize(width-left-right-24,4); at(c.progress,left+13,y+1+height/2)
            c.progress:SetValue(c.fraction)
        end
        y=y+height+4
    end
    c:SetSize(width,y+(folded and 1 or 8))
end
local function layout(f,p)
    local _,size=f.title:GetFont(); size=size or 14
    local width=math.max(308,size*22)
    f:SetWidth(width)
    f.title:SetText(f.routed and FS:Tr("Q_ORDER") or FS.L.M_QUESTS_QUEST_OBJECTIVES)
    f.count:SetText(f.total)
    local countWidth=math.max(34,size*2.5)
    local header=math.max(46,H:TextHeight(f.title,width-122-countWidth,2)+14)
    f.band:SetHeight(header-1)
    H:TextHeight(f.count,countWidth,1)
    at(f.title,41,(header-f.title:GetHeight())/2); at(f.count,width-countWidth-77,(header-f.count:GetHeight())/2)
    at(f.icon,11,header/2-11); at(f.log,width-37,header/2-14); at(f.route,width-70,header/2-14)
    local y=header+6
    for i,c in ipairs(f.cards) do
        c:SetShown(c.row~=nil)
        if c.row then
            at(c,8,y); layoutCard(c,width-16,size,f.routed and (f.current-1)*3+i)
            y=y+c:GetHeight()+6
        end
    end
    f.empty:SetShown(f.total==0)
    if f.total==0 then at(f.empty,14,y+10); y=y+H:TextHeight(f.empty,width-28,3)+20 end
    local pages=math.ceil(f.total/3)
    f.page:SetShown(pages>1); f.previous:SetShown(pages>1); f.next:SetShown(pages>1)
    if pages>1 then
        f.page:SetText(f.current.."  /  "..pages)
        local height=math.max(26,H:TextHeight(f.page,width-88,1))
        at(f.previous,8,y+height/2-13); at(f.next,width-34,y+height/2-13)
        at(f.page,44,y+(height-f.page:GetHeight())/2); y=y+height+6
    end
    f:SetHeight(y+2); paint(f,p)
end
-- Compare visible fields without serializing every objective on every movement
-- tick. Refresh the row reference for map and party tools even on cache hits.
local function bind(c,row,focus,collapsed)
    local old=c.row
    c.row=row; c.heading.row=row
    if not row then return old~=nil end
    local folded=row.id and collapsed and collapsed[row.id]
    local focused=focus~=nil and focus==row.id
    local fraction=progress(row)
    local changed=not old or c.questID~=row.id or c.caption~=row.title or c.complete~=row.complete
        or c.hasDistance~=(row.distance~=nil) or folded~=c.folded or focused~=c.focused or fraction~=c.fraction
    for j,line in ipairs(c.lines) do
        local detail=row.details[j]
        local text,done=detail and detail.text,detail and detail.done
        if text~=line.objective or done~=line.finished then
            line.objective,line.finished=text,done
            changed=true
        end
    end
    c.questID,c.caption,c.complete,c.hasDistance=row.id,row.title,row.complete,row.distance~=nil
    c.folded,c.focused,c.fraction=folded,focused,fraction
    local caption=distanceText(row)
    if c.distance:GetText()~=caption then c.distance:SetText(caption) end
    return changed
end
local examples={
    {id=1,title="The Lost Signal",distance=72,details={
        {text="Find the outpost",done=true},{text="Recover crystals  4 / 8",have=4,need=8}}},
    {id=2,title="Along the Ridge",distance=418,details={{text="Survey the pass  1 / 3",have=1,need=3}}},
    {id=3,title="A Safe Return",distance=1260,complete=true,details={}},
}
function Q:DrawTrackerSample(parent,theme)
    local f=parent.trackerSample
    if not f then
        f=panel(parent); parent.trackerSample=f
        f:SetPoint("TOP",parent,"TOP"); populate(f,false)
        f.current,f.total,f.routed=1,#examples,true
        for i,c in ipairs(f.cards) do bind(c,examples[i],1) end
    end
    layout(f,FS.Themes:Palette(theme))
    f:SetScale(math.max(.01,math.min(parent:GetWidth()/f:GetWidth(),parent:GetHeight()/f:GetHeight())))
    f:Show()
    return f
end
local function tickPins(_,elapsed)
    Q.pinElapsed=(Q.pinElapsed or 0)+elapsed
    if Q.pinElapsed>=(FS.Performance.reduced and .8 or .2) then Q.pinElapsed=0; Q:UpdateQuestPins() end
end
function Q:SyncPinTicker()
    if not self.tracker then return end
    local data=self:Data()
    local active=FS:IsModuleEnabled(self.name) and self:TrackerEnabled() and (data.minimap or data.worldMap)
        and self.rows and #self.rows>0
    local script=active and tickPins or nil
    if self.tracker:GetScript("OnUpdate")~=script then
        self.pinElapsed=0
        self.tracker:SetScript("OnUpdate",script)
    end
end
function Q:CreateTracker()
    if self.tracker then return self.tracker end
    local f=CreateFrame("Frame","ForeverSuiteQuestTracker",UIParent,"BackdropTemplate"); self.tracker=f
    f:SetSize(308,352); f:SetFrameStrata("MEDIUM"); f:SetClampedToScreen(true); f:EnableMouse(true)
    if Minimap then f:SetPoint("TOPRIGHT",Minimap,"BOTTOMRIGHT",0,-42) else f:SetPoint("TOPRIGHT",-26,-260) end
    populate(f,true)
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel",function(_,delta) self.trackerPage=math.max(1,(self.trackerPage or 1)-delta); self:UpdateTracker(true) end)
    FS.Layout:Register("QuestTracker",f,FS.L.M_QUESTS_QUEST_OBJECTIVES); return f
end
function Q:UpdateTracker(useRows)
    if not FS:IsModuleEnabled(self.name) or not self:TrackerEnabled() then
        if self.tracker then FS.Visibility:SetShown("QuestTracker",self.tracker,false) end
        return
    end
    local f=self:CreateTracker(); FS.Visibility:SetShown("QuestTracker",f,true)
    if not useRows then self:Build() end
    local rows=self:TrackerRows(); local pages=math.max(1,math.ceil(#rows/3))
    self.trackerPage=math.max(1,math.min(self.trackerPage or 1,pages))
    local data=self:Data()
    local generation=FS.fontGeneration or 0
    local dirty=self.trackerSignature~=generation or f.total~=#rows or f.current~=self.trackerPage or f.routed~=data.smartRoute
    f.current,f.total,f.routed=self.trackerPage,#rows,data.smartRoute
    for i,c in ipairs(f.cards) do
        if bind(c,rows[(f.current-1)*3+i],self.focusID,data.collapsed) then dirty=true end
    end
    if dirty then
        layout(f,FS.Themes:Palette())
        self.trackerSignature=generation
    end
end
