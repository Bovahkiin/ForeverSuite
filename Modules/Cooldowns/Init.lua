local _,FS=...
local T=FS.Tools
local C=T:Module("Cooldowns","cooldowns",FS.L.M_COOLDOWNS_COOLDOWNS,FS.L.M_COOLDOWNS_TRACK_YOUR_SPELLS_AND_GROUP_INTERRUPTS,{spells={},showReady=true,showCharges=true,groupFilter="All",sort="Group",knownOnly=false},{"SPELL_UPDATE_COOLDOWN","SPELL_UPDATE_CHARGES","SPELLS_CHANGED","SPELL_UPDATE_USABLE","PLAYER_ENTERING_WORLD"})
C.options={{key="showReady",label=FS.L.M_COOLDOWNS_SHOW_READY_SPELLS},{key="showCharges",label=FS.L.M_COOLDOWNS_SHOW_SPELL_CHARGES},{key="groupFilter",label=FS.L.M_COOLDOWNS_SPELL_GROUP,values={"All","General","Interrupt","Defensive"}},{key="sort",label=FS.L.M_COOLDOWNS_SORT_SPELLS,values={"Group","Name","Remaining"}},{key="knownOnly",label=FS.L.M_COOLDOWNS_ONLY_SHOW_LEARNED_SPELLS}}
C.defaultsByClass={WARRIOR={{6552,"Interrupt"},{871,"Defensive"},{2565,"Defensive"}},PALADIN={{642,"Defensive"},{1022,"Defensive"}},HUNTER={{19263,"Defensive"}},ROGUE={{1766,"Interrupt"},{5277,"Defensive"},{1856,"Defensive"}},PRIEST={{17,"Defensive"},{586,"Defensive"}},SHAMAN={{8042,"Interrupt"}},MAGE={{2139,"Interrupt"},{45438,"Defensive"}},WARLOCK={{19647,"Interrupt"}},DRUID={{22812,"Defensive"},{5211,"Interrupt"}}}
function C:Build()
    self.rows={}
    local data,now=self:Data(),GetTime()
    for id,category in pairs(data.spells) do
        if T:Number(id) and type(category)=="string" and (data.groupFilter=="All" or data.groupFilter==category) then
            local known=not data.knownOnly or T:Call(IsSpellKnown,id) or T:Call(IsPlayerSpell,id)
                or T:Call(C_SpellBook and C_SpellBook.IsSpellKnown,id,Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player)
            if known then
                local cooldown=T:Call(C_Spell and C_Spell.GetSpellCooldown,id)
                local start,duration
                if type(cooldown)=="table" then start,duration=cooldown.startTime,cooldown.duration else start,duration=T:Call(GetSpellCooldown,id) end
                local remaining=T:Number(start) and T:Number(duration) and math.max(0,start+duration-now) or nil
                if remaining==nil or remaining>0 or data.showReady then
                    local name=T:Text(T:Call(C_Spell and C_Spell.GetSpellName,id))
                    if name=="" then name=T:Text(T:Call(GetSpellInfo,id)) end
                    if name=="" then name=FS.L.M_COOLDOWNS_SPELL..id end
                    local charge=data.showCharges and T:Call(C_Spell and C_Spell.GetSpellCharges,id)
                    local status=remaining and (remaining>0 and math.ceil(remaining).."s" or FS.L.WORD_READY) or FS.L.M_COOLDOWNS_COOLDOWN_UNAVAILABLE
                    if type(charge)=="table" and T:Number(charge.currentCharges) and T:Number(charge.maxCharges) then status=status.." | "..charge.currentCharges.."/"..charge.maxCharges..FS.L.M_COOLDOWNS_CHARGES end
                    self.rows[#self.rows+1]={id=id,name=name,remaining=remaining or math.huge,text="["..category.."] "..name.." - "..status}
                end
            end
        end
    end
    if #data.pins>0 then
        for _,row in ipairs(self.rows) do
            for _,id in ipairs(data.pins) do if id==row.id then row.text="["..FS:Tr("CD_PIN").."] "..row.text; break end end
        end
    end
    table.sort(self.rows,function(a,b)
        if data.sort=="Remaining" and a.remaining~=b.remaining then return a.remaining<b.remaining end
        if data.sort=="Name" or data.sort=="Remaining" then return a.name<b.name end
        return a.text<b.text
    end)
    self.status=FS.L.M_COOLDOWNS_OWN_SPELL_COOLDOWNS_ONLY_SELECT_A
end
function C:RefreshOnEvent(event)
    -- Only the interrupt indicator needs resource availability changes.
    return event~="SPELL_UPDATE_USABLE"
end
function C:Event(event)
    local d=self:Data()
    if d.interruptReady then self:RefreshInterrupt() end
    if d.strip and event~="SPELL_UPDATE_USABLE" then self:RefreshStrip() end
    if event~="PLAYER_ENTERING_WORLD" or d.seeded then return end
    local _,class=T:Call(UnitClass,"player")
    for _,entry in ipairs(self.defaultsByClass[class] or {}) do
        local known=T:Call(IsSpellKnown,entry[1]) or T:Call(IsPlayerSpell,entry[1]) or T:Call(C_SpellBook and C_SpellBook.IsSpellKnown,entry[1],Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player)
        if known then self:Data().spells[entry[1]]=entry[2] end
    end
    self:Data().seeded=true
end
C.actions={{label=FS.L.M_COOLDOWNS_TRACK,run=function(self,text) local id=tonumber(text); if T:Number(id) and id>0 and id==math.floor(id) then self:Data().spells[id]="General" end end},{label=FS.L.M_COOLDOWNS_GROUP,run=function(self) local row=self.selected; if row then local nextGroup={General="Interrupt",Interrupt="Defensive",Defensive="General"}; self:Data().spells[row.id]=nextGroup[self:Data().spells[row.id]] or "General" end end},{label=FS.L.M_COOLDOWNS_REMOVE,run=function(self) if self.selected then self:Data().spells[self.selected.id]=nil end end}}
