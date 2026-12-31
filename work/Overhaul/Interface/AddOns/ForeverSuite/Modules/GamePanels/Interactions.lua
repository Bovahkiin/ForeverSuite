local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools

-- A service window must stay open in the client until the player leaves it.
-- Never treat an ordinary slash command or a data update as a new interaction.
local services={
    Registrar={frames={"GuildRegistrarFrame"},start={}},
    Petition={frames={"PetitionFrame"},start={"PETITION_SHOW"},stop="PETITION_CLOSED"},
    Stable={frames={"PetStableFrame"},start={"PET_STABLE_SHOW"},stop="PET_STABLE_CLOSED"},
    Sockets={frames={"ItemSocketingFrame"},start={"SOCKET_INFO_UPDATE"},stop="SOCKET_INFO_CLOSE",bags=true},
    Mailbox={frames={"MailFrame"},start={"MAIL_SHOW"},stop="MAIL_CLOSED",bags=true},
    Merchant={frames={"MerchantFrame"},start={"MERCHANT_SHOW"},stop="MERCHANT_CLOSED",bags=true},
    Trainer={frames={"ClassTrainerFrame","TrainerFrame"},start={"TRAINER_SHOW"},stop="TRAINER_CLOSED"},
    LootWindow={frames={"LootFrame"},start={"LOOT_OPENED"},stop="LOOT_CLOSED"},
    Gossip={frames={"GossipFrame"},start={"GOSSIP_SHOW"},stop="GOSSIP_CLOSED"},
    QuestDialog={frames={"QuestFrame"},start={"QUEST_GREETING","QUEST_DETAIL","QUEST_PROGRESS","QUEST_COMPLETE"},stop="QUEST_FINISHED"},
    Flights={frames={"TaxiFrame","FlightMapFrame"},start={"TAXIMAP_OPENED"},stop="TAXIMAP_CLOSED"},
    Auction={frames={"AuctionHouseFrame"},start={"AUCTION_HOUSE_SHOW"},stop="AUCTION_HOUSE_CLOSED",bags=true},
    Reader={frames={"ItemTextFrame"},start={"ITEM_TEXT_BEGIN"},stop="ITEM_TEXT_CLOSED"},
    Inspect={frames={"InspectFrame"},start={}},
}
local clients={
    Professions={"ProfessionsFrame","TradeSkillFrame","CraftFrame"},
    Channels={"ChannelFrame"},Clock={"TimeManagerFrame"},AddonManager={"AddonList"},
    Contacts={"FriendsFrame","ContactsFrame"},Achievements={"AchievementFrame"},
    QuestLog={"QuestLogFrame","WorldMapFrame"},WorldMap={"WorldMapFrame"},Journal={"EncounterJournal"},
    Groups={"LFGParentFrame","PVEFrame","LFDParentFrame"},Battlegrounds={"PVPFrame","PVPUIFrame","PVEFrame"},
    Calendar={"CalendarFrame"},Macros={"MacroFrame"},GameMenu={"GameMenuFrame"},
}
local watched,opened,closed,frameKeys={},{},{},{}
local loaders={Clock="Blizzard_TimeManager",Contacts="Blizzard_FriendsFrame",Achievements="Blizzard_AchievementUI",Journal="Blizzard_EncounterJournal",
    Groups="Blizzard_GroupFinder_VanillaStyle",Battlegrounds="Blizzard_PVPUI",
    Calendar="Blizzard_Calendar",Macros="Blizzard_MacroUI"}
for name,s in pairs(services) do
    for _,key in ipairs(s.frames) do frameKeys[key]=name end
    for _,event in ipairs(s.start) do opened[event]=name end
    if s.stop then closed[s.stop]=name end
end
P.clientOnce={}
function P:IsInteraction(name) return services[name]~=nil end
function P:InteractionFor(key) return frameKeys[key] end
function P:OwnsFrame(f) return self.service and self.service.frame==f end
function P:PairsBags(name) return services[name] and services[name].bags end
function P:HasSession(name)
    local s=self.service
    return s and s.name==name and s.frame:IsShown() and not s.ending
