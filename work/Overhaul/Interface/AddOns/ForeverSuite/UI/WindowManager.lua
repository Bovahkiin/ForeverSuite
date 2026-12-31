local _,FS=...
local W={native={},xpNative={},openingFrames={}}; FS.WindowManager=W
local names={"SpellBookFrame","PlayerSpellsFrame","PlayerTalentFrame","ClassTalentFrame","QuestLogFrame","ProfessionsBookFrame","ProfessionsFrame","TradeSkillFrame","CraftFrame","FriendsFrame","ContactsFrame","AchievementFrame","CollectionsJournal","WardrobeFrame","CommunitiesFrame","GuildFrame","EncounterJournal","WorldMapFrame"}
local additional={"ChannelFrame","TimeManagerFrame","AddonList","CalendarFrame","MacroFrame","LFGParentFrame","LFDParentFrame","PVPFrame","GameMenuFrame"}
function W:UsesSuiteStyle(name)
    if FS.GamePanels:Replaces(_G[name],name) then return false end
    if not FS.NativeWindows or not FS.initialized or not FS.db or (FS.db.extras and FS.db.extras.nativeWindows==false) then return false end
    if FS.Layout:IsExternallyManaged(name) then return false end
    for _,definition in ipairs(FS.NativeWindows.definitions) do
        if definition[1]==name then
            local module=FS.modules[definition[2]]
            return FS:IsModuleEnabled(definition[2]) and (not definition[5] or module:Data()[definition[5]])
        end
    end
    return false
end
function W:RememberGuildPlacement(frame)
    local state=self.native[frame]
    if not state or not state.guild or not frame:IsShown() then return end
    state.guildPoints=FS.HUD:SavePoints(frame); state.guildScale=frame:GetScale()
end
function W:StabilizeGuild(frame)
    local state=self.native[frame]
    if not state or not state.guild or state.placing or state.preparing or FS.Layout.applying or frame.fsDirectDragging
        or not frame:IsShown() or InCombatLockdown() or not self:UsesSuiteStyle(state.name) then return false end
    if FS.Layout:Placements()[state.name] then
        FS.Layout:Apply(state.name); self:RememberGuildPlacement(frame); return true
    end
    if not state.guildPoints then return false end
    local points=FS.HUD:SavePoints(frame); local same=#points==#state.guildPoints and frame:GetScale()==state.guildScale
    if same then for i,point in ipairs(points) do
        for j=1,5 do if point[j]~=state.guildPoints[i][j] then same=false; break end end
        if not same then break end
    end end
    if same then return true end
    state.placing=true
    local ok,err=pcall(function() frame:SetScale(state.guildScale); FS.HUD:RestorePoints(frame,state.guildPoints) end)
    state.placing=nil
    if not ok then error(err,0) end
    return true
end
function W:PrepareOpen(frame,finish,routeName)
    if InCombatLockdown() or self.openingFrames[frame] or (frame.IsForbidden and frame:IsForbidden()) then return false end
    local alpha=frame:GetAlpha()
    if not FS.Tools:Number(alpha) then return false end
    self.openingFrames[frame]=true
    frame:SetAlpha(0)
    -- Keep both the first show and the following native panel-position pass
    -- invisible. Reveal after styling and the saved mover position agree.
    C_Timer.After(0,function()
        local ok,err=true
        if frame:IsShown() and not InCombatLockdown() then ok,err=pcall(finish) end
        local function reveal()
            self.openingFrames[frame]=nil
            if routeName and frame:IsShown() and InCombatLockdown() then
                FS.GamePanels:WaitForCombat(frame,routeName)
            end
            local current=frame:GetAlpha()
            if FS.Tools:Number(current) and current==0 then frame:SetAlpha(alpha) end
        end
        if ok then C_Timer.After(0,function()
            local placed,message=true
            if frame:IsShown() and not InCombatLockdown() then placed,message=pcall(finish) end
            reveal(); if not placed then error(message,0) end
        end) else reveal() end
        if not ok then error(err,0) end
    end)
    return true
end
function W:QueueNativeShown(frame,name)
    local state=self.native[frame]
    if not state or state.placing or self.opening or self.openingFrames[frame] then return end
    self.pendingNative={frame=frame,name=name}
    if self.nativeWorkPending then return end; self.nativeWorkPending=true
    C_Timer.After(0,function()
        self.nativeWorkPending=false
        local pending=self.pendingNative; self.pendingNative=nil
        if pending and pending.frame:IsShown() then self:NativeShown(pending.frame,pending.name) end
    end)
