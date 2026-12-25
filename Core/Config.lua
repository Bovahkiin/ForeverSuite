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
        if FS.initialized and FS.modules.Profiles:RestorePersonalLists() then FS:Print("Personal lists from the upgrade backup were added back. Nothing you have now was removed.")
        else FS:Print("No upgrade backup of personal lists was found.") end
        return
    end
    if type(message)=="string" and message:lower():match("^%s*errors%s*$") then
        if not FS.runtimeErrors or #FS.runtimeErrors==0 then FS:Print("No blocked addon actions recorded this session.") end
        for _,line in ipairs(FS.runtimeErrors or {}) do FS:Print(line) end
        if FS.lastBlockedStack then FS:Print("Last blocked action stack:\n"..FS.lastBlockedStack) end
    elseif type(message)=="string" and message:lower():match("^%s*setup%s*$") then FS.Installer:Show() else FS:ShowConfig() end
end
