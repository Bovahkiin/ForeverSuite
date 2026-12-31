local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools
local routes={
    TOGGLEWORLDMAP={"WorldMap"},TOGGLEQUESTLOG={"QuestLog"},TOGGLESOCIAL={"Contacts"},
    TOGGLEFRIENDSTAB={"Contacts","friends"},TOGGLEWHOTAB={"Contacts","who"},
    TOGGLEACHIEVEMENT={"Achievements"},TOGGLEENCOUNTERJOURNAL={"Journal"},
    TOGGLECALENDAR={"Calendar"},TOGGLEGROUPFINDER={"Groups"},TOGGLELFGPARENT={"Groups"},
    TOGGLESPELLBOOK={"Spellbook"}, TOGGLEPETBOOK={"Spellbook","pet"},
    TOGGLETALENTS={"Talents"}, TOGGLEPROFESSIONBOOK={"Professions","book"}, TOGGLEGUILDTAB={"Guild"},
    TOGGLECOLLECTIONS={"Collections"}, TOGGLECOLLECTIONSMOUNTJOURNAL={"Collections","mounts"},
    TOGGLECOLLECTIONSPETJOURNAL={"Collections","pets"}, TOGGLECOLLECTIONSTOYBOX={"Collections","toys"},
    TOGGLECOLLECTIONSWARDROBE={"Collections","appearances"},
    TOGGLECOLLECTIONSHEIRLOOMJOURNAL={"Collections","heirlooms"},
}
local native={
    ChannelFrame="Channels",TimeManagerFrame="Clock",AddonList="AddonManager",
    WorldMapFrame="WorldMap",QuestLogFrame="QuestLog",FriendsFrame="Contacts",ContactsFrame="Contacts",
    AchievementFrame="Achievements",EncounterJournal="Journal",CalendarFrame="Calendar",
    MacroFrame="Macros",LFGParentFrame="Groups",LFDParentFrame="Groups",PVPFrame="Battlegrounds",
    GameMenuFrame="GameMenu",
    PlayerSpellsFrame="Spellbook",SpellBookFrame="Spellbook",ClassTalentFrame="Talents",PlayerTalentFrame="Talents",
    ProfessionsBookFrame="Professions",ProfessionsFrame="Professions",TradeSkillFrame="Professions",CraftFrame="Professions",
    CollectionsJournal="Collections",GuildFrame="Guild",CommunitiesFrame="Guild",
}
local trades={ProfessionsFrame=true,TradeSkillFrame=true,CraftFrame=true}
local journal={"mounts","pets","toys","heirlooms","appearances"}
local function valid(f)
    return f and not (f.IsForbidden and f:IsForbidden())
end
function P:UsesCustomRecipes()
    return self:Enabled("Professions") and FS.Compatibility:WindowOption("Professions","customRecipes",FS.db.professions.customRecipes)~=false
end
local function destination(frame,name)
    local target=native[name]
    if not target or not valid(frame) or P.clientOnce[frame] then return end
    if trades[name] and not P:UsesCustomRecipes() then return end
    if target=="WorldMap" then
        if FS.Layout:IsExternallyManaged(name) then return end
        local map=T:Call(frame.GetMapID,frame)
        local quest=T:Call(_G.C_QuestLog and _G.C_QuestLog.GetSelectedQuest)
        local detail=_G.QuestMapFrame and _G.QuestMapFrame.DetailsFrame
        if T:Number(quest) and quest>0 and valid(detail) and detail:IsShown() then
            return target,{mapID=map,questID=quest}
        end
        return target,map
    elseif target=="QuestLog" then
        return target,T:Call(_G.C_QuestLog and _G.C_QuestLog.GetSelectedQuest)
    elseif target=="Contacts" then
        if _G.WhoFrame and T:Call(_G.WhoFrame.IsShown,_G.WhoFrame) then return target,"who" end
        if _G.IgnoreListFrame and T:Call(_G.IgnoreListFrame.IsShown,_G.IgnoreListFrame) then return target,"ignore" end
    elseif target=="Achievements" then
        local selected=_G.AchievementFrameAchievements and _G.AchievementFrameAchievements.selection
        if T:Number(selected) then return target,selected end
    end
    if name=="PlayerSpellsFrame" then
        if T:Call(frame.IsInspecting,frame) then return end
        local talents=frame.TalentsFrame
        if valid(talents) and talents:IsShown() then return "Talents" end
        local book=frame.SpellBookFrame
        local pet=_G.PlayerSpellsUtil and _G.PlayerSpellsUtil.SpellBookCategories
        if valid(book) and pet and pet.Pet and T:Call(book.GetCurrentCategory,book)==pet.Pet then return target,"pet" end
    elseif name=="CollectionsJournal" then
        local id=T:Call(_G.CollectionsJournal_GetTab,frame)
        return target,journal[id]
    elseif name=="CommunitiesFrame" then
        local club=T:Call(frame.GetSelectedClubId,frame)
        local guild=T:Call(_G.C_Club and _G.C_Club.GetGuildClubId)
        if club and club~=0 and club~=guild then return end
    elseif target=="Professions" then return target,trades[name] and "recipes" or "book" end
    return target
