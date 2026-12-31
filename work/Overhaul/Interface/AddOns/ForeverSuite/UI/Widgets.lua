local _, FS = ...
FS.Widgets = {}
function FS.Widgets:Label(parent, size)
    local f = parent:CreateFontString(nil, "OVERLAY", size or "ForeverSuiteFontNormal")
    FS:ApplyFont(f); if FS.Themes then FS.Themes:Font(f) end; return f
end

-- Some clients deliver the press but never the release for buttons inside the scrolling
-- Control Center, so a plain "LeftButtonUp" click was lost. Register both edges, run the
-- action on whichever arrives first, and ignore the other half of that same click. Not every
-- client says which edge an OnClick is, so the mouse button state decides when it does not.
function FS.Widgets:ClickOnce(button, action, options)
    button.fsClickAction = action
    if options ~= nil then button.fsClickOptions = options end
    if button.fsClickOnceBound then return end
    button.fsClickOnceBound = true
    button:RegisterForClicks("LeftButtonDown", "LeftButtonUp")
    -- Native hover highlight for buttons that have none, so every button shows where it is.
    if not (options and options.noHighlight) and button.SetHighlightTexture and button.GetHighlightTexture and not button:GetHighlightTexture() then
        button:SetHighlightTexture("Interface\\Buttons\\WHITE8X8", "ADD")
        local hover = button:GetHighlightTexture(); if hover then local c=FS.Themes:Palette().accent; hover:SetVertexColor(c[1],c[2],c[3],.12) end
    end
    local pressed = {}
    if button.HookScript then
        button:HookScript("OnHide", function()
            for k in pairs(pressed) do pressed[k] = nil end
        end)
    end
    local function flash(control)
        local opts = control and control.fsClickOptions
        if opts and opts.noFlash then return end
        if not (control and control.CreateTexture and C_Timer and C_Timer.After) then return end
        local glow = control.fsClickFlash
        if not glow then
            glow = control:CreateTexture(nil, "OVERLAY"); control.fsClickFlash = glow
            glow:SetAllPoints(control); glow:SetColorTexture(1, 1, 1, .22)
        end
        local gen = (control.fsClickFlashGen or 0) + 1
        control.fsClickFlashGen = gen
        glow:Show()
        C_Timer.After(.12, function()
            if control.fsClickFlashGen == gen then glow:Hide() end
        end)
    end
    button:SetScript("OnClick", function(control, mouse, down, ...)
        local fn = button.fsClickAction
        if not fn then return end
        if control == nil then
            flash(button)
            return fn(button, mouse, false, ...)
        end
        local btn = mouse or "LeftButton"
        local now = GetTime and GetTime() or 0
        if down == nil and IsMouseButtonDown then down = IsMouseButtonDown(btn) and true or false end
        if down then pressed[btn] = now; flash(control); return fn(control, mouse, down, ...) end
        if pressed[btn] and now - pressed[btn] < 30 then pressed[btn] = nil; return end
        pressed[btn] = nil
        flash(control)
        return fn(control, mouse, down, ...)
    end)
end

function FS.Widgets:Checkbox(parent, y, onClick)
    local button = CreateFrame("CheckButton", nil, parent)
    FS.Eclipse:StyleCheck(button)
    button:EnableMouse(true)
    if button.SetMouseClickEnabled then button:SetMouseClickEnabled(true) end
    -- A check box toggles itself on every click event, so it listens to the press only.
    button:RegisterForClicks("LeftButtonDown")
    button:SetPoint("TOPLEFT", 20, y)
    button.label = FS.Widgets:Label(parent, "ForeverSuiteFontNormal")
    button.label:SetPoint("LEFT", button, "RIGHT", 4, 0)
    button:SetScript("OnClick", function(self) FS:SettingAction(onClick,self:GetChecked() and true or false) end)
    return button
end

function FS.Widgets:Button(parent, text, width, onClick)
    local button=FS.HUD:Button(parent,text,0,0,width,onClick)
    button:ClearAllPoints()
    button:SetHeight(26)
    return button
end

