local _,FS=...
local P,T,H=FS.GamePanels,FS.Tools,FS.HUD
local M,Q=FS.modules.Map,FS.modules.Quests
local W,D=630,420
local pages={
    {key="areas",title="Regions",icon="Map"},
    {key="quests",title="Quest locations",icon="Quests"},
    {key="poi",title="Landmarks",icon="MinimapButtons"},
    {key="pins",title="Saved places",icon="Star"},
}
local function positive(n) return T:Number(n) and n>0 end
local function valid(x,y) return T:Number(x) and T:Number(y) and x>=0 and x<=1 and y>=0 and y<=1 end
local function tableOK(t) return H:Safe(t) and type(t)=="table" end
local function list(t) if tableOK(t) then return t end; return {} end
local function xy(pos)
    if H:Safe(pos) and pos then
        if pos.GetXY then return T:Call(pos.GetXY,pos) end
        return pos.x,pos.y
    end
end
local function home()
    local id=T:Call(C_Map.GetBestMapForUnit,"player")
    if positive(id) then return id end
    return T:Call(C_Map.GetFallbackWorldMapID)
end
local function change(v,id)
    if not positive(id) then return end
    v.mapID=id; v.focusQuest=nil
    local c=v.atlas
    if c then c.zoom=1; c.dx=0; c.dy=0; c.first=1; c.drag=nil end
end
local function open(v,id,tab)
    if InCombatLockdown() or not v:IsShown() then return end
    v.follow=false; change(v,id); v:Render(tab or "areas")
end
local function locate(c,x,y)
    return c.dx+x*c.width,c.dy+y*c.height
end
local function cursor(c)
    local x,y=T:Call(_G.GetCursorPosition)
    local l,t,s=T:Call(c.map.GetLeft,c.map),T:Call(c.map.GetTop,c.map),T:Call(c.map.GetEffectiveScale,c.map)
    if T:Number(x) and T:Number(y) and T:Number(l) and T:Number(t) and positive(s) then return x/s-l,t-y/s end
end
local function pan(n,size,frame)
    if size<frame then return (frame-size)/2 end
    return math.max(frame-size,math.min(0,n))
end
local function setPosition(f,x,y)
    f:ClearAllPoints(); f:SetPoint("CENTER",f:GetParent(),"TOPLEFT",x,-y)
end
local function player(c)
    local x,y=xy(T:Call(C_Map.GetPlayerMapPosition,c.id,"player"))
    local show=valid(x,y)
    if show then
        local left,top=locate(c,x,y)
        setPosition(c.arrow,left,top)
        local facing=T:Call(_G.GetPlayerFacing)
        if c.arrow.SetRotation and T:Number(facing) then c.arrow:SetRotation(facing) end
    end
    c.arrow:SetShown(show)
    c.view.badge:SetText(show and string.format("%.1f, %.1f",100*x,100*y) or "")
end
local scaleTiles
local function project(c)
    c.width=c.w*c.zoom; c.height=c.h*c.zoom
    c.dx=pan(c.dx,c.width,W); c.dy=pan(c.dy,c.height,D)
    c.sheet:ClearAllPoints(); c.sheet:SetPoint("TOPLEFT",c.dx,-c.dy)
    c.sheet:SetSize(c.width,c.height)
    for i=1,c.count do
        local b=c.markers[i]
        setPosition(b,locate(c,b.place.x,b.place.y))
    end
    c.minus:SetEnabled(c.zoom>1); c.plus:SetEnabled(c.zoom<5)
    c.reset:SetText(math.floor(c.zoom*100+.5).."%")
    player(c)
end
local function zoom(c,d,x,y)
    if not c.ready or InCombatLockdown() then return end
    x=x or W/2; y=y or D/2
    local target=math.max(1,math.min(5,c.zoom+d*.5))
    c.dx=x-(x-c.dx)*target/c.zoom; c.dy=y-(y-c.dy)*target/c.zoom
    c.zoom=target
    project(c); scaleTiles(c)
