local _, FS = ...
local WHITE = "Interface\\Buttons\\WHITE8X8"
local tabs = {{"home","Tools"},{"settings","Settings"},{"modules","Modules"},{"profiles","Profiles"}}
local function modulePage(page)
    return page=="modules" or page=="settings"
end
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
local function button(parent, value, width, action)
    local f = CreateFrame("Button", nil, parent, "BackdropTemplate")
    f:SetSize(width, 28)
    FS.Themes:Register(f,"Button")
    f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    f:SetBackdropColor(0.08, 0.11, 0.15, 1); FS.Themes:Paint(f,"SetBackdropBorderColor",.16,.22,.29,1,.5)
    local label = f:CreateFontString(nil, "OVERLAY", "ForeverSuiteFontSmall")
    f.fsLabel=label
    label:SetPoint("CENTER"); f:SetFontString(label); f:SetText(value)
    f:SetScript("OnClick", function(...) return FS:SettingAction(action,...) end)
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
function FS:SetModuleFilter(query,mode)
    local f=self.window; if not f then return end
    local wasDefault=(f.moduleQuery or "")=="" and (f.moduleFilter or "All")=="All"
    query=type(query)=="string" and query:lower():match("^%s*(.-)%s*$") or f.moduleQuery or ""
    mode=mode or f.moduleFilter or "All"
    if mode~="All" and mode~="Enabled" and mode~="Disabled" then mode="All" end
    local isDefault=query=="" and mode=="All"
    if wasDefault and not isDefault then f.unfilteredPage=f.cardPage end
    f.moduleQuery=query; f.moduleFilter=mode
    f.cardPage=isDefault and (wasDefault and f.cardPage or f.unfilteredPage or 1) or 1
    self:RefreshConfig()
    self:ScrollConfig(0)
end
function FS:ClearModuleFilter()
    local f=self.window; if not f then return end
    f.filterUpdating=true; f.moduleSearch:SetText(""); f.filterUpdating=false
    self:SetModuleFilter("","All"); f.moduleSearch:ClearFocus()
end
function FS:ShowWorkspacePage(page)
    local f=self:CreateConfigWindow()
    if f.workspacePage~=page then f.cardPage=1; f.unfilteredPage=1 end
    f.workspacePage=page
    self:ClearModuleFilter()
    if not f:IsShown() then self:ShowConfig() end
