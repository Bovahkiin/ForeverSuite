local _,FS=...
local P,T,H=FS.modules.Professions,FS.Tools,FS.HUD

local gatheringNames={Mining=true,Herbalism=true,Skinning=true,Fishing=true}
local professionOrder={"Mining","Herbalism","Skinning","Fishing"}
P.gatheringOrder=professionOrder
local professionGlyph={Mining="M",Herbalism="H",Skinning="S",Fishing="F"}
local professionColor={
    Mining={0.92,0.68,0.28},
    Herbalism={0.28,0.85,0.45},
    Skinning={0.86,0.52,0.26},
    Fishing={0.26,0.72,0.96},
}

-- Minimal starter fallback used only if the on-demand ForeverSuite_ProfessionData addon is unavailable.
local fallbackRoutes={
    Mining={
        {min=1,max=65,map=1429,zone=FS.L.M_PROFESSIONS_ELWYNN_FOREST,faction="Alliance",node=FS.L.M_PROFESSIONS_COPPER_VEIN,
            stops={{0.39,0.52},{0.52,0.44},{0.61,0.52},{0.75,0.58},{0.81,0.66},{0.62,0.78},{0.46,0.82},{0.34,0.74}}},
        {min=1,max=65,map=1411,zone="Durotar",faction="Horde",node=FS.L.M_PROFESSIONS_COPPER_VEIN,
            stops={{0.42,0.24},{0.54,0.28},{0.52,0.42},{0.44,0.54},{0.39,0.68},{0.53,0.72},{0.58,0.58},{0.50,0.34}}},
    },
    Herbalism={
        {min=1,max=70,map=1429,zone=FS.L.M_PROFESSIONS_ELWYNN_FOREST,faction="Alliance",node=FS.L.M_PROFESSIONS_PEACEBLOOM_SILVERLEAF,
            stops={{0.32,0.58},{0.44,0.54},{0.54,0.64},{0.68,0.66},{0.76,0.74},{0.62,0.82},{0.42,0.78}}},
        {min=1,max=70,map=1411,zone="Durotar",faction="Horde",node=FS.L.M_PROFESSIONS_PEACEBLOOM_SILVERLEAF,
            stops={{0.44,0.20},{0.53,0.30},{0.49,0.46},{0.41,0.58},{0.48,0.72},{0.56,0.62},{0.52,0.42}}},
    },
    Skinning={
        {min=1,max=75,map=1429,zone=FS.L.M_PROFESSIONS_ELWYNN_FOREST,faction="Alliance",node=FS.L.M_PROFESSIONS_WOLVES_BOARS,
            stops={{0.36,0.62},{0.48,0.66},{0.62,0.68},{0.74,0.72},{0.54,0.78}}},
        {min=1,max=75,map=1411,zone="Durotar",faction="Horde",node=FS.L.M_PROFESSIONS_BOARS_RAPTORS,
            stops={{0.46,0.28},{0.52,0.44},{0.46,0.60},{0.54,0.72},{0.42,0.48}}},
    },
    Fishing={
        {min=1,max=75,map=1429,zone=FS.L.M_PROFESSIONS_ELWYNN_FOREST,faction="Alliance",node=FS.L.M_PROFESSIONS_CRYSTAL_LAKE_RIVER,
            stops={{0.53,0.66},{0.58,0.69},{0.44,0.74},{0.36,0.82}}},
        {min=1,max=75,map=1411,zone="Durotar",faction="Horde",node=FS.L.M_PROFESSIONS_SOUTHFURY_COAST,
            stops={{0.36,0.42},{0.36,0.62},{0.58,0.76},{0.60,0.56}}},
    },
}

local professionIcon={
    Mining="Interface\\Icons\\Trade_Mining",
    Herbalism="Interface\\Icons\\Trade_Herbalism",
    Skinning="Interface\\Icons\\INV_Misc_Pelt_Wolf_01",
    Fishing="Interface\\Icons\\Trade_Fishing",
}
P.gatheringColors=professionColor
P.gatheringGlyphs=professionGlyph
P.gatheringIcons=professionIcon

