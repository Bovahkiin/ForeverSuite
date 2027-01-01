-- Deterministic scores and item replies exercise the real Workbench entry point.
local G,W=FS.modules.GearAdvisor,FS.modules.Workbench
local items,reads,scores,passes={},0,0,0
local class,ready,equipped=1,false,nil
UnitClass=function() return "Warrior","WARRIOR",class end
UnitLevel=function() return 60 end
GetInventoryItemID=function(_,slot) if slot==1 then return equipped end end
for id=1,150 do items[id]={1,1,{id==12 and 2 or 1}} end
items[151]={1,128,{1}}
items[152]={61,1,{1}}
FS.GearCatalog={build="test",items=items,sources={{"Boss","Fort","Guard",1},{"Boss","Cave","Dragon",10}}}
local rawPairs=pairs
pairs=function(t)
    if t==items then passes=passes+1 end
    return rawPairs(t)
end
local settings=G:Data()
settings.preset,settings.weights="Custom",{Strength=1}
local getItem,getScore=G.Item,G.Score
G.Item=function(_,id)
    reads=reads+1
    if id==150 and not ready then return nil,true end
    return {name="Helm "..id,link="item:"..id,location="INVTYPE_HEAD",required=1}
end
G.Score=function(_,link,weights)
    scores=scores+1
    return weights.Strength==1 and tonumber(link:match("%d+")) or 1
end
local function reply(event,ok)
    assert(G.events.events[event])
    G.events:GetScript("OnEvent")(G.events,event,150,ok)
end
local function search(text)
    local box=W.window.search
    box:SetText(text)
    box:GetScript("OnTextChanged")(box,true)
end
FS.Performance.reduced=false
W:Choose("Gear Planner")
assert(reads==72 and W.status:find("Scanned 72/150",1,true))
Drain()
assert(passes==1 and reads==150 and scores==149)
assert(W.plannerPending[150] and W.status:find("1 waiting for item data",1,true))
assert(#W.rows==6 and W.rows[1].id==149 and W.rows[6].id==144)
reply("GET_ITEM_INFO_RECEIVED",false)
Drain()
assert(not W.plannerPending[150] and reads==150 and #W.rows==6)
ready=true
reply("ITEM_DATA_LOAD_RESULT",true)
reply("GET_ITEM_INFO_RECEIVED",true)
Drain()
reply("ITEM_DATA_LOAD_RESULT",true)
assert(not G.plannerRefresh and reads==151 and scores==150 and passes==1)
for i=1,6 do assert(W.rows[i].id==151-i) end
W.rows[1].slot=9
W:Refresh()
assert(W.rows[1].slot==1 and reads==151)
search("dragon")
assert(#W.rows==1 and W.rows[1].id==12)
search("")
assert(#W.rows==6 and passes==1 and scores==150 and reads==151)
settings.weights.Strength=2
W:Refresh()
for i=1,6 do assert(W.rows[i].id==i) end
assert(passes==1 and scores==300 and reads==151)
print("PASS: Gear Planner indexes once, reports progress, merges item replies and reranks search or edited weights")

settings.weights.Strength=1
local extras=FS.Extensions:Data()
extras.wishlist={{item=180,instance="Town",boss="Trader"}}
local rows=G:PlannerRows(60,"trader")
assert(#rows==1 and rows[1].id==180)
extras.wishlist[1].boss="Keeper"
assert(#G:PlannerRows(60,"trader")==0)
extras.encounterLoot={{items={[190]=true},instance="Fort",boss="Captain"}}
rows=G:PlannerRows(60,"","fort")
assert(rows[1].id==190)
extras.wishlist,extras.encounterLoot={},{}
equipped=200
rows=G:PlannerRows(60,"")
assert(rows[1].equipped and rows[1].id==200)
equipped=nil
assert(#G:PlannerRows(9,"dragon")==0 and #G:PlannerRows(10,"","cave")==1)
class=8
rows=G:PlannerRows(60,"")
assert(#rows==1 and rows[1].id==151)
class=1
FS.GearCatalog.items={[150]={1,1,{1}}}
rows=G:PlannerRows(60,"")
assert(#rows==1 and rows[1].id==150)
local job={}
ready=false
local _,pending=G:PlannerRows(60,"","fort",job)
assert(pending[150] and G.plannerItemCache[150].item)
job[150]=nil
ready=true
rows,pending=G:PlannerRows(60,"","fort",job)
assert(#rows==1 and rows[1].id==150 and not next(pending))
print("PASS: planner invalidates level, instance, class, catalog, equipment and local sources with separate background retries")

W.window:Hide()
assert(not G.events.events.ITEM_DATA_LOAD_RESULT and not G.plannerItemCache)
ready=false
FS.Performance.reduced=true
FS.GearCatalog.items=items
passes,reads=0,0
W:Choose("Gear Planner")
assert(reads==12 and W.status:find("Scanned 12/150",1,true))
Drain()
assert(reads==150 and passes==1 and W.plannerPending[150])
reply("ITEM_DATA_LOAD_RESULT",false)
ready=true
reply("GET_ITEM_INFO_RECEIVED",true)
reply("ITEM_DATA_LOAD_RESULT",true)
Drain()
assert(passes==1 and reads==151 and #W.rows==6 and not next(W.plannerPending))
for i=1,6 do assert(W.rows[i].id==151-i) end
W.window:Hide()
pairs=rawPairs
G.Item,G.Score=getItem,getScore
print("PASS: reduced mode retains its batch size and accepts a success before the failure repaint")

-- Some Workbench reports have pending items outside the ranked candidates.
local loaded=false
UnitName=function() return "Example" end
GetNormalizedRealmName=function() return "Realm" end
UnitLevel=function() return 60 end
GetInstanceInfo=function() return "Fort","party",1 end
FS.GearCatalog={items={[81001]={61,1,{1}}},sources={{"Boss","Fort","Smith",1}}}
FS.Extensions:Data().wishlist={{item=81001,instance="Fort",boss="Smith"}}
C_Item.GetItemInfo=function(id)
    if id==81001 and loaded then return "Sun Helm","item:81001",2,40,35,"Armor","Mail",1,"INVTYPE_HEAD" end
end
G:Plans(true).A[1]=81001
local function hasName()
    for _,r in ipairs(W.rows) do if r.text:find("Sun Helm",1,true) then return true end end
end
for _,view in ipairs({"Smart Farming","Best in slot","Raid & Dungeon Assistant"}) do
    loaded=false
    W:Choose(view)
    Drain()
    assert(W.plannerPending and W.plannerPending[81001] and not hasName(),view)
    loaded=true
    local f=G.events
    f.scripts.OnEvent(f,"GET_ITEM_INFO_RECEIVED",81001,true)
    Drain()
    assert((not W.plannerPending or not W.plannerPending[81001]) and hasName(),view)
    W.window:Hide()
end
print("PASS: late items outside the gear cache refresh Smart Farming, Best in slot and dungeon wishlists")