end
function FS:FilterModuleCards()
    local f=self.window; local names={}; local tokens={}
    for token in (f.moduleQuery or ""):gmatch("%S+") do tokens[#tokens+1]=token end
    for _,name in ipairs(f.moduleOrder) do
        local card=f.cards[name]; local enabled=self:IsModuleEnabled(name)
        local match=f.moduleFilter=="All" or (f.moduleFilter=="Enabled" and enabled) or (f.moduleFilter=="Disabled" and not enabled)
        for _,token in ipairs(tokens) do if not card.searchText:find(token,1,true) then match=false; break end end
        if match then names[#names+1]=name; card.page=math.floor((#names-1)/8)+1; card.position=(#names-1)%8
        else card.page=0 end
    end
    f.filteredNames=names; f.filteredCount=#names; f.filteredPages=math.max(1,math.ceil(#names/8))
    f.cardPage=math.max(1,math.min(f.filteredPages,f.cardPage))
end
function FS:PaintModuleCard(name)
    local card=self.window and self.window.cards[name]; if not card then return end
    local c=self.moduleCardColors[name]; local enabled=self:IsModuleEnabled(name); local factor=self.Themes:Current()==10 and .23 or 1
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
    local r,g,b=self.Themes:Accent(); local paper=self.Themes:Current()==10
    if self.NativeWindows then self.NativeWindows:Surface(f,true) end
    f.headerFill:SetDrawLayer("ARTWORK",-1)
    if f.headerFill.SetGradient and CreateColor then
        -- Gradients multiply the base texture color. Start from white rather
        -- than multiplying two dark fills into a black header.
        f.headerFill:SetColorTexture(1,1,1,1); f.headerFill:SetVertexColor(1,1,1,1)
        f.headerFill:SetGradient("VERTICAL",CreateColor(paper and .53 or .12,paper and .43 or .15,paper and .29 or .20,1),CreateColor(paper and .68 or .14+r*.08,paper and .57 or .17+g*.08,paper and .39 or .22+b*.08,1))
    else f.headerFill:SetColorTexture(paper and .53 or .14+r*.04,paper and .43 or .17+g*.04,paper and .29 or .22+b*.04,1) end
    if f.brandWatermark then f.brandWatermark:SetAlpha(paper and .05 or .075) end
    if not f.headerRule then
        f.headerRule=f:CreateTexture(nil,"ARTWORK"); f.headerRule:SetHeight(1)
        f.headerRule:SetPoint("BOTTOMLEFT",f.headerFill,"BOTTOMLEFT",20,0); f.headerRule:SetPoint("BOTTOMRIGHT",f.headerFill,"BOTTOMRIGHT",-20,0)
    end
    f.headerRule:SetColorTexture(r,g,b,.45)
end
function FS:CreateConfigWindow()
    if self.window then return self.window end
    local frame = CreateFrame("Frame", "ForeverSuiteConfigWindow", UIParent, "BackdropTemplate")
    self.window = frame
    frame.workspacePage = "home"
    frame:SetSize(940, 760)
    frame:SetScale(math.min(1, (UIParent:GetWidth() - 32) / 940, (UIParent:GetHeight() - 32) / 760))
    frame:SetPoint("CENTER", UIParent, "CENTER", self.db.window.x, self.db.window.y)
    frame:SetFrameStrata("DIALOG"); frame:SetClampedToScreen(true); frame:SetMovable(true)
    frame:EnableMouse(true); frame:RegisterForDrag("LeftButton")
    frame:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    frame:SetBackdropColor(0.035, 0.045, 0.065, 0.98); frame:SetBackdropBorderColor(0.16, 0.22, 0.29, 1)
    FS.Themes:Register(frame)
    local header = frame:CreateTexture(nil, "BACKGROUND")
    frame.headerFill=header; header:SetColorTexture(0.055, 0.075, 0.105, 1); header:SetSize(938, 84); header:SetPoint("TOPLEFT", 1, -1)
    local watermark = frame:CreateTexture(nil, "ARTWORK"); frame.brandWatermark=watermark; watermark:SetTexture(self.emblem)
    watermark:SetSize(330, 330); watermark:SetPoint("BOTTOMRIGHT", -46, 65); watermark:SetAlpha(0.075)
    local accent = frame:CreateTexture(nil, "ARTWORK"); FS.Themes:Paint(accent,"SetColorTexture",.12,.72,.86,1)
    accent:SetHeight(2); accent:SetPoint("TOPLEFT", 1, -1); accent:SetPoint("TOPRIGHT", -1, -1)
    frame:SetScript("OnDragStart", function(f) f:StartMoving() end)
    frame:SetScript("OnDragStop", function(f)
        f:StopMovingOrSizing()
        local x, y = f:GetCenter(); local ux, uy = UIParent:GetCenter()
        if x and y and ux and uy then FS.db.window.x, FS.db.window.y = x - ux, y - uy end
    end)
    frame:SetScript("OnHide", function(f) f:StopMovingOrSizing() end)
    frame.close=button(frame,"X",32,function() frame:Hide() end); frame.close:SetPoint("TOPRIGHT",-8,-8)
    local logo = frame:CreateTexture(nil, "ARTWORK")
    frame.logo = logo
    logo:SetTexture(self.logo); logo:SetSize(182, 48); logo:SetPoint("TOPLEFT", 24, -10)
    frame.author = text(frame, "Made by DeluxiZ", 218, -24, 172)
    frame.title = text(frame, "Control Center", 402, -24, 178, "ForeverSuiteFontNormal")
    frame.tabs={}
    for _,entry in ipairs(tabs) do
        local page=entry[1]
        local tab=button(frame,entry[2],128,function() self:ShowWorkspacePage(page) end)
        tab.indicator=tab:CreateTexture(nil,"OVERLAY")
        FS.Themes:Paint(tab.indicator,"SetColorTexture",.24,.80,.90,1)
        tab.indicator:SetHeight(2)
        tab.indicator:SetPoint("BOTTOMLEFT",1,0)
        tab.indicator:SetPoint("BOTTOMRIGHT",-1,0)
        frame.tabs[page]=tab
    end
    frame.profiles=self.modules.Profiles:CreateBar(frame)
    frame.moduleQuery=""; frame.moduleFilter="All"
    frame.moduleSearch=CreateFrame("EditBox",nil,frame,"BackdropTemplate"); FS.HUD:Skin(frame.moduleSearch); FS.Themes:Register(frame.moduleSearch,"Button")
    frame.moduleSearch:SetAutoFocus(false); frame.moduleSearch:SetMaxLetters(100); frame.moduleSearch:SetTextInsets(12,12,0,0); FS:ApplyFont(frame.moduleSearch,14)
    frame.moduleSearch:SetText("")
    frame.searchHint=text(frame.moduleSearch,"Search tools and settings",12,-8,270); frame.searchHint:SetTextColor(.5,.65,.75)
    frame.moduleSearch:SetScript("OnTextChanged",function(b)
        if frame.filterUpdating then return end
        local value=b:GetText()
        if value:find("%S") and (frame.workspacePage=="home" or frame.workspacePage=="profiles" or frame.workspacePage=="general") then
            frame.workspacePage="allTools"
        end
        self:SetModuleFilter(value)
    end)
    frame.moduleSearch:SetScript("OnEscapePressed",function() self:ClearModuleFilter() end)
    frame.moduleSearch:SetScript("OnEnterPressed",function(b)
        b:ClearFocus()
        if frame.moduleQuery~="" then FS.Beginner:Search(frame.moduleQuery) end
    end)
    frame.clearModuleSearch=button(frame,"Clear",140,function() self:ClearModuleFilter() end)
    frame.moduleFilterButton=button(frame,"All modules",260,function()
        local nextMode={All="Enabled",Enabled="Disabled",Disabled="All"}; self:SetModuleFilter(nil,nextMode[frame.moduleFilter])
    end)
    frame.emptyModules=text(frame,"No modules found. Clear the filters or try a different word.",24,-200,850)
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
        card:SetSize(432, 80); local position=(i-1)%8; card:SetPoint("TOPLEFT",24+(position%2)*460,-176-math.floor(position/2)*88)
        card:RegisterForClicks("LeftButtonUp")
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
        card:SetScript("OnClick", function()
            animation:Stop(); flash:Show(); animation:Play(); FS.Beginner:ShowModule(name)
        end)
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
    frame.previousModules=button(frame,"Previous modules",150,function() frame.cardPage=math.max(1,frame.cardPage-1); self:RefreshConfig(); self:ScrollConfig(0) end); frame.previousModules:SetPoint("TOPLEFT",24,-531)
    frame.nextModules=button(frame,"Next modules",150,function() frame.cardPage=math.min(frame.filteredPages or 1,frame.cardPage+1); self:RefreshConfig(); self:ScrollConfig(0) end); frame.nextModules:SetPoint("TOPRIGHT",-24,-531)
    frame.modulePage=text(frame,"",400,-539,200)
    frame.general=text(frame, "GENERAL", 24, -579, 500, "ForeverSuiteFontNormal")
    frame.minimap = self.Widgets:Checkbox(frame, -607, function(value)
        self.db.minimap.show = value; self:UpdateMinimapButton()
    end)
    frame.welcome = self.Widgets:Checkbox(frame, -648, function(value) self.db.welcome = value end)
    frame.help=text(frame, "Manage the appearance and layout of your interface, or reopen Guided Setup.", 24, -682, 850)
    frame.typography=button(frame,"Text & Fonts",250,function() FS.Typography:Show() end); frame.typography:SetPoint("TOPLEFT",24,-740)
    frame.setup=button(frame,"Guided setup",290,function() FS.Installer:Show() end)
    frame.appearance=button(frame,"Appearance",250,function() FS.Installer:ShowThemes() end)
    frame.tools=button(frame,"Find a setting",290,function() FS.Beginner:Search(frame.moduleQuery) end)
    frame.undo=button(frame,"Undo last setting",290,function() FS.Extensions:Undo() end)
    frame.addons=button(frame,"Other addons",250,function() FS.Compatibility:Show() end)
    frame.recovery=button(frame,"Help with layout",290,function() FS.Beginner:ShowRecovery() end)
    frame.tour=button(frame,"Quick tour",290,function() FS.Beginner:ShowTour() end)
    frame.workbench=button(frame,"More tools",250,function() FS.modules.Workbench:ShowWindow() end)
    frame.favorites=button(frame,"Favorite settings",290,function() FS.modules.Workbench:Choose("Favorites") end)
    frame.nextSteps=button(frame,"Next steps",250,function() FS.modules.Workbench:Choose("Next steps") end)
    frame.included=button(frame,"What's Included?",290,function() FS.Beginner:ShowDirectory(false) end)
    frame.modulesPage=button(frame,"Modules",290,function() FS.Beginner:ShowDirectory(true) end)
    frame.characterOverview=button(frame,"Character Overview",250,function() FS.Beginner:ShowCharacterOverview() end)
    frame.layoutPresets=button(frame,"Layout Presets",210,function() FS.Installer:ShowLayouts() end)
    frame.disableAll=button(frame,"Disable all modules",290,function() self:DisableAllModules() end)
    frame.disableAll:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine("Disable all modules")
        GameTooltip:AddLine("Includes every module page. Settings and profiles are kept. Undo last setting restores the previous module choices.",.8,.9,1,true); GameTooltip:Show()
    end)
    frame.disableAll:SetScript("OnLeave",function() GameTooltip:Hide() end)
    frame.generalSettings=button(frame,"General settings",210,function() self:ShowWorkspacePage("general") end)
    frame.moduleSettings=button(frame,"Back to Settings",210,function() self:ShowWorkspacePage("settings") end)
    frame.reset = button(frame, "", 160, function() self:ResetDatabase(); if frame.settings then self.modules.Bags:RefreshSettings(true, frame.settings) end; self.modules.Gear:Refresh() end)
    frame.reset:SetPoint("BOTTOMLEFT", 24, 16)
    frame.reload = button(frame, "Reload UI", 160, function() ReloadUI() end)
    frame.reload:SetPoint("BOTTOMRIGHT", -24, 16)
    frame.patchLog = button(frame,"Patch Log",160,function() self:ShowPatchLog() end)
    frame.patchLog:SetPoint("BOTTOMLEFT",207,16)
    frame.credits = button(frame,"Credits",160,function() self:ShowCredits() end)
    frame.credits:SetPoint("BOTTOMLEFT",573,16)
    frame.move = button(frame, "Move Frames", 160, function() self.Layout:Start() end)
    frame.move:SetPoint("BOTTOM", 0, 16)
    self:CreateConfigViewport(frame)
    self.Workspace:Build(frame)
    frame:SetScript("OnUpdate",function(_,elapsed)
        frame.moduleStateElapsed=(frame.moduleStateElapsed or 0)+elapsed
        if frame.moduleStateElapsed<.25 then return end; frame.moduleStateElapsed=0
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
    local page=f.workspacePage
    local hasCards=modulePage(page)
    local managing=page=="modules"
    local general=page=="general"
    local closeWidth=math.max(32,(f.close.fsLabel and size(f.close.fsLabel) or 12)+16)
    fitButton(f.close,closeWidth)
    local title=place(f.title,396,24,174,2)
    local author=place(f.author,219,24,165,3)
    local searchHeight=math.max(34,size(f.moduleSearch)+12)
    local searchWidth=math.min(302,940-580-closeWidth-24)
    f.moduleSearch:ClearAllPoints(); f.moduleSearch:SetPoint("TOPLEFT",580,-16); f.moduleSearch:SetSize(searchWidth,searchHeight)
    local headerBottom=math.max(72,24+math.max(title,author)+10,16+searchHeight+10,8+f.close:GetHeight()+10)
    local tabBottom=headerBottom
    for i,entry in ipairs(tabs) do
        local tab=f.tabs[entry[1]]
        tab:ClearAllPoints(); tab:SetPoint("TOPLEFT",24+(i-1)*136,-headerBottom)
        tabBottom=math.max(tabBottom,headerBottom+fitButton(tab,128,2))
        local selected=entry[1]==page or entry[1]=="home" and page=="allTools" or entry[1]=="settings" and general
        tab.indicator:SetShown(selected)
    end
    local bodyTop=tabBottom+8
    f.headerFill:SetHeight(bodyTop-2)
    f.profiles:SetShown(page=="profiles")
    for _, node in ipairs({f.general,f.minimap,f.minimap.label,f.welcome,f.welcome.label,f.help,f.typography,f.setup,
        f.appearance,f.tools,f.undo,f.addons,f.recovery,f.tour,f.workbench,f.favorites,f.nextSteps,f.included,
        f.modulesPage,f.characterOverview,f.layoutPresets,f.moduleSettings}) do node:SetShown(general) end
    for _,node in ipairs({f.modulePage,f.previousModules,f.nextModules}) do node:SetShown(hasCards) end
    f.moduleFilterButton:SetShown(managing)
    f.clearModuleSearch:SetShown(hasCards)
    f.generalSettings:SetShown(page=="settings")
    f.disableAll:SetShown(managing)
    local searchTop=bodyTop+14
    fitButton(f.clearModuleSearch,140); fitButton(f.moduleFilterButton,248,2)
    f.clearModuleSearch:ClearAllPoints(); f.clearModuleSearch:SetPoint("TOPLEFT",496,-searchTop-(searchHeight-f.clearModuleSearch:GetHeight())/2)
    f.moduleFilterButton:ClearAllPoints(); f.moduleFilterButton:SetPoint("TOPLEFT",648,-searchTop-(searchHeight-f.moduleFilterButton:GetHeight())/2)
    f.searchHint:ClearAllPoints(); f.searchHint:SetPoint("LEFT",f.moduleSearch,"LEFT",12,0); f.searchHint:SetWidth(searchWidth-24); f.searchHint:SetHeight(size(f.searchHint)+5)
    f.searchHint:SetText(size(f.searchHint)>22 and "Search" or "Search tools and settings")
    if f.searchHint.SetMaxLines then f.searchHint:SetMaxLines(1) end
    f.generalSettings:ClearAllPoints(); f.generalSettings:SetPoint("TOPLEFT",24,-searchTop)
    fitButton(f.generalSettings,225,2)
    local cardsTop=searchTop+math.max(searchHeight,f.generalSettings:GetHeight(),f.moduleFilterButton:GetHeight())+14
    place(f.emptyModules,24,cardsTop+40,892,3)
    local cardHeight=80
    for _,c in pairs(f.cards) do
        local title=place(c.heading,68,12,345,2)
        local description=place(c.detail,68,16+title,345,2)
        local toggle=fitButton(c.toggle,math.min(220,math.max(116,(c.toggle.fsLabel and size(c.toggle.fsLabel) or 14)*8*.65+20)))
        c.bodyEnd=16+title+description
        cardHeight=math.max(cardHeight,c.bodyEnd+(managing and toggle or size(c.hint))+20)
    end
    for _,c in pairs(f.cards) do
        c.card:SetSize(432,cardHeight); c.card:ClearAllPoints(); c.card:SetPoint("TOPLEFT",24+c.position%2*460,-cardsTop-math.floor(c.position/2)*(cardHeight+8))
        c.hint:ClearAllPoints(); c.hint:SetPoint("BOTTOMLEFT",68,12)
        c.hint:SetWidth(225); c.hint:SetHeight(size(c.hint)+5); c.hint:SetShown(page=="settings")
        c.toggle:SetShown(managing)
        c.toggle:ClearAllPoints(); c.toggle:SetPoint("BOTTOMRIGHT",-14,10)
    end
    local navTop=cardsTop+4*(cardHeight+8)+4
    local navHeight=math.max(fitButton(f.previousModules,210,2),fitButton(f.nextModules,210,2))
    f.previousModules:ClearAllPoints(); f.previousModules:SetPoint("TOPLEFT",24,-navTop)
    f.nextModules:ClearAllPoints(); f.nextModules:SetPoint("TOPRIGHT",-24,-navTop)
    place(f.modulePage,248,navTop+6,444,1); f.modulePage:SetJustifyH("CENTER")
    local moduleBottom=navTop+navHeight+24
    f.disableAll:ClearAllPoints(); f.disableAll:SetPoint("TOPLEFT",24,-moduleBottom)
    if managing then moduleBottom=moduleBottom+fitButton(f.disableAll,290,2)+12 end
    local y=searchTop
    f.moduleSettings:ClearAllPoints(); f.moduleSettings:SetPoint("TOPLEFT",24,-y)
    y=y+fitButton(f.moduleSettings,210,2)+18
    y=y+place(f.general,24,y,850,1)+12
    for _,b in ipairs({f.minimap,f.welcome}) do
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",20,-y)
        b.label:SetWidth(800); b.label:SetHeight(size(b.label)+5)
        y=y+math.max(30,size(b.label)+12)+10
    end
    y=y+place(f.help,24,y,850,3)+18
    fitButton(f.typography,290,2); f.typography:ClearAllPoints(); f.typography:SetPoint("TOPLEFT",24,-y)
    fitButton(f.setup,290,2); f.setup:ClearAllPoints(); f.setup:SetPoint("TOPLEFT",330,-y)
    fitButton(f.appearance,250,2); f.appearance:ClearAllPoints(); f.appearance:SetPoint("TOPLEFT",636,-y)
    y=y+math.max(f.typography:GetHeight(),f.setup:GetHeight(),f.appearance:GetHeight())+14
    fitButton(f.tools,290,2); f.tools:ClearAllPoints(); f.tools:SetPoint("TOPLEFT",24,-y)
    fitButton(f.undo,290,2); f.undo:ClearAllPoints(); f.undo:SetPoint("TOPLEFT",330,-y)
    fitButton(f.addons,250,2); f.addons:ClearAllPoints(); f.addons:SetPoint("TOPLEFT",636,-y)
    y=y+math.max(f.tools:GetHeight(),f.undo:GetHeight(),f.addons:GetHeight())+10
    for i, b in ipairs({f.recovery,f.tour,f.workbench}) do
        fitButton(b,i==3 and 250 or 290,2)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",({24,330,636})[i],-y)
    end
    y=y+math.max(f.recovery:GetHeight(),f.tour:GetHeight(),f.workbench:GetHeight())+10
    local directoryHeight=0
    for i,b in ipairs({f.included,f.modulesPage,f.characterOverview,f.layoutPresets}) do
        directoryHeight=math.max(directoryHeight,fitButton(b,211,2))
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",24+(i-1)*226,-y)
    end
    y=y+directoryHeight+10
    fitButton(f.favorites,290,2); f.favorites:ClearAllPoints(); f.favorites:SetPoint("TOPLEFT",24,-y)
    fitButton(f.nextSteps,290,2); f.nextSteps:ClearAllPoints(); f.nextSteps:SetPoint("TOPLEFT",330,-y)
    y=y+math.max(f.favorites:GetHeight(),f.nextSteps:GetHeight())+12
    local footer=28
    for _,b in ipairs({f.reset,f.patchLog,f.move,f.credits,f.reload}) do footer=math.max(footer,fitButton(b,160,2)) end
    for _,b in ipairs({f.reset,f.patchLog,f.credits,f.reload}) do b:SetShown(general) end
    local workspaceBottom=self.Workspace:Layout(f,page)
    local contentBottom=hasCards and moduleBottom or general and y or bodyTop+workspaceBottom
    self:FitConfigViewport(bodyTop,contentBottom,footer,740)
end
function FS:RefreshConfig()
    self:PaintControlCenter()
    local frame = self.window; if not frame then return end
    frame.minimap.label:SetText(self.L.MINIMAP); frame.minimap:SetChecked(self.db.minimap.show)
    frame.welcome.label:SetText(self.L.WELCOME); frame.welcome:SetChecked(self.db.welcome)
    frame.reset:SetText(self.L.RESET)
    frame.appearance:SetText("Theme: "..self.db.appearance.theme)
    self.modules.Profiles:RefreshSettings()
    self:FilterModuleCards()
    for name, card in pairs(frame.cards) do
        if card.page~=frame.cardPage then card.hovered=false end
        card.card:SetShown(modulePage(frame.workspacePage) and card.page==frame.cardPage)
        self:PaintModuleCard(name)
    end
    frame.previousModules:SetEnabled(frame.cardPage>1); frame.nextModules:SetEnabled(frame.cardPage<frame.filteredPages)
    frame.clearModuleSearch:SetEnabled(frame.moduleQuery~="" or frame.moduleFilter~="All")
    frame.searchHint:SetShown(frame.moduleQuery=="")
    frame.emptyModules:SetShown(modulePage(frame.workspacePage) and frame.filteredCount==0)
    local labels={All="All modules",Enabled="Enabled only",Disabled="Disabled only"}; frame.moduleFilterButton:SetText(labels[frame.moduleFilter])
    if frame.moduleQuery~="" or frame.moduleFilter~="All" then frame.modulePage:SetText(frame.filteredCount.." matches | "..frame.cardPage.."/"..frame.filteredPages)
    else frame.modulePage:SetText("Modules "..frame.cardPage.." / "..frame.filteredPages) end
    self:LayoutConfigText()
    if frame.settings then self.modules.Bags:RefreshSettings(false, frame.settings) end
    self.modules.Gear:RefreshSettings()
    for _, name in ipairs({ "UnitFrames", "ActionBars", "Nameplates" }) do self.modules[name]:RefreshSettings() end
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
