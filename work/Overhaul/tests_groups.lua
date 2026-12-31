local U,L,T=FS.modules.UnitFrames,FS.Layout,FS.Themes
local raid,count,selected=false,5,"party2"
function IsInRaid() return raid end
function GetNumGroupMembers() return count end
function UnitInRaid(unit) return unit=="target" and raid and selected or nil end
function UnitIsUnit(a,b) return a=="target" and b==selected end
local roles={"TANK","HEALER","DAMAGER","NONE"}
function UnitGroupRolesAssigned(unit)
    return roles[tonumber(unit:match("(%d+)$"))] or "DAMAGER"
end
local function matches(a,b) return a and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local function event(key,unit) U.events.scripts.OnEvent(U.events,key,unit) end
for i=1,40 do
    local u={name="Ally "..i,player=true,class="MAGE",health=815,maxHealth=1000,power=700,maxPower=1000}
    TEST.units["raid"..i]=u
    if i<=4 then TEST.units["party"..i]=u end
end
local db=FS.db.unitFrames
db.showParty=true; db.showRaid=true; db.autoRaidSize=true; db.dispelMarkers=true
U:SettingsChanged()
local first,second,third=U.frames.party1,U.frames.party2,U.frames.party3
assert(first.groupRoleArt=="Shield" and second.groupRoleArt=="Plus" and third.groupRoleArt=="Sword")
assert(U.groupTarget==second and matches(second.groupHeader.color,T:Palette().selected))
assert(not U.frames.party4.roleIcon:IsShown())
assert(first.dispelMarker and first.dispelMarker:GetHeight()==first.health:GetHeight())
assert(U.groups.party:GetWidth()==180 and U.groups.party:GetHeight()==256)
local roleX=first.name.point[4]
roles[1]="NONE"; event("PLAYER_ROLES_ASSIGNED")
assert(not first.roleIcon:IsShown() and first.name.point[4]<roleX)
roles[1]="TANK"; event("PLAYER_ROLES_ASSIGNED")
for _,kind in ipairs({"party","raid"}) do
    local g=U.groupLayouts[kind]
    for i=1,kind=="raid" and 40 or 4 do
        local id=kind..i
        local f=U.frames[id]
        assert(f.watched and f:GetAttribute("unit")==id and f:GetAttribute("type1")=="target" and f:GetAttribute("type2")=="togglemenu")
        assert(f.point[4]+f:GetWidth()<=U.groups[kind]:GetWidth())
        assert(f:GetHeight()+(f.cast and f.cast:GetHeight() or 0)<=g.step)
        assert(f.name.point[4]+f.name:GetWidth()<f.percent.point[4])
        assert(-f.power.point[5]+f.power:GetHeight()<f:GetHeight())
        assert(f.value.point[4]+f.value:GetWidth()<=f.health:GetWidth())
        assert(not f.cast or f.cast.label.point[4]+f.cast.label:GetWidth()<f.cast.time.point[4])
        assert(not f.raid or (not f.cast and not f.powerValue:IsShown()))
    end
end
local oldHeader,oldRole=first.groupHeader,first.roleIcon
for _,theme in ipairs({"Legacy",unpack(T.names)}) do
    assert(T:Set(theme))
    local p=T:Palette()
    assert(matches(first.groupStripe.color,p.accent) and matches(first.groupHeader.color,p.card))
    assert(matches(second.groupHeader.color,p.selected) and matches(second.roleIcon.color,p.secondary))
    assert(matches(first.cast.barColor,p.accent) and matches(U.frames.raid37.groupStripe.color,p.accent))
end
local spec=FS.Community.catalog[1]
assert(T:Set(spec.base,spec))
assert(matches(first.groupStripe.color,T:Palette().accent))
assert(first.roleIcon==oldRole and first.groupHeader==oldHeader)
raid=true
for _,n in ipairs({10,11,20,21,40}) do
    count=n; selected=n; event("GROUP_ROSTER_UPDATE")
    local slots=n<=10 and 10 or n<=20 and 20 or 40
    assert(U.groups.raid:GetHeight()==slots/5*34 and U.groupTarget==U.frames["raid"..n])
