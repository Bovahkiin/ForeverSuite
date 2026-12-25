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
function U:CreateGroup(kind,count)
    self.groups=self.groups or {}
    if self.groups[kind] then return end
    local header=CreateFrame("Frame","ForeverSuite"..kind.."Group",UIParent,"SecureHandlerStateTemplate"); self.groups[kind]=header
    header:SetSize(kind=="party" and 180 or 552,kind=="party" and 256 or 272)
    for i=1,count do
        local unit=kind..i; local f=self:CreateUnit(unit,kind); f:SetParent(header); f.portrait:SetAlpha(0)
        self:ApplyCompactStyle(f)
        local raid=kind=="raid"; local width=raid and 108 or 176; local left=4; local nameLeft=(kind=="party") and 22 or 4
        f:SetSize(width,raid and 34 or 50)
        f.health:ClearAllPoints(); f.health:SetPoint("TOPLEFT",left,raid and -3 or -4); f.health:SetSize(width-left-4,raid and 25 or 34)
        f.name:SetWidth(width-(raid and 38 or 16)); f.value:SetWidth(width-16)
        FS:ApplyFont(f.name,raid and 10 or 12); FS:ApplyFont(f.value,raid and 8 or 11)
        if f.name.SetMaxLines then f.name:SetMaxLines(1) end
        f.name:ClearAllPoints(); f.name:SetPoint("TOPLEFT",f.health,"TOPLEFT",nameLeft,-2)
        if raid then
            f.percent:ClearAllPoints(); f.percent:SetPoint("TOPRIGHT",f.health,"TOPRIGHT",-3,-2); f.percent:SetWidth(34); FS:ApplyFont(f.percent,10,"OUTLINE")
            f.value:ClearAllPoints(); f.value:SetPoint("BOTTOMRIGHT",f.health,"BOTTOMRIGHT",-3,2); f.value:SetJustifyH("RIGHT")
            f.roleIcon=f.health:CreateTexture(nil,"OVERLAY"); f.roleIcon:SetSize(12,12); f.roleIcon:SetPoint("TOPLEFT",f.health,"TOPLEFT",3,-3); f.roleIcon:Hide()
            f.roleNameOffset=4; f.roleIconStep=13
        else
            f.value:ClearAllPoints(); f.value:SetPoint("BOTTOMRIGHT",-4,1)
            f.classIcon=f:CreateTexture(nil,"ARTWORK"); f.classIcon:SetSize(18,18); f.classIcon:SetPoint("TOPLEFT",f,"TOPLEFT",5,-7)
            f.roleIcon=f.health:CreateTexture(nil,"OVERLAY"); f.roleIcon:SetSize(14,14); f.roleIcon:SetPoint("TOPLEFT",f.health,"TOPLEFT",22,-4); f.roleIcon:Hide()
            f.roleNameOffset=22; f.roleIconStep=16
        end
        f.power:ClearAllPoints(); f.power:SetPoint("TOPLEFT",left,raid and -29 or -39); f.power:SetSize(width-left-4,raid and 2 or 10)
        if raid and f.powerValue then f.powerValue:Hide() end
        if f.cast then f.cast:SetSize(width,10); f.cast.label:SetWidth(width-10); FS:ApplyFont(f.cast.label,9) end
    end
end
function U:RaidCapacity()
    if not FS.db.unitFrames.autoRaidSize or not FS.Tools:Call(IsInRaid) then return 40 end
    local count=FS.Tools:Call(GetNumGroupMembers)
    if not FS.Tools:Number(count) or count<1 or count>20 then return 40 end
    return count<=10 and 10 or 20
