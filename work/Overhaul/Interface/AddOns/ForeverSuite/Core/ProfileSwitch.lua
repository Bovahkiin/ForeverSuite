local _,FS=...
local P,H,T=FS.modules.Profiles,FS.HUD,FS.Tools
local activities={"solo","party","dungeon","raid","pvp"}
local function title(activity) return FS:Tr("AUTO_"..activity:upper()) end

-- Rules live with the character login assignments, outside exported profiles.
function P:SwitchRules(create)
    local manager=FS.db and FS.db.profiles
    if not manager then return end
    if not create and type(manager.switching)~="table" then return end
    local key=FS.Extensions:CharacterKey()
    if not key then return end
    if type(manager.switching)~="table" then manager.switching={} end
    local rules=manager.switching[key]
    if type(rules)~="table" then
        if not create then return end
        rules={}; manager.switching[key]=rules
    end
    if type(rules.assign)~="table" then rules.assign={} end
    if not manager.saved[rules.locked] then rules.locked=nil end
    if not manager.saved[rules.returnTo] then rules.returnTo=nil end
    return rules
end

local function specialization()
    local api=C_SpecializationInfo
    local index=T:Call(api and api.GetSpecialization) or T:Call(GetSpecialization)
    if T:Number(index) and index>0 then
        local id,name=T:Call(api and api.GetSpecializationInfo or GetSpecializationInfo,index)
        if T:Number(id) and id>0 then
            return "spec-"..id,T:Text(name)~="" and name or FS:Tr("AUTO_SPEC",index)
        end
        return "index-"..index,FS:Tr("AUTO_SPEC",index)
    end
    local group=T:Call(api and api.GetActiveSpecGroup) or T:Call(GetActiveTalentGroup)
    if T:Number(group) and group>0 then return "group-"..group,FS:Tr("AUTO_GROUP",group) end
end
function P:SwitchContext()
    local _,kind=T:Call(IsInInstance)
    if not kind then _,kind=T:Call(GetInstanceInfo) end
    local activity
    if kind=="pvp" or kind=="arena" then activity="pvp"
    elseif kind=="raid" then activity="raid"
    elseif kind=="party" or kind=="scenario" then activity="dungeon"
    elseif T:Call(IsInRaid) then activity="raid"
    elseif T:Call(IsInGroup) then activity="party"
    else activity="solo" end
    return activity,specialization()
end
local function ruleKey(activity,spec)
    return spec and (spec.."/"..activity) or activity
end
local function desired(rules,activity,spec)
    local saved=FS.db.profiles.saved
    local name=rules.assign[ruleKey(activity,spec)]
    if not saved[name] then name=rules.assign[activity] end
    if saved[name] then return name end
end

function P:ManualProfileChoice()
    local r=self:SwitchRules()
    if not r or r.enabled~=true then return end
    r.returnTo=nil
    if r.locked then r.locked=FS.db.profiles.current end
    self.manualContext=ruleKey(self:SwitchContext())
end

local function visible(frame)
    if not frame then return false end
    if frame.IsVisible then return frame:IsVisible() end
    return frame:IsShown()
end
local function editing()
    local E=FS.Extensions
    local bank=FS.modules.Bank
    local panel=FS.GamePanels.active
    local settings=FS.window and FS.window.embeddedPage
    -- A profile load can close the active transaction or discard an unsaved draft.
    return FS.Layout.active or FS.modules.Vendor.busy
        or settings and settings.HasPendingEdits and visible(settings) and settings:HasPendingEdits()
        or P.bar and visible(P.bar) and (P.bar.name:GetText() or ""):find("%S")
        or bank.open or bank.guildOpen or visible(FS.ThemeEditor.panel)
        or panel and (panel.name=="Professions" or panel.name=="Guild" or panel.name=="Talents"
            or panel.name=="Macros" or panel.name=="Groups" or FS.GamePanels:IsInteraction(panel.name))
        or visible(FS.Installer.window) or visible(P.panel) or visible(E.dialog) or visible(E.form)
end
local function retryWhenReady(frame,dt)
    frame.elapsed=frame.elapsed+dt
    if frame.elapsed<.5 then return end
    frame.elapsed=0
    if InCombatLockdown() or not editing() then
        frame:SetScript("OnUpdate",nil)
        P:EvaluateSwitch()
    end
