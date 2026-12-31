local _,FS=...
local V={hover={},blocked={},live={}}
FS.Visibility=V
-- Only addon-owned, non-secure HUD elements are eligible. Interactive frames
-- must actually hide so invisible controls cannot intercept world clicks.
local widgets={
    {"QuestTracker","M_QUESTS_QUEST_OBJECTIVES",true},
    {"ExperienceBar","VIS_XP",true},
    {"GearButton","VIS_GEAR",true},
    {"Waypoint","M_MAP_QUEST_WAYPOINT",true},
    {"Clock","VIS_CLOCK"},
    {"BuffReminder","M_BUFFS_BUFF_REMINDERS"},
    {"SwingTimer","M_COMBAT_SWING_TIMER"},
    {"CooldownStrip","CD_NAME"},
}
local supported={}
for _,w in ipairs(widgets) do supported[w[1]]=w end
local owners={QuestTracker="Quests",ExperienceBar="ActionBars",GearButton="Gear",Waypoint="Map",
    Clock="Map",BuffReminder="Buffs",SwingTimer="Combat",CooldownStrip="Cooldowns"}
local rules={"default","combat","peace","target","group","raid","hover","combatHover"}
local index={}
for i,key in ipairs(rules) do index[key]=i end

-- The owning module decides whether content exists. A visibility rule can
-- suppress content but never activate a module or create a synthetic timer.
function V:SetShown(id,f,wanted)
    local old=f.fsHudWanted
    f.fsHudWanted=not not wanted
    if old~=f.fsHudWanted and FS.db.visibility[id] then self:Configure() end
    local show=f.fsHudWanted and not self.blocked[id]
    if f:IsShown()~=show then f:SetShown(show) end
end

local function currentFrame(id)
    local target=FS.Layout.targets[id]
    return target and target.frame
end

local function apply(id,blocked)
    if V.blocked[id]==blocked then return end
    V.blocked[id]=blocked
    local f=currentFrame(id)
    if not f then return end
    if supported[id][3] then
        if id=="Waypoint" then
            if f.fsHudWanted then FS.modules.Map:RenderNavigation() end
        elseif f.fsHudWanted~=nil then V:SetShown(id,f,f.fsHudWanted) end
    elseif blocked then
        -- Passive widgets keep their own expiration and update scripts.
        f.fsHudAlpha=f:GetAlpha()
        f:SetAlpha(0)
    elseif f.fsHudAlpha then
        f:SetAlpha(f.fsHudAlpha); f.fsHudAlpha=nil
    end
end

local function evaluate(id,rule)
    local f=currentFrame(id)
    if not f then return end
    local show=true
    if not FS.Layout.active then
        if rule=="combat" then show=V.combat
        elseif rule=="peace" then show=not V.combat
        elseif rule=="target" then show=V.target
        elseif rule=="group" then show=V.group
        elseif rule=="raid" then show=V.raid
        elseif rule=="hover" or rule=="combatHover" then
            local region=V.hover[id]
            -- Don't query the cursor for dormant widgets. Passive timers
            -- stay blocked while idle and can still expire normally.
            local active=f.fsHudWanted or f:IsShown()
            show=(rule=="combatHover" and V.combat) or (active and region and FS.Tools:Call(region.IsMouseOver,region))
        end
    end
    apply(id,not show or nil)
end

function V:Refresh()
    for id,rule in pairs(self.live) do evaluate(id,rule) end
end

local events=CreateFrame("Frame")
V.events=events
local function updateContext(_,event)
    if not FS.db then return end
    if event=="PLAYER_REGEN_DISABLED" then V.combat=true
    elseif event=="PLAYER_REGEN_ENABLED" then V.combat=false
    else
        if event~="GROUP_ROSTER_UPDATE" and V.needTarget then
            V.target=not not FS.Tools:Call(UnitExists,"target")
        end
        if event~="PLAYER_TARGET_CHANGED" and V.needGroup then
            V.raid=not not FS.Tools:Call(IsInRaid)
            V.group=V.raid or not not FS.Tools:Call(IsInGroup)
        end
        if event=="PLAYER_ENTERING_WORLD" then V.combat=not not InCombatLockdown() end
    end
    V:Refresh()
