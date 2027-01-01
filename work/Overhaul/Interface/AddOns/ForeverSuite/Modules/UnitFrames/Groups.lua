local _,FS=...
local U,H=FS.modules.UnitFrames,FS.HUD
local moods={
    [1]={atlas="UI-PetMad",title=FS.L.M_UNITFRAMES_UNHAPPY,note=FS.L.M_UNITFRAMES_FEED_YOUR_PET_SUITABLE_FOOD_TO},
    [2]={atlas="UI-PetNeutral",title=FS.L.M_UNITFRAMES_CONTENT,note=FS.L.M_UNITFRAMES_FEEDING_CAN_IMPROVE_YOUR_PET_S},
    [3]={atlas="UI-PetHappiness",title=FS.L.M_UNITFRAMES_HAPPY,note=FS.L.M_UNITFRAMES_YOUR_PET_IS_HAPPY_IT_DOES},
}
function U:CreatePetHappiness(f)
    local badge=CreateFrame("Frame",nil,f); f.happiness=badge
    badge:SetSize(22,22); badge:SetPoint("LEFT",f,"RIGHT",4,0)
    badge:SetFrameLevel(f:GetFrameLevel()+4); badge:EnableMouse(true)
    if badge.SetMouseClickEnabled then badge:SetMouseClickEnabled(false) end
    badge.icon=badge:CreateTexture(nil,"OVERLAY"); badge.icon:SetAllPoints()
    badge:SetScript("OnEnter",function(b) self:PetHappinessTooltip(b) end)
    badge:SetScript("OnLeave",function() GameTooltip:Hide() end)
    badge:Hide()
end
function U:RefreshPetHappiness()
    local badge=self.frames.pet and self.frames.pet.happiness; if not badge then return end
    local get=C_PetInfo and C_PetInfo.GetPetHappiness or GetPetHappiness
    local happiness,damage=FS.Tools:Call(get)
    local _,hunter=FS.Tools:Call(HasPetUI)
    if not UnitExists("pet") or (HasPetUI and (not H:Safe(hunter) or not hunter))
        or not H:Safe(happiness) or type(happiness)~="number" or not moods[happiness] then
        badge.mood=nil; badge.damage=nil; badge:Hide(); return
    end
    badge.mood=happiness; badge.damage=FS.Tools:Number(damage) and damage or nil
    badge.icon:SetAtlas(moods[happiness].atlas); badge:Show()
