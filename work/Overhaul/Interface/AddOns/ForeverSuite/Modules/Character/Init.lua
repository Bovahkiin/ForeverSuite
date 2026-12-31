local _,FS=...
local C={name="Character",key="character",tabs={}}; FS:RegisterModule(C.name,C)
local H=FS.HUD
C.pages={
    {name="Character",frame="PaperDollFrame",icon="Character"},
    {name="Reputation",frame="ReputationFrame",icon="Reputation"},
    {name="Skills",frame="SkillsFrame",icon="Skills"},
    {name="Player vs. Player",frame="PVPRankFrame",icon="PVP"},
    {name="Currency",frame="TokenFrame",icon="Currency"},
    {name="Statistics",frame="StatisticsFrame",icon="Statistics"},
}
function C:NormalizeSettings() end
local overview={"PLAYER_LEVEL_UP","PLAYER_EQUIPMENT_CHANGED","UPDATE_INVENTORY_DURABILITY","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}
local pageEvents={
    {"BAG_UPDATE_COOLDOWN","SPELL_UPDATE_COOLDOWN","UNIT_STATS","UNIT_RESISTANCES","UNIT_INVENTORY_CHANGED",
     "EQUIPMENT_SETS_CHANGED","KNOWN_TITLES_UPDATE","PLAYER_TITLE_UPDATE","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE",
     "UNIT_MAXPOWER","UNIT_PET","UNIT_NAME_UPDATE","UNIT_MODEL_CHANGED","UNIT_PORTRAIT_UPDATE","UNIT_PET_EXPERIENCE",
     "UNIT_HAPPINESS","PET_UI_UPDATE","PET_STATS_UPDATE","COMBAT_RATING_UPDATE","UNIT_ATTACK_POWER","UNIT_DAMAGE",
     "UNIT_ATTACK_SPEED","UNIT_RANGEDDAMAGE","UNIT_RANGED_ATTACK_POWER","UNIT_DEFENSE","PLAYER_DAMAGE_DONE_MODS","SPELL_POWER_CHANGED"},
    {"UPDATE_FACTION","FACTION_STANDING_CHANGED","MAJOR_FACTION_RENOWN_LEVEL_CHANGED","MAJOR_FACTION_UNLOCKED"},
    {"SKILL_LINES_CHANGED"},
    {"UPDATE_FACTION","MAJOR_FACTION_RENOWN_LEVEL_CHANGED","PLAYER_PVP_KILLS_CHANGED","HONOR_XP_UPDATE","PLAYER_PVP_RANK_CHANGED"},
    {"CURRENCY_DISPLAY_UPDATE","CURRENCY_TRANSFER_SUCCESS"},
    {"CRITERIA_UPDATE","ACHIEVEMENT_EARNED"},
}
function C:WatchPage(index)
    if not self.events or self.watching==index then return end
    for _,event in ipairs(pageEvents[self.watching] or {}) do FS:SetClientEventEnabled(self.events,event,false) end
    if not index or not self.watching then
        for _,event in ipairs(overview) do FS:SetClientEventEnabled(self.events,event,index~=nil) end
    end
    self.watching=index
    for _,event in ipairs(pageEvents[index] or {}) do FS:SetClientEventEnabled(self.events,event,true) end
end
function C:SettingsChanged() self:Apply(); self:RefreshSettings() end
function C:Initialize()
    self.events=CreateFrame("Frame")
    -- Binding changes may arrive while releasing overrides, even after disable.
    FS:RegisterClientEvent(self.events,"UPDATE_BINDINGS")
    self.events:SetScript("OnEvent",function(_,event,unit)
        if event=="UPDATE_BINDINGS" then
            if next(self.bindingKeys) or FS:IsModuleEnabled(self.name) then self:SyncBindings() end
            return
        end
        if event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
            if event=="PLAYER_ENTERING_WORLD" then self:InstallHooks() end
            if self.pending or self:IsOpen() or event=="PLAYER_ENTERING_WORLD" then self:Apply() else self:SyncBindings() end
            return
        end
        if not self:IsOpen() or not FS:IsModuleEnabled(self.name) then return end
        if event=="UI_SCALE_CHANGED" or event=="DISPLAY_SIZE_CHANGED" then self:LayoutText(); return end
        if self.page~=1 then
            if event=="PLAYER_LEVEL_UP" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="UPDATE_INVENTORY_DURABILITY" then self:RefreshCharacter(event)
            else self:QueueRecordRefresh() end
            return
        end
        if event=="BAG_UPDATE_COOLDOWN" or event=="SPELL_UPDATE_COOLDOWN" then self:RefreshCooldowns(); return end
        if event:sub(1,5)=="UNIT_" and (not H:Safe(unit) or (unit~="player" and unit~="pet")) then return end
        if (event=="UNIT_HEALTH" or event=="UNIT_POWER_UPDATE") and (self.sideMode~=4 or unit~="pet") then return end
        if event=="UNIT_PET" or event=="UNIT_MODEL_CHANGED" or event=="UNIT_PORTRAIT_UPDATE" or event=="PLAYER_EQUIPMENT_CHANGED" or (event=="UNIT_INVENTORY_CHANGED" and unit=="player") then self.modelUnit=nil end
        self:RefreshCharacter(event)
    end)
    self:Apply()
end
function C:CreateSettings(host)
    local f=CreateFrame("Frame",nil,host,"BackdropTemplate"); H:Skin(f); self.settings=f
    f:SetSize(892,420); f:SetPoint("TOPLEFT",24,FS.settingsTop); f:SetFrameLevel(host:GetFrameLevel()+30); f:EnableMouse(true)
    H:Button(f,FS.L.M_CHARACTER_BACK_TO_CONTROL_CENTER,20,-12,220,function() f:Hide() end)
    H:Label(f,FS.L.M_CHARACTER_CHARACTER_INFO_SETTINGS,260,-20,600)
    H:Label(f,FS.L.M_CHARACTER_A_CUSTOM_CHARACTER_WINDOW_WITH_SIX,20,-70,850)
    H:Button(f,FS.L.M_CHARACTER_MOVE_FRAMES,20,-130,400,function() FS.Layout:Start() end)
    H:Label(f,FS.L.M_CHARACTER_USE_THE_CHARACTER_MENU_BUTTON_OR,20,-190,850)
    H:Button(f,"Open Character",432,-130,400,function() self:settingsAction() end)
    f:Hide(); return f
end
function C:RefreshSettings() end
