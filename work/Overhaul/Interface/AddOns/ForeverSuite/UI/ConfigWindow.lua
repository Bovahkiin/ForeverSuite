local _, FS = ...
local WHITE = "Interface\\Buttons\\WHITE8X8"
local WINDOW_WIDTH, SIDEBAR_WIDTH, CONTENT_WIDTH = 1140, 216, 900
FS.settingsTop=-526
FS.moduleCardColors = {
    Bags={.12,.72,.86}, Vendor={.95,.68,.24}, Gear={.65,.45,.95},
    UnitFrames={.20,.80,.65}, ActionBars={.22,.52,1.00}, Nameplates={.95,.30,.30},
    Character={.92,.80,.46}, Profiles={.40,.65,.90},
    Workbench={.43,.75,.88},
    Mail={.88,.69,.36}, MinimapButtons={.28,.84,.96}, GearAdvisor={.71,.87,.49},
    TalentAdvisor={.75,.61,.95}, LootFeed={.94,.69,.32},
    Map={.46,.78,.29}, Quests={.98,.86,.22}, Loot={1.00,.46,.17}, Buffs={.14,.88,.78},
    Cooldowns={.91,.39,.78}, Combat={1.00,.38,.49}, Professions={.77,.56,.38}, AuctionHouse={.74,.90,.23},
    Social={.70,.63,1.00}, Chat={.91,.73,.90}, Guild={.38,.74,.58}, QoL={.98,.58,.72}, Bank={.52,.90,.70}, Bindings={.70,.79,.88},
}
local function text(parent, value, x, y, width, font)
    local f = FS.Widgets:Label(parent, font or "ForeverSuiteFontSmall")
    f:SetPoint("TOPLEFT", x, y); f:SetWidth(width); f:SetJustifyH("LEFT"); f:SetText(value)
    return f
end
local function button(parent, value, width, action, navigate)
    local f = CreateFrame("Button", nil, parent, "BackdropTemplate")
    f:EnableMouse(true)
    if f.SetMouseClickEnabled then f:SetMouseClickEnabled(true) end
    -- Clicks are registered by FS.Widgets:ClickOnce below.
    f:SetSize(width, 28)
    local label = f:CreateFontString(nil, "OVERLAY", "ForeverSuiteFontSmall")
    f.fsLabel=label
    label:SetPoint("CENTER"); f:SetFontString(label); f:SetText(value)
    FS.Eclipse:StyleButton(f)
    FS.Widgets:ClickOnce(f, function(...)
        if navigate then return FS:NavigateAction(action, ...) end
        return FS:SettingAction(action, ...)
    end,{noHighlight=true})
    return f
end
function FS:DisableAllModules()
    if InCombatLockdown() or self.modules.Vendor.busy then
        self:Print("Leave combat and finish vendor actions before disabling all modules."); return false
    end
    local f=self.window; if not f or not f.moduleOrder then return false end
    if self.databaseReadOnly then return false end
    local batch={}
    for _,name in ipairs(f.moduleOrder) do
        -- Conflicts suppress runtime activity but do not clear the saved intent.
        local module=self.modules[name]
        local settings=module.key and self.db[module.key] or self.db.modules
        local key=module.key and "enabled" or name
        if settings[key]~=false then self:SetModuleEnabled(name,false,batch) end
    end
    self.modules.Profiles:PersistCurrent()
    self:RefreshModuleViews()
    for _,name in ipairs(batch) do self.Plugins:Emit("module",name,self:IsModuleEnabled(name)) end
    self:Print("All modules disabled. Settings are kept; enable individual cards or use Undo last setting.")
    return true
end
-- Secure game frames keep UIParent as their parent and anchor. The Control
-- Center must remain usable in combat even when a secure button was open.
local deferred,afterCombat={}
local releaseTool
local function deferRelease(page)
    if not (page.fsToolDock and InCombatLockdown()) then return false end
    deferred[page]=true
    if not afterCombat then
        afterCombat=CreateFrame("Frame")
        afterCombat:SetScript("OnEvent",function(self)
            if InCombatLockdown() then return end
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            for frame in pairs(deferred) do
                deferred[frame]=nil
                if frame:IsShown() then frame:Hide() end
                releaseTool(frame)
            end
        end)
    end
    afterCombat:RegisterEvent("PLAYER_REGEN_ENABLED")
    return true
end
function FS:HideToolPage(page)
    -- Secure windows defer the hide itself. Ordinary pages hide now, but
    -- restoring their parent and anchors must also wait for combat to end.
    if page.fsToolDock and page.fsToolDock.independent and deferRelease(page) then return end
    page:Hide()
