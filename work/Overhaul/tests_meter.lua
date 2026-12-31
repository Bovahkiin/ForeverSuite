local S,T,C=FS.Style,FS.Themes,FS.modules.Combat
local function matches(a,b) return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local function makeRow(parent,atlas)
    local f=CreateFrame("Button",nil,parent)
    f.Icon=CreateFrame("Frame",nil,f)
    f.Icon.Icon=f.Icon:CreateTexture()
    f.Icon.Icon:SetTexture(111111)
    local b=CreateFrame("StatusBar",nil,f)
    f.StatusBar=b
    b:SetStatusBarColor(.42,.82,.59)
    local art=b:CreateTexture()
    if atlas then art:SetAtlas("native") else art:SetTexture(1234) end
    art:SetTexCoord(.07,.93,.1,.9)
    b.GetStatusBarTexture=function() return art end
    b.GetValue=function() error("numeric combat value read") end
    b.Background=b:CreateTexture(); b.Background:SetAlpha(.57)
    b.BackgroundEdge=b:CreateTexture(); b.BackgroundEdge:SetAlpha(.36)
    b.Name=b:CreateFontString(); b.Name:SetFont("original",13,"")
    b.Value=b:CreateFontString(); b.Value:SetFont("native",12,"")
    b.Name.GetText=function() error("combat name read") end
    b.Value.GetText=function() error("combat total read") end
    return f
end
local hits,setups=0,0
local function session()
    local f=CreateFrame("Frame",nil,UIParent)
    f:SetSize(400,200)
    f.Header=f:CreateTexture(); f.Header:SetAlpha(.85)
    f.SessionTimer=f:CreateFontString(); f.SessionTimer:SetText("00:42")
    f.MinimizeContainer=CreateFrame("Frame",nil,f)
    local container=f.MinimizeContainer
    container.ScrollBox=CreateFrame("Frame",nil,container)
    container.LocalPlayerEntry=makeRow(container,true)
    container.SourceWindow=CreateFrame("Frame",nil,container)
    container.SourceWindow.CloseButton=CreateFrame("Button",nil,container.SourceWindow)
    for _,key in ipairs({"DamageMeterTypeDropdown","SettingsDropdown","MinimizeButton","SessionDropdown"}) do
        f[key]=CreateFrame("Button",nil,f)
        f[key].art=f[key]:CreateTexture()
        f[key]:SetScript("OnClick",function() hits=hits+1 end)
    end
    f.DamageMeterTypeDropdown.TypeName=f.DamageMeterTypeDropdown:CreateFontString()
    f.SessionDropdown.SessionName=f.SessionDropdown:CreateFontString()
    function f:SetupEntry() setups=setups+1 end
    function f:SetMinimized(value) self.minimized=value; self.MinimizeContainer:SetShown(not value) end
    function f:IsMinimized() return self.minimized or false end
    return f
end
local first,second=session(),session()
DamageMeterSessionWindow1,DamageMeterSessionWindow2=first,second
DamageMeter=CreateFrame("Frame",nil,UIParent)
DamageMeter.windowDataList={1,2}
function DamageMeter:ForEachSessionWindow(cb) cb(first); cb(second) end
local body=first.MinimizeContainer
local player=body.LocalPlayerEntry.StatusBar
local ally=makeRow(body.ScrollBox).StatusBar
local spell=makeRow(body.SourceWindow).StatusBar
local blocked=makeRow(body.ScrollBox); blocked.IsForbidden=function() return true end
S:Meter()
assert(S.meterActive and first.Header.alpha==0 and second.Header.alpha==0)
assert(FS.Layout.targets["DamageMeter:2"].frame==second)
assert(player:GetStatusBarTexture().texture==FS.HUD.eclipseBar)
assert(ally:GetStatusBarTexture().texture==FS.HUD.eclipseBar and spell:GetStatusBarTexture().texture==FS.HUD.eclipseBar)
assert(blocked.StatusBar:GetStatusBarTexture().texture==1234)
assert(ally.Name:GetFont()==FS.font and ally.Value:GetFont()==FS.boldFont)
assert(ally.Background.alpha==0 and player.BackgroundEdge.alpha==0)
local allocated=#TEST.childrenByParent[ally]
local originalHook=first.SetupEntry
local glyph
for _,r in ipairs({first.MinimizeButton:GetRegions()}) do
    if r.texture and tostring(r.texture):find("Minus.png",1,true) then glyph=r end
