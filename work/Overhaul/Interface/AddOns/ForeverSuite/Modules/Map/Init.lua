local _,FS=...
local T=FS.Tools
local M=T:Module("Map","map",FS.L.M_MAP_MAP_3,FS.L.M_MAP_SAVED_LOCATION_PINS_EXPLORED_REGIONS_AND,{coordinates=true,pins={},worldControls=true,worldPins=true,worldRoute=true,worldNodes="Off",minimapRoute=true,minimapStyle="Theme"},
    {"ZONE_CHANGED_NEW_AREA","MAP_EXPLORATION_UPDATED","UPDATE_INSTANCE_INFO","PLAYER_ENTERING_WORLD",
     "QUEST_ACCEPTED","QUEST_TURNED_IN","QUEST_REMOVED","QUEST_LOG_UPDATE","QUEST_POI_UPDATE","QUEST_WATCH_UPDATE","PLAYER_REGEN_DISABLED","ADDON_LOADED"})
M.options={{key="minimapStyle",label=FS.L.M_MAP_MINIMAP_STYLE,values={"Theme","Dark Fantasy"},format=function(v) return v=="Dark Fantasy" and "Square" or "Round" end,help="Choose a round or square minimap. Both follow your current Control Center theme."}}
M.pinFrames={}; M.routeFrames={}; M.routeLines={}; M.nodeFrames={}
function M:GetOpenMapAPI()
    local api=OpenMapAPI
    if type(api)=="table" and api.major==1 and type(api.IsStitched)=="function" then return api end
end
function M:GetStitchedMap()
    local api=self:GetOpenMapAPI()
    if api and T:Call(api.IsStitched)==true then return api end
end
function M:DisconnectOpenMap()
    local old=self.openMapCallbacks
    self.openMapCallbacks=nil
    if not old then return end
    if type(old.UnregisterAllCallbacks)=="function" then T:Call(old.UnregisterAllCallbacks,self)
    else
        T:Call(old.UnregisterCallback,self,"OpenMap_ViewChanged")
        T:Call(old.UnregisterCallback,self,"OpenMap_StitchedChanged")
    end
    T:Call(old.RefreshMenuToggles)
end
function M:ConnectOpenMap()
    local api=self:GetOpenMapAPI()
    if self.openMapCallbacks==api then return end
    self:DisconnectOpenMap()
    if not api or not FS:IsModuleEnabled(self.name) then return end
    self.openMapCallbacks=api
    T:Call(api.RegisterCallback,self,"OpenMap_ViewChanged",function()
        if self.openMapCallbacks==api and FS:IsModuleEnabled(self.name) then self:UpdatePins() end
    end)
    T:Call(api.RegisterCallback,self,"OpenMap_StitchedChanged",function()
        if self.openMapCallbacks~=api or InCombatLockdown() or not FS:IsModuleEnabled(self.name) then return end
        self:UpdatePins()
        local quests=FS.modules.Quests
        if quests and FS:IsModuleEnabled("Quests") then quests:UpdateWorldPins() end
    end)
    local function menuToggle(key,label)
        T:Call(api.RegisterMenuToggle,"ForeverSuite",{
            id=key,label=label,section="ForeverSuite",
            get=function() return self.openMapCallbacks==api and FS:IsModuleEnabled(self.name) and self:Data()[key] end,
            set=function(on)
                if self.openMapCallbacks~=api or InCombatLockdown() or not FS:IsModuleEnabled(self.name) then return end
                FS:SettingAction(function()
                    self:Data()[key]=on==true
                    self:UpdatePins()
                end)
            end,
        })
    end
    if type(api.RegisterMenuToggle)=="function" then
        menuToggle("worldPins",FS.L.M_MAP_FOREVERSUITE_SAVED_PINS)
        menuToggle("worldRoute",FS.L.M_MAP_FOREVERSUITE_ROUTE_STOPS)
    end
