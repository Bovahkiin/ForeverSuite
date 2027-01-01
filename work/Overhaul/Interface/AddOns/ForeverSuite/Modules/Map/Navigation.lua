local _,FS=...
local M,Q,T,H=FS.modules.Map,FS.modules.Quests,FS.Tools,FS.HUD
local arrowSegments={{-13,0,17,0},{17,0,3,12},{17,0,3,-12},{3,12,3,3},{3,-12,3,-3},{3,3,-13,3},{3,-3,-13,-3}}
local defaults={navigation=true,autoQuest=true,followFocused=true,autoNext=true,navDistance=true,navTitle=true,navHideCombat=false,nativeWaypoint=true,navColor="Cyan",navSize=1,navFont=14,arrival=20,navStyle="Arrow"}
for key,value in pairs(defaults) do FS.defaults.map[key]=value end
for key,value in pairs({trail=true,trailColor="Theme",trailSize=3,trailSpacing=10,trailOpacity=.8}) do FS.defaults.map[key]=value end
local colors={Cyan={.12,.72,.86},Gold={.95,.68,.24},Blue={.22,.52,1},Green={.18,.75,.45},Purple={.65,.45,.95},White={.9,.94,1}}
M.description=FS.L.M_MAP_QUEST_WAYPOINTS_UPDATE_AUTOMATICALLY_CLICK_THE
for _,option in ipairs({{key="navigation",label=FS.L.M_MAP_ENABLE_WAYPOINT_NAVIGATION},{key="autoQuest",label=FS.L.M_MAP_WAYPOINT_ON_QUEST_ACCEPT},{key="followFocused",label=FS.L.M_MAP_FOLLOW_CLICKED_QUEST},{key="autoNext",label=FS.L.M_MAP_NEXT_QUEST_AFTER_TURN_IN},{key="navDistance",label=FS.L.M_MAP_SHOW_DISTANCE},{key="navTitle",label=FS.L.M_MAP_SHOW_DESTINATION_TITLE},{key="navHideCombat",label=FS.L.M_MAP_HIDE_ARROW_DURING_COMBAT},{key="nativeWaypoint",label=FS.L.M_MAP_ALSO_SET_GAME_MAP_WAYPOINT},{key="navColor",label=FS.L.M_MAP_ARROW_COLOR,values={"Cyan","Gold","Blue","Green","Purple","White"}},{key="navSize",label=FS.L.M_MAP_WAYPOINT_SIZE,values={.8,1,1.2,1.4}},{key="navFont",label=FS.L.M_MAP_WAYPOINT_TEXT_SIZE,values={12,14,16,18}},{key="arrival",label=FS.L.M_MAP_ARRIVAL_RADIUS_YARDS,values={10,20,35,50}},{key="navStyle",label=FS.L.M_MAP_ARROW_STYLE,values={"Arrow","Chevron"}}}) do M.options[#M.options+1]=option end
M.settingsHint=FS.L.M_MAP_AUTOMATIC_QUEST_NAVIGATION_NEEDS_A_LOCATION
for _,option in ipairs({{key="trail",label=FS.L.M_MAP_MINIMAP_ANT_TRAIL},{key="trailColor",label=FS.L.M_MAP_TRAIL_COLOR,values={"Theme","Cyan","Gold","Blue","Green","Purple","White"}},{key="trailSize",label=FS.L.M_MAP_TRAIL_DOT_SIZE,values={2,3,4,5}},{key="trailSpacing",label=FS.L.M_MAP_TRAIL_DOT_SPACING,values={6,10,14,18}},{key="trailOpacity",label=FS.L.M_MAP_TRAIL_OPACITY,values={.4,.6,.8,1}}}) do M.options[#M.options+1]=option end
for _,option in ipairs({{key="worldControls",label=FS.L.M_MAP_SHOW_WORLD_MAP_CONTROLS},
    {key="worldPins",label=FS.L.M_MAP_SHOW_SAVED_PINS_ON_THE_WORLD},{key="worldRoute",label=FS.L.M_MAP_SHOW_QUEUED_STOPS_ON_THE_WORLD},
    {key="worldNodes",label=FS.L.M_MAP_WORLD_MAP_GATHERING_NODES,values={"Off","Auto","Mining","Herbalism","Skinning","Fishing"},help=FS.L.M_MAP_SHOW_GATHERING_NODE_MARKERS_ON_THE},
    {key="minimapRoute",label=FS.L.M_MAP_SHOW_ROUTE_NODES_ON_MINIMAP,help=FS.L.M_MAP_DISPLAYS_GATHERING_NODE_ICONS_AND_CONNECTING}}) do
    M.options[#M.options+1]=option
end
local function valid(p)
    return type(p)=="table" and T:Number(p.map) and p.map>0 and T:Number(p.x) and T:Number(p.y) and p.x>=0 and p.x<=1 and p.y>=0 and p.y<=1
end
local function same(a,b) return valid(a) and valid(b) and a.map==b.map and math.abs(a.x-b.x)<.00001 and math.abs(a.y-b.y)<.00001 end
function M:ReadNativeWaypoint()
    local p=T:Call(C_Map and C_Map.GetUserWaypoint)
    if type(p)~="table" or not p.position then return end
    local x,y=T:Call(p.position.GetXY,p.position); local result={map=p.uiMapID,x=x,y=y}
    if valid(result) then return result end
end
function M:ReleaseNativeWaypoint()
    if not self.ownedWaypoint then return end
    if InCombatLockdown() then self.releasePending=true; return end
    if same(self:ReadNativeWaypoint(),self.ownedWaypoint) then T:Call(C_Map and C_Map.ClearUserWaypoint) end
    self.ownedWaypoint=nil; self.releasePending=false
end
function M:SyncNativeWaypoint(p)
    if self.releasePending then self:ReleaseNativeWaypoint() end
    if not self:Data().nativeWaypoint or not valid(p) then self:ReleaseNativeWaypoint(); return end
    if InCombatLockdown() then return end
    if not self.ownedWaypoint and not self.explicitNavigation and self:ReadNativeWaypoint() then self.externalWaypoint=true end
    -- A manual game pin placed after ours stays under the player's control.
    if self.ownedWaypoint and C_Map and C_Map.GetUserWaypoint and not same(self:ReadNativeWaypoint(),self.ownedWaypoint) then self.ownedWaypoint=nil; self.externalWaypoint=true end
    if self.externalWaypoint or same(p,self.ownedWaypoint) or not (C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates) then return end
    local point=T:Call(UiMapPoint.CreateFromCoordinates,p.map,p.x,p.y)
    if point then
        local ok=pcall(C_Map.SetUserWaypoint,point)
        if ok then self.ownedWaypoint={map=p.map,x=p.x,y=p.y}; self.explicitNavigation=nil; T:Call(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint,true) end
    end
end
-- A manual pin, focused quest or external waypoint provider can change
-- which events are needed without going through the map settings panel.
local function syncNavigation(self)
    local navigation,quest=self:Data().navigation,self.questID~=nil
    if self.navigationEnabled~=navigation or self.hasQuest~=quest
        or self.runTick~=(FS:IsModuleEnabled(self.name) and self:WantsTick()) then
        self.navigationEnabled,self.hasQuest=navigation,quest
        self:SyncLifecycle()
    end
end
function M:ClearNavigation()
    self.suppressedQuest=self.questID; self.questID=nil; self.manualTarget=nil; self.destination=nil; self.waitingRow=nil; self.noNext=true; self.explicitNavigation=nil
    self.navVector=nil; self:ReleaseNativeWaypoint(); if self.navigator then FS.Visibility:SetShown("Waypoint",self.navigator,false) end
    self:AnimateNavigation(); self:UpdateTrail()
    syncNavigation(self)
end
function M:SetNavigation(pin)
    if not valid(pin) or not FS:IsModuleEnabled(self.name) then return end
    self:NormalizeSettings()
    self.manualTarget={map=pin.map,x=pin.x,y=pin.y,name=T:Text(pin.name)~="" and pin.name or FS.L.M_MAP_SAVED_LOCATION}; self.externalWaypoint=nil; self.explicitNavigation=true
    self:UpdateNavigation()
    return true
end
function M:FocusNavigation(id)
    if not self:Data().followFocused or not FS:IsModuleEnabled(self.name) or not T:Number(id) then return end
    self:NormalizeSettings(); self.manualTarget=nil; self.questID=id; self.suppressedQuest=nil; self.externalWaypoint=nil; self.explicitNavigation=true; self.noNext=nil; self.finishedQuest=nil; self:UpdateNavigation()
end
function M:QuestDestination(row,lookup)
    local direct=lookup and lookup.direct
    local p=direct and direct[row.id] or {}
    if not direct then p.map,p.x,p.y=T:Call(C_QuestLog and C_QuestLog.GetNextWaypoint,row.id) end
    p.name,p.questID,p.complete=row.title,row.id,row.complete
    if valid(p) then return p end
    -- Only share misses and map points within this resolution. The next
    -- tick must see newly published waypoints even without a quest event.
    lookup=lookup or {}
    if lookup.map==nil then lookup.map=self:Position() or false end
    local current=lookup.map
    if current then
        local plan=Q:Data().smartRoute and Q.routePlan
        local target=plan and plan.map==current and plan.targets[row.id]
        if target then p.map,p.x,p.y=current,target.x,target.y; return p end
        if direct and not p.map then
            local point=lookup.onMap[row.id]
            if point then p.map,p.x,p.y=current,point.x,point.y; return p end
        else
            local fx,fy=T:Call(C_QuestLog and C_QuestLog.GetNextWaypointForMap,row.id,current)
            p.map,p.x,p.y=current,fx,fy; if valid(p) then return p end
        end
        if not lookup.pois then Q:QuestLocations(current,lookup,true) end
        local location=lookup.pois[row.id]
        if location then p.map,p.x,p.y=current,location.x,location.y; return p end
    end
end
function M:NavigationEvent(event,...)
    if not self:Data().navigation then
        if self.releasePending then self:ReleaseNativeWaypoint() end
        return
    end
    if event=="QUEST_ACCEPTED" and self:Data().autoQuest and FS:IsModuleEnabled("Quests") then
        local first,second=...; local id=T:Number(second) and second or first
        if T:Number(id) and id>0 then self.questID=id; self.suppressedQuest=nil; self.externalWaypoint=nil; self.explicitNavigation=true; self.noNext=nil; self.finishedQuest=nil; self.awaitQuestUntil=GetTime()+10 end
    elseif event=="QUEST_TURNED_IN" or event=="QUEST_REMOVED" then
        local id=...; if id==self.questID then self.questID=nil; self.finishedQuest=id; if not self:Data().autoNext then self.noNext=true end end
    elseif event=="PLAYER_ENTERING_WORLD" then self.noNext=nil end
    self:UpdateNavigation(event=="PLAYER_REGEN_ENABLED")
end
function M:UsesQuestLog()
    local db=self:Data()
    return FS:IsModuleEnabled(self.name) and db.navigation and not self.manualTarget and FS:IsModuleEnabled("Quests")
        and (self.questID~=nil or db.autoQuest and db.autoNext and not self.noNext)
end
function M:ResolveNavigation(reuseLog)
    if valid(self.manualTarget) then return self.manualTarget end
    if not self:UsesQuestLog() then return end
    if not reuseLog or Q:LogStale() or (self.awaitQuestUntil and self.questID and not Q.byID[self.questID]) then
        Q:Build()
        Q.navigationSnapshot=true
    end
    local row=self.questID and Q.byID[self.questID]
    if row and row.id~=self.finishedQuest and row.id~=self.suppressedQuest then
        local p=self:QuestDestination(row)
        return p,row
    end
    if self.questID and self.awaitQuestUntil and GetTime()<self.awaitQuestUntil and not self.finishedQuest then return nil,{title=FS.L.M_MAP_ACCEPTED_QUEST_LOADING_LOCATION} end
    if self.questID then self.questID=nil end
    if not self:Data().autoQuest or not self:Data().autoNext or self.noNext then return end
    local rows
    local lookup={}
    if Q:Data().smartRoute then rows=Q:TrackerRows(lookup)
    else
        rows={}; for _,candidate in ipairs(Q.rows) do rows[#rows+1]=candidate end
        table.sort(rows,function(a,b) return (a.distance or math.huge)==(b.distance or math.huge) and a.index<b.index or (a.distance or math.huge)<(b.distance or math.huge) end)
    end
    for _,candidate in ipairs(rows) do
        if candidate.id and candidate.id~=self.suppressedQuest and candidate.id~=self.finishedQuest and not lookup[candidate.id] then
            lookup[candidate.id]=true
            local p=self:QuestDestination(candidate,lookup)
            if p then self.questID=candidate.id; return p,candidate end
        end
    end
end
function M:NavigationVector(p)
    local map,px,py=self:Position(); if not map then return end
    if CreateVector2D and C_Map and C_Map.GetWorldPosFromMapPos then
        local pv=self.posVec
        if pv and pv.SetXY then pv:SetXY(px,py) else pv=CreateVector2D(px,py); self.posVec=pv end
        local tv=self.targetVec
        if tv and tv.SetXY then tv:SetXY(p.x,p.y) else tv=CreateVector2D(p.x,p.y); self.targetVec=tv end
        local instance,a=T:Call(C_Map.GetWorldPosFromMapPos,map,pv)
        local other,b=T:Call(C_Map.GetWorldPosFromMapPos,p.map,tv)
        if a and b and instance==other then
            local north,west=T:Call(a.GetXY,a); local tn,tw=T:Call(b.GetXY,b)
            if T:Number(north) and T:Number(west) and T:Number(tn) and T:Number(tw) then return west-tw,tn-north end
        end
    end
    if map==p.map then local width,height=Q:MapSize(map); if width then return (p.x-px)*width,(py-p.y)*height end end
end
function M:CreateNavigator()
    if self.navigator then return self.navigator end
    local f=CreateFrame("Button","ForeverSuiteWaypoint",UIParent); self.navigator=f
    f:SetSize(250,48); f:SetPoint("TOP",UIParent,"TOP",0,-160); f:SetClampedToScreen(true); f:RegisterForClicks("LeftButtonUp","RightButtonUp")
    f.title=H:Label(f,"",54,-2,196); f.title:SetHeight(22); if f.title.SetWordWrap then f.title:SetWordWrap(false) end
    f.arrow=CreateFrame("Frame",nil,f); f.arrow:SetSize(40,40); f.arrow:SetPoint("LEFT",f,"LEFT",4,0); f.arrow:EnableMouse(false)
    f.lines={}; f.shadows={}
    for i=1,7 do
        local shadow=f.arrow:CreateLine(nil,"ARTWORK"); shadow:SetTexture(H.texture); shadow:SetVertexColor(0,0,0,.8); shadow:SetThickness(5); f.shadows[i]=shadow
        local line=f.arrow:CreateLine(nil,"OVERLAY"); line:SetTexture(H.texture); f.lines[i]=line
    end
    f.distance=H:Label(f,"",54,-25,196); f.distance:SetHeight(22)
    -- Status is retained for navigation logic; compact mode uses the distance
    -- line for arrival or unavailable-data messages instead of a third row.
    f.status=H:Label(f,"",0,0,1); f.status:Hide()
    f:SetScript("OnClick",function(_,button)
        if button=="RightButton" then self:ClearNavigation()
        elseif not InCombatLockdown() then
            if self.destination and self.destination.questID and Q.byID[self.destination.questID] then Q:OpenQuestMap(Q.byID[self.destination.questID])
            elseif self.destination then T:Call(OpenWorldMap,self.destination.map) end
        end
    end)
    f:SetScript("OnEnter",function() GameTooltip:SetOwner(f,"ANCHOR_BOTTOM"); GameTooltip:AddLine(self.destination and self.destination.name or FS.L.M_MAP_QUEST_WAYPOINT_2); GameTooltip:AddLine(FS.L.M_MAP_LEFT_CLICK_OPEN_MAP_RIGHT_CLICK,.8,.9,1,true); GameTooltip:Show() end)
    f:SetScript("OnLeave",function() GameTooltip:Hide() end)
    local function animate(_,elapsed)
        self.navElapsed=(self.navElapsed or 0)+elapsed
        local reduced=FS.Performance.reduced
        local interval=reduced and .2 or .05
        if self.navElapsed>=interval then self.navElapsed=self.navElapsed%interval; self:RenderNavigation() end
        if reduced then
            self.animationElapsed=(self.animationElapsed or 0)+elapsed
            if self.animationElapsed<.05 then return end
            elapsed=self.animationElapsed
        end
        self.animationElapsed=0
        self:AnimateNavigation(elapsed)
        self:UpdateTrail(elapsed)
    end
    f:HookScript("OnShow",function(b) b:SetScript("OnUpdate",animate) end)
    f:HookScript("OnHide",function(b)
        b:SetScript("OnUpdate",nil)
        self.navElapsed,self.animationElapsed=0,0
    end)
    FS.Layout:Register("Waypoint",f,FS.L.M_MAP_QUEST_WAYPOINT); f:Hide(); return f
end
function M:UpdateTrail(elapsed)
    local count=self:RenderTrail(elapsed)
    for i=count+1,self.visibleTrailDots or 0 do self.trailDots[i]:Hide() end
    self.visibleTrailDots=count
end
local zoomRadii={233,200,166,133,100,66}
function M:MinimapRadius()
    local r=T:Call(C_Minimap and C_Minimap.GetViewRadius)
    if T:Number(r) and r>0 then return r end
    local z=Minimap and Minimap.GetZoom and T:Call(Minimap.GetZoom,Minimap)
    if T:Number(z) then return zoomRadii[math.max(1,math.min(#zoomRadii,math.floor(z)+1))] end
end
local function clipSegmentToCircle(ax,ay,bx,by,r)
    local dx,dy=bx-ax,by-ay
    local a=dx*dx+dy*dy
    if a<1 then return end
    local b=2*(ax*dx+ay*dy)
    local c=ax*ax+ay*ay-r*r
    local disc=b*b-4*a*c
    if disc<=0 then return end
    local sq=math.sqrt(disc)
    local t1=(-b-sq)/(2*a)
    local t2=(-b+sq)/(2*a)
    local ts,te=math.max(0,t1),math.min(1,t2)
    if te<=ts then return end
    return ax+ts*dx,ay+ts*dy,ax+te*dx,ay+te*dy
end
-- Clip the segment parametrically against each side. Unlike a circular
-- mask, the square minimap can show routes and nodes in all four corners.
local function clipAxis(a,d,half,first,last)
    if d==0 then
        if math.abs(a)<=half then return first,last end
        return
    end
    local low,high=(-half-a)/d,(half-a)/d
    if d<0 then low,high=high,low end
    first,last=math.max(first,low),math.min(last,high)
    if first<last then return first,last end
end
local function clipSegmentToRect(ax,ay,bx,by,w,h)
    local dx,dy=bx-ax,by-ay
    if dx*dx+dy*dy<1 then return end
    local first,last=clipAxis(ax,dx,w,0,1)
    if not first then return end
    first,last=clipAxis(ay,dy,h,first,last)
    if first then return ax+first*dx,ay+first*dy,ax+last*dx,ay+last*dy end
end
function M:ProjectMinimapPoint(pt,radius,halfW,halfH,rotate,cosF,sinF,px,py,width,height)
    local east,north
    if width and px and py then
        east,north=(pt.x-px)*width,(py-pt.y)*height
    else
        east,north=self:NavigationVector(pt)
    end
    if not T:Number(east) or not T:Number(north) then return end
    if rotate then east,north=east*cosF+north*sinF,north*cosF-east*sinF end
    return (east/radius)*halfW,(north/radius)*halfH
end
function M:HideMinimapOverlay()
    for i=1,self.minimapNodeFrames and #self.minimapNodeFrames or 0 do self.minimapNodeFrames[i]:Hide() end
    for i=1,self.minimapRouteLines and #self.minimapRouteLines or 0 do
        self.minimapRouteLines[i].shadow:Hide(); self.minimapRouteLines[i].line:Hide()
    end
    if self.minimapLineHost then self.minimapLineHost:Hide() end
end
local function tickOverlay(ticker,elapsed)
    ticker.elapsed=ticker.elapsed+(elapsed or 0)
    if ticker.elapsed<(FS.Performance.reduced and .5 or .1) then return end
    ticker.elapsed=0
    M:UpdateMinimapOverlay()
end
function M:UpdateMinimapOverlay()
    if not FS.db then return end
    local db=self:Data()
    local enabled=FS:IsModuleEnabled(self.name) and db.minimapRoute==true and Minimap and Minimap:IsShown()
    local queue=FS.Extensions and FS.Extensions:Data().waypointQueue or {}
    local hasNodes=db.worldNodes and db.worldNodes~="Off" and FS:IsModuleEnabled("Professions")
    local hasStops=db.worldRoute and #queue>=2
    if not enabled or (not hasNodes and not hasStops) then
        if self.minimapTicker and self.minimapTicker:IsShown() then
            self:HideMinimapOverlay()
            self.minimapTicker:SetScript("OnUpdate",nil)
            self.minimapTicker:Hide()
        end
        return
    end
    if not self.minimapTicker or not self.minimapTicker:IsShown() then
        self.minimapTicker=self.minimapTicker or CreateFrame("Frame")
        self.minimapTicker.elapsed=0
        self.minimapTicker:SetScript("OnUpdate",tickOverlay)
        self.minimapTicker:Show()
    end
    local mapID,px,py=self:Position()
    if not mapID then self:HideMinimapOverlay(); return end
    local radius=self:MinimapRadius() or 150
    -- Queue stops and gathering nodes below are restricted to this map.
    -- Share one same-zone projection for the entire minimap update.
    local width,height=Q:MapSize(mapID)
    local mw,mh=Minimap:GetWidth(),Minimap:GetHeight()
    if not T:Number(mw) or not T:Number(mh) or mw<=0 or mh<=0 then self:HideMinimapOverlay(); return end
    local halfW,halfH=mw/2,mh/2
    local square=FS.Style:IsSquareMinimap()
    local clipW,clipH=halfW*.88,halfH*.88
    local clipR=math.min(clipW,clipH)
    local rotate=T:Call(GetCVar,"rotateMinimap")=="1"
    local cosF,sinF=1,0
    if rotate then
        local facing=T:Call(GetPlayerFacing)
        if not T:Number(facing) then self:HideMinimapOverlay(); return end
        cosF,sinF=math.cos(facing),math.sin(facing)
    end
    local prof=FS.modules.Professions
    local routeColor=prof and prof.gatheringColors and prof.gatheringColors[self.activeGatheringProfession]
    -- Minimap route lines match the selected shape.
    local lineCount=0
    self.minimapRouteLines=self.minimapRouteLines or {}
    if hasStops then
        -- Reuse the projection buffer on each minimap tick. Only adjacent
        -- entries form a segment, even when the path returns to this map.
        local pts,count=self.minimapRoutePoints or {},0
        self.minimapRoutePoints=pts
        for index,stop in ipairs(queue) do
            if stop.map==mapID then
                local mx,my=self:ProjectMinimapPoint(stop,radius,halfW,halfH,rotate,cosF,sinF,px,py,width,height)
                if mx then
                    count=count+1
                    local pt=pts[count]
                    if not pt then pt={}; pts[count]=pt end
                    pt.x,pt.y,pt.index=mx,my,index
                end
            end
        end
        if count>=2 then
            local host=self.minimapLineHost
            if not host or host:GetParent()~=Minimap then
                if host then host:Hide() end
                host=CreateFrame("Frame",nil,Minimap)
                host.fsSuiteStyle=true; host:SetAllPoints(Minimap); host:EnableMouse(false)
                self.minimapLineHost=host; self.minimapRouteLines={}
            end
            host:SetFrameLevel(Minimap:GetFrameLevel()+2); host:Show()
            local closeLoop=count>=3 and count==#queue and routeColor~=nil
            local segs=closeLoop and count or (count-1)
            local lr,lg,lb=0.20,0.82,0.94
            if routeColor then lr,lg,lb=routeColor[1],routeColor[2],routeColor[3]
            elseif FS.Themes then local pal=FS.Themes:Palette(); lr,lg,lb=pal.accent[1],pal.accent[2],pal.accent[3] end
            for i=1,segs do
                local a=pts[i]; local b=pts[(i%count)+1]
                local x1,y1,x2,y2
                if i==count or b.index==a.index+1 then
                    if square then x1,y1,x2,y2=clipSegmentToRect(a.x,a.y,b.x,b.y,clipW,clipH)
                    else x1,y1,x2,y2=clipSegmentToCircle(a.x,a.y,b.x,b.y,clipR) end
                end
                if x1 then
                    lineCount=lineCount+1
                    local seg=self.minimapRouteLines[lineCount]
                    if not seg and host.CreateLine then
                        local shadow=host:CreateLine(nil,"BACKGROUND")
                        shadow:SetTexture(H.texture); shadow:SetVertexColor(0,0,0,.72); shadow:SetThickness(3.6)
                        local line=host:CreateLine(nil,"ARTWORK")
                        line:SetTexture(H.texture); line:SetThickness(2.0)
                        seg={shadow=shadow,line=line}
                        self.minimapRouteLines[lineCount]=seg
                    end
                    if seg then
                        seg.shadow:SetStartPoint("CENTER",Minimap,x1,y1); seg.shadow:SetEndPoint("CENTER",Minimap,x2,y2); seg.shadow:Show()
                        seg.line:SetVertexColor(lr,lg,lb,.9); seg.line:SetStartPoint("CENTER",Minimap,x1,y1); seg.line:SetEndPoint("CENTER",Minimap,x2,y2); seg.line:Show()
                    end
                end
            end
        elseif self.minimapLineHost then
            self.minimapLineHost:Hide()
        end
    elseif self.minimapLineHost then
        self.minimapLineHost:Hide()
    end
    for i=lineCount+1,#self.minimapRouteLines do
        self.minimapRouteLines[i].shadow:Hide(); self.minimapRouteLines[i].line:Hide()
    end
    -- Only nodes inside the current map.
    local nodeCount=0
    self.minimapNodeFrames=self.minimapNodeFrames or {}
    local nodes=hasNodes and prof and prof.GatheringNodesForMap and prof:GatheringNodesForMap(mapID,db.worldNodes) or {}
    local clipSq=clipR*clipR
    for _,node in ipairs(nodes) do
        local mx,my=self:ProjectMinimapPoint(node,radius,halfW,halfH,rotate,cosF,sinF,px,py,width,height)
        if mx and ((square and math.abs(mx)<=clipW and math.abs(my)<=clipH) or (mx*mx+my*my)<=clipSq) then
            nodeCount=nodeCount+1
            local pin=self.minimapNodeFrames[nodeCount]
            if not pin then
                pin=CreateFrame("Frame",nil,Minimap,"BackdropTemplate")
                pin.fsSuiteStyle=true; pin:SetSize(14,14); pin:EnableMouse(false)
                pin:SetBackdrop({bgFile=H.texture,edgeFile=H.texture,edgeSize=1})
                pin:SetBackdropColor(unpack(FS.Themes:Palette().surface))
                pin.icon=pin:CreateTexture(nil,"ARTWORK")
                pin.icon:SetPoint("TOPLEFT",pin,"TOPLEFT",1,-1)
                pin.icon:SetPoint("BOTTOMRIGHT",pin,"BOTTOMRIGHT",-1,1)
                pin.icon:SetTexCoord(0.08,0.92,0.08,0.92)
                self.minimapNodeFrames[nodeCount]=pin
            end
            if pin:GetParent()~=Minimap then pin:SetParent(Minimap) end
            pin:SetFrameLevel(Minimap:GetFrameLevel()+5)
            pin.icon:SetTexture(node.icon or (prof and prof.gatheringIcons and prof.gatheringIcons[node.profession]) or "Interface\\Icons\\INV_Misc_Map_01")
            pin:SetBackdropBorderColor(node.color[1],node.color[2],node.color[3],1)
            pin:ClearAllPoints(); pin:SetPoint("CENTER",Minimap,"CENTER",mx,my)
            pin:Show()
        end
    end
    for i=nodeCount+1,#self.minimapNodeFrames do self.minimapNodeFrames[i]:Hide() end
end
function M:RenderTrail(elapsed)
    local db=self:Data(); local v=self.navVector
    if not db.trail or not FS:IsModuleEnabled(self.name) or not db.navigation or not v or not Minimap or not Minimap:IsShown() then return 0 end
    local radius=self:MinimapRadius()
    if not T:Number(radius) or radius<=0 then return 0 end
    local east,north=v.east,v.north
    if T:Call(GetCVar,"rotateMinimap")=="1" then
        local facing=T:Call(GetPlayerFacing); if not T:Number(facing) then return 0 end
        east,north=east*math.cos(facing)+north*math.sin(facing),north*math.cos(facing)-east*math.sin(facing)
    end
    local x,y=east/radius,north/radius
    local length=FS.Style:IsSquareMinimap() and math.max(math.abs(x),math.abs(y)) or math.sqrt(x*x+y*y)
    if length==0 then return 0 end
    local limit=math.min(length,.85); x,y=x/length*limit*Minimap:GetWidth()/2,y/length*limit*Minimap:GetHeight()/2
    local pixels=math.sqrt(x*x+y*y); if pixels<=12 then return 0 end
    self.trailPhase=((self.trailPhase or 0)+math.max(0,elapsed or 0)*16)%db.trailSpacing
    self.trailDots=self.trailDots or {}
    local color=colors[db.trailColor] or FS.Themes:Palette().accent; local index=0
    for distance=12+self.trailPhase,pixels,db.trailSpacing do
        if index==40 then break end
        index=index+1
        local dot=self.trailDots[index]
        if not dot then
            dot=CreateFrame("Frame",nil,Minimap); dot:SetFrameLevel(Minimap:GetFrameLevel()+4); dot:EnableMouse(false)
            dot.texture=dot:CreateTexture(nil,"OVERLAY"); dot.texture:SetAllPoints(); self.trailDots[index]=dot
        end
        if dot:GetParent()~=Minimap then dot:SetParent(Minimap) end
        if dot.trailSize~=db.trailSize then dot:SetSize(db.trailSize,db.trailSize); dot.trailSize=db.trailSize end
        if dot.trailColor~=color or dot.trailOpacity~=db.trailOpacity then
            dot.texture:SetColorTexture(color[1],color[2],color[3],db.trailOpacity)
            dot.trailColor,dot.trailOpacity=color,db.trailOpacity
        end
        dot:SetPoint("CENTER",Minimap,"CENTER",x*distance/pixels,y*distance/pixels)
        if not dot:IsShown() then dot:Show() end
    end
    return index
end
function M:AnimateNavigation(elapsed)
    local f=self.navigator; if not f then return end
    local v=self.navVector; local facing=T:Call(GetPlayerFacing)
    if not f:IsShown() or not v or not T:Number(facing) then
        self.navAngle=nil; self.navTarget=nil
        for i,line in ipairs(f.lines) do line:Hide(); f.shadows[i]:Hide() end
        if f.themeArrow then f.themeArrow:Hide() end
        return
    end
    local target=math.atan2(v.north,v.east)-facing
    if not self.navAngle or self.navTarget~=v.key then self.navAngle=target end
    self.navTarget=v.key
    -- Follow the shortest turn, including crossing the -pi/pi boundary.
    local delta=(target-self.navAngle+math.pi)%(2*math.pi)-math.pi
    self.navAngle=self.navAngle+delta*(1-math.exp(-18*math.max(0,elapsed or 0)))
    local x,y=math.cos(self.navAngle),math.sin(self.navAngle)
    local theme=FS.Themes:Current()
    if theme then
        if not f.themeArrow then f.themeArrow=f.arrow:CreateTexture(nil,"OVERLAY"); f.themeArrow.ignoreInLayout=true; f.themeArrow:SetAllPoints() end
        if f.themeArrowIndex~=theme then f.themeArrow:SetTexture(FS.Themes:Asset(theme,"Arrow")); f.themeArrowIndex=theme end
        if f.themeArrow.SetRotation then f.themeArrow:SetRotation(self.navAngle-math.pi/2) end
        f.themeArrow:Show()
        for i,line in ipairs(f.lines) do line:Hide(); f.shadows[i]:Hide() end
        return
    elseif f.themeArrow then f.themeArrow:Hide() end
    local fullArrow=self:Data().navStyle=="Arrow"
    for i,point in ipairs(arrowSegments) do
        local ax,ay=x*point[1]-y*point[2],y*point[1]+x*point[2]
        local bx,by=x*point[3]-y*point[4],y*point[3]+x*point[4]
        local show=fullArrow or (i>=2 and i<=5)
        local shadow,line=f.shadows[i],f.lines[i]
        shadow:SetStartPoint("CENTER",f.arrow,ax,ay); shadow:SetEndPoint("CENTER",f.arrow,bx,by); shadow:SetShown(show)
        line:SetStartPoint("CENTER",f.arrow,ax,ay); line:SetEndPoint("CENTER",f.arrow,bx,by); line:SetShown(show)
    end
end
function M:RenderNavigation()
    local f=self.navigator; if not f then return end
    local db=self:Data(); local p=self.destination
    FS.Visibility:SetShown("Waypoint",f,FS:IsModuleEnabled(self.name) and db.navigation and (p~=nil or self.waitingRow~=nil) and not (db.navHideCombat and InCombatLockdown()))
    if not f:IsShown() then self.navVector=nil; self:AnimateNavigation(); self:UpdateTrail(); return end
    local title=db.navTitle and (p and p.name or self.waitingRow.title) or 'Waypoint'; if f.title:GetText()~=title then f.title:SetText(title) end
    local fontSignature=db.navFont..':'..tostring(FS.fontGeneration)
    if f.fontSignature~=fontSignature then FS:ApplyFont(f.title,db.navFont,"OUTLINE"); FS:ApplyFont(f.distance,db.navFont,"OUTLINE"); f.fontSignature=fontSignature end
    f.title:SetShown(db.navTitle)
    local saved=FS.db.layout.frames.Waypoint
    if self.navAppliedSize and self.navAppliedSize~=db.navSize then
        if saved then
            saved.scale=db.navSize
            if FS.Layout:IsFitted("Waypoint") then FS.Layout:QueueFit() else FS.Layout:Apply("Waypoint") end
        else f:SetScale(db.navSize) end
    elseif not saved and f:GetScale()~=db.navSize then f:SetScale(db.navSize) end
    self.navAppliedSize=db.navSize
    local east,north,distance
    if p then east,north=self:NavigationVector(p) end
    self.lastNavDest,self.lastNavEast,self.lastNavNorth=p,east,north
    if T:Number(east) and T:Number(north) then distance=math.sqrt(east*east+north*north) end
    local arrived=distance and distance<=db.arrival
    local facing=T:Call(GetPlayerFacing); local color=colors[arrived and "Green" or db.navColor]
    for i,line in ipairs(f.lines) do line:SetVertexColor(unpack(i>3 and colors.Gold or color)); line:SetThickness(i>3 and 1.5 or 2.5) end
    self.navVector=nil
    if distance and distance>0 and T:Number(facing) and not arrived then
        local v=self.navVectorPool or {}; self.navVectorPool=v
        v.east,v.north,v.key=east,north,tostring(p.questID or p.name)..":"..tostring(p.map)
        self.navVector=v
    end
    self:AnimateNavigation()
    self:UpdateTrail()
    local mapInfo=p and not distance and T:Call(C_Map and C_Map.GetMapInfo,p.map)
    local status=not p and FS.L.M_MAP_QUEST_LOCATION_UNAVAILABLE or arrived and FS.L.M_MAP_ARRIVED_AT_OBJECTIVE_AREA
        or not distance and (mapInfo and T:Text(mapInfo.name)~="" and FS.L.M_MAP_TRAVEL_TO..mapInfo.name or FS.L.M_MAP_DIRECTION_UNAVAILABLE_HERE)
        or not T:Number(facing) and FS.L.M_MAP_FACING_UNAVAILABLE or p.complete and FS.L.M_MAP_RETURN_TO_TURN_IN or FS.L.M_MAP_FOLLOW_THE_ARROW
    if f.status:GetText()~=status then f.status:SetText(status) end
    local caption
    if not p or arrived or not distance or not T:Number(facing) then caption=arrived and FS.L.WORD_ARRIVED or status
    else caption=db.navDistance and (distance>=1000 and string.format(FS.L.M_MAP_1FK_YARDS,distance/1000) or math.floor(distance)..FS.L.M_MAP_YARDS) or "" end
    if f.distance:GetText()~=caption then f.distance:SetText(caption) end
    local _,textSize=f.title:GetFont(); textSize=T:Number(textSize) and textSize or db.navFont
    local layoutSignature=textSize..':'..tostring(db.navTitle)
    if f.navLayoutSignature~=layoutSignature then
        f.title:SetHeight(textSize+4); f.distance:SetHeight(textSize+4); f.distance:ClearAllPoints(); f.distance:SetPoint("TOPLEFT",54,db.navTitle and -textSize-8 or -2)
        f:SetHeight(math.max(42,db.navTitle and textSize*2+12 or textSize+8)); f.navLayoutSignature=layoutSignature
    end
end
function M:UpdateNavigation(reuseLog)
    if self.navUpdating then return end; self.navUpdating=true
    if not reuseLog then self:NormalizeSettings() end
    if not FS:IsModuleEnabled(self.name) or not self:Data().navigation then
        -- A hidden navigator no longer ticks. End its independent loot listener
        -- here and keep the unvisited stops available for a manual restart.
        local E=FS.Extensions
        if E and (E.queueActive or E.gathering) then
            if same(self.manualTarget,E.queueTarget) then self.manualTarget=nil; self.explicitNavigation=nil end
            E.queueActive=false; E.queueTarget=nil
            if E.gathering then E:FinishGathering(FS.L.M_EXTENSIONS_NAVIGATION_STOPPED) end
        end
        self.destination=nil; self.waitingRow=nil; self:ReleaseNativeWaypoint()
    else
        self.destination,self.waitingRow=self:ResolveNavigation(reuseLog)
        self:SyncNativeWaypoint(self.destination)
        self:CreateNavigator()
    end
    self:RenderNavigation(); self.navUpdating=false
    syncNavigation(self)
end
local oldNormalize=M.Normalize
function M:Normalize()
    oldNormalize(self)
    for key,value in pairs(defaults) do if type(value)=="boolean" and type(self:Data()[key])~="boolean" then self:Data()[key]=value end end
    if self.navigationData~=self:Data() then
        self:ReleaseNativeWaypoint(); self.navigationData=self:Data(); self.questID=nil; self.manualTarget=nil; self.suppressedQuest=nil; self.finishedQuest=nil; self.noNext=nil; self.externalWaypoint=nil; self.explicitNavigation=nil; self.navAppliedSize=nil; self.awaitQuestUntil=nil
    end
end
function M:Event(event,...)
    if event=="ADDON_LOADED" then
        if ...=="OpenMap" then self:UpdatePins() end
    elseif event=="PLAYER_REGEN_ENABLED" then
        self:NavigationEvent(event,...)
        self:UpdatePins()
    elseif event=="PLAYER_REGEN_DISABLED" then
        if self.navigator and self.navigator:IsShown() then self:RenderNavigation() end
    elseif event=="QUEST_LOG_UPDATE" or event=="QUEST_WATCH_UPDATE" or event=="QUEST_POI_UPDATE" then
        if self:UsesQuestLog() then Q:QueueLog(event,true) end
    elseif event~="MAP_EXPLORATION_UPDATED" and event~="UPDATE_INSTANCE_INFO" then self:NavigationEvent(event,...) end
end
local oldQuestSettings=Q.SettingsChanged
function Q:SettingsChanged()
    oldQuestSettings(self)
    if FS:IsModuleEnabled("Map") then
        M:SyncLifecycle()
        if M:Data().navigation then M:UpdateNavigation(true) end
    end
end
