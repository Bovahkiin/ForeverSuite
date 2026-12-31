local _,FS=...
local C,H,T=FS.modules.Character,FS.HUD,FS.Tools

-- Forever's character commands do not follow the six tab indices.
local commands={TOGGLECHARACTER0=1,TOGGLECHARACTER2=2,TOGGLECHARACTER4=4,TOGGLECURRENCY=5}
C.bindingKeys={}
C.bindingButtons={}

local function bindingButton(index)
    local button=C.bindingButtons[index]
    if not button then
        button=CreateFrame("Button","ForeverSuiteCharacterKey"..index,C.bindingOwner)
        FS.Widgets:ClickOnce(button,function()
            if C:CanOpen() then C:ToggleWindow(index) end
        end,{noHighlight=true,noFlash=true})
        C.bindingButtons[index]=button
    end
    return button
end

local function collectKeys(requested,index,...)
    for i=1,select("#",...) do
        local key=T:Text((select(i,...)))
        if key~="" then requested[key]=index end
    end
end

local function synchronize()
    local requested={}
    if C:CanOpen() and _G.GetBindingKey and _G.SetOverrideBindingClick and _G.ClearOverrideBindings then
        for command,index in pairs(commands) do
            collectKeys(requested,index,T:Call(_G.GetBindingKey,command))
        end
    end
    -- Only release our own overrides. Leaving unchanged keys alone also stops
    -- asynchronous UPDATE_BINDINGS events from starting another refresh cycle.
    for key,index in pairs(C.bindingKeys) do
        if requested[key]~=index then
            local ok,result=pcall(_G.ClearOverrideBindings,C.bindingOwner)
            if not ok or result==false then return end
            C.bindingKeys={}
            break
        end
    end
    for key,index in pairs(requested) do
        if C.bindingKeys[key]~=index then
            C.bindingOwner=C.bindingOwner or CreateFrame("Frame",nil,UIParent)
            local button=bindingButton(index)
            local ok,result=pcall(_G.SetOverrideBindingClick,C.bindingOwner,false,key,button:GetName(),"LeftButton")
            if ok and result~=false then C.bindingKeys[key]=index end
        end
    end
end

function C:SyncBindings()
    if self.syncingBindings or InCombatLockdown() then return end
    self.syncingBindings=true
    local ok,err=pcall(synchronize)
    self.syncingBindings=nil
    if not ok then error(err,0) end
end

local function accessible(frame)
    return H:Safe(frame) and frame and not (frame.IsForbidden and frame:IsForbidden())
end

local function redirect(frame,name,toggle)
    if C.redirecting or not C:CanOpen() or not accessible(frame) or frame~=_G.CharacterFrame or not frame:IsShown() then return end
    name=T:Text(name)
    for index,page in ipairs(C.pages) do
        if page.frame==name then
            local panel=_G[name]
            if panel and (not accessible(panel) or not H:Safe(panel.hidden) or panel.hidden) then return end
            C.redirecting=true
            if _G.HideUIPanel then T:Call(_G.HideUIPanel,frame) else T:Call(frame.Hide,frame) end
            C.redirecting=nil
            if not accessible(frame) or frame:IsShown() or not C:CanOpen() then return end
            if toggle then C:ToggleWindow(index) else C:ShowWindow(index) end
            return
        end
    end
end

function C:InstallHooks()
    if not self.toggleHooked and type(_G.ToggleCharacter)=="function" and hooksecurefunc then
        hooksecurefunc("ToggleCharacter",function(name,onlyShow)
            C.nativeOpenToken=nil
            if H:Safe(onlyShow) then redirect(_G.CharacterFrame,name,not onlyShow) end
        end)
        self.toggleHooked=true
    end
    local frame=_G.CharacterFrame
    if not accessible(frame) or self.nativeHookFrame==frame or not frame.HookScript then return end
    frame:HookScript("OnShow",function(native)
        if C.redirecting or not C:CanOpen() or not accessible(native) then return end
        -- ToggleCharacter runs its post-hook after OnShow. Give it first claim
        -- so we preserve onlyShow and never toggle the same window twice.
        local token={}
        C.nativeOpenToken=token
        C_Timer.After(0,function()
            if C.nativeOpenToken~=token then return end
            C.nativeOpenToken=nil
            if not accessible(native) or not H:Safe(native.activeSubframe) then return end
            redirect(native,native.activeSubframe or C.pages[1].frame,false)
        end)
    end)
    frame:HookScript("OnHide",function() C.nativeOpenToken=nil end)
    self.nativeHookFrame=frame
end
