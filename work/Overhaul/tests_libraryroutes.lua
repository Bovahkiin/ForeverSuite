-- Simulate a client with the optional game windows available before the
-- library creates its list. Use the actual FS2 pages, navigation and buttons.
local function empty() return {} end
local function none() end
local function zero() return 0 end
C_AddOns=C_AddOns or {}
C_AddOns.GetNumAddOns=zero
C_AddOns.GetAddOnInfo,C_AddOns.GetAddOnEnableState,C_AddOns.GetAddOnDependencies=none,zero,none
GetCategoryList,GetCategoryNumAchievements,GetAchievementInfo=empty,zero,none
C_Calendar={GetMonthInfo=function() return {month=12,year=2026,numDays=31,firstWeekday=3} end,
    GetNumDayEvents=zero,GetDayEvent=none}
GetBattlefieldStatus=function() return "none" end
GetChannelDisplayInfo,GetNumDisplayChannels=none,zero
C_FriendList={GetNumFriends=zero,GetFriendInfoByIndex=none}
C_LFGList={GetAvailableCategories=empty,GetAvailableActivities=empty,GetActivityInfoTable=none,
    Search=none,GetSearchResultInfo=none,GetSearchResults=empty}
C_QuestLog=C_QuestLog or {}
C_QuestLog.GetInfo,C_QuestLog.GetNumQuestLogEntries=none,zero
C_QuestLog.GetQuestWatchType,C_QuestLog.AddQuestWatch,C_QuestLog.RemoveQuestWatch=none,none,none
GetNumMacros,GetMacroInfo,EditMacro,CreateMacro,DeleteMacro=zero,none,none,none,none
C_Map=C_Map or {}
C_Map.GetBestMapForUnit=function() return 1 end
C_Map.GetMapInfo=function() return {name="Zone",mapID=1} end
C_Map.GetMapArtLayers,C_Map.GetMapArtLayerTextures=empty,empty
GameMenuFrame=CreateFrame("Frame",nil,UIParent); GameMenuFrame:Hide()
FS.db.extras.nativeWindows=true
FS:ShowConfig()
local W,f,P=FS.Workspace,FS.window,FS.GamePanels
FS:ShowWorkspacePage("allTools")
FS:ScrollConfig(130)
local offset=f.scrollOffset
assert(offset>0)
local panels=0
local function active(p)
    assert(f:IsShown() and f.embeddedPage==p and p:IsShown() and p.fsEmbeddedInConfig)
end
for _,tool in ipairs(W.tools) do
    W:OpenTool(tool)
    local p=assert(f.embeddedPage,tool.id)
    active(p)
    if tool.panel then
        local v=P.views[tool.panel]
        assert(P.active==v and p==v.frame and v.page and v.events.events.UI_SCALE_CHANGED,tool.id)
        assert(p.fsToolDock.independent and p:GetParent()==UIParent and select(2,p:GetPoint())==UIParent)
        assert(p:GetWidth()*p:GetScale()<=f.bodyScroll:GetWidth() and p:GetHeight()*p:GetScale()<=f.bodyScroll:GetHeight())
        local old=p.fsToolDock
        p.close:Click()
        assert(not P.active and not v.events.events.UI_SCALE_CHANGED and not p.fsToolDock)
        assert(p:GetScale()==old.scale and p:GetFrameStrata()==old.strata)
        panels=panels+1
    else
        if tool.id=="lootFeed" then assert(p==FS.modules.LootFeed.window) end
        FS:ClearEmbedded(true)
    end
    assert(f:IsShown() and not p:IsShown() and not f.embeddedPage and f.scrollOffset==offset,tool.id)
end
assert(panels==18 and #W.tools>=86)
print("PASS: all "..#W.tools.." Tool Library entries including "..panels.." game windows stay in the center and restore the list")

-- Crossing between game panels and tools keeps the source list and scale.
local function open(id)
    W:OpenTool(assert(W.byID[id]))
    active(f.embeddedPage)
    return f.embeddedPage
end
open("gamemenu")
for _,button in ipairs(P.active.buttons) do
    if button.entry.name=="Macros" then button:Click(); break end
end
active(P.views.Macros.frame)
assert(P.active==P.views.Macros)
local book=open("spellbook")
local host=f.bodyScroll
host.GetEffectiveScale=function() return .65 end
host.GetCenter=function() return 602,419 end
P.active:Fit()
local _,parent,point,x,y=book:GetPoint()
assert(point=="BOTTOMLEFT" and parent==UIParent and math.abs(x*book:GetScale()-602*.65)<.01 and math.abs(y*book:GetScale()-419*.65)<.01)
host.GetEffectiveScale=nil; host.GetCenter=nil
assert(P:Show("WorldMap"))
assert(not book:IsShown() and P.active==P.views.WorldMap)
active(P.active.frame)
assert(P:Show("QuestLog"))
active(P.views.QuestLog.frame)
P.active:Close()
assert(f.scrollOffset==offset)
open("talents")
FS.modules.TalentAdvisor:OpenGameTalents()
active(P.views.Talents.frame)
open("character")
assert(FS.Context:Open(f.embeddedPage,"GearAdvisor"))
active(FS.modules.GearAdvisor.window)
local gallery=open("themeGallery")
gallery.create:Click(); active(FS.Extensions.form)
FS.Extensions.form.cancel:Click(); active(gallery)
gallery.import:Click(); active(FS.Extensions.dialog)
FS.Extensions.dialog.cancel:Click(); active(gallery)
FS:ClearEmbedded(true)
print("PASS: nested tool links, community editors, menu actions and UI scaling stay inside the Control Center")

open("spellbook")
local scale=book.SetScale
book.SetScale=function(...) assert(not InCombatLockdown()); return scale(...) end
EnterCombat()
assert(not book:IsShown() and not P.active)
W:OpenTool(W.byID.spellbook)
assert(not book:IsShown())
TEST.combat=false
for _,frame in ipairs(TEST.frames) do
    if frame.events.PLAYER_REGEN_ENABLED and frame.scripts.OnEvent then frame.scripts.OnEvent(frame,"PLAYER_REGEN_ENABLED") end
end
Drain()
assert(not book.fsToolDock and not book.fsEmbeddedInConfig and not P.active and f.embeddedPage~=book)
open("spellbook")
f:Hide()
assert(not book:IsShown() and not book.fsToolDock and not P.active)
P:Toggle("Spellbook")
assert(book:IsShown() and not f:IsShown() and not book.fsEmbeddedInConfig)
P.active:Close()
FS:ShowWorkspacePage("allTools")
FS.db.extras.nativeWindows=false
W:OpenTool(W.byID.spellbook)
assert(f:IsShown() and f.workspacePage=="settings" and not P.active)
print("PASS: combat cleanup, standalone hotkeys and disabled game-window settings")