end
local oldNormalize=U.NormalizeSettings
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
    if InCombatLockdown() then self.pending=true; self:RefreshSettings(); return end
    self.active=FS:IsModuleEnabled(self.name); self.pending=false
    if not self.frames.player then self:CreateUnit("player"); self:CreateUnit("target") end
    if not self.frames.focus then self:CreateUnit("focus") end
    if not self.frames.pet then self:CreateUnit("pet") end
    if not self.frames.targettarget then self:CreateUnit("targettarget") end
    self:CreateGroup("party",4); self:CreateGroup("raid",40)
    -- Keep all unit watches. Players joining during lockdown can still appear.
    local slots=self:RaidCapacity()
    if self.raidCapacity~=slots then
        self.raidCapacity=slots
        self.groups.raid:SetHeight(slots/5*34)
        FS.Layout.fit=nil
    end
    local db=FS.db.unitFrames
    for unit,f in pairs(self.frames) do
        local kind=f.groupKind
        UnregisterUnitWatch(f); f:ClearAllPoints()
        if kind then
            local i=tonumber(unit:match("(%d+)$"))-1
            f:SetPoint("TOPLEFT",self.groups[kind],"TOPLEFT",kind=="raid" and (i%5)*112 or 0,kind=="raid" and -math.floor(i/5)*34 or -i*64)
            f:SetScale(1)
        else f:SetPoint("CENTER",UIParent,"BOTTOM",db[unit].x,db[unit].y); f:SetScale(db.scale) end
        local enabled=self.active and (unit~="pet" or db.showPet) and (unit~="targettarget" or db.showTargetTarget) and (unit~="focus" or db.showFocus) and (kind~="party" or db.showParty) and (kind~="raid" or db.showRaid)
        f.unitEnabled=enabled
        if enabled then RegisterUnitWatch(f); self:RefreshUnit(unit) else f.unitReady=nil; f:Hide() end
    end
    for kind,header in pairs(self.groups) do
        header:ClearAllPoints(); header:SetPoint("CENTER",UIParent,"BOTTOM",db[kind].x,db[kind].y); header:SetScale(db.scale)
        local enabled=self.active and (kind=="party" and db.showParty or kind=="raid" and db.showRaid)
        if enabled then RegisterStateDriver(header,"visibility",kind=="party" and "[group:raid] hide; [group:party] show; hide" or "[group:raid] show; hide")
        else if UnregisterStateDriver then UnregisterStateDriver(header,"visibility") end; header:Hide() end
    end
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
        local f=_G[entry[1]]
        if f and not (f.IsForbidden and f:IsForbidden()) then
            if not self.originals[f] then
                self.originals[f]={alpha=f:GetAlpha(),mouse=f:IsMouseEnabled()}
                local key=entry[2]
                hooksecurefunc(f,"SetAlpha",function(frame)
                    if self.active and FS.db.unitFrames[key] and not self.settingAlpha then self.settingAlpha=true; frame:SetAlpha(0); self.settingAlpha=false end
                end)
            end
            local hide=enabled and db[entry[2]]; self.settingAlpha=true; f:SetAlpha(hide and 0 or self.originals[f].alpha); self.settingAlpha=false
            FS.modules.Character:NativeMouse(f,hide)
        end
    end
end
local oldInitialize=U.Initialize
function U:Initialize()
    oldInitialize(self)
    FS:RegisterClientEvent(self.events,"GROUP_ROSTER_UPDATE"); FS:RegisterClientEvent(self.events,"PLAYER_FOCUS_CHANGED")
    FS:RegisterClientEvent(self.events,"PLAYER_ROLES_ASSIGNED"); FS:RegisterClientEvent(self.events,"UNIT_TARGET")
    FS:RegisterClientEvent(self.events,"UNIT_HAPPINESS"); FS:RegisterClientEvent(self.events,"PET_UI_UPDATE")
    if not self.totTicker then
        local ticker=CreateFrame("Frame")
        self.totTicker=ticker; ticker:Hide()
        local acc=0
        ticker:SetScript("OnUpdate",function(_,elapsed)
            acc=acc+(elapsed or 0)
            if acc<.25 then return end
            acc=0
            if self.active and FS.db and FS.db.unitFrames.showTargetTarget and UnitExists("target") then
                self:RefreshUnit("targettarget")
            else
                ticker:Hide()
            end
        end)
    end
    local original=self.events:GetScript("OnEvent")
    self.events:SetScript("OnEvent",function(frame,event,unit)
        if self.active then
            if event=="UNIT_HAPPINESS" or event=="PET_UI_UPDATE" then self:RefreshPetHappiness(); return end
            if event=="PLAYER_TARGET_CHANGED" then
                self:RefreshUnit("target")
                if FS.db and FS.db.unitFrames.showTargetTarget then
                    self:RefreshUnit("targettarget")
                    if self.totTicker then self.totTicker:SetShown(UnitExists("target") and true or false) end
                end
                return
            end
            if event=="UNIT_TARGET" then
                if H:Safe(unit) and unit=="target" and FS.db.unitFrames.showTargetTarget then self:RefreshUnit("targettarget") end
                return
            end
            if event=="UNIT_PET" then
                if not H:Safe(unit) or unit~="player" then return end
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
                for u,f in pairs(self.frames) do
                    if f.groupKind and f.unitEnabled then self:RefreshUnit(u,event) end
                end
                return
            end
            if event=="PLAYER_FOCUS_CHANGED" then self:RefreshUnit("focus"); return end
            if event:sub(1,5)=="UNIT_" then
                local f=H:Safe(unit) and self.frames[unit]
                if f and f.unitEnabled then self:RefreshUnit(unit,event) end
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
    for _,entry in ipairs({{"autoRaidSize","autoRaidSize",FS:Tr("UF_RAID_SIZE")},{"dispel","dispelMarkers",FS:Tr("QOL_DISPEL")},{"pet","showPet","Pet"},{"targettarget","showTargetTarget",FS.L.M_UNITFRAMES_TARGET_OF_TARGET},{"focus","showFocus","Focus"},{"party","showParty","Party"},{"raid","showRaid","Raid"}}) do f[entry[1]]:SetText(entry[3]..": "..(FS.db.unitFrames[entry[2]] and FS.L.WORD_ON or FS.L.WORD_OFF)) end
end
