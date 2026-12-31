local P=FS.GamePanels
local A=FS.modules.ActionBars
local bindings={TOGGLESPELLBOOK="P",TOGGLETALENTS="N",TOGGLEGUILDTAB="J",TOGGLEPROFESSIONBOOK="K",TOGGLECOLLECTIONS="Y",TOGGLEPETBOOK="SHIFT-P",TOGGLECOLLECTIONSTOYBOX="CTRL-Y"}
local mapped={}
GetBindingKey=function(key) return bindings[key] end
SetOverrideBindingClick=function(owner,priority,key,name)
    assert(not TEST.combat and owner==P.keyOwner and not priority)
    mapped[key]=assert(_G[name],name)
    P:BindKeys()
end
ClearOverrideBindings=function(owner) assert(not TEST.combat and owner==P.keyOwner); mapped={} end
local function event(event,addon) P.events.scripts.OnEvent(P.events,event,addon) end
C_MountJournal={}; C_ToyBox={}
P:Sync()
for key,name in pairs({P="Spellbook",N="Talents",J="Guild",K="Professions",Y="Collections"}) do
    local v=P.views[name]
    mapped[key]:Click(); assert(P.active==v and v:IsShown() and v.frame:GetParent()==UIParent and not FS.window:IsShown())
    assert(v.host:GetWidth()==880 and v.host:GetHeight()==472 and FS.Layout.targets[v.id].frame==v.frame)
    A.panelButtons[name]:Click(); assert(not P.active and not v:IsShown())
end
mapped["SHIFT-P"]:Click(); assert(not P.active)
mapped["CTRL-Y"]:Click(); assert(P.active.page.key=="toys")
mapped["CTRL-Y"]:Click(); assert(not P.active)
bindings.TOGGLESPELLBOOK="SHIFT-O"; event("UPDATE_BINDINGS"); assert(not mapped.P and mapped["SHIFT-O"])
local function game(key)
    local f=CreateFrame("Frame",key,UIParent); _G[key]=f; f:Hide(); f:SetAlpha(.91); f:EnableMouse(true)
    return f
end
local book,talent,trade,guild,coll=game("SpellBookFrame"),game("PlayerSpellsFrame"),game("TradeSkillFrame"),game("GuildFrame"),game("CollectionsJournal")
talent.TalentsFrame=CreateFrame("Frame",nil,talent)
CollectionsJournal_GetTab=function() return 3 end
event("ADDON_LOADED","Blizzard_Test")
for f,name in pairs({[guild]="Guild",[book]="Spellbook",[talent]="Talents",[coll]="Collections"}) do
    f:Show(); Drain(); assert(not f:IsShown() and P.active==P.views[name],name)
    if f==coll then assert(P.active.page.key=="toys") end
end
P.active:Close()
book:Show(); TEST.combat=true; Drain()
assert(not P.active and book:IsShown() and book:GetAlpha()==.91)
TEST.combat=false; event("PLAYER_REGEN_ENABLED"); Drain()
assert(not book:IsShown() and P.active==P.views.Spellbook)
P.active:Close()
talent.IsInspecting=function() return true end
talent:Show(); Drain(); assert(not P.active and talent:IsShown()); talent:Hide()
local sessions=true
GetNumTradeSkills=function() return sessions and 1 or 0 end
GetTradeSkillLine=function() return "Alchemy",70,100 end
GetTradeSkillInfo=function() return "Tonic","optimal",1 end
GetTradeSkillNumReagents=function() return 0 end
trade:Show(); event("TRADE_SKILL_SHOW"); Drain()
assert(P.active==P.views.Professions and P.active.page.key=="recipes")
assert(trade:IsShown() and trade:GetAlpha()==0 and not trade:IsMouseEnabled())
P.active:Close(); assert(not trade:IsShown() and trade:GetAlpha()==.91 and trade:IsMouseEnabled())
-- Failure after suppressing the native recipe list must return control to it.
local professions=P.views.Professions.def
local onOpen=professions.onOpen
professions.onOpen=function() error("unknown recipe format") end
trade:Show(); Drain()
assert(not P.active and not P.sessions[trade] and trade:IsShown() and trade:GetAlpha()==.91 and trade:IsMouseEnabled())
trade:Hide(); professions.onOpen=onOpen
-- A canceled craft handoff must not steal focus or leave an invisible frame.
trade:Show(); trade:Hide(); Drain()
assert(not P.active and not P.sessions[trade] and trade:GetAlpha()==.91)
trade:Show(); P:Show("Collections"); Drain()
assert(P.active==P.views.Collections and not trade:IsShown() and not P.sessions[trade])
P.active:Close()
event("TRADE_SKILL_SHOW"); P:Show("Spellbook"); Drain()
assert(P.active==P.views.Spellbook and not P.tradeToken)
P.active:Close()
-- A pooled native button can change while open or between sessions.
local child=CreateFrame("Button",nil,trade); child:EnableMouse(true)
trade:EnableMouse(false); event("TRADE_SKILL_SHOW"); trade:Show(); Drain()
assert(P.active==P.views.Professions and not child:IsMouseEnabled())
child:EnableMouse(false); P.active:Close()
assert(not trade:IsMouseEnabled() and not child:IsMouseEnabled())
trade:EnableMouse(true); trade:Show(); Drain()
child:EnableMouse(true); assert(not child:IsMouseEnabled())
P.active:Close(); assert(child:IsMouseEnabled() and trade:IsMouseEnabled())
trade:Show(); TEST.combat=true; Drain(); TEST.combat=false; event("PLAYER_REGEN_ENABLED")
assert(trade:GetAlpha()==.91 and trade:IsMouseEnabled() and not P.sessions[trade])
trade:Hide()
trade:Show(); event("TRADE_SKILL_CLOSE"); Drain(); assert(not P.sessions[trade] and trade:GetAlpha()==.91)
trade:Hide(); TEST.combat=true; book:Show(); Drain(); assert(book:IsShown())
TEST.combat=false; event("PLAYER_REGEN_ENABLED"); Drain(); assert(not book:IsShown() and P.active==P.views.Spellbook)
FS.modules.Character:ShowWindow(1); assert(not P.active)
P:Show("Collections"); assert(not FS.modules.Character:IsOpen())
local w,h=UIParent:GetWidth(),UIParent:GetHeight()
for _,size in ipairs({{710,430},{1024,768},{1920,1080},{3000,960}}) do
    UIParent:SetSize(unpack(size)); P.active:Fit()
    local frame=P.active.frame
    assert(frame:GetWidth()*frame:GetScale()<=size[1] and frame:GetHeight()*frame:GetScale()<=size[2])
end
UIParent:SetSize(w,h)
TEST.combat=true
P.active.frame:Hide(); assert(P.views.Collections.deferred)
FS.db.extras.nativeWindows=false; P:Sync(); assert(P.pendingSync)
TEST.combat=false; event("PLAYER_REGEN_ENABLED")
assert(not P.views.Collections.deferred and not next(mapped) and not A.panelButtons.Professions:IsShown())
FS.db.extras.nativeWindows=true; P:Sync()
assert(mapped.K and A.panelButtons.Professions:IsShown())
FS:ShowConfig(); Drain()
assert(not P.active and FS.window:IsShown())
print("PASS: standalone panels, native fallback, inspect, binding changes, viewport fit, combat recovery and tradeskill lifetime")
