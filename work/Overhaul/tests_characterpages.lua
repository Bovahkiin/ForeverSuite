local C,B=FS.modules.Character,FS.modules.Bags
CharacterFrame=nil; ToggleCharacter=nil
for _,page in ipairs(C.pages) do _G[page.frame]=nil end
assert(not C:IsOpen() and not C.events.events.UPDATE_FACTION)
local reads,actions=0,0
C.ReputationRows=function()
    reads=reads+1
    local out={}
    for i=1,19 do
        local row={title="Name "..i,subtitle="Group "..(i%2),description=string.rep("A longer description. ",70),
            value="Friendly",progress=i/20,progressText=i.." / 20",key=tostring(i),actions={}}
        for j=1,5 do
            row.actions[j]={label="Action "..j,enabled=j~=3,run=function()
                actions=actions+1
                return "Changed "..i.."."..j
            end}
        end
        out[i]=row
    end
    return out
end
C:ShowWindow(2)
local r=C.records
assert(r and r.perPage==8 and r.selected.title=="Name 1" and r.progress.value==.05)
assert(r.scroll.fsMaximum>0 and r.actions[5]:IsShown() and not r.actions[3]:IsEnabled())
assert(C.events.events.UPDATE_FACTION and not C.events.events.UNIT_STATS)
r.rows[3]:Click(); assert(r.key=="3")
r.next:Click(); assert(r.page==2 and r.key=="9" and r.prev:IsEnabled())
r.list.scripts.OnMouseWheel(r.list,-1); assert(r.page==3 and not r.next:IsEnabled() and not r.rows[4]:IsShown())
r.prev:Click(); r.rows[2]:Click(); assert(r.key=="10")
local function search(text)
    r.search:SetText(text); r.search.scripts.OnTextChanged(r.search)
end
search("nAMe 17")
assert(r.key=="17" and r.page==1 and #r.filtered==1)
search("%["); assert(#r.filtered==0 and r.empty:IsShown() and not r.detail:IsShown())
r.clear:Click(); assert(r.selected.title=="Name 1" and #r.filtered==19 and reads==1)
r.rows[4]:Click(); C:RunRecordAction(3); assert(actions==0)
r.actions[5]:Click(); assert(actions==1 and r.key=="4" and r.description:GetText():find("Changed 4.5",1,true))
local function event(name)
    C.events.scripts.OnEvent(C.events,name)
end
event("UPDATE_FACTION"); event("UPDATE_FACTION"); event("UPDATE_FACTION")
Drain(); assert(reads==3 and r.key=="4")
event("UPDATE_FACTION"); C:SelectPage(3); Drain()
assert(reads==3 and not C.events.events.UPDATE_FACTION and C.events.events.SKILL_LINES_CHANGED)
C:SelectPage(2); event("UPDATE_FACTION"); C.root:Hide(); Drain()
assert(not r.data and not r.selected and not r.rows[1].entry and not C.events.events.UPDATE_FACTION and reads==4)
for i=1,6 do C:ShowWindow(i); assert(C:IsOpen() and C.page==i) end
C:SelectPage(2); Drain()
local total=#TEST.frames
for i=1,10 do C:SelectPage(5); C:SelectPage(2) end
assert(#TEST.frames==total)
FS.db.typography.modules.Character={size=24,scale=1}
FS.Typography:Apply()
assert(r.perPage<8 and r.rows[r.perPage]:IsShown() and not r.rows[r.perPage+1]:IsShown())
for _,size in ipairs({12,18,24,36}) do
    FS.db.typography.modules.Character={size=size,scale=1}
    FS.Typography:Apply()
    local _,_,top=r.track:GetPoint()
    local _,_,action=r.actions[1]:GetPoint()
    assert(-top+r.track:GetHeight()<=-action and -action<404)
    assert(r.list:GetWidth()+r.detail:GetWidth()+48==C.content:GetWidth())
    assert(C.root:GetWidth()*C.root:GetScale()<=UIParent:GetWidth())
    assert(C.root:GetHeight()*C.root:GetScale()<=UIParent:GetHeight())
end
C:SelectPage(1)
local target=FS.Layout.targets.CharacterInfo
assert(target.frame==C.root and FS.Context.hosts[C.root])
local x,y=C.root:GetPoint()
B:ShowWindow(); Drain()
assert(C.pair and C.root:IsShown() and B.window:IsShown() and C.root:GetScale()==B.window:GetScale())
assert((C.root:GetWidth()+B.window:GetWidth()+12)*C.root:GetScale()<=UIParent:GetWidth())
B.window:Hide(); Drain()
local a,b=C.root:GetPoint()
assert(not C.pair and a==x and b==y)
B:ShowWindow(); C.root:Hide()
assert(not C.pair and B.window:IsShown() and not B.window.fsCharacterPair)
C:ShowWindow(1)
assert(C.pair and B.window:IsShown())
C.root:Hide(); B.window:Hide()
print("PASS: standalone pages, selection, filtering, reuse, coalescing, scaling, inventory pairing and cleanup")
