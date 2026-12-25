local addonName, FS = ...
FS.name = addonName
-- The version comes only from the .toc (## Version). Tests provide the same value.
FS.version = (C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addonName, "Version")) or "unknown"
FS.icon = "Interface\\AddOns\\ForeverSuite\\Assets\\Icon-FS.png"
FS.logo = "Interface\\AddOns\\ForeverSuite\\Assets\\Logo-wordmark.png"
FS.emblem = "Interface\\AddOns\\ForeverSuite\\Assets\\Logo-transparent.png"
FS.locales = {}
FS.modules = {}
FS.moduleOrder = {}
_G.ForeverSuite = FS

function FS:RegisterModule(name, module)
    assert(type(name) == "string" and type(module) == "table", "Invalid module")
    assert(not self.modules[name], "Module already registered: " .. name)
    self.modules[name] = module
    self.moduleOrder[#self.moduleOrder + 1] = name
end

-- Iterate modules in registration (.toc load) order. Unlike pairs(), the order
-- is the same on every login, so initialization never depends on hash order.
function FS:EachModule()
    local order, index = self.moduleOrder, 0
    return function()
        index = index + 1
        local name = order[index]
        if name then return name, self.modules[name] end
    end
end

-- A module with a settings key keeps its enabled flag in that table
-- (db[module.key].enabled). Modules without one use the shared db.modules list.
function FS:IsModuleEnabled(name)
    if not self.db then return false end
    local module = self.modules[name]
    local data = module and module.key and self.db[module.key]
    if data then return data.enabled ~= false end
    return self.db.modules and self.db.modules[name] ~= false
end

function FS:SetModuleEnabled(name, enabled)
    local module = self.modules[name]
    if not module then return end
    local data = module.key and self.db[module.key]
    if data then data.enabled = enabled == true
    else self.db.modules[name] = enabled == true end
    -- Reflect the saved choice before module work can defer or raise an error.
    if self.PaintModuleCard then self:PaintModuleCard(name) end
    if name~="Bags" and module.SettingsChanged then module:SettingsChanged() end
    if not enabled and module.window and not InCombatLockdown() then module.window:Hide() end
    self:RefreshConfig()
    if self.Style then self.Style:Refresh() end
    if self.Extensions and self.Extensions.UpdateFilters then self.Extensions:UpdateFilters() end
    if self.Extensions and self.Extensions.SyncEvents then self.Extensions:SyncEvents() end
    if self.Context then self.Context:Discover() end
    self.Plugins:Emit("module",name,self:IsModuleEnabled(name))
end

function FS:Initialize()
    if self.initialized then return end
    local started=self.Performance:Now()
    self:RefreshClient()
    if self.Hub then self.Hub:Initialize() end
    self:InitializeDatabase()
    if self.Extensions then self.Extensions:Normalize() end
    self:SelectLocale()
    self:CreateMinimapButton()
    for _, module in self:EachModule() do
        if module.Initialize then
            local ok, err = pcall(module.Initialize, module)
            if not ok then
                self.runtimeErrors = self.runtimeErrors or {}
                if #self.runtimeErrors >= 10 then table.remove(self.runtimeErrors, 1) end
                self.runtimeErrors[#self.runtimeErrors + 1] = "INIT_ERROR | " .. tostring(module.name or "Module") .. " | " .. tostring(err)
                if type(geterrorhandler) == "function" then
                    local handler = geterrorhandler()
                    if type(handler) == "function" then pcall(handler, err) end
                end
            end
        end
    end
    if self.WindowManager then self.WindowManager:Install(); self.WindowManager:UpdateExperience() end
    if self.Context then self.Context:Initialize() end
    if self.Themes then self.Themes:Refresh() end
    if self.Extensions then self.Extensions:Initialize() end
    if self.Typography then self.Typography:Apply() end
    if self.Compatibility then self.Compatibility:Initialize() end
    self.initialized = true
    self.Statistics:Checkpoint()
    if self.db.welcome then self:Print(string.format(self.L.LOADED, self.version)) end
    self.Performance:FinishStartup(started)
    self.Plugins:Emit("ready")
end
