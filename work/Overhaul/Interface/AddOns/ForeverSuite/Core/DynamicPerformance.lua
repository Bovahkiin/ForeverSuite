local _,FS=...
local P=FS.Performance
local modes={"off","raid","combat","adaptive"}
local limits={30,45,60}
local events=CreateFrame("Frame")
P.dynamicEvents=events

-- Keep only counters, never a stream of FPS samples. Use a recovery margin
-- and consecutive observations so borderline framerates don't toggle rapidly.
local function sample(self,elapsed)
    self.elapsed=self.elapsed+elapsed
    if self.elapsed<1 then return end
    self.elapsed=0
    local fps=FS.Tools:Call(GetFramerate)
    if not FS.Tools:Number(fps) or fps<=0 then self.streak=0; return end
    local limit=FS.db.dynamicPerformance.threshold
    local crossing=(P.reduced and fps>=limit+5) or (not P.reduced and fps<limit)
    self.streak=crossing and self.streak+1 or 0
    if self.streak>=(P.reduced and 3 or 2) then
        P.reduced=not P.reduced
        self.streak=0
    end
end

local function setCombat(inCombat)
    local mode=FS.db.dynamicPerformance.mode
    local adaptive=not not inCombat and mode=="adaptive"
    if events.sampling~=adaptive then
        events.sampling=adaptive
        events.elapsed,events.streak=0,0
        events:SetScript("OnUpdate",adaptive and sample or nil)
    end
    if not adaptive then
        P.reduced=not not (inCombat and (mode=="combat" or (mode=="raid" and FS.Tools:Call(IsInRaid))))
    end
end
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_DISABLED" then setCombat(true)
    elseif event=="PLAYER_REGEN_ENABLED" then setCombat(false)
    else setCombat(InCombatLockdown()) end
end)

local function activeMode(mode)
    return mode=="raid" or mode=="combat" or mode=="adaptive"
end
function P:ConfigureDynamic()
    local d=FS.db.dynamicPerformance
    if activeMode(d.mode) then d.lastMode=d.mode else d.mode="off" end
    if not activeMode(d.lastMode) then d.lastMode="adaptive" end
    if d.threshold~=30 and d.threshold~=45 and d.threshold~=60 then d.threshold=45 end
    for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE"}) do
        FS:SetClientEventEnabled(events,event,d.mode~="off" and (event~="GROUP_ROSTER_UPDATE" or d.mode=="raid"))
    end
    setCombat(false)
    setCombat(InCombatLockdown())
end

function P:DynamicReport()
    local d=FS.db.dynamicPerformance
    local rows={}
    for i,mode in ipairs(modes) do
        local name=FS:Tr("DYN_"..mode)
        if mode=="adaptive" then name=name.."  |  "..d.threshold.." FPS" end
        rows[i]={id=mode,text=(mode==d.mode and FS:Tr("DYN_SELECTED") or "")..name,
            detailLine=FS:Tr("DYN_HELP_"..mode)}
    end
    return rows,{FS:Tr("DYN_APPLY"),FS:Tr("DYN_FPS",d.threshold),FS:Tr("DYN_MONITOR")},
        FS:Tr("DYN_STATUS",FS:Tr("DYN_"..d.mode),FS:Tr(self.reduced and "DYN_ACTIVE" or "DYN_NORMAL"))
end
function P:DynamicAction(action,row)
    if not FS.Extensions:Allowed() then return end
    local d=FS.db.dynamicPerformance
    if action==1 and row then
        if activeMode(d.mode) then d.lastMode=d.mode end
        d.mode=row.id
    elseif action==2 then
        for i,value in ipairs(limits) do
            if value==d.threshold then d.threshold=limits[i%#limits+1]; break end
        end
    elseif action==3 then FS.modules.Workbench:Choose("Performance"); return
    else return end
    self:ConfigureDynamic()
end
