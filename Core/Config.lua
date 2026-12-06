local _, FS = ...
function FS:SelectLocale()
    self.db.language = "enUS"
    self.L = self.locales.enUS
end

SLASH_FOREVERSUITE1 = "/fs"
SlashCmdList.FOREVERSUITE = function(message)
    if type(message)=="string" and message:lower():match("^%s*tools%s*$") then if FS.initialized then FS.modules.Workbench:ShowWindow() end; return end
    if type(message)=="string" and message:lower():match("^%s*undo%s*$") then if FS.initialized then FS.Extensions:Undo() end; return end
    if type(message)=="string" and message:lower():match("^%s*audit%s*$") then if FS.initialized then FS.modules.Workbench:Choose('Maintenance') end; return end
    if type(message)=="string" and message:lower():match("^%s*status%s*$") then FS:PrintClientStatus(); return end
    if not FS.initialized then return end
    local performanceLabel=type(message)=="string" and message:match("^%s*[Pp][Ee][Rr][Ff]%s+(.-)%s*$")
    if performanceLabel and performanceLabel~="" then FS.Performance:Capture(performanceLabel); return end
    if type(message)=="string" and message:lower():match("^%s*perf%s*$") then FS.Performance:Show(); return end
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
    if type(message)=="string" and message:lower():match("^%s*bankapi%s*$") then
        -- Read-only: lists the bank functions and popups this client offers, for diagnosing bank slot purchases.
        local functions={}
        for name,value in pairs(_G.C_Bank or {}) do if type(value)=="function" then functions[#functions+1]=name end end
        table.sort(functions)
        FS:Print("Bank API: C_Bank functions: "..(#functions>0 and table.concat(functions,", ") or "none"))
        local parts={}
        for _,name in ipairs({"GetNumBankSlots","GetBankSlotCost","PurchaseSlot","StaticPopup_Show"}) do
            parts[#parts+1]=name.."="..(type(_G[name])=="function" and "yes" or "no")
        end
        FS:Print("Bank API: "..table.concat(parts,", "))
        local popups={}
        for name in pairs(_G.StaticPopupDialogs or {}) do if tostring(name):find("BANK") then popups[#popups+1]=tostring(name) end end
        table.sort(popups)
        FS:Print("Bank API: bank popups: "..(#popups>0 and table.concat(popups,", ") or "none"))
        return
    end
    if type(message)=="string" and message:lower():match("^%s*errors%s*$") then
        if not FS.runtimeErrors or #FS.runtimeErrors==0 then FS:Print("No blocked addon actions recorded this session.") end
        for _,line in ipairs(FS.runtimeErrors or {}) do FS:Print(line) end
        if FS.lastBlockedStack then FS:Print("Last blocked action stack:\n"..FS.lastBlockedStack) end
    elseif type(message)=="string" and message:lower():match("^%s*setup%s*$") then FS.Installer:Show() else FS:ShowConfig() end
end
