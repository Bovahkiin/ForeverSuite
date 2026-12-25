local _,FS=...
local T=FS.Tools
local B=T:Module("Buffs","buffs",FS.L.M_BUFFS_BUFFS,FS.L.M_BUFFS_SEE_BUFFS_DEBUFFS_AND_WEAPON_ENCHANTS,{reminders={},showReminder=true,showBuffs=true,showDebuffs=true,showEnchants=true,showDuration=true,hideReminderCombat=false,reminderWidth=260},{"UNIT_AURA","PLAYER_EQUIPMENT_CHANGED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_DISABLED"})
B.options={{key="showReminder",label=FS.L.M_BUFFS_SHOW_MISSING_BUFF_REMINDERS},{key="showBuffs",label=FS.L.M_BUFFS_SHOW_BUFFS_IN_OVERVIEW},{key="showDebuffs",label=FS.L.M_BUFFS_SHOW_DEBUFFS_IN_OVERVIEW},{key="showEnchants",label=FS.L.M_BUFFS_SHOW_WEAPON_ENCHANTS},{key="showDuration",label=FS.L.M_BUFFS_SHOW_REMAINING_DURATION},{key="hideReminderCombat",label=FS.L.M_BUFFS_HIDE_REMINDER_DURING_COMBAT},{key="reminderWidth",label=FS.L.M_BUFFS_REMINDER_WIDTH,values={260,360,480},help=FS.L.M_BUFFS_SETS_THE_WIDTH_OF_THE_MISSING}}
FS.defaults.buffs.reminderGroup="Always"
B.options[#B.options+1]={key="reminderGroup",label=FS.L.M_BUFFS_SHOW_REMINDERS_IN,values={"Always","Group","Raid"},
    help=FS.L.M_BUFFS_GROUP_INCLUDES_PARTIES_AND_RAIDS_THIS}