end
first:SetMinimized(true); assert(glyph and glyph.texture:find("Plus.png",1,true))
first:SetMinimized(false); assert(glyph.texture:find("Minus.png",1,true))
local function verify(p)
    assert(matches(first.SessionTimer.textColor,p.secondary))
    assert(matches(first.SessionDropdown.SessionName.textColor,p.accent))
    assert(matches(player.Value.textColor,p.secondary))
    assert(matches(ally.barColor,{.42,.82,.59}))
    assert(#TEST.childrenByParent[ally]==allocated and first.SetupEntry==originalHook)
    Click(first.SessionDropdown); Click(first.MinimizeButton); Click(first.SettingsDropdown); Click(first.DamageMeterTypeDropdown)
end
for _,theme in ipairs({"Legacy",unpack(T.names)}) do assert(T:Set(theme)); verify(T:Palette()) end
local spec=FS.Community.catalog[1]; assert(T:Set(spec.base,spec)); verify(T:Palette())
assert(hits==24)
local fresh=makeRow(body.ScrollBox); local protected=makeRow(body.ScrollBox)
protected.IsProtected=function() return true end
TEST.combat=true
first:SetupEntry(fresh); first:SetupEntry(protected)
assert(setups==2 and fresh.StatusBar:GetStatusBarTexture().texture==FS.HUD.eclipseBar)
assert(protected.StatusBar:GetStatusBarTexture().texture==1234 and S.meterPending)
TEST.combat=false; S.events.scripts.OnEvent(S.events,"PLAYER_REGEN_ENABLED")
assert(protected.StatusBar:GetStatusBarTexture().texture==FS.HUD.eclipseBar)
local saved=FS.db.combat.enabled
FS.db.combat.enabled=false; C:SettingsChanged()
assert(not S.meterActive and first.Header.alpha==.85)
assert(ally.Background.alpha==.57 and player.BackgroundEdge.alpha==.36)
assert(ally.Name:GetFont()=="original" and ally.Value:GetFont()=="native")
assert(ally:GetStatusBarTexture().texture==1234 and ally:GetStatusBarTexture().coords[1]==.07)
assert(player:GetStatusBarTexture().atlas=="native" and first.MinimizeButton.art.alpha==1)
local other=makeRow(body.ScrollBox)
first:SetupEntry(other); assert(other.StatusBar:GetStatusBarTexture().texture==1234)
FS.db.combat.enabled=saved; C:SettingsChanged()
assert(S.meterActive and other.StatusBar:GetStatusBarTexture().texture==FS.HUD.eclipseBar)
assert(#TEST.childrenByParent[ally]==allocated)
print("PASS: native sessions, drilldown, new and protected rows, readable color, button actions, restore and reuse")
C.people={a={name="Mira",damage=621,healing=244,deaths=0,interrupts=0,dispels=0},
    b={name="Aren",damage=312,healing=28,deaths=0,interrupts=0,dispels=0}}
C:ShowWindow(false)
local top=C.window.cells[1]
assert(top.fsMeterFill and top.fsMeterFill:IsShown() and top:GetText():find("Mira"))
assert(C.window.cells[2].fsMeterFill:GetWidth()<top.fsMeterFill:GetWidth())
assert(top.fsEclipseValue:IsShown() and top.row.text:find("Damage"))
C.window.search:SetText("Aren"); C:Render(); assert(top:GetText():find("Aren") and top.row.meterRank==2)
C:SetHistoryView(true); C:Refresh(); assert(not top.fsMeterFill:IsShown())
print("PASS: combat report bars, filtering by name and history view")
local layout=FS.LayoutPresets:CreatePreview(UIParent)
local frames=layout.parts
for i=1,4 do
    FS.LayoutPresets:Preview(layout,"Minimal",i)
    assert(frames.Minimap.frame.visual.art.mapSample.palette==T:Palette(i))
    assert(frames.Clock.frame.visual.art.mapClock)
    assert(frames.BuffReminder.frame.visual.art.palette==T:Palette(i))
    assert(frames.ChatFrame1.frame.visual.art.palette==T:Palette(i))
    assert(frames.DamageMeterSessionWindow1.frame.visual.art.palette==T:Palette(i))
end
print("PASS: map, clock, chat, missing buff and meter previews follow previewed themes")

-- Both report paths must rank before truncating, and apply the player
-- filter before cutting the list even when the player is last.
C:SetHistoryView(false)
local data=C:Data()
data.maxEntries=10; data.showRates=true; data.selfOnly=false
local sources={}
C:Reset()
for i=1,40 do
    local name="Player"..i
    C.people[name]={name=name,damage=i*10,healing=41-i,deaths=0,interrupts=0,dispels=0}
    sources[i]={name=name,sourceGUID=name,totalAmount=i*10,amountPerSecond=i}
end
local oldNumber,oldGUID=FS.HUD.Number,UnitGUID
local formats=0
FS.HUD.Number=function(...) formats=formats+1; return oldNumber(...) end
UnitGUID=function() return "Player1" end
local function check(native)
    data.selfOnly=false; data.metric="DamageDone"; formats=0
    C:Build()
    assert(#C.rows==10 and formats==20)
    for i,entry in ipairs(C.rows) do
        assert(entry.meterRank==i and entry.id=="Player"..(41-i) and entry.text:find(entry.id,1,true))
        assert((entry.amount or entry.damage)==(41-i)*10)
    end
    data.selfOnly=true; C:Build()
    assert(#C.rows==1 and C.rows[1].id=="Player1" and C.rows[1].meterRank==1)
    if not native then
        data.selfOnly=false; data.metric="HealingDone"; C:Build()
        assert(#C.rows==10 and C.rows[1].id=="Player1" and C.rows[1].damage==40)
    end
end
check(false)
local oldAPI,oldEnum,oldSecret=C_DamageMeter,Enum,issecretvalue
Enum={DamageMeterType={DamageDone=1},DamageMeterSessionType={Current=1}}
local report={combatSources=sources}
C_DamageMeter={GetCombatSessionFromType=function() return report end}
local secret={}
issecretvalue=function(v) return v==secret end
sources[41]={name="Hidden",totalAmount=secret}
sources[42]={name=secret,totalAmount=999999}
check(true)
assert(sources[1].sourceGUID=="Player1" and not sources[1].meterRank and not sources[40].text)
report=secret; C:Build(); assert(#C.rows==0)
FS.HUD.Number,UnitGUID=oldNumber,oldGUID
C_DamageMeter,Enum,issecretvalue=oldAPI,oldEnum,oldSecret
print("PASS: legacy and native meter ranking, limited formatting, private results, player filter and source preservation")

-- Combat-log clients must keep Current separate from Overall, even without
-- saved history. Time spent waiting for the next pull is not active combat.
C:Reset()
data.metric="DamageDone"; data.session="Current"; data.report=true; data.historyLimit=0
data.selfOnly=false
UnitGUID=function() return "player" end
local function hit(amount)
    C:Record(nil,"SWING_DAMAGE",nil,"player","Tester",1,nil,nil,nil,nil,nil,amount)
end
local function checkPull(total,rate)
    C:Build()
    assert(#C.rows==1 and C.rows[1].damage==total and C.rows[1].meterRate==rate)
end
TEST.now=100; C:Event("PLAYER_REGEN_DISABLED"); hit(100)
TEST.now=110; C:Event("PLAYER_REGEN_ENABLED"); checkPull(100,10)
TEST.now=200; C:Event("PLAYER_REGEN_DISABLED"); hit(200)
TEST.now=205; checkPull(200,40)
data.session="Overall"; checkPull(300,20)
TEST.now=210; C:Event("PLAYER_REGEN_ENABLED")
TEST.now=290; checkPull(300,15)
data.session="Current"; checkPull(200,20)
C:Reset(); C:Build(); assert(#C.rows==0)
UnitGUID=oldGUID
print("PASS: separate current and overall combat reports, active durations and reset without saved history")
