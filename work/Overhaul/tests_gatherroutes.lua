local W,P,E,M=FS.modules.Workbench,FS.modules.Professions,FS.Extensions,FS.modules.Map
local catalog=FS.GatheringCatalog
local counts={Mining=44,Herbalism=44,Skinning=36,Fishing=34}
local total,points=0,0
E:Normalize()
local data=E:Data()
assert(catalog.version>=3)
for _,profession in ipairs(P.gatheringOrder) do
    local routes=catalog.routes[profession]
    local seen={}
    assert(#routes>=counts[profession])
    for _,route in ipairs(routes) do
        assert(route.min>=1 and route.min<=route.max and route.max<=300)
        assert(route.zone~="" and route.map>0 and route.node~="" and #route.node<=56)
        local key=route.map..route.node
        assert(not seen[key],key); seen[key]=true
        local stops=route.stops
        assert(#stops>=3 and #stops<=50)
        assert(P:LoadGatheringPreset(profession,route,false))
        assert(#data.waypointQueue==#stops and not E.queueActive and M.activeGatheringProfession==profession)
        for i,p in ipairs(stops) do
            local q=data.waypointQueue[i]
            assert(q.map==route.map and q.x==p[1] and q.y==p[2] and #q.name<=60)
            assert(q.x>=0 and q.x<=1 and q.y>=0 and q.y<=1)
        end
        points=points+#stops
        total=total+1
    end
end
assert(not next(data.routes) and not next(data.routeDetails))
print("PASS: "..total.." bundled routes with "..points.." stops load without taking a personal slot")
local stops={{map=1429,x=.1,y=.2,name="Player pin"}}
for i=1,30 do assert(E:SaveRoute("Custom "..i,stops,false)) end
assert(E:RouteLibraryFull() and not E:SaveRoute("Overflow",stops,false))
local saved=data.routes["Custom 1"]
FS:ShowWorkspacePage("allTools")
local function browse()
    FS.Workspace:OpenTool(FS.Workspace.byID.routes)
    local f=W.window
    assert(f.actionButtons[4]:IsEnabled() and f.actionButtons[4]:GetText()=="Gather routes")
    f.actionButtons[4]:Click()
    assert(W.gatherFilter=="All" and not W:RefreshOnTick() and not f.input:IsShown())
    assert(#W.rows==total and not f.actionButtons[2]:IsEnabled())
    return f
end
local f=browse()
for _,profession in ipairs(P.gatheringOrder) do
    f.actionButtons[1]:Click()
    assert(W.gatherFilter==profession and #W.rows==#catalog.routes[profession])
    local last=0
    for _,r in ipairs(W.rows) do assert(r.profession==profession and r.route.min>=last); last=r.route.min end
end
local function search(text)
    f.search:SetText(text); f.search.scripts.OnTextChanged(f.search)
end
search("deviate fish")
assert(f.visibleRows>=3)
f.cells[1]:Click()
local route=W.selected.route
f.actionButtons[2]:Click()
assert(W:Data().view=="Waypoint queue" and FS.window.embeddedPage==f and FS.window:IsShown())
assert(data.waypointQueue[1].map==1413 and not E.gathering and not E.queueActive)
data.waypointQueue[1].x=.999
assert(route.stops[1][1]~=.999 and data.routes["Custom 1"]==saved)
browse()
search("zephras")
assert(f.visibleRows>0)
f.actionButtons[4]:Click()
assert(not W.gatherFilter and f.input:IsShown() and f.search:GetText()=="")
search("Custom 1"); f.cells[1]:Click()
assert(W.selected.name=="Custom 1" and f.actionButtons[4]:GetText()==FS.L.M_WORKBENCH_MANAGE_ROUTE_2)
f.actionButtons[2]:Click()
local dialog=assert(P.routeSwitch)
local edited=data.waypointQueue
assert(dialog:IsShown() and edited[1].x==.999 and not E.gathering)
dialog.input:SetText("Custom 1"); dialog.save:Click()
assert(dialog:IsShown() and dialog.message:GetText():find("already exists") and saved==data.routes["Custom 1"])
dialog.input:SetText("No space"); dialog.save:Click()
assert(dialog:IsShown() and dialog.message:GetText():find("30 routes") and not data.routes["No space"])
assert(data.waypointQueue==edited and edited[1].x==.999)
dialog.cancel:Click()
assert(not dialog:IsShown() and not dialog.confirm and data.waypointQueue==edited)
f.actionButtons[2]:Click()
assert(dialog:IsShown())
TEST.combat=true; dialog.replace:Click(); TEST.combat=false
assert(dialog:IsShown() and data.waypointQueue==edited)
dialog.replace:Click()
assert(not dialog:IsShown() and W:Data().view=="Waypoint queue")
assert(not M.activeGatheringProfession and data.waypointQueue[1].name=="Player pin")
print("PASS: Route Library filters, material search, personal routes and read-only presets with all 30 saves occupied")

M:Data().navigation=true
M:Data().worldNodes="Auto"
browse()
search("deviate fish"); f.cells[1]:Click()
f.actionButtons[3]:Click()
assert(E.gathering and E.queueActive and M.activeGatheringProfession=="Fishing")
local queue=data.waypointQueue
assert(not P:LoadGatheringPreset("Mining",catalog.routes.Mining[1],false))
assert(not P:ApplyZoneGatheringRoute(1413,"Fishing") and data.waypointQueue==queue)
assert(E:FinishGathering("test") and data.gatheringRuns[1].route:find("Deviate Fish"))
local options=P:GatheringRoutesForMap(1413,"Fishing")
assert(#options>=4)
for i=1,#options+1 do
    local ok,_,choice=P:ApplyZoneGatheringRoute(1413,"Fishing")
    assert(ok and choice==options[(i-1)%#options+1].route)
end
P.KnownGatheringProfessions=function() return {Mining={},Fishing={}} end
local ok,_,first=P:ApplyZoneGatheringRoute(1413,"Auto")
assert(ok and first and M:Data().worldNodes=="Auto" and M.activeGatheringProfession=="Mining")
local _,_,second=P:ApplyZoneGatheringRoute(1413,"Auto")
assert(second~=first and M:Data().worldNodes=="Auto")
assert(data.routes["Custom 1"]==saved and not data.routes["Fishing - The Barrens"])
local previous=data.waypointQueue
TEST.combat=true
assert(not P:LoadGatheringPreset("Fishing",first,false))
TEST.combat=false
M:Data().navigation=false
assert(not P:LoadGatheringPreset("Fishing",options[1].route,true))
assert(not E.gathering and data.waypointQueue==previous)
print("PASS: recording, combat guards, full-library queue, cycling multiple zone paths and keeping Auto selected")

-- Test the actual library buttons with an active, unsaved manual waypoint.
do
    M:Data().navigation=true
    data.routes["Custom 30"]=nil
    local old={{map=1413,x=.61,y=.12,name="Existing stop"}}
    data.waypointQueue=old
    E.queueActive,E.queueTarget,M.manualTarget=true,old[1],old[1]
    local function unchanged()
        assert(data.waypointQueue==old and E.queueActive and E.queueTarget==old[1] and M.manualTarget==old[1])
        assert(not E.gathering and not data.routes["Return trip"])
    end
    assert(not E:StartGathering("Invalid",{{map=1413,x=-1,y=.4,name="Bad stop"}}))
    unchanged()
    assert(not P:LoadPersonalRoute("Custom 1",true) and dialog:IsShown())
    local profile=FS.db.profiles.current
    FS.db.profiles.current="Changed"
    dialog.replace:Click()
    assert(dialog:IsShown() and dialog.message:GetText():find("profile")); unchanged()
    FS.db.profiles.current=profile
    saved[1].name="Changed"
    dialog.replace:Click()
    assert(dialog:IsShown() and dialog.message:GetText():find("saved route changed")); unchanged()
    saved[1].name="Player pin"
    dialog.cancel:Click()
    browse(); search("Deviate Fish"); f.cells[1]:Click()
    f.actionButtons[2]:Click()
    assert(dialog:IsShown()); unchanged()
    dialog.input:GetScript("OnEscapePressed")(dialog.input)
    assert(not dialog:IsShown()); unchanged()
    f.actionButtons[3]:Click()
    assert(dialog:IsShown()); unchanged()
    dialog.input:SetText("Return trip")
    local start=E.StartQueue
    E.StartQueue=function() return false end
    dialog.save:Click()
    assert(dialog:IsShown()); unchanged()
    E.StartQueue=start
    TEST.combat=true; dialog.save:Click(); TEST.combat=false
    assert(dialog:IsShown()); unchanged()
    old[2]={map=1413,x=.2,y=.8,name="Added during confirmation"}
    dialog.replace:Click()
    assert(dialog:IsShown() and old[2] and dialog.message:GetText():find("changed")); unchanged()
    dialog.cancel:Click()
    f.actionButtons[3]:Click()
    dialog.input:SetText(" Return trip "); dialog.save:Click()
    assert(not dialog:IsShown() and W:Data().view=="Waypoint queue" and E.gathering and E.queueActive)
    assert(data.waypointQueue~=old and #data.waypointQueue>2 and M.activeGatheringProfession=="Fishing")
    local stored=data.routes["Return trip"]
    assert(stored~=old and stored[1].name=="Existing stop" and stored[2].x==.2)
    assert(E:FinishGathering("test"))
    print("PASS: saved and unsaved route changes, Cancel, Replace, full library, duplicate name, combat, stale queue and failed recording")
end

do
    -- The map must not create a route or advance the zone cycle on Cancel.
    local old={{map=1413,x=.23,y=.34,name="Unlisted"}}
    data.waypointQueue=old
    data.routes["Custom 29"]=nil
    local last=P.lastZoneRoute
    assert(not P:ApplyZoneGatheringRoute(1429,"Mining"))
    assert(dialog:IsShown() and P.lastZoneRoute==last and not data.routes["Mining - Elwynn Forest"])
    dialog.cancel:Click()
    assert(data.waypointQueue==old and P.lastZoneRoute==last)
    assert(not P:ApplyZoneGatheringRoute(1429,"Mining"))
    dialog.replace:Click()
    assert(not dialog:IsShown() and data.waypointQueue~=old and P.lastZoneRoute~=last)
    assert(data.routes["Mining - Elwynn Forest"] and E.queueActive)
    assert(P:ApplyZoneGatheringRoute(1429,"Mining") and not dialog:IsShown())
    print("PASS: zone route storage and cycling wait for confirmation, identical queues switch immediately")
end
