local S,T=FS.Style,FS.Themes
local function matches(a,b) return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local function make(name)
    local f=CreateFrame("GameTooltip",name,UIParent)
    f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",24,-82)
    f:SetFrameLevel(7); f:EnableMouse(true)
    f.NineSlice=CreateFrame("Frame",nil,f); f.NineSlice:SetAlpha(.87)
    f.title=CreateFrame("FontString",name.."TextLeft1",f)
    f.title:SetFont("original.ttf",16,"OUTLINE")
    f.title:SetTextColor(.1,.8,.2,1)
    f.title.GetText=function() error("native titles must not be read") end
    f.GetHeight=f.title.GetText; f.GetWidth=f.title.GetText
    f:SetScript("OnShow",function(self) self.runs=(self.runs or 0)+1 end)
    f:SetScript("OnTooltipCleared",function(self) self.cleared=true end)
    return f
end
local before=GameTooltip
local tip=make("GameTooltip")
ItemRefTooltip=nil
local compare=make("ShoppingTooltip2")
local forbidden=make("ItemRefShoppingTooltip2")
forbidden.IsForbidden=function() return true end
local protected=make("ShoppingTooltip1")
protected.IsProtected=function() return true end
local secret=make("ShoppingTooltip3")
local oldSecret=issecretvalue
local marker={}
issecretvalue=function(value) return value==marker or oldSecret(value) end
secret.title.GetFont=function() return marker,14,"" end
secret.NineSlice.GetAlpha=function() return marker end
local owner=CreateFrame("Button",nil,UIParent)
tip:SetOwner(owner,"ANCHOR_RIGHT"); tip:AddLine("Native item")
FS.db.extras.nativeWindows=true
TEST.combat=true; S:Tooltips(true); TEST.combat=false
assert(not S.tooltipSkins[tip])
S:Tooltips(true)
assert(not S.tooltipSkins[forbidden] and not S.tooltipSkins[protected])
assert(secret.title.font[1]=="original.ttf" and secret.NineSlice.alpha==.87)
assert(S.tooltipSkins[compare] and compare.NineSlice:GetAlpha()==0)
assert(tip.NineSlice:GetAlpha()==0 and tip.title.font[1]==FS.boldFont)
assert(tip.title.font[2]==16 and tip.title.font[3]=="OUTLINE" and matches(tip.title.textColor,{.1,.8,.2}))
local s=S.tooltipSkins[tip]
local plate=s.plate
assert(plate:IsShown() and plate.ignoreInLayout and not plate:IsMouseEnabled())
assert(plate:GetFrameLevel()==6 and plate.allPoints[1]==tip and not plate:GetScript("OnUpdate"))
assert(tip.owner==owner and tip.tooltipAnchor[1]=="ANCHOR_RIGHT" and tip.point[4]==24 and tip.point[5]==-82)
assert(tip:IsMouseEnabled() and #tip.lines==1 and tip.lines[1]=="Native item")
local late=CreateFrame("FontString","GameTooltipTextRight2",tip)
late:SetFont("body.ttf",12,""); late:SetTextColor(1,0,0,1)
tip:Hide(); tip:Show()
assert(late.font[1]==FS.font and matches(late.textColor,{1,0,0}))
assert(tip.runs==1 and not tip.cleared)
local frames,nativeHook=#TEST.frames,tip:GetScript("OnShow")
local oldCustom=T.custom
for i=1,4 do
    T.custom=T:Palette(i)
    S:Tooltips(); S:Tooltips(true)
    tip:Hide(); tip:Show()
    assert(matches(plate.cap.color,T.custom.headerTop) and matches(plate.rail.color,T.custom.accent))
    assert(matches(plate.fsFlatSkin.background.color,T.custom.surface))
    assert(#TEST.frames==frames and tip:GetScript("OnShow")==nativeHook and #tip.lines==1)
end
T.custom=oldCustom
local legacy=CreateFrame("GameTooltip","ItemRefTooltip",UIParent)
legacy.GetBackdropColor=function(f) return unpack(f.backdropColor) end
legacy:SetBackdropColor(.1,.3,.2,.77)
legacy:SetBackdropBorderColor(.3,.4,.5,.66)
S:Tooltips(true)
assert(legacy.backdropColor[4]==0 and legacy.border[4]==0 and S.tooltipSkins[legacy])
FS.db.extras.nativeWindows=false
TEST.combat=true; S:Tooltips(); TEST.combat=false
assert(tip.NineSlice:GetAlpha()==0 and plate:IsShown())
S:Tooltips()
assert(not plate:IsShown() and tip.NineSlice:GetAlpha()==.87 and compare.NineSlice:GetAlpha()==.87)
assert(legacy.backdropColor[4]==.77 and legacy.border[4]==.66)
assert(tip.title.font[1]=="original.ttf" and late.font[1]=="body.ttf")
assert(tip:GetScript("OnShow")==nativeHook and tip.runs==5)
tip.scripts.OnTooltipCleared(tip); assert(tip.cleared)
FS.db.extras.nativeWindows=true; S:Tooltips()
assert(S.tooltipSkins[tip].plate==plate and plate:IsShown() and tip.NineSlice:GetAlpha()==0)
issecretvalue=oldSecret
GameTooltip=before
print("PASS: native tooltip artwork, comparison frames, legacy backdrop, preserved content, late lines, protection and restoration")
