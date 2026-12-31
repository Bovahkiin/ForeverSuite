local _,FS=...
local Q,H,T=FS.modules.QoL,FS.HUD,FS.Tools
local A={events=CreateFrame("Frame")}
FS.AFK=A
FS.defaults.qol.afkMode=false
Q.options[#Q.options+1]={key="afkMode",label="Automatic AFK Mode",
    help="Show the quiet clock when the game marks you away. Return only dismisses the view."}

local exits={
    "PLAYER_REGEN_DISABLED","PLAYER_STARTED_MOVING","PLAYER_DEAD","PLAYER_LEAVING_WORLD",
    "READY_CHECK","LFG_PROPOSAL_SHOW","PARTY_INVITE_REQUEST","TRADE_SHOW","RESURRECT_REQUEST",
    "CONFIRM_SUMMON","DUEL_REQUESTED","START_LOOT_ROLL","CINEMATIC_START","PLAYER_LOGOUT",
}
local changes={"ZONE_CHANGED","ZONE_CHANGED_INDOORS","ZONE_CHANGED_NEW_AREA","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}
local function subscribe()
    local watch=A.active or A.automatic or false
    FS:SetClientEventEnabled(A.events,"PLAYER_FLAGS_CHANGED",watch)
    FS:SetClientEventEnabled(A.events,"PLAYER_ENTERING_WORLD",watch)
    for _,event in ipairs(exits) do FS:SetClientEventEnabled(A.events,event,A.active) end
    for _,event in ipairs(changes) do FS:SetClientEventEnabled(A.events,event,A.active) end
end
local function clock()
    local value=T:Text(T:Call(date,"%H:%M"))
    if value~="" then return value end
    local h,m=T:Call(_G.GetGameTime)
    if T:Number(h) and T:Number(m) then return ("%02d:%02d"):format(h,m) end
    return "--:--"
end
local function location()
    local zone=T:Text(T:Call(GetZoneText))
    local sub=T:Text(T:Call(GetSubZoneText))
    if zone=="" then zone=T:Text(T:Call(GetMinimapZoneText)) end
    if sub~="" and sub~=zone then return zone~="" and sub.."  /  "..zone or sub end
    return zone
end
local function update()
    if not A.active then return end
    if InCombatLockdown() then A:Close();return end
    local f=A.frame
    local now=clock()
    if f.clock:GetText()~=now then f.clock:SetText(now) end
    local elapsed=math.max(0,math.floor(GetTime()-A.started))
    f.duration:SetText(("Away  |  %02d:%02d:%02d"):format(math.floor(elapsed/3600),math.floor(elapsed/60)%60,elapsed%60))
end
local function position(region,y)
    region:ClearAllPoints()
    region:SetPoint("TOP",0,-y)
end
function A:Layout()
    local f=self.frame
    local panel=f.panel
    local r,g,b=FS.Themes:Accent()
    f.accent:SetColorTexture(r,g,b,.85)
    f.duration:SetTextColor(r,g,b)
    f.zone:SetText(location())
    f.shade:SetColorTexture(unpack(FS.Themes:Palette().surface))
    f.shade:SetAlpha(.94)
    f.clock:SetFont(FS.displayFont,78,"")
    local y=70
    position(f.clock,y);y=y+100
    position(f.accent,y);y=y+22
    position(f.zone,y)
    if f.zone:GetText()~="" then y=y+H:TextHeight(f.zone,620,2)+14 end
    position(f.duration,y);y=y+H:TextHeight(f.duration,620,1)+38
    position(f.back,y);y=y+H:FitButton(f.back,2,42)
    panel:SetSize(660,y)
    panel:SetScale(math.min(1,(UIParent:GetWidth()-32)/660,(UIParent:GetHeight()-32)/y))
end

local function label(panel,size)
    local text=H:Label(panel,"",0,0,620)
    text:SetJustifyH("CENTER")
    FS:ApplyFont(text,size)
    return text
end
function A:Create()
    if self.frame then return self.frame end
    local f=CreateFrame("Frame","ForeverSuiteAwayView",UIParent)
    f:Hide();f:SetAllPoints(UIParent);f:SetFrameStrata("FULLSCREEN");f:EnableMouse(true)
    local shade=f:CreateTexture(nil,"BACKGROUND")
    shade:SetAllPoints(f); f.shade=shade
    local panel=CreateFrame("Frame",nil,f)
    panel.fsFontModule="QoL"
    panel:SetPoint("CENTER")
    f.panel=panel
    local logo=panel:CreateTexture(nil,"ARTWORK")
    logo:SetTexture(FS.logo);logo:SetSize(208,54);logo:SetPoint("TOP",0,0)
    f.clock=panel:CreateFontString(nil,"OVERLAY","ForeverSuiteFontLarge")
    f.clock.fsFixedFont=true
    f.clock:SetSize(620,92);f.clock:SetJustifyH("CENTER")
    f.accent=panel:CreateTexture(nil,"ARTWORK");f.accent:SetSize(108,2)
    f.zone=label(panel,22)
    f.duration=label(panel,16)
    f.back=H:Button(panel,"Return",0,0,220,function() A:Close() end)
    FS.Eclipse:StyleButton(f.back,"Moon")
    f:SetScript("OnMouseDown",function() A:Close() end)
    f:SetScript("OnHide",function()
        A.active=false
        f:SetScript("OnUpdate",nil)
        if A.timer then A.timer:Cancel(); A.timer=nil end
        subscribe()
        if f:IsShown() then f:Hide() end
    end)
    UISpecialFrames[#UISpecialFrames+1]=f:GetName()
    self.frame=f
    return f
end

function A:Close()
    if self.active then self.frame:Hide() end
end
local function tick(self,elapsed)
    self.elapsed=self.elapsed+elapsed
    if self.elapsed>=1 then self.elapsed=0;update() end
end
function A:Open()
    if self.active then return true end
    if InCombatLockdown() or FS.Layout.active or FS.modules.Vendor.busy or FS.modules.Bindings.capturing
        or T:Call(UnitIsDeadOrGhost,"player") or not FS:IsModuleEnabled("QoL") then return false end
    for i=1,4 do
        local prompt=_G["StaticPopup"..i]
        if prompt and T:Call(prompt.IsShown,prompt) then return false end
    end
    local f=self:Create()
    self.started=GetTime()
    self.active=true
    self.flagged=T:Call(_G.UnitIsAFK,"player")==true
    subscribe()
    if FS.Extensions.alertPopup then FS.Extensions.alertPopup:Hide() end
    GameTooltip:Hide()
    update()
    self:Layout()
    f:Show()
    if C_Timer and C_Timer.NewTicker then self.timer=C_Timer.NewTicker(1,update)
    else f.elapsed=0;f:SetScript("OnUpdate",tick) end
    return true
end
function A:Toggle()
    if self.active then self:Close()
    elseif not self:Open() then
        FS:Print(InCombatLockdown() and FS.Text.leaveCombat or "AFK Mode requires Leveling & QoL and an idle character with no pending dialogs.")
    end
end

-- Latch each AFK transition once. Dismissing an overlay does not change the
-- game's AFK flag and unrelated player flag changes must not reopen it.
local function flags()
    local away=T:Call(_G.UnitIsAFK,"player")==true
    if A.flagged==away then return end
    A.flagged=away
    if not away then A:Close()
    elseif A.automatic then A:Open() end
end
A.events:SetScript("OnEvent",function(_,event,unit)
    if event=="PLAYER_FLAGS_CHANGED" then
        if T:Text(unit)=="player" then flags() end
    elseif event=="PLAYER_ENTERING_WORLD" then
        flags()
    elseif A.active then
        for _,name in ipairs(changes) do
            if event==name then A:Layout();return end
        end
        A:Close()
    end
end)
function A:Configure()
    local d=Q:Data()
    local automatic=FS:IsModuleEnabled("QoL") and d.afkMode==true
    if self.profile~=d or not FS:IsModuleEnabled("QoL") or (self.automatic and not automatic) then
        self:Close()
        self.flagged=false
    end
    self.profile=d
    self.automatic=automatic
    subscribe()
end
local changed=Q.SettingsChanged
function Q:SettingsChanged(...)
    changed(self,...)
    A:Configure()
end

function A:Settings(advanced)
    local B=FS.Beginner
    if not B:Allowed() then return end
    if advanced==nil then advanced=FS.db.setup.advancedModules==true end
    local f=B:Window("afkSettings","AFK Mode")
    f.owner,f.advanced="QoL",advanced
    local enabled=FS:IsModuleEnabled("QoL")
    local entries={
        {text="Automatic AFK Mode",toggle=Q:Data().afkMode==true,enabled=enabled,run=function()
            if not B:Allowed() then return end
            Q:Data().afkMode=not Q:Data().afkMode
            A:Configure()
            FS.modules.Profiles:PersistCurrent()
            A:Settings(advanced)
        end},
        {text="Show quiet view",group="actions",icon="Arrow",enabled=enabled,run=function() A:Toggle() end},
    }
    if advanced or not enabled then
        entries[#entries+1]={text="Leveling & QoL settings",group="actions",icon="Sliders",run=function() B:ShowModule("QoL",advanced) end}
    end
    return B:Present(f,entries,"Show the time and location while away. Automatic mode follows the game's AFK flag. Return or Escape closes the view without changing your status. Combat, movement and ready checks also dismiss it.")
end
