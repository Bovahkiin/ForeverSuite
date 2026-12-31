local _,FS=...
local S={plates=setmetatable({},{__mode="k"}),native=setmetatable({},{__mode="k"})}; FS.Style=S
local H=FS.HUD
function S:Plate(owner,kind)
    -- ResizeLayoutMixin measures visible children AND regions. Decorative
    -- frames extend outside the native bounds and must never resize their owner.
    if not owner or not owner.GetFrameLevel or (owner.IsForbidden and owner:IsForbidden()) then return end
    local f=self.plates[owner]
    if not f then
        local bars=FS.modules.ActionBars
        local nativeBar=bars and (bars:IsNativeBar(owner.GetName and owner:GetName()) or owner==BagsBar or owner==MainMenuBarBagButtons)
        f=nativeBar and bars:CreateDecoration(owner) or CreateFrame("Frame",nil,owner,"BackdropTemplate"); f.fsSuiteStyle=true; f.ignoreInLayout=true; self.plates[owner]=f
        f:ClearAllPoints()
        local pad=nativeBar and 7 or 5
        f:SetPoint("TOPLEFT",owner,"TOPLEFT",-pad,pad); f:SetPoint("BOTTOMRIGHT",owner,"BOTTOMRIGHT",pad,-pad)
        f:SetFrameLevel(math.max(0,owner:GetFrameLevel()-1)); f:EnableMouse(false)
        local themes=FS.Themes
        if not nativeBar then
            H:Skin(f,true); f:SetBackdropColor(unpack(themes:Palette().surface))
            themes:Paint(f,"SetBackdropBorderColor",.12,.45,.54,.7,.5)
        end
    end
    return f
end
function S:Feedback(button)
    -- Native action-button mouse scripts can enter protected visibility updates.
    -- Keep their complete input path client-owned; decorative skins need no hooks.
    local bars=FS.modules.ActionBars
    if button and ((bars and bars.buttons[button]) or (button.IsProtected and button:IsProtected())) then return end
    if not button or button.fsSuiteFeedback then return end
    button.fsSuiteFeedback=true
    local flash=button:CreateTexture(nil,"OVERLAY"); flash.fsSuiteStyle=true; flash.ignoreInLayout=true; flash:SetAllPoints(); flash:Hide()
    FS.Themes:Paint(flash,"SetColorTexture",.12,.72,.86,.22)
    local group=flash:CreateAnimationGroup(); local a=group:CreateAnimation("Alpha"); a:SetFromAlpha(.25); a:SetToAlpha(0); a:SetDuration(.2)
    group:SetScript("OnFinished",function() flash:Hide() end)
    button:HookScript("PostClick",function() if FS:IsModuleEnabled("ActionBars") then flash:Show(); group:Stop(); group:Play() end end)
    button:HookScript("OnEnter",function() if FS:IsModuleEnabled("ActionBars") then flash:SetAlpha(.13); flash:Show() end end)
    button:HookScript("OnLeave",function() flash:Hide() end)
end
function S:Bars()
    local A=FS.modules.ActionBars; local enabled=FS:IsModuleEnabled("ActionBars")
    if not enabled or not A.active then
        local plate=A.menuRoot and self.plates[A.menuRoot]
        if plate then plate:Hide() end
        return
    end
    if A.menuRoot then self:Plate(A.menuRoot):SetShown(enabled and FS.db.actionBars.menu) end
    for b,state in pairs(A.buttons) do
        self:Feedback(b)
    end
    if A.ApplyAppearance then A:ApplyAppearance() end
    for b in pairs(A.bagSkins or {}) do self:Feedback(b) end
    local bag=BagsBar or MainMenuBarBagButtons
    if bag and not (bag.IsForbidden and bag:IsForbidden()) then
        local plate=self:Plate(bag); A:StyleTray(plate,FS.db.actionBars.style,enabled)
        local gear=FS.modules.Gear.indicator
        plate:ClearAllPoints(); plate:SetPoint("BOTTOMRIGHT",bag,"BOTTOMRIGHT",5,-5)
        plate:SetPoint("TOPLEFT",bag,"TOPLEFT",-5,5)
        if gear then
            local text=gear.GetFontString and gear:GetFontString(); if text then text:SetTextColor(.9,.94,1,1); FS:ApplyFont(text,12) end
        end
    end
end
function S:Units()
    local units=FS.modules.UnitFrames
    for _,f in pairs(units.frames) do
        if f.level and f.levelGeneration~=FS.fontGeneration then units:LayoutLevel(f) end
    end
