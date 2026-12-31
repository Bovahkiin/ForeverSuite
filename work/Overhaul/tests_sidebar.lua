local B,V,T=FS.modules.Bags,FS.modules.Vendor,FS.Themes
local function matches(a,b) return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
B:SetStorageLayout("Vault")
TEST.data[1]={quality=1,price=10,classID=7}
AddItem(1,1,1)
B:ShowWindow()
B.recentItems={[1]=GetTime()}
B:Refresh()
local f=B.window
local side=f.sidebar
local first,second=f.sidebarRows[1],f.sidebarRows[2]
assert(side:IsShown() and first.entry.category=="All" and first.fsStorageSelected)
assert(tonumber(first.count:GetText())==1 and tonumber(second.count:GetText())==1)
assert(first.icon.texture:match("Eclipse.+Grid.png") and second.icon.texture:match("Clock.png"))
assert(first.fsStorageNav:IsShown() and not second.fsStorageNav:IsShown())
assert(not f.sidebarTrack:IsShown() and not f.sidebarThumb:IsShown())
for _,theme in ipairs({1,2,3,4,false,T:Palette(3)}) do
    local p=T:Palette(theme)
    B:RefreshSidebarTheme(p)
    assert(matches(f.sidebarHead.color,p.headerTop) and matches(f.sidebarTitle.textColor,p.accent))
    assert(matches(first.chip.color,p.accent) and matches(first.count.textColor,p.sidebar))
    assert(matches(second.chip.color,p.card) and matches(f.resize.dots[1].color,p.border))
end
B:RefreshSidebarTheme()
second.scripts.OnEnter(second)
assert(matches(second.chip.color,T:Palette().selected) and GameTooltip.owner==second)
second.scripts.OnLeave(second)
assert(not second.fsStorageHover and not GameTooltip:IsShown())
Click(second)
assert(FS.db.bags.viewMode=="recent" and second.fsStorageSelected and not first.fsStorageSelected)
Click(first)
for i=1,11 do assert(B:AddCategory("Group "..i)) end
local long="Supplies for long raids"
assert(B:AddCategory(long))
FS.db.bags.width=660
for _,h in ipairs({420,500,780}) do
    for _,merchant in ipairs({false,true}) do
        V.merchantOpen=merchant
        if MerchantFrame then MerchantFrame:SetShown(merchant) end
        FS.db.bags.height=h
        B:Refresh()
        assert(side.rowTop+side.visibleCount*side.rowHeight+side.footer<=side:GetHeight()+.1)
        for _,c in ipairs(f.sidebarRows) do
            if c.entry then assert(c.caption:GetWidth()+c.chip:GetWidth()+40<=c:GetWidth()+.1) end
        end
        assert(f.sidebarTrack:IsShown()==(B.sidebarMax>0))
        assert(f.sidebarThumb:IsShown()==(B.sidebarMax>0))
    end
end
V.merchantOpen=false
if MerchantFrame then MerchantFrame:Hide() end
FS.db.bags.height=420; B:Refresh()
local before=B.view; local n=#TEST.frames
assert(B.sidebarMax>0)
side.scripts.OnMouseWheel(side,-99)
assert(B.sidebarOffset==B.sidebarMax and B.view==before and #TEST.frames==n)
assert(f.sidebarThumb.point[4]+f.sidebarThumb:GetWidth()==f.sidebarTrack:GetWidth())
local last=f.sidebarRows[side.visibleCount]
assert(last.icon.texture:match("Pin.png") and last.entry.title==long)
GameTooltip.lines={}; last.scripts.OnEnter(last)
assert(GameTooltip.lines[1]==long and GameTooltip.owner==last)
last.scripts.OnLeave(last)
Click(last)
assert(FS.db.bags.category==long and last.fsStorageNav:IsShown())
side.scripts.OnMouseWheel(side,99)
assert(first.entry.category=="All" and not first.fsStorageSelected)
Click(first)
local oldCursor=GetCursorPosition
local x,y=100,100
GetCursorPosition=function() return x,y end
f.resize.scripts.OnMouseDown(f.resize,"LeftButton")
before=B.view; f.resize.scripts.OnUpdate(f.resize)
assert(B.view==before)
x,y=10000,-10000; f.resize.scripts.OnUpdate(f.resize)
assert(f:GetWidth()==1100 and f:GetHeight()==780)
f.resize.scripts.OnMouseUp(f.resize)
assert(not f.resize.scripts.OnUpdate and not B.resizeStart)
GetCursorPosition=oldCursor
B:SetStorageLayout("Ledger"); assert(not side:IsShown())
B:SetStorageLayout("Vault"); assert(side:IsShown() and first==f.sidebarRows[1])
f.categoryDialog:Show(); f:Hide(); assert(not f.categoryDialog:IsShown())
print("PASS: Vault navigation, item counts, palette changes, category scrolling, merchant sizing and resize cleanup")
