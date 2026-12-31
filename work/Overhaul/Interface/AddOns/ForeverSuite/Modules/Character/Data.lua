local _,FS=...
local C,H,T=FS.modules.Character,FS.HUD,FS.Tools
local ink={.943,.94,.997}
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local symbols={Health="Heart",Power="Sparkles",Strength="Hammer",Agility="Activity",Stamina="Heart",Intellect="Book",Spirit="Moon",Armor="Shield",Dodge="Arrow",Parry="Sword",Block="Shield",Family="Users",Name="User",Level="Star",Experience="Chart",Damage="Sword",Happiness="Heart"}
C.slotLabels={[0]="Ammo",[1]="Head",[2]="Neck",[3]="Shoulders",[4]="Shirt",[5]="Chest",[6]="Waist",[7]="Legs",[8]="Feet",[9]="Wrists",[10]="Hands",[11]=FS.L.M_CHARACTER_RING_1,[12]=FS.L.M_CHARACTER_RING_2,[13]=FS.L.M_CHARACTER_TRINKET_1,[14]=FS.L.M_CHARACTER_TRINKET_2,[15]="Back",[16]=FS.L.M_CHARACTER_MAIN_HAND_2,[17]=FS.L.M_CHARACTER_OFF_HAND,[18]="Ranged",[19]="Tabard"}
C.slotNames={[0]="AmmoSlot",[1]="HeadSlot",[2]="NeckSlot",[3]="ShoulderSlot",[4]="ShirtSlot",[5]="ChestSlot",[6]="WaistSlot",[7]="LegsSlot",[8]="FeetSlot",[9]="WristSlot",[10]="HandsSlot",[11]="Finger0Slot",[12]="Finger1Slot",[13]="Trinket0Slot",[14]="Trinket1Slot",[15]="BackSlot",[16]="MainHandSlot",[17]="SecondaryHandSlot",[18]="RangedSlot",[19]="TabardSlot"}
function C:EmptySlotIcon(slot)
    local api=C_PaperDollInfo and C_PaperDollInfo.GetInventorySlotInfo or GetInventorySlotInfo
    if api then
        local ok,_,texture=pcall(api,self.slotNames[slot])
        if ok and texture then return texture end
    end
    local kind=({[0]="Ammo",[11]="Finger",[12]="Finger",[13]="Trinket",[14]="Trinket"})[slot] or (self.slotNames[slot] or "HeadSlot"):gsub("Slot$","")
    return "Interface\\PaperDoll\\UI-PaperDoll-Slot-"..kind
end
local attributes={"Strength","Agility","Stamina","Intellect","Spirit"}
local schools={"Holy","Fire","Nature","Frost","Shadow","Arcane"}
local lower=_G.strlower or string.lower
local function number(n)
    if T:Number(n) then return n end
