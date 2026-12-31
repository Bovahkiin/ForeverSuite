local _,FS=...
local G,T=FS.Guide,FS.Tools
local floor,min,max=math.floor,math.min,math.max
local function toggle(f,on)
    f:SetEnabled(on); f:SetAlpha(on and 1 or .42)
end
local function meter(t,width,fraction)
    t:SetShown(fraction and fraction>0 or false)
    t:SetWidth(max(1,width*min(1,fraction or 0)))
end
local function pager(list,index,size,override)
    local pages=max(1,math.ceil(#list/size))
    local page=max(1,min(pages,override or math.ceil(index/size)))
    return (page-1)*size,page,pages
end
local function area(c)
    return c.chapter.subtitle or (c.chapter.min and ("Levels "..c.chapter.min.."–"..c.chapter.max)) or ""
end
local function iconFor(s)
    return s.finished and "Check" or s.icon or ({travel="Mount",explore="Compass",train="Book",
        dungeon="Skull",quest="Scroll",tip="Star"})[s.kind] or "Flag"
end
local function onHide(frame)
    if not G.active or G.switching or not UIParent:IsShown() then return end
    -- Moving to a different page must not end the current route. Closing
    -- the planner with its own X still dismisses the guide entirely.
    if frame.fsToolDock and (FS.window.embeddedPage~=frame or not FS.window:IsShown()) then
        if InCombatLockdown() then
            -- The card already exists. Keep the current step until the
            -- normal post-combat refresh can rebuild the full view.
            G.db.compact=true
            G:CombatCard(true)
            G.card:Show()
        else G:Open(nil,true) end
    else G:Close() end
end
-- CloseSpecialWindows hides *all* listed frames. Register one empty frame
-- instead of the live guide, so the route never has to be torn down and
-- recreated when another window consumes Escape. Avoid changing bindings
-- or sorting Blizzard's protected game-menu handlers from addon code.
local panelSlots={"left","center","right","doublewide","fullscreen"}
local function foregroundOpen(proxy)
    for _,name in pairs(UISpecialFrames) do
        local f=_G[name]
        if f and f~=proxy and f.IsShown and not (f.IsForbidden and f:IsForbidden()) and f:IsShown() then return true end
    end
    local getPanel=_G.GetUIPanel
    if getPanel then
        for _,slot in ipairs(panelSlots) do
            local f=getPanel(slot)
            if f and (f.IsForbidden and f:IsForbidden() or f:IsShown()) then return true end
        end
    end
    local loot=_G.LootFrame
    return loot and not (loot.IsForbidden and loot:IsForbidden()) and loot:IsShown()
end
local function guideEscape()
    local proxy=CreateFrame("Frame","ForeverSuiteGuideEscape",UIParent)
    proxy:Hide()
    local blocked=false
    local function rearm()
        blocked=false
        if G.active and not proxy:IsShown() then proxy:Show() end
    end
    local function block()
        if not G.active or blocked then return end
        blocked=true
        -- Sit out this pass completely, so a later native handler (e.g.
        -- loot under the cursor) can still claim the same Escape.
        if proxy:IsShown() then proxy:Hide() end
        C_Timer.After(0,rearm)
    end
    local function watch(frame)
        if frame and frame.HookScript and not (frame.IsForbidden and frame:IsForbidden()) then
            frame:HookScript("OnHide",block)
        end
    end
    -- Native bags close first. At the end of CloseAllBags the other
    -- panels are still visible, regardless of special-frame iteration order.
    watch(ContainerFrameCombinedBags)
    for i=1,NUM_CONTAINER_FRAMES or 5 do watch(_G["ContainerFrame"..i]) end
    local snapshot=hooksecurefunc and type(_G.CloseAllBags)=="function"
    if snapshot then
        hooksecurefunc("CloseAllBags",function()
            if G.active and not blocked and foregroundOpen(proxy) then block() end
        end)
    end
    -- Standalone CloseSpecialWindows calls can hide earlier FS2 windows
    -- before our turn. The native snapshot already covers other addons.
    for _,name in pairs(UISpecialFrames) do
        if not snapshot or type(name)=="string" and name:sub(1,#FS.name)==FS.name then watch(_G[name]) end
    end
    UISpecialFrames[#UISpecialFrames+1]=proxy:GetName()
    proxy:SetScript("OnHide",function(self)
        if not G.active or blocked or self:IsShown() or not UIParent:IsShown() then return end
        if not G.switching and not foregroundOpen(self) and not G.planner.fsEmbeddedInConfig then
            if G.planner:IsShown() and G.automation and G.automation:IsShown() then G.automation:Hide()
            elseif G.planner:IsShown() and G.planner.confirm:IsShown() then G.planner.confirm:Hide()
            else G:Close(); return end
        end
        self:Show()
    end)
    return proxy
end
local function safe(callback)
    return function()
        if InCombatLockdown() then return end
        callback()
    end
end
local function label(t,s)
    t:SetText(s or "")
    if t.SetWordWrap then t:SetWordWrap(false) end
end
local function help(b,fn)
    b:SetScript("OnEnter",function(self)
        local text=fn()
        if not GameTooltip or not text or text=="" then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:ClearLines()
        GameTooltip:AddLine(text,1,1,1,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function(self)
        if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
end

-- Map art comes from the current client. Missing art uses a labelled itinerary
-- instead of fabricating the geography or attaching a pin to another map.
local function tiles(map,id)
    if map.loaded==id and id then return true end
    map.loaded=nil
    for _,t in ipairs(map.tiles) do t:Hide() end
    if not id or not C_Map then return end
    local layers=T:Call(C_Map.GetMapArtLayers,id)
    local layer=type(layers)=="table" and layers[1]
    if not layer then return end
    local w,h,tw,th=layer.layerWidth,layer.layerHeight,layer.tileWidth,layer.tileHeight
    if not (T:Number(w) and T:Number(h) and T:Number(tw) and T:Number(th) and min(w,h,tw,th)>0) then return end
    local files=T:Call(C_Map.GetMapArtLayerTextures,id,1)
    if type(files)~="table" or #files==0 or #files>128 then return end
    local cols=math.ceil(w/tw)
    local scale=min(412/w,265/h)
    map.w,map.h=w*scale,h*scale
    map.x,map.y=(414-map.w)/2,(267-map.h)/2
    for _,file in ipairs(files) do
        if not T:Number(file) or file<=0 then return end
    end
    for i,file in ipairs(files) do
        local x,y=(i-1)%cols*tw,floor((i-1)/cols)*th
        if y>=h then break end
        local u,v=min(tw,w-x),min(th,h-y)
        local tile=map.tiles[i] or map:CreateTexture(nil,"ARTWORK")
        map.tiles[i]=tile
        tile:ClearAllPoints(); tile:SetPoint("TOPLEFT",map.x+x*scale,-map.y-y*scale)
        tile:SetSize(u*scale,v*scale); tile:SetTexture(file)
        tile:SetTexCoord(0,u/tw,0,v/th); tile:SetAlpha(.87); tile:Show()
    end
    map.loaded=id
    return true
end
local function location(map,x,y)
    return max(16,min(398,map.x+x*map.w)),max(16,min(251,map.y+y*map.h))
end
local function drawMap(f,c,offset)
    local map=f.map
    local id=c.step.map or c.chapter.map
    local geo=tiles(map,id)
    local info=geo and T:Call(C_Map.GetMapInfo,id)
    local name=type(info)=="table" and T:Text(info.name) or ""
    local player=geo and id==c.map and c.x and c.y
    map.player:SetShown(not not player)
    if player then
        local x,y=location(map,c.x,c.y)
        map.player:ClearAllPoints(); map.player:SetPoint("CENTER",map,"TOPLEFT",x,-y)
    end
    local occupied={}
    label(f.mapTitle,geo and (name~="" and name or c.chapter.title) or "Route overview")
    label(f.mapType,geo and "ZONE MAP" or "ITINERARY")
    for _,b in ipairs(map.dots) do b:Hide(); b.name:Hide() end
    local function marker(i)
        local b,s=map.dots[i],c.steps[offset+i]
        if not s or s.review then return end
        local x,y=62+(i-1)%3*144,i<=3 and 62 or 181
        if geo then
            if s.map~=id or not s.x or not s.y then return end
            x,y=location(map,s.x,s.y)
            for _,p in ipairs(occupied) do if (p[1]-x)^2+(p[2]-y)^2<32^2 then return end end
            occupied[#occupied+1]={x,y}
        else
            b.name:ClearAllPoints(); b.name:SetPoint("CENTER",map,"TOPLEFT",x,-y-42)
            b.name:SetText(s.title); b.name:Show()
        end
        b:ClearAllPoints(); b:SetPoint("CENTER",map,"TOPLEFT",x,-y)
        b.caption:SetText(offset+i); b.index=offset+i
        f.style(b,b.index==c.current)
        b:Show()
    end
    local active=c.current-offset
    if active>=1 and active<=6 then marker(active) end
    for i=1,6 do if i~=active then marker(i) end end
end

function G:BuildWindow()
    local pal,paper,muted,green,gold,purple,box,line,art,icon,text,button,window,paint,assets=FS:GuideWidgets()
    local function click(p,s,x,y,w,h,fn,primary)
        return button(p,s,x,y,w,h,safe(fn),primary)
    end
    local bold=FS.boldFont
    local function style(b,selected)
        paint(b,selected and pal.selected or pal.card,selected and purple or pal.border)
        local t=b.caption or b.title
        if t then t:SetTextColor(unpack(selected and purple or paper)) end
    end
    local function swap(t,key) t:SetTexture(assets.."Eclipse\\Icons\\"..key..".png") end
    local function row(p,x,y,w,h,fn)
        local r
        r=click(p,nil,x,y,w,h,function() if r.index then fn(r.index) end end)
        r.icon=icon(r,"Compass",10,(h-26)/2,26)
        r.title=text(r,"",44,5,w-52,20,13,paper,bold)
        r.sub=text(r,"",44,25,w-52,18,11,muted)
        help(r,function() return r.tip end)
        return r
    end
    local function pages(p,y,w,key)
        local bar={}
        bar.prev=click(p,"<",10,y,34,29,function() self[key]=bar.page-1; self:Draw() end)
        bar.next=click(p,">",w-44,y,34,29,function() self[key]=bar.page+1; self:Draw() end)
        bar.text=text(p,"",45,y,w-90,29,12,muted,bold,"CENTER")
        p:EnableMouseWheel(true)
        p:SetScript("OnMouseWheel",function(_,d)
            if not InCombatLockdown() then self[key]=bar.page+(d<0 and 1 or -1); self:Draw() end
        end)
        return bar
    end
    local function go()
        local s=self.ctx.step
        if s.row then FS.modules.Quests:OnSelect(s.row) else self:Advance() end
    end
    local function nextCard()
        local c=self.ctx
        if c.next then self:Select(c.current==1 and 2 or 1) else self:Open(nil,false) end
    end
    local function nextStep() self:Advance(true) end
    local function back() self:Back() end
    local function pin() self:Pin() end
    local function quest() self:Review() end
    local a=window("ForeverSuiteGuideCard",358,375,true)
    local f=window("ForeverSuiteGuidePlanner",1048,662,true)
    self.card,self.planner=a,f
    self.escapeFrame=guideEscape()
    f.style,f.swap=style,swap
    a:SetFrameStrata("MEDIUM")
    a:SetPoint("LEFT",UIParent,"LEFT",28,34); f:SetPoint("CENTER")
    a:SetScript("OnHide",onHide); f:SetScript("OnHide",onHide)
    a:SetScript("OnDragStart",safe(function() a.fsDirectDragging=true; a:StartMoving() end))
    a:SetScript("OnDragStop",function() a:StopMovingOrSizing(); a.fsDirectDragging=nil; FS.Layout:Save("GuideCard",a) end)
    a.fsFitScale=function(_,scale) return min(scale,(UIParent:GetWidth()-20)/358,(UIParent:GetHeight()-20)/375) end
    FS.Layout:Register("GuideCard",a,"Guide step")
    art(a,1,1,356,58,.55); line(a,1,1,3,58,purple)
    icon(a,"Seal",10,8,42)
    a.title=text(a,"",59,5,252,26,17,paper,bold)
    a.subtitle=text(a,"",60,29,249,20,11,gold,bold)
    local body=box(a,9,65,340,300,pal.surface)
    a.body=body
    local card=box(body,0,0,340,173,pal.card)
    line(card,1,1,3,171,purple)
    a.icon=icon(card,"Scroll",12,11,32)
    a.step=text(card,"",54,6,267,16,11,purple,bold)
    a.name=text(card,"",54,23,274,24,15,paper,bold)
    a.detail=text(card,"",14,51,312,55,13,muted)
    a.travel=text(card,"",14,106,312,20,12,gold,bold)
    a.progress=text(card,"",14,127,312,21,12,paper,bold)
    line(card,14,154,312,5,pal.border); a.meter=line(card,14,154,1,5,purple)
    card:EnableMouse(true)
    help(card,function() return f.tip end)
    a.next=click(body,nil,0,180,340,43,nextCard)
    a.nextIcon=icon(a.next,"Arrow",10,9,24)
    a.nextLabel=text(a.next,"",44,2,286,16,10,gold,bold)
    a.nextTitle=text(a.next,"",44,17,286,21,13,paper,bold)
    a.back=click(body,"Back",0,230,70,31,back)
    a.pin=click(body,"Pin",76,230,61,31,pin)
    a.later=click(body,"Later",143,230,76,31,nextStep)
    a.go=click(body,"Done",225,230,115,31,go,true)
    a.planner=click(body,"Open route planner",0,268,340,32,function() self:Open(nil,false) end)

    art(f,1,1,1046,87,.62); line(f,1,1,3,87,purple)
    icon(f,"Seal",18,13,58)
    text(f,"Route Planner",88,10,380,36,24,paper,FS.displayFont)
    f.subtitle=text(f,"",89,46,421,23,13,gold,bold)
    f.tabs={}
    for i,t in ipairs(self.tabs) do
        f.tabs[i]=click(f,t.key=="daily" and "Daily & Weekly" or t.title,515+158*(i-1),24,150,38,function() self:Open(t.key,false) end)
    end
    f.modes={}
    for i,m in ipairs(self.modes) do
        f.modes[i]=click(f,m.title,14+107*(i-1),98,101,32,function()
            self.db.mode=m.key; self:Refresh()
        end)
    end
    f.period=text(f,"",18,98,315,32,14,gold,bold)
    f.pickups=click(f,"Pickups only",14,98,156,32,function()
        local key=self.ctx.chapter.id=="weekly" and "weeklyOnly" or "pickupsOnly"
        self[key]=not self[key]; self.stepPage=nil; self:Refresh()
    end)
    f.rescan=click(f,"Refresh offers",177,98,148,32,function() self:RescanDailies() end)
    help(f.pickups,function() return "Show only quests WoW has offered that you have not accepted." end)
    help(f.rescan,function()
        local scan=self.dailyScan
        return "Check zone maps and quest lines again. Some quests only appear at their NPC."..
            (scan and #scan.ids>0 and ("\n"..#scan.ids.." maps in this scan.") or "")
    end)
    f.auto=click(f,"Follow level",335,98,126,32,function() self:SetChapter() end)
    f.nav=click(f,"Automation",470,98,126,32,function() self:ShowAutomation() end)
    f.party=click(f,"Group sync",605,98,142,32,function()
        self.db.share=not self.db.share; self:Refresh()
    end)
    help(f.party,function() return "Share up to 10 active quest IDs and progress with other consenting FS2 party members. No raids or instance groups." end)
    f.reset=click(f,"Reset route",756,98,122,32,function() f.confirm:Show() end)
    f.compact=click(f,"Show step card",887,98,147,32,function() self:Open(nil,true) end,true)
    local left=box(f,14,141,238,506,pal.sidebar)
    f.heading=text(left,"",14,8,206,27,16,paper,bold)
    f.chapters={}
    for i=1,6 do f.chapters[i]=row(left,9,42+55*(i-1),220,50,function(index) self:SetChapter(index) end) end
    f.leftPager=pages(left,376,238,"chapterPage")
    line(left,13,417,212,1,pal.border)
    f.xpLabel=text(left,"",14,429,208,20,12,gold,bold)
    line(left,14,455,210,6,pal.border); f.xp=line(left,14,455,1,6,purple)
    f.xpValue=text(left,"",14,468,210,23,12,muted,bold)
    local mid=box(f,262,141,440,506,pal.card)
    f.mapTitle=text(mid,"",14,7,288,28,16,paper,bold)
    f.mapType=text(mid,"",301,8,125,24,11,gold,bold,"RIGHT")
    local map=box(mid,13,42,414,267,pal.surface)
    f.map=map; map.tiles={}; map.dots={}
    art(map,1,1,412,265,.25)
    map.player=line(map,0,0,9,9,green)
    map.player:SetDrawLayer("OVERLAY")
    for i=1,6 do
        local b
        b=click(map,"",0,0,30,30,function() self:Select(b.index) end)
        b.name=text(map,"",0,0,122,38,12,paper,bold,"CENTER")
        help(b,function() local s=self.ctx.steps[b.index]; return s and s.title end)
        map.dots[i]=b
    end
    f.icon=icon(mid,"Compass",14,322,31)
    f.name=text(mid,"",54,316,372,25,16,paper,bold)
    f.travel=text(mid,"",54,341,372,21,12,gold,bold)
    f.detail=text(mid,"",15,364,410,62,13,muted)
    f.note=text(mid,"",15,428,410,34,12,green,bold)
    f.progress=text(mid,"",15,462,410,20,12,paper,bold)
    line(mid,15,488,410,5,pal.border); f.meter=line(mid,15,488,1,5,purple)
    mid:EnableMouse(true)
    help(mid,function() return f.tip end)
    local right=box(f,712,141,322,506,pal.sidebar)
    text(right,"Route steps",14,8,146,27,16,paper,bold)
    f.count=text(right,"",158,8,149,27,12,purple,bold,"RIGHT")
    f.rows={}
    for i=1,6 do f.rows[i]=row(right,9,42+(i-1)*55,304,50,function(index) self:Select(index) end) end
    f.rightPager=pages(right,376,322,"stepPage")
    f.back=click(right,"Back",10,416,70,34,back)
    f.pin=click(right,"Pin",86,416,71,34,pin)
    f.later=click(right,"Later",163,416,72,34,nextStep)
    f.go=click(right,"Done",241,416,71,34,go,true)
    f.log=click(right,"Quest log",10,458,136,35,quest)
    f.resume=click(right,"Resume route",152,458,160,35,function()
        local c=self.ctx; self.db.focus[c.scope]=nil
        for _,s in ipairs(c.steps) do self.db.skip[c.scope][s.uid]=nil end
        self.stepPage=nil; self:Refresh()
    end)
    help(f.resume,function() return "Recheck the current chapter and restore all steps set aside with Later." end)
    local confirm=box(f,304,231,440,177,pal.surface)
    f.confirm=confirm; confirm:EnableMouse(true); confirm:SetFrameLevel(f:GetFrameLevel()+20)
    text(confirm,"Reset this route?",19,14,399,29,18,paper,bold)
    text(confirm,"Clear this route's manual checkmarks, skips and saved position for this character. Your quests and reputation stay intact.",19,49,397,64,13,muted)
    click(confirm,"Cancel",18,122,193,35,function() confirm:Hide() end)
    click(confirm,"Reset",227,122,193,35,function() confirm:Hide(); self:Reset() end,true)
    confirm:Hide()
end

local function pageUI(bar,page,pages)
    bar.page=page; bar.text:SetText(page.." / "..pages)
    toggle(bar.prev,page>1); toggle(bar.next,page<pages)
end
function G:UpdateXP()
    local f=self.planner
    local xp,cap=T:Call(UnitXP,"player"),T:Call(UnitXPMax,"player")
    local rest=T:Call(GetXPExhaustion)
    if self.ctx.level>=60 then
        f.xpLabel:SetText("LEVEL 60"); f.xpValue:SetText("Leveling goal reached"); meter(f.xp,210,1)
    elseif T:Number(xp) and T:Number(cap) and cap>0 then
        f.xpLabel:SetText("NEXT LEVEL     "..floor(100*xp/cap).."%")
        label(f.xpValue,xp.." / "..cap.." XP"..(T:Number(rest) and rest>0 and "  ·  +"..rest.." rested" or ""))
        meter(f.xp,210,xp/cap)
    else
        f.xpLabel:SetText("LEVEL "..self.ctx.level); f.xpValue:SetText("XP unavailable"); meter(f.xp,210,0)
    end
end
function G:UpdateTravel(hint)
    local c=self.ctx
    c.travel=hint
    local msg=hint or c.chapter.title
    label(self.card.travel,msg); label(self.planner.travel,msg)
end
function G:CombatCard(on)
    local a=self.card
    a.body:SetShown(not on)
    a:SetHeight(on and 60 or 375)
    if on and self.ctx then
        label(a.title,self.ctx.step.title); label(a.subtitle,self.ctx.step.progress or self.ctx.step.action)
    end
end
local function plannerRows(self,f,c,db)
    for i,t in ipairs(self.tabs) do f.style(f.tabs[i],t.key==c.tab) end
    local leveling=c.tab=="level"
    for i,m in ipairs(self.modes) do
        f.modes[i]:SetShown(leveling); f.style(f.modes[i],m.key==db.mode)
    end
    local weekly=c.chapter.id=="weekly"
    local offers=c.tab=="daily" and (c.chapter.id=="daily" or weekly)
    f.period:SetShown(not leveling and not offers)
    f.pickups:SetShown(offers); f.rescan:SetShown(offers)
    if offers then
        local scanning=self.dailyScan and not self.dailyScan.finished
        local filtered=self[weekly and "weeklyOnly" or "pickupsOnly"]
        local count=weekly and c.weeklyCount or c.pickupCount
        f.pickups.caption:SetText(filtered and (weekly and "Show all weeklies" or "Show all dailies") or "Pickups only  ·  "..count)
        f.style(f.pickups,filtered)
        f.rescan.caption:SetText(scanning and "Checking maps..." or "Refresh offers")
        toggle(f.rescan,not scanning)
    end
    label(f.period,c.tab=="rep" and "Faction progress" or area(c))
    f.auto.caption:SetText(leveling and "Follow level" or "Auto select")
    f.style(f.auto,not c.pinned)
    f.style(f.nav,not db.auto.paused and (db.auto.accept or db.auto.turnin or db.auto.gossip))
    f.style(f.party,db.share)
    f.nav.caption:SetText(db.auto.paused and "Auto  ·  Paused" or "Automation")
    f.party.caption:SetText(db.share and "Group sync  ·  On" or "Group sync  ·  Off")
    label(f.subtitle,"Level "..c.level.."  "..(c.raceName or "").." "..(c.className or "").."   /   "..(c.faction or "").."   /   "..(self.catalog and "FS2" or "Log only"))
    f.heading:SetText(leveling and "Your journey" or c.tab=="daily" and "Activities" or "Factions")
    local start,page,pages=pager(c.chapters,c.index,6,self.chapterPage)
    pageUI(f.leftPager,page,pages)
    for i,b in ipairs(f.chapters) do
        local v=c.chapters[start+i]
        b:SetShown(v~=nil); b.index=v and start+i
        if v then
            f.style(b,b.index==c.index); f.swap(b.icon,v.icon or "Compass")
            local sub=v.subtitle or "Levels "..tostring(v.min).."–"..tostring(v.max)
            b.title:SetFont(FS.boldFont,#v.title>22 and 11 or 13,"")
            label(b.title,v.title); label(b.sub,sub)
            b.tip=v.title.."  ·  "..sub.."\n"..(v.summary or "")
        end
    end
    self:UpdateXP()
    start,page,pages=pager(c.steps,c.current,6,self.stepPage)
    pageUI(f.rightPager,page,pages)
    label(f.count,c.remaining.." open  ·  "..c.deferred.." later")
    for i,b in ipairs(f.rows) do
        local v=c.steps[start+i]
        b:SetShown(v~=nil); b.index=v and start+i
        if v then
            f.style(b,b.index==c.current); f.swap(b.icon,iconFor(v))
            label(b.title,v.title)
            local state=v.finished and "Done" or v.later and "Later" or v.action
            label(b.sub,state..(v.progress and "  ·  "..v.progress or ""))
            b.tip=v.title.."\n"..(v.detail or "")..(v.progress and "\n"..v.progress or "")..(v.note and "\n"..v.note or "")
        end
    end
    drawMap(f,c,start)
end
function G:Draw()
    if not self.card then self:BuildWindow() end
    local a,f,c,db=self.card,self.planner,self.ctx,self.db
    local s,chapter=c.step,c.chapter
    local current=db.compact and a or f
    if not db.compact then plannerRows(self,f,c,db) end
    local progress=s.pickup and area(c) or s.progress or (c.finished.." finished   ·   "..c.remaining.." open")
    local note=s.party or c.warning or s.note or chapter.summary or ""
    f.tip=s.title.."\n"..(s.detail or "").."\n"..progress.."\n"..note
    f.note:SetText(note)
    local action=s.review and (c.deferred>0 and "Restore" or "Planner") or s.managed and (s.row and "Quest" or "Later") or "Done"
    do
        local v=current
        f.swap(v.icon,iconFor(s))
        label(v.name,s.title)
        v.detail:SetText(s.detail or chapter.summary or "")
        label(v.progress,progress)
        meter(v.meter,v==a and 312 or 410,s.ratio or c.finished/max(1,c.remaining+c.deferred+c.finished))
        v.go.caption:SetText(action)
        toggle(v.back,#db.history[c.scope]>0)
        toggle(v.pin,s.map~=nil and s.x~=nil and s.y~=nil)
        toggle(v.later,not s.review and action~="Later")
        v.later:SetShown(action~="Later")
        v.go:SetWidth(action=="Later" and (v==a and 197 or 149) or (v==a and 115 or 71))
        v.go:ClearAllPoints(); v.go:SetPoint("TOPRIGHT",v==a and 0 or -10,v==a and -230 or -416)
        v.go.caption:SetWidth(v.go:GetWidth()-8)
    end
    f.log.caption:SetText(c.deferred>0 and "Review later" or "Quest log")
    toggle(f.log,not c.localLog or c.deferred>0)
    self:UpdateTravel(c.travel)
    for _,t in ipairs(self.tabs) do
        if t.key==c.tab then
            local weekly=c.tab=="daily" and (chapter.id=="weekly" or chapter.id=="knownWeekly")
            label(a.title,weekly and "Weekly Guide" or t.title)
        end
    end
    label(a.subtitle,(db.auto.paused and "Paused  /  " or "")..chapter.title.."   /   "..area(c))
    label(a.step,s.action:upper().."    ·    "..c.current.." / "..#c.steps)
    f.swap(a.nextIcon,c.next and iconFor(c.next) or "Book")
    a.nextLabel:SetText(s.party and "PARTY" or c.next and "UP NEXT" or "CHAPTER")
    label(a.nextTitle,s.party or c.next and c.next.title or chapter.title)
    self.switching=true
    local hidden=db.compact and f or a
    if hidden:IsShown() then hidden:Hide() end
    if f.confirm.route~=self.region then f.confirm:Hide(); f.confirm.route=self.region end
    local saved=FS.Layout:ScreenPosition("GuideCard")
    a:SetScale(a:fsFitScale(saved and saved.scale or 1))
    if not f.fsEmbeddedInConfig then f:SetScale(min(1,(UIParent:GetWidth()-20)/1048,(UIParent:GetHeight()-20)/662)) end
    if not current:IsShown() then current:Show() end
    self.switching=nil
end
