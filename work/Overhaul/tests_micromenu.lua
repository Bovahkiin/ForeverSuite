local A,S=FS.modules.ActionBars,FS.Style
FS.client.isForever=true
FS.db.extras.nativeWindows=true
FS.db.actionBars.menu=true
local container=CreateFrame("Frame","MicroMenuContainer",UIParent)
local menu=CreateFrame("Frame","MicroMenu",container)
local bags=CreateFrame("Frame","BagsBar",UIParent)
bags:SetPoint("RIGHT",container,"LEFT",-8,0)
menu.BackgroundArt=menu:CreateTexture()
menu.BackgroundArt:SetAlpha(.72)
local buttons={}
for _,key in ipairs({"Character","Profession","Spellbook","Talent","PlayerSpells","QuestLog","Guild","LFD","Collections","Store"}) do
    local button=CreateFrame("Button",key.."MicroButton",menu)
    button:SetSize(25,40)
    buttons[key]=button
end
local click=function() end
buttons.Character:SetScript("OnClick",click)
local function untouched() error("Unexpected change to native micro menu or replaced button") end
menu.Hide,menu.SetAlpha=untouched,untouched
buttons.Character.SetAlpha,buttons.Character.EnableMouse=untouched,untouched
S:Clock(22,36,true)
local pointer=S.clock.open
local function clockOnly()
    assert(A.menuRoot:IsShown() and A.panelButtons.Character:IsShown())
    assert(not container:IsShown() and not buttons.Character:IsShown() and not buttons.PlayerSpells:IsShown())
    assert(buttons.Character:GetScript("OnClick")==click)
    assert(buttons.Store:IsShown() and buttons.Store:GetParent()==A.menuRoot)
    assert(menu.BackgroundArt:GetAlpha()==0 and bags:IsShown())
    assert(S.clock:IsShown() and S.clock.text:GetText()=="22:36" and pointer:IsShown())
end
A:ApplyMenu(); Drain()
clockOnly()
container:Show(); Drain(); clockOnly()
local hide=container.Hide
container.Hide=function(...) assert(not InCombatLockdown()); return hide(...) end
TEST.combat=true
container:Show(); Drain()
assert(A.pending and container:IsShown())
TEST.combat=false
A.events.scripts.OnEvent(A.events,"PLAYER_REGEN_ENABLED"); Drain(); clockOnly()
container:Show()
FS.db.actionBars.menu=false
A:ApplyMenu(); Drain()
assert(container:IsShown() and not A.menuRoot:IsShown() and menu.BackgroundArt:GetAlpha()==.72)
assert(buttons.Store:GetParent()==menu and buttons.Character:IsShown())
FS.db.actionBars.menu=true; A:ApplyMenu(); Drain(); clockOnly()
FS.db.actionBars.menu=false; A:ApplyMenu()
assert(container:IsShown())
container:Hide()
FS.db.actionBars.menu=true; A:ApplyMenu(); Drain(); clockOnly()
FS.db.actionBars.menu=false; A:ApplyMenu()
assert(not container:IsShown())
container:Show(); Drain(); assert(container:IsShown())
print("PASS: bottom clock stays clear while FS2 owns the menu, including UI redraws, combat deferral and restoring the original menu")
