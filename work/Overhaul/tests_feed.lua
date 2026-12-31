local F,T=FS.modules.LootFeed,FS.Themes
local function matches(a,b) return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local function cash(n)
    return {kind="money",key="cash",name="Money",quantity=n,icon=133784}
end
local data=F:Data()
local sample=CreateFrame("Frame",nil,UIParent); sample:SetSize(360,316)
F:DrawFeedSample(sample,false)
local demo=sample.fsLootSample
assert(#F.entries==0 and #F.queue==0 and #F.history==0 and #demo.entries==5)
local item=demo.entries[1].row
assert(item.amount:GetText()=="x6" and item.icon.texture==132889 and item.symbol.texture:match("Bag.png"))
assert(item.y+item:GetHeight()==312 and not item.scripts.OnClick and not item.scripts.OnEnter)
for _,theme in ipairs({false,1,2,3,4,T:Palette(3)}) do
    F:DrawFeedSample(sample,theme)
    assert(sample.fsLootSample==demo and item==demo.entries[1].row)
    assert(matches(item.chip.color,T:Palette(theme).selected))
    assert(matches(demo.header.fsFlatSkin.background.color,T:Palette(theme).headerTop))
end
local presets=FS.LayoutPresets
local layout=presets:CreatePreview(UIParent)
presets:Preview(layout,"Minimal",3)
local visual=layout.parts.LootFeed.frame.visual.art
local example=visual.fsLootSample
assert(matches(example.entries[1].row.rail.color,T:Palette(3).accent))
local spec=FS.Community.catalog[1]
assert(presets:PreviewSettings(layout,{appearance={theme=spec.base,community=spec},actionBars={style="Floating"}}))
assert(visual.fsLootSample==example and matches(example.entries[1].row.rail.color,FS.Community:Palette(spec).accent))
print("PASS: reusable Loot Feed cards for standard and community layout previews")
F:Preview()
assert(#F.entries==5 and #F.pool==5 and F.feed:GetHeight()==316 and F.feed:GetWidth()==360)
local skill,rep,currency,money,cloth=unpack(F.entries)
assert(skill.row.symbol.texture:match("Hammer.png") and rep.row.symbol.texture:match("Crown.png"))
assert(currency.row.symbol.texture:match("Layers.png") and not currency.row.icon:IsShown())
assert(currency.row.progress:GetWidth()==222 and not cloth.row.progress:IsShown())
assert(money.row.amount:GetText()==F:Amount(money))
assert(T:Set(spec.base,spec))
assert(matches(F.feed.header.badge.color,T:Palette().selected))
assert(matches(currency.row.progress.color,T:Palette().accent))
local oldQuality=GetItemQualityColor
GetItemQualityColor=function() return .1,.25,.7 end
cloth.quality=3
F:RefreshFeedTheme(T:Palette(4))
assert(matches(cloth.row.rail.color,{.1,.25,.7}) and matches(cloth.row.chip.color,T:Palette(4).selected))
assert(matches(money.row.amount.textColor,T:Palette(4).secondary))
GetItemQualityColor=oldQuality
F:RefreshFeedTheme()
data.width=300; data.textSize=17; data.growth="Up"
F:LayoutFeed(); F:Animate(.2)
assert(currency.row.progress:GetWidth()==177 and F.feed.header.point[1]=="BOTTOMLEFT")
for _,entry in ipairs(F.entries) do
    local row=entry.row
    assert(row:GetWidth()==300 and row.point[1]=="BOTTOMLEFT" and row.y==row.target)
    assert(row.y+row:GetHeight()<=F.feed:GetHeight())
    assert(row.name:GetWidth()+row.chip:GetWidth()+71<row:GetWidth())
    assert(row.name:GetHeight()+row.detail:GetHeight()+14<=row:GetHeight())
end
local now=TEST.now
assert(F:Receive(cash(500)) and F:Receive(cash(500)))
local r=F.entries[1].row
assert(#F.entries==1 and #F.history==1 and r.entry.quantity==1000 and not F.previewing)
assert(r.icon:IsShown() and r.icon.texture==133784 and not r.progress:IsShown())
r.scripts.OnEnter(r)
TEST.now=now+10; F:Animate(.2)
assert(#F.entries==1 and r.fade==1 and matches(r.fsFlatSkin.background.color,T:Palette().selected))
r.scripts.OnLeave(r); F:Animate(.2)
assert(#F.entries==1 and matches(r.fsFlatSkin.background.color,T:Palette().card))
r.scripts.OnClick(r,"RightButton")
assert(#F.entries==0 and not F.feed:IsShown() and not F.feed.scripts.OnUpdate)
assert(F:Receive(cash(25)) and F.entries[1].row==r and r.fade==0)
TEST.now=now+20; F:Animate(.2)
assert(#F.entries==0 and not F.feed.scripts.OnUpdate)
data.interactive=false; data.visible=3
F:Apply(); F:Preview()
assert(#F.entries==3 and #F.queue==2 and #F.pool==5)
local first=F.entries[1].row
assert(not first:IsMouseEnabled())
F:Dismiss(first.entry); F:Animate(.2)
assert(#F.entries==3 and #F.queue==1 and F.entries[1].row==first)
assert(first.entry.kind=="reputation" and not first.icon:IsShown() and first.progress:IsShown())
assert(first.y==F.headerHeight and F.entries[3].row.y+first:GetHeight()<=F.feed:GetHeight())
TEST.now=now; data.width=360; data.textSize=13; data.growth="Down"; data.interactive=true; data.visible=5
F:Clear(); F:LayoutFeed()
print("PASS: responsive loot, currencies, money, reputation, professions, quality, expiry and row reuse")

-- A visible dungeon list and its detail view share the existing window tick.
-- Queued loot is refreshed when promoted, a new visible card only reads once.
local itemInfo,counts,searches=0,0,0
C_Item={GetItemInfo=function()
    itemInfo=itemInfo+1
    return "Linen",nil,2,nil,nil,nil,nil,nil,nil,132889,13
end,GetItemCount=function() counts=counts+1; return 100 end}
local merge=F.FindMerge
F.FindMerge=function(...) searches=searches+1; return merge(...) end
GetInstanceInfo=function() return "Test dungeon","party",1,"Normal" end
data.prices="None"; data.quality="All"; data.owned=true; data.dungeonRuns=true
F:SettingsChanged()
local function drop(i)
    return {id=i,kind="item",key="item:"..i,link="|Hitem:"..i.."|h[Linen]|h",quantity=1,name="Linen"}
end
for i=1,100 do
    assert(F:Receive(drop(i)))
    F:Dismiss(F.entries[1])
end
assert(itemInfo==100 and counts==100 and searches==100)
F.FindMerge=merge
for i=1,data.visible+1 do assert(F:Receive(drop(i))) end
assert(#F.queue==1)
local queued=F.queue[1]
C_Item.GetItemCount=function() return 101 end
F:Dismiss(F.entries[1])
assert(queued.row and queued.owned==101)
F:Clear()
F:ShowRuns()
local function tick() F.events.scripts.OnUpdate(F.events,1) end
local before=F.rows[1].text
for i=1,8 do F:RecordDrop(drop(1)) end
tick()
assert(F.rows[1].text~=before and F.run.quantity==8 and not F.run.dirty)
F:OnSelect(F.rows[1]); assert(F.runDetail==F.run)
data.prices="Vendor"; F:SettingsChanged()
assert(F.run.estimate==104 and F.run.source=="Vendor")
F:RecordDrop(drop(1)); tick()
assert(F.run.estimate==117 and not F.run.dirty)
local reads=itemInfo
tick(); tick(); assert(itemInfo==reads)
TEST.combat=true; F:RecordDrop(drop(1)); tick()
assert(F.run.dirty and itemInfo==reads)
TEST.combat=false; F:Event("PLAYER_REGEN_ENABLED")
assert(F.run.estimate==130)
data.prices="None"; F:SettingsChanged()
assert(F.run.estimate==0 and F.run.source=="None")
print("PASS: immediate and queued item lookups, visible dungeon drops, combat deferral and price source changes")
