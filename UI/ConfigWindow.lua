local _, FS = ...
local WHITE = "Interface\\Buttons\\WHITE8X8"
local WINDOW_WIDTH, SIDEBAR_WIDTH, CONTENT_WIDTH = 1120, 190, 900
local tabs = {{"home","Tools"},{"settings","Settings"},{"modules","Modules"},{"profiles","Profiles"}}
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
    FS.Themes:Register(f,"Button")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    local p=FS.Themes:Palette()
    f:SetBackdropColor(p.button[1],p.button[2],p.button[3],1); FS.Themes:Paint(f,"SetBackdropBorderColor",.16,.22,.29,1,.5)
    local label = f:CreateFontString(nil, "OVERLAY", "ForeverSuiteFontSmall")
    f.fsLabel=label
    label:SetPoint("CENTER"); f:SetFontString(label); f:SetText(value)
    FS.Widgets:ClickOnce(f, function(...)
        if navigate then return FS:NavigateAction(action, ...) end
        return FS:SettingAction(action, ...)
    end)
    f:SetScript("OnEnter", function(b) FS.Themes:Paint(b,"SetBackdropBorderColor",.2,.75,.9,1) end)
    f:SetScript("OnLeave", function(b) FS.Themes:Paint(b,"SetBackdropBorderColor",.16,.22,.29,1,.5) end)
    return f
end
function FS:DisableAllModules()
    if InCombatLockdown() or self.modules.Vendor.busy then
        self:Print("Leave combat and finish vendor actions before disabling all modules."); return false
    end
    local f=self.window; if not f or not f.moduleOrder then return false end
    for _,name in ipairs(f.moduleOrder) do
        if self:IsModuleEnabled(name) then self:SetModuleEnabled(name,false) end
    end
    self.modules.Profiles:PersistCurrent(); self:RefreshConfig()
    self:Print("All modules disabled. Settings are kept; enable individual cards or use Undo last setting.")
    return true
end
function FS:ClearEmbedded(keepConfig)
    local f=self.window
    if f and f.embeddedPage then
        local page=f.embeddedPage
        f.embeddedPage=nil; f.embeddedSection=nil
        if self.settingsScreen==page then self.settingsScreen=nil end
        page:Hide()
    end
    if f then f.activeSection=f.workspacePage or "tools" end
    if keepConfig and f and f:IsShown() then
        self:RefreshConfig()
    end
end
function FS:ShowEmbedded(panel,section)
    if not panel then return false end
    if InCombatLockdown() and CharacterFrame and CharacterFrame:IsShown() then self:Print("Leave combat to switch windows."); return false end
    local f=self:CreateConfigWindow()
    if self.Layout then self.Layout:Register("ControlCenter",f,"Control Center") end
    if self.Layout and self.Layout.active then self.Layout:Stop() end
    if f.embeddedPage and f.embeddedPage~=panel then f.embeddedPage:Hide() end
    f.embeddedPage=nil
    self:CloseOtherWindows(f)
    for _,module in self:EachModule() do if module.ToggleMovers then module:ToggleMovers(false) end end
    f.embeddedPage=panel
    f.embeddedSection=section or f.workspacePage or "modules"
    f.activeSection=f.embeddedSection
    panel.fsEmbeddedInConfig=true
    if panel:GetParent()~=f.bodyContent then panel:SetParent(f.bodyContent) end
    panel:SetScale(1)
    if panel.SetBackdropColor then panel:SetBackdropColor(0,0,0,0) end
    if panel.SetBackdropBorderColor then panel:SetBackdropBorderColor(0,0,0,0) end
    panel:ClearAllPoints(); panel:SetPoint("TOPLEFT",0,-4)
    panel:Show()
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
    f.moduleQuery=query; f.moduleFilter=mode
    f.cardPage=1
    if query~="" and f.embeddedPage then self:ClearEmbedded(false) end
    self:RefreshConfig()
end
function FS:ClearModuleFilter()
    local f=self.window; if not f then return end
    f.filterUpdating=true; f.moduleSearch:SetText(""); f.filterUpdating=false
    self:SetModuleFilter("","All"); f.moduleSearch:ClearFocus()