end
function FS:FitDockedTool(page)
    local f=self.window
    if not page or not f or f.embeddedPage~=page or not page.fsToolDock or not page.fsToolDock.independent
        or InCombatLockdown() or page.fsToolFitting then return end
    local host=f.bodyScroll
    local x,y=host:GetCenter()
    if not x or not y or host:GetWidth()<=0 or host:GetHeight()<=0 then return end
    local ratio=host:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local scale=ratio*math.min(1,(host:GetWidth()-8)/math.max(1,page:GetWidth()),
        (host:GetHeight()-8)/math.max(1,page:GetHeight()))
    if scale<=0 then return end
    page.fsToolFitting=true
    if page:GetScale()~=scale then page:SetScale(scale) end
    page:ClearAllPoints()
    page:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x*ratio/scale,y*ratio/scale)
    page.fsToolFitting=nil
end
function FS:ClearEmbedded(keepConfig)
    local f=self.window
    if f and f.embeddedPage then
        local page=f.embeddedPage
        f.embeddedPage=nil; f.embeddedSection=nil
        if keepConfig and f.libraryReturnOffset then f.scrollOffset=f.libraryReturnOffset end
        f.libraryReturnOffset=nil
        if self.settingsScreen==page then self.settingsScreen=nil end
        self:HideToolPage(page)
    end
    if f then f.activeSection=f.workspacePage or "tools" end
    if keepConfig and f and f:IsShown() then
        self:RefreshConfig()
    end
end
-- A live tool can also be opened independently or as a drawer beside a
-- game window. Borrow it only for the lifetime of the Control Center page.
function FS:UseToolPage(panel,inCenter)
    if inCenter==false or panel.fsContextHost or self.Context and self.Context.pendingHost then return false end
    return inCenter==true or self.window and self.window:IsShown()
end
releaseTool=function(page)
    local old=page.fsToolDock
    if not old then return end
    if deferRelease(page) then return end
    deferred[page]=nil
    local f=FS.window
    page.fsToolDock=nil
    page.fsEmbeddedInConfig=nil
    if page:IsShown() then page:Hide() end
    page:ClearAllPoints()
    if page:GetParent()~=old.parent then page:SetParent(old.parent) end
    page:SetFrameStrata(old.strata); page:SetFrameLevel(old.level)
    page:SetClampedToScreen(old.clamped)
    page:SetScale(old.scale)
    if not old.independent then page:SetWidth(old.width) end
    FS.HUD:RestorePoints(page,old.points)
    if old.control then
        page.control:SetText(old.control)
        FS.Eclipse:StyleButton(page.control,"Home")
    end
    if page.fsEclipseRole then FS.Eclipse:Surface(page,page.fsEclipseRole) end
    if f and f.embeddedPage==page then
        -- Direct Hide, Escape or a disabled module can also close a live tool.
        f.embeddedPage=nil; f.embeddedSection=nil
        f.activeSection=f.workspacePage
        f.scrollOffset=f.libraryReturnOffset or 0
        f.libraryReturnOffset=nil
        if f:IsShown() then FS:RefreshConfig() end
    end
end
local function dockTool(page,center,title,independent)
    local clamped=true
    if page.IsClampedToScreen then clamped=page:IsClampedToScreen() end
    page.fsToolDock={parent=page:GetParent(),points=FS.HUD:SavePoints(page),scale=page:GetScale(),independent=independent,
        strata=page:GetFrameStrata(),level=page:GetFrameLevel(),width=page:GetWidth(),clamped=clamped,title=title}
    if not page.fsToolHooked then
        page:HookScript("OnHide",releaseTool)
        page.fsToolHooked=true
    end
    page:SetClampedToScreen(false)
    page:SetFrameStrata(center:GetFrameStrata())
    page:SetFrameLevel(center.bodyContent:GetFrameLevel()+4)
    if page.fsToolName and page.control then
        page.fsToolDock.control=page.control:GetText()
        page.control:SetText("Back")
        FS.Eclipse:StyleButton(page.control,"Chevron")
    end
end
function FS:ShowToolPage(panel,title,independent)
    if not panel or InCombatLockdown() then return false end
    if deferred[panel] then releaseTool(panel) end
    local f=self:CreateConfigWindow()
    if f.embeddedPage==panel and panel.fsToolDock then return true end
    return self:ShowEmbedded(panel,f.embeddedSection or f.section or f.workspacePage,title or "Tools",independent)
