local P,M=FS.GamePanels,FS.modules.Map
local v,q=P.views.WorldMap,P.views.QuestLog
local saved={C_Map,C_QuestLog,C_AreaPoiInfo,C_MapExplorationInfo,GetCursorPosition,IsControlKeyDown,IsShiftKeyDown,GetQuestLogQuestText,issecretvalue}
local secret={}
issecretvalue=function(value) return value==secret end
local function vec(x,y) return {GetXY=function() return x,y end} end
local current,tiles=1,0
C_Map={
    GetBestMapForUnit=function() return current end,
    GetPlayerMapPosition=function(id) if id==1 then return vec(.25,.5) end end,
    GetMapInfo=function(id) return {mapID=id,name="Map "..id,parentMapID=id==1 and 2 or 0} end,
    GetMapArtLayers=function(id)
        if id==3 then return {} end
        return {{layerWidth=600,layerHeight=400,tileWidth=256,tileHeight=256}}
    end,
    GetMapArtLayerTextures=function(id,layer)
        tiles=tiles+1; assert(layer==1); return {11,12,13,14,15,16}
    end,
    GetMapChildrenInfo=function(id)
        if id==2 then return {{name="Home",mapID=1},{name="No art",mapID=3}} end
    end,
    GetMapInfoAtPosition=function(id) return {mapID=1} end,
    GetMapLinksForMap=function(id)
        if id==1 then return {{name="Portal",position=vec(.15,.55),linkedUiMapID=2}} end
    end,
}
C_MapExplorationInfo={GetExploredMapTextures=function(id)
    return {{textureWidth=280,textureHeight=40,offsetX=20,offsetY=20,fileDataIDs={21,22}}}
end}
C_AreaPoiInfo={GetAreaPOIForMap=function() return {101,102} end,GetAreaPOIInfo=function(id,poi)
    return {name="Inn",atlasName="poi",position=vec(poi==101 and .2 or secret,.7)}
end}
local watched,chosen,pending,replaced,removed={},{},nil,false,nil
C_QuestLog={
    GetNumQuestLogEntries=function() return 16 end,
    GetInfo=function(i)
        if i==1 then return {title="Home",isHeader=true} end
        return {questID=i+100,title="Quest "..i,isComplete=i==2}
    end,
    GetQuestObjectives=function(id) return {{text="Defend the gate",finished=id==102}} end,
    GetQuestsOnMap=function(id) if id==1 then return {{questID=102,x=.2,y=.2}} end end,
    GetNextWaypoint=function(id) if id==116 then return 1,.8,.2 end end,
    GetQuestWatchType=function(id) if watched[id] then return 0 end end,
    AddQuestWatch=function(id) watched[id]=true; return true end,
    RemoveQuestWatch=function(id) watched[id]=nil; return true end,
    GetLogIndexForQuestID=function(id) return id-100 end,
    CanAbandonQuest=function() return true end,
    SetSelectedQuest=function(id) chosen=id end,
    GetSelectedQuest=function() return chosen end,
    SetAbandonQuest=function() pending=replaced and 999 or chosen end,
    GetAbandonQuest=function() return pending end,
    AbandonQuest=function() removed=pending end,
}
GetQuestLogQuestText=function(i) return "The Watch "..i,"Objectives" end
current=nil
assert(v.def.available() and not P:Enabled("WorldMap"))
current=1
assert(P:Show("WorldMap",1))
local c=v.atlas
assert(c.ready and c.used==8 and c.tiles[6].coords[2]==88/256 and c.tiles[8].coords[2]==24/32)
assert(c.arrow:IsShown() and c.parent==2 and v.badge:GetText()=="25.0, 50.0")
local x,y=315,210
c.map.GetLeft=function() return 0 end
c.map.GetTop=function() return 800 end
GetCursorPosition=function() return x,800-y end
local function mouse(which,key) c.map:GetScript("OnMouse"..which)(c.map,key or "LeftButton") end
c.map:GetScript("OnMouseWheel")(c.map,1)
assert(c.zoom==1.5 and c.dx==-157.5 and math.abs(c.tiles[1]:GetWidth()-403.2)<.01)
mouse("Down"); x=x+40
c.map:GetScript("OnUpdate")(c.map,.15); mouse("Up")
assert(c.dx==-117.5 and c.id==1)
Click(c.reset); assert(c.zoom==1 and c.dx==0 and math.abs(c.tiles[1]:GetWidth()-268.8)<.01)
v:Select("poi"); assert(#c.entries==2 and c.entries[1].name=="Inn")
local frames=#TEST.frames
for i=1,10 do v:Render() end
assert(tiles==1 and #TEST.frames==frames)
Click(c.cells[2]); assert(c.id==2 and not c.arrow:IsShown() and #c.entries==2)
Click(c.cells[2]); assert(c.id==3 and c.empty:IsShown() and not c.sheet:IsShown())
Click(c.home); assert(c.id==1 and c.ready)
mouse("Up","RightButton"); assert(c.id==2)
mouse("Down"); mouse("Up"); assert(c.id==1)
IsShiftKeyDown=function() return true end
mouse("Down"); mouse("Up")
assert(v.page.key=="pins" and #c.entries==1 and c.entries[1].y==.5)
IsShiftKeyDown=function() return false end; IsControlKeyDown=function() return true end
mouse("Down"); mouse("Up")
assert(M.manualTarget and M.manualTarget.map==1 and M.manualTarget.y==.5)
Click(c.clear); assert(not M.manualTarget)
v:Select("quests"); assert(#c.entries==2)
Click(c.cells[2])
assert(q:IsShown() and not v:IsShown() and not c.map:GetScript("OnUpdate"))
local catalog=q.catalog
assert(catalog.key==116 and catalog.page==2 and catalog.description:GetText():find("The Watch 16"))
Click(catalog.main); assert(watched[116] and catalog.main:GetText()=="Stop tracking")
q:Select("watched"); assert(#catalog.data==1)
Click(catalog.main); assert(not watched[116] and #catalog.data==0)
q:Select("ready"); assert(#catalog.data==1 and catalog.key==102)
q:Select("all"); catalog.search:SetText("Quest 3"); catalog.search.scripts.OnTextChanged(catalog.search)
assert(#catalog.filtered==1)
P:Show("QuestLog",116); assert(catalog.key==116 and catalog.search:GetText()=="")
Click(catalog.extra)
assert(v:IsShown() and c.id==1 and v.page.key=="quests" and v.focusQuest==116)
P:Show("QuestLog","manage")
Click(catalog.main); assert(catalog.confirm and not removed)
Click(catalog.extra); assert(not catalog.confirm and not removed)
local oldGroup,oldShare=IsInGroup,QuestLogPushQuest
local shared
IsInGroup=function() return true end
C_QuestLog.IsPushableQuest=function() return true end
QuestLogPushQuest=function() shared=chosen end
q:Render()
Click(catalog.extra); assert(not shared)
Click(catalog.extra); assert(shared==102)
IsInGroup,QuestLogPushQuest=oldGroup,oldShare
replaced=true; Click(catalog.main); Click(catalog.main); assert(not removed)
replaced=false; Click(catalog.main); Click(catalog.main); assert(removed==102)
q:Close()
C_Map={}; C_QuestLog={}
assert(not P:Enabled("WorldMap") and not P:Enabled("QuestLog"))
C_Map,C_QuestLog,C_AreaPoiInfo,C_MapExplorationInfo,GetCursorPosition,IsControlKeyDown,IsShiftKeyDown,GetQuestLogQuestText,issecretvalue=unpack(saved,1,9)
print("PASS: map layers, POIs, navigation, panning, quest routing, watches, filters, confirmation and API fallback")
