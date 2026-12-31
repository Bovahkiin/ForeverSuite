local W,E,M=FS.modules.Workbench,FS.Extensions,FS.modules.Map
local reads=0
C_Map=C_Map or {}
C_Map.GetMapArtLayers=function() return {{layerWidth=1000,layerHeight=668,tileWidth=256,tileHeight=256}} end
C_Map.GetMapArtLayerTextures=function(id,layer)
    reads=reads+1
    return {11,12,13,14,15,16,17,18,19,20,21,22}
end
C_MapExplorationInfo={GetExploredMapTextures=function(id)
    return {{textureWidth=280,textureHeight=40,offsetX=20,offsetY=20,fileDataIDs={31,32}}}
end}
E:Normalize()
local data=E:Data()
local queue={{map=1413,x=.61,y=.12,name="Existing stop"}}
local target={map=1413,x=.61,y=.12,name="Existing stop"}
data.waypointQueue=queue
E.queueActive=true; E.queueTarget=target; M.manualTarget=target
local saved=data.routes
local original=M:Data().worldNodes
FS:ShowWorkspacePage("allTools")
FS.Workspace:OpenTool(FS.Workspace.byID.routes)
local f=W.window
f.actionButtons[4]:Click()
local c=f.gatherPreview
local function search(text)
 f.search:SetText(text); f.search.scripts.OnTextChanged(f.search)
end
assert(c and not c.route and not c.map:IsShown() and reads==0)
local function verify()
    local r=assert(W.selected).route
    assert(c.route==r and c.frame:IsShown() and c.map:IsShown() and c.map.clipsChildren)
    assert(c.id==r.map and c.title:GetText()==r.zone and c.info:GetText():find("Start"))
    assert(c.ready and c.used==14 and c.tiles[14].texture==32)
    assert(not c.map:GetScript("OnUpdate") and not c.frame:GetScript("OnUpdate"))
    for i,pt in ipairs(r.stops) do
        local pin=c.pins[i]
        -- Reference formula checks sizes after sharing symmetric distances.
        local size=i==1 and 21 or c.fullZone and 9 or 18
        if not c.fullZone then
            for j,other in ipairs(r.stops) do
                if i~=j then
                    local gap=math.max(math.abs(pt[1]-other[1])*c.width,math.abs(pt[2]-other[2])*c.height)
                    size=math.min(size,math.max(12,math.floor(gap)-1))
                end
            end
        end
        if c.fullZone and i>1 then
            assert(pin:GetWidth()>=6 and pin:GetWidth()<=9 and pin:GetHeight()==pin:GetWidth())
            assert(not pin.number:IsShown())
        else
            assert(pin:GetWidth()==size and pin:GetHeight()==size and pin.number:IsShown())
        end
        assert(pin:IsShown() and pin.number:GetText()==tostring(i))
        local x,y=pin.point[4],-pin.point[5]
        assert(math.abs(x-(pt[1]*c.width+c.dx))<.01 and math.abs(y-(pt[2]*c.height+c.dy))<.01)
        assert(x>=0 and x<=c.map:GetWidth() and y>=0 and y<=c.map:GetHeight())
        if i>1 then
            local line=c.segments[i-1][2]
            assert(line:IsShown() and line.startPoint[3]==c.pins[i-1].point[4])
            assert(line.endPoint[3]==x and line.endPoint[4]==-y)
        end
    end
    for i=#r.stops+1,#c.pins do assert(not c.pins[i]:IsShown()) end
    for i=#r.stops,#c.segments do assert(not c.segments[i][2]:IsShown()) end