end
function FS:ShowWorkspacePage(page)
    local f=self:CreateConfigWindow()
    self:ClearEmbedded(false)
    local sections={home="tools",allTools="tools",tools="tools",settings="settings",general="settings",modules="modules",profiles="profiles"}
    local section=sections[page] or "tools"
    f.sectionScrollOffsets=f.sectionScrollOffsets or {}
    if f.workspacePage then f.sectionScrollOffsets[f.workspacePage]=f.scrollOffset or 0 end
    f.workspacePage=section; f.activeSection=section
    f.scrollOffset=f.sectionScrollOffsets[section] or 0
    if not f:IsShown() then self:ShowConfig() else self:RefreshConfig() end
    self:ScrollConfig(f.scrollOffset)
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
    local card=self.window and self.window.cards[name]; if not card then return end
    local c=self.moduleCardColors[name]; local enabled=self:IsModuleEnabled(name); local factor=1
    if self.NativeWindows then self.NativeWindows:Surface(card.card,true) end
    card.heading:SetTextColor(c[1]*factor,c[2]*factor,c[3]*factor)
    local edge=card.hovered and 1 or .45
    card.card:SetBackdropBorderColor(self.Themes:Color(c[1]*edge,c[2]*edge,c[3]*edge,1,edge))
    card.hover:SetColorTexture(c[1],c[2],c[3],.08); card.hover:SetShown(card.hovered==true)
    card.rail:SetColorTexture(c[1],c[2],c[3],enabled and 1 or .35)
    card.icon:SetDesaturated(not enabled)
    local caption=enabled and FS.Text.enabled or FS.Text.disabled
    card.toggle:SetText(caption); card.toggle.fsLabel:SetText(caption); card.displayedEnabled=enabled
    if enabled then card.toggle.fsLabel:SetTextColor(c[1]*factor,c[2]*factor,c[3]*factor)
    elseif factor==1 then card.toggle.fsLabel:SetTextColor(.60,.65,.72)
    else card.toggle.fsLabel:SetTextColor(.25,.28,.32) end
