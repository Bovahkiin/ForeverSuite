local S,C,T=FS.Style,FS.modules.Chat,FS.Themes
local data=C:Data()
local function rgb(record,color)
    return record and record[1]==color[1] and record[2]==color[2] and record[3]==color[3]
end
local clickCount,focusCount,historyWrites=0,0,0
local function chat(index)
    local name="ChatFrame"..index
    local f=CreateFrame("ScrollingMessageFrame",name,UIParent)
    local tab=CreateFrame("Button",name.."Tab",UIParent)
    local box=CreateFrame("EditBox",name.."EditBox",UIParent)
    f:SetFont("NativeChat",15,"OUTLINE")
    f.Background=f:CreateTexture(); f.Background:SetAlpha(.6)
    f.TopLeftTexture=f:CreateTexture(); f.TopLeftTexture:SetAlpha(.5)
    tab.Text=tab:CreateFontString()
    tab.Text:SetFont("NativeTab",14,"")
    tab.Text:SetTextColor(.12,.34,.56,.78)
    tab.Flash=tab:CreateTexture(); tab.Flash:SetAlpha(.47)
    tab.border=tab:CreateTexture()
    tab:SetScript("OnClick",function() SELECTED_CHAT_FRAME=f; clickCount=clickCount+1 end)
    box.Left=box:CreateTexture(); box.Left:SetAlpha(.7)
    box.Cursor=box:CreateTexture(); box.Cursor:SetAlpha(.79)
    box:SetText("Native text")
    box:SetScript("OnEditFocusGained",function() focusCount=focusCount+1 end)
    f.history=133
    function f:GetMaxLines() return self.history end
    function f:SetMaxLines(lines) self.history=lines; historyWrites=historyWrites+1 end
    return f,tab,box
