local _,FS=...
local C=FS.Compatibility

-- RatingBuster's setGlobalOption changes calcDiff and clears its cache.
-- Leave item totals (calcSum) and inline conversions (showRatings) alone.
C:RegisterFeatureSwitch("ratings","RatingBuster",function()
    local rb=_G.RatingBuster
    local db=type(rb)=="table" and rb.db
    local global=type(db)=="table" and db.global
    if type(global)~="table" or type(global.calcDiff)~="boolean" then
        return nil,"RatingBuster comparison settings are unavailable."
    end
    local clear=type(rb.ClearCache)=="function" and rb.ClearCache
    return {
        scope="account",reload=not clear,
        fields={{ref=global,key="calcDiff",off=false}},
        note="Only item differences change. Stat totals and conversions stay as configured.",
        after=clear and function()
            return clear(rb)~=false
        end or nil,
    }
end)

-- AHDB Forever reads one flag for auction and vendor prices on each tooltip.
-- Other editions use different settings. Verify the live reference first.
C:RegisterFeatureSwitch("prices","AuctionDB",function()
    local addon,saved=_G.AuctionDB,_G.AuctionDBForeverSaved
    local settings=type(saved)=="table" and saved.settings
    if type(addon)~="table" or type(settings)~="table" or addon.db~=settings or type(settings.tooltip)~="boolean" then
        return nil,"AHDB's active tooltip settings could not be verified."
    end
    return {
        scope="account",reload=false,
        fields={{ref=settings,key="tooltip",off=false}},
        note="AHDB uses one switch for auction and vendor prices in tooltips. Scans and price history stay available.",
    }
end)

-- /rcm hide is a toggle. Apply a deterministic value to the active profile
-- and reload so R-CombatMeter can rebuild its own windows and mouse handlers.
C:RegisterFeatureSwitch("meter","R-CombatMeter",function()
    local account=_G.RCombatMeterProfiles
    if type(account)~="table" or type(account.profiles)~="table" or type(account.active)~="table" then
        return nil,"R-CombatMeter profiles are unavailable."
    end
    local name,realm=FS.Tools:Call(_G.UnitFullName,"player")
    local who=name and realm and realm~="" and (name.." - "..realm) or C:Character()
    local id=account.active[who]
    local profile=type(id)=="string" and id~="" and account.profiles[id]
    -- An empty window list triggers preset(1) on load and resets hidden.
    if type(profile)~="table" or type(profile.windows)~="table" or not next(profile.windows)
        or (profile.hidden~=nil and type(profile.hidden)~="boolean") then
        return nil,"R-CombatMeter's active window profile could not be verified."
    end
    return {
        scope="profile",identity=id,reload=true,
        fields={{ref=profile,key="hidden",off=true,allowNil=true}},
        note="This changes meter visibility for characters sharing the active R-CombatMeter profile.",
    }
end)
