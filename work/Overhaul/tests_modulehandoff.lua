local L,S,W=FS.Layout,FS.Style,FS.WindowManager
local function toggle(name,on)
    assert(FS:SetModuleEnabled(name,on))
    assert(FS:IsModuleEnabled(name)==on)
    Drain()
end
local function place(f,x,scale)
    f:SetScale(scale); f:ClearAllPoints(); f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",x,-10)
end
local function verify(f,x,scale)
    local p,_,_,actual=f:GetPoint()
    assert(p=="TOPLEFT" and actual==x and f:GetScale()==scale, tostring(p).." "..tostring(actual).." "..tostring(f:GetScale()))
end
local function cycle(id,owner)
    local f=CreateFrame("Frame",nil,UIParent); f:SetSize(200,100)
    local setPoint=f.SetPoint
    f.SetPoint=function(self,point,relative,anchor,x,y)
        if point=="CENTER" then x=math.floor(x*100)/100 end
        return setPoint(self,point,relative,anchor,x,y)
    end
    toggle(owner,true)
    place(f,15,.8)
    FS.db.layout.frames[id]={x=20,y=160,scale=1.2}
    L:Register(id,f,id)
    assert(f:GetPoint()=="CENTER" and f:GetScale()==1.2,id)
    toggle(owner,false); verify(f,15,.8)
    place(f,31,.7)
    L:ApplyAll(); S:Refresh(); Drain()
    verify(f,31,.7)
    toggle(owner,true)
    assert(f:GetPoint()=="CENTER" and f:GetScale()==1.2,id)
    toggle(owner,false); verify(f,31,.7)
    toggle(owner,true)
    -- An external addon moved the frame before our queued hook ran.
    place(f,51,.9); toggle(owner,false); verify(f,51,.9)
    toggle(owner,true)
    return f
end
cycle("Chat","Chat")
cycle("DamageMeter:3","Combat")
local map=cycle("Minimap","Map")
-- A fishing HUD can temporarily borrow the native minimap.
local host=CreateFrame("Frame",nil,UIParent)
map:SetParent(host); place(map,7,.6)
L:ApplyAll(); Drain(); verify(map,7,.6)
map:SetParent(UIParent); L:ApplyAll()
assert(map:GetPoint()=="CENTER")
local xp=CreateFrame("Frame",nil,UIParent)
MainMenuExpBar=xp; xp:SetAlpha(.7); xp:EnableMouse(true)
W:UpdateExperience()
assert(xp:GetAlpha()==0 and not xp:IsMouseEnabled())
toggle("ActionBars",false)
assert(xp:GetAlpha()==.7 and xp:IsMouseEnabled())
xp:SetAlpha(.45); xp:EnableMouse(false); W:UpdateExperience()
assert(xp:GetAlpha()==.45 and not xp:IsMouseEnabled())
toggle("ActionBars",true); toggle("ActionBars",false)
assert(xp:GetAlpha()==.45 and not xp:IsMouseEnabled())
local border=Minimap:CreateTexture(); MinimapBorder=border
border:SetAlpha(.59); S:Minimap(); assert(border:GetAlpha()==0)
toggle("Map",false); assert(border:GetAlpha()==.59)
border:SetAlpha(.31); S:Minimap(); assert(border:GetAlpha()==.31)
toggle("Map",true); toggle("Map",false); assert(border:GetAlpha()==.31)
local art=Minimap:CreateTexture(); art:SetAlpha(.54)
FS.NativeWindows:Art(art,true); FS.NativeWindows:Art(art,false)
art:SetAlpha(.23); FS.NativeWindows:Art(art,false); assert(art:GetAlpha()==.23)
FS.NativeWindows:Art(art,true); FS.NativeWindows:Art(art,false)
assert(art:GetAlpha()==.23)
toggle("Gear",false)
local G=FS.modules.Gear
assert(not G.events.events.GET_ITEM_INFO_RECEIVED and not G.indicator:IsShown() and not G.data)
assert(G.events.events.PLAYER_EQUIPMENT_CHANGED)
toggle("Gear",true); assert(G.events.events.GET_ITEM_INFO_RECEIVED and G.data)
print("PASS: native layout, temporary minimap parent, original art, XP and Gear ownership across repeated toggles")