local auraFilters={"HELPFUL","HARMFUL"}
function B:Aura(unit,index,filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then return T:Call(C_UnitAuras.GetAuraDataByIndex,unit,index,filter) end
    local fn=filter=="HARMFUL" and UnitDebuff or UnitBuff
    local name,icon,count,kind,duration,expiration,source,_,_,spellID=T:Call(fn,unit,index)
    if name then return {name=name,icon=icon,applications=count,duration=duration,expirationTime=expiration,spellId=spellID} end
end
function B:ScanAuras(rows,reminders)
    local present={}
    local needed=0
    if not rows and reminders then for _ in pairs(reminders) do needed=needed+1 end end
    local data=self:Data()
    local now=rows and GetTime()
    for _,filter in ipairs(auraFilters) do
        local show=rows and (filter=="HELPFUL" and data.showBuffs or filter=="HARMFUL" and data.showDebuffs)
        if show or reminders then
            for i=1,40 do
                local aura=self:Aura("player",i,filter); if not aura then break end
                if type(aura)=="table" and T:Text(aura.name)~="" then
                    if reminders and T:Number(aura.spellId) and reminders[aura.spellId] and not present[aura.spellId] then
                        present[aura.spellId]=true
                        if not rows then
                            needed=needed-1
                            if needed==0 then return present end
                        end
                    end
                    if show then
                        local remaining=data.showDuration and T:Number(aura.expirationTime) and aura.expirationTime>0
                            and math.max(0,math.ceil(aura.expirationTime-now))
                        rows[#rows+1]={text=(filter=="HARMFUL" and FS.L.M_BUFFS_DEBUFF or FS.L.M_BUFFS_BUFF)..aura.name..(remaining and " - "..remaining.."s" or "")}
                    end
                end
            end
        end
    end
    return present
end
function B:MissingReminders(reminders,present,rows)
    local missing={}
    for id in pairs(reminders) do
        if T:Number(id) and not present[id] then
            local name=T:Text(T:Call(C_Spell and C_Spell.GetSpellName,id))
            if name=="" then name=T:Text(T:Call(GetSpellInfo,id)) end
            if name=="" then name=FS.L.M_BUFFS_SPELL..id end
            missing[#missing+1]=name
            if rows then rows[#rows+1]={id=id,text=FS.L.M_BUFFS_MISSING..name} end
        end
    end
    return missing
end
function B:Build()
    self.rows={}
    local data=self:Data()
    local present=self:ScanAuras(self.rows,next(data.reminders) and data.reminders)
    if data.showEnchants then
        local main,mainTime,_,_,off,offTime=T:Call(GetWeaponEnchantInfo)
        self.rows[#self.rows+1]={text=FS.L.M_BUFFS_MAIN_HAND_ENCHANT..(main and (data.showDuration and T:Number(mainTime) and (math.ceil(mainTime/1000)..FS.L.M_BUFFS_S_REMAINING) or FS.L.WORD_ACTIVE) or FS.L.WORD_NONE)}
        self.rows[#self.rows+1]={text=FS.L.M_BUFFS_OFF_HAND_ENCHANT..(off and (data.showDuration and T:Number(offTime) and (math.ceil(offTime/1000)..FS.L.M_BUFFS_S_REMAINING) or FS.L.WORD_ACTIVE) or FS.L.WORD_NONE)}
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
    local data=self:Data()
    if not data.showReminder or (data.hideReminderCombat and InCombatLockdown()) or not next(data.reminders)
        or not self.reminderInScope then
        if self.reminder then self.reminder:Hide() end
        return
    end
    local missing=self:MissingReminders(data.reminders,self:ScanAuras(nil,data.reminders))
    if #missing==0 then
        if self.reminder then self.reminder:Hide() end
        return
    end
    if not self.reminder then
        local f=CreateFrame("Frame","ForeverSuiteBuffReminder",UIParent,"BackdropTemplate"); self.reminder=f; FS.HUD:Skin(f); f:SetSize(260,54); f:SetPoint("TOP",0,-100); f:EnableMouse(false)
        f.text=FS.HUD:Label(f,"",8,-10,244); f.text:SetHeight(40); FS.Layout:Register("BuffReminder",f,FS.L.M_BUFFS_BUFF_REMINDERS)
    end
    local f=self.reminder
    f.text:SetText(FS.L.M_BUFFS_MISSING_BUFF..table.concat(missing,", "))
    f:SetWidth(data.reminderWidth)
    f:SetHeight(FS.HUD:TextHeight(f.text,data.reminderWidth-16,4)+20)
    f:Show()
end
function B:Event(event,unit)
    if event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        local active=inScope(self:Data().reminderGroup)
        if event=="GROUP_ROSTER_UPDATE" and self.reminderInScope==active then return end
        self.reminderInScope=active
    end
    if event=="UNIT_AURA" and T:Text(unit)~="player" then return end
    if event~="PLAYER_EQUIPMENT_CHANGED" then self:UpdateReminder() end
end
function B:RefreshOnEvent(event,unit)
    return event~="GROUP_ROSTER_UPDATE" and (event~="UNIT_AURA" or T:Text(unit)=="player")
end
function B:Apply()
    local mode=self:Data().reminderGroup
    if self.events then
        if mode=="Always" then self.events:UnregisterEvent("GROUP_ROSTER_UPDATE")
        else FS:RegisterClientEvent(self.events,"GROUP_ROSTER_UPDATE") end
    end
    self.reminderInScope=inScope(mode)
    self:UpdateReminder()
end
local base=B.SettingsChanged
function B:SettingsChanged() base(self); if self.reminder and not FS:IsModuleEnabled(self.name) then self.reminder:Hide() end end
B.actions={{label=FS.L.M_BUFFS_REMIND,run=function(self,text) local id=tonumber(text); if T:Number(id) and id>0 and id==math.floor(id) then self:Data().reminders[id]=true; self:UpdateReminder() end end},{label=FS.L.M_BUFFS_REMOVE,run=function(self) if self.selected and self.selected.id then self:Data().reminders[self.selected.id]=nil; self:UpdateReminder() end end}}
