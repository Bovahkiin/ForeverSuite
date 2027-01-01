-- Exercise slash entry, the actual edit box, item subscriptions and close.
Drain()
local B=FS.Beginner
local names,reads,looks={},0,0
FS.GearCatalog={items={[81101]={},[81102]={},[81103]={}}}
C_Item.IsItemDataCachedByID=function(id) return names[id]~=nil end
C_Item.GetItemInfo=function(id) reads=reads+1;return names[id] end
SlashCmdList.FOREVERSUITE("search")
local f=B.searchWindow
local input=f.search
local function typeText(text)
    input:SetText(text)
    input.scripts.OnTextChanged(input,true)
end
local function emit(event,id,success)
    assert(f.events[event],event)
    f.scripts.OnEvent(f,event,id,success)
end
assert(B:Search("fixture copper",1,"Items"))
local index,initial,find=f.index,reads,B.Find
B.Find=function(...) looks=looks+1;return find(...) end
assert(not index.items[81101] and #B:Find("fixture copper","Items",index)==0)
looks=0
names[81101]="Copper Fixture"
local hidden,original={},issecretvalue
issecretvalue=function(value) return value==hidden end
emit("ITEM_DATA_LOAD_RESULT",hidden,true)
emit("ITEM_DATA_LOAD_RESULT",81101,hidden)
issecretvalue=original
emit("ITEM_DATA_LOAD_RESULT",81101,false)
emit("ITEM_DATA_LOAD_RESULT",90000,true)
assert(reads==initial and not f.pendingSearch)
emit("ITEM_DATA_LOAD_RESULT",81101,true)
emit("GET_ITEM_INFO_RECEIVED",81101,true)
assert(reads==initial+1)
Drain()
assert(looks==1 and f.index==index and f.rows[1]:GetText()==names[81101])
local q="CoPpEr"
for i=1,#q do typeText(q:sub(1,i)) end
assert(looks==1 and not f.rows[1].action)
Drain()
assert(looks==2 and f.rows[1].action and reads==initial+1)
names[81103]="Iron Fixture"
emit("ITEM_DATA_LOAD_RESULT",81103,true)
assert(not f.pendingSearch and index.items[81103]==names[81103])
typeText("fIxTuRe CO")
input.scripts.OnEnterPressed(input)
assert(looks==3 and f.rows[1]:GetText()==names[81101])
Drain()
assert(looks==3)
assert(B:Search("#81102",1,"Items") and index.waitingID==81102)
names[81102]="Late arrival"
TEST.combat=true
emit("GET_ITEM_INFO_RECEIVED",81102,true)
Drain()
assert(looks==4 and f.events.PLAYER_REGEN_ENABLED)
TEST.combat=false
emit("PLAYER_REGEN_ENABLED")
assert(looks==5 and f.rows[1]:GetText()==names[81102] and not f.events.PLAYER_REGEN_ENABLED)
typeText("fixture")
assert(B:Search("bags",1,"Modules"))
Drain()
assert(looks==6 and f.category=="Modules" and input:GetText()=="bags")
typeText("cancel")
f:Hide()
Drain()
assert(looks==6 and not f.index and not f:IsShown() and not f.events.ITEM_DATA_LOAD_RESULT and not f.events.GET_ITEM_INFO_RECEIVED)
assert(B:Search("fixture",1,"Items") and f.index~=index and f.rows[1]:GetText()==names[81101])
f:Hide()
assert(B:Search("#81104",1,"Items"))
assert(f.index.waitingID==81104 and not f.index.items)
names[81104]="Direct match"
emit("ITEM_DATA_LOAD_RESULT",81104,true)
Drain()
assert(f.rows[1]:GetText()==names[81104] and not f.events.ITEM_DATA_LOAD_RESULT)
print("PASS: incremental global search, one lookup per typing burst, late items, combat, filters and close")