function P:GatheringIcon(profession,nodeName,minSkill)
    local text=type(nodeName)=="string" and nodeName:lower() or ""
    if profession=="Mining" then
        if text:find("thorium",1,true) then return "Interface\\Icons\\INV_Ore_Thorium_02"
        elseif text:find("mithril",1,true) or text:find("dark iron",1,true) then return "Interface\\Icons\\INV_Ore_Mithril_02"
        elseif text:find("iron",1,true) then return "Interface\\Icons\\INV_Ore_Iron_01"
        elseif text:find("tin",1,true) or text:find("silver",1,true) then return "Interface\\Icons\\INV_Ore_Tin_01"
        elseif text:find("copper",1,true) then return "Interface\\Icons\\INV_Ore_Copper_01" end
    elseif profession=="Herbalism" then
        if text:find("peacebloom",1,true) or text:find("silverleaf",1,true) or text:find("earthroot",1,true) then return "Interface\\Icons\\INV_Misc_Flower_02"
        elseif text:find("mageroyal",1,true) or text:find("briarthorn",1,true) then return "Interface\\Icons\\INV_Misc_Root_01"
        elseif text:find("firebloom",1,true) or text:find("gromsblood",1,true) then return "Interface\\Icons\\INV_Misc_Herb_19"
        elseif text:find("goldthorn",1,true) or text:find("sungrass",1,true) or text:find("sansam",1,true) then return "Interface\\Icons\\INV_Misc_Herb_18"
        elseif text:find("fadeleaf",1,true) or text:find("blindweed",1,true) or text:find("grave moss",1,true) then return "Interface\\Icons\\INV_Misc_Herb_12"
        elseif text:find("dreamfoil",1,true) or text:find("silversage",1,true) or text:find("plaguebloom",1,true) or text:find("icecap",1,true) then return "Interface\\Icons\\INV_Misc_Herb_16"
        elseif text:find("bruiseweed",1,true) or text:find("steelbloom",1,true) or text:find("kingsblood",1,true) or text:find("khadgar",1,true) then return "Interface\\Icons\\INV_Misc_Herb_01" end
    elseif profession=="Skinning" then
        local tier=T:Number(minSkill) and minSkill or 1
        if tier>=225 then return "Interface\\Icons\\INV_Misc_LeatherScrap_08"
        elseif tier>=150 then return "Interface\\Icons\\INV_Misc_LeatherScrap_07"
        elseif tier>=60 then return "Interface\\Icons\\INV_Misc_LeatherScrap_05"
        else return "Interface\\Icons\\INV_Misc_LeatherScrap_03" end
    elseif profession=="Fishing" then
        local tier=T:Number(minSkill) and minSkill or 1
        if tier>=225 then return "Interface\\Icons\\INV_Misc_Fish_04"
        elseif tier>=150 then return "Interface\\Icons\\INV_Misc_Fish_03"
        elseif tier>=75 then return "Interface\\Icons\\INV_Misc_Fish_02"
        else return "Interface\\Icons\\INV_Misc_Fish_01" end
    end
    return professionIcon[profession] or "Interface\\Icons\\INV_Misc_Map_01"
end

function P:LoadGatheringCatalog()
    if not FS.GatheringCatalog and self.LoadProfessionCatalog then
        self:LoadProfessionCatalog()
    end
    local catalog=FS.GatheringCatalog
    if type(catalog)=="table" and type(catalog.routes)=="table" then
        self.gatheringRoutes=catalog.routes
        return catalog.routes,true
    end
    self.gatheringRoutes=fallbackRoutes
    return fallbackRoutes,false
end

local function playerFaction()
    local faction=T:Call(UnitFactionGroup,"player")
    return type(faction)=="string" and faction or nil
end

function P:KnownGatheringProfessions()
    local out={}
    local observed=FS.Extensions and FS.Extensions:ObservedProfessions()
    if type(observed)~="table" then return out end
    for _,entry in ipairs(observed) do
        if type(entry)=="table" and gatheringNames[entry.name] then
            out[entry.name]={skill=entry.skill or 1,maximum=entry.maximum or 75}
        end
    end
    return out
