local _,FS=...
local C,H=FS.modules.Character,FS.HUD

function C:IsOpen()
    return self.root and self.root:IsShown() or false
end

function C:CanOpen()
    if not FS:IsModuleEnabled(self.name) or InCombatLockdown() then return false end
    local rules=_G.C_GameRules
    local disabled=Enum and Enum.GameRule and Enum.GameRule.CharacterPanelDisabled
    return not (disabled and FS.Tools:Call(rules and rules.IsGameRuleActive,disabled))
end

-- Keep temporary inventory placement out of the user's saved layout.
function C:UnpairBags()
    local saved=self.pair
    if not saved or InCombatLockdown() then return end
    self.pair=nil
    for frame,state in pairs(saved) do
        frame:SetScale(state.scale); H:RestorePoints(frame,state.points)
        frame.fsCharacterPair=nil
    end
end

function C:FitWithBags()
    local bags=FS.modules.Bags.window
    local f=self.root
    if InCombatLockdown() or not self:IsOpen() or not bags or not bags:IsShown() or
        f.fsEmbeddedInConfig or bags.fsEmbeddedInConfig or f.fsContextHost or bags.fsContextHost or FS.modules.Bags:CustomBankHost() then
        self:UnpairBags()
        return false
    end
    if not self.pair then
        self.pair={}
        for _,frame in ipairs({f,bags}) do
            self.pair[frame]={points=H:SavePoints(frame),scale=frame:GetScale()}
            frame.fsCharacterPair=true
        end
    end
    local position=FS.Layout:ScreenPosition("CharacterInfo")
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local width=f:GetWidth()+bags:GetWidth()+12
    local height=math.max(f:GetHeight(),bags:GetHeight())
    local scale=math.max(.1,math.min(position and position.scale or 1,FS.db.bags.scale or 1,(w-32)/width,(h-32)/height))
    f:SetScale(scale); bags:SetScale(scale)
    f:ClearAllPoints(); f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",(w/scale-width)/2,-(h/scale-height)/2)
    bags:ClearAllPoints(); bags:SetPoint("TOPLEFT",f,"TOPRIGHT",12,0)
    return true
end

function C:ReleaseWindow()
    local f=self.root
    self:CloseSetEditor()
    self:UnpairBags()
    if f.fsDirectDragging then f:StopMovingOrSizing(); f.fsDirectDragging=nil end
    self.setName:ClearFocus(); self.titleSearch:ClearFocus(); self.titleSearch:SetText("")
    if self.records then self.records.search:ClearFocus() end
    if self.model.ClearModel then self.model:ClearModel() end
    GameTooltip:Hide()
end

function C:SelectPage(index)
    if not self.pages[index] or not self:IsOpen() or not self:CanOpen() then return end
    local changed=self.page~=index
    local character=index==1
    if changed then
        self:CloseSetEditor()
        self:ClearRecords()
        self.setName:ClearFocus(); self.titleSearch:ClearFocus(); self.confirmAction=nil
        if self.records then self.records.search:ClearFocus() end
        self.modelUnit=nil
        if not character and self.model.ClearModel then self.model:ClearModel() end
    end
    self.page=index; self:WatchPage(index)
    self.character:SetShown(character); self.side:SetShown(character); self.content:SetShown(not character)
    for i,b in ipairs(self.tabs) do self:MarkCharacterTab(b,index==i) end
    self:RefreshCharacter()
    if not character then self:OpenRecords(index) end
end

function C:ShowWindow(index,inCenter)
    if not self:CanOpen() or not self.pages[index or 1] then return end
    self:CreateNavigation()
    local f=self.root
    -- Keyboard and native opens use the equipment window. A tab change on
    -- the embedded sheet keeps its current host and its secure item buttons.
    if inCenter==nil then inCenter=f.fsEmbeddedInConfig==true end
    if FS:UseToolPage(f,inCenter) then
        self:UnpairBags()
        if not FS:ShowToolPage(f,"Character",true) then return end
    else
        FS:CloseOtherWindows(f)
        f:Show()
    end
    self:SelectPage(index or 1)
    self:RefreshCharacterTheme()
    return f
end

function C:settingsAction()
    return self:ShowWindow(1,true)
end

function C:ToggleWindow(index)
    if not self:CanOpen() then return end
    if self:IsOpen() and self.page==(index or 1) then self.root:Hide()
    else self:ShowWindow(index or 1) end
end

function C:Apply()
    if InCombatLockdown() then
        self.pending=true
        if self.events then FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",true) end
        return
    end
    local deferred=self.pending
    self.pending=nil
    if self.events then
        local enabled=FS:IsModuleEnabled(self.name)
        FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",enabled)
        FS:SetClientEventEnabled(self.events,"PLAYER_ENTERING_WORLD",enabled)
        if enabled and not self.wasEnabled then self:InstallHooks() end
        self.wasEnabled=enabled
    end
    self:SyncBindings()
    local bars=FS.modules.ActionBars
    if bars.menuRoot and bars.active and FS.db.actionBars.menu then bars:ApplyMenu() end
    if deferred and self.root and not self:IsOpen() then self:ReleaseWindow() end
    if not self:CanOpen() then
        if self:IsOpen() then self.root:Hide() end
        return
    end
    self:CreateNavigation()
    if FS.Context and FS.Context.characterSpec then FS.Context:Attach(self.root,FS.Context.characterSpec) end
    if self:IsOpen() then self:SelectPage(self.page); self:RefreshCharacterTheme() end
end
