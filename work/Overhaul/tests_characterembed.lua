local center,C,B,W=FS.window,FS.modules.Character,FS.modules.Bags,FS.Workspace
local saved={x=24,y=378,scale=.77}
FS.db.layout.frames.CharacterInfo=saved
local f=C.root
local function checkPage(index)
    assert(center:IsShown() and center.embeddedPage==f and f.fsEmbeddedInConfig)
    assert(C:IsOpen() and C.page==index and C.watching==index)
    -- Secure actions keep their independent parent, even on the center page.
    local anchor,host=f:GetPoint()
    assert(f:GetParent()==UIParent and anchor=="CENTER" and host==UIParent)
    assert(f.fsToolDock.independent and not C.pair and not f.fsCharacterPair)
    assert(f:GetWidth()*f:GetScale()<=center.bodyScroll:GetWidth()+.01)
    assert(f:GetHeight()*f:GetScale()<=center.bodyScroll:GetHeight()+.01)
    assert(FS.db.layout.frames.CharacterInfo==saved and saved.x==24 and saved.y==378 and saved.scale==.77)
end
FS:ShowWorkspacePage("library")
W:OpenTool(W.byID.character)
Drain()
checkPage(1)
local picked
PickupInventoryItem=function(slot) picked=slot end
local chest=C.slots[5]
assert(chest:GetAttribute("type2")=="item" and chest:GetAttribute("target-slot")==5)
chest.scripts.OnReceiveDrag(chest)
assert(picked==5)
C.drag.scripts.OnDragStart(C.drag); C.drag.scripts.OnDragStop(C.drag)
assert(not f.fsDirectDragging)
C_EquipmentSet={GetEquipmentSetIDs=function() return {13} end,GetEquipmentSetInfo=function() return "Dungeons",123,13,true end}
C.sideTabs[2]:Click(); C.rows[1]:Click()
assert(C.equip:IsShown() and C.equip:GetAttribute("equipmentset")=="Dungeons")
C.sideTabs[1]:Click()
for i,b in ipairs(C.tabs) do b:Click(); checkPage(i) end
FS.db.typography.modules.Character={size=36,scale=1}
FS.Typography:Apply()
checkPage(6)
FS.db.typography.modules.Character=nil
FS.Typography:Apply()
f.close:Click()
assert(center:IsShown() and center.workspacePage=="library" and not center.embeddedPage)
assert(not C:IsOpen() and not C.watching and not f.fsEmbeddedInConfig)
print("PASS: secure Character page opens in the library, keeps all six tabs, equipment actions, type scaling and the standalone layout")

C:settingsAction()
checkPage(1)
center.tabs.modules:Click()
assert(not C:IsOpen() and center:IsShown() and not center.embeddedPage)
C:ShowWindow(1)
assert(C:IsOpen() and not center:IsShown() and not f.fsEmbeddedInConfig)
B:ShowWindow(); Drain()
assert(C.pair and f.fsCharacterPair and B.window.fsCharacterPair)
B.window:Hide(); f:Hide()
assert(not C.pair and not f.fsCharacterPair and not B.window.fsCharacterPair)
FS:ShowWorkspacePage("library"); W:OpenTool(W.byID.character)
checkPage(1)
local point,scale=f.SetPoint,f.SetScale
f.SetPoint=function(...) assert(not InCombatLockdown()); return point(...) end
f.SetScale=function(...) assert(not InCombatLockdown()); return scale(...) end
EnterCombat()
assert(not C:IsOpen() and not C.watching)
W:OpenTool(W.byID.character)
assert(not C:IsOpen())
TEST.combat=false
for _,frame in ipairs(TEST.frames) do
    if frame.events.PLAYER_REGEN_ENABLED and frame.scripts.OnEvent then
        frame.scripts.OnEvent(frame,"PLAYER_REGEN_ENABLED")
    end
end
Drain()
assert(not f.fsEmbeddedInConfig and not C:IsOpen() and center.embeddedPage~=f)
FS:ShowWorkspacePage("library"); W:OpenTool(W.byID.character)
checkPage(1)
center:Hide()
assert(not C:IsOpen() and not f.fsEmbeddedInConfig)
print("PASS: Character navigation, combat release, reopen and normal standalone bag pairing stay independent")