end
function FS:PaintControlCenter()
    local f=self.window; if not f then return end
    local p=self.Themes:Palette()
    local r,g,b=self.Themes:Accent()
    if self.Themes.editor then self.Themes:WindowSurface(f,self.Themes.editor,p)
    elseif self.NativeWindows then self.NativeWindows:Surface(f,true) end
    if f.sidebarFill then f.sidebarFill:SetColorTexture(p.sidebar[1],p.sidebar[2],p.sidebar[3],.96) end
    if f.sidebarRule then f.sidebarRule:SetColorTexture(p.border[1],p.border[2],p.border[3],.7) end
    if f.sidebarHeading then f.sidebarHeading:SetTextColor(r,g,b,.88) end
    for _,entry in ipairs(tabs) do
        local tab=f.tabs and f.tabs[entry[1]]
        if tab then
            local section=entry[1]=="home" and "tools" or entry[1]; local selected=section==f.activeSection
            local fill=selected and p.selected or p.button
            tab:SetBackdropColor(fill[1],fill[2],fill[3],1)
            if selected then
                self.Themes:Paint(tab,"SetBackdropBorderColor",r,g,b,.95,1)
                tab.fsLabel:SetTextColor(r,g,b)
            else
                self.Themes:Paint(tab,"SetBackdropBorderColor",.14,.20,.27,.7,.5)
                tab.fsLabel:SetTextColor(.78,.82,.88)
            end
        end
    end
    f.headerFill:SetDrawLayer("ARTWORK",-1)
    if f.headerFill.SetGradient and CreateColor then
        -- Gradients multiply the base texture color. Start from white rather
        -- than multiplying two dark fills into a black header.
        f.headerFill:SetColorTexture(1,1,1,1); f.headerFill:SetVertexColor(1,1,1,1)
        f.headerFill:SetGradient("VERTICAL",CreateColor(p.headerBot[1],p.headerBot[2],p.headerBot[3],.92),CreateColor(p.headerTop[1],p.headerTop[2],p.headerTop[3],.94))
    else f.headerFill:SetColorTexture(p.headerTop[1],p.headerTop[2],p.headerTop[3],.94) end
    if f.brandWatermark then f.brandWatermark:SetAlpha(.075) end
    if not f.headerRule then
        f.headerRule=f:CreateTexture(nil,"ARTWORK"); f.headerRule:SetHeight(1)
        f.headerRule:SetPoint("BOTTOMLEFT",f.headerFill,"BOTTOMLEFT",20,0); f.headerRule:SetPoint("BOTTOMRIGHT",f.headerFill,"BOTTOMRIGHT",-20,0)
    end
    f.headerRule:SetColorTexture(p.border[1],p.border[2],p.border[3],.65)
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
    frame:SetBackdropColor(0.035, 0.045, 0.065, 0.98); frame:SetBackdropBorderColor(0.16, 0.22, 0.29, 1)
    frame.fsWindowBase={.035,.045,.065,.98}
    FS.Themes:Register(frame)
    FS.Themes:Crest(frame)
    local sidebar=frame:CreateTexture(nil,"BACKGROUND",nil,1); frame.sidebarFill=sidebar
    sidebar:SetColorTexture(.022,.031,.047,1); sidebar:SetPoint("TOPLEFT",1,-1); sidebar:SetPoint("BOTTOMLEFT",1,1); sidebar:SetWidth(SIDEBAR_WIDTH-1)
    local sidebarRule=frame:CreateTexture(nil,"ARTWORK"); frame.sidebarRule=sidebarRule
    sidebarRule:SetPoint("TOPLEFT",SIDEBAR_WIDTH,-1); sidebarRule:SetPoint("BOTTOMLEFT",SIDEBAR_WIDTH,1); sidebarRule:SetWidth(1)
    local header = frame:CreateTexture(nil, "BACKGROUND")
    frame.headerFill=header; header:SetColorTexture(0.055, 0.075, 0.105, 1); header:SetPoint("TOPLEFT", SIDEBAR_WIDTH, -1); header:SetPoint("TOPRIGHT", -1, -1); header:SetHeight(84)
    local watermark = frame:CreateTexture(nil, "ARTWORK"); frame.brandWatermark=watermark; watermark:SetTexture(self.emblem)
    watermark:SetSize(330, 330); watermark:SetPoint("BOTTOMRIGHT", -46, 65); watermark:SetAlpha(0.075)
    local accent = frame:CreateTexture(nil, "ARTWORK"); FS.Themes:Paint(accent,"SetColorTexture",.12,.72,.86,1)
    accent:SetHeight(2); accent:SetPoint("TOPLEFT", 1, -1); accent:SetPoint("TOPRIGHT", -1, -1)
    frame:SetScript("OnDragStart", function(f) f:StartMoving() end)
    frame:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        local x, y = f:GetCenter(); local ux, uy = UIParent:GetCenter()
        local scale = (f.GetEffectiveScale and UIParent.GetEffectiveScale) and (f:GetEffectiveScale() / UIParent:GetEffectiveScale()) or 1
        if x and y and ux and uy then FS.db.window.x, FS.db.window.y = x * scale - ux, y * scale - uy end
    end)
    frame:SetScript("OnHide", function(f)
        f:StopMovingOrSizing()
        if f.embeddedPage then
            local page=f.embeddedPage; f.embeddedPage=nil; f.embeddedSection=nil
            if self.settingsScreen==page then self.settingsScreen=nil end
            page:Hide()
        end
    end)
    frame.close=button(frame,"X",32,function() frame:Hide() end,true); frame.close:SetPoint("TOPRIGHT",-8,-8)
    local logo = frame:CreateTexture(nil, "ARTWORK")
    frame.logo = logo
    logo:SetTexture(self.logo); logo:SetSize(148, 40); logo:SetPoint("TOPLEFT", 20, -12)
    frame.author = text(frame, self:Tr("CC_MADE_BY"), 20, -60, 150)
    frame.sidebarHeading=text(frame,self:Tr("CC_SECTIONS"),18,-112,150)
    frame.title = text(frame, self:Tr("CC_TAB_TOOLS"), SIDEBAR_WIDTH+28, -24, 390, "ForeverSuiteFontNormal")
    frame.tabs={}
    for _,entry in ipairs(tabs) do
        local page=entry[1]
        local tab=button(frame,entry[2],128,function() self:ShowWorkspacePage(page) end,true)
        tab.indicator=tab:CreateTexture(nil,"OVERLAY")
        FS.Themes:Paint(tab.indicator,"SetColorTexture",.24,.80,.90,1)
        tab.indicator:SetWidth(3)
        tab.indicator:SetPoint("TOPLEFT",1,-2)
        tab.indicator:SetPoint("BOTTOMLEFT",1,2)
        frame.tabs[page]=tab
    end
    frame.profiles=self.modules.Profiles:CreateBar(frame)
    frame.moduleQuery=""; frame.moduleFilter="All"
    frame.moduleSearch=CreateFrame("EditBox",nil,frame,"BackdropTemplate"); FS.HUD:Skin(frame.moduleSearch); FS.Themes:Register(frame.moduleSearch,"Button")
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
        {"Bank","Bank","Bank visits: opens the bags window and deposits crafting materials"},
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
        local name, color = data.name, self.moduleCardColors[data.name]
        local card = CreateFrame("Button", nil, frame, "BackdropTemplate")
        card:SetSize(432, 80); local position=(i-1)%8; card:SetPoint("TOPLEFT",24+(position%2)*444,-176-math.floor(position/2)*88)
        card:EnableMouse(true)
        if card.SetMouseClickEnabled then card:SetMouseClickEnabled(true) end
        -- Clicks are registered by FS.Widgets:ClickOnce below.
        card:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
        card:SetBackdropColor(0.045 + color[1] * 0.025, 0.06 + color[2] * 0.025, 0.08 + color[3] * 0.025, 1)
        card:SetBackdropBorderColor(color[1] * 0.45, color[2] * 0.45, color[3] * 0.45, 1)
        FS.Themes:Register(card,"Panel")
        local rail = card:CreateTexture(nil, "ARTWORK"); rail:SetColorTexture(color[1], color[2], color[3], 1)
        rail:SetWidth(3); rail:SetPoint("TOPLEFT", 1, -1); rail:SetPoint("BOTTOMLEFT", 1, 1)
        local icon = card:CreateTexture(nil, "ARTWORK"); self:SetMenuIcon(icon, name)
        icon:SetSize(42, 42); icon:SetPoint("TOPLEFT", 14, -16)
        local heading=text(card, data.title, 68, -12, 340, "ForeverSuiteFontLarge"); heading:SetTextColor(color[1], color[2], color[3])
        data.detail = FS.Beginner.help[name] or data.detail
        local detail=text(card, data.detail, 68, -35, 345)
        local hint=text(card, "Settings", 68, -61, 240); hint:SetTextColor(0.55, 0.65, 0.75)
        local toggle = button(card, "", 92, function() self:SetModuleEnabled(name, not self:IsModuleEnabled(name)) end)
        toggle:SetPoint("TOPRIGHT", -14, -49)
        local flash = card:CreateTexture(nil, "OVERLAY"); flash:SetAllPoints(card)
        flash:SetColorTexture(color[1], color[2], color[3], 1); flash:Hide()
        local animation = flash:CreateAnimationGroup()
        local alpha = animation:CreateAnimation("Alpha"); alpha:SetFromAlpha(0.3); alpha:SetToAlpha(0); alpha:SetDuration(0.28)
        animation:SetScript("OnFinished", function() flash:Hide() end)
        local hover=card:CreateTexture(nil,"OVERLAY"); hover:SetAllPoints(card); hover:Hide()
        card:SetScript("OnEnter", function(c) frame.cards[name].hovered=true; self:PaintModuleCard(name); GameTooltip:SetOwner(c,"ANCHOR_RIGHT"); GameTooltip:AddLine(data.title); GameTooltip:AddLine(data.detail,.9,.94,1,true); GameTooltip:AddLine("Click to open settings.",.55,.75,.85,true); GameTooltip:Show() end)
        card:SetScript("OnLeave", function() frame.cards[name].hovered=false; self:PaintModuleCard(name); GameTooltip:Hide() end)
        FS.Widgets:ClickOnce(card, function()
            animation:Stop(); flash:Show(); animation:Play(); FS.Beginner:ShowModule(name)
        end, { noFlash = true, noHighlight = true })
        frame.cards[name] = { toggle = toggle, card = card, rail=rail, icon=icon,hover=hover, animation = animation, flash = flash, page=math.floor((i-1)/8)+1,position=position,heading=heading,detail=detail,hint=hint,searchText=(data.name.." "..data.title.." "..data.detail):lower() }
        toggle:SetScript("OnEnter",function(b)
            local c=self.moduleCardColors[name]; FS.Themes:Paint(b,"SetBackdropBorderColor",c[1],c[2],c[3],1)
            GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine((self:IsModuleEnabled(name) and "Disable " or "Enable ")..data.title)
            GameTooltip:AddLine("Your module settings are kept. Click the card to customize them.",.8,.9,1,true); GameTooltip:Show()
        end)
        toggle:SetScript("OnLeave",function(b) FS.Themes:Paint(b,"SetBackdropBorderColor",.16,.22,.29,1,.5); GameTooltip:Hide() end)
        local module=self.modules[name]
        local terms={data.name,data.title,data.detail,type(module.description)=="string" and module.description or ""}
        for _,option in ipairs(module.options or {}) do if type(option.label)=="string" then terms[#terms+1]=option.label end end
        local aliases={Combat="dps hps damage healing",QoL="xp experience",Bindings="hotkeys shortcuts",ActionBars="hotkeys buttons"}
        terms[#terms+1]=aliases[name] or ""
        terms[#terms+1]=FS.Beginner:SearchText(name)
        frame.cards[name].searchText=table.concat(terms," "):lower()
    end
    frame.settingsHeading=text(frame,"Settings",24,-120,850,"ForeverSuiteFontNormal")
    frame.modulesHeading=text(frame,"Modules",24,-160,850,"ForeverSuiteFontNormal")
    frame.profilesHeading=text(frame,"Profiles",24,-200,850,"ForeverSuiteFontNormal")
    frame.general=text(frame, self:Tr("CC_GENERAL_SETTINGS"), 24, -579, 500, "ForeverSuiteFontNormal")
    frame.minimap = self.Widgets:Checkbox(frame, -607, function(value)
        self.db.minimap.show = value; self:UpdateMinimapButton()
    end)
    frame.welcome = self.Widgets:Checkbox(frame, -648, function(value) self.db.welcome = value end)
    frame.help=text(frame, self:Tr("CC_GENERAL_HELP"), 24, -682, 850)
    frame.typography=button(frame,self:Tr("CC_TEXT_AND_FONTS"),250,function() FS.Typography:Show() end,true); frame.typography:SetPoint("TOPLEFT",24,-740)
    frame.setup=button(frame,self:Tr("CC_SETUP"),SIDEBAR_WIDTH-32,function() FS.Installer:Show() end,true)
    frame.appearance=button(frame,self:Tr("CC_APPEARANCE"),250,function() self:ShowThemePicker() end,true)
    frame.tools=button(frame,"Global Search",290,function() FS.Beginner:Search(frame.moduleQuery) end,true)
    frame.undo=button(frame,self:Tr("CC_UNDO"),290,function() FS.Extensions:Undo() end)
    frame.addons=button(frame,self:Tr("CC_OTHER_ADDONS"),250,function() FS.Compatibility:Show() end,true)
    frame.recovery=button(frame,self:Tr("CC_HELP_LAYOUT"),290,function() FS.Beginner:ShowRecovery() end,true)
    frame.tour=button(frame,self:Tr("CC_QUICK_TOUR"),SIDEBAR_WIDTH-32,function() FS.Beginner:ShowTour() end,true)
    frame.workbench=button(frame,self:Tr("TEXT_TOOLS"),250,function() FS.modules.Workbench:ShowWindow() end,true)
    frame.favorites=button(frame,self:Tr("CC_FAVORITE_SETTINGS"),290,function() FS.modules.Workbench:Choose("Favorites") end,true)
    frame.nextSteps=button(frame,self:Tr("CC_NEXT_STEPS"),250,function() FS.modules.Workbench:Choose("Next steps") end,true)
    frame.included=button(frame,self:Tr("CC_WHATS_INCLUDED"),290,function() FS.Beginner:ShowDirectory(false) end,true)
    frame.modulesPage=button(frame,self:Tr("CC_TAB_MODULES"),290,function() FS.Beginner:ShowDirectory(true) end,true)
    frame.characterOverview=button(frame,self:Tr("CC_CHARACTER_OVERVIEW"),250,function() FS.Beginner:ShowCharacterOverview() end,true)
    frame.layoutPresets=button(frame,self:Tr("CC_LAYOUT_PRESETS"),SIDEBAR_WIDTH-32,function() FS.Installer:ShowLayouts() end,true)
    frame.disableAll=button(frame,self:Tr("CC_DISABLE_ALL"),290,function() self:DisableAllModules() end)
    frame.disableAll:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine(self:Tr("CC_DISABLE_ALL"))
        GameTooltip:AddLine("Includes every module in the list. Settings and profiles are kept. Undo last setting restores the previous module choices.",.8,.9,1,true); GameTooltip:Show()
    end)
    frame.disableAll:SetScript("OnLeave",function() GameTooltip:Hide() end)
    frame.reset = button(frame, "", 160, function() self:ResetDatabase(); if frame.settings then self.modules.Bags:RefreshSettings(true, frame.settings) end; self.modules.Gear:Refresh() end)
    frame.reset:SetPoint("BOTTOMLEFT", SIDEBAR_WIDTH+24, 16)
    frame.reload = button(frame, self:Tr("CC_RELOAD_UI"), 160, function() ReloadUI() end, true)
    frame.reload:SetPoint("BOTTOMRIGHT", -24, 16)
    frame.patchLog = button(frame,self:Tr("CC_PATCH_LOG"),160,function() self:ShowPatchLog() end,true)
    frame.credits = button(frame,self:Tr("CC_CREDITS"),160,function() self:ShowCredits() end,true)
    frame.quickLinksHeading=text(frame,self:Tr("CC_QUICK_LINKS"),18,-320,150)
    frame.move = button(frame, self:Tr("CC_MOVE_FRAMES"), 160, function() self.Layout:Start() end, true)
    frame.move:SetPoint("BOTTOM", 95, 16)
    self:CreateConfigViewport(frame)
    self.Workspace:Build(frame)
    local function quickTool(id,key)
        for _,tool in ipairs(self.Workspace.tools) do
            if tool.id==id then
                local b=button(frame,self:Tr(key),158,function()
                    if InCombatLockdown() then self:Print(self.Text.leaveCombat); return end
                    if self:IsModuleEnabled("Workbench") and (not tool.owner or self:IsModuleEnabled(tool.owner)) then tool.open() end
                end,true)
                b.quickTool=tool
                self.HUD:SetHelp(b,tool.description)
                return b
            end
        end
    end
    frame.quickPrep=quickTool("prep","CC_PREP")
    frame.quickAlts=quickTool("stock","CC_ALT_TRACKER")
    frame.quickLoot=quickTool("loot","CC_LOOT_SESSION")
    frame.quickThemes=button(frame,self:Tr("CC_THEMES"),158,function() self:ShowThemePicker() end,true)
    frame.quickOnline=button(frame,self:Tr("PRESET_BROWSE"),158,function()
        local profiles=self.modules.Profiles
        if not profiles:Allowed() then return end
        self:ShowWorkspacePage("profiles"); profiles:ShowInlineImport(true); self:ScrollConfig(0)
    end,true)
    self.HUD:SetHelp(frame.quickThemes,self:Tr("CC_THEME_HELP"))
    self.HUD:SetHelp(frame.quickOnline,self:Tr("CC_ONLINE_HELP"))
    frame.quickLinks={frame.quickPrep,frame.quickLoot,frame.quickAlts,frame.quickThemes,frame.layoutPresets,
        frame.quickOnline,frame.setup,frame.tour,frame.patchLog,frame.credits}
    self:CreateQuickLinksViewport(frame)
    frame:SetScript("OnUpdate",function(_,elapsed)
        frame.moduleStateElapsed=(frame.moduleStateElapsed or 0)+elapsed
        if frame.moduleStateElapsed<.25 then return end; frame.moduleStateElapsed=0
        if frame.workspacePage=="tools" and not frame.embeddedPage then
            local now=GetTime()
            if not frame.nextDashboardUpdate or now>=frame.nextDashboardUpdate then
                frame.nextDashboardUpdate=now+2
                self.Workspace:RefreshDashboard()
            end
        end
        for name,card in pairs(frame.cards) do
            if card.displayedEnabled~=self:IsModuleEnabled(name) then self:RefreshConfig(); break end
        end
    end)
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
    local function fitButton(b,w,lines)
        local label=b.fsLabel or b.GetFontString and b:GetFontString()
        local h=math.max(28,label and size(label)*(lines or 1)+12 or 28)
        b:SetSize(w,h)
        if label then label:SetWidth(w-12); label:SetHeight(h-6); if label.SetMaxLines then label:SetMaxLines(lines or 1) end end
        return h
    end

    fitButton(f.close,math.max(32,(f.close.fsLabel and size(f.close.fsLabel) or 12)+16),1)
    f.title:SetText("Control Center"); place(f.title,SIDEBAR_WIDTH+28,24,390,1)
    place(f.author,20,60,150,1)
    local sideY=108+place(f.sidebarHeading,18,108,150,1)+8
    local searchHeight=math.max(34,size(f.moduleSearch)+12)
    local searchLeft=660; local searchWidth=math.min(404,WINDOW_WIDTH-searchLeft-f.close:GetWidth()-24)
    f.moduleSearch:ClearAllPoints(); f.moduleSearch:SetPoint("TOPLEFT",searchLeft,-16); f.moduleSearch:SetSize(searchWidth,searchHeight)
    local headerBottom=math.max(72,44,16+searchHeight+10,8+f.close:GetHeight()+10); local bodyTop=headerBottom+8
    for _,entry in ipairs(tabs) do
        local tab=f.tabs[entry[1]]
        tab:ClearAllPoints(); fitButton(tab,SIDEBAR_WIDTH-32,1)
        tab:SetPoint("TOPLEFT",16,-sideY); tab:SetHeight(math.max(34,tab:GetHeight()))
        sideY=sideY+tab:GetHeight()+10
        tab.fsLabel:SetJustifyH("LEFT"); tab.fsLabel:ClearAllPoints(); tab.fsLabel:SetPoint("LEFT",tab,"LEFT",12,0)
        local section=entry[1]=="home" and "tools" or entry[1]; tab.indicator:SetShown(section==f.activeSection)
    end
    sideY=sideY+10
    f.quickTop=sideY+place(f.quickLinksHeading,18,sideY,156,2)+8
    f.headerFill:SetHeight(bodyTop-2)
    f.searchHint:ClearAllPoints(); f.searchHint:SetPoint("LEFT",f.moduleSearch,"LEFT",12,0)
    f.searchHint:SetWidth(searchWidth-24); f.searchHint:SetHeight(size(f.searchHint)+5)
    f.searchHint:SetText(size(f.searchHint)>18 and "Search · Enter" or "Search · Enter for Global Search")
    if f.searchHint.SetMaxLines then f.searchHint:SetMaxLines(1) end
    f.searchHint:SetShown(f.moduleQuery=="")

    local section=f.workspacePage or "tools"
    for _,node in ipairs(f.bodyNodes) do node:Hide() end
    if f.workspaceHost then f.workspaceHost:Hide() end
    if f.profiles then f.profiles:Hide() end
    if self.modules.Profiles and self.modules.Profiles.panel and (section~="profiles" or f.embeddedPage) then self.modules.Profiles.panel:Hide() end
    f.minimap.label:Hide(); f.welcome.label:Hide()
    local contentBottom=18
    if f.embeddedPage and f.embeddedPage:IsShown() then
        local page=f.embeddedPage
        page:SetScale(1); page:ClearAllPoints(); page:SetPoint("TOPLEFT",0,-4)
        contentBottom=math.max(18,(page:GetHeight() or 400)+16)
    else
        local workspaceBottom=self.Workspace:Layout(f,section)
        if section=="tools" then
            contentBottom=math.max(18,workspaceBottom+8)
        elseif section=="settings" then
            for _,node in ipairs({f.settingsHeading,f.minimap,f.minimap.label,f.welcome,f.welcome.label,f.help,
                f.typography,f.appearance,f.tools,f.undo,f.addons,f.recovery,f.favorites,f.nextSteps,
                f.characterOverview}) do node:Show() end
            local y=18
            f.settingsHeading:SetText("General Settings"); y=y+place(f.settingsHeading,24,y,852,1)+12
            for _,b in ipairs({f.minimap,f.welcome}) do
                b:Show(); b.label:Show(); b:ClearAllPoints(); b:SetPoint("TOPLEFT",20,-y)
                b.label:SetWidth(800); b.label:SetHeight(size(b.label)+5)
                y=y+math.max(30,size(b.label)+12)+10
            end
            y=y+place(f.help,24,y,852,3)+18
            local rows={
                {{f.typography,f.appearance,f.undo},{290,290,250}},
                {{f.addons,f.recovery,f.tools},{290,290,250}},
                {{f.favorites,f.nextSteps,f.characterOverview},{290,290,250}},
            }
            local rowX={24,330,636}
            for _,row in ipairs(rows) do
                local height=0
                for i,b in ipairs(row[1]) do
                    b:ClearAllPoints(); local h=fitButton(b,row[2][i],2)
                    b:SetPoint("TOPLEFT",rowX[i],-y); height=math.max(height,h)
                end
                y=y+height+10
            end
            contentBottom=y+8
        elseif section=="modules" then
            f.modulesHeading:Show(); f.clearModuleSearch:Show(); f.moduleFilterButton:Show(); f.disableAll:Show()
            local y=18
            f.modulesHeading:SetText("Modules  |  "..tostring(f.filteredCount or 0))
            y=y+place(f.modulesHeading,24,y,852,1)+10
            local filterLabel=f.moduleFilterButton.fsLabel
            local filterWidth=math.min(400,math.max(200,(filterLabel and size(filterLabel) or 14)*#"Disabled only"*.6+24))
            fitButton(f.clearModuleSearch,132,1); fitButton(f.moduleFilterButton,filterWidth,1)
            f.clearModuleSearch:ClearAllPoints(); f.clearModuleSearch:SetPoint("TOPLEFT",24,-y)
            f.moduleFilterButton:ClearAllPoints(); f.moduleFilterButton:SetPoint("TOPLEFT",168,-y)
            local controlsHeight=math.max(f.clearModuleSearch:GetHeight(),f.moduleFilterButton:GetHeight())
            y=y+controlsHeight+12
            local cardsTop=y; local cardHeight=80
            for _,c in pairs(f.cards) do
                local title=place(c.heading,68,12,345,2)
                local description=place(c.detail,68,16+title,345,2)
                local toggle=fitButton(c.toggle,math.min(220,math.max(116,(c.toggle.fsLabel and size(c.toggle.fsLabel) or 14)*8*.65+20)),1)
                c.bodyEnd=16+title+description
                cardHeight=math.max(cardHeight,c.bodyEnd+math.max(toggle,size(c.hint))+20)
            end
            for _,c in pairs(f.cards) do
                c.card:SetSize(432,cardHeight); c.card:ClearAllPoints()
                c.card:SetPoint("TOPLEFT",24+c.position%2*444,-cardsTop-math.floor(c.position/2)*(cardHeight+8))
                c.hint:ClearAllPoints(); c.hint:SetPoint("BOTTOMLEFT",68,12)
                -- Large text: hide the hint rather than let it run under the toggle button.
                local room=432-68-14-c.toggle:GetWidth()-8
                c.hint:SetWidth(room); c.hint:SetHeight(size(c.hint)+5)
                c.hint:SetShown(size(c.hint)*#(c.hint:GetText() or "")*.6<=room)
                c.toggle:SetShown(true); c.toggle:ClearAllPoints(); c.toggle:SetPoint("BOTTOMRIGHT",-14,10)
                c.card:SetShown(c.page==1)
            end
            local cardRows=math.ceil((f.filteredCount or 0)/2)
            if (f.filteredCount or 0)==0 then
                place(f.emptyModules,24,cardsTop,852,3); f.emptyModules:Show()
                y=cardsTop+f.emptyModules:GetHeight()+12
            else
                y=cardsTop+cardRows*(cardHeight+8)+8
            end
            f.disableAll:ClearAllPoints(); f.disableAll:SetPoint("TOPLEFT",24,-y)
            local disableHeight=fitButton(f.disableAll,290,2); y=y+disableHeight+14
            contentBottom=y
        elseif section=="profiles" then
            f.profilesHeading:Show(); f.profiles:Show()
            f.profilesHeading:SetText("Profiles")
            local y=18+place(f.profilesHeading,24,18,852,1)+12
            self.modules.Profiles:LayoutBar(y)
            local panelTop=y+f.profiles:GetHeight()+12
            local panelHeight=self.modules.Profiles:LayoutPanel(panelTop)
            contentBottom=panelHeight>0 and (panelTop+panelHeight+16) or (y+f.profiles:GetHeight()+20)
        end
    end
    local footer=28
    for _,b in ipairs({f.reset,f.reload,f.move}) do footer=math.max(footer,fitButton(b,160,1)); b:Show() end
    self:FitConfigViewport(bodyTop,contentBottom,footer,740)
end
function FS:RefreshConfig()
    self:PaintControlCenter()
    local frame=self.window; if not frame then return end
    frame.minimap.label:SetText(self.L.MINIMAP); frame.minimap:SetChecked(self.db.minimap.show)
    frame.welcome.label:SetText(self.L.WELCOME); frame.welcome:SetChecked(self.db.welcome)
    frame.reset:SetText(self.L.RESET); frame.appearance:SetText("Theme: "..self.db.appearance.theme)
    self.modules.Profiles:RefreshSettings(); self:FilterModuleCards()
    for name,card in pairs(frame.cards) do
        if card.page~=1 then card.hovered=false end
        card.card:SetShown(card.page==1); self:PaintModuleCard(name)
    end
    frame.clearModuleSearch:SetEnabled(frame.moduleQuery~="" or frame.moduleFilter~="All")
    frame.searchHint:SetShown(frame.moduleQuery==""); frame.emptyModules:SetShown(frame.filteredCount==0)
    local labels={All="All modules",Enabled="Enabled only",Disabled="Disabled only"}
    frame.moduleFilterButton:SetText(labels[frame.moduleFilter])
    frame.modulesHeading:SetText("Modules  |  "..tostring(frame.filteredCount or 0))
    self:LayoutConfigText()
    if frame.settings then self.modules.Bags:RefreshSettings(false,frame.settings) end
    self.modules.Gear:RefreshSettings()
    for _,name in ipairs({"UnitFrames","ActionBars","Nameplates"}) do self.modules[name]:RefreshSettings() end
end
function FS:ShowThemePicker()
    local frame=self:CreateConfigWindow()
    local H=self.HUD
    local p=self.themePicker
    local entries={
        {name="Celestial Titan",index=1,desc="Arcane gold filigree on midnight sapphire panels with bright cyan-gold accents."},
        {name="Void Forge",index=2,desc="Obsidian ironwork with amethyst runes and violet-crimson energy highlights."},
        {name="Emerald Dream",index=3,desc="Enchanted forest bronze and deep jade panels with vibrant emerald accents."},
        {name="Die-Hard Minimalist",index=4,desc="Razor-sharp flat carbon slate with clean hairline frames and silver-blue accents."},
        {name="Legacy",index=nil,desc="Original clean slate ForeverSuite chrome without textured theme borders."},
    }
    if not p then
        p=CreateFrame("Frame",nil,frame.bodyContent,"BackdropTemplate")
        self.themePicker=p
        p:SetSize(860,480)
        p.back=H:Button(p,"Back to Settings",24,-14,170,function() self:ClearEmbedded(true) end)
        p.setupBtn=H:Button(p,"Open Guided Setup",206,-14,190,function() self.Installer:ShowThemes() end)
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
            card.title=H:Label(card,entry.name,16,-12,260,"ForeverSuiteFontLarge")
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
    frame.settings.advanced = false
    self:BindSettings(frame.settings,name,function() self.modules.Bags:RefreshSettings(true, frame.settings) end)
end
function FS:OpenModule(name)
    if not self:IsModuleEnabled(name) or not self.modules[name].ShowWindow then return end
    if InCombatLockdown() then self:Print("Leave combat to open this tool."); return end
    GameTooltip:Hide()
    if self.window then self.window:Hide() end
    self.modules[name]:ShowWindow(false)
end
function FS:ShowConfig()
    if InCombatLockdown() and CharacterFrame and CharacterFrame:IsShown() then self:Print("Leave combat to switch windows."); return end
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