end
function P:EvaluateSwitch()
    self.switchPending=nil
    self.switchEvents:SetScript("OnUpdate",nil)
    local r=self:SwitchRules()
    if not r or r.enabled~=true or r.locked or FS.databaseReadOnly then return end
    if InCombatLockdown() then self.switchPending=true; return end
    if editing() then
        self.switchPending=true
        self.switchEvents.elapsed=0
        self.switchEvents:SetScript("OnUpdate",retryWhenReady)
        self:RefreshSwitchControls()
        return
    end
    -- Re-read the situation after combat. Never replay a stale queued name.
    local activity,spec=self:SwitchContext()
    if self.manualContext==ruleKey(activity,spec) then self:RefreshSwitchControls(); return end
    self.manualContext=nil
    local selected=desired(r,activity,spec)
    local current=FS.db.profiles.current
    local target=selected or r.returnTo
    if target and target~=current then
        if not self:Load(target,"automatic") then return end
        if selected and not r.returnTo then r.returnTo=current end
        FS:Print(FS:Tr("AUTO_CHANGED",target,title(activity)))
    end
    if not selected then r.returnTo=nil end
    self:RefreshSwitchControls()
end
local switchEvents={"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","GROUP_ROSTER_UPDATE",
    "ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED","ACTIVE_PLAYER_SPECIALIZATION_CHANGED",
    "PLAYER_TALENT_UPDATE","PLAYER_REGEN_ENABLED"}
function P:QueueSwitch()
    if not self.switchEvents or not FS.db then return end
    local r=self:SwitchRules()
    local watch=not FS.databaseReadOnly and r and r.enabled==true and not r.locked or false
    if self.watchingSwitch~=watch then
        self.watchingSwitch=watch
        for _,event in ipairs(switchEvents) do FS:SetClientEventEnabled(self.switchEvents,event,watch) end
    end
    if not watch then
        self.switchPending,self.switchQueued=nil,nil
        self.switchEvents:SetScript("OnUpdate",nil)
        return
    end
    if self.switchQueued then return end
    if InCombatLockdown() then self.switchPending=true; return end
    local function run()
        if P.switchQueued~=run then return end
        P.switchQueued=nil; P:EvaluateSwitch()
    end
    self.switchQueued=run
    C_Timer.After(.35,run)
end
function P:StartSwitching()
    if not self.switchEvents then
        local f=CreateFrame("Frame"); self.switchEvents=f
        f:SetScript("OnEvent",function(_,event,unit)
            if event=="PLAYER_SPECIALIZATION_CHANGED" and unit and unit~="player" then return end
            if event=="PLAYER_REGEN_ENABLED" and not P.switchPending then return end
            P:QueueSwitch()
        end)
    end
    self.manualContext=nil; self.switchPending=nil
    local manager=FS.db.profiles
    local key=FS.Extensions:CharacterKey()
    -- ADDON_LOADED can precede UnitName. Retry via the existing login/combat
    -- events only while a saved assignment or rule could need this identity.
    self.loginPending=nil
    if not FS.databaseReadOnly and (not key or InCombatLockdown())
        and (next(manager.characters) or type(manager.switching)=="table" and next(manager.switching)) then
        self.loginPending=true
        return
    end
    local r=self:SwitchRules()
    local assigned=manager.characters[key or ""]
    if r and r.enabled==true then
        if r.locked then assigned=r.locked
        elseif manager.saved[assigned] then
            -- One load at login, even when a more specific rule wins.
            r.returnTo=assigned; assigned=nil
        end
    end
    if assigned and assigned~=manager.current and manager.saved[assigned] then self:Load(assigned,"login") end
    self:QueueSwitch()
end

local function refresh(force)
    if force then P.manualContext=nil; P:QueueSwitch() end
    P:RefreshSwitchControls()
    FS:LayoutConfigText()
end
local function update(fn)
    if not P:Allowed() then return end
    local r=P:SwitchRules(true)
    if not r then FS:Print(FS:Tr("AUTO_NO_CHARACTER")); return end
    fn(r); refresh(true)
