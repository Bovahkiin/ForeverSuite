local _, FS = ...
local A = { name = "ActionBars", key = "actionBars", originals = {}, buttons = {}, movers = {} }; FS:RegisterModule(A.name, A)
local H = FS.HUD
local names = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7", "StanceBar", "PetActionBar", "PossessActionBar" }
A.options={
    {key="mouseover",label=FS.L.M_ACTIONBARS_MOUSEOVER_MODE_2},
    {key="fade",label=FS.L.M_ACTIONBARS_IDLE_OPACITY_2,values={100,50,10},format=function(value) return value.."%" end},
}
local function syncDecoration(f,state)
    local owner=state.visibility
    if not state.wanted or (owner.IsForbidden and owner:IsForbidden())
        or (state.anchor~=owner and state.anchor.IsForbidden and state.anchor:IsForbidden()) then
        if f:IsShown() then f:Hide() end
        return
    end
    local visible
    if owner.IsVisible then visible=owner:IsVisible() else visible=owner:IsShown() end
    if H:Safe(visible) then
        local shown=not not visible
        if f:IsShown()~=shown then f:SetShown(shown) end
        if not shown then return end
    end
    local alpha
    if owner.GetEffectiveAlpha then alpha=owner:GetEffectiveAlpha() else alpha=owner:GetAlpha() end
    if H:Safe(alpha) and f:GetAlpha()~=alpha then f:SetAlpha(alpha) end
    local level=math.max(0,state.anchor:GetFrameLevel()-1)
    if state.visibility~=state.anchor then level=math.max(level,state.visibility:GetFrameLevel()) end
    if f:GetFrameLevel()~=level then f:SetFrameLevel(level) end
    local strata=state.anchor.GetFrameStrata and state.anchor:GetFrameStrata() or "MEDIUM"
    if not f.GetFrameStrata or f:GetFrameStrata()~=strata then f:SetFrameStrata(strata) end
end
function A:CreateDecoration(anchor, visibility)
    -- Siblings under UIParent never enter a native bar's layout/child lists.
    local f=CreateFrame("Frame",nil,UIParent,"BackdropTemplate")
    f.fsSuiteStyle=true; f.ignoreInLayout=true; f.fsActionDecoration=true
    f:SetBackdrop(nil); f:EnableMouse(false); f:Hide()
    f:SetAllPoints(anchor)
    self.decorations=self.decorations or {}
    self.decorations[f]={anchor=anchor,visibility=visibility or anchor,wanted=false}
    if not self.decorationDriver then
        self.decorationDriver=CreateFrame("Frame",nil,UIParent)
        local elapsed=0
        self.decorationDriver:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt; if elapsed<.25 then return end; elapsed=0; self:SyncDecorations()
        end)
        self.decorationDriver:Hide()
    end
    return f
end
function A:SetDecorationShown(f,shown)
    local state=f and self.decorations and self.decorations[f]
    if state then
        local wanted=shown==true
        if state.wanted~=wanted then
            state.wanted=wanted
            self.wantedDecorations=(self.wantedDecorations or 0)+(wanted and 1 or -1)
            local enabled=self.wantedDecorations>0
            if self.decorationDriver:IsShown()~=enabled then self.decorationDriver:SetShown(enabled) end
        end
        syncDecoration(f,state)
    elseif f then f:SetShown(shown) end
end
function A:SyncDecorations()
    for f,state in pairs(self.decorations or {}) do syncDecoration(f,state) end
end
function A:NormalizeSettings()
    H:Normalize(FS.db.actionBars)
    local valid=false; for _,name in ipairs(self.styles or {"Minimal"}) do if FS.db.actionBars.style==name then valid=true end end
    if not valid then FS.db.actionBars.style="Minimal" end
    local fade=FS.db.actionBars.fade
    if fade~=100 and fade~=50 and fade~=10 then FS.db.actionBars.fade=100 end
