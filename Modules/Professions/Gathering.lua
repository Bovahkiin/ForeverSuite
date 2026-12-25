local _,FS=...
local P,T,H=FS.modules.Professions,FS.Tools,FS.HUD

local gatheringNames={Mining=true,Herbalism=true,Skinning=true,Fishing=true}
local professionOrder={"Mining","Herbalism","Skinning","Fishing"}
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
    local wanted={}
    if filter=="Auto" then
        for name in pairs(self:KnownGatheringProfessions()) do wanted[name]=true end
    elseif gatheringNames[filter] then
        wanted[filter]=true
    end
    local out={}
    for profession in pairs(wanted) do
        for _,route in ipairs(routes[profession] or {}) do
            if route.map==mapID then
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
                        icon=self:GatheringIcon(profession,route.node,route.min),
                        color=professionColor[profession] or {0.2,0.8,0.5},
                    }
                end
            end
        end
    end
    return out
end

function P:BestGatheringRoute(profession,skill,currentMapID)
    local routes=self:LoadGatheringCatalog()
    local list=routes[profession]
    if not list or #list==0 then return nil end
    skill=T:Number(skill) and skill or 1
    local faction=playerFaction()
    local best,bestScore
    for _,route in ipairs(list) do
        local score=0
        if skill>=route.min and skill<route.max then score=score+100
        elseif skill<=route.max then score=score+50-math.abs(route.min-skill)*0.2
        else score=score-math.abs(route.max-skill)*0.5 end
        if currentMapID and route.map==currentMapID then score=score+40 end
        if faction and route.faction==faction then score=score+20
        elseif faction and route.faction and route.faction~=faction then score=score-25 end
        if not best or score>bestScore then best,bestScore=route,score end
    end
    return best
end

local function loadGatheringRouteEntry(profession,route,showNodes)
    if not FS.Extensions or not FS.Extensions:Allowed() then return false,FS.L.M_PROFESSIONS_LEAVE_COMBAT_BEFORE_LOADING_A_GATHERING end
    if not route then return false,FS.L.M_PROFESSIONS_NO_GATHERING_ROUTE_AVAILABLE_FOR..tostring(profession).."." end
    local M=FS.modules.Map
    local stops={}
    for i,pt in ipairs(route.stops) do
        stops[#stops+1]={map=route.map,x=pt[1],y=pt[2],name=route.node.." #"..i}
    end
    local routeName=(profession.." - "..route.zone):sub(1,40)
    local E=FS.Extensions
    local ok,err=E:SaveRoute(routeName,stops,true,{
        profession=profession,
        minimum=tostring(route.min),
        maximum=tostring(route.max),
        source="ForeverSuite",
    })
    if not ok then return false,err end
    if not E.gathering then
        E:LoadRoute(routeName)
        if FS:IsModuleEnabled("Map") and M and M:Data().navigation then E:StartQueue() end
    end
    if showNodes~=false and M then
        M:Data().worldNodes=profession
        M:Data().worldRoute=true
        M.activeGatheringProfession=profession
        M:UpdatePins()
    end
    FS:Print((FS.L.M_PROFESSIONS_LOADED_S_GATHERING_ROUTE_S_D):format(profession,route.zone,route.min,route.max,#stops))
    return true,routeName,route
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
    if #candidates>1 and self.lastZoneRouteMap==mapID then
        for i,entry in ipairs(candidates) do
            if entry.profession==self.lastZoneRouteProf then
                choice=candidates[(i%#candidates)+1]
                break
            end
        end
    end
    self.lastZoneRouteMap=mapID
    self.lastZoneRouteProf=choice.profession
    return loadGatheringRouteEntry(choice.profession,choice.route,true)
end

function P:ShowGatheringNodes(profession)
    local M=FS.modules.Map
    if not M then return false end
    local mode=gatheringNames[profession] and profession or "Auto"
    M:Data().worldNodes=mode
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
        H:Skin(f); f:SetSize(520,230); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
        f.heading=H:Label(f,"",20,-18,480)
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
    local color=professionColor[profession] or {0.2,0.8,0.5}
    FS.Themes:Paint(f,"SetBackdropBorderColor",color[1],color[2],color[3],1,.75)
    local y=18+H:TextHeight(f.heading,480,2)+12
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
for _,event in ipairs({"PLAYER_ENTERING_WORLD","SKILL_LINES_CHANGED","TRAINER_UPDATE"}) do
    FS:RegisterClientEvent(gatheringWatcher,event)
end
gatheringWatcher:SetScript("OnEvent",function(_,event)
    if not FS.initialized then return end
    if event=="PLAYER_ENTERING_WORLD" then
        P.knownGathering=nil
        P:SyncKnownGathering(false)
        return
    end
    if P.gatheringCheckPending then return end
    P.gatheringCheckPending=true
    C_Timer.After(0,function()
        P.gatheringCheckPending=nil
        P:SyncKnownGathering(true)
    end)
end)