end
-- Anchor the texture edges as fractions of a single scaled sheet. Only the
-- sheet moves during drag and zoom, keeping the final partial tiles aligned.
local function grid(c,files,w,h,tw,th,x,y,overlay)
    if not tableOK(files) or not positive(w) or not positive(h) or not positive(tw) or not positive(th) then return end
    if not T:Number(x) or not T:Number(y) then return end
    local cols=math.ceil(w/tw)
    for i,id in ipairs(files) do
        local u=(i-1)%cols*tw
        local v=math.floor((i-1)/cols)*th
        if v>=h or c.used>=512 then break end
        if positive(id) then
            local rw,rh=math.min(tw,w-u),math.min(th,h-v)
            local fw,fh=tw,th
            if overlay then
                -- Edge overlays are stored in the smallest power-of-two file.
                fw,fh=16,16
                while fw<rw do fw=fw*2 end
                while fh<rh do fh=fh*2 end
            end
            c.used=c.used+1
            local tile=c.tiles[c.used]
            if not tile then
                tile=c.sheet:CreateTexture(nil,"BACKGROUND")
                c.tiles[c.used]=tile
                if tile.SetSnapToPixelGrid then tile:SetSnapToPixelGrid(false) end
                if tile.SetTexelSnappingBias then tile:SetTexelSnappingBias(0) end
            end
            tile:SetDrawLayer(overlay and "ARTWORK" or "BACKGROUND")
            tile:SetTexture(id); tile:SetTexCoord(0,rw/fw,0,rh/fh)
            tile.fsLeft,tile.fsTop,tile.fsWidth,tile.fsHeight=(x+u)/c.lw,(y+v)/c.lh,rw/c.lw,rh/c.lh
            tile:Show()
        end
    end
end
scaleTiles=function(c)
    for i=1,c.used do
        local tile=c.tiles[i]
        tile:ClearAllPoints(); tile:SetPoint("TOPLEFT",tile.fsLeft*c.width,-tile.fsTop*c.height)
        tile:SetSize(tile.fsWidth*c.width,tile.fsHeight*c.height)
    end
end
local function artwork(c)
    local api=_G.C_Map
    local stamp=T:Call(api and api.GetMapArtID,c.id)
    if c.lastID==c.id and c.stamp==stamp and c.ready then return end
    c.lastID,c.stamp,c.used,c.ready=c.id,stamp,0,false
    local layers=T:Call(api and api.GetMapArtLayers,c.id)
    local layer=tableOK(layers) and layers[1]
    if tableOK(layer) and positive(layer.layerWidth) and positive(layer.layerHeight) then
        c.lw,c.lh=layer.layerWidth,layer.layerHeight
        local scale=math.min(W/c.lw,D/c.lh)
        c.w,c.h=c.lw*scale,c.lh*scale
        grid(c,T:Call(C_Map.GetMapArtLayerTextures,c.id,1),c.lw,c.lh,layer.tileWidth,layer.tileHeight,0,0)
        c.ready=c.used>0
        local ex=_G.C_MapExplorationInfo
        for _,r in ipairs(list(T:Call(ex and ex.GetExploredMapTextures,c.id))) do
            if tableOK(r) and H:Safe(r.isShownByMouseOver) and not r.isShownByMouseOver then
                grid(c,r.fileDataIDs,r.textureWidth,r.textureHeight,256,256,r.offsetX,r.offsetY,true)
            end
        end
    end
    for i=c.used+1,#c.tiles do
        local tile=c.tiles[i]
        if tile:IsShown() then tile:Hide(); tile:SetTexture(nil) end
    end
    if not c.ready then c.w,c.h=W,D end
    c.sheet:SetShown(c.ready); c.empty:SetShown(not c.ready)
end

-- A separate canvas shares the world map's tile projection. It only reads
-- catalog coordinates and never opens a game panel or sets a waypoint.
local function routePin(c,i)
    local pin=CreateFrame("Frame",nil,c.overlay,"BackdropTemplate")
    pin:SetBackdrop({bgFile=H.texture,edgeFile=H.texture,edgeSize=1})
    pin:SetFrameLevel(c.overlay:GetFrameLevel()+(i==1 and 2 or 1))
    pin.number=FS.Widgets:Label(pin); pin.number:SetPoint("CENTER")
    pin.number:SetText(tostring(i)); FS:ApplyFont(pin.number,11,"")
    if pin.SetMouseMotionEnabled then pin:SetMouseMotionEnabled(true) else pin:EnableMouse(true) end
    pin:SetScript("OnEnter",function(self)
        local r=c.route
        local pt=r and r.stops[i]
        if not pt then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        GameTooltip:AddLine(i==1 and "Start" or "Stop "..i,1,.83,.4)
        GameTooltip:AddLine(r.node,1,1,1,true)
        GameTooltip:AddLine(("%s  ·  %.1f, %.1f"):format(r.zone,100*pt[1],100*pt[2]),.87,.85,1)
        GameTooltip:Show()
    end)
    pin:SetScript("OnLeave",function(self)
        if not GameTooltip.IsOwned or GameTooltip:IsOwned(self) then GameTooltip:Hide() end
    end)
    c.pins[i]=pin
    return pin