end
function A:RefreshBarVisibility()
    local db=FS.db.actionBars
    local configured=self.active and (db.mouseover or db.fade<100)
    self.visibility=self.visibility or {}
    if not configured then
        for bar,state in pairs(self.visibility) do
            if not (bar.IsForbidden and bar:IsForbidden()) then
                local alpha=bar:GetAlpha()
                if H:Safe(alpha) and alpha==state.applied then bar:SetAlpha(state.base) end
            end
            self.visibility[bar]=nil
        end
        return
    end
    local bindings=FS.modules.Bindings
    local showAll=InCombatLockdown() or (bindings and bindings.quick and bindings.quick:IsShown())
        or (EditModeManagerFrame and FS.Tools:Call(EditModeManagerFrame.IsShown,EditModeManagerFrame)==true)
    for _,name in ipairs(names) do
        local bar=_G[name] or (name=="MainActionBar" and MainMenuBar)
        if bar and not (bar.IsForbidden and bar:IsForbidden()) then
            local alpha=bar:GetAlpha()
            if H:Safe(alpha) then
                local state=self.visibility[bar]
                if not state then state={base=alpha}; self.visibility[bar]=state
                elseif state.applied~=alpha then state.base=alpha; state.target=nil end
                local hovered=bar.IsMouseOver and bar:IsMouseOver()
                local factor=(showAll or (H:Safe(hovered) and hovered)) and 1 or db.mouseover and 0 or db.fade/100
                local target=state.base*factor
                if state.target~=target then
                    state.target=target
                    -- Keep the actual, possibly rounded, value separately.
                    -- Treating it as a new baseline would compound the fade.
                    if alpha~=target then bar:SetAlpha(target); alpha=bar:GetAlpha() end
                    state.applied=H:Safe(alpha) and alpha or target
                end
            end
        end
    end
end
function A:UpdateVisibilityDriver()
    self:RefreshBarVisibility()
    local db=FS.db.actionBars
    if self.events then
        self.events:SetScript("OnUpdate",self.active and (db.mouseover or db.fade<100) and self.visibilityUpdate or nil)
    end
end
-- Native bars belong to the client's secure layout manager. Never write its
-- runtime systemInfo, flags, anchors or methods from addon code.
function A:IsNativeBar(id)
    if id=="MainMenuBar" then return true end
    for _,name in ipairs(names) do if id==name then return true end end
    return false
end
function A:Remember(bar,name)
    if not self.originals[bar] then self.originals[bar]={art={},points=H:SavePoints(bar),scale=bar:GetScale()} end
    return self.originals[bar]
end
function A:OpenNativeLayout()
    if InCombatLockdown() then FS:Print(FS.L.M_ACTIONBARS_LEAVE_COMBAT_TO_EDIT_ACTION_BARS); return end
    if EditModeManagerFrame and ShowUIPanel then FS:CloseSettingsScreens(); ShowUIPanel(EditModeManagerFrame)
    else FS:Print(FS.L.M_ACTIONBARS_SET_ACTION_BAR_POSITION_AND_SIZE) end
