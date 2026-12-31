local S,T=FS.Style,FS.Themes
local function rgb(c,want)
    assert(c and c[1]==want[1] and c[2]==want[2] and c[3]==want[3],"unmatched minimap tint")
end
local tracking=CreateFrame("Button",nil,Minimap)
tracking:SetSize(27,29); tracking:SetPoint("TOPLEFT",Minimap,"TOPLEFT",4,-11)
local clicks=0
tracking:SetScript("OnClick",function() clicks=clicks+1 end)
MinimapCluster=MinimapCluster or {}; MinimapCluster.Tracking={Button=tracking}
GameTimeFrame=CreateFrame("Button",nil,Minimap)
AddonCompartmentFrame=CreateFrame("Button",nil,Minimap)
AddonCompartmentFrame.Text=AddonCompartmentFrame:CreateFontString()
Minimap:SetSize(216,216)
Minimap.SetMaskTexture=function(self,v) self.mask=v end
GetMinimapZoneText=function() return "The Hinterlands" end
FS.db.map.minimapStyle="Theme"
S:Minimap()
S:Clock(3,24,true)
local header,base,clock,controls=S.minimap,S.mapRim,S.clock,S.minimapControls
assert(header.zone:GetText()=="The Hinterlands" and header.badge:IsShown())
assert(clock.text:GetText()=="03:24" and clock:GetWidth()==88)
assert(base.fsAsset==FS.HUD.eclipseArt.."Orbit.png")
local originalMask=S.minimapFace.mask
local map=CreateFrame("Frame",nil,UIParent); map:SetSize(220,248)
local timer=CreateFrame("Frame",nil,UIParent); timer:SetSize(88,28)
S:MinimapSample(map,1,false); S:ClockSample(timer,1)
local sample=map.mapSample
local function check(p)
    rgb(base.marks.color,p.accent)
    rgb(base.color,p.surface)
    rgb(header.rail.color,p.accent)
    rgb(header.badge.color,p.selected)
    rgb(clock.text.textColor,p.secondary)
    local shade={.84+.16*p.accent[1],.84+.16*p.accent[2],.84+.16*p.accent[3]}
    rgb(clock.glyph.color,shade)
    rgb(S.headerButtons[tracking].icon.texture.color,shade)
    assert(S.clock==clock and S.mapRim==base and S.minimap==header)
end
for _,theme in ipairs({"Legacy",unpack(T.names)}) do
    assert(T:Set(theme))
    check(T:Palette())
end
local spec=FS.Community.catalog[1]
assert(T:Set(spec.base,spec))
check(T:Palette())
S:MinimapSample(map,T:Palette(),true); S:ClockSample(timer,T:Palette())
rgb(sample.rim.marks.color,T:Palette().accent)
rgb(timer.mapClock.text.textColor,T:Palette().secondary)
assert(sample.terrain.texture:match("Square%-Sample.png"))
tracking:Click()
assert(clicks==1)
Minimap:SetSize(140,140); S:Minimap()
assert(not header.badge:IsShown() and header.zone:GetWidth()>=39)
assert(header.zone:GetWidth()+controls:GetWidth()*controls:GetScale()<148)
TEST.combat=true
FS.db.map.minimapStyle="Dark Fantasy"
S:ApplyMinimapFrame(true)
assert(not S:IsSquareMinimap())
TEST.combat=false
S:Minimap()
assert(S:IsSquareMinimap() and GetMinimapShape()=="SQUARE")
assert(base.fsAsset==FS.HUD.eclipseArt.."Square.png")
assert(Minimap.mask=="Interface\\Buttons\\WHITE8X8")
local total=#TEST.frames
for i=1,10 do
    S:MinimapSample(map,T:Palette(i%5),i%2==1)
    S:ClockSample(timer,T:Palette(i%5))
    S:Minimap()
