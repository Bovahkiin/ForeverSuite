local A=FS.modules.ActionBars
local host=CreateFrame("Frame",nil,UIParent)
local definitions={"Character","Profession","Spellbook","Talent","Achievement","QuestLog","Guild","Socials","LFD",
    "PvP","Collections","EJ","WorldMap","Store","MainMenu","Help","Legacy","Housing"}
local original=function() end
for _,key in ipairs(definitions) do
    local native=CreateFrame("Button",key.."MicroButton",host)
    native:SetSize(25,40)
    native:SetScript("OnUpdate",original)
end
FS.client.isForever=false
FS.db.extras.nativeWindows=false
FS:SetModuleEnabled("Character",false)
FS.db.actionBars.menu=true
A:SettingsChanged()
local writes,polls=0,0
local function count(originalMethod)
    return function(...)
        writes=writes+1
        return originalMethod(...)
    end
end
for _,key in ipairs(definitions) do
    local native=_G[key.."MicroButton"]
    local state=assert(A.menuButtons[native],key)
    assert(native:GetScript("OnUpdate")==original)
    state.icon.SetDesaturated=count(state.icon.SetDesaturated)
    state.notice.SetShown=count(state.notice.SetShown)
    native.HasNotification=function(b)
        polls=polls+1
        return b.flag
    end
end
local tick=assert(A.menuRoot:GetScript("OnUpdate"))
for i=1,960 do tick(A.menuRoot,1/60) end
assert(polls==60*#definitions and writes<=#definitions)
local native=CharacterMicroButton
local state=A.menuButtons[native]
local baseline=writes
native:SetEnabled(false)
native.flag=1
tick(A.menuRoot,.25)
assert(state.icon.desaturated and state.notice:IsShown() and writes==baseline+2)
native.flag=nil
native.IsPulsing=function() return true end
tick(A.menuRoot,.25)
assert(state.notice:IsShown() and writes==baseline+2)
native.IsPulsing=nil
native:SetEnabled(true)
tick(A.menuRoot,.25)
assert(not state.icon.desaturated and not state.notice:IsShown() and writes==baseline+4)
native.HasNotification=function() error("Hidden or replaced button was polled") end
native:Hide()
tick(A.menuRoot,.25)
native:Show()
FS:SetModuleEnabled("Character",true)
A:ApplyMenu()
assert(state.slot==nil)
tick(A.menuRoot,.25)
FS.db.actionBars.menu=false
A:ApplyMenu()
assert(not A.menuRoot:GetScript("OnUpdate") and native:GetScript("OnUpdate")==original)
FS.db.actionBars.menu=true
A:ApplyMenu()
assert(A.menuRoot:GetScript("OnUpdate")==tick)
print("PASS: shared menu update, unchanged icons, pulses, native handlers, hidden and replaced buttons, disable and re-enable")