end
function A:SkinButton(b, enabled, bar)
    if b.IsForbidden and b:IsForbidden() then return end
    if InCombatLockdown() then self.pending=true; return end
    -- The same button can be discovered via both the bar and its global name.
    local previous=self.buttons[b]
    if not enabled and not (previous and previous.owned) then return end
    if self.applying and previous and previous.skinPass==self.skinPass and (previous.slot or not bar) then return end
    if not previous or not previous.owned then
        local icon = b.icon or b.Icon or (b:GetName() and _G[b:GetName() .. "Icon"])
        local normal = b.GetNormalTexture and b:GetNormalTexture()
        local s = { button=b, icon = icon, normal = normal, alpha = normal and normal:GetAlpha(), art = {}, fonts={} }
        for _,key in ipairs({"HotKey","Count","Name"}) do
            local region=b[key]; if region and region.GetFont then s.fonts[region]={region:GetFont()} end
        end
        for _,key in ipairs({ "SlotArt", "SlotBackground", "Border" }) do
            local region=b[key]; if region then s.art[region]=region:GetAlpha() end
        end
        if icon and icon.GetTexCoord then s.coords = { icon:GetTexCoord() }; s.iconPoints=H:SavePoints(icon) end
        local border = previous and previous.border or self:CreateDecoration(b)
        s.slot=previous and previous.slot
        border.fsSuiteStyle=true; border.ignoreInLayout=true
        border:ClearAllPoints(); border:SetPoint("TOPLEFT",b,"TOPLEFT",-1,1); border:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",1,-1)
        border:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1)); border:EnableMouse(false)
        s.border = border; self.buttons[b] = s
    end
    local s = self.buttons[b]; s.skinPass=self.skinPass; s.owned=enabled; self:SetDecorationShown(s.border,enabled)
    if bar and not s.slot then
        -- Empty secure buttons can be hidden by the native grid policy. Their
        -- sibling slot follows the bar's visibility without joining its layout or
        -- forcing protected buttons to show or changing their visibility state.
        local slot=self:CreateDecoration(b,bar)
        slot:SetPoint("TOPLEFT",b,"TOPLEFT",-1,1); slot:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",1,-1)
        slot:SetFrameLevel(math.max(bar:GetFrameLevel(),b:GetFrameLevel()-1)); slot:EnableMouse(false)
        s.slot=slot
    end
    if s.slot then self:SetDecorationShown(s.slot,enabled) end
    if self.StyleTile then self:StyleTile(s.border,FS.db.actionBars.style,false); if s.slot then self:StyleTile(s.slot,FS.db.actionBars.style,true) end end
    if s.normal then s.normal:SetAlpha(enabled and 0 or s.alpha) end
    for region,alpha in pairs(s.art) do region:SetAlpha(enabled and 0 or alpha) end
    for region,font in pairs(s.fonts) do
        if enabled then region.fsFontModule="ActionBars"; FS:ApplyFont(region)
        else FS:ReleaseFont(region); region.fsFontModule=nil; if font[1] then region:SetFont(unpack(font)) end end
    end
    if s.icon then
        if enabled then s.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
        elseif s.coords then s.icon:SetTexCoord(unpack(s.coords)) end
    end
    if self.StyleIcon then self:StyleIcon(s.icon,b,FS.db.actionBars.style,enabled,s) end
    if (not self.applying or not enabled) and self.StyleFeedback then self:StyleFeedback(s,enabled,FS.Themes:Palette()) end
end
function A:ApplyBar(bar, name)
    if InCombatLockdown() then self.pending=true; return end
    local original = self:Remember(bar,name)
    for _, key in ipairs({ "EndCaps", "BorderArt", "BackgroundArt", "Background" }) do
        local region = bar[key]
        if region and region.SetAlpha then
            if original.art[region] == nil then original.art[region] = region:GetAlpha() end
            region:SetAlpha(self.active and 0 or original.art[region])
        end
    end
    local buttons = bar.actionButtons
    if buttons then for _, b in ipairs(buttons) do self:SkinButton(b, self.active,bar) end end
end
function A:StyleNativeBars()
    for _, name in ipairs(names) do
        local bar = _G[name]; if bar and not (bar.IsForbidden and bar:IsForbidden()) then self:ApplyBar(bar, name) end
    end
    if not MainActionBar and MainMenuBar and not (MainMenuBar.IsForbidden and MainMenuBar:IsForbidden()) then
        self:ApplyBar(MainMenuBar, "MainMenuBar")
    end
    -- Preserve every native button's handlers, attributes, bindings, cooldowns and paging.
    for _, prefix in ipairs({ "ActionButton", "MultiBarBottomLeftButton", "MultiBarBottomRightButton", "MultiBarRightButton", "MultiBarLeftButton", "MultiBar5Button", "MultiBar6Button", "MultiBar7Button", "StanceButton", "PetActionButton" }) do
        local rootName=prefix=="StanceButton" and "StanceBar" or prefix=="PetActionButton" and "PetActionBar"
            or prefix:gsub("Button$","")
        local root=prefix=="ActionButton" and (MainActionBar or MainMenuBar) or _G[rootName]
        for i = 1, 12 do local b = _G[prefix .. i]; if b then self:SkinButton(b, self.active,root) end end
    end
