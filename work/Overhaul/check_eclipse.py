"""Exercise stable window controls, settings, and the menu / minimap in Lua 5.1."""
from check_package import load_package
import build
import struct
import json
import re

base = build.STAGE / "ForeverSuite"
icons = base / "Assets/Eclipse/Icons"
models = json.loads((build.HERE / "Relics/relics.json").read_text(encoding="utf-8"))["names"]
assert len(set(models)) == 72
assert len({(icons / (key+".png")).read_bytes() for key in models}) == len(models)
assert {f.stem for f in icons.glob("*.png")} == set(models) | {"Icon","Dot","Switch"}
for icon in ["Tracking", "Calendar", "Addons", "ChatDots", "Users", "Speaker", "Minus",
             "Chevron", "Sliders", "Close", "Check", "Switch", "Dot", "Icon"]:
    assert (icons / (icon + ".png")).is_file(), icon
for path in icons.glob("*.png"):
    raw=path.read_bytes()
    assert raw[:8]==b'\x89PNG\r\n\x1a\n'
    w,h,depth,kind=struct.unpack(">IIBB",raw[16:26])
    assert w>0 and h>0 and not (w&(w-1) or h&(h-1)) and depth==8 and kind==6, path
atlas=(base / "Assets/Menu/FantasyAtlas.png").read_bytes()
assert struct.unpack(">II",atlas[16:24])==(1024,512)
for path in base.rglob("*.lua"):
    content=path.read_text(encoding="utf-8")
    assert not re.search(r'"(?:UIPanelButtonTemplate|UICheckButtonTemplate|UIPanelCloseButton)"', content), path
print("PASS: fixed-size RGBA icons and no default Blizzard button templates in the suite")