end
function FS:ShowEmbedded(panel,section,toolTitle,independent)
    if not panel then return false end
    if InCombatLockdown() and (FS.modules.Character:IsOpen() or (CharacterFrame and CharacterFrame:IsShown())) then self:Print("Leave combat to switch windows."); return false end
    local f=self:CreateConfigWindow()
    if self.Layout then self.Layout:Register("ControlCenter",f,"Control Center") end
    if self.Layout and self.Layout.active then self.Layout:Stop() end
    -- Retain the browsing position through nested tool and module settings.
    if not f.embeddedPage and f:IsShown() and (f.section=="library" or toolTitle) then
        f.libraryReturnOffset=f.scrollOffset
    end
    local previous=f.embeddedPage
    f.quickSettingsView=nil
    f.embeddedPage=nil
    if previous and previous~=panel then self:HideToolPage(previous) end
    self:CloseOtherWindows(f,nil,toolTitle and panel)
    for _,module in self:EachModule() do if module.ToggleMovers then module:ToggleMovers(false) end end
    f.embeddedPage=panel
    f.embeddedSection=section or f.workspacePage or "modules"
    f.activeSection=f.embeddedSection
    if toolTitle then dockTool(panel,f,toolTitle,independent) end
    panel.fsEmbeddedInConfig=true
    if not independent then
        if panel:GetParent()~=f.bodyContent then panel:SetParent(f.bodyContent) end
        panel:SetScale(1)
        if not toolTitle or panel.fsEclipseRole then
            if panel.SetBackdropColor then panel:SetBackdropColor(0,0,0,0) end
            if panel.SetBackdropBorderColor then panel:SetBackdropBorderColor(0,0,0,0) end
        end
        panel:ClearAllPoints(); panel:SetPoint("TOPLEFT",0,-4)
    end
    if not panel:IsShown() then panel:Show() end
    f.scrollOffset=0
    f:Show()
    self:LayoutConfigText()
    return true
end
function FS:SetModuleFilter(query,mode)
    local f=self.window; if not f then return end
    query=type(query)=="string" and query:lower():match("^%s*(.-)%s*$") or f.moduleQuery or ""
    mode=mode or f.moduleFilter or "All"
    if mode~="All" and mode~="Enabled" and mode~="Disabled" then mode="All" end
    f.moduleQuery=query; f.moduleFilter=mode; f.scrollOffset=0
    if query~="" then f.quickSettingsView=nil end
    f.searchFilter=nil
    f.cardPage=1
    if query~="" and f.embeddedPage then self:ClearEmbedded(false) end
    self:RefreshConfig(true)
end
function FS:ClearModuleFilter()
    local f=self.window; if not f then return end
    f.filterUpdating=true; f.moduleSearch:SetText(""); f.filterUpdating=false
    self:SetModuleFilter("","All"); f.moduleSearch:ClearFocus()
end
function FS:ShowWorkspacePage(page)
    local f=self:CreateConfigWindow()
    local embedded=f.embeddedPage
    self:ClearEmbedded(false)
    local sections={home="tools",tools="tools",quickSettings="tools",allTools="library",essentials="library",pinnedTools="library",
        library="library",dashboard="widgets",widgets="widgets",settings="settings",general="settings",modules="modules",profiles="profiles"}
    local section=sections[page] or "tools"
    local wasSearching=f.moduleQuery~=""
    f.filterUpdating=true; f.moduleSearch:SetText(""); f.moduleSearch:ClearFocus(); f.filterUpdating=false
    f.moduleQuery=""; f.searchFilter=nil
    if f.workspacePage and not wasSearching and not embedded and not f.quickSettingsView then
        f.sectionScrollOffsets[f.workspacePage]=f.scrollOffset or 0
    end
    f.quickSettingsView=page=="quickSettings" and self.db.setup.advancedModules~=true
    f.workspacePage=section; f.activeSection=section
    f.scrollOffset=f.sectionScrollOffsets[section] or 0
    if page=="allTools" or page=="essentials" or page=="pinnedTools" then
        f.libraryFilter=page=="allTools" and "All" or page=="pinnedTools" and "Pinned" or "Essentials"
        f.scrollOffset=0
    elseif section=="library" and self.db.setup.advancedModules~=true and f.libraryFilter~="Pinned" then
        f.libraryFilter="Essentials"; f.scrollOffset=0
    end
    if not f:IsShown() then self:ShowConfig() else self:RefreshConfig() end
    self:ScrollConfig(f.scrollOffset)
end
function FS:ShowGameWindowSettings()
    self:ShowWorkspacePage("settings")
    self:ScrollConfig(0)
end
function FS:RefreshGameWindows()
    self.GamePanels:Sync()
    self.NativeWindows:Refresh()
    self.Style:Tooltips()
    self.modules.Bank:RefreshBankTheme()
    self.Compatibility:QueueConflictScan()