end
local function add(out,name,amount,symbol,details)
    if T:Number(amount) then amount=string.format("%.0f",amount) end
    if T:Text(amount)=="" then return end
    out[#out+1]={name=name,amount=amount,symbol=symbol,text=details or name..":  "..amount}
end
local function percent(n)
    if T:Number(n) then return string.format("%.1f%%",n) end
end
local function modified(api)
    local base,bonus,penalty=T:Call(api,"player")
    if T:Number(base) then return base+(number(bonus) or 0)+(number(penalty) or 0) end
end
local function weapon(out,name,low,high,speed)
    if not T:Number(low) or not T:Number(high) or high<=0 or low>high then return end
    add(out,name,math.max(1,math.floor(low)).." - "..math.ceil(high),"Sword")
    if T:Number(speed) and speed>0 then
        add(out,name.." speed",string.format("%.2fs",speed),"Activity")
        add(out,name.." DPS",string.format("%.1f",(low+high)/(2*speed)),"Chart")
    end
end
local function weaponStats(out)
    local main,off,ranged=T:Call(_G.UnitAttackSpeed,"player")
    local low,high,offLow,offHigh=T:Call(UnitDamage,"player")
    weapon(out,FS.L.M_CHARACTER_MAIN_HAND_2,low,high,main)
    if number(off) and off>0 then weapon(out,FS.L.M_CHARACTER_OFF_HAND,offLow,offHigh,off) end
    add(out,"Attack power",modified(_G.UnitAttackPower),"Hammer")
    add(out,FS.L.M_CHARACTER_MELEE_CRITICAL,percent(T:Call(GetCritChance)),"Target")
    add(out,"Melee hit bonus",percent(T:Call(_G.GetHitModifier)),"Target")
    local speed,rLow,rHigh=T:Call(_G.UnitRangedDamage,"player")
    if number(rHigh) and rHigh>0 and T:Call(_G.IsRangedWeapon)~=false then
        weapon(out,"Ranged",rLow,rHigh,number(ranged) or speed)
        add(out,"Ranged power",modified(_G.UnitRangedAttackPower),"Arrow")
        add(out,FS.L.M_CHARACTER_RANGED_CRITICAL,percent(T:Call(GetRangedCritChance)),"Target")
    end
end
local function spellStats(out)
    local mana=number(T:Call(UnitPowerMax,"player",0))
    if mana==0 then return end
    add(out,"Bonus healing",T:Call(_G.GetSpellBonusHealing),"Heart")
    add(out,"Spell hit bonus",percent(T:Call(_G.GetSpellHitModifier)),"Target")
    local pen=number(T:Call(_G.GetSpellPenetration))
    if pen and pen~=0 then add(out,"Spell penetration",pen,"Sparkles") end
    local idle,casting=T:Call(_G.GetManaRegen)
    if number(idle) then add(out,"Mana / 5s",math.floor(idle*5),"Moon") end
    if number(casting) then add(out,"Casting / 5s",math.floor(casting*5),"Moon") end
    for i,school in ipairs(schools) do
        -- Spell schools start at 2 (Holy), unlike the zero-based damage classes.
        local bonus=number(T:Call(_G.GetSpellBonusDamage,i+1))
        local crit=percent(T:Call(_G.GetSpellCritChance,i+1))
        if bonus and crit then
            local damage=string.format("%+.0f",bonus)
            add(out,school.." spell",damage.." / "..crit,"Sparkles",school.." damage bonus:  "..damage.."\nCritical chance:  "..crit)
        elseif bonus then add(out,school.." bonus",bonus,"Sparkles")
        elseif crit then add(out,school.." critical",crit,"Sparkles") end
    end
end
function C:Stats()
    local out={}
    add(out,"Health",T:Call(UnitHealthMax,"player"))
    add(out,"Power",T:Call(UnitPowerMax,"player"))
    for i,name in ipairs(attributes) do
        local base,effective=T:Call(UnitStat,"player",i)
        add(out,name,number(effective) or base)
    end
    local base,armor=T:Call(UnitArmor,"player")
    add(out,"Armor",number(armor) or base)
    add(out,"Defense",modified(_G.UnitDefenseSkill),"Shield")
    add(out,"Dodge",percent(T:Call(GetDodgeChance)))
    add(out,"Parry",percent(T:Call(GetParryChance)))
    add(out,"Block",percent(T:Call(GetBlockChance)))
    local block=number(T:Call(_G.GetShieldBlock))
    if block and block>0 then add(out,"Block value",block,"Shield") end
    weaponStats(out)
    spellStats(out)
    for i=2,#schools do
        local _,_,effective=T:Call(_G.UnitResistance,"player",i)
        add(out,schools[i].." resist",effective,"Shield")
    end
    return out
end
function C:Titles(search)
    local query=lower(T:Text(search):match("^%s*(.-)%s*$"))
    local player=T:Text(T:Call(UnitName,"player"))
    local out={}
    local function matches(name) return query=="" or lower(name):find(query,1,true) end
    local count=number(T:Call(GetNumTitles)) or 0
    for i=1,count do
        if T:Call(IsTitleKnown,i) then
            local name,playerTitle=T:Call(GetTitleName,i)
            if playerTitle~=false and T:Text(name)~="" then
                name=name:gsub("%%s",player):match("^%s*(.-)%s*$")
                if name~="" and matches(name) then out[#out+1]={text=name,id=i} end
            end
        end
    end
    table.sort(out,function(a,b) return a.text<b.text end)
    if matches(FS.L.M_CHARACTER_NO_TITLE) then table.insert(out,1,{text=FS.L.M_CHARACTER_NO_TITLE,id=-1}) end
    return out
end
function C:EquipmentSets()
    local api=C_EquipmentSet; local out={}
    local ids=api and T:Call(api.GetEquipmentSetIDs)
    if type(ids)~="table" then return out end
    for _,id in ipairs(ids) do
        if T:Number(id) then
            local name,icon,_,equipped=T:Call(api.GetEquipmentSetInfo,id)
            if T:Text(name)~="" then out[#out+1]={text=name..(equipped and FS.L.M_CHARACTER_EQUIPPED or ""),name=name,id=id,icon=icon} end
        end
    end
    return out
end
function C:CreateSet()
    if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_SAVE_EQUIPMENT); return end
    local api=C_EquipmentSet; local name=self.setName:GetText():match("^%s*(.-)%s*$")
    if name=="" then self.sideHeading:SetText(FS.L.M_CHARACTER_ENTER_A_NAME_FOR_YOUR_NEW); return end
    if not api or not api.CreateEquipmentSet then self.sideHeading:SetText(FS.L.M_CHARACTER_EQUIPMENT_SETS_ARE_UNAVAILABLE); return end
    local sets=self:EquipmentSets()
    for _,entry in ipairs(sets) do if lower(entry.name)==lower(name) then self.sideHeading:SetText(FS.L.M_CHARACTER_THAT_NAME_ALREADY_EXISTS_CHOOSE_ANOTHER); return end end
    local limit=number(_G.MAX_EQUIPMENT_SETS_PER_PLAYER)
    if limit and #sets>=limit then self.sideHeading:SetText("Equipment set limit reached."); return end
    if api.ClearIgnoredSlotsForSave then api.ClearIgnoredSlotsForSave() end
    local ok,result=pcall(api.CreateEquipmentSet,name,134400)
    if not ok or result==false then self.sideHeading:SetText("Equipment set could not be saved."); return end
    self.confirmAction=nil; self.setName:SetText(""); self:RefreshCharacter()
end
function C:DeleteSet()
    if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_CHANGE_EQUIPMENT_SETS); return end
    if not self.selectedSet or not C_EquipmentSet or not C_EquipmentSet.DeleteEquipmentSet then return end
    local name=T:Text(T:Call(C_EquipmentSet.GetEquipmentSetInfo,self.selectedSet))
    if name=="" or name~=self.selectedSetName then self.confirmAction=nil; self.selectedSet=nil; self:RefreshCharacter(); return end
    if self.confirmAction~=self.selectedSet then self.confirmAction=self.selectedSet; self.delete:SetText("Confirm"); return end
    C_EquipmentSet.DeleteEquipmentSet(self.selectedSet); self.selectedSet=nil; self.confirmAction=nil; self:RefreshCharacter()
end
-- Buffs can change several combat stats in a single frame. Keep the existing
-- page intact when only its numbers changed and skip unrelated side panels.
local statEvents={UNIT_STATS=true,UNIT_RESISTANCES=true,UNIT_MAXHEALTH=true,UNIT_MAXPOWER=true,
    COMBAT_RATING_UPDATE=true,UNIT_ATTACK_POWER=true,UNIT_DAMAGE=true,UNIT_ATTACK_SPEED=true,
    UNIT_RANGEDDAMAGE=true,UNIT_RANGED_ATTACK_POWER=true,UNIT_DEFENSE=true,PLAYER_DAMAGE_DONE_MODS=true,SPELL_POWER_CHANGED=true}
local function updateAmounts(self,entries)
    if self.statCount~=#entries or not self.rowsPerPage then return false end
    local offset=(self.listPage-1)*self.rowsPerPage
    for i=1,self.rowsPerPage do
        local b,row=self.rows[i],entries[offset+i]
        if not row then break end
        if b.fsMode~=1 or not b.fsEntry or row.name~=b.fsEntry.name then return false end
        if row.amount~=b.fsEntry.amount then b.number:SetText(row.amount) end
        b.fsEntry=row
    end
    return true
end
function C:RefreshCharacter(event)
    if not self.root or not self.root:IsShown() then return end
    local stats
    if self.page==1 and statEvents[event] then
        if self.sideMode==2 or self.sideMode==3 then return end
        if self.sideMode==1 then
            stats=self:Stats()
            if updateAmounts(self,stats) then return end
        end
    end
    local player=T:Text(T:Call(UnitName,"player"))
    self.root.title:SetText(player~="" and player or "Character")
    local level=number(T:Call(UnitLevel,"player")); local class=T:Text(T:Call(UnitClass,"player"))
    self.root.level:SetText((level and FS.L.M_CHARACTER_LEVEL..tostring(level).."  " or "")..class)
    if self.page~=1 then
        if self.root.rank then self:RefreshReadouts() end
        self:LayoutText(); return
    end
    self:RefreshPetView()
    if not event or event=="PLAYER_EQUIPMENT_CHANGED" or event=="UNIT_INVENTORY_CHANGED" or event=="UPDATE_INVENTORY_DURABILITY" then
        self:RefreshSockets(); self:RefreshCooldowns()
    end
    local mode=self.sideMode or 1
    self.viewLabel:SetText(mode==4 and "Pet" or "Character")
    self.viewLabel:SetTextColor(unpack(FS.Themes:Palette().secondary))
    if event=="UNIT_HEALTH" or event=="UNIT_POWER_UPDATE" or event=="UNIT_PET_EXPERIENCE" then
        if mode~=4 then return end
        local pet=self:PetStats()
        for i,b in ipairs(self.rows) do
            local row=pet[(self.listPage-1)*self.rowsPerPage+i]
            if row and b.fsEntry and row.name==b.fsEntry.name then
                b.number:SetText(row.amount or ""); b.fsEntry=row
            end
        end
        return
    end
    local entries=mode==1 and (stats or self:Stats()) or mode==2 and self:EquipmentSets() or mode==4 and self:PetStats() or self:Titles(self.titleSearch and self.titleSearch:GetText())
    self.statCount=mode==1 and #entries or nil
    local title=mode==3 and number(T:Call(GetCurrentTitle))
    if mode==3 and (not title or title<1) then title=-1 end

    self.sideHeading:SetText(mode==1 and FS.L.M_CHARACTER_CHARACTER_STATS or mode==2 and (#entries==0 and FS.L.M_CHARACTER_NO_SAVED_EQUIPMENT_SETS_YET or FS.L.M_CHARACTER_SELECT_A_SET_THEN_EQUIP_SET) or mode==4 and FS.L.M_CHARACTER_PET_DETAILS or FS.L.M_CHARACTER_CHOOSE_YOUR_CHARACTER_TITLE)
    if mode==3 and #entries==0 then self.sideHeading:SetText("No matching titles.") end
    self:LayoutText()
    local perPage=self.rowsPerPage or 9
    local pages=math.max(1,math.ceil(#entries/perPage)); self.listPage=math.min(pages,self.listPage or 1)
    for i,b in ipairs(self.rows) do
        local entry=i<=perPage and entries[(self.listPage-1)*perPage+i] or nil; b:SetShown(entry~=nil)
        if entry then
            b:SetText(entry.amount and entry.name or entry.text)
            b.number:SetText(entry.amount or ""); b.number:SetShown(entry.amount~=nil)
            b.fsLabel:SetWidth(b:GetWidth()-46-(entry.amount and b.number:GetWidth() or 0))
            b.dot:SetTexture(entry.icon or icons..(entry.symbol or symbols[entry.name] or (mode==2 and "Layers" or mode==3 and "Crown" or "Target"))..".png")
        end
        b.fsEntry=entry; b.fsMode=mode
        if not b.fsRowHandlersBound then
            b.fsRowHandlersBound=true
            b:RegisterForDrag("LeftButton")
            b:SetScript("OnDragStart",function(btn)
                local e,api=btn.fsEntry,C_EquipmentSet
                if btn.fsMode~=2 or not e or InCombatLockdown() or not api or not api.PickupEquipmentSet then return end
                if T:Call(api.GetEquipmentSetInfo,e.id)==e.name then api.PickupEquipmentSet(e.id) end
            end)
            b:SetScript("OnEnter",function(btn)
                local e=btn.fsEntry
                if not e then return end
                GameTooltip:SetOwner(btn,"ANCHOR_RIGHT")
                if btn.fsMode==2 and GameTooltip.SetEquipmentSet then GameTooltip:SetEquipmentSet(e.id)
                else GameTooltip:AddLine(e.text,1,1,1,true) end
                if btn.fsMode==2 and C_EquipmentSet and C_EquipmentSet.PickupEquipmentSet then GameTooltip:AddLine("Drag to an action bar.",.65,.82,1) end
                GameTooltip:Show()
            end)
            b:SetScript('OnLeave',function() GameTooltip:Hide() end)
            FS.Widgets:ClickOnce(b,function(btn)
                local e,m=btn.fsEntry,btn.fsMode
                if not e or (m~=2 and m~=3) then return end
                if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_CHANGE_CHARACTER_SETTINGS); return end
                if m==2 then self.selectedSet=e.id; self.selectedSetName=e.name; self.confirmAction=nil; self:RefreshCharacter()
                elseif SetCurrentTitle and (e.id==-1 or T:Call(IsTitleKnown,e.id)) then SetCurrentTitle(e.id); self:RefreshCharacter() end
            end)
        end
        local selected=entry and (mode==2 and entry.id==self.selectedSet and entry.name==self.selectedSetName or mode==3 and entry.id==title)
        FS.Eclipse:Selected(b,selected)
        b.fsLabel:SetTextColor(unpack(selected and FS.Themes:Palette().accent or ink))
    end
    self.prev:SetEnabled(self.listPage>1); self.next:SetEnabled(self.listPage<pages)
    self.pageLabel:SetText(FS.L.M_CHARACTER_PAGE..self.listPage.." / "..pages); self.pageLabel:SetShown(mode~=2)
    self.setName:SetShown(mode==2); self.createSet:SetShown(mode==2); if not InCombatLockdown() then self.equip:SetShown(mode==2) end; self.delete:SetShown(mode==2)
    if not InCombatLockdown() then
        local selected
        if mode==2 then
            for _,entry in ipairs(entries) do if entry.id==self.selectedSet and entry.name==self.selectedSetName then selected=entry; break end end
            if not selected then self.selectedSet=nil; self.selectedSetName=nil; self.confirmAction=nil end
        end
        self.equip:SetAttribute("equipmentset",selected and selected.name or nil); self.equip:SetEnabled(selected~=nil)
        self.delete:SetEnabled(selected~=nil and C_EquipmentSet and C_EquipmentSet.DeleteEquipmentSet~=nil)
        self.editSet:SetShown(mode==2)
        self.editSet:SetEnabled(selected~=nil and (C_EquipmentSet.ModifyEquipmentSet~=nil or C_EquipmentSet.SaveEquipmentSet~=nil))
    end
    self.delete:SetText(self.confirmAction and "Confirm" or "Delete")
    for i,b in ipairs(self.sideTabs) do self:MarkCharacterTab(b,i==mode) end
end