end
TEST.combat=true
selected=31; event("PLAYER_TARGET_CHANGED")
assert(U.groupTarget==U.frames.raid31 and matches(U.frames.raid31.groupHeader.color,T:Palette().selected))
count=10; event("GROUP_ROSTER_UPDATE")
assert(U.pending and U.groups.raid:GetHeight()==272)
assert(not T:Refresh() and T.pending)
for i=1,40 do
    local id="raid"..i
    TEST.units[id].health=40+i
    event("UNIT_HEALTH",id); event("UNIT_POWER_UPDATE",id)
    assert(U.frames[id].health.value==40+i)
end
TEST.combat=false; event("PLAYER_REGEN_ENABLED")
T.events.scripts.OnEvent(T.events,"PLAYER_REGEN_ENABLED")
assert(not T.pending and not U.pending and U.groups.raid:GetHeight()==68)
assert(first.groupHeader==oldHeader and first.roleIcon==oldRole)
print("PASS: 44 secure group slots, roles, 10/20/40 sizing, combat, selection and theme updates")
local I=FS.Installer
I:Create(); I:Draft(); I.window:Show(); I.step=4; I.draft.theme=T.names[3]; I:Refresh()
local preview=I.window.preview
assert(matches(preview.player.rail.color,T:Palette(3).accent))
assert(matches(preview.nameplate.symbol.color,T:Palette(3).secondary))
assert(preview.tiles[1].styleTexture:IsShown())
I.step=2; I.draft.style="Compact dock"; I:Refresh()
local layout=I.window.layoutPreview
assert(layout.parts["UnitGroup:raid"].width==552 and layout.parts["UnitGroup:party"].height==256)
assert(layout.parts.MainActionBar.frame.visual.tiles[1].fsTileStyle=="Compact dock")
assert(matches(layout.parts["Unit:player"].frame.visual.art.rail.color,T:Palette(3).accent))
I.window:Hide()
L:Start()
local art
for _,n in ipairs({10,20,40,10}) do
    L.previewCount=n; L:SetStudioMode("raid"); L:UpdateStudio()
    local sample=L.overlay.samples["UnitGroup:raid"]
    assert(sample and sample.art and (not art or sample.art==art))
    art=sample.art
    assert(#art.cells==40 and art.cells[n].label:IsShown() and art.cells[40].label:IsShown()==(n==40))
    assert(art:GetHeight()==n/5*34)
end
L:SetStudioMode("party"); L:UpdateStudio()
assert(#L.overlay.samples["UnitGroup:party"].art.cells==4)
assert(T:Set(T.names[2]))
assert(matches(L.overlay.samples["UnitGroup:party"].art.cells[1].role.color,T:Palette().accent))
L:Stop()
print("PASS: installation previews, layout presets and reusable Layout Studio samples")
local glyph=UIParent:CreateTexture()
FS:SetMenuIcon(glyph,"Character")
assert(T:Set(spec.base,spec))
assert(matches(glyph.color,T:Palette().accent))
assert(glyph.coords[3]==(360+.5)/512)
local other=FS.Community.catalog[2]
assert(T:Set(other.base,other))
assert(matches(glyph.color,T:Palette().accent))
assert(T:Set(T.names[2]))
assert(matches(glyph.color,{1,1,1}) and glyph.coords[3]==(144+.5)/512)
local settings={appearance={theme=spec.base,community=spec},actionBars={style="Floating"}}
assert(FS.LayoutPresets:PreviewSettings(layout,settings))
assert(matches(layout.parts["Unit:player"].frame.visual.art.rail.color,FS.Community:Palette(spec).accent))
assert(layout.parts.MainActionBar.frame.visual.tiles[1].fsTileStyle=="Floating")
FS:ShowConfig(); FS:ConfigureModule("ActionBars")
local styleButton=FS.modules.ActionBars.settings.barStyle
assert(styleButton:IsShown())
local original=FS.db.actionBars.style
for i=1,4 do
    local prev=FS.db.actionBars.style
    Click(styleButton)
    assert(FS.db.actionBars.style~=prev and FS.db.appearance.theme==T.names[2])
end
assert(FS.db.actionBars.style==original)
print("PASS: community menu glyphs, imported palette preview, independent bar style selection")
local base={width=1920,height=1080}
local frames={["Unit:player"]={x=0,y=680,scale=1},["Unit:pet"]={x=0,y=609,scale=1}}
for _,size in ipairs({{1024,600},{1366,768},{1920,1080},{3440,1440}}) do
    local w,h=unpack(size)
    UIParent:SetSize(w,h)
    local fit=L:FitLayout({viewport=base,frames=frames},w,h)
    local player,pet=fit["Unit:player"],fit["Unit:pet"]
    assert(player.y-(33+U.castHeight)*player.scale>=pet.y+33*pet.scale-.01)
    local links={["Unit:pet"]={anchor="Unit:player",gap=4}}
    local linked=L:FitLayout({viewport=base,frames=frames,links=links},w,h)
    player,pet=linked["Unit:player"],linked["Unit:pet"]
    assert(math.abs(player.y-(33+U.castHeight)*player.scale-(pet.y+33*pet.scale)-4)<.01)
    assert(frames["Unit:pet"].y==609 and frames["Unit:player"].y==680)
end
print("PASS: linked and fitted cast clearance across four viewport sizes")

-- Repeated roster changes and target polling should leave unchanged bars alone.
raid,count,selected=false,5,"party1"
db=FS.db.unitFrames
db.showParty=true; db.showRaid=true; db.showPet=false; db.showFocus=false; db.showTargetTarget=true
local ally={name="Old",player=true,class="MAGE",health=75,maxHealth=100,power=20,maxPower=50}
TEST.units.party1=ally; TEST.units.targettarget=ally
TEST.units.focus=ally; TEST.units.pet=ally
U:SettingsChanged()
local oldExists,oldSecret=UnitExists,issecretvalue
local probes,writes,hidden=0,0,0
UnitExists=function(unit)
    if unit:match("^raid") then probes=probes+1 end
    if unit=="pet" or unit=="focus" then hidden=hidden+1 end
    return oldExists(unit)
end
local tot=U.frames.targettarget
for _,f in ipairs({first,tot}) do
    for _,bar in ipairs({f.health,f.power}) do
        local old=bar.SetValue
        bar.SetValue=function(...) writes=writes+1; return old(...) end
    end
end
TEST.combat=true
for i=1,10 do
    event("GROUP_ROSTER_UPDATE"); event("PLAYER_ROLES_ASSIGNED")
    event("PLAYER_FOCUS_CHANGED"); event("UNIT_PET","player"); event("PET_UI_UPDATE")
    event("UNIT_FLAGS","party1")
    U.totTicker.scripts.OnUpdate(U.totTicker,.25)
end
assert(probes==0 and hidden==0 and writes==0)
ally.name="New"; roles[1]="HEALER"; event("GROUP_ROSTER_UPDATE"); event("UNIT_TARGET","target")
assert(first.name:GetText()=="New" and tot.name:GetText()=="New" and first.groupRoleArt=="Plus" and writes==0)
ally.health=45; ally.power=30; event("GROUP_ROSTER_UPDATE"); event("UNIT_TARGET","target")
assert(first.health.value==45 and tot.power.value==30 and writes==4)
local secret={}
issecretvalue=function(value) return value==secret end
ally.health=secret; event("GROUP_ROSTER_UPDATE"); assert(not first.lastHealth)
ally.health=45; event("GROUP_ROSTER_UPDATE"); assert(first.health.value==45 and writes==6)
TEST.units.party1=nil; event("GROUP_ROSTER_UPDATE"); assert(not first.unitReady)
TEST.units.party1=ally; event("GROUP_ROSTER_UPDATE"); assert(first.unitReady and writes==8)
raid,count=true,40; event("GROUP_ROSTER_UPDATE")
assert(not first.unitReady and probes==40)
raid,count=false,5; event("GROUP_ROSTER_UPDATE")
assert(first.unitReady and writes==10)
IsInRaid=nil; event("GROUP_ROSTER_UPDATE"); assert(probes==80)
TEST.combat=false; UnitExists,issecretvalue=oldExists,oldSecret
print("PASS: unchanged roster and target bars, hidden groups, disabled pet and focus, recycled and restricted slots")