end
function W:NativeShown(frame,name)
    if not FS.GamePanels:Replaces(frame,name) and not self:UsesSuiteStyle(name) then return end
    if InCombatLockdown() then FS.GamePanels:WaitForCombat(frame,name); return end
    if not FS.initialized or self.opening then return end
    if FS.GamePanels:Route(frame,name) then return end
    self.opening=true
    local ok,err=pcall(function()
        FS:CloseOtherWindows(frame)
        -- Keep native spellbook hardware actions intact while clearing the top-left menu.
        if (name=="SpellBookFrame" or name=="PlayerSpellsFrame") and FS:IsModuleEnabled("ActionBars") and FS.db.actionBars.menu then
            local state=self.native[frame]
            if not state.points then state.points=FS.HUD:SavePoints(frame) end
            if not FS.db.layout.frames[name] then
                state.placing=true
                local pOk,pErr=pcall(function() frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",UIParent,"TOPLEFT",24,-76) end)
                state.placing=false
                if not pOk then error(pErr,0) end
            end
        end
    end)
    self.opening=false
    if not ok then error(err,0) end
end
function W:Install()
    if InCombatLockdown() then return end
    if not self.extra then
        self.extra={}
        for _,id in ipairs(additional) do self.extra[id]=true; names[#names+1]=id end
    end
    for _,name in ipairs(names) do
        local frame=_G[name]
        local parent=frame and frame.GetParent and frame:GetParent(); local nested=false
        while parent do if self.native[parent] then nested=true; break end; parent=parent.GetParent and parent:GetParent() end
        if frame and not nested and not self.native[frame] and not (frame.IsForbidden and frame:IsForbidden()) then
            local state={name=name,guild=name=="CommunitiesFrame" or name=="GuildFrame"}; self.native[frame]=state
            frame:HookScript("OnShow",function(f)
                if FS.GamePanels.clientOnce[f] or self.extra[name] and not FS.GamePanels:Replaces(f,name) then return end
                if FS.GamePanels:Replaces(f,name) then
                    if not InCombatLockdown() and (name=="ProfessionsFrame" or name=="TradeSkillFrame" or name=="CraftFrame") then
                        FS.GamePanels:Route(f,name)
                    elseif not self:PrepareOpen(f,function()
                        if f:IsShown() then self:NativeShown(f,name) end
                    end,name) then self:QueueNativeShown(f,name) end
                    return
                end
                if not self:UsesSuiteStyle(name) then return end
                if state.guild and not InCombatLockdown() then
                    state.preparing=true
                    local ok,err=pcall(function()
                        self:NativeShown(f,name)
                        local skin=FS.NativeWindows.windows[f]
                        if not skin or not skin.enabled then FS.NativeWindows:Refresh(f) end
                        FS.Layout:Apply(name)
                    end)
                    state.preparing=nil
                    if not ok then error(err,0) end
                    self:RememberGuildPlacement(f)
                    return
                end
                if not InCombatLockdown() then self:NativeShown(f,name) end
                if self:PrepareOpen(f,function()
                        self:NativeShown(f,name)
                        FS.NativeWindows:Refresh(f)
                        FS.Layout:Apply(name)
                    end) then return end
                self:QueueNativeShown(f,name)
            end)
            FS.GamePanels:Observe(frame,name)
            if state.guild then
                frame:HookScript("OnHide",function() state.guildPoints=nil; state.guildScale=nil end)
                for _,method in ipairs({"SetPoint","SetScale"}) do
                    hooksecurefunc(frame,method,function(f) self:StabilizeGuild(f) end)
                end
            end
            if name=="SpellBookFrame" or name=="PlayerSpellsFrame" then
                hooksecurefunc(frame,"SetPoint",function(f)
                    if not state.placing and not self.opening and f:IsShown() then self:QueueNativeShown(f,name) end
                end)
            end
        end
    end
end
function W:HideNativeWindows(keep,contextHost)
    if InCombatLockdown() then return end
    for frame in pairs(self.native) do
        if frame~=keep and frame~=contextHost and not (frame.IsForbidden and frame:IsForbidden()) and frame:IsShown()
            and (FS.GamePanels.clientOnce[frame] or FS.GamePanels:Replaces(frame,self.native[frame].name) or self:UsesSuiteStyle(self.native[frame].name))
            and not FS.GamePanels:KeepNative(frame,keep,contextHost)
            and not (FS.Context and FS.Context:IsHostFamily(frame,contextHost)) then
            if HideUIPanel then HideUIPanel(frame) else frame:Hide() end
        end
    end
end
