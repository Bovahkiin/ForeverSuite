-- Exercise the isolated icon editor without touching a real guild tab.
local G=FS.GuildBank
local saved={}
local function stub(t,key,value)
    saved[#saved+1]={t,key,t[key]}
    t[key]=value
end
local host=CreateFrame("Frame",nil,UIParent)
host:SetSize(524,264)
local calls,releases,picked,reads=0,0,nil,0
local secret={}
stub(_G,"issecretvalue",function(v) return v==secret end)
stub(_G,"GetFileIDFromPath",function(path)
    if path=="Interface\\Icons\\INV_Bag_Test" then return 356789 end
    return -2
end)
assert(G:TabIconID("Interface/Icons/INV_Bag_Test")==356789 and G:TabIconID("INV_Bag_Test")==356789)
assert(G:TabIconID("INV_Misc_QuestionMark.blp")==134400 and G:TabIconID("134400")==134400)
assert(not G:TabIconID("bad") and not G:TabIconID(secret) and not G:TabIconID(0) and not G:TabIconID(1.25))
stub(G,"tabs",{{view=true,name="Mats",icon=9080},{view=false,name="Private",icon=9081}})
stub(G,"rows",{{id=123,name="Sword of tests",icon=9082},{empty=true}})
stub(_G,"IconDataProviderMixin",{})
stub(_G,"IconDataProviderExtraType",{None=0})
stub(_G,"CreateAndInitFromMixin",function(mixin,kind)
    assert(mixin==IconDataProviderMixin and kind==0)
    return {
        GetNumIcons=function() return 140 end,
        GetIconByIndex=function(_,i)
            reads=reads+1
            if i==1 then return 356789 end
            if i==2 then return secret end
            if i==3 then error("missing icon") end
            if i==4 then return "INV_Bag_Test" end
            return 500000+i
        end,
        Release=function() releases=releases+1 end,
    }
end)
stub(C_Item,"GetItemIconByID",function(id) if id==2447 then return 9083 end end)
local function pick(id) calls=calls+1; picked=id end
local f=G:ShowTabIcons(host,"INV_Bag_Test",pick)
local first=f.cells[1]
assert(releases==1 and reads==140 and #f.cells==65 and f.page==1 and not f.prev:IsEnabled())
assert(first.iconID==356789 and first.fsStorageSelected and calls==0)
local seen={}
for _,id in ipairs(f.icons) do
    assert(type(id)=="number" and id>0 and not seen[id] and id~=9081)
    seen[id]=true
end
assert(seen[9080] and seen[9082] and seen[9083] and seen[500140])
f.next:Click(); assert(f.page==2 and f.cells[1]==first and first.iconID~=356789)
f:GetScript("OnMouseWheel")(f,-1); assert(f.page==3 and not f.next:IsEnabled())
f.prev:Click(); assert(f.page==2)
local function search(q)
    f.search:SetText(q)
    f.search:GetScript("OnTextChanged")(f.search,true)
end
search("SWORD"); assert(f.page==1 and #f.matches==1 and first.iconID==9082)
search("herbs"); assert(#f.matches==1 and first.iconID==9083)
search("00140"); assert(#f.matches==1 and first.iconID==500140)
search("0500140"); assert(#f.matches==0)
search("#500140"); assert(#f.matches==1 and first.iconID==500140)
TEST.combat=true; first:Click(); TEST.combat=false; assert(calls==0)
first:Click(); assert(calls==1 and picked==500140 and first.fsStorageSelected)
search("no such icon"); assert(#f.matches==0 and not first.iconID and not first:IsShown())
first:Click(); assert(calls==1)
f.locate:Click(); assert(f.page==3 and not f.matches)
f.clear:Click(); assert(f.page==1 and not f.matches and reads==140)
G:HideTabIcons(); assert(not f.icons and not f.onPick and not f.names and not f:IsShown() and not first.image:GetTexture())
first:Click(); assert(calls==1)
stub(_G,"CreateAndInitFromMixin",function() error("unsupported") end)
stub(_G,"GetMacroIcons",function(list) list[1]=335; list[2]=336 end)
stub(_G,"GetMacroItemIcons",function(list) list[1]=336; list[2]=337 end)
local second=CreateFrame("Frame",nil,UIParent)
local reused=G:ShowTabIcons(second,nil,pick)
assert(reused==f and f:GetParent()==second and f.cells[1]==first and not f.locate:IsEnabled())
search("#336"); assert(#f.matches==1 and first.iconID==336)
search("#337"); assert(#f.matches==1 and first.iconID==337)
G:HideTabIcons()
stub(_G,"GetMacroIcons",nil); stub(_G,"GetMacroItemIcons",nil); stub(C_Item,"GetItemIconByID",nil)
G:ShowTabIcons(host,nil,pick); assert(f.icons[1]==134400 and #f.icons>=5)
first:Click(); assert(calls==2 and picked==134400)
G:HideTabIcons()
for i=#saved,1,-1 do local e=saved[i]; e[1][e[2]]=e[3] end
print("PASS: guild tab icon IDs, picker, paging, search, preview, fallback, release and reuse")