end
function P:IsCompanion(v,keep,host)
    local bags=FS.modules.Bags.window
    if not self:PairsBags(v.name) then return false end
    local vendor=FS.modules.Vendor
    if v.name=="Merchant" and keep and (keep==vendor.saleReview or keep==vendor.window) then return true end
    return bags and (keep==bags or host==bags)
end
function P:UnpairBags(v)
    if not v.bags or InCombatLockdown() then return end
    local pair=v.bags; v.bags=nil
    for frame,state in pairs(pair) do
        frame.fsServicePair=nil
        frame:SetScale(state.scale); H:RestorePoints(frame,state.points)
    end
end
function P:PairBags(v)
    local b=FS.modules.Bags.window
    if InCombatLockdown() or not self:PairsBags(v.name) or not b or not b:IsShown() or b.fsCharacterPair
        or FS.modules.Bags:CustomBankHost() or self.active~=v then return false end
    local f=v.frame
    if not v.bags then
        v.bags={}
        for _,frame in ipairs({b,f}) do
            v.bags[frame]={points=H:SavePoints(frame),scale=frame:GetScale()}
            frame.fsServicePair=v
        end
    end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local width,height=f:GetWidth()+b:GetWidth()+12,math.max(f:GetHeight(),b:GetHeight())
    local scale=math.max(.1,math.min(1,FS.db.bags.scale or 1,(w-32)/width,(h-32)/height))
    f:SetScale(scale); b:SetScale(scale)
    f:ClearAllPoints(); f:SetPoint("TOPLEFT",UIParent,"TOPLEFT",(w/scale-width)/2,-(h/scale-height)/2)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",f,"TOPRIGHT",12,0)
    return true
end
local function usable(f)
    return f and f.IsShown and not (f.IsForbidden and f:IsForbidden())
end
local function find(list,shown)
    for _,key in ipairs(list or {}) do
        local f=_G[key]
        if usable(f) and (not shown or f:IsShown()) then return f,key end
    end
end
function P:ClientFrame(v)
    return clients[v.name] or services[v.name] and services[v.name].frames
end
function P:HasClient(v)
    if v.name=="Professions" then return next(self.sessions)~=nil end
    local addon=loaders[v.name]
    return self:HasSession(v.name) or find(clients[v.name])~=nil or addon~=nil and T:Call(_G.C_AddOns and C_AddOns.DoesAddOnExist,addon)==true
end

local function release(s,close)
    if not s or s.ending then return end
    local f=s.frame
    s.ending=true
    if P.service==s then P.service=nil end
    if usable(f) then
        FS.modules.Character:NativeMouse(f,false)
        if T:Call(f.GetAlpha,f)==0 then f:SetAlpha(s.alpha) end
        local context=FS.Context and FS.Context.hosts[f]
        if context and context.update and not close then context.update() end
        if close and f:IsShown() then
            if _G.HideUIPanel then T:Call(_G.HideUIPanel,f) else T:Call(f.Hide,f) end
        end
    end
end
function P:EndInteraction(v)
    local s=self.service
    if not s or s.name~=v.name or self.entering==s then return end
    release(s,not s.restore and not s.closed)
end
-- Explicit, one-opening escape hatch. Keep the very same mail, trade or
-- merchant interaction alive. Never simulate a purchase or a protected click.
function P:Native(v,key)
    if InCombatLockdown() or not v or not v:IsShown() then return false end
    if v.name=="Professions" then return self:ReturnCraftSession() end
    local s=self:HasSession(v.name) and self.service
    local f=s and s.frame or key and _G[key] or find(clients[v.name])
    if not f and loaders[v.name] then
        T:Call(_G.C_AddOns and C_AddOns.LoadAddOn or _G.LoadAddOn,loaders[v.name])
        FS.WindowManager:Install()
        f=key and _G[key] or find(clients[v.name])
    end
    if not usable(f) then FS:Print("This part of the game UI is unavailable."); return false end
    self.clientOnce[f]=true
    if s then
        s.restore=true
        v:Close()
    else
        local fn=_G.ShowUIPanel or f.Show
        T:Call(fn,f)
        if not f:IsShown() then self.clientOnce[f]=nil; return false end
        v:Close()
    end
    FS.NativeWindows:Refresh(f)
    return true
