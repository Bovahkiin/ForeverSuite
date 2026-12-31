local I,C=FS.Installer,FS.Compatibility
local oldAPI,oldReload,oldShow=C_AddOns,FS.RequestReload,C.Show
local installed,enabled,loaded=true,true,true
local writes,reloads=0,0
local function flag(name,who,value)
    assert(name=="Platynator" and who==UnitName("player"))
    writes=writes+1
    enabled=value
end
C_AddOns=setmetatable({
    DoesAddOnExist=function(name) return installed and name=="Platynator" end,
    GetAddOnEnableState=function(name) return name=="Platynator" and enabled and 2 or 0 end,
    IsAddOnLoaded=function(name) return name=="Platynator" and loaded end,
    GetAddOnDependencies=function() end,
    EnableAddOn=function(name,who) flag(name,who,true) end,
    DisableAddOn=function(name,who) flag(name,who,false) end,
},{__index=oldAPI})
FS.RequestReload=function()
    assert(FS.db.setup.completed and not I.window:IsShown())
    reloads=reloads+1
end
C.Show=function() error("Wizard unexpectedly opened the provider chooser") end
FS.db.setup.tourDismissed=true
local function step(id)
    I.step=id; I:Refresh()
    return I.window.choices
end
local function choose(id)
    local buttons=step(8)
    for i=1,#C:Candidates("nameplates") do
        if I.draft.nameplates==id then break end
        buttons[2]:Click()
    end
    assert(I.draft.nameplates==id and I.draft.modules.Nameplates==(id=="ForeverSuite"))
end
local function custom()
    local buttons=step(4)
    buttons[4]:Click()
    return buttons[10] -- Nameplates, after the four play styles.
end

-- A fresh install with a running provider must keep that provider, even
-- when the saved choice is missing or stale.
C:Data().nameplates="ForeverSuite"
assert(I:Show())
I:Recommended()
for _,style in ipairs({"Casual","PvE","PvP"}) do
    I:SelectPreference(style)
    assert(I.draft.nameplates=="Platynator" and not I.draft.modules.Nameplates)
end
assert(I:Apply() and enabled and writes==0 and reloads==0)
assert(I:Show())
local toggle=custom()
toggle:Click(); assert(I.draft.nameplates=="ForeverSuite" and I.window.preview.nameplate:IsShown())
toggle:Click(); assert(I.draft.nameplates=="Platynator" and not I.window.preview.nameplate:IsShown())
assert(I:Apply() and writes==0 and reloads==0)

-- Leave changes staged until Finish. A switch to FS2 must survive the
-- review page and must wait for the other addon to unload.
assert(I:Show())
custom():Click()
assert(step(8)[2]:GetText():find("ForeverSuite",1,true))
step(6)
assert(I.window.description:GetText():find("ForeverSuite",1,true))
assert(enabled and writes==0 and reloads==0)
assert(I:Apply() and not enabled and writes==1 and reloads==1)
assert(C:NameplateChoice()=="ForeverSuite" and not FS:IsModuleEnabled("Nameplates"))
loaded=false
assert(I:Show() and FS:IsModuleEnabled("Nameplates"))
choose("Blizzard")
custom()
assert(not I.window.preview.nameplate:IsShown())
assert(I:Apply() and not FS:IsModuleEnabled("Nameplates") and reloads==1 and writes==1)
assert(I:Show() and I.draft.nameplates=="Blizzard")
I:SelectPreference("PvE")
assert(I.draft.modules.Nameplates and I:Apply() and FS:IsModuleEnabled("Nameplates"))
assert(reloads==1 and writes==1)

-- Failure keeps setup open for another choice. Changing the provider from
-- step 8 is also reflected when going back to step 4.
assert(I:Show())
choose("Platynator"); custom()
assert(not I.window.preview.nameplate:IsShown())
installed=false
assert(not I:Apply() and I.window:IsShown() and writes==1 and reloads==1)
installed=true
assert(I:Apply() and enabled and writes==2 and reloads==2)
assert(not FS:IsModuleEnabled("Nameplates"))
assert(I:Show() and I.draft.nameplates=="Platynator")
I:SelectPreference("PvP")
assert(I:Apply() and enabled and writes==2 and reloads==2)
C_AddOns,FS.RequestReload,C.Show=oldAPI,oldReload,oldShow
print("PASS: setup preserves external nameplates, synchronizes both pages and prompts for reload only on switching addons")

