local _,FS=...
local T=FS.Tools
local B=T:Module("Bindings","bindings",FS.L.M_ACTIONBARS_KEY_BINDINGS,FS.L.M_ACTIONBARS_SELECT_AN_ACTION_CLICK_BIND_THEN,{}, {"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"})
B.commands={}
for i=1,12 do B.commands[#B.commands+1]={command="ACTIONBUTTON"..i,label=FS.L.M_ACTIONBARS_MAIN_BAR..i} end
for bar=1,7 do for i=1,12 do B.commands[#B.commands+1]={command="MULTIACTIONBAR"..bar.."BUTTON"..i,label=FS.L.M_ACTIONBARS_EXTRA_BAR..bar.." - "..i} end end
for i=1,10 do B.commands[#B.commands+1]={command="SHAPESHIFTBUTTON"..i,label=FS.L.M_ACTIONBARS_STANCE..i}; B.commands[#B.commands+1]={command="BONUSACTIONBUTTON"..i,label=FS.L.M_ACTIONBARS_PET..i} end
local buttonCommands={
    ActionButton="ACTIONBUTTON",MultiBarBottomLeftButton="MULTIACTIONBAR1BUTTON",
    MultiBarBottomRightButton="MULTIACTIONBAR2BUTTON",MultiBarRightButton="MULTIACTIONBAR3BUTTON",
    MultiBarLeftButton="MULTIACTIONBAR4BUTTON",MultiBar5Button="MULTIACTIONBAR5BUTTON",
    MultiBar6Button="MULTIACTIONBAR6BUTTON",MultiBar7Button="MULTIACTIONBAR7BUTTON",
    StanceButton="SHAPESHIFTBUTTON",PetActionButton="BONUSACTIONBUTTON",
}
function B:CommandForButton(button)
    local name=T:Text(T:Call(button.GetName,button))
    local prefix,index=name:match("^(.-)(%d+)$")
    local command=buttonCommands[prefix]
    return command and command..index or nil
end
function B:Build()
    self.rows={}
    for _,entry in ipairs(self.commands) do
        local a,b=T:Call(GetBindingKey,entry.command)
        self.rows[#self.rows+1]={command=entry.command,text=entry.label.." | "..(a or FS.L.WORD_UNBOUND)..(b and " / "..b or "")}
    end
    self.status=self.capturing and FS.L.M_ACTIONBARS_PRESS_YOUR_NEW_KEY_ESCAPE_CANCELS or FS.L.M_ACTIONBARS_SELECT_AN_ACTION_THEN_BIND_YOUR
end
function B:StopCapture(deferPropagation)
    self.capturing=nil
    local function restorePropagation(frame)
        if not (frame and frame.SetPropagateKeyboardInput) then return end
        if InCombatLockdown() then
            self.pendingPropagate=self.pendingPropagate or {}
            self.pendingPropagate[frame]=true
            return
        end
        frame:SetPropagateKeyboardInput(true)
    end
    local function release(frame)
        if not frame then return end
        if not InCombatLockdown() or not (frame.IsProtected and frame:IsProtected()) then
            frame:EnableKeyboard(false)
        end
        if frame.SetPropagateKeyboardInput then
            if deferPropagation then
                C_Timer.After(0,function() restorePropagation(frame) end)
            else
                restorePropagation(frame)
            end
        end
    end
    release(self.quick)
    if self.capture then release(self.capture); self.capture:Hide() end
end
function B:BindKey(key)
    if not self.capturing then return end
    if not FS:IsModuleEnabled(self.name) then self:StopCapture(); return end
    local quick=self.quick and self.quick:IsShown()
    if key=="ESCAPE" or InCombatLockdown() then
        self:StopCapture(key=="ESCAPE")
        if quick then self:RefreshQuickBindings() end
        return
    end
    if key=="LSHIFT" or key=="RSHIFT" or key=="LCTRL" or key=="RCTRL" or key=="LALT" or key=="RALT" then return end
    local binding=(IsAltKeyDown and IsAltKeyDown() and "ALT-" or "")..(IsControlKeyDown and IsControlKeyDown() and "CTRL-" or "")..(IsShiftKeyDown and IsShiftKeyDown() and "SHIFT-" or "")..key
    local ok=T:Call(SetBinding,binding,self.capturing)
    if ok then T:Call(SaveBindings,T:Call(GetCurrentBindingSet) or 1) end
    self:StopCapture()
    if quick then self:RefreshQuickBindings(ok and FS.L.M_ACTIONBARS_BINDING_SAVED or FS.L.M_ACTIONBARS_THIS_KEY_COULD_NOT_BE_BOUND)
    else self:Refresh() end
end
function B:RefreshQuickBindings(message)
    local f=self.quick
    f.hint:SetText(message or FS.L.M_ACTIONBARS_CLICK_AN_ACTION_BUTTON_THEN_PRESS_2)
    for _,item in pairs(f.buttons) do
        local key=T:Call(GetBindingKey,item.command)
        local shown=(item.native.IsVisible and item.native:IsVisible()) or (not item.native.IsVisible and item.native:IsShown())
        item:SetShown(shown)
        item:SetBackdropBorderColor(FS.Themes:Accent())
        item.key:SetText(key or "")
    end
end
function B:OpenQuickBindings()
    if not FS:IsModuleEnabled(self.name) then
        FS:Print(FS.L.M_TOOLS_ENABLE..self.title..FS.L.M_TOOLS_IN_THE_CONTROL_CENTER_FIRST)
        return false
    end
    if not FS.modules.Profiles:Allowed() then return false end
    if not self.quick then
        local H=FS.HUD
        local f=CreateFrame("Frame","ForeverSuiteQuickBindings",UIParent,"BackdropTemplate")
        self.quick=f; f.buttons={}; FS.Eclipse:Surface(f,"window")
        f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:SetSize(496,106); f:SetPoint("TOP",0,-70)
        local glyph=FS.Eclipse:Icon(f,"Keyboard",24); glyph:SetPoint("TOPLEFT",16,-12)
        local heading=H:Label(f,FS.L.M_ACTIONBARS_QUICK_KEYBIND_MODE,50,-12,328)
        heading.fsFace=FS.boldFont; FS:ApplyFont(heading,17); heading:SetHeight(24)
        f.hint=H:Label(f,"",16,-45,464); f.hint:SetHeight(48)
        H:Button(f,FS.L.M_ACTIONBARS_DONE,394,-8,86,function() f:Hide() end)
        f:SetScript("OnHide",function() self:StopCapture(); FS.modules.ActionBars:RefreshBarVisibility() end)
        f:SetScript("OnKeyDown",function(_,key) self:BindKey(key) end)
        UISpecialFrames[#UISpecialFrames+1]=f:GetName()
        f:Hide()
    end
    local f,H=self.quick,FS.HUD
    FS:CloseOtherWindows(f); self:StopCapture()
    -- Bindings can be enabled on their own, without the action-bar skin.
    local buttons={}
    for prefix in pairs(buttonCommands) do
        for i=1,12 do
            local native=_G[prefix..i]
            if native and not (native.IsForbidden and native:IsForbidden()) then buttons[native]=true end
        end
    end
    for native,item in pairs(f.buttons) do
        if not buttons[native] then item:Hide(); f.buttons[native]=nil end
    end
    for native in pairs(buttons) do
        local command=self:CommandForButton(native)
        if command and not f.buttons[native] then
            local button=CreateFrame("Button",nil,f,"BackdropTemplate"); f.buttons[native]=button
            button.native=native; button.command=command
            button:SetAllPoints(native); button:SetFrameLevel(f:GetFrameLevel()+2)
            button:SetBackdrop({edgeFile=H.texture,edgeSize=2})
            button.key=FS.Widgets:Label(button); button.key:SetPoint("CENTER")
            button:RegisterForClicks("LeftButtonUp")
            button:SetScript("OnClick",function()
                if InCombatLockdown() then f:Hide(); return end
                self.capturing=command; self:RefreshQuickBindings(FS.L.M_ACTIONBARS_PRESS_A_KEY_ESCAPE_CANCELS)
                button:SetBackdropBorderColor(unpack(FS.Themes:Palette().secondary))
                f:EnableKeyboard(true)
                if f.SetPropagateKeyboardInput then f:SetPropagateKeyboardInput(false) end
            end)
        end
    end
    f:Show()
    FS.modules.ActionBars:RefreshBarVisibility()
    self:RefreshQuickBindings()
    return true
end
function B:BeginCapture()
    if not FS:IsModuleEnabled(self.name) or InCombatLockdown() or not self.selected then return end
    if not self.capture then
        self.capture=CreateFrame("Frame",nil,self.window); self.capture:SetAllPoints(); self.capture:SetFrameLevel(self.window:GetFrameLevel()+5)
        self.capture:SetScript("OnKeyDown",function(_,key) self:BindKey(key) end)
    end
    self.capturing=self.selected.command; self.capture:Show(); self.capture:EnableKeyboard(true)
    if self.capture.SetPropagateKeyboardInput then self.capture:SetPropagateKeyboardInput(false) end
end
local changed=B.SettingsChanged
function B:SettingsChanged()
    changed(self)
    if not FS:IsModuleEnabled(self.name) and not InCombatLockdown() then
        if self.quick then self.quick:Hide() end
        if self.pendingPropagate then self:Event("PLAYER_REGEN_ENABLED") end
    end
end
function B:Event(event)
    if event=="PLAYER_REGEN_ENABLED" then
        local pending=self.pendingPropagate
        if pending and not InCombatLockdown() then
            self.pendingPropagate=nil
            for frame in pairs(pending) do
                if frame.SetPropagateKeyboardInput then frame:SetPropagateKeyboardInput(true) end
                if frame.EnableKeyboard and not self.capturing then frame:EnableKeyboard(false) end
            end
        end
        return
    end
    self:StopCapture()
    if self.quick then self.quick:Hide() end
end
local create=B.CreateWindow
function B:CreateWindow() local f=create(self); if not self.closeHook then self.closeHook=true; f:HookScript("OnHide",function() self:StopCapture() end) end; return f end
B.actions={{label=FS.L.M_ACTIONBARS_BIND,run=function(self) self:BeginCapture() end},{label=FS.L.M_ACTIONBARS_UNBIND,run=function(self)
    if InCombatLockdown() or not self.selected then return end
    local a,b=T:Call(GetBindingKey,self.selected.command); if a then T:Call(SetBinding,a) end; if b then T:Call(SetBinding,b) end
    T:Call(SaveBindings,T:Call(GetCurrentBindingSet) or 1)
end},{label=FS.L.M_ACTIONBARS_GAME_UI,run=function() T:Call(KeyBindingFrame_LoadUI); if KeyBindingFrame then if ShowUIPanel then ShowUIPanel(KeyBindingFrame) else KeyBindingFrame:Show() end end end}}
