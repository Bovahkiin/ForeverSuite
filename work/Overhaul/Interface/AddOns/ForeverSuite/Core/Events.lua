local addonName, FS = ...
local events = CreateFrame("Frame")
FS.events = events
FS:RegisterClientEvent(events,"ADDON_LOADED")
FS:RegisterClientEvent(events,"PLAYER_LOGIN")
FS:RegisterClientEvent(events,"PLAYER_ENTERING_WORLD")
FS:RegisterClientEvent(events,"PLAYER_REGEN_ENABLED")
FS:RegisterClientEvent(events,"PLAYER_LOGOUT")
FS:RegisterClientEvent(events,"PLAYER_LEVEL_UP")
FS:RegisterClientEvent(events,"QUEST_TURNED_IN")
FS:RegisterClientEvent(events,"ADDON_ACTION_BLOCKED")
FS:RegisterClientEvent(events,"ADDON_ACTION_FORBIDDEN")
-- Login may already have fired when an addon is enabled or loaded on demand.
-- Wait until other login handlers finish, and keep the request pending in combat.
function FS:QueueStartup()
    if self.startupHandled or self.startupQueued then return end
    self.startupPending=true; self.startupQueued=true
    C_Timer.After(.75,function()
        self.startupQueued=false
        if not self.startupPending or self.startupHandled or InCombatLockdown() then return end
        self:Initialize()
        self:CreateMinimapButton(); self:UpdateMinimapButton()
        local installer=self.Installer
        if installer.window and installer.window:IsShown() or self.installerReturn then
            self.startupPending=false; self.startupHandled=true; return
        end
        if not self.db.setup.controlCenterIntroduced then
            self:ShowConfig()
            self.db.setup.controlCenterIntroduced=true
            self.db.setup.welcomePending=false
            self.db.patchLog.lastSeenVersion=self.version
        elseif self.db.patchLog.lastSeenVersion~=self.version then
            self:ShowUpdateNotesOnLogin()
        end
        self.startupPending=false; self.startupHandled=true
    end)
end

events:SetScript("OnEvent", function(self, event, name, action)
    if FS.initialized and FS.modules.Profiles.loginPending and
        (event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED") then
        FS.modules.Profiles:StartSwitching()
    end
    if event=="PLAYER_LOGOUT" then
        if FS.initialized then FS.Statistics:Checkpoint(true) end
        FS.startupPending=false
        if FS.Extensions then FS.Extensions:FinishGathering('Logged out') end
        if FS.initialized and FS.Hub then pcall(FS.Hub.RecordIdentity,FS.Hub) end
        if FS.initialized and FS.modules.Profiles then FS.modules.Profiles:PersistCurrent() end
        return
    end
    if event=="ADDON_ACTION_BLOCKED" or event=="ADDON_ACTION_FORBIDDEN" then
        local source=FS.Tools:Text(name)
        if source=="" then source="unknown addon" end
        local label=FS.Tools:Text(action)
        if label=="" then label="unknown action" end
        FS.runtimeErrors=FS.runtimeErrors or {}
        if #FS.runtimeErrors>=10 then table.remove(FS.runtimeErrors,1) end
        FS.runtimeErrors[#FS.runtimeErrors+1]=event.." | "..source.." | "..label.." | combat="..tostring(InCombatLockdown())
        if source==addonName and type(debugstack)=="function" then
            FS.lastBlockedStack=debugstack(2,10,0)
        end
        return
    end
    if event == "ADDON_LOADED" and name == addonName then
        FS:Initialize()
        self:UnregisterEvent("ADDON_LOADED")
        if IsLoggedIn and IsLoggedIn() then FS:QueueStartup() end
    elseif event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" then
        if FS.initialized and FS.Hub then pcall(FS.Hub.RecordIdentity,FS.Hub) end
        if FS.initialized then FS.Statistics:Checkpoint() end
        FS:QueueStartup()
    elseif event=="QUEST_TURNED_IN" and FS.initialized and FS.Tools:Number(name) and name>0 then
        FS.Statistics:Record("quests",1)
    elseif event == "PLAYER_LEVEL_UP" then
        if FS.initialized and FS.Hub then pcall(FS.Hub.RecordIdentity,FS.Hub,name) end
    elseif event == "PLAYER_REGEN_ENABLED" and FS.startupPending then
        FS:QueueStartup()
    end
end)