-- Review uses the same display names as the cycling buttons, even if an
-- addon disappears after the choice but before Finish.
local present=true
C_AddOns=setmetatable({
    DoesAddOnExist=function(id) return present and id=="RXPGuides" end,
    IsAddOnLoaded=function(id) return present and id=="RXPGuides" end,
    GetAddOnEnableState=function(id) return present and id=="RXPGuides" and 2 or 0 end,
},{__index=oldAPI})
assert(I:Show())
step(8)[1]:Click()
assert(I.draft.waypoints=="RXPGuides" and I.window.choices[1]:GetText():find("RestedXP",1,true))
step(6)
local summary=I.window.description:GetText()
assert(summary:find("RestedXP",1,true) and not summary:find("RXPGuides",1,true),summary)
present=false
assert(step(8)[1]:GetText():find("RestedXP (unavailable)",1,true))
step(6)
assert(I.window.description:GetText():find("RestedXP (unavailable)",1,true))
local previous=FS.db.appearance.theme
I.draft.theme=previous==FS.Themes.names[1] and FS.Themes.names[2] or FS.Themes.names[1]
assert(not I:Apply() and FS.db.appearance.theme==previous and I.window:IsShown())
present=true
local oldLib=LibStub
LibStub=nil
assert(not I:Apply() and FS.db.appearance.theme==previous and I.window:IsShown())
local rxp={settings={profile={disableArrow=false}},arrowFrame=CreateFrame("Frame",nil,UIParent)}
local changes=0
rxp.DrawArrow=function() changes=changes+1 end
LibStub=function() return {GetAddon=function(_,id) if id=="RXPGuides" then return rxp end end} end
step(8)[1]:Click()
assert(not C:Data().waypoints and I.draft.waypoints=="ForeverSuite" and changes==0)
step(6)
local draft=I.draft
I.window.importPreset:Click()
assert(FS.Extensions.dialog:IsShown())
FS.Extensions.dialog.cancel:Click()
assert(I.draft==draft and I.draft.theme~=previous and I.step==6 and changes==0)
assert(I:Apply() and C:Data().waypoints=="ForeverSuite" and rxp.settings.profile.disableArrow)
assert(changes==1 and not C:NeedsChoice("waypoints"))
LibStub=oldLib
C_AddOns=oldAPI
print("PASS: setup names match the review, missing providers are explicit and cannot partially apply the draft")
print("PASS: setup retains choices on import cancellation and applies an explicit return to the FS2 arrow exactly once")

local spec=FS.Community.catalog[1]
assert(FS.Themes:Set(spec.base,spec,{opacity=70,background="Solid",trim="Fine"}))
assert(I:Show())
local ui=I.window
for _,id in ipairs({2,5,7,4,8,6}) do step(id); assert(ui:IsShown()) end
assert(ui.description:GetText():find(spec.name,1,true))
assert(I:Apply())
assert(FS.db.appearance.community.name==spec.name and FS.db.appearance.editor.opacity==70)
assert(I:ShowThemes())
I.draft.layout="Layout 1"
for i,name in ipairs(I:ThemeOptions()) do
    ui.choices[i]:Click()
    local arrow=ui.themeSample.arrow
    assert(arrow:IsShown() and arrow:GetTexture()==ui.layoutPreview.parts.Waypoint.frame.visual.waypointIcon:GetTexture())
    local expected=name=="Legacy" and "Arrowhead.png" or string.format("%02d-Arrow.png",i)
    assert(arrow:GetTexture():find(expected,1,true),name)
end
ui.later:Click()
assert(FS.db.appearance.community.name==spec.name and FS.db.appearance.editor.opacity==70)
assert(I:ShowThemes())
ui.choices[2]:Click(); ui.next:Click()
assert(FS.db.appearance.theme==FS.Themes.names[2] and not FS.db.appearance.community and not FS.db.appearance.editor)
print("PASS: six setup steps preserve custom themes and opacity, five FS2 theme previews match, explicit theme replacement works")