end
function FS:FilterModuleCards()
    local f=self.window; local names={}; local tokens={}
    for token in (f.moduleQuery or ""):gmatch("%S+") do tokens[#tokens+1]=token end
    for _,name in ipairs(f.moduleOrder) do
        local card=f.cards[name]; local enabled=self:IsModuleEnabled(name)
        local match=f.moduleFilter=="All" or (f.moduleFilter=="Enabled" and enabled) or (f.moduleFilter=="Disabled" and not enabled)
        for _,token in ipairs(tokens) do if not card.searchText:find(token,1,true) then match=false; break end end
        if match then names[#names+1]=name; card.page=1; card.position=#names-1
        else card.page=0 end
    end
    f.filteredNames=names; f.filteredCount=#names; f.filteredPages=1; f.cardPage=1
end
function FS:PaintModuleCard(name)
    local card=self.window and self.window.cards[name]
    if card then self.Eclipse:PaintCard(card,self:IsModuleEnabled(name)) end
end
function FS:PaintControlCenter()
    if self.window and self.window.eclipse then self.Eclipse:Paint(self.window) end
end
function FS:CreateConfigWindow()
    if self.window then return self.window end
    local frame = CreateFrame("Frame", "ForeverSuiteConfigWindow", UIParent, "BackdropTemplate")
    self.window = frame
    frame.workspacePage = "tools"; frame.activeSection="tools"; frame.sectionScrollOffsets={}
    frame:SetSize(WINDOW_WIDTH, 760)
    frame.sidebarWidth=SIDEBAR_WIDTH; frame.contentLeft=SIDEBAR_WIDTH; frame.contentWidth=CONTENT_WIDTH
    frame:SetScale(math.min(1, (UIParent:GetWidth() - 32) / WINDOW_WIDTH, (UIParent:GetHeight() - 32) / 760))
    frame:SetPoint("CENTER", UIParent, "CENTER", self.db.window.x, self.db.window.y)
    frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true); frame:SetMovable(true)
    frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    frame.fsThemeTransparent=true
    frame:SetScript("OnDragStart", function(f) f.draggingCenter=true; f:StartMoving() end)
    frame:SetScript("OnDragStop", function(f)
        f.draggingCenter=nil
        f:StopMovingOrSizing()
        self:FitDockedTool(f.embeddedPage)
        local x, y = f:GetCenter(); local ux, uy = UIParent:GetCenter()
        local scale = (f.GetEffectiveScale and UIParent.GetEffectiveScale) and (f:GetEffectiveScale() / UIParent:GetEffectiveScale()) or 1
        if x and y and ux and uy then FS.db.window.x, FS.db.window.y = x * scale - ux, y * scale - uy end
    end)
    frame:SetScript("OnHide", function(f)
        f.draggingCenter=nil
        f:StopMovingOrSizing()
        f.libraryReturnOffset=nil
        if f.quickSettingsView then f.quickSettingsView=nil; f.scrollOffset=0 end
        self.Beginner:AdvancedBottom(f)
        if f.embeddedPage then
            local page=f.embeddedPage; f.embeddedPage=nil; f.embeddedSection=nil
            if self.settingsScreen==page then self.settingsScreen=nil end
            self:HideToolPage(page)
        end
    end)
    frame.profiles=self.modules.Profiles:CreateBar(frame)
    frame.moduleQuery=""; frame.moduleFilter="All"
    frame.moduleSearch=CreateFrame("EditBox",nil,frame,"BackdropTemplate"); frame.moduleSearch.fsThemeTransparent=true
    frame.moduleSearch:SetAutoFocus(false); frame.moduleSearch:SetMaxLetters(100); frame.moduleSearch:SetTextInsets(12,12,0,0); FS:ApplyFont(frame.moduleSearch,14)
    frame.moduleSearch:SetText("")
    frame.searchHint=text(frame.moduleSearch,self:Tr("CC_SEARCH_HINT"),12,-8,270); frame.searchHint:SetTextColor(.5,.65,.75)
    frame.moduleSearch:SetScript("OnTextChanged",function(b)
        if frame.filterUpdating then return end
        self:SetModuleFilter(b:GetText())
    end)
    frame.moduleSearch:SetScript("OnEscapePressed",function() self:ClearModuleFilter() end)
    frame.moduleSearch:SetScript("OnEnterPressed",function(b)
        b:ClearFocus()
        if frame.moduleQuery~="" then FS.Beginner:Search(frame.moduleQuery) end
    end)
    frame.clearModuleSearch=button(frame,self:Tr("TEXT_CLEAR"),140,function() self:ClearModuleFilter() end,true)
    frame.moduleFilterButton=button(frame,self:Tr("CC_ALL_MODULES"),260,function()
        local nextMode={All="Enabled",Enabled="Disabled",Disabled="All"}; self:SetModuleFilter(nil,nextMode[frame.moduleFilter])
    end,true)
    frame.emptyModules=text(frame,self:Tr("CC_EMPTY_MODULES"),24,-200,850)
    frame.emptyModules:SetJustifyH("CENTER"); frame.emptyModules:Hide()
    frame.cards = {}
    local modules = {
        { name = "Bags", title = "Bags & Stock", detail = "Organize bags and keep items safe" },
        { name = "Vendor", title = "Vendor & Junk", detail = "Sell junk, repair gear and buy supplies" },
    }
    modules[#modules + 1] = { name = "Gear", title = "Gear & Durability", detail = "Inspect equipment and repair status" }
    modules[#modules + 1] = { name = "UnitFrames", title = "Unit Frames", detail = "Player and target health at a glance" }
    modules[#modules + 1] = { name = "ActionBars", title = "Action Bars & Menu", detail = "Clean buttons and a compact main menu" }
    modules[#modules + 1] = { name = "Nameplates", title = "Nameplates", detail = "Clear health bars above units" }
    modules[#modules + 1] = { name = "Character", title = "Character Info", detail = "Equipment, reputation, skills and more" }
    local additions={
        {"Map","Map","Coordinates, pins and instance details"},
        {"Quests","Quests","Objectives and optional quest convenience"},
        {"Loot","Loot","Fast loot, recent drops and roll choices"},
        {"LootFeed","Loot Feed","Loot, currency, reputation and skill-up notifications"},
        {"Buffs","Buffs","Buffs, debuffs and missing buff reminders"},
        {"Cooldowns","Cooldowns","Your spells, interrupts and defensives"},
        {"Combat","Combat","Group damage, healing and combat summaries"},
        {"Professions","Professions","Recipes and required materials"},
        {"AuctionHouse","Auction House","Observed prices and shopping list"},
        {"Chat","Chat","Chat panels, text and message display"},
        {"Social","Social","Contacts and friends list tools"},
        {"Guild","Guild","Guild members and community tools"},
        {"QoL","Leveling & QoL","Level progress and convenient tools"},
        {"Bank","Bank","Search bank tabs and move stacks between your bank and bags"},
        {"Bindings","Key Bindings","Choose keys for action, stance and pet bars"},
        {"Mail","Mail","Read mail and collect attachments or money"},
        {"MinimapButtons","Addon Buttons","Collect minimap addon buttons in one tray"},
        {"GearAdvisor","Gear Advisor","Compare equipment with customizable stat weights"},
        {"TalentAdvisor","Talent Advisor","Plan talents and match gear advice to your build"},
    }
    for _,d in ipairs(additions) do modules[#modules+1]={name=d[1],title=d[2],detail=d[3]} end
    frame.cardCount=#modules; frame.cardPage=1; frame.moduleOrder={}
    for i, data in ipairs(modules) do
        frame.moduleOrder[#frame.moduleOrder+1]=data.name
        local name=data.name
        frame.cards[name]=self.Eclipse:ModuleCard(frame,data,i)
        local module=self.modules[name]
        local terms={data.name,data.title,data.detail,type(module.description)=="string" and module.description or ""}
        for _,option in ipairs(module.options or {}) do if type(option.label)=="string" then terms[#terms+1]=option.label end end
        local aliases={Combat="dps hps damage healing",QoL="xp experience",Bindings="hotkeys shortcuts",ActionBars="hotkeys buttons"}
        terms[#terms+1]=aliases[name] or ""
        terms[#terms+1]=FS.Beginner:SearchText(name)
        frame.cards[name].searchText=table.concat(terms," "):lower()
    end
    frame.modulesHeading=text(frame,"Modules",24,-160,850,"ForeverSuiteFontNormal")
    frame.profilesHeading=text(frame,"Profiles",24,-200,850,"ForeverSuiteFontNormal")
    frame.profilesHeading.fsFace=self.boldFont; self:ApplyFont(frame.profilesHeading,18)
    frame.minimap = self.Eclipse:Preference(frame,self.L.MINIMAP,function() return self.db.minimap.show end, function(value)
        self.db.minimap.show = value; self:UpdateMinimapButton()
    end)
    frame.welcome = self.Eclipse:Preference(frame,self.L.WELCOME,function() return self.db.welcome end, function(value) self.db.welcome = value end)
    frame.gameWindows = self.Eclipse:Preference(frame,"FS2 game windows",function() return self.db.extras.nativeWindows~=false end,function(value)
        self.db.extras.nativeWindows=value
        self:RefreshGameWindows()
    end)
    self.HUD:SetHelp(frame.gameWindows,"Use FS2 for supported game windows, NPC interactions, popups and tooltips. Turn this off to use game controls.")
    frame.typography=button(frame,self:Tr("CC_TEXT_AND_FONTS"),250,function() FS.Typography:Show() end,true); frame.typography:SetPoint("TOPLEFT",24,-740)
    frame.setup=button(frame,self:Tr("CC_SETUP"),SIDEBAR_WIDTH-32,function() FS.Installer:Show() end,true)
    frame.appearance=button(frame,self:Tr("CC_APPEARANCE"),250,function() self:ShowThemePicker() end,true)
    frame.tools=button(frame,"Global Search",290,function() FS.Beginner:Search(frame.moduleQuery) end,true)
    frame.undo=button(frame,self:Tr("CC_UNDO"),290,function() FS.Extensions:Undo() end)
    frame.conflicts=button(frame,"Addon conflicts",250,function() FS.Compatibility:ShowConflicts(false) end,true)
    self.HUD:SetHelp(frame.conflicts,"Choose who manages waypoints, nameplates and other overlapping features.")
    frame.recovery=button(frame,self:Tr("CC_HELP_LAYOUT"),290,function() FS.Beginner:ShowRecovery() end,true)
    frame.tour=button(frame,self:Tr("CC_QUICK_TOUR"),SIDEBAR_WIDTH-32,function() FS.Beginner:ShowTour() end,true)
    frame.favorites=button(frame,self:Tr("CC_FAVORITE_SETTINGS"),290,function() FS.modules.Workbench:Choose("Favorites") end,true)
    frame.nextSteps=button(frame,self:Tr("CC_NEXT_STEPS"),250,function() FS.modules.Workbench:Choose("Next steps") end,true)
    frame.layoutPresets=button(frame,self:Tr("CC_LAYOUT_PRESETS"),SIDEBAR_WIDTH-32,function() FS.Installer:ShowLayouts() end,true)
    frame.disableAll=button(frame,self:Tr("CC_DISABLE_ALL"),290,function() self:DisableAllModules() end)
    frame.disableAll:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine(self:Tr("CC_DISABLE_ALL"))
        GameTooltip:AddLine("Includes every module in the list. Settings and profiles are kept. Undo last setting restores the previous module choices.",.8,.9,1,true); GameTooltip:Show()
    end)
    frame.disableAll:SetScript("OnLeave",function() GameTooltip:Hide() end)
    frame.reset = button(frame, "", 160, function() self:ResetDatabase(); if frame.settings then self.modules.Bags:RefreshSettings(true, frame.settings) end; self.modules.Gear:Refresh() end)
    frame.reload = button(frame, self:Tr("CC_RELOAD_UI"), 160, function() ReloadUI() end, true)
    frame.patchLog = button(frame,self:Tr("CC_PATCH_LOG"),160,function() self:ShowPatchLog() end,true)
    frame.credits = button(frame,self:Tr("CC_CREDITS"),160,function() self:ShowCredits() end,true)
    self:CreateConfigViewport(frame)
    self.Workspace:Build(frame)
    self.Eclipse:Build(frame)
    UISpecialFrames[#UISpecialFrames + 1] = "ForeverSuiteConfigWindow"
    frame:Hide(); self:RefreshConfig(); return frame
end
function FS:LayoutConfigText()
    local f=self.window; if not f or not f.cards then return end
    local function size(r) local _,n=r:GetFont(); return n or 14 end
    local function place(r,x,y,w,lines)
        r:ClearAllPoints(); r:SetPoint("TOPLEFT",x,-y); r:SetWidth(w)
        if r.SetMaxLines then r:SetMaxLines(lines or 2) end
        local n=size(r); local value=r:GetText() or ""
        local width=r.GetUnboundedStringWidth and r:GetUnboundedStringWidth() or #value*n*.65
        local rows=math.min(lines or 2,math.max(1,math.ceil(width/w)))
        local h=rows*(n+3); r:SetHeight(h); return h
    end
    local section=f.workspacePage or "tools"
    if f.moduleQuery~="" and section~="modules" then section="library" end
    local name,advanced=self.Eclipse:Header(f,section)
    local visible=f.embeddedPage or section
    if f.rendered~=visible then
        for _,node in ipairs(f.bodyNodes) do node:Hide() end
        if f.workspaceHost then f.workspaceHost:Hide() end
        if f.profiles then f.profiles:Hide() end
        f.rendered=visible
    end
    if self.modules.Profiles and self.modules.Profiles.panel and (section~="profiles" or f.embeddedPage) then self.modules.Profiles.panel:Hide() end
    local contentBottom=18
    local bottom=self.Beginner:AdvancedBottom(f,advanced and name or nil,f.embeddedPage)
    if f.embeddedPage and f.embeddedPage.fsToolDock and f.embeddedPage.fsToolDock.independent then
        f.title:SetText(f.embeddedPage.fsToolDock.title)
    elseif f.embeddedPage and f.embeddedPage:IsShown() then
        local page=f.embeddedPage
        local scale=page.fsToolDock and math.min(1,f.contentWidth/math.max(1,page:GetWidth())) or 1
        page:SetScale(scale); page:ClearAllPoints()
        if page.fsToolDock then
            page:SetPoint("TOP",f.bodyContent,"TOP",0,-4/scale)
            if not page.heading then f.title:SetText(page.fsToolDock.title) end
        else page:SetPoint("TOPLEFT",0,-4) end
        contentBottom=bottom or math.max(18,(page:GetHeight() or 400)*scale+16)
    else
        if section=="tools" then
            contentBottom=self.Eclipse:Home(f,advanced)
        elseif section=="library" then
            contentBottom=self.Eclipse:Library(f)
        elseif section=="widgets" then
            contentBottom=self.Workspace:ShowWidgets()
        elseif section=="settings" then
            contentBottom=self.Eclipse:Settings(f)
        elseif section=="modules" then
            contentBottom=self.Eclipse:Modules(f)
        elseif section=="profiles" then
            f.profilesHeading:Show(); f.profiles:Show()
            f.profilesHeading:SetText("Switch or save a profile")
            local y=18+place(f.profilesHeading,24,18,852,1)+12
            self.modules.Profiles:LayoutBar(y)
            local panelTop=y+f.profiles:GetHeight()+12
            local panelHeight=self.modules.Profiles:LayoutPanel(panelTop)
            contentBottom=panelHeight>0 and (panelTop+panelHeight+16) or (y+f.profiles:GetHeight()+20)
        end
    end
    self:FitConfigViewport(74,contentBottom)
end
function FS:RefreshConfig(filterOnly)
    if not filterOnly then self:PaintControlCenter() end
    local frame=self.window; if not frame then return end
    if filterOnly and frame.workspacePage~="modules" then
        -- Typing in the tool library doesn't change any module switches.
        self:LayoutConfigText()
        return
    end
    frame.reset:SetText(self.L.RESET); frame.appearance:SetText("Theme: "..self.Themes:DisplayName(self.db.appearance.theme))
    if not filterOnly then self.modules.Profiles:RefreshSettings() end
    self:FilterModuleCards()
    for name,card in pairs(frame.cards) do
        if card.page~=1 then card.hovered=false end
        if not filterOnly then self:PaintModuleCard(name) end
    end
    frame.clearModuleSearch:SetEnabled(frame.moduleQuery~="" or frame.moduleFilter~="All")
    frame.emptyModules:Hide()
    local labels={All="All modules",Enabled="Enabled only",Disabled="Disabled only"}
    frame.moduleFilterButton:SetText(labels[frame.moduleFilter])
    frame.modulesHeading:SetText("Modules  |  "..tostring(frame.filteredCount or 0))
    self:LayoutConfigText()
    if filterOnly then return end
    if frame.settings then self.modules.Bags:RefreshSettings(false,frame.settings) end
    self.modules.Gear:RefreshSettings()
    for _,name in ipairs({"UnitFrames","ActionBars","Nameplates"}) do self.modules[name]:RefreshSettings() end
end
function FS:ShowThemePicker()
    local frame=self:CreateConfigWindow()
    local H=self.HUD
    local p=self.themePicker
    local entries={
        {name="Celestial Titan",index=1,desc="Amethyst light on midnight ink. The signature palette of ForeverSuite."},
        {name="Void Forge",index=2,desc="Burnished gold highlights and warm charcoal."},
        {name="Emerald Dream",index=3,desc="Cool sea glass accents on deep green slate."},
        {name="Die-Hard Minimalist",index=4,desc="Glacier blue highlights on inky navy."},
        {name="Legacy",index=nil,desc="A quiet monochrome palette with silver highlights."},
    }
    if not p then
        p=CreateFrame("Frame",nil,frame.bodyContent,"BackdropTemplate")
        self.themePicker=p
        p:SetSize(860,480)
        p.back=H:Button(p,"Back",24,-14,170,function() self:ClearEmbedded(true) end)
        p.setupBtn=H:Button(p,"Preview themes",206,-14,190,function() self.Installer:ShowThemes() end)
        p.community=H:Button(p,self:Tr("MARKET_TITLE"),410,-14,244,function() self.Community:ShowThemes() end)
        p.editor=H:Button(p,"Theme Editor",666,-14,170,function() self.ThemeEditor:Show() end)
        p.heading=H:Label(p,"Themes",24,-56,420,"ForeverSuiteFontLarge")
        p.hint=H:Label(p,"Choose an appearance theme. Changes apply immediately across all ForeverSuite windows, bars, minimap and unit frames.",24,-82,812)
        p.cards={}
        for i,entry in ipairs(entries) do
            local col=(i-1)%2; local row=math.floor((i-1)/2)
            local card=CreateFrame("Button",nil,p,"BackdropTemplate")
            card:SetSize(400,104)
            card:SetPoint("TOPLEFT",24+col*412,-124-row*116)
            card:SetBackdrop({bgFile=WHITE,edgeFile=WHITE,edgeSize=1})
            card:EnableMouse(true)
            if card.SetMouseClickEnabled then card:SetMouseClickEnabled(true) end
            card.swatches={}
            for s=1,3 do
                local sw=card:CreateTexture(nil,"ARTWORK")
                sw:SetSize(22,12)
                sw:SetPoint("TOPRIGHT",-14-(3-s)*26,-14)
                card.swatches[s]=sw
            end
            card.title=H:Label(card,self.Themes:DisplayName(entry.name),16,-12,260,"ForeverSuiteFontLarge")
            card.status=H:Label(card,"",16,-36,200)
            card.desc=H:Label(card,entry.desc,16,-56,368)
            card.themeName=entry.name
            card.themeIndex=entry.index
            FS.Widgets:ClickOnce(card,function()
                self.Themes:Set(entry.name)
                if self.modules.Profiles then self.modules.Profiles:PersistCurrent() end
                self:RefreshThemePicker()
                self:RefreshConfig()
            end)
            p.cards[i]=card
        end
        p:SetHeight(124+math.ceil(#entries/2)*116+14)
    end
    self:FontTree(p)
    self:RefreshThemePicker()
    self:ShowEmbedded(p,"settings")
    return p
end
function FS:RefreshThemePicker()
    local p=self.themePicker; if not p then return end
    local current=self.db and self.db.appearance and self.db.appearance.theme or "Celestial Titan"
    for _,card in ipairs(p.cards) do
        local pal=self.Themes:Palette(card.themeIndex or false)
        local active=card.themeName==current and not self.Themes.custom
        card:SetBackdropColor(pal.surface[1],pal.surface[2],pal.surface[3],.96)
        if active then
            card:SetBackdropBorderColor(pal.accent[1],pal.accent[2],pal.accent[3],1)
            card.status:SetText("Active theme")
            card.status:SetTextColor(pal.accent[1],pal.accent[2],pal.accent[3],1)
        else
            card:SetBackdropBorderColor(pal.border[1],pal.border[2],pal.border[3],.85)
            card.status:SetText("Click to apply")
            card.status:SetTextColor(.65,.72,.80,1)
        end
        card.title:SetTextColor(pal.accent[1],pal.accent[2],pal.accent[3],1)
        card.swatches[1]:SetColorTexture(pal.surface[1],pal.surface[2],pal.surface[3],1)
        card.swatches[2]:SetColorTexture(pal.border[1],pal.border[2],pal.border[3],1)
        card.swatches[3]:SetColorTexture(pal.accent[1],pal.accent[2],pal.accent[3],1)
    end
end
function FS:ConfigureModule(name)
    if name=="Profiles" then return self:ShowWorkspacePage("profiles") end
    local module=self.modules[name]
    if not module then return end
    local frame = self:CreateConfigWindow()
    frame.moduleSearch:ClearFocus()
    if name~="Bags" and name~="Vendor" then
        if not module.CreateSettings then return end
        local panel = module.settings or module:CreateSettings(frame)
        self:BindSettings(panel,name,function() module:RefreshSettings() end)
        return
    end
    if not frame.settings then self.modules.Bags:CreateSettings(frame) end
    frame.settings.module = name
    frame.settings.advanced = true
    self:BindSettings(frame.settings,name,function() self.modules.Bags:RefreshSettings(true, frame.settings) end)
end
function FS:OpenModule(name)
    if not self:IsModuleEnabled(name) or not self.modules[name].ShowWindow then return end
    if InCombatLockdown() then self:Print("Leave combat to open this tool."); return end
    GameTooltip:Hide()
    local module=self.modules[name]
    if self.window and self.window:IsShown() then
        if name=="Bags" or name=="Bank" then return module:ShowWindow(true) end
        if name=="Vendor" then return module:ShowWindow(false,true) end
        if name=="Character" then return module:ShowWindow(1,true) end
    end
    return module:ShowWindow()
end
function FS:ShowConfig()
    if InCombatLockdown() and (FS.modules.Character:IsOpen() or (CharacterFrame and CharacterFrame:IsShown())) then self:Print("Leave combat to switch windows."); return end
    self:ClearEmbedded(false)
    self:CloseOtherWindows(self.window)
    if self.Layout and self.Layout.active then self.Layout:Stop() end
    local frame = self:CreateConfigWindow()
    if self.Layout then self.Layout:Register("ControlCenter",frame,"Control Center") end
    self:FontTree(frame)
    for _, module in self:EachModule() do if module.ToggleMovers then module:ToggleMovers(false) end end
    for _, module in self:EachModule() do if module.window and not InCombatLockdown() then module.window:Hide() end end
    if frame.settings then frame.settings:Hide() end
    if frame.gearSettings then frame.gearSettings:Hide() end
    for _, module in self:EachModule() do if module.settings then module.settings:Hide() end end
    if self.modules.Vendor.saleReview then self.modules.Vendor.saleReview:Hide() end
    self:RefreshConfig(); frame:Show()
end
function FS:ToggleConfig()
    if self.window and self.window:IsShown() then self.window:Hide() else self:ShowConfig() end
end