end
local function routeSegment(c,i)
    local shadow=c.overlay:CreateLine(nil,"BACKGROUND")
    shadow:SetTexture(H.texture); shadow:SetThickness(5); shadow:SetVertexColor(.04,.03,.08,.92)
    local line=c.overlay:CreateLine(nil,"ARTWORK")
    line:SetTexture(H.texture); line:SetThickness(2.5)
    c.segments[i]={shadow,line}
    return c.segments[i]
end
local function drawRoute(c)
    local r=c.route
    if not r then return end
    local w,h=c.map:GetWidth(),c.map:GetHeight()
    local x1,x2,y1,y2=1,0,1,0
    for _,p in ipairs(r.stops) do
        x1,x2=math.min(p[1],x1),math.max(p[1],x2)
        y1,y2=math.min(p[2],y1),math.max(p[2],y2)
    end
    -- Keep both axes at the same scale, including narrow fishing routes.
    -- Compute offsets in map pixels before projecting the pins and lines.
    local scale=math.min(w/c.w,h/c.h)
    if not c.fullZone then
        scale=math.min(scale*14,(w-44)/math.max(1,(x2-x1)*c.w),(h-44)/math.max(1,(y2-y1)*c.h))
    end
    c.width,c.height=c.w*scale,c.h*scale
    c.dx=pan((w-(x1+x2)*c.width)/2,c.width,w)
    c.dy=pan((h-(y1+y2)*c.height)/2,c.height,h)
    c.sheet:ClearAllPoints(); c.sheet:SetPoint("TOPLEFT",c.dx,-c.dy)
    c.sheet:SetSize(c.width,c.height)
    if c.ready then scaleTiles(c) end
    local accent=FS.Themes:Palette().accent
    local pr,pg,pb=unpack(accent)
    -- A pair constrains both pins equally. Reuse scratch space across redraws.
    local sizes=c.pinSizes
    for i=1,#r.stops do sizes[i]=i==1 and 21 or c.fullZone and 9 or 18 end
    for i,p in ipairs(r.stops) do
        for j=i+1,#r.stops do
            local other=r.stops[j]
            local dx,dy=math.abs(p[1]-other[1])*c.width,math.abs(p[2]-other[2])*c.height
            local gap=math.max(dx,dy)
            -- Never displace a stop or shrink the numbered start in full-zone view.
            if c.fullZone and i==1 then
                sizes[j]=math.min(sizes[j],math.max(6,math.floor(2*gap-21)))
            else
                local limit=math.max(c.fullZone and 6 or 12,math.floor(gap)-1)
                sizes[i],sizes[j]=math.min(sizes[i],limit),math.min(sizes[j],limit)
            end
        end
    end
    local lastX,lastY
    for i,p in ipairs(r.stops) do
        local x,y=locate(c,p[1],p[2])
        local pin=c.pins[i] or routePin(c,i)
        local compact=c.fullZone and i>1
        local size=sizes[i]
        pin:SetSize(size,size); pin.number:SetShown(not compact)
        if i==1 then
            pin:SetBackdropColor(1,.79,.32,1); pin.number:SetTextColor(.07,.05,.1)
        else
            pin:SetBackdropColor(.06,.05,.12,1); pin.number:SetTextColor(1,1,1)
        end
        pin:SetBackdropBorderColor(pr,pg,pb,1)
        setPosition(pin,x,y); pin:Show()
        if lastX then
            local pair=c.segments[i-1] or routeSegment(c,i-1)
            pair[2]:SetVertexColor(pr,pg,pb,1)
            for _,line in ipairs(pair) do
                line:SetStartPoint("TOPLEFT",c.overlay,lastX,-lastY)
                line:SetEndPoint("TOPLEFT",c.overlay,x,-y)
                line:Show()
            end
        end
        lastX,lastY=x,y
    end
    for i=#r.stops+1,#c.pins do c.pins[i]:Hide() end
    for i=#r.stops,#c.segments do c.segments[i][1]:Hide(); c.segments[i][2]:Hide() end
    c.toggle:SetText(c.fullZone and "Fit route" or "Full zone")
