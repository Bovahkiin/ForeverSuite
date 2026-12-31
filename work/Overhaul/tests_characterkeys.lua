local C=FS.modules.Character
local keys={TOGGLECHARACTER0={"C","SHIFT-C"},TOGGLECHARACTER2={"U"},TOGGLECHARACTER4={"Y"},TOGGLECURRENCY={"CTRL-K"}}
local overrides,writes,clears={},0,0
local function event(name)
    assert(C.events.events[name],name)
    C.events:GetScript("OnEvent")(C.events,name)
end
function GetBindingKey(command) return unpack(keys[command] or {}) end
-- WoW can emit UPDATE_BINDINGS while the owner is still changing its overrides.
function SetOverrideBindingClick(owner,priority,key,name,mouse)
    writes=writes+1
    assert(not TEST.combat and owner==C.bindingOwner and not priority and mouse=="LeftButton")
    overrides[key]=assert(_G[name],name)
    event("UPDATE_BINDINGS")
end
function ClearOverrideBindings(owner)
    clears=clears+1
    assert(not TEST.combat and owner==C.bindingOwner)
    overrides={}
    event("UPDATE_BINDINGS")
end

local function expect(index)
    assert(not CharacterFrame:IsShown(),"Unexpected native character panel")
    if index then
        assert(C:IsOpen() and C.page==index,"Expected character tab "..index)
    else
        assert(not C:IsOpen(),"Expected the character window to close")
    end
end
local function press(key,index)
    local button=assert(overrides[key],key)
    local click=button:GetScript("OnClick")
    click(button,"LeftButton",true)
    click(button,"LeftButton",false)
    expect(index)
end

local nativeShows=0
CharacterFrame=CreateFrame("Frame",nil,UIParent)
CharacterFrame:Hide()
CharacterFrame:SetScript("OnShow",function() nativeShows=nativeShows+1 end)
CharacterFrame.IsForbidden=function(self) return self.forbidden end
for _,page in ipairs(C.pages) do _G[page.frame]=CreateFrame("Frame",page.frame,CharacterFrame) end
function HideUIPanel(frame) frame:Hide() end
function ToggleCharacter(name)
    CharacterFrame.activeSubframe=name
    CharacterFrame:Show()
end

FS:SetModuleEnabled("Character",false)
C:InstallHooks()
C:InstallHooks()
event("UPDATE_BINDINGS")
ToggleCharacter("PaperDollFrame"); Drain()
assert(CharacterFrame:IsShown() and not C:IsOpen() and writes==0)
CharacterFrame:Hide()
FS:SetModuleEnabled("Character",true)
event("UPDATE_BINDINGS")
assert(writes==5 and clears==0)
local original=overrides.C
press("C",1)
press("SHIFT-C")
press("U",2)
press("Y",4)
press("CTRL-K",5)
press("CTRL-K")
assert(nativeShows==1,"Key presses must bypass the native panel")

keys.TOGGLECHARACTER0={"ALT-C"}
TEST.combat=true
event("UPDATE_BINDINGS")
press("C")
ToggleCharacter("TokenFrame"); Drain()
assert(CharacterFrame:IsShown() and not C:IsOpen() and clears==0 and writes==5)
CharacterFrame:Hide()
TEST.combat=false
event("PLAYER_REGEN_ENABLED")
event("UPDATE_BINDINGS")
assert(clears==1 and writes==9 and not overrides.C and not overrides["SHIFT-C"])
assert(overrides["ALT-C"]==original)
press("ALT-C",1)
press("ALT-C")

-- The real ToggleCharacter post-hook and delayed OnShow must agree on one action.
ToggleCharacter("TokenFrame"); Drain(); expect(5)
ToggleCharacter("TokenFrame",true); Drain(); expect(5)
ToggleCharacter("TokenFrame"); Drain(); expect()
CharacterFrame.activeSubframe="SkillsFrame"
CharacterFrame:Show(); Drain(); expect(3)
CharacterFrame:Show(); Drain(); expect(3)
C.root:Hide()
CharacterFrame:Show(); CharacterFrame:Hide(); Drain(); expect()

local function nativeOnly(name)
    ToggleCharacter(name); Drain()
    assert(CharacterFrame:IsShown() and not C:IsOpen(),name)
    CharacterFrame:Hide()
end
nativeOnly("OtherAddonFrame")
CharacterFrame.forbidden=true
nativeOnly("PaperDollFrame")
CharacterFrame.forbidden=false
PaperDollFrame.hidden=true
nativeOnly("PaperDollFrame")
PaperDollFrame.hidden=nil

Enum=Enum or {}
Enum.GameRule={CharacterPanelDisabled=37}
C_GameRules={IsGameRuleActive=function(rule) return rule==37 end}
C:Apply()
assert(not next(overrides))
nativeOnly("PaperDollFrame")
C_GameRules.IsGameRuleActive=function() return false end
C:Apply()
press("ALT-C",1)
FS:SetModuleEnabled("Character",false)
event("UPDATE_BINDINGS")
assert(not next(overrides) and not C:IsOpen() and clears==3)
nativeOnly("ReputationFrame")
print("PASS: character keys, rebinding, native toggles, direct opens, combat, game rules and release")