end
function S:NativeRegion(region,hidden)
    local state=self.native[region]
    if not hidden and not (state and state.alpha~=nil) then return end
    local alpha=region:GetAlpha()
    if not FS.Tools:Number(alpha) then return end
    if hidden then
        if not state then state={}; self.native[region]=state end
        if state.alpha==nil or alpha~=0 then state.alpha=alpha end
        if alpha~=0 then region:SetAlpha(0) end
    else
        if alpha==0 and state.alpha~=0 then region:SetAlpha(state.alpha) end
        state.alpha=nil
    end
end
function S:NativeFonts(frame,enabled,depth,fontSize,flags)
    if not frame or frame.fsSuiteStyle or (frame.IsForbidden and frame:IsForbidden()) then return end
    depth=depth or 0; if depth>10 then return end
    local regions=frame.GetRegions and {frame:GetRegions()} or {}
    if frame.GetFont then regions[#regions+1]=frame end
    for _,r in ipairs(regions) do
        if r.GetFont then
            local state=self.native[r]; if not state then state={}; self.native[r]=state end
            if not state.font then state.font={r:GetFont()} end
            if enabled then FS:ApplyFont(r,fontSize,flags) elseif state.font and state.font[1] then FS:ReleaseFont(r); r:SetFont(unpack(state.font)) end
            if enabled then FS.Themes:Font(r) else FS.Themes:ReleaseFont(r) end
        end
    end
    if frame.GetChildren then for _,child in ipairs({frame:GetChildren()}) do self:NativeFonts(child,enabled,depth+1,fontSize,flags) end end
end
function S:IconArt(region,enabled)
    if not region or (region.IsForbidden and region:IsForbidden()) then return end
    self.socialArt=self.socialArt or setmetatable({},{__mode="k"})
    local state=self.socialArt[region]
    if not state then
        if not enabled then return end
        state={shown=region:IsShown()}; self.socialArt[region]=state
        -- Native animation groups change alpha without calling SetAlpha.
        -- Hide only the replaced icon layers; their animations, counters and
        -- notification toasts continue to be owned by the game.
        hooksecurefunc(region,"Show",function(r)
            if state.setting then return end
            state.shown=true
            if state.enabled and not (InCombatLockdown() and r.IsProtected and r:IsProtected()) then state.setting=true; r:Hide(); state.setting=false end
        end)
        hooksecurefunc(region,"Hide",function()
            if not state.setting then state.shown=false end
        end)
        hooksecurefunc(region,"SetShown",function(r,shown)
            if state.setting then return end
            state.shown=shown and true or false
            if state.enabled and shown and not (InCombatLockdown() and r.IsProtected and r:IsProtected()) then state.setting=true; r:Hide(); state.setting=false end
        end)
    end
    if not enabled and not state.enabled then return end
    state.enabled=enabled; state.setting=true
    region:SetShown(not enabled and state.shown)
    state.setting=false
end
function S:Refresh()
    if not FS.initialized or not FS.db or InCombatLockdown() then return end
    self:SyncBackground()
    FS.Layout:SyncNativeTargets()
    self:Bars(); self:Units(); self:Minimap(); self:Chat(); self:Meter(); self:Tooltips()
    FS.Layout:AvoidMeterOverlap()
    if FS.NativeWindows then FS.NativeWindows:Refresh() end
    if FS.WindowManager then FS.WindowManager:UpdateExperience() end
end
local discoveryKinds={"native","chat","meter"}
local function styled(def)
    if not FS:IsModuleEnabled(def[2]) then return false end
    return not def[5] or FS.modules[def[2]]:Data()[def[5]]
end
local visitFrame
local function visitChildren(state,depth,...)
    for i=1,select("#",...) do
        local child=select(i,...)
        visitFrame(state,child,depth)
    end
end
visitFrame=function(state,frame,depth)
    if not frame or state.seen[frame] or frame.fsSuiteStyle or (frame.IsForbidden and frame:IsForbidden()) then return end
    state.seen[frame]=true
    local index=state.count+1
    state.count=index
    local shown=frame:IsShown()
    if not H:Safe(shown) then shown=false end
    if state.frames[index]~=frame or state.shown[index]~=shown then
        state.changed=true
        state.frames[index]=frame
        state.shown[index]=shown
    end
    if shown and depth>0 and frame.GetChildren then visitChildren(state,depth-1,frame:GetChildren()) end
end
local function updateStructure(state,kind)
    local previousCount=state.count
    state.count=0
    state.changed=false
    if kind=="native" then
        if FS.NativeWindows then
            for _,definition in ipairs(FS.NativeWindows.definitions) do
                if styled(definition) and not FS.Layout:IsExternallyManaged(definition[1]) then
                    visitFrame(state,_G[definition[1]],3)
                end
            end
        end
    elseif kind=="chat" then
        for i=1,NUM_CHAT_WINDOWS or 10 do
            local name="ChatFrame"..i
            visitFrame(state,_G[name],1)
            visitFrame(state,_G[name.."Tab"],1)
            visitFrame(state,_G[name.."EditBox"],1)
        end
    else
        visitFrame(state,DamageMeter,3)
        visitFrame(state,DamageMeterSourceWindow,3)
        for i=1,5 do
            local f=_G["DamageMeterSessionWindow"..i]
            visitFrame(state,f,3)
            -- Drilldowns have no entry setup callback. Watch their scroll
            -- target only while open, on the existing discovery schedule.
            if f and not (f.IsForbidden and f:IsForbidden()) then
                local body=f.MinimizeContainer or f
                local source=body.SourceWindow
                if source and not (source.IsForbidden and source:IsForbidden()) and FS.Tools:Call(source.IsShown,source) then
                    local box=source.ScrollBox
                    if box and not (box.IsForbidden and box:IsForbidden()) then
                        visitFrame(state,box.ScrollTarget or FS.Tools:Call(box.GetScrollTarget,box),1)
                    end
                end
            end
        end
    end
    for frame in pairs(state.seen) do state.seen[frame]=nil end
    for i=state.count+1,previousCount do
        state.frames[i]=nil
        state.shown[i]=nil
    end
    return state.changed or state.count~=previousCount
end
function S:Discover()
    if not FS.initialized or not FS.db or InCombatLockdown() then return end
    if not self.watchNative and not FS:IsModuleEnabled("Chat") and not FS:IsModuleEnabled("Combat") then return end
    self.discovery=self.discovery or {}
    for _,kind in ipairs(discoveryKinds) do
        local state=self.discovery[kind]
        local first=not state
        if first then
            state={frames=setmetatable({},{__mode="v"}),shown={},seen={},count=0}
            self.discovery[kind]=state
        end
        local enabled=kind=="native" and self.watchNative or kind=="chat" and FS:IsModuleEnabled("Chat")
            or kind=="meter" and FS:IsModuleEnabled("Combat")
        if enabled and (updateStructure(state,kind) or first) then
            if kind=="native" and FS.NativeWindows then FS.NativeWindows:Refresh()
            elseif kind=="chat" then self:Chat()
            elseif kind=="meter" then self:Meter() end
            updateStructure(state,kind)
        end
    end
end
local events=CreateFrame("Frame"); S.events=events
for _,event in ipairs({"PLAYER_ENTERING_WORLD","ADDON_LOADED","PLAYER_REGEN_ENABLED"}) do FS:RegisterClientEvent(events,event) end
events:SetScript("OnEvent",function(_,event)
    -- ADDON_LOADED can reach this frame before Core initializes saved settings.
    if not FS.initialized or not FS.db then return end
    if event=="PLAYER_ENTERING_WORLD" then S:Refresh()
    elseif event=="ZONE_CHANGED" or event=="ZONE_CHANGED_NEW_AREA" or event=="ZONE_CHANGED_INDOORS" then S:Minimap()
    elseif event=="PLAYER_REGEN_ENABLED" then
        S:Tooltips()
        if S.meterPending then S:Meter() end
        S:Minimap(); S:Discover()
    else S:Tooltips(true); S:Discover(); if S.MinimapHeaderControls then S:MinimapHeaderControls(FS:IsModuleEnabled("Map")) end end
end)
local elapsed=0
local function update(_,dt)
    elapsed=elapsed+dt; if elapsed<1 then return end; elapsed=0
    if not FS.initialized or not FS.db then return end
    if S.watchClock then S:UpdateClock() end
    if InCombatLockdown() then return end
    S:Discover()
    if S.watchMenu then FS.Layout:AvoidMeterOverlap() end
end
local zoneEvents={"ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS"}
function S:SyncBackground()
    FS.NativeWindows:SyncGuildEvents()
    self.watchClock=FS:IsModuleEnabled("Map")
    self.watchMenu=FS:IsModuleEnabled("ActionBars") and FS.db.actionBars.menu
    self.watchNative=false
    if FS.db.extras.nativeWindows~=false then
        for _,def in ipairs(FS.NativeWindows.definitions) do
            if styled(def) then self.watchNative=true; break end
        end
    end
    for _,event in ipairs(zoneEvents) do FS:SetClientEventEnabled(events,event,self.watchClock) end
    local active=self.watchClock or self.watchMenu or self.watchNative or FS:IsModuleEnabled("Chat") or FS:IsModuleEnabled("Combat")
    if not active then self.discovery=nil; elapsed=0 end
    events:SetScript("OnUpdate",active and update or nil)
end