end
assert(total==#TEST.frames and map.mapSample==sample)
S:ApplyMinimapFrame(false)
assert(not base:IsShown() and not base.marks:IsShown() and not controls:IsShown())
assert(Minimap.mask==originalMask and not S:IsSquareMinimap())
assert(tracking:GetWidth()==27 and tracking:GetHeight()==29 and tracking:GetScale()==1)
assert(tracking.point[4]==4 and tracking.point[5]==-11)
tracking:Click(); assert(clicks==2)
print("PASS: round/square minimap, native header clicks, compact widths, clock, theme previews and mask restore")
local mapModule=FS.modules.Map
local db=mapModule:Data()
db.worldRoute=true; db.worldNodes="Mining"; db.minimapRoute=true
local one,two={map=7,x=54,y=54},{map=7,x=100,y=54}
FS.Extensions:Data().waypointQueue={one,two}
mapModule.Position=function() return 7 end
mapModule.ProjectMinimapPoint=function(_,pt) return pt.x,pt.y end
one.color={1,1,1}
FS.modules.Professions.GatheringNodesForMap=function() return {one} end
S:ApplyMinimapFrame(true); mapModule:UpdateMinimapOverlay()
local line=mapModule.minimapRouteLines[1].line
assert(line:IsShown() and math.abs(line.endPoint[3]-61.6)<.01)
assert(mapModule.minimapNodeFrames[1]:IsShown())
S:ApplyMinimapFrame(false); mapModule:UpdateMinimapOverlay()
assert(not line:IsShown() and not mapModule.minimapNodeFrames[1]:IsShown())
print("PASS: gathering nodes and route segments follow square corners and circular masks")
local prof=FS.modules.Professions
local watcher=prof.gatheringWatcher
local scans,nodeReads=0,0
prof.KnownGatheringProfessions=function() scans=scans+1; return {} end
prof.GatheringNodesForMap=function() nodeReads=nodeReads+1; return {one} end
local function fire(event)
    if watcher.events[event] then watcher:GetScript("OnEvent")(watcher,event) end
end
FS.Extensions:Data().waypointQueue={}
one.x,one.y=8,8
S:ApplyMinimapFrame(true); mapModule:UpdateMinimapOverlay()
assert(mapModule.minimapNodeFrames[1]:IsShown() and mapModule.minimapTicker:GetScript("OnUpdate"))
for _,name in ipairs({"Professions","Map"}) do
    fire("TRAINER_UPDATE"); assert(prof.gatheringCheckPending)
    FS:SetModuleEnabled(name,false); Drain()
    assert(not prof.gatheringCheckPending and not prof.knownGathering)
    assert(not watcher.events.TRAINER_UPDATE and not watcher.events.SKILL_LINES_CHANGED and not watcher.events.PLAYER_ENTERING_WORLD)
    assert(not mapModule.minimapNodeFrames[1]:IsShown() and not mapModule.minimapTicker:GetScript("OnUpdate"))
    local oldScans,oldReads=scans,nodeReads
    for i=1,20 do
        fire("TRAINER_UPDATE"); fire("SKILL_LINES_CHANGED"); Drain()
        mapModule:UpdateMinimapOverlay()
    end
    assert(scans==oldScans and nodeReads==oldReads)
    FS:SetModuleEnabled(name,true)
    assert(watcher.events.TRAINER_UPDATE and watcher.events.SKILL_LINES_CHANGED and scans==oldScans+1)
    assert(mapModule.minimapTicker:GetScript("OnUpdate") and mapModule.minimapNodeFrames[1]:IsShown())
    fire("TRAINER_UPDATE"); fire("SKILL_LINES_CHANGED"); Drain()
    assert(scans==oldScans+2)
end
assert(not prof.events.events.BAG_UPDATE_DELAYED)
prof:ShowWindow()
assert(prof.events.events.BAG_UPDATE_DELAYED and not prof.events:GetScript("OnUpdate"))
prof.window:Hide(); assert(not prof.events.events.BAG_UPDATE_DELAYED)
print("PASS: disabled Map or Professions stops gathering events, pending checks, nodes and timers with clean restoration")

-- A route template must not overwrite a custom route with the same name.
do
    local E=FS.Extensions
    local data=E:Data()
    local custom="Mining - Elwynn Forest"
    local myStops={{map=1429,x=.3,y=.4,name="My route"}}
    assert(E:SaveRoute(custom,myStops,false,{source="Custom"}))
    local ok,name=prof:ApplyZoneGatheringRoute(1429,"Mining")
    assert(ok and name~=custom and data.routes[custom][1].name=="My route" and data.routeDetails[custom].source=="Custom")
    assert(data.waypointQueue[1].name==data.routes[name][1].name and #data.routes[name]>1)
    local again,same=prof:ApplyZoneGatheringRoute(1429,"Mining")
    assert(again and same==name)
    data.routes[name][1].x=.01
    local success,fresh=prof:ApplyZoneGatheringRoute(1429,"Mining")
    assert(success and fresh~=name and data.routes[name][1].x==.01)
    local recorded=E:Data().waypointQueue
    E.gathering={route=fresh}
    assert(not prof:ApplyZoneGatheringRoute(1411,"Mining") and E:Data().waypointQueue==recorded)
    assert(not data.routes["Mining - Durotar"])
    E.gathering=nil
    print("PASS: gathering templates preserve custom and edited routes, reuse unchanged stops and respect recording")
end