end
local function createPreview(f)
    local card=CreateFrame("Frame",nil,f,"BackdropTemplate")
    FS.Eclipse:Surface(card,"card")
    local c={frame=card,tiles={},pins={},segments={},pinSizes={}}
    local map=CreateFrame("Frame",nil,card)
    map:SetPoint("TOPLEFT",6,-40); map:SetClipsChildren(true)
    c.map=map; c.sheet=CreateFrame("Frame",nil,map)
    c.empty=map:CreateTexture(nil,"BACKGROUND"); c.empty:SetAllPoints()
    c.empty:SetColorTexture(.06,.055,.10,1)
    c.overlay=CreateFrame("Frame",nil,map); c.overlay:SetAllPoints()
    c.overlay:SetFrameLevel(map:GetFrameLevel()+3)
    local tint=c.overlay:CreateTexture(nil,"BACKGROUND",nil,-2)
    tint:SetAllPoints(); tint:SetColorTexture(.04,.03,.08,.16)
    c.icon=FS.Eclipse:Icon(card,"Compass",44); c.icon:SetPoint("CENTER",0,16)
    c.title=H:Label(card,"",12,-12,200); c.title.fsFace=FS.boldFont; FS:ApplyFont(c.title,14)
    c.title:SetWordWrap(false)
    c.info=FS.Widgets:Label(card); c.info:SetJustifyH("CENTER")
    c.toggle=H:Button(card,"Full zone",0,0,112,function()
        if c.route then c.fullZone=not c.fullZone; drawRoute(c) end
    end)
    c.toggle:ClearAllPoints(); c.toggle:SetPoint("TOPRIGHT",-6,-5)
    card:SetScript("OnHide",function()
        c.route=nil; c.lastID=nil
        for i=1,c.used or 0 do c.tiles[i]:SetTexture(nil) end
        c.used=0
    end)
    f.gatherPreview=c
    return c