end
local barEvents={"PLAYER_ENTERING_WORLD","ADDON_LOADED","PLAYER_REGEN_DISABLED","EDIT_MODE_LAYOUTS_UPDATED"}
function A:SettingsChanged()
    self:NormalizeSettings()
    if InCombatLockdown() then
        self.pending=true
        if self.events then FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",true) end
        self:RefreshSettings(); return
    end
    local previous=self.active
    self.pending = false; self.active = FS:IsModuleEnabled(self.name)
    if self.events then
        FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",self.active)
        for _,event in ipairs(barEvents) do FS:SetClientEventEnabled(self.events,event,self.active) end
    end
    if not self.active and not previous then self:RefreshSettings(); return end
    self.skinPass=(self.skinPass or 0)+1
    if not self.active then self:ToggleMovers(false) end
    self.applying = true
    if self.active then
        self:StyleNativeBars()
    else
        -- Restore only previously styled objects, including pooled buttons
        -- no longer reachable through their old global name or action bar.
        for b in pairs(self.buttons) do self:SkinButton(b,false) end
        for _,saved in pairs(self.originals) do
            for region,alpha in pairs(saved.art) do
                if not (region.IsForbidden and region:IsForbidden()) then
                    local current=region:GetAlpha()
                    if H:Safe(current) and current==0 and H:Safe(alpha) then region:SetAlpha(alpha) end
                end
            end
        end
        for f in pairs(self.decorations or {}) do self:SetDecorationShown(f,false) end
    end
    if self.ApplyMenu then self:ApplyMenu() end
    if self.ApplyBagBar then self:ApplyBagBar() end
    if not self.active then self.originals={} end
    if self.ApplyAppearance then self:ApplyAppearance() end
    self.applying = false
    if FS.Layout then
        FS.Layout:Collect()
        for _,name in ipairs(names) do FS.Layout:Apply(name) end
        for _,name in ipairs({"MainMenuBar","MainMenu","BagsBar"}) do FS.Layout:Apply(name) end
    end
    self:UpdateVisibilityDriver()
    self:RefreshSettings()
    if FS.WindowManager then FS.WindowManager:UpdateExperience() end
end
function A:Initialize()
    self.events = CreateFrame("Frame")
    local elapsed=0
    self.visibilityUpdate=function(_,dt)
        elapsed=elapsed+dt
        if elapsed<.06 then return end
        elapsed=0; self:RefreshBarVisibility()
    end
    self.events:SetScript("OnEvent", function(_, event)
        if not self.active and event~="PLAYER_REGEN_ENABLED" then return end
        if event == "PLAYER_REGEN_DISABLED" then
            self:ToggleMovers(false)
            local bindings=FS.modules.Bindings
            if bindings and bindings.quick then bindings.quick:Hide() end
            self:RefreshBarVisibility()
        elseif event == "PLAYER_REGEN_ENABLED" then
            if self.pending then self:SettingsChanged() else self:RefreshBarVisibility() end
        elseif event == "PLAYER_ENTERING_WORLD" then self:SettingsChanged()
        elseif event == "ADDON_LOADED" then
            if self.menuActive and _G.MicroMenuContainer and self.nativeMenuContainer~=_G.MicroMenuContainer then self:ApplyMenu() end
            for _,name in ipairs(names) do local bar=_G[name]; if bar and not self.originals[bar] then self:SettingsChanged(); break end end
        elseif event == "EDIT_MODE_LAYOUTS_UPDATED" then
            if self.menuActive then self:SyncMenuContainer() end
            self:ApplyAppearance()
        end
    end)
    self:SettingsChanged()