end
events:SetScript("OnEvent",updateContext)

local function pollHover(self,elapsed)
    self.elapsed=(self.elapsed or 0)+elapsed
    if self.elapsed<.1 then return end
    self.elapsed=0
    if FS.Layout.active then return end
    for id in pairs(V.hover) do
        local rule=FS.db.visibility[id]
        if rule~="combatHover" or not V.combat then evaluate(id,rule) end
    end
end
local function syncHover(id,rule)
    local f=currentFrame(id)
    if f and (rule=="hover" or rule=="combatHover") then
        -- An independent, click-through region still has bounds while its
        -- associated widget is hidden. No mouse scripts on protected frames.
        if not f.fsHoverRegion then
            local region=CreateFrame("Frame",nil,UIParent)
            region:EnableMouse(false); region:SetAllPoints(f)
            f.fsHoverRegion=region
        end
        V.hover[id]=f.fsHoverRegion
        f.fsHoverRegion:Show()
    elseif V.hover[id] then
        V.hover[id]:Hide(); V.hover[id]=nil
    end
end
function V:Detach(id)
    if not supported[id] then return end
    apply(id,nil)
    syncHover(id,nil)
    self.live[id]=nil
    if not next(self.hover) then events:SetScript("OnUpdate",nil) end
end
function V:Attach(id)
    if not supported[id] then return end
    local frame=currentFrame(id)
    -- Passive frames stay alive at alpha zero, but their own Hide means
    -- the owner has stopped the timer or has no content left to display.
    if frame and not supported[id][3] and not frame.fsVisibilityHooked then
        local function changed()
            if FS.db and FS.db.visibility[id] and currentFrame(id)==frame then V:Configure() end
        end
        frame:HookScript("OnShow",changed)
        frame:HookScript("OnHide",changed)
        frame.fsVisibilityHooked=true
    end
    if FS.db and FS.db.visibility and FS.db.visibility[id] then self:Configure() end
end

function V:Configure()
    local data=FS.db.visibility
    local combat,target,group=false,false,false
    for id in pairs(self.live) do self.live[id]=nil end
    for id,rule in pairs(data) do
        if not supported[id] or not index[rule] or rule=="default" then data[id]=nil
        elseif FS:IsModuleEnabled(owners[id]) then
            local f=currentFrame(id)
            if f and (supported[id][3] and f.fsHudWanted or not supported[id][3] and f:IsShown()) then
                self.live[id]=rule
                if rule=="combat" or rule=="peace" or rule=="combatHover" then combat=true
                elseif rule=="target" then target=true
                elseif rule=="group" or rule=="raid" then group=true end
            end
        end
    end
    self.needGroup,self.needTarget=group,target
    local wanted={PLAYER_REGEN_DISABLED=combat,PLAYER_REGEN_ENABLED=combat,
        PLAYER_TARGET_CHANGED=target,GROUP_ROSTER_UPDATE=group,PLAYER_ENTERING_WORLD=combat or group or target}
    for event,on in pairs(wanted) do
        FS:SetClientEventEnabled(events,event,on)
    end
    for id in pairs(supported) do
        syncHover(id,self.live[id])
        if not self.live[id] then apply(id,nil) end
    end
    events:SetScript("OnUpdate",next(self.hover) and pollHover or nil)
    updateContext(events,"PLAYER_ENTERING_WORLD")
end

function V:Report()
    local rows={}
    for i,w in ipairs(widgets) do
        local id=w[1]
        local mode=FS.db.visibility[id] or "default"
        rows[i]={id=id,text=FS:Tr(w[2]).."  |  "..FS:Tr("VIS_"..mode),detailLine=FS:Tr("VIS_HINT")}
    end
    return rows,{FS:Tr("VIS_NEXT"),FS:Tr("VIS_PREV"),FS:Tr("VIS_RESET")},FS:Tr("VIS_HINT")
end
function V:Action(action,row)
    if not row or not supported[row.id] or not FS.Extensions:Allowed() then return end
    local data=FS.db.visibility
    local i=index[data[row.id] or "default"]
    local mode=rules[(i-1+(action==1 and 1 or -1))%#rules+1]
    data[row.id]=action~=3 and mode~="default" and mode or nil
    self:Configure()
end