for test in (r"""
local A=FS.modules.ActionBars
local host=CreateFrame('Frame',nil,UIParent)
local definitions={
 {"Character",0},{"Profession",1},{"Spellbook",2},{"Talent",3},{"Achievement",4},{"QuestLog",5},
 {"Guild",6},{"Socials",7},{"LFD",8},{"PvP",9},{"Collections",10},{"EJ",11},{"WorldMap",12},
 {"Store",13},{"MainMenu",14},{"Help",15},{"Legacy",16},{"Housing",17}
}
local clicks=0
for _,spec in ipairs(definitions) do
    local name=spec[1].."MicroButton"
    local native=CreateFrame("Button",name,host); _G[name]=native
    native:SetSize(25,40); native:SetScript("OnClick",function() clicks=clicks+1 end)
    spec[3]=native
end
FS.client.isForever=false
FS.db.extras.nativeWindows=false
FS:SetModuleEnabled("Character",false)
FS.db.actionBars.menu=true; A:SettingsChanged()
assert(FS.menuAtlas:find(FS.name.."\\Assets\\Menu\\FantasyAtlas.png",1,true))
local themes={"Legacy",unpack(FS.Themes.names)}
for row,name in ipairs(themes) do
    assert(FS.Themes:Set(name))
    for _,spec in ipairs(definitions) do
        local saved=assert(A.menuButtons[spec[3]],spec[1])
        local icon=saved.icon
        assert(saved.proxy==spec[3] and icon.texture==FS.menuAtlas)
        local uv=icon.coords
        assert(uv[1]==(spec[2]*36+.5)/1024 and uv[2]==(spec[2]*36+35.5)/1024)
        assert(uv[3]==((row-1)*72+.5)/512 and uv[4]==((row-1)*72+35.5)/512)
        saved.proxy:Click()
    end
end
assert(clicks==18*5)
FS.db.extras.nativeWindows=true
FS:SetModuleEnabled("Character",true)
FS.client.isForever=true; A:ApplyMenu()
assert(CharacterMicroButton:GetAlpha()==0 and not CharacterMicroButton:IsMouseEnabled())
assert(A.characterButton:IsShown() and A.characterButton.icon.texture==FS.menuAtlas)
A.characterButton:Click()
assert(FS.modules.Character:IsOpen() and FS.modules.Character.page==1 and clicks==90)
A.characterButton:Click(); assert(not FS.modules.Character:IsOpen())
assert(HousingMicroButton:GetAlpha()==0 and EJMicroButton:GetAlpha()==0)
assert(LegacyMicroButton:GetAlpha()==1 and AchievementMicroButton:GetAlpha()==0)
FS.db.actionBars.menu=false; A:ApplyMenu()
assert(not A.characterButton:IsShown())
for _,spec in ipairs(definitions) do assert(spec[3]:GetParent()==host and spec[3]:GetAlpha()==1) end
FS.db.actionBars.menu=true; A:ApplyMenu()
print("PASS: module menu icons in 5 palettes, 18 native actions and Forever-specific choices")
""", r"""
local S=FS.Style
local b=CreateFrame("Button",nil,Minimap)
MinimapCluster=MinimapCluster or {}; MinimapCluster.Tracking={Button=b}
GameTimeFrame=CreateFrame("Button",nil,Minimap)
AddonCompartmentFrame=CreateFrame("Button",nil,Minimap)
local controls={[b]="Tracking",[GameTimeFrame]="Calendar",[AddonCompartmentFrame]="Addons"}
S:MinimapHeaderControls(true)
for key,name in pairs(controls) do
    local entry=assert(S.headerButtons[key],name)
    assert(entry.icon.texture.texture:find(name..".png",1,true))
end
local chatNames={QuickJoinToastButton="Users",ChatFrameChannelButton="Speaker",ChatFrameMenuButton="ChatDots"}
for name in pairs(chatNames) do _G[name]=CreateFrame("Button",name,UIParent) end
S:ChatButtons(true,FS.Themes:Palette().border,.83)
for key,name in pairs(chatNames) do
    assert(S.chatButtons[_G[key]].icon.texture.texture:find(name..".png",1,true))
end
local host=CreateFrame("Frame",nil,UIParent)
for key,id in pairs({X="Close",v="Chevron",["..."]="Sliders",R="Reset",["+"]="Plus",["-"]="Minus",["?"]="Help"}) do
    local control=CreateFrame("Button",nil,host)
    FS.NativeWindows:Control(control,true,key)
    local glyph=FS.NativeWindows.controls[control].glyph
    assert(glyph.texture:find(id..".png",1,true))
    FS.NativeWindows:Control(control,false,key)
    assert(not glyph:IsShown())
end
local count=#TEST.frames
for i=1,10 do S:MinimapHeaderControls(true); S:ChatButtons(true,FS.Themes:Palette().border,.8) end
assert(count==#TEST.frames)
S:MinimapHeaderControls(false); S:ChatButtons(false,FS.Themes:Palette().border,.8)
for key in pairs(controls) do assert(not S.headerButtons[key].icon:IsShown()) end
print("PASS: minimap, chat, native context icons, restoration, and reuse")
""", r"""
local f=FS.window
local panels,buttons,inputs,checks,switched=0,0,0,0,0
local failures={}
for _,key in ipairs(f.moduleOrder) do
    FS:ShowWorkspacePage("modules")
    FS:ConfigureModule(key)
    local p=assert(f.embeddedPage,key)
    assert(p:IsShown() and p:GetParent()==f.bodyContent and p:GetWidth()<=900)
    local back=assert(p.back or (p.fsForm and p.fsForm.back))
    for _,c in ipairs({p:GetChildren()}) do
        if c:IsShown() then
            local kind=c:GetObjectType()
            if kind=="Button" then
                buttons=buttons+1
                if not c.fsEclipseButton then failures[#failures+1]=key.."/"..tostring(c:GetText()) end
                if c.fsEclipseSwitch then
                    assert(c.fsEclipseTrack:IsShown() and c.fsEclipseDot:IsShown())
                    assert(c.fsEclipseTrack.layer=="ARTWORK" and c.fsEclipseDot.layer=="OVERLAY")
                    assert(c.fsEclipseDot.point[4]==(c.fsEclipseOn and 18 or 3))
                    switched=switched+1
                end
            elseif kind=="EditBox" then
                inputs=inputs+1; assert(c.fsEclipseRole=="input",key)
            elseif kind=="CheckButton" then
                checks=checks+1; assert(c.fsCheckTrack,key)
            end
        end
    end
    panels=panels+1
    back:Click()
    assert(not f.embeddedPage and f.section=="modules",key)
end
assert(#failures==0,table.concat(failures,", "))
assert(panels==26)
print("PASS: "..panels.." module forms, "..buttons.." buttons and "..switched.." visible switches")
local box=FS.Widgets:Checkbox(f,0,function() end)
assert(box.fsCheckTrack.layer=="ARTWORK" and box.fsCheckDot.layer=="OVERLAY")
box:SetChecked(true);assert(box.fsCheckDot.point[4]==18)
box:SetChecked(false);assert(box.fsCheckDot.point[4]==3)
local testButton=FS.HUD:Button(f,"Switch test",0,0,320,function() end)
local e=FS.Eclipse
e:Toggle(testButton,true)
local track,dot=testButton.fsEclipseTrack,testButton.fsEclipseDot
local count=#TEST.frames
for _,value in ipairs({false,true,false,true}) do
    e:Toggle(testButton,value)
    assert(dot.point[2]==track and dot.point[4]==(value and 18 or 3))
    assert(dot.layer=="OVERLAY" and dot.sublevel>0 and track.layer=="ARTWORK")
    assert(math.abs(dot.color[1]-track.color[1])>.3 and #TEST.frames==count)
end
e:Value(testButton,"100%"); assert(not dot:IsShown() and not track:IsShown())
e:Toggle(testButton,false); assert(dot:IsShown() and track:IsShown())
e:Toggle(testButton,nil); assert(not dot:IsShown() and not track:IsShown())
print("PASS: layered switch thumbs, contrasting states and pooled controls")
FS:ShowDiagnostics(); assert(FS.diagWindow:IsShown() and FS.diagWindow.scroll.fsBar)
FS.diagWindow.close:Click()
FS.Compatibility:Show("waypoints")
assert(FS.Compatibility.window.nav.fsEclipseSelected)
FS.Compatibility:Show("nameplates")
assert(FS.Compatibility.window.plates.fsEclipseSelected)
FS:ClearEmbedded(true)
FS.Extensions:ShowAlertPopup("Raid","Test")
assert(FS.Extensions.alertPopup.alertIcon:IsShown())
FS.AFK:Create(); FS.AFK:Layout()
assert(FS.AFK.frame.clock:GetFont()==FS.displayFont)
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}, " | "))
print("PASS: settings navigation, checkboxes, diagnostics, addon choices, popups and AFK")

"""):
    lua = load_package()
    lua.execute("ResetTest(); local FS=ForeverSuite; FS:ShowConfig()\n"+test)