end
local seen,baselinePairs,overlap=0,0,0
for page=1,math.ceil(#W.rows/6) do
    if page>1 then f.next:Click() end
    assert(not W.selected and not c.route and not f.actionButtons[2]:IsEnabled() and not f.actionButtons[3]:IsEnabled())
    for i=1,f.visibleRows do
        f.cells[i]:Click(); verify()
        seen=seen+1
        c.toggle:Click(); verify()
        for k=2,#c.route.stops do
            local pin=c.pins[k]
            for j=1,k-1 do
                local other=c.pins[j]
                local gap=math.max(math.abs(pin.point[4]-other.point[4]),math.abs(pin.point[5]-other.point[5]))
                if gap<(j==1 and 15 or 9) then baselinePairs=baselinePairs+1 end
                if gap<(pin:GetWidth()+other:GetWidth())/2 then overlap=overlap+1 end
            end
        end
        c.toggle:Click(); verify()
    end
end
assert(seen==#W.rows and overlap<baselinePairs)
print("Full-zone pin overlap pairs: "..baselinePairs.." -> "..overlap)
search("Deviate Fish")
f.cells[1]:Click()
local n,zoomed=reads,c.width
c.toggle:Click(); verify()
assert(c.fullZone and c.width<zoomed and c.width<=c.map:GetWidth()+.01)
c.toggle:Click()
assert(not c.fullZone and c.width==zoomed)
c.pins[1].scripts.OnEnter(c.pins[1]); c.pins[1].scripts.OnLeave(c.pins[1])
local owned,hide=GameTooltip.IsOwned,GameTooltip.Hide
local owner,hidden=c.pins[2],0
GameTooltip.IsOwned=function(_,p) return owner==p end
GameTooltip.Hide=function() hidden=hidden+1 end
c.pins[1].scripts.OnLeave(c.pins[1])
assert(hidden==0)
c.pins[2].scripts.OnLeave(c.pins[2])
assert(hidden==1)
GameTooltip.IsOwned,GameTooltip.Hide=owned,hide
local frames=#TEST.frames
for i=1,18 do f.cells[1+i%3]:Click(); verify() end
assert(reads==n and #TEST.frames==frames)
assert(data.waypointQueue==queue and #queue==1 and E.queueActive and E.queueTarget==target and M.manualTarget==target)
assert(data.routes==saved and not next(saved) and not E.gathering and M:Data().worldNodes==original)
print("PASS: "..seen.." zone previews, all projected stops and lines, zoom, cached art, frame reuse and unchanged navigation")
local get=C_Map.GetMapArtLayers
C_Map.GetMapArtLayers=function() return {} end
search("zephras"); f.cells[1]:Click()
assert(not c.ready and not c.sheet:IsShown() and c.pins[1]:IsShown() and c.info:GetText():find("Outline"))
C_Map.GetMapArtLayers=get
f.cells[1]:Click(); verify()
search("missing synthetic zone")
assert(not f.fsGatherSelection and not c.frame:IsShown() and not f.actionButtons[2]:IsEnabled())
search(""); f.cells[1]:Click(); verify()
f.actionButtons[4]:Click()
assert(not c.frame:IsShown() and not W.gatherFilter and not f.fsGatherSelection)
FS.window:Hide()
local host=CreateFrame("Frame",nil,UIParent); host:Show()
assert(FS.Context:Open(host,"Workbench","Route Library"))
f.actionButtons[4]:Click()
assert(f.fsContextHost==host and f.visibleRows==5)
f.cells[1]:Click(); verify()
assert(-c.frame.point[3]>-f.cells[5].point[3]+f.cells[5]:GetHeight())
assert(-c.frame.point[3]+c.frame:GetHeight()<-f.actionButtons[1].point[3])
host:Hide(); Drain()
assert(not c.frame:IsShown() and not c.route)
W:Choose("Route Library"); f.actionButtons[4]:Click(); f.cells[1]:Click(); verify()
assert(not f.fsContextHost and not FS.window:IsShown() and c.frame:GetWidth()+f.cells[1]:GetWidth()+12<=f:GetWidth()-32)
W:Choose("Gathering runs")
assert(not c.frame:IsShown() and not f.fsGatherList)
print("PASS: no-map outline, stale-selection cleanup and embedded, narrow and standalone route previews")

local a,b={map=12,x=.36,y=.4,name="A"},{map=12,x=.44,y=.41,name="B"}
local mixed={{map=0,x=0,y=0},a,{map=1,x=.3,y=.4,name="Clean",extra="private"},invalid=true}
for i=4,60 do mixed[i]=b end
data.waypointQueue=mixed
E:Normalize()
assert(data.waypointQueue==mixed and mixed[1]==a and mixed[2].name=="Clean" and mixed[2].extra==nil)
assert(not mixed.invalid and #mixed==50 and mixed[50]==b and not mixed[60])
local d=M:Data()
d.worldRoute=true; d.worldNodes="Off"; d.minimapRoute=true; d.worldControls=false
Minimap:Show(); Minimap:SetSize(200,200)
M.Position=function() return 12,.4,.4 end
FS.modules.Quests.MapSize=function() return 1200,820 end
M.MinimapRadius=function() return 215 end
local canvas=CreateFrame("Frame",nil,UIParent); canvas:SetSize(600,400)
WorldMapFrame=CreateFrame("Frame",nil,UIParent)
WorldMapFrame.GetCanvas=function() return canvas end
WorldMapFrame.GetMapID=function() return 12 end
WorldMapFrame:Show()
data.waypointQueue={a,b}; M:UpdatePins()
local mini,world=M.minimapRouteLines[1].line,M.routeLines[1].line
assert(mini:IsShown() and world:IsShown())
data.waypointQueue={a,{map=7,x=.46,y=.45,name="out"},b}
M:UpdatePins()
assert(not mini:IsShown() and not world:IsShown())
data.waypointQueue={b,a}; M:UpdatePins()
assert(mini:IsShown() and world:IsShown())
print("PASS: waypoint queue cleanup, no shortcuts across zones on either map, pooled segments restored")
