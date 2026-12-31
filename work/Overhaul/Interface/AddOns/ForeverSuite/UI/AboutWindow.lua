local _,FS=...
function FS:CreateAboutWindow()
    if self.aboutWindow then return self.aboutWindow end
    local H=self.HUD
    local f=CreateFrame("Frame","ForeverSuiteAboutWindow",UIParent,"BackdropTemplate"); self.aboutWindow=f; self.Eclipse:Surface(f,"window")
    f:SetSize(510,330); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
    f:SetScale(math.min(1,(UIParent:GetWidth()-32)/510,(UIParent:GetHeight()-32)/330))
    f.logo=f:CreateTexture(nil,"ARTWORK"); f.logo:SetTexture(self.logo); f.logo:SetSize(220,55); f.logo:SetPoint("TOPLEFT",24,-12)
    f.title=H:Label(f,"",24,-86,465,"ForeverSuiteFontLarge")
    f.body=H:Label(f,"",24,-125,465,"ForeverSuiteFontNormal"); f.body:SetHeight(155)
    f.hideStartup=self.Widgets:Checkbox(f,-223,function(checked) self.db.patchLog.showOnLoad=not checked end)
    f.hideStartup.label:SetText("Don't show again at startup")
    f.close=H:Button(f,FS.Text.close,360,-276,130,function()
        if f.fsEmbeddedInConfig then
            self:ClearEmbedded(true)
            return
        end
        f:Hide()
        if self.installerReturn then self.installerReturn=false; self.Installer:Refresh(); self.Installer.window:Show()
        elseif self.aboutReturn then self.aboutReturn=false; self:ShowConfig() end
    end)
    UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteAboutWindow"
    function f:LayoutText()
        local function at(frame,x,y) frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",x,-y) end
        local embedded=self.fsEmbeddedInConfig and FS.window and self:GetParent()==FS.window.bodyContent
        local panelWidth=embedded and 900 or 510
        local textWidth=embedded and 852 or 465
        self:SetWidth(panelWidth)
        local y=86+H:TextHeight(self.title,textWidth,2)+16; at(self.body,24,y)
        y=y+H:TextHeight(self.body,textWidth,36)+20
        if self.hideStartup:IsShown() then
            at(self.hideStartup,24,y); H:TextHeight(self.hideStartup.label,textWidth-40,3)
            y=y+math.max(30,self.hideStartup.label:GetHeight())+18
        end
        self.close:SetWidth(embedded and 220 or 130)
        at(self.close,embedded and 24 or 360,y); self:SetHeight(math.max(330,y+H:FitButton(self.close,2)+20))
        if embedded then self:SetScale(1)
        else self:SetScale(math.min(1,(UIParent:GetWidth()-32)/panelWidth,(UIParent:GetHeight()-32)/self:GetHeight())) end
    end
    f:Hide(); return f
end
function FS:RefreshAboutWindow()
    local f=self.aboutWindow; if not f then return end
    local patches=self.aboutMode=="patch" or self.aboutMode=="update"
    f.close:SetText(self.installerReturn and "Back to setup" or (f.fsEmbeddedInConfig and FS.Text.back or FS.Text.close))
    f.hideStartup:SetShown(patches); f.hideStartup.label:SetShown(patches)
    if patches then
        local entry=self.patchNotes[1]
        f.title:SetText(self.aboutMode=="update" and "What’s new" or "Patch log")
        f.body:SetText("Build "..entry.version.."\n\n"..table.concat(entry.lines,"\n\n"))
        f.hideStartup:SetChecked(not self.db.patchLog.showOnLoad)
    else
        f.title:SetText("Credits")
        f.body:SetText("Created by DeluxiZ with help from AI.\n\nTypography by Natanael Gama (Cinzel) and Mikhail Sharanda (Manrope).\n\nThank you for using ForeverSuite.")
    end
    f:LayoutText()
end
function FS:ShowPatchLog(fromSetup,fromUpdate)
    if InCombatLockdown() and (FS.modules.Character:IsOpen() or (CharacterFrame and CharacterFrame:IsShown())) then self:Print("Leave combat to switch windows."); return end
    self.installerReturn=fromSetup==true
    local f=self:CreateAboutWindow()
    self.aboutMode=fromUpdate and "update" or "patch"
    if not fromSetup and not fromUpdate then
        f.fsEmbeddedInConfig=true
        self:RefreshAboutWindow()
        self:ShowEmbedded(f,self.window and self.window.activeSection or "tools")
        f:LayoutText(); self:LayoutConfigText()
    else
        f.fsEmbeddedInConfig=false
        if f:GetParent()~=UIParent then f:SetParent(UIParent) end
        self.Eclipse:Surface(f,"window"); f:ClearAllPoints(); f:SetPoint("CENTER")
        self:CloseOtherWindows(f, true)
        self:RefreshAboutWindow(); f:Show()
    end
    return true
end
function FS:ShowCredits()
    if InCombatLockdown() and (FS.modules.Character:IsOpen() or (CharacterFrame and CharacterFrame:IsShown())) then self:Print("Leave combat to switch windows."); return end
    self.installerReturn=false
    local f=self:CreateAboutWindow()
    self.aboutMode="credits"
    f.fsEmbeddedInConfig=true
    self:RefreshAboutWindow()
    self:ShowEmbedded(f,self.window and self.window.activeSection or "tools")
    f:LayoutText(); self:LayoutConfigText()
end
