local _,FS=...
local W,H=FS.Workspace,FS.HUD
local settings={
    {key="show",label="Minimap button",help="Show the ForeverSuite button on the minimap."},
    {owner="Quests",key="tracker",label="Quest tracker",help="Show the ForeverSuite quest tracker."},
    {owner="Map",key="navigation",label="Waypoints",help="Enable waypoint navigation."},
    {owner="GearAdvisor",key="tooltips",label="Gear scores",help="Show Gear Advisor scores in item tooltips."},
    {owner="LootFeed",key="showInCombat",label="Loot in combat",help="Show the loot feed during combat."},
    {key="mode",label="Performance mode",help="Cycle Dynamic Performance Mode. Use /fs dynamic to adjust the FPS threshold."},
}
local function reference(s)
    if s.owner then return FS.modules[s.owner]:Data() end
    return s.key=="mode" and FS.db.dynamicPerformance or FS.db.minimap
end
local function change(s)
    if not FS.Beginner:Allowed() or (s.owner and not FS:IsModuleEnabled(s.owner)) then return end
    local ref=reference(s)
    if s.key=="mode" then
        local modes=FS.Performance:DynamicReport()
        for i,row in ipairs(modes) do
            if row.id==ref.mode then FS.Performance:DynamicAction(1,modes[i%#modes+1]);break end
        end
    else
        ref[s.key]=not ref[s.key]
        if s.owner then FS.modules[s.owner]:SettingsChanged() else FS:UpdateMinimapButton() end
    end
    FS.modules.Profiles:PersistCurrent()
    FS:RefreshConfig()
end
local function at(frame,x,y)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT",x,-y)
end
function W:BuildQuickSettings(host)
    local f=CreateFrame("Frame",nil,host)
    self.quickSettings=f
    f:SetSize(852,1)
    f.title=FS.Widgets:Label(f,"ForeverSuiteFontLarge")
    f.title:SetJustifyH("LEFT")
    f.title:SetText("Quick Settings")
    at(f.title,0,5)
    f.find=H:Button(f,"Global Search",634,0,218,function() FS.Beginner:Search(FS.window.moduleQuery) end)
    f.buttons={}
    for i,s in ipairs(settings) do
        f.buttons[i]=H:Button(f,"",0,0,278,function() change(s) end)
    end
end
function W:LayoutQuickSettings(visible,y)
    local f=self.quickSettings
    f:SetShown(visible)
    if not visible then return y end
    at(f,24,y)
    local top=math.max(H:TextHeight(f.title,600,2)+8,H:FitButton(f.find,2))+10
    local height=32
    for i,s in ipairs(settings) do
        local enabled=not s.owner or FS:IsModuleEnabled(s.owner)
        local value=reference(s)[s.key]
        local state=s.key=="mode" and FS:Tr("DYN_"..value) or (value and "On" or "Off")
        local b=f.buttons[i]
        b:SetEnabled(enabled and not FS.databaseReadOnly)
        b:SetText(s.label.."  |  "..(enabled and state or "Disabled"))
        H:SetHelp(b,enabled and s.help or "Enable "..FS.Beginner:Title(s.owner).." in Modules first.")
        height=math.max(height,H:FitButton(b,3,32))
    end
    for i,b in ipairs(f.buttons) do
        at(b,(i-1)%3*287,top+math.floor((i-1)/3)*(height+8))
        b:SetHeight(height)
    end
    f:SetHeight(top+2*height+8)
    return y+f:GetHeight()+18
end
function W:ShowQuickSettings()
    if InCombatLockdown() then FS:Print(FS.Text.leaveCombat);return end
    if not FS.Beginner:Allowed() then return end
    FS:CreateConfigWindow()
    FS:ClearModuleFilter()
    FS:ShowWorkspacePage("tools")
    FS:ScrollConfig(0)
end
