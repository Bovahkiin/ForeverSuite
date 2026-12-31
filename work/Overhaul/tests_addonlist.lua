local P=FS.GamePanels
local api=C_AddOns
local list={"Blizzard_Core","DemoCore","DemoPanel","Indie","ForeverSuite","ForeverSuiteBeta","Locked"}
local on={Blizzard_Core=true,DemoCore=true,DemoPanel=true,Indie=false,ForeverSuite=false,ForeverSuiteBeta=true,Locked=true}
local writes,requests=0,0
local who=UnitName("player")
local function set(id,character,state)
    assert(who and character==who and (id=="Indie" or id=="DemoPanel"))
    writes=writes+1
    on[id]=state
end
api.GetNumAddOns=function() return #list end
api.GetAddOnInfo=function(i)
    local id=list[i]
    return id,id=="Indie" and "Test addon" or id,"Example",true,"",id=="Locked" and "SECURE" or "INSECURE"
end
api.IsAddOnLoaded=function(id) return id~="Indie" end
api.GetAddOnDependencies=function(id) if id=="DemoPanel" then return "DemoCore" end end
api.GetAddOnEnableState=function(id,name) assert(name==who);return on[id] and 2 or 0 end
api.EnableAddOn=function(id,character) set(id,character,true) end
api.DisableAddOn=function(id,character) set(id,character,false) end
FS.RequestReload=function() requests=requests+1 end
AddonList=CreateFrame("Frame","AddonList",UIParent)
AddonList:Hide();FS.WindowManager:Install()
AddonList:Show(); Drain()
local v=P.views.AddonManager
assert(v:IsShown() and not AddonList:IsShown())
local c=v.catalog
assert(#c.filtered==6)
local function row(id)
    c.search:SetText(id);c.search.scripts.OnTextChanged(c.search)
    assert(c.selected and c.selected.key==id)
    return c.selected
end
assert(row("DemoCore").block and not c.main:IsShown())
assert(row("ForeverSuite").block and row("ForeverSuiteBeta").block and row("Locked").block)
assert(row("Indie").action=="Enable")
c.main:Click();assert(c.confirm and writes==0)
c.extra:Click();assert(not c.confirm and writes==0)
c.main:Click();on.Indie=true;c.main:Click()
assert(writes==0 and c.selected.action=="Disable")
on.Indie=false;v:Render()
c.main:Click();c.main:Click()
assert(writes==1 and on.Indie and requests==0)
c.extra:Click();assert(requests==1)
row("DemoPanel");c.main:Click();c.main:Click()
assert(writes==2 and not on.DemoPanel and not row("DemoCore").block)
on.DemoCore=false;v:Render();assert(row("DemoPanel").block)
v.clientButton:Click();Drain()
assert(not v:IsShown() and AddonList:IsShown() and writes==2)
FS:ShowConfig();Drain();assert(not AddonList:IsShown())
AddonList:Hide()
print("PASS: character-only addon changes, dependencies, reserved names, stale confirmations, explicit reload and return to client")