end

local function finish(name,frame)
    local pending=P.pendingService
    if pending and pending.name==name and (not frame or pending.frame==frame) then P.pendingService=nil end
    local s=P.service
    if not s or s.name~=name or frame and s.frame~=frame then return end
    s.closed=true
    if InCombatLockdown() then return end
    release(s,false)
    if P.active and P.active.name==name then P.active:Close() end
end
local function enter(pending)
    if P.pendingService~=pending then return end
    P.pendingService=nil
    local name=pending.name
    local f=pending.frame or find(services[name].frames,true)
    if InCombatLockdown() or not P:Enabled(name) or not usable(f) or not f:IsShown() or P.clientOnce[f] then return end
    local v=P.views[name]
    if v.def.accept and not v.def.accept(f,pending.event) then
        if P:HasSession(name) then P:Native(v) end
        return
    end
    if P.service and P.service.frame==f and P.active==v then
        FS.modules.Character:NativeMouse(f,true)
        if pending.event then v.interactionEvent=pending.event end
        v:RenderUpdate()
        return
    end
    if v.deferred then v:Release() end
    if P.service then
        local previous=P.service
        if P.active then P.active:Close() end
        release(previous,false)
    end
    local alpha=T:Call(f.GetAlpha,f)
    if not T:Number(alpha) or alpha<=0 then return end
    local s={name=name,frame=f,alpha=alpha}
    P.service=s; P.entering=s
    v.interactionEvent=pending.event
    local ok,shown=pcall(function()
        if not P:Show(name) or not v:IsShown() or P.service~=s or not f:IsShown() then return false end
        FS.modules.Character:NativeMouse(f,true)
        f:SetAlpha(0)
        local context=FS.Context and FS.Context.hosts[f]
        if context and context.button then context.button:Hide() end
        return true
    end)
    P.entering=nil
    if not ok or not shown then
        P.opening=nil
        release(s,false)
        if v:IsShown() then v:Close() end
        if not ok then FS:Print("Using game controls for "..name..". "..T:Text(shown)) end
    end
end
local function queue(name,f,event)
    if InCombatLockdown() or not FS.initialized or not P:Enabled(name) or f and P.clientOnce[f] then return end
    local pending=P.pendingService
    if pending and pending.name==name then
        pending.frame=f or pending.frame
        pending.event=event or pending.event
        return
    end
    pending={name=name,frame=f,event=event}
    P.pendingService=pending
    C_Timer.After(0,function() enter(pending) end)
end
function P:WatchServices()
    if InCombatLockdown() or FS.db.extras.nativeWindows==false then return end
    for key,name in pairs(frameKeys) do
        local f=_G[key]
        if usable(f) and not watched[f] and self:Configured(name) then
            watched[f]=true
            f:HookScript("OnShow",function(frame) queue(name,frame) end)
            f:HookScript("OnHide",function(frame)
                self.clientOnce[frame]=nil
                finish(name,frame)
            end)
            if f:IsShown() then queue(name,f) end
        end
    end
end
function P:SyncServices()
    self:SyncServiceEvents()
    self:WatchServices()
    local s=self.service
    if not s then return end
    if s.closed or not s.frame:IsShown() then finish(s.name,s.frame)
    elseif not self:Enabled(s.name) or not self.active or self.active.name~=s.name then release(s,false) end
end
function P:SyncServiceEvents()
    if not self.serviceEvents then return end
    for event,name in pairs(opened) do FS:SetClientEventEnabled(self.serviceEvents,event,self:Configured(name)) end
    for event,name in pairs(closed) do FS:SetClientEventEnabled(self.serviceEvents,event,self:Configured(name)) end
end
function P:InitServices()
    self:WatchServices()
    local events=CreateFrame("Frame"); self.serviceEvents=events
    self:SyncServiceEvents()
    events:SetScript("OnEvent",function(_,event)
        local name=opened[event]
        if name then
            self:WatchServices()
            queue(name,nil,event)
        elseif closed[event] then finish(closed[event]) end
    end)
end
