local _,FS=...
local T=FS.Tools
local B=T:Module("Buffs","buffs",FS.L.M_BUFFS_BUFFS,FS.L.M_BUFFS_SEE_BUFFS_DEBUFFS_AND_WEAPON_ENCHANTS,{reminders={},showReminder=true,showBuffs=true,showDebuffs=true,showEnchants=true,showDuration=true,hideReminderCombat=false,reminderWidth=260},{"UNIT_AURA","PLAYER_EQUIPMENT_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED","GROUP_ROSTER_UPDATE"})
B.options={{key="showReminder",label=FS.L.M_BUFFS_SHOW_MISSING_BUFF_REMINDERS},{key="showBuffs",label=FS.L.M_BUFFS_SHOW_BUFFS_IN_OVERVIEW},{key="showDebuffs",label=FS.L.M_BUFFS_SHOW_DEBUFFS_IN_OVERVIEW},{key="showEnchants",label=FS.L.M_BUFFS_SHOW_WEAPON_ENCHANTS},{key="showDuration",label=FS.L.M_BUFFS_SHOW_REMAINING_DURATION},{key="hideReminderCombat",label=FS.L.M_BUFFS_HIDE_REMINDER_DURING_COMBAT},{key="reminderWidth",label=FS.L.M_BUFFS_REMINDER_WIDTH,values={260,360,480},help=FS.L.M_BUFFS_SETS_THE_WIDTH_OF_THE_MISSING}}
FS.defaults.buffs.reminderGroup="Always"
FS.defaults.buffs.styleAuras=true
B.options[#B.options+1]={key="styleAuras",label="Style player buffs and debuffs",
    help="Use the Control Center style on your existing aura buttons. Keep the game’s placement, duration settings, tooltips and right-click actions."}
B.options[#B.options+1]={key="reminderGroup",label=FS.L.M_BUFFS_SHOW_REMINDERS_IN,values={"Always","Group","Raid"},
    help=FS.L.M_BUFFS_GROUP_INCLUDES_PARTIES_AND_RAIDS_THIS}