end
NUM_CHAT_WINDOWS=3
local frame,tab,box=chat(1)
local second,other=chat(2)
local locked=chat(3)
function locked:IsProtected() return true end
local bar=CreateFrame("Slider","ChatFrame1ScrollBar",frame)
bar:SetWidth(12); bar:SetThumbTexture("native-thumb")
frame.ScrollBar=bar
bar.Back=CreateFrame("Button",nil,bar)
local back=bar.Back
local bottom=CreateFrame("Button","ChatFrame1ScrollToBottomButton",frame)
local menu=CreateFrame("Button","ChatFrameMenuButton",UIParent)
local foreground=frame:CreateTexture()
local link=function() end
frame:SetScript("OnHyperlinkClick",link)
SELECTED_CHAT_FRAME=frame
data.backgroundOpacity=.55; data.borderColor="Theme"; data.historyLines=512
data.styleTabs=true; data.styleInput=true; data.styleButtons=true; data.styleWindow=true
C:SettingsChanged()
local panel=S.plates[frame]
local selected=S.plates[tab]; local idle=S.plates[other]; local edit=S.plates[box]
local function fill(plate) return plate.fsFlatSkin.background.color end
local function edge(plate) return {plate:GetBackdropBorderColor()} end
assert(panel:IsShown() and fill(panel)[4]==.55 and not S.plates[locked])
assert(historyWrites==2 and frame.history==512 and foreground:GetAlpha()==1)
assert(frame.Background:GetAlpha()==0 and frame.TopLeftTexture:GetAlpha()==0)
assert(tab.border:GetAlpha()==0 and tab.Flash:GetAlpha()==.47 and box.Left:GetAlpha()==0 and box.Cursor:GetAlpha()==.79)
assert(selected.fsChatStripe:IsShown() and not idle.fsChatStripe:IsShown())
assert(S.chatButtons[menu].icon:IsShown() and FS.NativeWindows.controls[back].glyph:IsShown())
assert(FS.NativeWindows.controls[bottom].glyph:IsShown())
local arrow=FS.NativeWindows.controls[back].glyph
local p=T:Palette()
assert(rgb(fill(selected),p.selected) and rgb(fill(idle),p.card))
other.scripts.OnEnter(other); assert(rgb(fill(idle),p.selected))
other.scripts.OnLeave(other); assert(rgb(fill(idle),p.card))
other:Click()
assert(clickCount==1 and SELECTED_CHAT_FRAME==second)
assert(not selected.fsChatStripe:IsShown() and idle.fsChatStripe:IsShown())
SELECTED_CHAT_FRAME=frame; C:Event("UPDATE_FLOATING_CHAT_WINDOWS")
assert(selected.fsChatStripe:IsShown() and not idle.fsChatStripe:IsShown())
SELECTED_CHAT_FRAME=second; C:Event("UPDATE_CHAT_WINDOWS")
assert(not selected.fsChatStripe:IsShown() and idle.fsChatStripe:IsShown())
box:SetFocus(); box.scripts.OnEditFocusGained(box)
assert(rgb(edge(edit),p.accent) and focusCount==1 and box:GetText()=="Native text")
box:ClearFocus(); box.scripts.OnEditFocusLost(box)
assert(rgb(edge(edit),p.border))
local testFrames=#TEST.frames
for i=1,6 do S:Chat() end
assert(testFrames==#TEST.frames and historyWrites==2)
for _,name in ipairs({"Legacy",unpack(T.names)}) do
    assert(T:Set(name))
    local palette=T:Palette()
    assert(rgb(fill(panel),palette.surface) and rgb(fill(idle),palette.selected))
    assert(rgb(idle.fsChatStripe.color,palette.accent))
    local a=palette.accent
    assert(rgb(S.chatButtons[menu].icon.texture.color,{.84+.16*a[1],.84+.16*a[2],.84+.16*a[3]}))
    assert(rgb(fill(edit),palette.slot) and rgb(fill(S.plates[bar]),palette.sidebar))
    assert(arrow==FS.NativeWindows.controls[back].glyph)
end
local spec=FS.Community.catalog[1]
assert(T:Set(spec.base,spec))
assert(rgb(fill(panel),T:Palette().surface) and rgb(idle.fsChatStripe.color,T:Palette().accent))
assert(frame:GetScript("OnHyperlinkClick")==link and historyWrites==2)
data.borderColor="None"; S:Chat()
assert(edge(panel)[4]==0 and edge(idle)[4]==0 and not panel.fsChatRail:IsShown())
data.borderColor="Gold"; S:Chat()
assert(rgb(edge(panel),C.colors.Gold) and rgb(idle.fsChatStripe.color,C.colors.Gold))
assert(panel.fsChatRail:IsShown() and rgb(panel.fsChatRail.color,C.colors.Gold))
TEST.combat=true
tab:Click()
assert(C.pendingChat and clickCount==2)
TEST.combat=false; C:Event("PLAYER_REGEN_ENABLED")
assert(not C.pendingChat and selected.fsChatStripe:IsShown() and not idle.fsChatStripe:IsShown())
data.styleInput=false; data.styleTabs=false; S:Chat()
assert(not edit:IsShown() and not selected:IsShown() and panel:IsShown())
assert(tab.Text:GetFont()=="NativeTab" and tab.Text.textColor[1]==.12 and tab.Text.textColor[4]==.78)
assert(box.Left:GetAlpha()==.7 and tab.border:GetAlpha()==1)
data.enabled=false; C:SettingsChanged()
assert(not panel:IsShown() and not S.chatButtons[menu].icon:IsShown())
assert(frame:GetFont()=="NativeChat" and frame.history==133)
assert(frame.Background:GetAlpha()==.6 and frame.TopLeftTexture:GetAlpha()==.5)
assert(bar.thumb:GetAlpha()==1 and not arrow:IsShown())
assert(frame:GetScript("OnHyperlinkClick")==link)
print("PASS: native chat tabs, input, 5 palettes and community, opacity, scroll and secure fallback, reuse and restore")
