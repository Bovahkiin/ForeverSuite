local P,B,V=FS.GamePanels,FS.modules.Bags,FS.modules.Vendor
local function fire(event,arg)
    P.events.scripts.OnEvent(P.events,event,arg)
    Drain()
end
local function send(k)
    P.serviceEvents.scripts.OnEvent(P.serviceEvents,k)
    Drain()
end
local function frame(key)
    local f=CreateFrame("Frame",key,UIParent)
    _G[key]=f;f:Hide();f:SetSize(610,438)
    return f
end
local keymap={}
GetBindingKey=function(key)
    return ({TOGGLESOCIAL="O",TOGGLEENCOUNTERJOURNAL="SHIFT-J",TOGGLEWORLDMAP="M"})[key]
end
ClearOverrideBindings=function() keymap={} end
SetOverrideBindingClick=function(_,_,key,button)
    keymap[key]=assert(_G[button])
end
C_FriendList={GetNumFriends=function() return 0 end,GetFriendInfoByIndex=function() end}
local friends=frame("FriendsFrame")
fire("ADDON_LOADED","Blizzard_FriendsFrame")
P:Sync()
assert(keymap.O and keymap["SHIFT-J"])
keymap.O:Click();assert(P.active==P.views.Contacts)
keymap.O:Click();assert(not P.active)
friends:Show();Drain()
assert(P.active==P.views.Contacts and not friends:IsShown())
P.active.clientButton:Click();Drain()
assert(not P.active and friends:IsShown() and friends:GetAlpha()==1)
friends:Hide()
FS.modules.Social:Data().styleContacts=false;FS.modules.Social:SettingsChanged()
assert(not keymap.O)
friends:Show();Drain();assert(not P.active and friends:IsShown())
friends:Hide()
FS.modules.Social:Data().styleContacts=true; FS.modules.Social:SettingsChanged()
assert(keymap.O)
local original=P.views.Contacts.def.onOpen
P.views.Contacts.def.onOpen=function() error("unsupported client") end
friends:Show();Drain()
assert(not P.active and friends:IsShown() and friends:GetAlpha()==1)
friends:Hide();P.views.Contacts.def.onOpen=original
print("PASS: new key routes, opt-out, client handoff, delayed load and failed-window recovery")

MerchantFrame:Hide()
V:Settings().mode="manual"; V:Settings().showPanel=true;FS.db.bags.openAtMerchant=true
TEST.merchant={{id=71,price=100,bundle=5,stock=20}}
TEST.data[71]={quality=0,price=25}
MerchantFrame:Show();V:OpenMerchant();send("MERCHANT_SHOW")
local shop=P.views.Merchant
assert(shop:IsShown() and P:HasSession("Merchant") and MerchantFrame:IsShown() and MerchantFrame:GetAlpha()==0)
assert(shop.bags and B.window:IsShown() and B.window.fsServicePair==shop)
for _,size in ipairs({{710,430},{1024,768},{1920,1080},{3440,1440}}) do
    UIParent:SetSize(unpack(size));shop:Fit()
    assert(shop.frame:GetScale()==B.window:GetScale())
    assert((shop.frame:GetWidth()+B.window:GetWidth()+12)*shop.frame:GetScale()<=size[1])
    assert(math.max(shop.frame:GetHeight(),B.window:GetHeight())*shop.frame:GetScale()<=size[2])
    assert(B.window.point[2]==shop.frame)
end
B.window:Hide();assert(not shop.bags and not B.window.fsServicePair and P:HasSession("Merchant"))
B:ShowWindow();assert(shop.bags)
local allocated=#TEST.frames
for i=1,5 do B.window:Hide(); B:ShowWindow(); Drain() end
assert(#TEST.frames==allocated)
FS.db.extras.nativeWindows=false;P:Sync()
assert(not shop:IsShown() and not shop.bags and MerchantFrame:IsShown() and MerchantFrame:GetAlpha()==1)
FS.db.extras.nativeWindows=true;P:Sync()
MerchantFrame:Hide();V:CloseMerchant();send("MERCHANT_CLOSED")
B.window:Hide()
print("PASS: inventory pair at four screen sizes, reuse, unpairing and restoration during a visit")

local integrated=FS.ClientWindows
local total=0
for key in pairs(integrated.supported) do
    local f=frame(key)
    f.Bg=f:CreateTexture(nil,"BACKGROUND"); f.Bg:SetAlpha(.8)
    local control=CreateFrame("Button",nil,f); control:EnableMouse(true)
    local pressed=0
    control:SetScript("OnClick",function() pressed=pressed+1 end)
    integrated:Refresh(f)
    f:Show()
    local state=integrated.states[f].controls
    assert(state.box:IsShown() and f.Bg:GetAlpha()==0,key)
    assert(control:GetParent()==f and control:IsMouseEnabled())
    control:Click();assert(pressed==1)
    local before=#TEST.frames
    f:Hide(); f:Show(); integrated:Refresh(f); assert(#TEST.frames==before)
    FS.db.extras.nativeWindows=false;integrated:Refresh(f)
    assert(not state.box:IsShown() and f.Bg:GetAlpha()==.8)
    FS.db.extras.nativeWindows=true; f:Hide()
    total=total+1
end
local protected=frame("TradeFrame")
protected.IsProtected=function() return true end
integrated:Refresh(protected);assert(not integrated.states[protected])
print("PASS: "..total.." embedded client windows keep controls, restore artwork and skip protected hosts")