end

function P:GatheringRoutesForMap(mapID,profession)
    if not T:Number(mapID) then return {} end
    local routes=self:LoadGatheringCatalog()
    local out={}
    local list=gatheringNames[profession] and {profession} or professionOrder
    for _,prof in ipairs(list) do
        for _,route in ipairs(routes[prof] or {}) do
            if route.map==mapID then
                out[#out+1]={profession=prof,route=route}
            end
        end
    end
    return out
end

function P:GatheringNodesForMap(mapID,filter)
    if not T:Number(mapID) or not filter or filter=="Off" then return {} end
    local routes=self:LoadGatheringCatalog()
    -- Both maps read the same immutable points as the player moves. A new
    -- skill snapshot or the on-demand catalog invalidates the last result.
    local known=filter=="Auto" and (self.knownGathering or self:KnownGatheringProfessions())
    local cache=self.gatheringNodes
    if cache and cache.map==mapID and cache.filter==filter and cache.routes==routes and cache.known==known then
        return cache.points
    end
    local wanted=known or (gatheringNames[filter] and {[filter]=true} or {})
    local out={}
    for profession in pairs(wanted) do
        for _,route in ipairs(routes[profession] or {}) do
            if route.map==mapID then
                local icon=self:GatheringIcon(profession,route.node,route.min)
                for i,pt in ipairs(route.stops) do
                    out[#out+1]={
                        profession=profession,
                        map=route.map,
                        x=pt[1],
                        y=pt[2],
                        name=route.node,
                        zone=route.zone,
                        min=route.min,
                        max=route.max,
                        index=i,
                        glyph=professionGlyph[profession] or "G",
                        icon=icon,
                        color=professionColor[profession] or {0.2,0.8,0.5},
                    }
                end
            end
        end
    end
    self.gatheringNodes={map=mapID,filter=filter,routes=routes,known=known,points=out}
    return out
end

function P:BestGatheringRoute(profession,skill,currentMapID)
    local routes=self:LoadGatheringCatalog()
    local list=routes[profession]
    if not list or #list==0 then return nil end
    skill=T:Number(skill) and math.max(1,skill) or 1
    local faction=playerFaction()
    local best,bestScore
    for _,route in ipairs(list) do
        local score=(skill<route.max or route.max==300) and 100 or -(skill-route.max)*.5
        if currentMapID and route.map==currentMapID then score=score+40 end
        if faction and route.faction==faction then score=score+20
        elseif faction and route.faction and route.faction~=faction then score=score-25 end
        if skill>=route.min and (not best or score>bestScore or
            score==bestScore and currentMapID==route.map and route.map==best.map and route.min>best.min) then
            best,bestScore=route,score
        end
    end
    return best
end

local function sameRoute(saved,stops)
    if type(saved)~="table" or #saved~=#stops then return false end
    for i,pt in ipairs(stops) do
        local old=saved[i]
        if type(old)~="table" or old.map~=pt.map or old.x~=pt.x or old.y~=pt.y or old.name~=pt.name then return false end
    end
    return true
end
local function routeStops(route)
    local stops={}
    for i,pt in ipairs(route.stops) do
        stops[#stops+1]={map=route.map,x=pt[1],y=pt[2],name=route.node.." #"..i}
    end
    return stops
end
-- Only prompt for stops that cannot be recovered from the library. Never
-- load the optional data pack just to compare an existing personal queue.
local function needsSave(data,stops)
    local queue=data.waypointQueue
    if not queue[1] or sameRoute(stops,queue) then return false end
    for _,saved in pairs(data.routes) do
        if sameRoute(saved,queue) then return false end
    end
    local catalog=FS.GatheringCatalog and FS.GatheringCatalog.routes or P.gatheringRoutes or fallbackRoutes
    for _,routes in pairs(catalog) do
        for _,route in ipairs(routes) do
            if route.map==queue[1].map and #route.stops==#queue and sameRoute(routeStops(route),queue) then
                return false
            end
        end
    end
    return true
end

local function routeDialog()
    if P.routeSwitch then return P.routeSwitch end
    local f=CreateFrame("Frame","ForeverSuiteRouteSwitch",UIParent,"BackdropTemplate")
    P.routeSwitch=f
    FS.Eclipse:Surface(f,"window"); f:SetSize(520,240); f:SetPoint("CENTER")
    f:SetFrameStrata("FULLSCREEN_DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
    f.heading=H:Label(f,"Unsaved waypoint queue",20,-18,480)
    f.heading.fsFace=FS.boldFont; FS:ApplyFont(f.heading,18)
    f.body=H:Label(f,"",20,-52,480)
    f.input=T:Edit(f,20,-110,480); f.input:SetMaxLetters(40)
    f.message=H:Label(f,"",20,-150,480)
    f.save=H:Button(f,"Save & switch",20,-188,184,function() if f.confirm then f.confirm(true) end end)
    f.replace=H:Button(f,"Replace",212,-188,140,function() if f.confirm then f.confirm(false) end end)
    f.cancel=H:Button(f,FS.Text.cancel,360,-188,140,function() f:Hide() end)
    f.input:SetScript("OnEscapePressed",function() f:Hide() end)
    f:SetScript("OnHide",function()
        f.confirm=nil; f.input:ClearFocus(); f.input:SetText("")
        f.body:SetText(""); f.message:SetText("")
    end)
    UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteRouteSwitch"
    return f
end

local function switchRoute(name,stops,apply)
    local E=FS.Extensions
    if not E:Allowed() then return false,FS.L.M_PROFESSIONS_LEAVE_COMBAT_BEFORE_LOADING_A_GATHERING end
    if E.gathering then
        local message="Finish your gathering run before changing routes."
        FS:Print(message)
        return false,message
    end
    if not stops or not stops[1] then return false,"Select a route." end
    if P.routeSwitch and P.routeSwitch:IsShown() then P.routeSwitch:Hide() end
    local data=E:Data()
    if not needsSave(data,stops) then return apply() end
    local f=routeDialog()
    local profile=FS.db.profiles.current
    local before=E.Copy(data.waypointQueue)
    f.confirm=function(save)
        -- Arrival, edits, or a profile switch may have changed the queue
        -- while the player was choosing. Never discard a newer queue.
        if not E:Allowed() or E.gathering then f.message:SetText("Finish your current action first."); return end
        if E:Data()~=data or FS.db.profiles.current~=profile or not sameRoute(data.waypointQueue,before) then
            f.message:SetText("The queue or profile changed. Cancel and choose the route again.")
            return
        end
        local key
        if save then
            key=f.input:GetText():match("^%s*(.-)%s*$")
            local ok,message=E:SaveRoute(key,before,false)
            if not ok then f.message:SetText(message); return end
        end
        local ok,message=apply()
        if not ok then
            if key then data.routes[key]=nil end
            f.message:SetText(message or "Could not load the route.")
            return
        end
        f:Hide()
    end
    f.body:SetText(("Switch to %s? Enter a new route name to keep your current stops (%d), or choose Replace to discard them."):format(name,#before))
    FS:FontTree(f)
    local y=52+H:TextHeight(f.body,480,5)+10
    f.input:ClearAllPoints(); f.input:SetPoint("TOPLEFT",20,-y)
    f.message:ClearAllPoints(); f.message:SetPoint("TOPLEFT",20,-y-38)
    y=y+90
    local height=math.max(H:FitButton(f.save,2,32),H:FitButton(f.replace,2,32),H:FitButton(f.cancel,2,32))
    for button,x in pairs({[f.save]=20,[f.replace]=212,[f.cancel]=360}) do
        button:ClearAllPoints(); button:SetPoint("TOPLEFT",x,-y); button:SetHeight(height)
    end
    f:SetHeight(y+height+18)
    f:SetScale(math.min(1,(UIParent:GetWidth()-32)/520,(UIParent:GetHeight()-32)/f:GetHeight()))
    f:Show()
    return false,"Choose what to do with the current waypoint queue."
end

local function loadQueue(name,preset,profession,record,loaded)
    local E,M=FS.Extensions,FS.modules.Map
    local stops=preset or E:Data().routes[name]
    local original=not preset and stops and E.Copy(stops)
    return switchRoute(name,stops,function()
        if profession and (not FS:IsModuleEnabled("Professions") or not FS:IsModuleEnabled("Map")) then
            return false,"Enable Map and Professions to follow gathering routes."
        end
        if original and not sameRoute(E:Data().routes[name],original) then
            return false,"The saved route changed. Cancel and choose it again."
        end
        if record then
            if not E:StartGathering(name,preset,profession) then return false,FS.L.M_WORKBENCH_ENABLE_WAYPOINT_NAVIGATION_IN_MAP_AND end
        elseif not E:LoadRoute(name,preset,profession) then return false,"Could not load this route." end
        if profession then
            M:Data().worldRoute=true
            M:SyncLifecycle()
            M:UpdatePins()
        end
        if loaded then loaded() end
        return true
    end)
end

function P:LoadPersonalRoute(name,record,loaded)
    return loadQueue(name,nil,nil,record,loaded)
end

-- Library presets are read-only. Only the chosen itinerary goes into the
-- queue, even when every personal save slot is in use.
function P:LoadGatheringPreset(profession,route,record,loaded)
    if not gatheringNames[profession] or not route then return false,"Select a gathering route." end
    local name=profession.." - "..route.zone.." - "..route.node
    return loadQueue(name,routeStops(route),profession,record,loaded)
end

local function installGatheringRoute(profession,route,stops,showNodes,filter)
    local E,M=FS.Extensions,FS.modules.Map
    if not FS:IsModuleEnabled("Professions") or not FS:IsModuleEnabled("Map") then
        return false,"Enable Map and Professions to follow gathering routes."
    end
    -- Zone and profession names are also valid player-chosen route names.
    -- Never overwrite a route or its notes. Reuse an identical entry, or
    -- number the new template within the library's 40-byte name limit.
    local base=profession.." - "..route.zone
    local routes=E:Data().routes
    local routeName=base:sub(1,40)
    local index=1
    while routes[routeName] and not sameRoute(routes[routeName],stops) do
        index=index+1
        local suffix=" ("..index..")"
        routeName=base:sub(1,40-#suffix)..suffix
    end
    local created=not routes[routeName] and not E:RouteLibraryFull()
    if created then
        local ok,err=E:SaveRoute(routeName,stops,false,{
            profession=profession,
            minimum=tostring(route.min),
            maximum=tostring(route.max),
            source="ForeverSuite",
        })
        if not ok then FS:Print(err); return false,err end
    end
    if not E:LoadRoute(routeName,not routes[routeName] and stops or nil,profession,M:Data().navigation) then
        if created then routes[routeName]=nil; E:Data().routeDetails[routeName]=nil end
        return false,"Could not load this route."
    end
    if showNodes~=false and M then
        if not filter then M:Data().worldNodes=profession end
        M:Data().worldRoute=true
        M:SyncLifecycle()
        M:UpdatePins()
    end
    FS:Print((FS.L.M_PROFESSIONS_LOADED_S_GATHERING_ROUTE_S_D):format(profession,route.zone,route.min,route.max,#stops))
    return true,routeName,route
end

local function loadGatheringRouteEntry(profession,route,showNodes,filter,loaded)
    if not route then return false,FS.L.M_PROFESSIONS_NO_GATHERING_ROUTE_AVAILABLE_FOR..tostring(profession).."." end
    local stops=routeStops(route)
    return switchRoute(profession.." - "..route.zone.." - "..route.node,stops,function()
        local ok,message=installGatheringRoute(profession,route,stops,showNodes,filter)
        if ok and loaded then loaded() end
        return ok,message,route
    end)
end

function P:ApplyGatheringRoute(profession,skill,showNodes)
    local M=FS.modules.Map
    local currentMap=M and M:Position()
    local route=self:BestGatheringRoute(profession,skill,currentMap)
    return loadGatheringRouteEntry(profession,route,showNodes)
end

function P:ApplyZoneGatheringRoute(mapID,preferredProfession)
    if not T:Number(mapID) then return false,FS.L.M_PROFESSIONS_OPEN_A_ZONE_MAP_TO_LOAD end
    local matches=self:GatheringRoutesForMap(mapID,gatheringNames[preferredProfession] and preferredProfession or nil)
    if #matches==0 then
        matches=self:GatheringRoutesForMap(mapID)
    end
    if #matches==0 then
        FS:Print(FS.L.M_PROFESSIONS_NO_GATHERING_ROUTE_PRESET_IS_AVAILABLE)
        return false,FS.L.M_PROFESSIONS_NO_GATHERING_ROUTE_PRESET_IS_AVAILABLE
    end
    local known=self:KnownGatheringProfessions()
    local candidates={}
    if not gatheringNames[preferredProfession] then
        for _,entry in ipairs(matches) do
            if known[entry.profession] then candidates[#candidates+1]=entry end
        end
    end
    if #candidates==0 then candidates=matches end
    local choice=candidates[1]
    if #candidates>1 and self.lastZoneRouteMap==mapID and self.lastZoneFilter==preferredProfession then
        for i,entry in ipairs(candidates) do
            if entry.route==self.lastZoneRoute then
                choice=candidates[(i%#candidates)+1]
                break
            end
        end
    end
    return loadGatheringRouteEntry(choice.profession,choice.route,true,preferredProfession,function()
        self.lastZoneRouteMap,self.lastZoneFilter,self.lastZoneRoute=mapID,preferredProfession,choice.route
    end)
end

function P:ShowGatheringNodes(profession)
    local M=FS.modules.Map
    if not M then return false end
    local mode=gatheringNames[profession] and profession or "Auto"
    M:Data().worldNodes=mode
    M:SyncLifecycle()
    M:UpdatePins()
    FS:Print(FS.L.M_PROFESSIONS_WORLD_MAP_GATHERING_NODES_SET_TO..mode..".")
    return true
end

function P:ShowGatheringPrompt(profession,skill,maximum)
    if InCombatLockdown() or not gatheringNames[profession] then return false end
    local M=FS.modules.Map
    local route=self:BestGatheringRoute(profession,skill,M and M:Position())
    local f=self.gatheringPrompt
    if not f then
        f=CreateFrame("Frame","ForeverSuiteGatheringPrompt",UIParent,"BackdropTemplate")
        self.gatheringPrompt=f
        FS.Eclipse:Surface(f,"window"); f:SetSize(520,230); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
        local glyph=FS.Eclipse:Icon(f,"Hammer",24); glyph:SetPoint("TOPLEFT",20,-18)
        f.heading=H:Label(f,"",54,-18,446); f.heading.fsFace=FS.boldFont; FS:ApplyFont(f.heading,18)
        f.body=H:Label(f,"",20,-56,480)
        f.loadBtn=H:Button(f,FS.L.M_PROFESSIONS_LOAD_ROUTE_SHOW_NODES,20,-145,232,function()
            local prof,sk=f.profession,f.skill
            f:Hide()
            if prof then self:ApplyGatheringRoute(prof,sk,true) end
        end)
        f.nodesBtn=H:Button(f,FS.L.M_PROFESSIONS_SHOW_NODES_ON_MAP,268,-145,232,function()
            local prof=f.profession
            f:Hide()
            if prof then self:ShowGatheringNodes(prof) end
        end)
        f.laterBtn=H:Button(f,FS.L.M_PROFESSIONS_NOT_NOW,20,-184,480,function() f:Hide() end)
        UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteGatheringPrompt"
    end
    f.profession=profession; f.skill=skill or 1; f.maximum=maximum or 75
    f.heading:SetText(FS.L.M_PROFESSIONS_GATHERING_HELPER..profession)
    local routeLine=route and (FS.L.M_PROFESSIONS_RECOMMENDED_ROUTE..route.zone.." ("..route.node..FS.L.M_PROFESSIONS_SKILL_2..route.min.."–"..route.max..")") or ""
    f.body:SetText((FS.L.M_PROFESSIONS_YOU_TRAINED_S_SKILL_D_D):format(
        profession,f.skill,f.maximum,routeLine,profession))
    FS:FontTree(f)
    local y=18+math.max(24,H:TextHeight(f.heading,446,2))+12
    f.body:ClearAllPoints(); f.body:SetPoint("TOPLEFT",20,-y)
    y=y+H:TextHeight(f.body,480,6)+16
    local rowH=math.max(H:FitButton(f.loadBtn,2,32),H:FitButton(f.nodesBtn,2,32))
    f.loadBtn:ClearAllPoints(); f.loadBtn:SetPoint("TOPLEFT",20,-y); f.loadBtn:SetHeight(rowH)
    f.nodesBtn:ClearAllPoints(); f.nodesBtn:SetPoint("TOPLEFT",268,-y); f.nodesBtn:SetHeight(rowH)
    y=y+rowH+8
    local laterH=H:FitButton(f.laterBtn,1,28)
    f.laterBtn:ClearAllPoints(); f.laterBtn:SetPoint("TOPLEFT",20,-y)
    f:SetHeight(y+laterH+18)
    f:SetScale(math.min(1,(UIParent:GetWidth()-32)/520,(UIParent:GetHeight()-32)/f:GetHeight()))
    f:Show()
    return true
end

function P:SyncKnownGathering(allowPrompt)
    local current=self:KnownGatheringProfessions()
    if not self.knownGathering then
        self.knownGathering=current
        return nil
    end
    local trained,trainedData
    for name,info in pairs(current) do
        local prev=self.knownGathering[name]
        if not prev or (info.maximum and prev.maximum and info.maximum>prev.maximum) then
            trained,trainedData=name,info
        end
    end
    self.knownGathering=current
    if allowPrompt and trained and FS:IsModuleEnabled("Professions") and FS:IsModuleEnabled("Map") and not InCombatLockdown() then
        self:ShowGatheringPrompt(trained,trainedData.skill,trainedData.maximum)
    end
    return trained
end

local gatheringWatcher=CreateFrame("Frame")
P.gatheringWatcher=gatheringWatcher
local gatheringEvents={"PLAYER_ENTERING_WORLD","SKILL_LINES_CHANGED","TRAINER_UPDATE"}
function P:SyncGatheringWatcher()
    local enabled=FS:IsModuleEnabled("Professions") and FS:IsModuleEnabled("Map")
    if enabled==gatheringWatcher.enabled then return end
    gatheringWatcher.enabled=enabled
    for _,event in ipairs(gatheringEvents) do
        FS:SetClientEventEnabled(gatheringWatcher,event,enabled)
    end
    self.gatheringCheckPending=nil
    self.knownGathering=nil
    self.gatheringNodes=nil
    if enabled and FS.initialized then self:SyncKnownGathering(false) end
    if not enabled and self.gatheringPrompt then self.gatheringPrompt:Hide() end
    -- Release map markers immediately on a profession toggle, even while the
    -- world map is closed. Map.SettingsChanged already reconciles its own UI.
    if FS.initialized and FS:IsModuleEnabled("Map") then
        local map=FS.modules.Map
        map:SyncLifecycle()
        map:UpdatePins()
    end
end
local function checkGathering()
    if not P.gatheringCheckPending then return end
    P.gatheringCheckPending=nil
    if gatheringWatcher.enabled then P:SyncKnownGathering(true) end
end
gatheringWatcher:SetScript("OnEvent",function(_,event)
    if not FS.initialized or not gatheringWatcher.enabled then return end
    if event=="PLAYER_ENTERING_WORLD" then
        P.gatheringCheckPending=nil
        P.knownGathering=nil
        P:SyncKnownGathering(false)
        return
    end
    if P.gatheringCheckPending then return end
    P.gatheringCheckPending=true
    C_Timer.After(0,checkGathering)
end)
