local _,FS=...
local C=FS.Compatibility

-- These two addons store options for the whole account. Only expose existing
-- booleans. The chooser snapshots the original value before writing anything.
local function setting(db,key,reload,after)
    if type(db)~="table" or type(db[key])~="boolean" then
        return nil,"The installed addon does not expose the expected setting."
    end
    return {scope="account",reload=reload,fields={{ref=db,key=key,off=false}},after=after}
end

local function allInOne(feature,option,module,reload)
    C:RegisterFeatureSwitch(feature,"AllInOneForever",function()
        local api,db=_G.AllInOne,_G.AllInOneForeverDB
        if type(api)~="table" or type(db)~="table" or type(db.settings)~="table" or api.settings~=db.settings then
            return nil,"Could not verify the active AllInOneForever settings."
        end
        if not module then return setting(db.settings,option,reload==true) end

        local m=type(api.modules)=="table" and api.modules[module]
        local saved=type(db.settings.modules)=="table" and db.settings.modules[module]
        if type(m)~="table" or type(saved)~="table" or m.db~=saved then
            return nil,"Could not verify the AllInOneForever module."
        end
        -- Loot and quest automation each contain several independent actions.
        -- Their handlers check these flags on every event.
        if option~="enabled" then return setting(saved,option,false) end
        -- EnableModules leaves the runtime flag nil when disabled at login
        -- or when Questie has priority. The saved switch is still a boolean.
        local dormant=m.enabled==nil and (saved.enabled==false or module=="questtracker" and m.blockedBy=="Questie")
        if m.alwaysOn or type(api.SetModuleEnabled)~="function" or not dormant and type(m.enabled)~="boolean" then
            return nil,"AllInOneForever cannot switch this module safely."
        end
        return setting(saved,option,false,function()
            -- Read the actual desired value again so rollback follows exactly
            -- the same path as applying a choice or restoring a saved option.
            local want=saved.enabled
            if api:SetModuleEnabled(module,want)==false or saved.enabled~=want then return false end
            if m.enabled==want or not want and m.enabled==nil then return true end
            -- AIO automatically pauses its tracker while Questie owns it.
            return want and module=="questtracker" and m.blockedBy=="Questie" and not m.enabled
        end)
    end)
end

-- The bag and bank hooks are installed only at login.
allInOne("inventory","replaceBags",nil,true)
allInOne("storage","replaceBank",nil,true)
allInOne("counts","tooltipCounts")
allInOne("tracker","enabled","questtracker")
allInOne("tray","enabled","buttonbag")
allInOne("repair","enabled","repair")
allInOne("junk","enabled","junk")
allInOne("fast","fast","loot")
allInOne("accept","accept","questauto")
allInOne("turnin","turnin","questauto")

local function murgle(feature,section,option)
    C:RegisterFeatureSwitch(feature,"Murgle",function()
        local db,api=_G.MurgleDB,_G.Murgle
        if type(db)~="table" then return nil,"Murgle settings are unavailable." end
        local name=section=="automation" and "Automation" or "LootVendors"
        local module=type(api)=="table" and api[name]
        local apply=type(module)=="table" and module.ApplyAll
        -- Reapply only this section, exactly as Murgle's own toggles do.
        if type(apply)~="function" then return setting(db[section],option,true) end
        return setting(db[section],option,false,function() return apply()~=false end)
    end)
end

murgle("fast","lootVendors","fastLoot")
murgle("junk","lootVendors","sellJunk")
murgle("repair","lootVendors","autoRepair")
murgle("accept","automation","autoQuest")
murgle("turnin","automation","autoTurnIn")