end
local function worldMarkerPosition(pin,map,api)
    if not T:Number(map) then return end
    if api then
        local u,v=T:Call(api.WorldFromMap,pin.map,pin.x,pin.y)
        if T:Number(u) and T:Number(v) then
            local x,y=T:Call(api.MapFromWorld,map,u,v)
            if T:Number(x) and T:Number(y) then return x,y end
        end
    elseif pin.map==map then
        return pin.x,pin.y
    end
end
function M:Normalize()
    local valid={}
    for _,p in ipairs(self:Data().pins) do
        if type(p)=="table" and T:Number(p.map) and T:Number(p.x) and T:Number(p.y) and p.x>=0 and p.x<=1 and p.y>=0 and p.y<=1 and T:Text(p.name)~="" and #valid<100 then valid[#valid+1]=p end
    end
    self:Data().pins=valid
end
function M:Position()
    local id=T:Call(C_Map and C_Map.GetBestMapForUnit,"player")
    local pos=id and T:Call(C_Map.GetPlayerMapPosition,id,"player")
    if not pos then return end
    local x,y=T:Call(pos.GetXY,pos)
    if T:Number(x) and T:Number(y) and x>=0 and y>=0 and x<=1 and y<=1 then return id,x,y end
end
function M:SavePin(name)
    local id,x,y=self:Position(); if not id then self.status=FS.L.M_MAP_YOUR_POSITION_IS_UNAVAILABLE_IN_THIS; return end
    name=T:Text(name):match("^%s*(.-)%s*$")
    if name=="" then
        name=T:Text(T:Call(GetSubZoneText))
        if name=="" then name=T:Text(T:Call(GetZoneText)) end
        if name=="" then name=FS.L.M_MAP_SAVED_LOCATION end
    end
    if #self:Data().pins>=100 then self.status=FS.L.M_MAP_REMOVE_A_SAVED_PIN_BEFORE_ADDING; return end
    table.insert(self:Data().pins,{map=id,x=x,y=y,name=name:sub(1,60)})
    self.selected={pin=#self:Data().pins}
    if self.window then self.window.input:SetText("") end
    self:UpdatePins()
end
function M:Waypoint(row)
    if not row or not row.pin then return end
    local p=self:Data().pins[row.pin]
    if not p then return end
    if self.SetNavigation then self:SetNavigation(p); return end
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        T:Call(C_Map.SetUserWaypoint,UiMapPoint.CreateFromCoordinates(p.map,p.x,p.y)); T:Call(C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint,true)
    else self.status=p.name..": "..string.format("%.1f, %.1f",p.x*100,p.y*100)..FS.L.M_MAP_MAP_2..p.map..")" end
end
function M:Build()
    self.rows={}; local id,x,y=self:Position()
    self.status=id and string.format(FS.L.M_MAP_YOUR_LOCATION_1F_1F_MAP_D,x*100,y*100,id) or FS.L.M_MAP_COORDINATES_ARE_UNAVAILABLE_IN_THIS_AREA
    if id then
        local regions=T:Call(C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures,id)
        if regions then self.status=self.status.." | "..#regions..FS.L.M_MAP_EXPLORED_REGIONS end
    end
    for i,p in ipairs(self:Data().pins) do self.rows[#self.rows+1]={pin=i,text=p.name..string.format(" - %.1f, %.1f",p.x*100,p.y*100)..FS.L.M_MAP_MAP..p.map} end
    local name,kind,difficulty,difficultyName,_,_,_,instanceID=T:Call(GetInstanceInfo)
    if name and kind~="none" then self.rows[#self.rows+1]={text=FS.L.M_MAP_INSTANCE..name.." - "..(difficultyName or kind)} end
    for i=1,(T:Call(GetNumSavedInstances) or 0) do
        local n,_,reset,_,locked,_,_,raid,_,d,_,encounters,killed=T:Call(GetSavedInstanceInfo,i)
        if n and locked then self.rows[#self.rows+1]={text=FS.L.M_MAP_LOCKOUT..n.." | "..(killed or 0).."/"..(encounters or 0)..FS.L.M_MAP_BOSSES..math.ceil((reset or 0)/3600)..FS.L.M_MAP_H_UNTIL_RESET} end
    end
end
local function layoutWorldControls(toolbar,viewport)
    local width=viewport:GetWidth()
    local viewportScale=viewport:GetEffectiveScale()
    local parentScale=toolbar:GetParent():GetEffectiveScale()
    if not T:Number(width) or width<=0 or not T:Number(viewportScale) or viewportScale<=0
        or not T:Number(parentScale) or parentScale<=0 then return end
    local widthInParent=width*viewportScale/parentScale
    local margin=math.min(24,widthInParent/4)
    local scale=math.min(1,(widthInParent-margin)/toolbar:GetWidth())
    if toolbar:GetScale()~=scale then toolbar:SetScale(scale) end
    local world=toolbar:GetParent()
    local worldWidth=T:Call(world.GetWidth,world)
    local rootWidth=UIParent:GetWidth()
    local maximized=T:Call(world.IsMaximized,world)==true or
        (T:Number(worldWidth) and worldWidth*parentScale/UIParent:GetEffectiveScale()>=rootWidth*.9)
    local point,relative,relativePoint,x,y
    if maximized then point,relative,relativePoint,x,y="BOTTOMLEFT",world,"BOTTOMLEFT",12/scale,12/scale
    else point,relative,relativePoint,x,y="TOP",world,"BOTTOM",0,-6/scale end
    local oldPoint,anchor,oldRelative,oldX,oldY=toolbar:GetPoint()
    if oldPoint~=point or anchor~=relative or oldRelative~=relativePoint or oldX~=x or oldY~=y then
        toolbar:ClearAllPoints()
        toolbar:SetPoint(point,relative,relativePoint,x,y)
    end
end
function M:UpdateWorldControls(world)
    local db=self:Data()
    local f=self.worldControls
    if f and f:GetParent()~=world then f:Hide(); self.worldControls=nil; f=nil end
    local show=FS:IsModuleEnabled(self.name) and db.worldControls
    if not show then if f then f:Hide() end; return end
    if not f then
        local H=FS.HUD
        f=CreateFrame("Frame",nil,world,"BackdropTemplate"); self.worldControls=f
        f.fsSuiteStyle=true; f.ignoreInLayout=true; f:SetClampedToScreen(true)
        FS.Eclipse:Surface(f,"window"); f:SetSize(832,36)
        f:SetFrameLevel(world:GetFrameLevel()+12)
        f.zone=H:Button(f,FS.L.M_MAP_MY_ZONE,4,-3,94,function()
            if InCombatLockdown() then return end
            local api=self:GetStitchedMap()
            if api then
                local map,x,y=self:Position()
                if map then
                    local u,v=T:Call(api.WorldFromMap,map,x,y)
                    if T:Number(u) and T:Number(v) and T:Call(api.ShowWorld,u,v)==true then return end
                end
            end
            local id=T:Call(MapUtil and MapUtil.GetDisplayableMapForPlayer) or self:Position()
            if id then T:Call(world.SetMapID,world,id); self:UpdatePins() end
        end)
        f.pins=H:Button(f,"",102,-3,96,function() self:ToggleWorldLayer("worldPins") end)
        f.stops=H:Button(f,"",202,-3,104,function() self:ToggleWorldLayer("worldRoute") end)
        f.nodes=H:Button(f,"",310,-3,174,function()
            if InCombatLockdown() then return end
            local order={"Off","Auto","Mining","Herbalism","Skinning","Fishing"}
            if not FS:IsModuleEnabled("Professions") then return end
            local cur=self:Data().worldNodes or "Off"; local nextVal="Off"
            for i,v in ipairs(order) do if v==cur then nextVal=order[i%#order+1]; break end end
            self:Data().worldNodes=nextVal
            self:UpdatePins()
        end)
        f.zoneRoute=H:Button(f,FS.L.M_MAP_ZONE_ROUTE,488,-3,112,function()
            if InCombatLockdown() then return end
            local prof=FS.modules.Professions
            if not FS:IsModuleEnabled("Professions") or not prof or not prof.ApplyZoneGatheringRoute then return end
            local id=T:Call(world.GetMapID,world) or self:Position()
            local filter=self:Data().worldNodes
            prof:ApplyZoneGatheringRoute(id,filter)
        end)
        f.zoneRoute:HookScript("OnEnter",function(b)
            if not FS:IsModuleEnabled("Professions") then return end
            GameTooltip:SetOwner(b,"ANCHOR_TOP")
            GameTooltip:AddLine(FS.L.M_MAP_ZONE_GATHERING_ROUTE,1,0.85,0.4)
            local prof=FS.modules.Professions
            local id=T:Call(world.GetMapID,world) or self:Position()
            local list=prof and prof.GatheringRoutesForMap and prof:GatheringRoutesForMap(id) or {}
            if #list>0 then
                for _,entry in ipairs(list) do
                    local r=entry.route
                    GameTooltip:AddLine(("%s: %s (%d–%d)"):format(entry.profession,r.node,r.min,r.max),0.9,0.95,1)
                end
                GameTooltip:AddLine(FS.L.M_MAP_CLICK_TO_LOAD_THE_BEST_ROUTE,0.7,0.8,0.9,true)
            else
                GameTooltip:AddLine(FS.L.M_MAP_NO_GATHERING_ROUTE_PRESET_FOR_THIS,0.8,0.8,0.8,true)
            end
            GameTooltip:Show()
        end)
        f.zoneRoute:HookScript("OnLeave",function() GameTooltip:Hide() end)
        f.minimap=H:Button(f,"",604,-3,134,function() self:ToggleWorldLayer("minimapRoute") end)
        f.minimap:HookScript("OnEnter",function(b)
            GameTooltip:SetOwner(b,"ANCHOR_TOP")
            GameTooltip:AddLine(FS.L.M_MAP_MINIMAP_ROUTE_NODES,1,0.85,0.4)
            GameTooltip:AddLine(FS.L.M_MAP_TOGGLE_DISPLAYING_GATHERING_NODE_ICONS_AND,0.9,0.95,1,true)
            GameTooltip:Show()
        end)
        f.minimap:HookScript("OnLeave",function() GameTooltip:Hide() end)
        f.routes=H:Button(f,FS.L.M_MAP_ROUTES,742,-3,86,function() FS.modules.Workbench:Choose("Route Library") end)
        f.barButtons={
            {btn=f.zone,minW=94},{btn=f.pins,minW=96},{btn=f.stops,minW=104},
            {btn=f.nodes,minW=174},{btn=f.zoneRoute,minW=112},{btn=f.minimap,minW=134},{btn=f.routes,minW=86},
        }
        world:HookScript("OnSizeChanged",function()
            if self.worldControls==f and f:IsShown() and f.viewport and world:IsShown() and not InCombatLockdown() then layoutWorldControls(f,f.viewport) end
        end)
    end
    local pins=db.worldPins and FS.L.M_MAP_PINS_ON or FS.L.M_MAP_PINS_OFF
    local stops=db.worldRoute and FS.L.M_MAP_STOPS_ON or FS.L.M_MAP_STOPS_OFF
    local professions=FS:IsModuleEnabled("Professions")
    f.nodes:SetEnabled(professions); f.zoneRoute:SetEnabled(professions)
    local nodes=FS.L.M_MAP_NODES..tostring(professions and db.worldNodes or "Off")
    local mini=db.minimapRoute and FS.L.M_MAP_MINIMAP_ON or FS.L.M_MAP_MINIMAP_OFF
    if f.pins:GetText()~=pins then f.pins:SetText(pins) end
    if f.stops:GetText()~=stops then f.stops:SetText(stops) end
    if f.nodes and f.nodes:GetText()~=nodes then f.nodes:SetText(nodes) end
    if f.minimap and f.minimap:GetText()~=mini then f.minimap:SetText(mini) end
    if f.barButtons then
        local x=4
        for _,item in ipairs(f.barButtons) do
            local b=item.btn
            local label=b.fsLabel or (b.GetFontString and b:GetFontString())
            local tw=label and label.GetUnboundedStringWidth and T:Call(label.GetUnboundedStringWidth,label)
            local w=math.max(item.minW,T:Number(tw) and math.ceil(tw+24) or item.minW)
            b:SetWidth(w)
            if label and label.SetWidth then label:SetWidth(w-10) end
            b:ClearAllPoints(); b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-3)
            x=x+w+4
        end
        f:SetWidth(x)
    end
    local viewport=T:Call(world.GetCanvasContainer,world) or world.ScrollContainer
    if not viewport or not viewport.GetWidth or (viewport.IsForbidden and viewport:IsForbidden()) then viewport=world end
    if f.viewport~=viewport then
        f.viewport=viewport
        viewport:HookScript("OnSizeChanged",function()
            if self.worldControls==f and f.viewport==viewport and f:IsShown() and world:IsShown() and not InCombatLockdown() then
                layoutWorldControls(f,viewport)
            end
        end)
    end
    layoutWorldControls(f,viewport)
    f:Show()
end
function M:ToggleWorldLayer(key)
    if InCombatLockdown() then return end
    local db=self:Data()
    db[key]=not db[key]
    self:UpdatePins()
end
local function positionMarker(frame,canvas,x,y,point,level)
    if frame:GetParent()~=canvas then frame:SetParent(canvas) end
    if frame:GetFrameLevel()~=level then frame:SetFrameLevel(level) end
    local oldPoint,relative,_,oldX,oldY=frame:GetPoint()
    if oldPoint~=point or relative~=canvas or oldX~=x or oldY~=y then
        frame:ClearAllPoints(); frame:SetPoint(point,canvas,"TOPLEFT",x,y)
    end
    if not frame:IsShown() then frame:Show() end
end
function M:StopCapture()
    -- Closing the map hides its parent only. Release every child before it
    -- can be shown again by Blizzard or OpenMap, even if the map is closed.
    self:DisconnectOpenMap()
    if self.worldControls then self.worldControls:Hide() end
    if self.routeLineHost then self.routeLineHost:Hide() end
    for _,frame in ipairs(self.pinFrames) do frame:Hide() end
    for _,frame in ipairs(self.routeFrames) do frame:Hide() end
    for _,frame in ipairs(self.nodeFrames) do frame:Hide(); frame.node=nil end
end
function M:UpdatePins()
    if self.UpdateMinimapOverlay then self:UpdateMinimapOverlay() end
    if InCombatLockdown() or not FS:IsModuleEnabled(self.name) then return end
    self:ConnectOpenMap()
    local world=WorldMapFrame
    if not world or not world:IsShown() or (world.IsForbidden and world:IsForbidden()) then return end
    local canvas=T:Call(world.GetCanvas,world) or (world.ScrollContainer and world.ScrollContainer.Child)
    if not canvas or (canvas.IsForbidden and canvas:IsForbidden()) then return end
    self:UpdateWorldControls(world)
    local id=T:Call(world.GetMapID,world)
    local width,height=canvas:GetWidth(),canvas:GetHeight()
    local enabled=T:Number(width) and T:Number(height)
    local api=self:GetStitchedMap()
    local artLevel=api and T:Call(api.ArtTopLevel)
    local level=canvas:GetFrameLevel()+1
    if T:Number(artLevel) then level=math.max(level,artLevel+1) end
    local db=self:Data()
    local count,stopCount=0,0
    for i,p in ipairs(enabled and db.worldPins and db.pins or {}) do
        local x,y=worldMarkerPosition(p,id,api)
        if x then
            count=count+1; local f=self.pinFrames[count]
            if not f then
                f=FS.HUD:Button(canvas,"+",0,0,20,function() end)
                FS.Widgets:ClickOnce(f,function(b)
                    if InCombatLockdown() then return end
                    if IsShiftKeyDown and IsShiftKeyDown() then
                        local E=FS.Extensions; local queue=E:Data().waypointQueue; local pin=self:Data().pins[b.pin]
                        if E.gathering then FS:Print(FS.L.M_MAP_FINISH_RECORDING_THE_RUN_BEFORE_ADDING)
                        elseif pin and #queue<50 then queue[#queue+1]=E.Copy(pin); self:UpdatePins(); FS:Print(FS.L.M_MAP_ADDED_STOP..pin.name)
                        elseif pin then FS:Print(FS.L.M_MAP_THE_WAYPOINT_QUEUE_IS_FULL) end
                    else self:Waypoint({pin=b.pin}) end
                end)
                f:SetScript("OnEnter",function(b) local pin=self:Data().pins[b.pin]; if pin then GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine(pin.name); GameTooltip:AddLine(FS.L.M_MAP_SHIFT_CLICK_TO_ADD_A_ROUTE); GameTooltip:Show() end end)
                f:SetScript("OnLeave",function() GameTooltip:Hide() end); f:SetSize(20,20); self.pinFrames[count]=f
            end
            f.pin=i; positionMarker(f,canvas,x*width,-y*height,"CENTER",level)
        end
    end
    for i=count+1,#self.pinFrames do self.pinFrames[i]:Hide() end
    local queue=FS.Extensions and FS.Extensions:Data().waypointQueue
    local stopPoints=self.routePoints or {}
    self.routePoints=stopPoints
    local prof=FS.modules.Professions
    local routeColor=prof and prof.gatheringColors and prof.gatheringColors[self.activeGatheringProfession]
    for i,p in ipairs(enabled and db.worldRoute and queue or {}) do
        local x,y=worldMarkerPosition(p,id,api)
        if x then
            stopCount=stopCount+1
            local px,py=x*width,-y*height
            local pt=stopPoints[stopCount]
            if not pt then pt={}; stopPoints[stopCount]=pt end
            pt.px,pt.py,pt.index=px,py,i
            local marker=self.routeFrames[stopCount]
            if not marker then
                marker=CreateFrame("Frame",nil,canvas,"BackdropTemplate"); self.routeFrames[stopCount]=marker
                marker:SetBackdrop({bgFile=FS.HUD.texture,edgeFile=FS.HUD.texture,edgeSize=1})
                marker:SetBackdropColor(unpack(FS.Themes:Palette().surface))
                marker:SetBackdropBorderColor(FS.Themes:Accent())
                marker:SetSize(13,13); marker:EnableMouse(false)
                marker.number=FS.Widgets:Label(marker); marker.number:SetPoint("CENTER",0,0)
                marker.number:SetJustifyH("CENTER"); FS:ApplyFont(marker.number,9,"OUTLINE")
                marker.number:SetTextColor(1,1,1,1)
            end
            local label=tostring(i)
            if marker.number:GetText()~=label then marker.number:SetText(label) end
            marker:SetSize(#label>1 and 16 or 13,13)
            if routeColor then marker:SetBackdropBorderColor(routeColor[1],routeColor[2],routeColor[3],0.95)
            else marker:SetBackdropBorderColor(FS.Themes:Accent()) end
            local offset=routeColor and 6 or 0
            positionMarker(marker,canvas,px+offset,py+offset,"BOTTOMLEFT",level+1)
        end
    end
    for i=stopCount+1,#self.routeFrames do self.routeFrames[i]:Hide() end
    -- Draw connecting route lines between consecutive route stops (and close the loop for gathering routes).
    local lineCount=0
    if stopCount>=2 then
        local host=self.routeLineHost
        if not host or host:GetParent()~=canvas then
            if host then host:Hide() end
            host=CreateFrame("Frame",nil,canvas)
            host:SetAllPoints(canvas); host:EnableMouse(false)
            self.routeLineHost=host; self.routeLines={}
        end
        host:SetFrameLevel(math.max(1,level-1)); host:Show()
        local closeLoop=stopCount>=3 and stopCount==#queue and routeColor~=nil
        local segments=closeLoop and stopCount or (stopCount-1)
        local lr,lg,lb=0.20,0.82,0.94
        if routeColor then lr,lg,lb=routeColor[1],routeColor[2],routeColor[3]
        elseif FS.Themes then local pal=FS.Themes:Palette(); lr,lg,lb=pal.accent[1],pal.accent[2],pal.accent[3] end
        for i=1,segments do
            local a=stopPoints[i]
            local b=stopPoints[(i%stopCount)+1]
            local adjacent=i==stopCount or b.index==a.index+1
            if adjacent then lineCount=lineCount+1 end
            local seg=adjacent and self.routeLines[lineCount]
            if adjacent and not seg and host.CreateLine then
                local shadow=host:CreateLine(nil,"BACKGROUND")
                shadow:SetTexture(FS.HUD.texture); shadow:SetVertexColor(0,0,0,.72); shadow:SetThickness(4.5)
                local line=host:CreateLine(nil,"ARTWORK")
                line:SetTexture(FS.HUD.texture); line:SetThickness(2.4)
                seg={shadow=shadow,line=line}
                self.routeLines[lineCount]=seg
            end
            if seg then
                seg.shadow:SetStartPoint("TOPLEFT",canvas,a.px,a.py)
                seg.shadow:SetEndPoint("TOPLEFT",canvas,b.px,b.py)
                seg.shadow:Show()
                seg.line:SetVertexColor(lr,lg,lb,.92)
                seg.line:SetStartPoint("TOPLEFT",canvas,a.px,a.py)
                seg.line:SetEndPoint("TOPLEFT",canvas,b.px,b.py)
                seg.line:Show()
            end
        end
    elseif self.routeLineHost then
        self.routeLineHost:Hide()
    end
    for i=lineCount+1,#self.routeLines do
        self.routeLines[i].shadow:Hide(); self.routeLines[i].line:Hide()
    end
    local nodeCount=0
    local nodes=enabled and db.worldNodes and db.worldNodes~="Off" and FS:IsModuleEnabled("Professions")
        and prof and prof.GatheringNodesForMap and prof:GatheringNodesForMap(id,db.worldNodes) or {}
    for _,node in ipairs(nodes) do
        local x,y=worldMarkerPosition(node,id,api)
        if x then
            nodeCount=nodeCount+1
            local marker=self.nodeFrames[nodeCount]
            if not marker then
                marker=FS.HUD:Button(canvas,"",0,0,20,function() end)
                marker.icon=marker:CreateTexture(nil,"ARTWORK")
                marker.icon:SetPoint("TOPLEFT",marker,"TOPLEFT",2,-2)
                marker.icon:SetPoint("BOTTOMRIGHT",marker,"BOTTOMRIGHT",-2,2)
                marker.icon:SetTexCoord(0.08,0.92,0.08,0.92)
                FS.Widgets:ClickOnce(marker,function(b)
                    if InCombatLockdown() or not b.node then return end
                    local n=b.node
                    if IsShiftKeyDown and IsShiftKeyDown() then
                        local E=FS.Extensions; local queue=E:Data().waypointQueue
                        if E.gathering then FS:Print(FS.L.M_MAP_FINISH_RECORDING_THE_RUN_BEFORE_ADDING)
                        elseif #queue<50 then queue[#queue+1]={map=n.map,x=n.x,y=n.y,name=n.name}; self:UpdatePins(); FS:Print(FS.L.M_MAP_ADDED_STOP..n.name) end
                    elseif self.SetNavigation then
                        self:SetNavigation({map=n.map,x=n.x,y=n.y,name=n.name})
                    end
                end)
                marker:SetScript("OnEnter",function(b)
                    if not b.node then return end
                    local n=b.node
                    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
                    GameTooltip:AddLine(n.name,n.color[1],n.color[2],n.color[3])
                    GameTooltip:AddLine(("%s (%d–%d) | %.1f, %.1f"):format(n.profession,n.min,n.max,n.x*100,n.y*100),1,1,1)
                    GameTooltip:AddLine(FS.L.M_MAP_CLICK_TO_NAVIGATE_SHIFT_CLICK_TO,.7,.8,.9,true)
                    GameTooltip:Show()
                end)
                marker:SetScript("OnLeave",function() GameTooltip:Hide() end)
                marker:SetSize(20,20)
                self.nodeFrames[nodeCount]=marker
            end
            marker.node=node
            marker:SetText("")
            if marker.icon then
                marker.icon:SetTexture(node.icon or (prof and prof.gatheringIcons and prof.gatheringIcons[node.profession]) or "Interface\\Icons\\INV_Misc_Map_01")
                marker.icon:Show()
            end
            if marker.SetBackdropBorderColor then marker:SetBackdropBorderColor(node.color[1],node.color[2],node.color[3],1) end
            positionMarker(marker,canvas,x*width,-y*height,"CENTER",level)
        end
    end
    for i=nodeCount+1,#self.nodeFrames do self.nodeFrames[i]:Hide(); self.nodeFrames[i].node=nil end
end
function M:WantsTick()
    local db=self:Data()
    if db.worldControls or db.worldPins or db.worldRoute then return true end
    if db.worldNodes and db.worldNodes~="Off" and FS:IsModuleEnabled("Professions") then return true end
    return db.navigation and (self.manualTarget~=nil or self:UsesQuestLog() or self.releasePending==true)
end
function M:WantsEvent(event,shown)
    local db=self:Data()
    if event=="MAP_EXPLORATION_UPDATED" or event=="UPDATE_INSTANCE_INFO" then return shown end
    if event=="PLAYER_ENTERING_WORLD" then return db.navigation end
    if event=="PLAYER_REGEN_DISABLED" then return db.navigation and db.navHideCombat end
    if event:sub(1,6)=="QUEST_" then
        if not db.navigation or not FS:IsModuleEnabled("Quests") then return false end
        if event=="QUEST_ACCEPTED" then return db.autoQuest end
        return self.questID~=nil or db.autoQuest and db.autoNext
    end
    return self:WantsTick() or shown
end
function M:RefreshOnEvent(event)
    return event=="MAP_EXPLORATION_UPDATED" or event=="UPDATE_INSTANCE_INFO" or event=="ZONE_CHANGED_NEW_AREA"
end
function M:Tick()
    local db=self:Data()
    if (WorldMapFrame and WorldMapFrame:IsShown()) or
        (db.minimapRoute and not (self.minimapTicker and self.minimapTicker:IsShown()) and
        (db.worldNodes~="Off" and FS:IsModuleEnabled("Professions") or db.worldRoute and #FS.Extensions:Data().waypointQueue>=2)) then self:UpdatePins() end
    local quests=FS.modules.Quests
    if db.navigation and (self.manualTarget or self.releasePending or
        self:UsesQuestLog() and not quests.logQueued and (self.questID or quests:LogStale() or #quests.rows>0)) then
        self:UpdateNavigation(true)
    end
end
local base=M.SettingsChanged
function M:SettingsChanged()
    base(self)
    FS.modules.Professions:SyncGatheringWatcher()
    self:UpdatePins()
    if self.UpdateNavigation then self:UpdateNavigation() end
    if FS.Style and not InCombatLockdown() then FS.Style:Minimap() end
end
M.actions={{label=FS.L.M_MAP_SAVE_LOCATION,run=function(self,text) self:SavePin(text) end},
    {label=FS.L.M_MAP_NAVIGATE_TO_PIN,run=function(self) self:Waypoint(self.selected) end},
    {label=FS.L.M_MAP_REMOVE_PIN,run=function(self) if self.selected and self.selected.pin then table.remove(self:Data().pins,self.selected.pin); self.selected=nil; self:UpdatePins() end end},
    {label=FS.L.M_MAP_ROUTE_LIBRARY,run=function() FS.modules.Workbench:Choose("Route Library") end}}
