local _,FS=...
local Q,T=FS.modules.Quests,FS.Tools
Q.minimapPins={}; Q.worldPins={}
local function validPoint(x,y) return T:Number(x) and T:Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
function Q:QuestLocations(map,lookup,poisOnly)
    local result,seen={},{}
    local function add(row,x,y)
        if not row or not validPoint(x,y) or #result>=80 then return end
        local key=row.id..":"..string.format("%.4f:%.4f",x,y)
        if not seen[key] then result[#result+1]={row=row,map=map,x=x,y=y}; seen[key]=true end
    end
    local pois=T:Call(C_QuestLog and C_QuestLog.GetQuestsOnMap,map)
    if type(pois)=="table" then for _,poi in ipairs(pois) do
        if FS.HUD:Safe(poi) and type(poi)=="table" and T:Number(poi.questID) then add(self.byID[poi.questID],poi.x,poi.y) end
    end end
    if lookup then
        lookup.pois={}
        for _,location in ipairs(result) do
            local id=location.row.id
            lookup.pois[id]=lookup.pois[id] or location
        end
    end
    if poisOnly then return result end
    -- A smart-route rebuild already queries the log. Export just this
    -- fresh pass to navigation, never the older minimap cache.
    if lookup then lookup.direct={}; lookup.onMap={} end
    for _,row in ipairs(self.rows) do
        if row.id then
            local questMap,x,y=T:Call(C_QuestLog and C_QuestLog.GetNextWaypoint,row.id)
            if lookup and questMap then lookup.direct[row.id]={map=questMap,x=x,y=y} end
            if questMap==map and validPoint(x,y) then add(row,x,y)
            elseif not questMap and C_QuestLog and C_QuestLog.GetNextWaypointForMap then
                local fx,fy=T:Call(C_QuestLog.GetNextWaypointForMap,row.id,map)
                if lookup and validPoint(fx,fy) then lookup.onMap[row.id]={x=fx,y=fy} end
                add(row,fx,fy)
            end
        end
    end
    return result
end
function Q:OpenQuestMap(row)
    if not row or not row.id or InCombatLockdown() then return end
    self:Track(row)
    if FS.GamePanels:Show("WorldMap",{questID=row.id}) then return end
    if QuestMapFrame_OpenToQuestDetails then T:Call(QuestMapFrame_OpenToQuestDetails,row.id)
    else
        local map=T:Call(C_QuestLog and C_QuestLog.GetNextWaypoint,row.id)
        if T:Number(map) and OpenWorldMap then T:Call(OpenWorldMap,map)
        else self:OnSelect(row) end
    end
end
function Q:MapSize(map)
    local width,height=T:Call(C_Map and C_Map.GetMapWorldSize,map)
    if not T:Number(width) or not T:Number(height) or width<=0 or height<=0 then
        if not CreateVector2D then return end
        local instance,a=T:Call(C_Map and C_Map.GetWorldPosFromMapPos,map,CreateVector2D(0,0))
        local other,b=T:Call(C_Map and C_Map.GetWorldPosFromMapPos,map,CreateVector2D(.5,.5))
        if not a or not b or instance~=other then return end
        local north,west=T:Call(a.GetXY,a); local south,east=T:Call(b.GetXY,b)
        if not T:Number(north) or not T:Number(west) or not T:Number(south) or not T:Number(east) then return end
        width,height=(west-east)*2,(north-south)*2
    end
    if width>0 and height>0 then return width,height end
end
function Q:PinIcon(row)
    if row.complete then return "Reputation" end
    local kind=row.details[1] and row.details[1].kind
    return kind=="monster" and "Enemy" or kind=="item" and "Equipment" or "Quests"
end
function Q:Pin(pool,index,parent)
    local f=pool[index]
    if not f then
        f=CreateFrame("Button",nil,parent); f:SetSize(22,22); f:SetFrameLevel(parent:GetFrameLevel()+8)
        f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetAllPoints()
        f.count=FS.HUD:Label(f,"",12,-12,15); FS:ApplyFont(f.count,10,"OUTLINE")
        f:SetScript("OnClick",function(b)
            if b.members and #b.members>0 then
                b.clickIndex=(b.clickIndex or 0)%#b.members+1; self:OpenQuestMap(b.members[b.clickIndex].row)
            end
        end)
        f:SetScript("OnEnter",function(b)
            local p=b.location; if not p then return end
            GameTooltip:SetOwner(b,"ANCHOR_LEFT"); GameTooltip:AddLine(p.row.title,1,.8,.3)
            for _,line in ipairs(p.row.objectives) do GameTooltip:AddLine(line,1,1,1,true) end
            if b.members and #b.members>1 then
                for i=2,#b.members do GameTooltip:AddLine(b.members[i].row.title,1,.8,.3) end
                GameTooltip:AddLine(FS.L.M_QUESTS_CLICK_AGAIN_TO_CYCLE_QUESTS_AT,.7,.8,.9,true)
            end
            GameTooltip:AddLine(p.row.complete and FS.L.M_QUESTS_TURN_IN_LOCATION or FS.L.M_QUESTS_OBJECTIVE_AREA,.3,.8,1)
            GameTooltip:AddLine(b.onEdge and FS.L.M_QUESTS_BEYOND_MINIMAP_RANGE_CLICK_FOR_THE or FS.L.M_QUESTS_CLICK_TO_FOCUS_AND_OPEN_THE,.7,.8,.9,true); GameTooltip:Show()
        end)
        f:SetScript("OnLeave",function() GameTooltip:Hide() end); pool[index]=f
    end
    return f
end
function Q:Cluster(locations,project)
    local clusters={}
    for _,location in ipairs(locations) do
        local x,y,edge=project(location); local group
        for _,candidate in ipairs(clusters) do
            if (candidate.x-x)^2+(candidate.y-y)^2<22^2 then group=candidate; break end
        end
        if group then
            local duplicate=false
            for _,member in ipairs(group.members) do if member.row.id==location.row.id then duplicate=true; break end end
            if not duplicate then group.members[#group.members+1]=location end
        else clusters[#clusters+1]={x=x,y=y,edge=edge,members={location}} end
    end
    return clusters
end
function Q:RenderPins(pool,parent,clusters,anchor)
    for i,group in ipairs(clusters) do
        local f=self:Pin(pool,i,parent); f.members=group.members; f.location=group.members[1]; f.onEdge=group.edge
        f.count:SetText(#group.members>1 and #group.members or ""); FS:SetMenuIcon(f.icon,self:PinIcon(f.location.row))
        f:ClearAllPoints(); f:SetPoint("CENTER",parent,anchor,group.x,group.y); f:Show()
    end
    for i=#clusters+1,#pool do
        local f=pool[i]
        f:Hide(); f.location=nil; f.members=nil; f.clickIndex=nil
    end
end
function Q:MinimapOffset(p,px,py,width,height,radius,facing)
    local east,north=(p.x-px)*width,(py-p.y)*height
    if facing then
        local cosine,sine=math.cos(facing),math.sin(facing)
        east,north=east*cosine+north*sine,north*cosine-east*sine
    end
    local x,y=east/radius,north/radius
    local length=math.sqrt(x*x+y*y); local onEdge=length>.85
    if onEdge then x,y=x*.85/length,y*.85/length end
    return x*Minimap:GetWidth()/2,y*Minimap:GetHeight()/2,onEdge
end
local function sameLocations(a,b)
    if a==b then return true end
    if type(a)~="table" or type(b)~="table" or #a~=#b then return false end
    for i=1,#a do
        local x,y=a[i],b[i]
        local xr,yr=x.row,y.row
        if x.map~=y.map or x.x~=y.x or x.y~=y.y then return false end
        if xr~=yr then
            if not xr or not yr or xr.id~=yr.id or xr.complete~=yr.complete or xr.title~=yr.title or Q:PinIcon(xr)~=Q:PinIcon(yr) then return false end
            local xo,yo=xr.objectives,yr.objectives
            if (xo and #xo or 0)~=(yo and #yo or 0) then return false end
            if xo then for j=1,#xo do if xo[j]~=yo[j] then return false end end end
        end
    end
    return true
end
function Q:CachedPinLocations(layer,map,lookup)
    self.pinLocations=self.pinLocations or {}
    local cache=self.pinLocations[layer]
    local now=GetTime()
    if not cache or cache.map~=map or now-cache.time>=1 then
        local fresh=self:QuestLocations(map,lookup)
        if cache and cache.map==map and sameLocations(cache.locations,fresh) then
            cache.time=now
        else
            cache={map=map,time=now,locations=fresh}
            self.pinLocations[layer]=cache
        end
    end
    return cache.locations
end
local function hidePins(pool)
    for _,f in ipairs(pool) do
        f:Hide(); f.location=nil; f.members=nil; f.clickIndex=nil
    end
end
function Q:UpdateWorldPins()
    local world=WorldMapFrame; local canvas=world and world.ScrollContainer and world.ScrollContainer.Child
    if FS:IsModuleEnabled(self.name) and self:Data().worldMap and canvas and world:IsShown() and not FS.modules.Map:GetStitchedMap() then
        local map=T:Call(world.GetMapID,world)
        if T:Number(map) then
            local points=self:CachedPinLocations("world",map)
            local width,height=canvas:GetWidth(),canvas:GetHeight()
            local layout=self.worldPinLayout
            if not layout or layout.points~=points or layout.canvas~=canvas or layout.width~=width or layout.height~=height then
                self:RenderPins(self.worldPins,canvas,self:Cluster(points,function(p) return p.x*width,-p.y*height,false end),"TOPLEFT")
                self.worldPinLayout={points=points,canvas=canvas,width=width,height=height}
            end
            return
        end
    end
    if self.worldPinLayout then hidePins(self.worldPins); self.worldPinLayout=nil end
end
function Q:UpdateMinimapPins()
    if not self:Data().minimap or not Minimap or not Minimap:IsShown() then return end
    local map,px,py=FS.modules.Map:Position()
    if not T:Number(map) or not validPoint(px,py) then return end
    local radius=FS.modules.Map:MinimapRadius()
    local size=self.pinMapSize
    if not size or size.map~=map then
        local width,height=self:MapSize(map)
        size=width and {map=map,width=width,height=height} or nil
        self.pinMapSize=size
    end
    local width,height=size and size.width,size and size.height
    if not width or not T:Number(radius) or radius<=0 then return end
    local rotate=T:Call(GetCVar,"rotateMinimap")=="1"; local facing=rotate and T:Call(GetPlayerFacing) or nil
    if rotate and not T:Number(facing) then return end
    local points=self:CachedPinLocations("minimap",map)
    local miniWidth,miniHeight=Minimap:GetWidth(),Minimap:GetHeight()
    local layout=self.minimapPinLayout
    if not layout or layout.points~=points or layout.x~=px or layout.y~=py or layout.radius~=radius
        or layout.facing~=facing or layout.width~=miniWidth or layout.height~=miniHeight then
        self:RenderPins(self.minimapPins,Minimap,self:Cluster(points,function(p) return self:MinimapOffset(p,px,py,width,height,radius,facing) end),"CENTER")
        self.minimapPinLayout={points=points,x=px,y=py,radius=radius,facing=facing,width=miniWidth,height=miniHeight}
    end
    return true
end
function Q:UpdateQuestPins()
    self:SyncPinTicker()
    local data=self:Data()
    if not FS:IsModuleEnabled(self.name) or not (data.minimap or data.worldMap) or not self.rows or #self.rows==0 then
        if self.minimapPinLayout or self.worldPinLayout then
            hidePins(self.minimapPins); hidePins(self.worldPins)
        end
        self.worldPinLayout=nil; self.minimapPinLayout=nil; self.pinLocations=nil; self.pinMapSize=nil
        return
    end
    self:UpdateWorldPins()
    if not self:UpdateMinimapPins() then
        if self.minimapPinLayout then hidePins(self.minimapPins); self.minimapPinLayout=nil end
        self.pinMapSize=nil
    end
end