end
function U:PetHappinessTooltip(badge)
    self:RefreshPetHappiness(); local mood=badge.mood and moods[badge.mood]; if not mood then return end
    GameTooltip:SetOwner(badge,"ANCHOR_RIGHT")
    GameTooltip:AddLine(_G["PET_HAPPINESS"..badge.mood] or mood.title)
    GameTooltip:AddLine(mood.note,1,1,1,true)
    if badge.damage then GameTooltip:AddLine(FS.L.M_UNITFRAMES_PET_DAMAGE..H:Number(badge.damage).."%",1,1,1) end
    local get=C_PetInfo and C_PetInfo.GetPetFoodTypes or GetPetFoodTypes
    local diet=FS.Tools:Call(get); local names={}
    if type(diet)=="table" then for _,food in ipairs(diet) do
        if H:Safe(food) and type(food)=="string" then names[#names+1]=food end
    end end
    if #names>0 then GameTooltip:AddLine(FS.L.M_UNITFRAMES_DIET..table.concat(names,", "),1,1,1,true) end
    GameTooltip:Show()
end
function U:ApplyPetDefault()
    if InCombatLockdown() or not FS.db then return end
    local pet,player=self.frames.pet,self.frames.player
    local position=FS.db.unitFrames.pet
    -- A saved mover placement (including its scale) always wins. Keep legacy
    -- hand-positioned pets too; only the original default follows the player.
    if not pet or not player or FS.Layout:Placements()["Unit:pet"] or position.x~=-430 or position.y~=150 then return end
    local scale=player:GetScale()*.75
    pet:SetScale(scale)
    local point,relative,anchor,x,y=pet:GetPoint()
    if pet:GetNumPoints()~=1 or point~="TOPLEFT" or relative~=player or anchor~="BOTTOMLEFT" or x~=0 or y~=-36 then
        pet:ClearAllPoints(); pet:SetPoint("TOPLEFT",player,"BOTTOMLEFT",0,-36)
    end
end
function U:ApplyTargetTargetDefault()
    if InCombatLockdown() or not FS.db then return end
    local tot,target=self.frames.targettarget,self.frames.target
    local position=FS.db.unitFrames.targettarget
    if not tot or not target or not position or FS.Layout:Placements()["Unit:targettarget"] or position.x~=430 or position.y~=150 then return end
    local scale=target:GetScale()*.75
    tot:SetScale(scale)
    local point,relative,anchor,x,y=tot:GetPoint()
    if tot:GetNumPoints()~=1 or point~="TOPRIGHT" or relative~=target or anchor~="BOTTOMRIGHT" or x~=0 or y~=-36 then
        tot:ClearAllPoints(); tot:SetPoint("TOPRIGHT",target,"BOTTOMRIGHT",0,-36)
    end
end
-- The grid and its preview share the same footprint. Each row reserves room
-- for a party cast or a raid gutter without resizing a watched unit in combat.
U.groupLayouts={
    party={columns=1,step=64,stride=180,width=180,height=50,head=20,hp=17,power=10,role=14,name=12,pct=12,percentWidth=43},
    raid={columns=5,step=34,stride=111,width=108,height=32,head=15,hp=12,power=2,role=12,name=10,pct=10,percentWidth=26},
}
local roleArt={TANK="Shield",HEALER="Plus",DAMAGER="Sword"}
local rolePath="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local function place(region,parent,x,y,w,h)
    region:ClearAllPoints()
    region:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    region:SetSize(w,h)
end
local function oneLine(t,size,bold,outline)
    if t.SetMaxLines then t:SetMaxLines(1) end
    if t.SetWordWrap then t:SetWordWrap(false) end
    if bold then t.fsFace=FS.boldFont end
    FS:ApplyFont(t,size,outline and "OUTLINE" or "")
end
local function role(f,art)
    if f.groupRoleArt==art then return end
    f.groupRoleArt=art
    local g=U.groupLayouts[f.groupKind]
    local x=f.raid and 5 or 25
    if art then
        f.roleIcon:SetTexture(rolePath..art..".png")
        f.roleIcon:Show()
        x=x+g.role+3
    else f.roleIcon:Hide() end
    -- Health changes never have to reposition the name or role.
    place(f.name,f,x,1,g.width-x-g.percentWidth-7,g.head-1)
end
function U:RefreshGroupRole(unit,f)
    local assigned=FS.Tools:Call(UnitGroupRolesAssigned,unit)
    role(f,H:Safe(assigned) and roleArt[assigned] or false)
end
local function tint(t,c,a) t:SetColorTexture(c[1],c[2],c[3],a or 1) end
local function paintHeader(f,p)
    local active=U.groupTarget==f
    tint(f.groupHeader,active and p.selected or p.card)
    tint(f.groupStripe,active and p.secondary or p.accent,active and 1 or .84)
    f.roleIcon:SetVertexColor(unpack(active and p.secondary or p.accent))
    f.percent:SetTextColor(unpack(p.secondary))
end
local function paintGroup(f,p)
    f:SetBackdropColor(unpack(p.surface))
    f:SetBackdropBorderColor(unpack(p.border))
    paintHeader(f,p)
    tint(f.groupHover,p.accent,.17)
    tint(f.healthBG,p.selected)
    tint(f.powerBG,p.card)
    if f.cast then U:PaintCastTheme(f.cast,p) end
end
function U:RefreshGroupTheme(p)
    for _,f in pairs(self.frames) do
        if f.groupHeader then paintGroup(f,p) end
    end
end

-- Selection changes tint two headers at most. Never compare GUIDs or
-- reposition secure frames. A player with a restricted identity gets no mark.
function U:RefreshGroupTarget()
    local selected
    if self.active and UnitExists("target") then
        if FS.Tools:Call(IsInRaid) then
            local index=FS.Tools:Call(_G.UnitInRaid,"target")
            if FS.Tools:Number(index) then selected=self.frames["raid"..index] end
        elseif UnitIsUnit and FS.db.unitFrames.showParty then
            for i=1,4 do
                local id="party"..i
                local match=FS.Tools:Call(UnitIsUnit,"target",id)
                if H:Safe(match) and match then selected=self.frames[id]; break end
            end
        end
    end
    if selected and not selected.unitEnabled then selected=nil end
    local old=self.groupTarget
    if old==selected then return end
    self.groupTarget=selected
    local p=FS.Themes:Palette()
    if old then paintHeader(old,p) end
    if selected then paintHeader(selected,p) end
end
local function createMember(f,g)
    f.compact=true
    f:SetSize(g.width,g.height)
    f.groupHeader=f:CreateTexture(nil,"BACKGROUND",nil,2)
    place(f.groupHeader,f,1,1,g.width-2,g.head-1)
    f.groupStripe=f:CreateTexture(nil,"ARTWORK")
    place(f.groupStripe,f,1,1,2,g.head-1)
    f.groupHover=f:CreateTexture(nil,"HIGHLIGHT")
    place(f.groupHover,f,3,1,g.width-4,g.head-1)
    f.roleIcon=f:CreateTexture(nil,"OVERLAY")
    place(f.roleIcon,f,f.raid and 5 or 25,math.floor((g.head-g.role+1)/2),g.role,g.role)
    if not f.raid then
        f.classIcon=f:CreateTexture(nil,"ARTWORK")
        place(f.classIcon,f,6,2,16,16); f.classIcon:Hide()
    end
    role(f,false)
    oneLine(f.name,g.name,true)
    place(f.percent,f,g.width-g.percentWidth-4,1,g.percentWidth,g.head-1)
    f.percent:SetJustifyH("RIGHT"); oneLine(f.percent,g.pct,true)
    place(f.health,f,3,g.head+1,g.width-6,g.hp)
    place(f.power,f,3,g.head+2+g.hp,g.width-6,g.power)
    local reserved=f.raid and 3 or 20
    place(f.value,f.health,reserved,0,g.width-12-reserved,g.hp)
    f.value:SetJustifyH("RIGHT"); oneLine(f.value,f.raid and 9 or 11,false,true)
    if f.raid then f.powerValue:Hide()
    else
        place(f.powerValue,f.power,3,0,g.width-12,g.power)
        oneLine(f.powerValue,9,false,true)
        if f.cast then
            local bar=f.cast
            place(bar,f,0,g.height,g.width,12)
            place(bar.label,bar,5,0,g.width-50,12)
            place(bar.time,bar,g.width-43,0,38,12)
            oneLine(bar.label,10,false,true); oneLine(bar.time,10,true,true)
        end
    end
    paintGroup(f,FS.Themes:Palette())
end
function U:CreateGroup(kind,count)
    self.groups=self.groups or {}
    if self.groups[kind] then return end
    local header=CreateFrame("Frame","ForeverSuite"..kind.."Group",UIParent,"SecureHandlerStateTemplate"); self.groups[kind]=header
    local g=self.groupLayouts[kind]
    header:SetSize(g.width+(g.columns-1)*g.stride,g.step*count/g.columns)
    for i=1,count do
        local f=self:CreateUnit(kind..i,kind)
        f:SetParent(header)
        createMember(f,g)
    end
end
function U:RaidCapacity()
    if not FS.db.unitFrames.autoRaidSize or not FS.Tools:Call(IsInRaid) then return 40 end
    local count=FS.Tools:Call(GetNumGroupMembers)
    if not FS.Tools:Number(count) or count<1 or count>20 then return 40 end
    return count<=10 and 10 or 20
end
local oldNormalize=U.NormalizeSettings
local function displayedGroup(self,f)
    -- In a raid, party1..4 may still identify subgroup members. Their
    -- secure party header is hidden, so only paint the raid aliases.
    return not f.groupKind or type(self.inRaid)~="boolean" or self.inRaid==f.raid
end
function U:NormalizeSettings()
    oldNormalize(self)
    local db=FS.db.unitFrames; local V=FS.modules.Vendor
    for _,unit in ipairs({"focus","pet","targettarget","party","raid"}) do
        if type(db[unit])~="table" then
            local def=FS.defaults.unitFrames[unit] or {x=0,y=400}
            db[unit]={x=def.x,y=def.y}
        end
        db[unit].x=V:ValidNumber(db[unit].x,-10000,10000) or 0; db[unit].y=V:ValidNumber(db[unit].y,0,2000) or 400
    end
end
function U:SettingsChanged()
    self:NormalizeSettings()
    if InCombatLockdown() then
        self.pending=true
        if self.events then FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",true) end
        self:RefreshSettings(); return
    end
    self.rosterFlush=nil
    local previous=self.active
    self.active=FS:IsModuleEnabled(self.name); self.pending=false
    self:SyncUnitEvents()
    -- Skip secure frames on a disabled login. A real transition to disabled
    -- still needs to release all watches and restore the native frames.
    if not self.active and not previous then self:RefreshSettings(); return end
    if not self.active then self:ToggleMovers(false) end
    if not self.frames.player then self:CreateUnit("player"); self:CreateUnit("target") end
    if not self.frames.focus then self:CreateUnit("focus") end
    if not self.frames.pet then self:CreateUnit("pet") end
    if not self.frames.targettarget then self:CreateUnit("targettarget") end
    self:CreateGroup("party",4); self:CreateGroup("raid",40)
    -- Keep all unit watches. Players joining during lockdown can still appear.
    local slots=self:RaidCapacity()
    if self.raidCapacity~=slots then
        self.raidCapacity=slots
        local grid=self.groupLayouts.raid
        self.groups.raid:SetHeight(slots/grid.columns*grid.step)
        FS.Layout.fit=nil
    end
    local db=FS.db.unitFrames
    self.inRaid=self.active and FS.Tools:Call(IsInRaid)
    for unit,f in pairs(self.frames) do
        local kind=f.groupKind
        UnregisterUnitWatch(f); f:ClearAllPoints()
        if kind then
            local i=tonumber(unit:match("(%d+)$"))-1
            local grid=self.groupLayouts[kind]
            f:SetPoint("TOPLEFT",self.groups[kind],"TOPLEFT",(i%grid.columns)*grid.stride,-math.floor(i/grid.columns)*grid.step)
            f:SetScale(1)
        else f:SetPoint("CENTER",UIParent,"BOTTOM",db[unit].x,db[unit].y); f:SetScale(db.scale) end
        local enabled=self.active and (unit~="pet" or db.showPet) and (unit~="targettarget" or db.showTargetTarget) and (unit~="focus" or db.showFocus) and (kind~="party" or db.showParty) and (kind~="raid" or db.showRaid)
        f.unitEnabled=enabled
        if enabled then
            RegisterUnitWatch(f)
            if displayedGroup(self,f) then self:RefreshUnit(unit) else f.unitReady=nil end
        else f.unitReady=nil; f:Hide() end
    end
    for kind,header in pairs(self.groups) do
        header:ClearAllPoints(); header:SetPoint("CENTER",UIParent,"BOTTOM",db[kind].x,db[kind].y); header:SetScale(db.scale)
        local enabled=self.active and (kind=="party" and db.showParty or kind=="raid" and db.showRaid)
        if enabled then RegisterStateDriver(header,"visibility",kind=="party" and "[group:raid] hide; [group:party] show; hide" or "[group:raid] show; hide")
        else if UnregisterStateDriver then UnregisterStateDriver(header,"visibility") end; header:Hide() end
    end
    self:RefreshGroupTarget()
    self:SyncDispels()
    self:ApplyPetDefault(); self:ApplyTargetTargetDefault()
    if self.totTicker then self.totTicker:SetShown(self.active and db.showTargetTarget and UnitExists("target") and true or false) end
    self:Native(self.active); self:RefreshSettings(); FS.Layout:Collect(); FS.Layout:ApplyAll()
end
local oldNative=U.Native
function U:Native(enabled)
    oldNative(self,enabled)
    local db=FS.db.unitFrames
    for _,entry in ipairs({{"PetFrame","showPet"},{"TargetFrameToT","showTargetTarget"},{"FocusFrame","showFocus"},{"PartyFrame","showParty"},{"PartyMemberFrame1","showParty"},{"PartyMemberFrame2","showParty"},{"PartyMemberFrame3","showParty"},{"PartyMemberFrame4","showParty"},{"CompactPartyFrame","showParty"},{"CompactRaidFrameContainer","showRaid"}}) do
        self:SetNativeHidden(_G[entry[1]],enabled and db[entry[2]],true)
    end
end
-- The secure headers already track membership. Defer only the visual raid
-- sweep. Unit health, power, target, role and capacity changes stay immediate.
local function paintGroupMembers(self,event)
    for unit,f in pairs(self.frames) do
        if f.groupKind and f.unitEnabled then
            if displayedGroup(self,f) then self:RefreshUnit(unit,event)
            else f.unitReady=nil end
        end
    end
end
local function queueRaidSweep(self)
    if self.rosterFlush then return end
    local function flush()
        if self.rosterFlush~=flush then return end
        self.rosterFlush=nil
        if self.active and self.inRaid then paintGroupMembers(self,"GROUP_ROSTER_UPDATE") end
    end
    self.rosterFlush=flush
    C_Timer.After(0,flush)
end

local oldInitialize=U.Initialize
function U:Initialize()
    oldInitialize(self)
    if not self.totTicker then
        local ticker=CreateFrame("Frame")
        self.totTicker=ticker; ticker:Hide()
        local acc=0
        ticker:SetScript("OnUpdate",function(_,elapsed)
            acc=acc+(elapsed or 0)
            if acc<.25 then return end
            acc=0
            if self.active and FS.db and FS.db.unitFrames.showTargetTarget and UnitExists("target") then
                self:RefreshUnit("targettarget","UNIT_TARGET")
            else
                ticker:Hide()
            end
        end)
        ticker:SetShown(self.active and FS.db.unitFrames.showTargetTarget and UnitExists("target") and true or false)
    end
    local original=self.events:GetScript("OnEvent")
    self.events:SetScript("OnEvent",function(frame,event,unit)
        if self.active then
            if event=="UNIT_HAPPINESS" or event=="PET_UI_UPDATE" then
                if self.frames.pet.unitEnabled then self:RefreshPetHappiness() end
                return
            end
            if event=="PLAYER_TARGET_CHANGED" then
                self:RefreshUnit("target")
                self:RefreshGroupTarget()
                if FS.db and FS.db.unitFrames.showTargetTarget then
                    self:RefreshUnit("targettarget")
                    if self.totTicker then self.totTicker:SetShown(UnitExists("target") and true or false) end
                end
                return
            end
            if event=="UNIT_TARGET" then
                if H:Safe(unit) and unit=="target" and self.frames.targettarget.unitEnabled then self:RefreshUnit("targettarget",event) end
                return
            end
            if event=="UNIT_PET" then
                if not self.frames.pet.unitEnabled or not H:Safe(unit) or unit~="player" then return end
                self:RefreshUnit("pet")
                if not UnitExists("pet") then self:RefreshPetHappiness() end
                return
            end
            if event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ROLES_ASSIGNED" then
                -- Unit watches and visibility drivers already handle membership changes.
                if event=="GROUP_ROSTER_UPDATE" and (self.pending or self.raidCapacity~=self:RaidCapacity()) then
                    if not InCombatLockdown() then self:SettingsChanged(); return end
                    self.pending=true
                end
                if event=="GROUP_ROSTER_UPDATE" then self:RefreshGroupTarget() end
                local wasRaid=self.inRaid
                self.inRaid=FS.Tools:Call(IsInRaid)
                if wasRaid==true and self.inRaid==true then
                    if event=="GROUP_ROSTER_UPDATE" then return queueRaidSweep(self) end
                else
                    -- A transition, including unknown raid state, must update
                    -- visible aliases immediately and cancel any previous sweep.
                    self.rosterFlush=nil
                end
                return paintGroupMembers(self,event)
            end
            if event=="PLAYER_FOCUS_CHANGED" then
                if self.frames.focus.unitEnabled then self:RefreshUnit("focus") end
                return
            end
            if event:sub(1,5)=="UNIT_" then
                local f=H:Safe(unit) and self.frames[unit]
                if f and f.unitEnabled and displayedGroup(self,f) then self:RefreshUnit(unit,event) end
                return
            end
        end
        original(frame,event,unit)
    end)
end
local oldSettings=U.CreateSettings
function U:CreateSettings(host)
    local f=oldSettings(self,host)
    f.groupInfo=H:Label(f,FS.L.M_UNITFRAMES_PLAYER_PET_TARGET_TARGET_OF_TARGET,20,-285,850)
    FS.Widgets:ClickOnce(f.reset,function()
        local db=FS.db.unitFrames; db.scale=1
        for _,unit in ipairs({"player","target","targettarget","pet","focus","party","raid"}) do
            local defaults=FS.defaults.unitFrames[unit]; db[unit]={x=defaults.x,y=defaults.y}
            FS.db.layout.frames[(unit=="party" or unit=="raid") and "UnitGroup:"..unit or "Unit:"..unit]=nil
        end
        self:SettingsChanged()
    end)
    f.focus=H:Button(f,"",20,-235,260,function() FS.db.unitFrames.showFocus=not FS.db.unitFrames.showFocus; self:SettingsChanged() end)
    f.party=H:Button(f,"",310,-235,260,function() FS.db.unitFrames.showParty=not FS.db.unitFrames.showParty; self:SettingsChanged() end)
    f.raid=H:Button(f,"",600,-235,250,function() FS.db.unitFrames.showRaid=not FS.db.unitFrames.showRaid; self:SettingsChanged() end)
    f.pet=H:Button(f,"",20,-325,260,function() FS.db.unitFrames.showPet=not FS.db.unitFrames.showPet; self:SettingsChanged() end)
    f.targettarget=H:Button(f,"",310,-325,260,function() FS.db.unitFrames.showTargetTarget=not FS.db.unitFrames.showTargetTarget; self:SettingsChanged() end)
    f.dispel=H:Button(f,"",600,-325,250,function() FS.db.unitFrames.dispelMarkers=not FS.db.unitFrames.dispelMarkers; self:SettingsChanged() end)
    f.healthText=H:Button(f,"",20,-372,260,function() self:NextText("healthText") end)
    f.powerText=H:Button(f,"",310,-372,260,function() self:NextText("powerText") end)
    f.autoRaidSize=H:Button(f,"",600,-372,250,function()
        FS.db.unitFrames.autoRaidSize=not FS.db.unitFrames.autoRaidSize; self:SettingsChanged()
    end)
    H:SetHelp(f.autoRaidSize,FS:Tr("UF_RAID_HELP"))
    self:RefreshSettings(); return f
end
local oldSettingsRefresh=U.RefreshSettings
function U:RefreshSettings()
    oldSettingsRefresh(self)
    local f=self.settings; if not f or not f.focus then return end
    f.healthText:SetText(self:TextSample("healthText"))
    f.powerText:SetText(self:TextSample("powerText"))
    for _,entry in ipairs({{"autoRaidSize","autoRaidSize",FS:Tr("UF_RAID_SIZE")},{"dispel","dispelMarkers",FS:Tr("QOL_DISPEL")},{"pet","showPet","Pet"},{"targettarget","showTargetTarget",FS.L.M_UNITFRAMES_TARGET_OF_TARGET},{"focus","showFocus","Focus"},{"party","showParty","Party"},{"raid","showRaid","Raid"}}) do
        local b=f[entry[1]]
        b:SetText(entry[3]); FS.Eclipse:Toggle(b,FS.db.unitFrames[entry[2]]==true)
    end
end