function FS:CloseSettingsScreens(keep)
    if self.settingsScreen~=keep then self.settingsScreen=nil end
    if self.window and self.window.embeddedPage and self.window.embeddedPage~=keep then
        local page=self.window.embeddedPage
        self.window.embeddedPage=nil; self.window.embeddedSection=nil
        self:HideToolPage(page)
    end
    if self.Beginner then
        for _, key in ipairs({"moduleWindow", "toolSettings", "searchWindow", "afkSettings", "itemResult", "talentResult", "petHelp", "recoveryWindow", "welcomeWindow", "tourWindow", "directoryWindow", "characterOverview", "moduleReset", "minimapShortcuts"}) do
            local frame = self.Beginner[key]
            if frame and frame ~= keep then frame:Hide() end
        end
    end
    for _,module in self:EachModule() do
        if module.settings and module.settings ~= keep then module.settings:Hide() end
    end
    if self.window then
        for _, key in ipairs({"settings", "gearSettings"}) do
            local frame = self.window[key]
            if frame and frame ~= keep then frame:Hide() end
        end
    end
end

-- Modal suite windows share a single foreground screen. HUD bars stay visible.
function FS:CloseOtherWindows(keep,returnToCenter,tool)
    if self.AFK and self.AFK.active and keep~=self.AFK.frame then self.AFK:Close() end
    local contextHost=self.Context and self.Context:BeforeOpen(keep)
    if self.GamePanels then self.GamePanels:CloseOther(tool or keep,contextHost) end
    local retainGroup=contextHost and keep==contextHost
    if not retainGroup then self:CloseSettingsScreens(keep) end
    if self.Extensions then for _,f in pairs({self.Extensions.form,self.Extensions.dialog}) do if f~=keep and f:IsShown() and not (retainGroup and f.fsContextHost==contextHost) then f:Hide() end end end
    if self.Installer and self.Installer.window and self.Installer.window~=keep then self.Installer.window:Hide() end
    local quick=self.modules.Bindings and self.modules.Bindings.quick
    if quick and quick~=keep and quick:IsShown() then quick:Hide() end
    if self.WindowManager then self.WindowManager:HideNativeWindows(keep,contextHost) end
    self.closingOtherWindows=true
    local bank=self.modules.Bank; local bags=self.modules.Bags
    local interaction=self.GamePanels.active or self.GamePanels.views[self.GamePanels.opening]
    local guild=self.GuildBank and self.GuildBank.window
    local bankWindow=bank and (bank.guildOpen and guild or bank.window)
    local bankPair=bankWindow and (bank.open or bank.guildOpen) and (keep==bankWindow or keep==bags.window or contextHost==bankWindow or contextHost==bags.window)
    if guild and guild~=tool and guild:IsShown() and not bankPair and not InCombatLockdown() then guild:Hide() end
    local equipment=self:IsModuleEnabled("Character") and self.modules.Character.root or CharacterFrame
    local equipmentPair=equipment and not bankPair and (keep==equipment or contextHost==equipment or
        (bags.window and (keep==bags.window or contextHost==bags.window) and equipment:IsShown()))
    if returnToCenter then self.aboutReturn=self.window and self.window:IsShown() or false end
    for _,frame in pairs({self.window,self.aboutWindow,self.Typography and self.Typography.window,self.Compatibility and self.Compatibility.window,self.Compatibility and self.Compatibility.conflictWindow}) do if frame and frame~=keep and frame:IsShown() then frame:Hide() end end
    for _,module in self:EachModule() do
        for _,key in ipairs({"window","saleReview"}) do
            local frame=module[key]
            local paired=frame==contextHost or (frame and retainGroup and frame.fsContextHost==contextHost)
                or (bankPair and (frame==bank.window or frame==bags.window))
                or (equipmentPair and (frame==bags.window or frame==equipment))
                or (interaction and frame and frame==bags.window and self.GamePanels:PairsBags(interaction.name))
            if frame and frame~=keep and frame~=tool and not paired and frame:IsShown() and not InCombatLockdown() then frame:Hide() end
        end
    end
    if CharacterFrame and CharacterFrame~=keep and not (equipmentPair and equipment==CharacterFrame)
        and not InCombatLockdown() and not (CharacterFrame.IsForbidden and CharacterFrame:IsForbidden()) and CharacterFrame:IsShown() then
        if HideUIPanel then HideUIPanel(CharacterFrame) else CharacterFrame:Hide() end
    end
    self.closingOtherWindows=false
end
