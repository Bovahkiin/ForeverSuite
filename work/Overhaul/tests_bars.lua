-- Use a spare secure action button so the stock terrain and bindings stay intact.
local A=FS.modules.ActionBars
local oldTheme,oldSpec,oldStyle=FS.db.appearance.theme,FS.db.appearance.community,FS.db.actionBars.style
local b=CreateFrame("CheckButton",nil,MainActionBar)
b:SetSize(36,36); b:SetPoint("TOPLEFT",MainActionBar,"TOPLEFT",38,0)
b:SetAttribute("action",33)
b.icon=b:CreateTexture(); b.icon:SetPoint("CENTER",b,"CENTER",2,3); b.icon:SetTexCoord(0,1,0,1)
b.icon:SetTexture(135846)
local hover=b:CreateTexture()
b.highlightRegion=hover
hover:SetVertexColor(.85,.75,.65,.9)
hover.GetVertexColor=function(t) return unpack(t.color) end
local cd=CreateFrame("Cooldown",nil,b); b.cooldown=cd
cd.edge=false; cd.scaleEdge=1.1; cd:SetCooldown(8,21)
cd.GetDrawEdge=function(t) return t.edge end
cd.SetDrawEdge=function(t,on) assert(not TEST.combat); t.edge=on end
cd.GetEdgeScale=function(t) return t.scaleEdge end
cd.SetEdgeScale=function(t,s) assert(not TEST.combat); t.scaleEdge=s end
cd.SetCooldown=function() error("Native timer changed") end
cd.SetHideCountdownNumbers=function() error("Native countdown policy changed") end
cd.GetCooldownTimes=function() error("Timer read") end
local label=cd:CreateFontString()
label:SetFont("original",14,""); label:SetTextColor(.6,.7,.8,.9)
cd.GetCountdownFontString=function() return label end
local fn=function() end
b:SetScript("OnEnter",fn); b:SetScript("OnLeave",fn); b:SetScript("OnClick",fn)
MainActionBar.actionButtons[#MainActionBar.actionButtons+1]=b
A:SettingsChanged()
local state=assert(A.buttons[b])
local tray=FS.Style.plates[MainActionBar]
local function rgb(t,c)
    assert(t[1]==c[1] and t[2]==c[2] and t[3]==c[3])
end
local function check(spec)
    assert(FS.Themes:Set(spec.base,spec.name and spec or nil))
    local p=FS.Themes:Palette()
    for _,style in ipairs(A.styles) do
        FS.db.actionBars.style=style; A:ApplyAppearance()
        rgb(state.slot.fsSurface.color,p.card)
        rgb(state.slot.styleTexture.color,p.border)
        rgb(state.border.styleTexture.color,style=="Gold & cyan" and p.secondary or p.accent)
        rgb(tray.fsSurface.color,p.surface)
        rgb(hover.color,p.accent)
        assert(hover.color[4]==.9*.6 and label.textColor[1]==.58+.42*p.accent[1])
        assert(cd.edge and cd.scaleEdge==.78 and label:GetFont()==FS.boldFont)
        assert(b:GetScript("OnEnter")==fn and b:GetScript("OnLeave")==fn and b:GetScript("OnClick")==fn)
        assert(b:GetAttribute("action")==33 and b.point[4]==38)
        assert(b.icon.texture==135846)
        assert(not state.border.fsSurface and state.slot:GetParent()==UIParent and not state.slot:IsMouseEnabled())
    end
end
check({base="Legacy"})
for _,name in ipairs(FS.Themes.names) do check({base=name}) end
check(FS.Community.catalog[1])
local count=#TEST.frames
for i=1,10 do A:ApplyAppearance() end
assert(#TEST.frames==count)
TEST.combat=true
b.icon:SetTexture(135812) -- WoW changed the action in combat.
b:Hide(); A:SyncDecorations(); assert(not state.border:IsShown() and state.slot:IsShown())
b:Show(); A:ApplyAppearance(); A:SkinButton(b,false,MainActionBar)
assert(A.pending and cd.edge and label:GetFont()==FS.boldFont)
TEST.combat=false
A.events:GetScript("OnEvent")(A.events,"PLAYER_REGEN_ENABLED")
-- Simulate native rounding of a 10% fade across successive visibility ticks.
local bar,db=MainActionBar,FS.db.actionBars
local oldFade,oldMouseover,oldAlpha=db.fade,db.mouseover,bar:GetAlpha()
local setAlpha,over=bar.SetAlpha,bar.IsMouseOver
db.fade=100; db.mouseover=false; A:RefreshBarVisibility()
bar:SetAlpha(.8); bar.IsMouseOver=function() return false end
local writes=0
bar.SetAlpha=function(self,value)
    writes=writes+1
    setAlpha(self,math.floor(value*255+.5)/255)
end
db.fade=10
for _=1,20 do A:RefreshBarVisibility() end
assert(writes==1 and bar:GetAlpha()==20/255)
TEST.combat=true; A:RefreshBarVisibility(); assert(math.abs(bar:GetAlpha()-.8)<1e-6)
TEST.combat=false; A:RefreshBarVisibility(); assert(bar:GetAlpha()==20/255)
bar.SetAlpha=setAlpha; db.fade=100; A:RefreshBarVisibility()
assert(bar:GetAlpha()==.8)
db.fade,db.mouseover,bar.IsMouseOver=oldFade,oldMouseover,over
bar:SetAlpha(oldAlpha)
FS:SetModuleEnabled("ActionBars",false)
assert(not state.slot:IsShown() and not state.border:IsShown())
assert(not cd.edge and cd.scaleEdge==1.1 and label:GetFont()=="original")
assert(cd.cooldownStart==8 and cd.cooldownDuration==21 and b:GetAttribute("action")==33)
assert(label.textColor[1]==.6 and label.textColor[4]==.9 and hover.color[1]==.85 and hover.color[4]==.9)
assert(b.icon.point[1]=="CENTER" and b.icon.point[4]==2 and b.icon.coords[1]==0)
assert(b.icon.texture==135812)
-- Some clients expose the text through regions only. Secret style properties
-- must be skipped entirely, without testing their value for truth.
local previous=issecretvalue
local token={}
issecretvalue=function(value) return value==token end
cd.GetCountdownFontString=nil
cd.GetDrawEdge=function() return token end
cd.GetEdgeScale=function() return token end
cd.SetDrawEdge=function() error("Restricted style write") end
cd.SetEdgeScale=cd.SetDrawEdge
FS:SetModuleEnabled("ActionBars",true)
assert(label:GetFont()==FS.boldFont)
A:SkinButton(b,false,MainActionBar)
assert(label:GetFont()=="original")
issecretvalue=previous
table.remove(MainActionBar.actionButtons)
A.buttons[b]=nil; b:Hide()
FS.db.actionBars.style=oldStyle
assert(FS.Themes:Set(oldTheme,oldSpec))
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: native hover and countdown, 4 bar styles, 5 palettes, community colors, combat and restore")
