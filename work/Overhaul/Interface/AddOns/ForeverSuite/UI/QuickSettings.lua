local _,FS=...
local W=FS.Workspace
local settings={
    {key="show",label="Minimap button",help="Show the ForeverSuite button on the minimap.",basic="Open the Control Center from your minimap."},
    {owner="Quests",key="tracker",label="Quest tracker",help="Show the ForeverSuite quest tracker.",basic="Follow quest objectives while you play."},
    {owner="Map",key="navigation",label="Waypoints",help="Enable waypoint navigation.",basic="Follow the arrow to your next destination."},
    {owner="GearAdvisor",key="tooltips",label="Gear scores",help="Show Gear Advisor scores in item tooltips."},
    {owner="LootFeed",key="showInCombat",label="Loot in combat",help="Show the loot feed during combat."},
    {key="mode",label="Performance mode",help="Use /fsbeta dynamic to change the mode or FPS threshold.",basic="Reduce background updates in combat."},
}
local function reference(s)
    if s.owner then return FS.modules[s.owner]:Data() end
    return s.key=="mode" and FS.db.dynamicPerformance or FS.db.minimap
end
local function change(s)
    if not FS.Beginner:Allowed() or (s.owner and not FS:IsModuleEnabled(s.owner)) then return end
    if s.key=="navigation" and not FS.Compatibility:RequestWaypointToggle() then return end
    local ref=reference(s)
    if s.key=="mode" then
        FS.Performance:DynamicAction(1,{id=ref.mode=="off" and (ref.lastMode or "adaptive") or "off"})
    else
        if not FS.Compatibility:ToggleWindowOption(s.owner,s.key) then ref[s.key]=not ref[s.key] end
        if s.owner then FS.modules[s.owner]:SettingsChanged() else FS:UpdateMinimapButton() end
    end
    FS.modules.Profiles:PersistCurrent()
    FS:RefreshConfig()
end
W.switches=settings
function W:QuickValue(s)
    local value=reference(s)[s.key]
    if s.key=="mode" then return value~="off" end
    return FS.Compatibility:WindowOption(s.owner,s.key,value)
end
function W:ChangeQuick(s)
    FS:SettingAction(change,s)
end
function W:ShowQuickSettings()
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat);return end
    if not FS.Beginner:Allowed() then return end
    FS:ShowWorkspacePage("quickSettings")
    -- Extra rows of pinned tools can push the switches below the fold.
    FS:ScrollConfig(FS.window.scrollMaximum or 0)
end
