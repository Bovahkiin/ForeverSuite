local G,B=FS.Guide,FS.modules.Bags
FS.window:Hide()
-- Match the client's close order, including special windows both before
-- and after the guide. Never use Blizzard's sorted handler list or bind Esc.
RegisterGameMenuEscHandler=function() error("unsafe Escape handler registration") end
local earlier=CreateFrame("Frame","OtherEarlyWindow",UIParent)
earlier:Hide(); UISpecialFrames[#UISpecialFrames+1]=earlier:GetName()
ContainerFrame1=CreateFrame("Frame","ContainerFrame1",UIParent); ContainerFrame1:Hide()
LootFrame=CreateFrame("Frame","LootFrame",UIParent); LootFrame:Hide()
local native=CreateFrame("Frame","NativePanel",UIParent); native:Hide()
function GetUIPanel(key) if key=="left" and native:IsShown() then return native end end
function CloseAllBags()
    if ContainerFrame1:IsShown() then ContainerFrame1:Hide(); return true end
end
local function closeSpecial(reverse)
    local closed=false
    local count=#UISpecialFrames
    for i=1,count do
        local f=_G[UISpecialFrames[reverse and count-i+1 or i]]
        if f and f:IsShown() then f:Hide(); closed=true end
    end
    return closed
end
local menu=0
local function escape(reverse)
    local closed=CloseAllBags()
    if native:IsShown() then native:Hide(); closed=true end
    closed=closeSpecial(reverse) or closed
    if not closed then
        if LootFrame:IsShown() then LootFrame:Hide() else menu=menu+1 end
    end
    Drain()
end
local tickers=0
C_Timer.NewTicker=function()
    tickers=tickers+1
    return {Cancel=function() tickers=tickers-1 end}
end
B:CreateWindow()
local card=G:Open("level",true)
local planner=G.planner
local late=CreateFrame("Frame","OtherLateWindow",UIParent)
late:Hide(); UISpecialFrames[#UISpecialFrames+1]=late:GetName()
for _,name in pairs(UISpecialFrames) do assert(_G[name]~=card and _G[name]~=planner) end
G:Select(2); Drain()
local ctx,generation,step=G.ctx,G.generation,G.ctx.step
local function retained()
    assert(G.active and G.db.open and G.db.compact and card:IsShown())
    assert(G.ctx==ctx and G.generation==generation and G.ctx.step==step)
    assert(tickers==1 and menu==0)
end
for _,reverse in ipairs({false,true}) do
    B:ShowWindow(); Drain()
    assert(B.window:IsShown() and card:IsShown())
    escape(reverse)
    assert(not B.window:IsShown()); retained()
end
B:ShowWindow(); Drain()
assert(closeSpecial()); Drain(); retained()
for _,window in ipairs({native,ContainerFrame1,LootFrame,earlier,late}) do
    window:Show(); escape(true)
    assert(not window:IsShown()); retained()
end
earlier:Show(); late:Show()
assert(closeSpecial()); Drain(); retained()
FS:ShowConfig(); Drain()
escape()
assert(not FS.window:IsShown()); retained()
escape()
assert(not G.active and not G.db.open and not card:IsShown() and menu==0 and tickers==0)
escape(); assert(menu==1)
print("PASS: Escape closes inventory, native bags, loot, game panels and other windows before the guide without restarting it")

G:Open("level",false); Drain()
native:Show(); escape()
assert(planner:IsShown() and G.active)
planner.reset:Click(); assert(planner.confirm:IsShown())
escape(); assert(not planner.confirm:IsShown() and planner:IsShown())
local automation=G:ShowAutomation()
escape(); assert(not automation:IsShown() and planner:IsShown())
escape(); assert(not planner:IsShown() and not G.active and menu==1)
FS:ShowConfig()
FS.Workspace:OpenGuide("level",false); Drain()
assert(FS.window.embeddedPage==planner and planner:IsShown())
escape()
assert(not FS.window:IsShown() and card:IsShown() and G.active and G.db.open)
escape(); assert(not G.active and menu==1)
FS:ShowConfig()
FS.Workspace:OpenGuide("level",false); Drain()
TEST.combat=true
escape(true)
assert(G.active and G.db.compact and card:IsShown() and card:GetHeight()==60 and planner.fsToolDock)
TEST.combat=false
for _,f in ipairs(TEST.frames) do
    if f.events.PLAYER_REGEN_ENABLED and f.scripts.OnEvent then f.scripts.OnEvent(f,"PLAYER_REGEN_ENABLED") end
end
Drain()
assert(card:GetHeight()==375 and G.active and not planner.fsToolDock and planner:GetParent()==UIParent)
-- Explicit dismissal wins even if a foreground panel just closed.
ContainerFrame1:Show(); ContainerFrame1:Hide(); card:Hide(); Drain()
assert(not G.active and not G.db.open and tickers==0)
escape(); assert(menu==2)
print("PASS: guide dialogs, embedded planner, explicit dismissal and subsequent game menu Escape")
