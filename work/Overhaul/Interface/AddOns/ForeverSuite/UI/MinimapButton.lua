local _, FS = ...
local shortcuts={
    {"Config",function() FS:ShowConfig() end},
    {"Profiles",function() FS:ShowWorkspacePage("profiles") end},
    {"Themes",function() FS:ShowThemePicker() end},
    {"Layouts",function() FS.Installer:ShowLayouts() end},
    {"Modules",function() FS:ShowWorkspacePage("modules") end},
    {"Notifications",function() FS.modules.Workbench:Choose("Notification Center") end},
    {"Reload UI",function()
        if not FS.modules.Profiles:Allowed() then return end
        FS.modules.Profiles:PersistCurrent(); FS:RequestReload()
    end},
}
function FS:ShowMinimapShortcuts(owner)
    GameTooltip:Hide()
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner,function(_,menu)
            for _,entry in ipairs(shortcuts) do menu:CreateButton(entry[1],entry[2]) end
        end)
    else
        local f=self.Beginner:Window("minimapShortcuts","ForeverSuite")
        local entries={}
        for _,entry in ipairs(shortcuts) do entries[#entries+1]={text=entry[1],run=entry[2]} end
        self.Beginner:Present(f,entries,"Open a ForeverSuite screen.")
    end
end
function FS:UpdateMinimapButton()
    local button = self.minimapButton
    if not button then return end
    local collector=self.modules.MinimapButtons
    if collector and collector.collected[button] then button:SetShown(self.db.minimap.show); return end
    local angle = math.rad(self.db.minimap.angle)
    local radius = math.max(Minimap:GetWidth(), Minimap:GetHeight()) / 2 + 8
    if FS.Style and FS.Style:IsSquareMinimap() then radius=radius/math.max(math.abs(math.cos(angle)),math.abs(math.sin(angle))) end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
    if self.db.minimap.show then button:Show() else button:Hide() end
end

function FS:CreateMinimapButton()
    if self.minimapButton or not Minimap then return end
    local button = CreateFrame("Button", "ForeverSuiteMinimapButton", Minimap)
    self.minimapButton = button
    button:SetSize(32, 32)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    button:SetNormalTexture(FS.icon)
    button:SetHighlightTexture(FS.icon,"ADD")
    local highlight=button.GetHighlightTexture and button:GetHighlightTexture()
    if highlight then highlight:SetAlpha(.34) end
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then FS:ShowMinimapShortcuts(button) else FS:ToggleConfig() end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("ForeverSuite 2.0 Beta")
        GameTooltip:AddLine(FS.L.TOOLTIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnDragStart", function(self)
        GameTooltip:Hide()
        self:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local cx, cy = Minimap:GetCenter()
            if not cx or not cy then return end
            local scale = Minimap:GetEffectiveScale()
            FS.db.minimap.angle = math.deg(math.atan2(y / scale - cy, x / scale - cx))
            FS:UpdateMinimapButton()
        end)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil); GameTooltip:Hide() end)
    self:UpdateMinimapButton()
end