end
function P:CreateSwitchControls(bar)
    local panel=CreateFrame("Frame",nil,bar,"BackdropTemplate"); FS.Eclipse:Surface(panel,"input")
    bar.rules=panel; panel:Hide()
    bar.switch=H:Button(bar,FS:Tr("AUTO_TITLE"),580,-8,258,function()
        panel:SetShown(not panel:IsShown()); refresh(false)
    end)
    FS.Eclipse:StyleButton(bar.switch,"Reset")
    panel.enable=H:Button(panel,"",12,0,180,function()
        update(function(r)
            r.enabled=r.enabled~=true
            if not r.enabled then r.locked=nil; r.returnTo=nil; P.switchPending=nil end
        end)
    end)
    panel.lock=H:Button(panel,"",202,0,172,function()
        update(function(r)
            if r.locked then r.locked=nil else r.locked=FS.db.profiles.current end
        end)
    end)
    H:SetHelp(panel.lock,FS:Tr("AUTO_MANUAL_HELP"))
    panel.scope=H:Button(panel,"",384,0,234,function()
        panel.bySpec=not panel.bySpec; refresh(false)
    end)
    panel.resume=H:Button(panel,FS:Tr("AUTO_RESUME"),628,0,184,function() refresh(true) end)
    panel.status=H:Label(panel,"",12,0,800)
    panel.help=H:Label(panel,FS:Tr("AUTO_HELP"),12,0,800)
    panel.rows={}
    for i,activity in ipairs(activities) do
        local row=H:Button(panel,"",0,0,394,function()
            update(function(r)
                local spec=panel.bySpec and specialization()
                if panel.bySpec and not spec then return end
                local key=ruleKey(activity,spec)
                if r.assign[key]==P.selected then r.assign[key]=nil
                elseif FS.db.profiles.saved[P.selected] then r.assign[key]=P.selected end
            end)
        end)
        panel.rows[i]=row
    end
end
function P:RefreshSwitchControls()
    if not self.bar or not self.bar.rules then return end
    local panel=self.bar.rules
    local r=self:SwitchRules()
    local enabled=r and r.enabled==true
    local locked=enabled and r.locked
    local state=FS:Tr(locked and "AUTO_LOCKED" or enabled and "TEXT_ENABLED" or "TEXT_DISABLED")
    self.bar.switch:SetText(FS:Tr("AUTO_TITLE").."  ·  "..state)
    if self.bar.autoStatus then
        self.bar.autoStatus:SetText(enabled and (FS:Tr("AUTO_TITLE").."  ·  "..state) or "")
        self.bar.autoStatus:SetShown(enabled==true and not self.bar.advanced)
    end
    FS.Eclipse:Selected(self.bar.switch,panel:IsShown())
    if not visible(panel) then return end
    local activity,spec,label=self:SwitchContext()
    if not spec then panel.bySpec=false end
    panel.enable:SetText(FS:Tr(enabled and "TEXT_ENABLED" or "TEXT_DISABLED"))
    FS.Eclipse:Toggle(panel.enable,not not enabled)
    FS.Eclipse:Selected(panel.lock,locked)
    panel.lock:SetText(FS:Tr(locked and "AUTO_UNLOCK" or "AUTO_LOCK")); panel.lock:SetEnabled(not not enabled)
    panel.resume:SetEnabled(enabled and not locked or false)
    panel.scope:SetText(panel.bySpec and label or FS:Tr("AUTO_ALL")); panel.scope:SetEnabled(spec~=nil)
    local status=FS:Tr("AUTO_ACTIVE",title(activity),label or FS:Tr("AUTO_ALL"))
    if enabled and self.switchPending then status=FS:Tr("AUTO_WAIT")
    elseif enabled and self.manualContext and not locked then status=status.."  ·  "..FS:Tr("AUTO_MANUAL") end
    panel.status:SetText(status)
    for i,key in ipairs(activities) do
        local name=r and r.assign[ruleKey(key,panel.bySpec and spec)]
        if not FS.db.profiles.saved[name] then name=FS:Tr(panel.bySpec and "AUTO_FALLBACK" or "AUTO_NONE") end
        panel.rows[i]:SetText(title(key))
        FS.Eclipse:Value(panel.rows[i],name)
        H:SetHelp(panel.rows[i],title(key).." · "..name)
        FS.Eclipse:Selected(panel.rows[i],r and r.assign[ruleKey(key,panel.bySpec and spec)]==self.selected)
    end
end
function P:LayoutSwitchControls(bar,y)
    local panel=bar.rules
    if not panel:IsShown() then return y end
    panel:ClearAllPoints(); panel:SetPoint("TOPLEFT",14,-y); panel:SetWidth(824)
    local offset=10
    local function buttons(list,positions)
        local max=0
        for i,b in ipairs(list) do
            b:ClearAllPoints(); b:SetPoint("TOPLEFT",positions[i],-offset)
            max=math.max(max,H:FitButton(b,2,36))
        end
        offset=offset+max+8
    end
    buttons({panel.enable,panel.lock,panel.scope,panel.resume},{12,202,384,628})
    for _,t in ipairs({panel.status,panel.help}) do
        t:ClearAllPoints(); t:SetPoint("TOPLEFT",12,-offset)
        offset=offset+H:TextHeight(t,800,3)+8
    end
    for i=1,#panel.rows,2 do buttons({panel.rows[i],panel.rows[i+1]},{12,417}) end
    panel:SetHeight(offset+4)
    return y+offset+14
end
