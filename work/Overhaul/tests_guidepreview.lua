local slash=SlashCmdList.FOREVERSUITEBETA
local q=FS.modules.Quests
local oldFocus,oldNav=q.focusID,FS.modules.Map.manualTarget
local n=#UISpecialFrames
assert(not ForeverSuiteBetaGuidePreviewStep and not ForeverSuiteBetaGuidePreviewRoute)
TEST.combat=true; slash("guide a")
assert(not ForeverSuiteBetaGuidePreviewStep)
TEST.combat=false
local a=slash("guide a")
assert(a:IsShown() and a.step==2 and #UISpecialFrames==n+2)
a.forward:Click(); assert(a.step==3)
a.planner:Click()
local b=ForeverSuiteBetaGuidePreviewRoute
assert(b:IsShown() and not a:IsShown() and b.step==3)
b.stops[5]:Click(); b.compact:Click()
assert(a:IsShown() and a.step==5 and not a.forward:IsEnabled())
a.back:Click(); assert(a.step==4 and a.forward:IsEnabled())
assert(slash("GUIDE B")==b and b:IsShown() and b.step==4 and not a:IsShown())
b.stops[1]:Click(); b.compact:Click()
assert(a.step==1 and not a.back:IsEnabled() and #UISpecialFrames==n+2)
assert(q.focusID==oldFocus and FS.modules.Map.manualTarget==oldNav)
print("PASS: optional guide preview, step selection, bounds, combat, frame reuse and live navigation isolation")