end
function P:Replaces(frame,name)
    local service=self:InteractionFor(name)
    if service then return not self.clientOnce[frame] and self:Enabled(service) end
    return self:Enabled((destination(frame,name)))
end

-- Hiding the trade skill frame ends the server interaction. Suppress its
-- presentation only while our recipe browser owns that interaction.
P.sessions={}
local function restore(f)
    local alpha=P.sessions[f]
    if not alpha or InCombatLockdown() or not valid(f) then return end
    P.sessions[f]=nil
    FS.modules.Character:NativeMouse(f,false); f:SetAlpha(alpha)
end
local function suppress(f)
    if not P.sessions[f] then
        local alpha=T:Call(f.GetAlpha,f)
        if not T:Number(alpha) then return false end
        P.sessions[f]=alpha
    end
    f:SetAlpha(0)
    FS.modules.Character:NativeMouse(f,true)
    return true
end
local function dismiss(f)
    if _G.HideUIPanel then T:Call(_G.HideUIPanel,f) else T:Call(f.Hide,f) end
end
function P:EndSession()
    if InCombatLockdown() then return end
    self.tradeToken=nil
    for f in pairs(self.sessions) do
        if valid(f) and f:IsShown() then dismiss(f) end
        restore(f)
    end
end
-- Keep the server-side trade session alive for addon buttons attached to
-- the original crafting window. A normal FS2 close still ends the session.
function P:ReturnCraftSession()
    if InCombatLockdown() then return false end
    local returned=false
    self.tradeToken=nil
    for frame in pairs(self.sessions) do
        if valid(frame) and frame:IsShown() then
            self.clientOnce[frame]=true
            returned=true
        end
        restore(frame)
    end
    if returned then self.views.Professions:Close() end
    return returned
end
-- Combat, an early trade close or a profile change can cancel the one-frame
-- handoff before the recipe window has acquired the session.
function P:RestoreOrphans()
    if self.tradeToken or InCombatLockdown() then return end
    local owner=self.active and self.active.name=="Professions"
    for frame in pairs(self.sessions) do
        if not owner or (valid(frame) and not frame:IsShown()) then restore(frame) end
    end
end
function P:KeepNative(frame,keep,host)
    local v=self.views.Professions
    return v and (self.opening=="Professions" or v.frame and (keep==v.frame or host==v.frame))
        and (self.sessions[frame]~=nil or self.opening=="Professions" and (frame==_G.ProfessionsFrame or frame==_G.TradeSkillFrame or frame==_G.CraftFrame))
end
function P:ScheduleCraft(frame)
    if InCombatLockdown() or not self:UsesCustomRecipes() then return end
    if self.tradeToken then
        if frame then self.tradeToken.frame=frame end
        return
    end
    local token={frame=frame}
    self.tradeToken=token
    C_Timer.After(0,function()
        if self.tradeToken~=token then return end
        self.tradeToken=nil
        if InCombatLockdown() or not self:UsesCustomRecipes() or
            token.frame and (not valid(token.frame) or not token.frame:IsShown()) then
            self:RestoreOrphans(); return
        end
        for name in pairs(trades) do
            local f=_G[name]
            if valid(f) and self.clientOnce[f] and f:IsShown() then
                self:RestoreOrphans(); return
            end
        end
        for name in pairs(trades) do
            local f=_G[name]
            if valid(f) and f:IsShown() then suppress(f) end
        end
        local ok,shown=pcall(self.Show,self,"Professions","recipes")
        if not ok or not shown then
            self.opening=nil
            for f in pairs(self.sessions) do
                if valid(f) and f:IsShown() then self.clientOnce[f]=true end
                restore(f)
            end
            self.views.Professions:Close()
            if not ok then FS:Print("Using game controls for professions. "..T:Text(shown)) end
        end
    end)
end
function P:Route(frame,name)
    if not FS.initialized or InCombatLockdown() or not valid(frame) or not frame:IsShown() then return false end
    local key,page=destination(frame,name)
    if not key or not self:Enabled(key) then return false end
    if trades[name] then
        if not suppress(frame) then return false end
        self:ScheduleCraft(frame)
    else
        dismiss(frame)
        if frame:IsShown() then return false end
        local ok,shown=pcall(self.Show,self,key,page,false)
        if not ok or not shown then
            self.opening=nil
            local v=self.views[key]
            if v and v:IsShown() then v:Close() end
            self.clientOnce[frame]=true
            T:Call(_G.ShowUIPanel or frame.Show,frame)
            if not frame:IsShown() then self.clientOnce[frame]=nil end
            if not ok then FS:Print("Using game controls for "..key..". "..T:Text(shown)) end
        end
    end
    return true
