local _,FS=...
local C=FS.Compatibility

local function field(t,...)
    for i=1,select("#",...) do
        if type(t)~="table" then return nil end
        t=t[select(i,...)]
    end
    return t
end

-- Resolve the active AceDB profile on each review, apply and restore. The
-- QuestieTracker:Disable() command also clears tracked quests and reloads.
-- Only change its opt-in flag and let normal startup rebuild the tracker.
C:RegisterFeatureSwitch("tracker","Questie",function()
    local db=field(_G.Questie,"db")
    local profile=field(db,"profile")
    if type(field(profile,"trackerEnabled"))~="boolean" then
        return nil,"Questie's tracker setting is unavailable."
    end
    local name=FS.Tools:Call(db.GetCurrentProfile,db) or field(db,"keys","profile")
    if type(name)~="string" or name=="" then
        return nil,"Could not verify the active Questie profile."
    end
    return {scope="profile",identity=name,reload=true,fields={{ref=profile,key="trackerEnabled",off=false}}}
end)

C:RegisterFeatureSwitch("tracker","NQT",function()
    local db=_G.AutoTrackDB
    if type(field(db,"questHUDEnabled"))~="boolean" then
        return nil,"Nexus Quest Tools has no compatible tracker setting."
    end
    return {scope="account",reload=true,fields={{ref=db,key="questHUDEnabled",off=false}}}
end)

C:RegisterFeatureSwitch("ranged","HunterSuite",function()
    local timer=field(_G.HunterSuiteDB,"profile","shotTimer")
    if type(field(timer,"enabled"))~="boolean" then
        return nil,"HunterSuite's Auto Shot setting is unavailable."
    end
    local change={scope="account",reload=true,fields={{ref=timer,key="enabled",off=false}}}
    local suite=_G.HunterSuite
    if field(suite,"db") and field(suite,"db","shotTimer")~=timer then
        return nil,"Could not verify the active HunterSuite timer."
    end
    local mod=field(suite,"modules","shotTimer")
    if field(mod,"dbKey")=="shotTimer" and field(suite,"db","shotTimer")==timer
        and suite.isHunter and type(suite.SetModuleEnabled)=="function" then
        -- HunterSuite also stops its timer events and hides the bar. Reuse
        -- the committed value, including when a transaction rolls back.
        change.reload=false
        change.after=function()
            if InCombatLockdown() or suite~=_G.HunterSuite or field(suite,"db","shotTimer")~=timer
                or field(suite,"modules","shotTimer")~=mod then return false end
            local on=timer.enabled
            return suite:SetModuleEnabled("shotTimer",on)~=false and mod.enabled==on and timer.enabled==on
        end
    end
    return change
end)

C:RegisterFeatureSwitch("experience","VitalFrame",function()
    local bars=field(_G.VitalFrameDB,"profiles","Default","bars","enabled")
    local key=FS.WindowManager:ExperienceMode()
    if key~="xpFill" and key~="reputation" then return nil,"There is no active FS2 progress bar." end
    local value=field(bars,key)
    if type(value)~="boolean" and value~=1 and value~=0 and value~="1" and value~="0"
        and value~="true" and value~="false" then return nil,"Vital Frame's bar setting is unavailable." end
    -- Vital Frame's WriteFlag encodes false as 0 on Forever. Include the
    -- bar in the identity so leveling up cannot restore a different field.
    return {scope="profile",identity="Default/"..key,reload=true,fields={{ref=bars,key=key,off=0}}}
end)
