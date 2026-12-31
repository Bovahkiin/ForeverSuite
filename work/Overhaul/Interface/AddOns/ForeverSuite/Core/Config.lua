local _, FS = ...
function FS:SelectLocale()
    local wanted = self.db and self.db.language
    if not (type(wanted) == "string" and self.locales[wanted]) then
        local clientLocale = type(GetLocale) == "function" and GetLocale() or nil
        wanted = (type(clientLocale) == "string" and self.locales[clientLocale]) and clientLocale or "enUS"
    end
    if self.db then self.db.language = wanted end
    self.L = self.locales[wanted] or self.locales.enUS
    if self.SyncTextLocale then self:SyncTextLocale() end
end

SLASH_FOREVERSUITE1 = "/fs"
SlashCmdList.FOREVERSUITE = function(message)
    if type(message)=="string" and message:lower():match("^%s*tools%s*$") then if FS.initialized then FS.modules.Workbench:ShowWindow() end; return end
    if type(message)=="string" and message:lower():match("^%s*undo%s*$") then if FS.initialized then FS.Extensions:Undo() end; return end
    if type(message)=="string" and message:lower():match("^%s*audit%s*$") then if FS.initialized then FS.modules.Workbench:Choose('Maintenance') end; return end
    if type(message)=="string" and message:lower():match("^%s*status%s*$") then FS:PrintClientStatus(); return end
    if type(message)=="string" and message:lower():match("^%s*diag%s*$") then FS:ShowDiagnostics(); return end
    if not FS.initialized then return end
    if type(message)=="string" then
        local command=message:lower():match("^%s*(%a+)%s*$")
        local guide=message:lower():match("^%s*guide%s+([ab])%s*$")
        if guide then return FS:ShowGuideConcept(guide) end
        if command=="guide" or command=="leveling" then return FS.Guide:Open("level",false) end
        if command=="daily" or command=="dailies" then return FS.Guide:OpenActivities("daily") end
        if command=="weekly" or command=="weeklies" then return FS.Guide:OpenActivities("weekly") end
        if command=="rep" or command=="reputation" then return FS.Guide:Open("rep",false) end
        if command=="step" then return FS.Guide:Open(nil,true) end
        if command=="automation" or message:lower():match("^%s*guide%s+auto%s*$") then return FS.Guide:ShowAutomation() end
        if message:lower():match("^%s*guide%s+pause%s*$") then return FS.Guide:PauseAutomation(true) end
        if message:lower():match("^%s*guide%s+resume%s*$") then return FS.Guide:PauseAutomation(false) end
        if message:lower():match("^%s*guide%s+off%s*$") then return FS.Guide:Close() end
        if command=="nameplates" then FS.Compatibility:Show("nameplates"); return end
        if command=="conflicts" then FS.Compatibility:ShowConflicts(false); return end
        if command=="waypoints" then FS.Compatibility:Show("waypoints"); return end
        local panel=({spellbook="Spellbook",spells="Spellbook",talenttree="Talents",professions="Professions",collections="Collections",roster="Guild"})[command]
        panel=panel or ({channels="Channels",clock="Clock",addonlist="AddonManager",contacts="Contacts",friends="Contacts",achievements="Achievements",journal="Journal",
            worldmap="WorldMap",questlog="QuestLog",calendar="Calendar",macros="Macros",groups="Groups",
            pvp="Battlegrounds",gamemenu="GameMenu"})[command]
        if panel then FS.Workspace:OpenPanel(panel); return end
        if command=="dashboard" or command=="widgets" then
            if InCombatLockdown() then FS:Print(FS.Text.leaveCombat) else FS:ShowWorkspacePage("dashboard") end
            return
        end
        if command=="afk" then FS.AFK:Toggle();return end
        if message:lower():match("^%s*afk%s+settings%s*$") then FS.AFK:Settings();return end
        if command=="theme" or command=="themeeditor" then FS.ThemeEditor:Show();return end
        if command=="memory" then
            if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
            else FS.modules.Workbench:Choose(FS.MemoryInspector.view,nil,"") end
            return
        end
        if command=="backups" then
            if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
            else FS.modules.Workbench:Choose(FS.ProfileBackups.view,nil,"") end
            return
        end
        if command=="notifications" then
            if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
            else FS.modules.Workbench:Choose(FS.Notifications.view) end
            return
        end
        if command=="quick" then FS.Workspace:ShowQuickSettings(); return end
        local query=message:match("^%s*%a+%s+(.-)%s*$")
        if command=="search" or message:lower():match("^%s*search%s+") then
            FS.Beginner:Search(query or "")
            return
        end
        if command=="themes" then FS.Community:ShowThemes(); return end
        if command=="guildprofiles" then FS.Community:ShowGuild(); return end
    end
    if type(message)=="string" and message:lower():match("^%s*guild%s*$") then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat) else FS.modules.Workbench:Choose("Guild Tools") end
        return
    end
    if type(message)=="string" and message:lower():match("^%s*stats%s*$") then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat) else FS.modules.Workbench:Choose("Statistics Dashboard") end
        return
    end
    if type(message)=="string" and message:lower():match("^%s*history%s*$") then FS.modules.Combat:ShowHistory(); return end
    if type(message)=="string" and message:lower():match("^%s*gearcheck%s*$") then
        local advisor=FS.modules.GearAdvisor
        if FS:IsModuleEnabled("GearAdvisor") then advisor:ChooseAdvisorView("Gear check") end
        advisor:ShowWindow()
        return
    end
    local tool=type(message)=="string" and message:lower():match("^%s*(%a+)%s*$")
    if tool=="tooltips" or tool=="dungeons" then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
        else FS.modules.Workbench:Choose(tool=="tooltips" and FS.SmartTooltips.view or FS.DungeonProgress.view) end
        return
    end
    if tool=="alts" or tool=="compare" then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
        elseif tool=="alts" then FS.modules.Workbench:Choose("Alt Tracker")
        else
            local advisor=FS.modules.TalentAdvisor
            advisor.tab="Compare"; advisor.page=1; advisor.picking=nil; advisor.message=nil
            advisor:ShowWindow()
        end
        return
    end
    if tool=="recap" or tool=="inventory" then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
        else FS.modules.Workbench:Choose(tool=="recap" and FS.DeathRecap.view or FS.InventoryReview.view) end
        return
    end
    if tool=="assistant" or tool=="plates" then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
        elseif tool=="assistant" then FS.modules.Workbench:Choose(FS.InstanceAssistant.view)
        else
            local plates=FS.modules.Nameplates
            plates:ShowWindow(); plates:EditorGroup(5)
        end
        return
    end
    if tool=="bis" or tool=="farm" then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
        else FS.modules.Workbench:Choose(tool=="bis" and "Best in slot" or "Smart Farming") end
        return
    end
    if tool=="visibility" or tool=="dynamic" then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat)
        else FS.modules.Workbench:Choose(tool=="visibility" and "Smart Visibility" or "Dynamic Performance") end
        return
    end
    if type(message)=="string" and message:lower():match("^%s*monitor%s*$") then
        if InCombatLockdown() then FS:Print(FS.Text.leaveCombat) else FS.modules.Workbench:Choose("Performance") end
        return
    end
    local performanceLabel=type(message)=="string" and message:match("^%s*[Pp][Ee][Rr][Ff]%s+(.-)%s*$")
    if performanceLabel and performanceLabel~="" then FS.Performance:Capture(performanceLabel); return end
    if type(message)=="string" and message:lower():match("^%s*perf%s*$") then FS.Performance:Show(); return end
    if type(message)=='string' and message:lower():match('^%s*lootfeed%s+runs%s*$') then FS.modules.LootFeed:ShowRuns();return end
    if type(message)=='string' and message:lower():match('^%s*lootfeed%s+history%s*$') then FS.modules.LootFeed:ShowWindow();return end
    if type(message)=='string' and message:lower():match('^%s*lootfeed%s+settings%s*$') then FS.Beginner:ShowModule('LootFeed');return end
    if type(message)=='string' and message:lower():match('^%s*lootfeed%s*$') then FS.modules.LootFeed:Preview();return end
    if type(message)=='string' and message:lower():match('^%s*talents%s*$') then FS.modules.TalentAdvisor:ShowWindow();return end
    if type(message)=="string" and message:lower():match("^%s*help%s*$") then FS.Beginner:ShowRecovery(); return end
    if type(message)=="string" and message:lower():match("^%s*tour%s*$") then FS.Beginner:ShowTour(); return end
    if type(message)=="string" and message:lower():match("^%s*addons%s*$") then FS.Compatibility:Show(); return end
    if type(message)=="string" and message:lower():match("^%s*restore%s+lists%s*$") then
        if not FS.modules.Profiles:Allowed() then return end
        local restored,message=FS.modules.Profiles:RestorePersonalLists()
        if restored then FS:Print("Personal lists restored from the upgrade backup.")
        elseif message then FS:Print(message)
        else FS:Print("No upgrade backup of personal lists was found.") end
        return
    end
    if type(message)=="string" and message:lower():match("^%s*errors%s*$") then
        if not FS.runtimeErrors or #FS.runtimeErrors==0 then FS:Print("No blocked addon actions recorded this session.") end
        for _,line in ipairs(FS.runtimeErrors or {}) do FS:Print(line) end
        if FS.lastBlockedStack then FS:Print("Last blocked action stack:\n"..FS.lastBlockedStack) end
    elseif type(message)=="string" and message:lower():match("^%s*setup%s*$") then FS.Installer:Show() else FS:ShowConfig() end
end