end
function A:CreateSettings(host)
    local f = H:Settings(self, host, FS.L.M_ACTIONBARS_ACTION_BAR_AND_MENU_SETTINGS, FS.L.M_ACTIONBARS_FOREVERSUITE_SKIN_FOR_YOUR_NORMAL_ACTION)
    f.menu = H:Button(f, "", 450, -205, 400, function() FS.db.actionBars.menu = not FS.db.actionBars.menu; self:SettingsChanged() end)
    f.appearance=H:Button(f,"",20,-285,400,function() FS.Installer:ShowThemes() end)
    f.barStyle=H:Button(f,"",20,-205,400,function()
        for i,name in ipairs(self.styles) do if FS.db.actionBars.style==name then FS.db.actionBars.style=self.styles[i%#self.styles+1]; break end end
        self:SettingsChanged()
    end)
    H:SetHelp(f.barStyle,FS.L.M_ACTIONBARS_CHOOSE_MINIMAL_FLOATING_COMPACT_DOCK_OR)
    f.setup=H:Button(f,FS.L.M_ACTIONBARS_OPEN_GUIDED_SETUP,450,-285,400,function() FS.Installer:Show() end)
    f.mouseover=H:Button(f,"",20,-330,400,function()
        FS.db.actionBars.mouseover=not FS.db.actionBars.mouseover; self:UpdateVisibilityDriver(); self:RefreshSettings()
    end)
    f.fade=H:Button(f,"",450,-330,400,function()
        local db=FS.db.actionBars
        db.fade=({[100]=50,[50]=10,[10]=100})[db.fade] or 100
        self:UpdateVisibilityDriver(); self:RefreshSettings()
    end)
    f.quickBind=H:Button(f,FS.L.M_ACTIONBARS_QUICK_KEYBIND_MODE,20,-375,850,function() FS.modules.Bindings:OpenQuickBindings() end)
    H:SetHelp(f.mouseover,FS.Beginner:OptionHelp(self.name,"mouseover",self.options[1]))
    H:SetHelp(f.fade,FS.Beginner:OptionHelp(self.name,"fade",self.options[2]))
    H:SetHelp(f.quickBind,FS.L.M_ACTIONBARS_CLICK_AN_ACTION_BUTTON_THEN_PRESS)
    f.scale:Hide(); f.reset:Hide()
    f.move:SetText(FS.L.M_ACTIONBARS_GAME_ACTION_BAR_LAYOUT); FS.Widgets:ClickOnce(f.move,function() self:OpenNativeLayout() end)
    H:Label(f,FS.L.M_ACTIONBARS_ACTION_BAR_POSITION_AND_SIZE_USE,20,-265,850)
    return f
end
function A:RefreshSettings()
    H:RefreshSettings(self)
    local f=self.settings
    if not f then return end
    local db=FS.db.actionBars
    if f.menu then
        f.menu:SetText((FS.L.M_ACTIONBARS_MAIN_MENU:gsub(":%s*$","")))
        FS.Eclipse:Toggle(f.menu,db.menu==true)
    end
    if f.appearance then
        local current=FS.db.appearance
        f.appearance:SetText((FS.L.M_ACTIONBARS_APPEARANCE:gsub(":%s*$","")))
        FS.Eclipse:Value(f.appearance,current.community and current.community.name or FS.Themes:DisplayName(current.theme))
        f.barStyle:SetText((FS.L.M_ACTIONBARS_BAR_STYLE:gsub(":%s*$","")))
        -- Keep the old internal key for saved profiles and imported presets.
        FS.Eclipse:Value(f.barStyle,db.style=="Gold & cyan" and "Accent trim" or db.style)
    end
    if f.mouseover then
        f.mouseover:SetText((FS.L.M_ACTIONBARS_MOUSEOVER_MODE:gsub(":%s*$","")))
        FS.Eclipse:Toggle(f.mouseover,db.mouseover==true)
        f.fade:SetText((FS.L.M_ACTIONBARS_IDLE_OPACITY:gsub(":%s*$","")))
        FS.Eclipse:Value(f.fade,db.fade.."%")
    end
end
function A:ToggleMovers(show)
    self.moving=false
    if self.mover then self.mover:Hide() end
    if show then self:OpenNativeLayout() end
end