end
function P:Observe(frame,name)
    if not native[name] then return end
    frame:HookScript("OnHide",function(f) self.clientOnce[f]=nil end)
    if trades[name] then
        frame:HookScript("OnHide",function(f) restore(f) end)
    end
    if frame:IsShown() and FS.initialized and self:Replaces(frame,name) then FS.WindowManager:QueueNativeShown(frame,name) end
end
function P:WaitForCombat(frame,name)
    if native[name] then self.afterCombat={frame=frame,name=name} end
end
function P:BindKeys()
    if self.settingKeys or InCombatLockdown() or not _G.GetBindingKey or not _G.SetOverrideBindingClick or not _G.ClearOverrideBindings then return end
    local keys={}
    for command,route in pairs(routes) do
        if self:Enabled(route[1]) then
            local list={T:Call(_G.GetBindingKey,command)}
            for _,key in ipairs(list) do if T:Text(key)~="" then keys[key]=command end end
        end
    end
    self.settingKeys=true
    self.keys=self.keys or {}
    for key,command in pairs(self.keys) do
        if keys[key]~=command then
            local ok,result=pcall(_G.ClearOverrideBindings,self.keyOwner)
            if not ok or result==false then self.settingKeys=nil; return end
            self.keys={}
            break
        end
    end
    for key,command in pairs(keys) do
        -- shupaz also binds the quest log at normal priority. Only raise
        -- our own binding when the player explicitly chose FS2 for this key.
        local quest=command=="TOGGLEQUESTLOG"
        local priority=quest and FS.Compatibility.preferQuestLog==true
        if self.keys[key]~=command or quest and self.questPriority~=priority then
            self.keyOwner=self.keyOwner or CreateFrame("Frame",nil,UIParent)
            local route=routes[command]
            if not route.button then
                local b=CreateFrame("Button","ForeverSuiteGameKey"..command,self.keyOwner)
                FS.Widgets:ClickOnce(b,function() self:Toggle(route[1],route[2]) end,{noHighlight=true,noFlash=true})
                route.button=b
            end
            local ok,result=pcall(_G.SetOverrideBindingClick,self.keyOwner,priority,key,route.button:GetName(),"LeftButton")
            if ok and result~=false then self.keys[key]=command end
        end
    end
    self.questPriority=FS.Compatibility.preferQuestLog==true
    self.settingKeys=nil
end
local craftEvents={"TRADE_SKILL_SHOW","TRADE_SKILL_CLOSE","CRAFT_SHOW","CRAFT_CLOSE"}
local function syncCraftEvents(self)
    if not self.events then return end
    local enabled=self:Configured("Professions")
    for _,event in ipairs(craftEvents) do FS:SetClientEventEnabled(self.events,event,enabled) end
end
function P:Sync()
    if not FS.initialized then return end
    if InCombatLockdown() then self.pendingSync=true; return end
    self.pendingSync=nil
    syncCraftEvents(self)
    FS.Style:SyncBackground()
    self:SyncServices()
    if not self:UsesCustomRecipes() then self:ReturnCraftSession() end
    if self.active and not self:Enabled(self.active.name) then self.active:Close() end
    for _,view in pairs(self.views) do if view.deferred then view:Release() end end
    self:RestoreOrphans()
    self:BindKeys()
    local bars=FS.modules.ActionBars
    if bars.menuRoot and bars.active and FS.db.actionBars.menu then bars:ApplyMenu() end
end
function P:Initialize()
    if self.events then return end
    self:InitServices()
    local f=CreateFrame("Frame"); self.events=f
    syncCraftEvents(self)
    for _,event in ipairs({"UPDATE_BINDINGS","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","ADDON_LOADED"}) do
        FS:RegisterClientEvent(f,event)
    end
    f:SetScript("OnEvent",function(_,event,addon)
        if event=="ADDON_LOADED" then
            if T:Text(addon):find("^Blizzard_") and not InCombatLockdown() then
                FS.WindowManager:Install()
                self:WatchServices()
                FS.ClientWindows:Refresh()
            end
            if addon=="OpenMap" then self:Sync() end
        elseif event=="UPDATE_BINDINGS" then self:BindKeys()
        elseif event=="TRADE_SKILL_SHOW" or event=="CRAFT_SHOW" then self:ScheduleCraft()
        elseif event=="TRADE_SKILL_CLOSE" or event=="CRAFT_CLOSE" then
            self.tradeToken=nil
            self:RestoreOrphans()
            if self.active and self.active.name=="Professions" then self.active:Refresh() end
        else
            FS.WindowManager:Install()
            FS.ClientWindows:Refresh()
            if event=="PLAYER_ENTERING_WORLD" or self.pendingSync then self:Sync()
            else
                for _,view in pairs(self.views) do if view.deferred then view:Release() end end
                self:SyncServices()
                self:RestoreOrphans()
                self:BindKeys()
            end
            local later=self.afterCombat
            self.afterCombat=nil
            if later and valid(later.frame) and later.frame:IsShown() then self:Route(later.frame,later.name) end
        end
    end)
    self:BindKeys()
end
