local W,T=FS.WindowManager,FS.Themes
local xp,maximum,level,rest,now=250,1000,34,2200,1000
UnitXP=function() return xp end
UnitXPMax=function() return maximum end
UnitLevel=function() return level end
GetXPExhaustion=function() return rest end
GetTime=function() return now end
local native=CreateFrame("Frame",nil,UIParent); native:SetAlpha(.78); native:EnableMouse(true)
StatusTrackingBarManager=native
W.xpSession=nil; W:UpdateExperience()
local f=W.experience
assert(f:IsShown() and f:GetHeight()==32 and f.bar:GetHeight()==7)
assert(f.point[1]=="TOP" and f.point[2]==UIParent and f.point[5]==-10)
assert(f.level:GetText()=="LV 34" and f.percent:GetText()=="25%")
assert(f.text:GetText()=="250 / 1,000 XP" and f.detail:GetText()=="2,200 rested")
assert(f.moon:IsShown() and f.rested:IsShown() and f.rested:GetWidth()==f.bar:GetWidth()*.75)
assert(f.rested.point[4]==f.bar:GetWidth()*.25 and #f.marks==9)
assert(native:GetAlpha()==0 and not native:IsMouseEnabled())
assert(not f:GetScript("OnUpdate") and not f.tooltipRate)
f:GetScript("OnEnter")(f); assert(f.hovered and GameTooltip.owner==f)
local function event(e,a) W.events:GetScript("OnEvent")(W.events,e,a) end
now=1360; xp=550; event("PLAYER_XP_UPDATE","player")
assert(f.tooltipRate:find("+300 XP",1,true) and f.tooltipRate:find("3,000 XP/hr",1,true))
assert(f.gainPulse.playing and f.gain:IsShown() and f.gain:GetWidth()==132)
f:GetScript("OnLeave")(f); assert(not f.hovered and not GameTooltip:IsShown())
local original=UIParent:GetWidth()
UIParent:SetWidth(390); event("UI_SCALE_CHANGED")
assert(f:GetWidth()==334 and not f.detail:IsShown() and not f.moon:IsShown() and f.rested:IsShown())
assert(f.percent:GetText()=="55%" and f.level:GetText()=="LV 34")
UIParent:SetWidth(original); event("DISPLAY_SIZE_CHANGED")
assert(f.detail:IsShown() and f:GetWidth()==600)
rest=0; event("UPDATE_EXHAUSTION")
assert(not f.rested:IsShown() and not f.detail:IsShown() and not f.moon:IsShown())
event("PLAYER_LEVEL_UP",35)
assert(W.xpSession.gained==300)
now=1720; xp=250; maximum=2000; event("PLAYER_XP_UPDATE","player")
assert(f.levelFlash:IsShown() and not f.gain:IsShown() and f.level:GetText()=="LV 35")
assert(f.tooltipRate:find("+1,000 XP",1,true))
level=35; event("PLAYER_XP_UPDATE","player"); assert(W.xpSession.gained==1000)
-- Inverse event order, with the XP range changing first.
xp=120; maximum=2800; event("PLAYER_XP_UPDATE","player")
assert(W.xpSession.gained==1000)
event("PLAYER_LEVEL_UP",36); level=36
assert(W.xpSession.gained==2870 and f.level:GetText()=="LV 36")
xp=0; maximum=0
C_Reputation={GetWatchedFactionData=function()
    return {name="Argent Dawn",reaction=6,currentReactionThreshold=9000,nextReactionThreshold=21000,currentStanding=15000}
end}
event("PLAYER_XP_UPDATE","player")
assert(f.mode=="reputation" and f.percent:GetText()=="50%" and f.level:GetText()=="REP")
assert(f.text:GetText()=="Argent Dawn" and f.detail:GetText()=="Honored" and f.tooltip:find("6,000 / 12,000",1,true))
assert(not f.rested:IsShown() and not f.moon:IsShown() and not f.levelFlash:IsShown())
C_Reputation=nil
GetWatchedFactionInfo=function() return "Legacy",5,0,500,125 end
event("UPDATE_FACTION"); assert(f.text:GetText()=="Legacy" and f.percent:GetText()=="25%")
GetWatchedFactionInfo=nil; event("UPDATE_FACTION"); assert(not f:IsShown())
xp=0; maximum=1000; W:UpdateExperience()
assert(f:IsShown() and not f.glow:IsShown() and not f.repColor and f.emblem.texture:match("Sparkles.png"))
FS:SetModuleEnabled("ActionBars",false); W:UpdateExperience()
assert(not f:IsShown() and native:GetAlpha()==.78 and native:IsMouseEnabled())
FS:SetModuleEnabled("ActionBars",true); W:UpdateExperience()
assert(f:IsShown() and native:GetAlpha()==0 and not native:IsMouseEnabled())
print("PASS: XP, rested bounds, hover, rates, level-up, resize, both reputation APIs and native restoration")

local ids={"QuestTracker","ExperienceBar","LootFeed","SwingTimer"}
local L,F=FS.Layout,FS.modules.LootFeed
local P=FS.LayoutPresets
local preview=P:CreatePreview(UIParent)
preview:Show()
local cache={}
for _,name in ipairs({"Layout 1","Minimal","PvP","Questing","Classic","Compact","Advanced","Immersive"}) do
    for _,theme in ipairs({1,2,3,4,false,T:Palette(3)}) do
        P:Preview(preview,name,theme)
        for _,id in ipairs(ids) do
            local frame=preview.parts[id].frame
            local art=frame.visual.art
            assert(frame:IsShown() and art and art.palette==T:Palette(theme),name.." / "..id)
            assert(not cache[id] or cache[id]==art)
            cache[id]=art
        end
        local demo=cache.ExperienceBar.xpSample
        assert(demo~=f and demo.level:GetText()=="LV 34" and demo.palette==T:Palette(theme))
        assert(not demo:IsMouseEnabled() and not demo:GetScript("OnUpdate") and not demo.gainPulse)
        assert(cache.QuestTracker.trackerSample and cache.LootFeed.fsLootSample and cache.SwingTimer.mainBar)
    end
end
assert(#F.entries==0 and #F.queue==0 and #F.history==0)
L:Start()
local initialHeight=L.targets.QuestTracker.frame:GetHeight()
for _,mode in ipairs({"party","raid","solo"}) do
    L:SetStudioMode(mode); L:UpdateStudio()
    for _,id in ipairs(ids) do
        local o=L.overlay.samples[id]
        assert(o and o:IsShown() and o.art and o.art.palette==T:Palette(),mode.." / "..id)
        assert(math.abs(o:GetWidth()-L.handles[id]:GetWidth())<.01 and math.abs(o:GetHeight()-L.handles[id]:GetHeight())<.01)
    end
    assert(L.overlay.samples.QuestTracker:GetHeight()>=352*L.targets.QuestTracker.frame:GetScale())
end
L:SetStudioMode("live")
assert(L.handles.QuestTracker:GetHeight()==initialHeight*L.targets.QuestTracker.frame:GetScale())
L:Stop()
for _,id in ipairs(ids) do assert(not L.overlay.samples[id]:IsShown()) end
assert(#F.entries==0 and #F.queue==0 and #F.history==0 and not F.feed:IsShown() and not F.feed:GetScript("OnUpdate"))
print("PASS: cached previews across eight layouts, theme changes and empty Layout Studio sessions")

-- A new profile can have a tiny empty quest tracker during installation.
-- The plan must still accommodate a full preview page.
for _,viewport in ipairs({{1920,1080},{1280,720},{2560,1080},{1024,768},{960,540}}) do
    local w,h=unpack(viewport)
    UIParent:SetSize(w,h)
    for _,name in ipairs(P.names) do
        local plan=P:Plan(name,w,h)
        if plan then
            local out=L:FitLayout({frames=plan.frames,viewport={width=w,height=h}},w,h)
            for _,id in ipairs(ids) do
                local a=out[id]
                local ax,ay=L:HudSize(id,true)
                if id=="QuestTracker" then assert(ay>=352) end
                for other,b in pairs(out) do
                    local bx,by=L:HudSize(other,true)
                    if id~=other and bx then
                        local dx=math.abs(a.x-b.x)-(ax*a.scale+bx*b.scale)*.5
                        local dy=math.abs(a.y-b.y)-(ay*a.scale+by*b.scale)*.5
                        assert(dx>=-.01 or dy>=-.01,name.." / "..id.." / "..other.." / "..w)
                    end
                end
            end
        end
    end
end
print("PASS: room for the four new panels across 40 viewport and preset combinations")