end
function P:LayoutGatherPreview(f,x,y,width,height)
    local c=f.gatherPreview or createPreview(f)
    local r=f.fsGatherSelection and f.fsGatherSelection.route
    c.frame:ClearAllPoints(); c.frame:SetPoint("TOPLEFT",x,-y); c.frame:SetSize(width,height); c.frame:Show()
    c.title:SetWidth(width-136); c.title:SetText(r and r.zone or "Route preview")
    c.info:ClearAllPoints(); c.info:SetWidth(width-16)
    c.info:SetTextColor(unpack(FS.Themes:Palette().secondary))
    c.icon:SetShown(not r); c.toggle:SetShown(r~=nil); c.map:SetShown(r~=nil)
    if not r then
        c.route=nil; c.info:SetPoint("CENTER",0,-28)
        c.info:SetText("Select a route to see its stops on the map.")
        return
    end
    if c.route~=r then c.fullZone=false end
    c.route=r; c.id=r.map
    c.map:SetSize(width-12,height-72)
    artwork(c)
    local first=r.stops[1]
    c.info:SetPoint("BOTTOM",0,8)
    c.info:SetText(("%sStart %.1f, %.1f  ·  %d stops"):format(c.ready and "" or "Outline  ·  ",100*first[1],100*first[2],#r.stops))
    drawRoute(c)
end
local function navigate(c,p)
    if InCombatLockdown() then return end
    if not M:Data().navigation then c.hint:SetText("Enable waypoint navigation in Map settings."); return end
    M:SetNavigation({map=c.id,x=p.x,y=p.y,name=p.name})
    c.view:Render()
end
local function activate(b)
    local p,c=b.place,b.owner
    if not p or InCombatLockdown() then return end
    if p.link then open(c.view,p.link)
    elseif p.quest then P:Show("QuestLog",p.quest)
    else navigate(c,p) end
end
local function tooltip(b)
    local p=b.place
    if not p then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine(p.name,1,.86,.54,true)
    if p.x then GameTooltip:AddLine(string.format("%.1f, %.1f",p.x*100,p.y*100),1,1,1) end
    GameTooltip:AddLine(p.link and "Open map" or p.quest and "View quest" or "Set waypoint",.6,.8,1)
    GameTooltip:Show()
end
local function bind(b,c)
    b.owner=c
    b:SetScript("OnEnter",tooltip); b:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function marker(c,p)
    c.count=c.count+1
    local b=c.markers[c.count]
    if not b then
        b=CreateFrame("Button",nil,c.map); c.markers[c.count]=b
        b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetAllPoints()
        b:SetScript("OnClick",activate); bind(b,c)
    end
    b.place=p
    local size=p.focus and 32 or 22
    b:SetSize(size,size); b:SetFrameLevel(c.map:GetFrameLevel()+(p.focus and 5 or p.quest and 4 or 3))
    if T:Text(p.atlas)~="" and b.icon.SetAtlas then
        FS:ClearMenuIcon(b.icon)
        if not pcall(b.icon.SetAtlas,b.icon,p.atlas,false) then FS:SetMenuIcon(b.icon,p.icon) end
    else FS:SetMenuIcon(b.icon,p.icon) end
    b:SetShown(c.ready)
end
local function sidebar(c)
    local n=#c.entries
    c.first=math.min(c.first,math.max(1,1+math.floor((n-1)/8)*8))
    c.prev:SetEnabled(c.first>1); c.next:SetEnabled(c.first+8<=n)
    c.counter:SetText((n==0 and 0 or math.ceil(c.first/8)).." / "..math.ceil(n/8))
    for i,b in ipairs(c.cells) do
        local p=c.entries[c.first+i-1]
        b.place=p; b:SetShown(p~=nil)
        if p then
            b:SetText(p.name)
            FS.modules.Bags:StorageHighlight(b,p.focus==true,false)
        end
    end
    c.none:SetShown(n==0)
end
local function places(c,tab)
    local function add(kind,p)
        if p.x and valid(p.x,p.y) then marker(c,p) elseif not p.link then return end
        if tab==kind then c.entries[#c.entries+1]=p end
    end
    c.entries={}; c.count=0
    if tab=="areas" then
        for _,info in ipairs(list(T:Call(C_Map.GetMapChildrenInfo,c.id))) do
            if tableOK(info) and positive(info.mapID) and T:Text(info.name)~="" then
                add("areas",{link=info.mapID,name=info.name})
            end
        end
        table.sort(c.entries,function(a,b) return a.name<b.name end)
    end
    local api=_G.C_AreaPoiInfo
    if api then
        for _,id in ipairs(list(T:Call(api.GetAreaPOIForMap,c.id))) do
            local poi=positive(id) and T:Call(api.GetAreaPOIInfo,c.id,id)
            if tableOK(poi) and T:Text(poi.name)~="" then
                local x,y=xy(poi.position)
                if valid(x,y) then add("poi",{x=x,y=y,name=poi.name,atlas=poi.atlasName,icon="Map"}) end
            end
        end
    end
    for _,info in ipairs(list(T:Call(C_Map.GetMapLinksForMap,c.id))) do
        if tableOK(info) and positive(info.linkedUiMapID) and T:Text(info.name)~="" then
            local x,y=xy(info.position)
            if valid(x,y) then add("poi",{link=info.linkedUiMapID,x=x,y=y,name=info.name,atlas=info.atlasName,icon="Map"}) end
        end
    end
    if P:Enabled("QuestLog") and (Q:Data().worldMap or tab=="quests") then
        local rows,byID=Q:ReadLog()
        for _,loc in ipairs(Q.QuestLocations({rows=rows,byID=byID},c.id)) do
            local q=loc.row
            add("quests",{x=loc.x,y=loc.y,name=q.title,quest=q.id,icon=Q:PinIcon(q),focus=c.view.focusQuest==q.id})
        end
    end
    local db=M:Data()
    if db.worldPins or tab=="pins" then
        for _,p in ipairs(db.pins) do
            if p.map==c.id then add("pins",{x=p.x,y=p.y,name=p.name,icon="Star"}) end
        end
    end
    local dest=M.destination
    if dest and dest.map==c.id and valid(dest.x,dest.y) then
        marker(c,{x=dest.x,y=dest.y,name=dest.name or "Waypoint",icon="Map",focus=true})
    end
    for i=c.count+1,#c.markers do c.markers[i].point=nil; c.markers[i]:Hide() end
    sidebar(c)
end
local function update(c,dt)
    if not c.view:IsShown() or InCombatLockdown() then return end
    if c.drag then
        local x,y=cursor(c)
        local d=c.drag
        if x and (d.moved or math.abs(x-d.x)+math.abs(y-d.y)>3) then
            d.moved=true
            c.dx=d.left+x-d.x; c.dy=d.top+y-d.y
            project(c)
        end
    end
    c.elapsed=c.elapsed+dt
    if c.elapsed>=.12 then
        c.elapsed=0; player(c)
        local x,y=cursor(c)
        if x and x>=0 and x<=W and y>=0 and y<=D and c.ready then
            local u,v=(x-c.dx)/c.width,(y-c.dy)/c.height
            if valid(u,v) then c.cursor:SetText(string.format("%.1f, %.1f",100*u,100*v)); return end
        end
        c.cursor:SetText("")
    end
end
local function release(c,key)
    local drag=c.drag; c.drag=nil
    if InCombatLockdown() or not c.ready then return end
    if key=="RightButton" and c.parent then open(c.view,c.parent); return end
    if key~="LeftButton" or not drag or drag.moved then return end
    local x,y=cursor(c)
    if not x or x<0 or y<0 or x>W or y>D or math.abs(x-drag.x)+math.abs(y-drag.y)>4 then return end
    local u,v=(x-c.dx)/c.width,(y-c.dy)/c.height
    if not valid(u,v) then return end
    local name=c.name..string.format("  %.1f, %.1f",u*100,v*100)
    if T:Call(_G.IsControlKeyDown) then
        navigate(c,{x=u,y=v,name=name})
    elseif T:Call(_G.IsShiftKeyDown) then
        local pins=M:Data().pins
        if #pins>=100 then c.hint:SetText("Remove a saved pin first."); return end
        pins[#pins+1]={map=c.id,x=u,y=v,name=name}
        M:UpdatePins(); c.view:Render("pins")
    else
        local info=T:Call(C_Map.GetMapInfoAtPosition,c.id,u,v)
        if tableOK(info) and positive(info.mapID) and info.mapID~=c.id then open(c.view,info.mapID) end
    end
end
local function build(v,f)
    local c={view=v,tiles={},markers={},cells={},elapsed=0,zoom=1,first=1,dx=0,dy=0}
    v.atlas=c
    local map=CreateFrame("Frame",nil,f); c.map=map
    map:SetSize(W,D); map:SetPoint("TOPLEFT",11,-10); map:SetClipsChildren(true)
    map:EnableMouse(true); map:EnableMouseWheel(true)
    c.sheet=CreateFrame("Frame",nil,map)
    c.empty=P:Label(map,"No artwork for this area. Choose a region or return to your zone.",75,193,480,15,17,true)
    c.empty:SetWordWrap(true); c.empty:SetJustifyH("CENTER")
    local overlay=CreateFrame("Frame",nil,map); overlay:SetAllPoints(); overlay:SetFrameLevel(map:GetFrameLevel()+7)
    c.arrow=overlay:CreateTexture(nil,"OVERLAY"); c.arrow:SetSize(30,30)
    c.arrow:SetTexture("Interface\\Minimap\\MinimapArrow")
    map:SetScript("OnMouseWheel",function(_,d) zoom(c,d,cursor(c)) end)
    map:SetScript("OnMouseDown",function(_,key)
        if key~="LeftButton" or not c.ready then return end
        local x,y=cursor(c)
        if x then c.drag={x=x,y=y,left=c.dx,top=c.dy} end
    end)
    map:SetScript("OnMouseUp",function(_,key) release(c,key) end)
    c.up=P:Button(f,"Up one level",653,10,102,function() if c.parent then open(v,c.parent) end end)
    c.home=P:Button(f,"My zone",762,10,106,function() open(v,home()); v.follow=true end)
    for i=1,8 do
        local b=P:Button(f,"",653,50+(i-1)*39,215,activate)
        b.fsLabel:SetWordWrap(false); b.fsLabel:SetWidth(198); c.cells[i]=b; bind(b,c)
    end
    c.none=P:Label(f,"",659,160,202,14,16,true)
    c.none:SetWordWrap(true); c.none:SetJustifyH("CENTER")
    c.prev=P:Button(f,"<",653,363,54,function() c.first=math.max(1,c.first-8); sidebar(c) end)
    c.counter=P:Label(f,"",713,370,94,14,16,true); c.counter:SetJustifyH("CENTER")
    c.next=P:Button(f,">",814,363,54,function() c.first=c.first+8; sidebar(c) end)
    c.clear=P:Button(f,"Clear waypoint",653,401,215,function()
        if not InCombatLockdown() then M:ClearNavigation(); v:Render() end
    end)
    c.minus=P:Button(f,"-",11,435,35,function() zoom(c,-1) end)
    c.reset=P:Button(f,"100%",51,435,68,function() zoom(c,-10) end)
    c.plus=P:Button(f,"+",124,435,35,function() zoom(c,1) end)
    c.cursor=P:Label(f,"",170,442,90,13,14,true)
    c.hint=P:Label(f,"",266,442,600,13,14)
    c.hint:SetJustifyH("RIGHT")
    c.tick=function(_,dt) update(c,dt) end
    return c
end
local function render(v,f,page)
    local c=v.atlas or build(v,f)
    c.id=v.mapID
    if c.tab~=page.key then c.first=1; c.tab=page.key end
    local info=list(T:Call(C_Map.GetMapInfo,c.id))
    c.name=T:Text(info.name)
    if c.name=="" then c.name="World Map" end
    c.parent=positive(info.parentMapID) and info.parentMapID~=c.id and info.parentMapID or nil
    c.up:SetEnabled(c.parent~=nil)
    c.clear:SetEnabled(M.destination~=nil or M.manualTarget~=nil)
    c.none:SetText(page.key=="areas" and "No smaller regions. Right-click the map to go up one level." or "No locations in this area.")
    c.hint:SetText("Scroll to zoom   ·   Drag to pan   ·   Ctrl-click to navigate   ·   Shift-click to save")
    v.subtitle:SetText(c.name)
    c.cursor:SetTextColor(unpack(FS.Themes:Palette().secondary))
    artwork(c)
    places(c,page.key)
    if v.focusQuest and page.key=="quests" then
        local found=false
        for i,p in ipairs(c.entries) do
            if p.focus then
                found=true; v.subtitle:SetText(c.name.."   ·   "..p.name)
                if v.reveal then c.first=1+math.floor((i-1)/8)*8; sidebar(c) end
                break
            end
        end
        if not found then c.hint:SetText("No map location is available for this quest here.") end
    end
    v.reveal=nil
    project(c); scaleTiles(c)
    c.map:SetScript("OnUpdate",c.tick)
end
P:Register("WorldMap",{
    owner="Map",title="World Map",icon="Map",
    available=function()
        local a=_G.C_Map
        return not not (a and a.GetMapInfo and a.GetMapArtLayers and a.GetMapArtLayerTextures and a.GetBestMapForUnit)
    end,
    -- Tool library construction can precede the first usable player coordinates.
    ready=function() return positive(home()) end,
    pages=function() return pages end,
    events={"AREA_POIS_UPDATED","MAP_EXPLORATION_UPDATED","QUEST_POI_UPDATE","QUEST_LOG_UPDATE","USER_WAYPOINT_UPDATED","PLAYER_MAP_CHANGED","ZONE_CHANGED_NEW_AREA"},
    event=function(v,event)
        if event=="MAP_EXPLORATION_UPDATED" then v.atlas.lastID=nil end
        if v.follow and (event=="ZONE_CHANGED_NEW_AREA" or event=="PLAYER_MAP_CHANGED") then change(v,home()) end
    end,
    route=function(v,key)
        local id=key
        local quest
        if tableOK(key) then id=key.mapID; quest=key.questID end
        if not positive(id) and positive(quest) then id=T:Call(_G.C_QuestLog and C_QuestLog.GetNextWaypoint,quest) end
        v.follow=not positive(id)
        change(v,v.follow and home() or id)
        if positive(quest) then v.focusQuest=quest; v.reveal=true; return "quests" end
        return T:Text(key)~="" and key or "areas"
    end,
    custom=render,
    leave=function(v)
        local c=v.atlas
        if c then c.map:SetScript("OnUpdate",nil); c.drag=nil; c.lastID=nil end
    end,
})