local auraFilters={"HELPFUL","HARMFUL"}
function B:Aura(unit,index,filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then return T:Call(C_UnitAuras.GetAuraDataByIndex,unit,index,filter) end
    local fn=filter=="HARMFUL" and UnitDebuff or filter=="HELPFUL" and UnitBuff
    local name,icon,count,kind,duration,expiration,source,_,_,spellID=T:Call(fn,unit,index)
    if name then return {name=name,icon=icon,applications=count,duration=duration,expirationTime=expiration,spellId=spellID} end
end
function B:ScanAuras(rows,reminders)
    if C_Secrets and C_Secrets.ShouldAurasBeSecret and T:Call(C_Secrets.ShouldAurasBeSecret)~=false then return nil end
    local present={}
    local restricted=false
    local needed=0
    if not rows and reminders then for _ in pairs(reminders) do needed=needed+1 end end
    local data=self:Data()
    local now=rows and GetTime()
    for _,filter in ipairs(auraFilters) do
        local show=rows and (filter=="HELPFUL" and data.showBuffs or filter=="HARMFUL" and data.showDebuffs)
        local check=filter=="HELPFUL" and reminders
        if show or check then
            for i=1,40 do
                local aura=self:Aura("player",i,filter); if not aura then break end
                if type(aura)=="table" then
                    if check and not FS.HUD:Safe(aura.spellId) then
                        restricted=true
                    elseif check and T:Number(aura.spellId) and reminders[aura.spellId] and not present[aura.spellId] then
                        present[aura.spellId]=true
                        if not rows then
                            needed=needed-1
                            if needed==0 then return present end
                        end
                    end
                    if show and T:Text(aura.name)~="" then
                        local remaining=data.showDuration and T:Number(aura.expirationTime) and aura.expirationTime>0
                            and math.max(0,math.ceil(aura.expirationTime-now))
                        local count=T:Number(aura.applications) and aura.applications>1 and aura.applications
                        local name=aura.name..(count and "  ×"..count or "")
                        local detail=remaining and remaining.."s" or nil
                        rows[#rows+1]={kind=filter,icon=FS.HUD:SpellTexture(aura.spellId,aura.icon,134400),caption=name,detail=detail,
                            text=(filter=="HARMFUL" and FS.L.M_BUFFS_DEBUFF or FS.L.M_BUFFS_BUFF)..name..(detail and " - "..detail or "")}
                    end
                end
            end
        end
    end
    -- Unknown IDs cannot establish that a requested buff is missing.
    if not restricted then return present end
end
function B:MissingReminders(reminders,present,rows)
    local missing={}
    local first
    if not present then return missing end
    for id in pairs(reminders) do
        if T:Number(id) and not present[id] then
            local name=T:Text(T:Call(C_Spell and C_Spell.GetSpellName,id))
            if name=="" then name=T:Text(T:Call(GetSpellInfo,id)) end
            if name=="" then name=FS.L.M_BUFFS_SPELL..id end
            missing[#missing+1]=name
            first=first or id
            if rows then rows[#rows+1]={id=id,kind="REMINDER",caption=name,icon=FS.HUD:SpellTexture(id,nil,134400),text=FS.L.M_BUFFS_MISSING..name} end
        end
    end
    return missing,first
end
local function weaponIcon(slot)
    local icon=T:Call(_G.GetInventoryItemTexture,"player",slot)
    if T:Number(icon) and icon>0 or T:Text(icon)~="" then return icon end
    return FS.modules.Character:EmptySlotIcon(slot)
end
function B:Build()
    self.rows={}
    local data=self:Data()
    local present=self:ScanAuras(self.rows,next(data.reminders) and data.reminders)
    if data.showEnchants then
        local main,mainTime,_,_,off,offTime=T:Call(GetWeaponEnchantInfo)
        self.rows[#self.rows+1]={kind="ENCHANT",icon=weaponIcon(16),text=FS.L.M_BUFFS_MAIN_HAND_ENCHANT..(main and (data.showDuration and T:Number(mainTime) and (math.ceil(mainTime/1000)..FS.L.M_BUFFS_S_REMAINING) or FS.L.WORD_ACTIVE) or FS.L.WORD_NONE)}
        self.rows[#self.rows+1]={kind="ENCHANT",icon=weaponIcon(17),text=FS.L.M_BUFFS_OFF_HAND_ENCHANT..(off and (data.showDuration and T:Number(offTime) and (math.ceil(offTime/1000)..FS.L.M_BUFFS_S_REMAINING) or FS.L.WORD_ACTIVE) or FS.L.WORD_NONE)}
    end
    self:MissingReminders(data.reminders,present,self.rows)
    self.status=FS.L.M_BUFFS_ENTER_A_BUFF_SPELL_ID_AND
end
local function inScope(mode)
    if mode=="Raid" then return not not T:Call(IsInRaid) end
    if mode=="Group" then return not not (T:Call(IsInGroup) or T:Call(IsInRaid)) end
    return true
end
function B:UpdateReminder()
    self.reminderQueued=nil
    local data=self:Data()
    if not FS:IsModuleEnabled(self.name) or not data.showReminder or (data.hideReminderCombat and InCombatLockdown()) or not next(data.reminders)
        or not self.reminderInScope then
        if self.reminder then self.reminder:Hide() end
        return
    end
    local missing,first=self:MissingReminders(data.reminders,self:ScanAuras(nil,data.reminders))
    if #missing==0 then
        if self.reminder then self.reminder:Hide() end
        return
    end
    if not self.reminder then
        local f=self:CreateReminderCard()
        FS.Layout:Register("BuffReminder",f,FS.L.M_BUFFS_BUFF_REMINDERS)
    end
    local f=self.reminder
    self:FillReminderCard(f,table.concat(missing,", "),data.reminderWidth,first)
    f:Show()
end
function B:WantsEvent(event,shown)
    local d=self:Data()
    local reminders=d.showReminder and next(d.reminders)~=nil
    if event=="GROUP_ROSTER_UPDATE" then return reminders and d.reminderGroup~="Always" end
    if event=="PLAYER_REGEN_DISABLED" then return reminders and d.hideReminderCombat end
    if event=="PLAYER_EQUIPMENT_CHANGED" then return d.styleAuras or (shown and d.showEnchants) end
    return shown or d.styleAuras or reminders
end
local function flushReminder()
    if not B.reminderQueued then return end
    B.reminderQueued=nil
    if FS:IsModuleEnabled(B.name) then B:UpdateReminder() end
end
function B:Event(event,unit)
    if event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        local active=inScope(self:Data().reminderGroup)
        if event=="GROUP_ROSTER_UPDATE" and self.reminderInScope==active then return end
        self.reminderInScope=active
    end
    if event=="UNIT_AURA" and T:Text(unit)~="player" then return end
    if event=="UNIT_AURA" or event=="PLAYER_EQUIPMENT_CHANGED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        self:QueueAuraSkin(event)
    end
    if event=="UNIT_AURA" then
        -- Group buffs can arrive together before a pull as well as during it.
        local data=self:Data()
        local combat=InCombatLockdown()
        if not self.reminderQueued and self.reminderInScope and data.showReminder and not (combat and data.hideReminderCombat) and next(data.reminders) then
            self.reminderQueued=true
            C_Timer.After(combat and .1 or 0,flushReminder)
        end
    elseif event~="PLAYER_EQUIPMENT_CHANGED" then self:UpdateReminder() end
end
function B:RefreshOnEvent(event,unit)
    return event~="GROUP_ROSTER_UPDATE" and (event~="UNIT_AURA" or T:Text(unit)=="player")
end
function B:Apply()
    local mode=self:Data().reminderGroup
    self.reminderInScope=inScope(mode)
    self:RefreshHUDTheme(FS.Themes:Palette())
    self:UpdateReminder()
end
local base=B.SettingsChanged
function B:SettingsChanged()
    base(self)
    if not FS:IsModuleEnabled(self.name) then
        self.reminderQueued=nil
        if self.reminder then self.reminder:Hide() end
        if not InCombatLockdown() then self:RestoreAuraSkins() end
    end
end
local function editReminder(self,id,active)
    if not T:Number(id) or id<=0 or id~=math.floor(id) then return end
    self:Data().reminders[id]=active
    self.reminderInScope=inScope(self:Data().reminderGroup)
    self:SyncLifecycle()
    self:UpdateReminder()
end
B.actions={
    {label=FS.L.M_BUFFS_REMIND,run=function(self,text) editReminder(self,tonumber(text),true) end},
    {label=FS.L.M_BUFFS_REMOVE,run=function(self) editReminder(self,self.selected and self.selected.id,nil) end},
}
