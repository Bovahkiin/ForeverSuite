local _,FS=...
local C,H=FS.modules.Character,FS.HUD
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
local function call(fn,...)
    if not fn then return end
    local ok,a,b,c,d=pcall(fn,...); if ok then return a,b,c,d end
end
local function value(n,percent)
    if not H:Safe(n) or type(n)~="number" then return "--" end
    return percent and string.format("%.1f%%",n) or H:Number(n)
end
function C:Stats()
    local out={}
    local function add(name,n,percent) out[#out+1]={text=name..":  "..value(n,percent)} end
    add("Health",call(UnitHealthMax,"player")); add("Power",call(UnitPowerMax,"player"))
    for i,name in ipairs({"Strength","Agility","Stamina","Intellect","Spirit"}) do local base,effective=call(UnitStat,"player",i); add(name,H:Safe(effective) and type(effective)=="number" and effective or base) end
    local base,armor=call(UnitArmor,"player"); add("Armor",H:Safe(armor) and type(armor)=="number" and armor or base)
    add(FS.L.M_CHARACTER_MELEE_CRITICAL,call(GetCritChance),true); add(FS.L.M_CHARACTER_RANGED_CRITICAL,call(GetRangedCritChance),true)
    add("Dodge",call(GetDodgeChance),true); add("Parry",call(GetParryChance),true); add("Block",call(GetBlockChance),true)
    local minimum,maximum=call(UnitDamage,"player"); out[#out+1]={text=FS.L.M_CHARACTER_MAIN_HAND..value(minimum).." - "..value(maximum)}
    return out
end
function C:Titles()
    local out={{text=FS.L.M_CHARACTER_NO_TITLE,id=-1}}
    local count=call(GetNumTitles) or 0
    for i=1,count do if call(IsTitleKnown,i) then
        local name=call(GetTitleName,i)
        if type(name)=="string" then out[#out+1]={text=name:gsub("%%s",UnitName("player") or ""),id=i} end
    end end
    return out
end
function C:EquipmentSets()
    local api=C_EquipmentSet; local out={}
    for _,id in ipairs((api and call(api.GetEquipmentSetIDs)) or {}) do
        local name,icon,_,equipped=call(api.GetEquipmentSetInfo,id)
        if name then out[#out+1]={text=name..(equipped and FS.L.M_CHARACTER_EQUIPPED or ""),name=name,id=id,icon=icon} end
    end
    return out
end
function C:CreateSet()
    if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_SAVE_EQUIPMENT); return end
    local api=C_EquipmentSet; local name=self.setName:GetText():match("^%s*(.-)%s*$")
    if name=="" then self.sideHeading:SetText(FS.L.M_CHARACTER_ENTER_A_NAME_FOR_YOUR_NEW); return end
    if not api or not api.CreateEquipmentSet then self.sideHeading:SetText(FS.L.M_CHARACTER_EQUIPMENT_SETS_ARE_UNAVAILABLE); return end
    for _,entry in ipairs(self:EquipmentSets()) do if entry.name==name then self.sideHeading:SetText(FS.L.M_CHARACTER_THAT_NAME_ALREADY_EXISTS_CHOOSE_ANOTHER); return end end
    if api.ClearIgnoredSlotsForSave then api.ClearIgnoredSlotsForSave() end
    api.CreateEquipmentSet(name,134400); self.setName:SetText(""); self:RefreshCharacter()
end
function C:DeleteSet()
    if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_CHANGE_EQUIPMENT_SETS); return end
    if not self.selectedSet or not C_EquipmentSet or not C_EquipmentSet.DeleteEquipmentSet then return end
    if self.confirmAction~=self.selectedSet then self.confirmAction=self.selectedSet; self.delete:SetText(FS.L.M_CHARACTER_CONFIRM_DELETE); return end
    C_EquipmentSet.DeleteEquipmentSet(self.selectedSet); self.selectedSet=nil; self.confirmAction=nil; self:RefreshCharacter()
end
function C:RefreshCharacter()
    if not self.root then return end
    self:RefreshPetView()
    self.root.title:SetText(UnitName("player") or "Character")
    local level=call(UnitLevel,"player"); local class=call(UnitClass,"player")
    self.root.level:SetText((level and H:Safe(level) and FS.L.M_CHARACTER_LEVEL..tostring(level).."  " or "")..(H:Safe(class) and class or ""))
    for slot,b in pairs(self.slots) do
        local icon=call(GetInventoryItemTexture,"player",slot); b.icon:SetTexCoord(0,1,0,1)
        if icon then b.icon:SetTexture(icon); b.icon:SetDesaturated(false); b.icon:SetAlpha(1)
        else b.icon:SetTexture(self:EmptySlotIcon(slot)); b.icon:SetDesaturated(true); b.icon:SetAlpha(.65) end
        b.empty:SetText("")
        local count=call(GetInventoryItemCount,"player",slot)
        b.count:SetText(H:Safe(count) and type(count)=="number" and count>1 and tostring(count) or "")
        b.cooldown:Hide()
        local start,duration=call(GetInventoryItemCooldown,"player",slot)
        if H:Safe(start) and H:Safe(duration) and type(start)=="number" and type(duration)=="number" and duration>0 then b.cooldown:SetCooldown(start,duration); b.cooldown:Show() end
    end
    local mode=self.sideMode or 1
    local entries=mode==1 and self:Stats() or mode==2 and self:EquipmentSets() or mode==4 and self:PetStats() or self:Titles()
    self:LayoutText()
    local perPage=self.rowsPerPage or 9
    local pages=math.max(1,math.ceil(#entries/perPage)); self.listPage=math.min(pages,self.listPage or 1)
    self.sideHeading:SetText(mode==1 and FS.L.M_CHARACTER_CHARACTER_STATS or mode==2 and (#entries==0 and FS.L.M_CHARACTER_NO_SAVED_EQUIPMENT_SETS_YET or FS.L.M_CHARACTER_SELECT_A_SET_THEN_EQUIP_SET) or mode==4 and FS.L.M_CHARACTER_PET_DETAILS or FS.L.M_CHARACTER_CHOOSE_YOUR_CHARACTER_TITLE)
    for i,b in ipairs(self.rows) do
        local entry=i<=perPage and entries[(self.listPage-1)*perPage+i] or nil; b:SetShown(entry~=nil); b:SetText(entry and entry.text or "")
        b.fsEntry=entry; b.fsMode=mode
        if not b.fsRowHandlersBound then
            b.fsRowHandlersBound=true
            b:SetScript('OnEnter',function(btn) local e=btn.fsEntry; if e then GameTooltip:SetOwner(btn,'ANCHOR_RIGHT'); GameTooltip:AddLine(e.text,1,1,1,true); GameTooltip:Show() end end)
            b:SetScript('OnLeave',function() GameTooltip:Hide() end)
            FS.Widgets:ClickOnce(b,function(btn)
                local e,m=btn.fsEntry,btn.fsMode
                if not e then return end
                if InCombatLockdown() then FS:Print(FS.L.M_CHARACTER_LEAVE_COMBAT_TO_CHANGE_CHARACTER_SETTINGS); return end
                if m==2 then self.selectedSet=e.id; self.confirmAction=nil; self:RefreshCharacter()
                elseif m==3 and SetCurrentTitle then SetCurrentTitle(e.id); self:RefreshCharacter() end
            end)
        end
        local selected=entry and (mode==2 and entry.id==self.selectedSet or mode==3 and entry.id==call(GetCurrentTitle))
        b:SetBackdropBorderColor(selected and .95 or .12,selected and .68 or .72,selected and .24 or .86,1)
    end
    self.prev:SetEnabled(self.listPage>1); self.next:SetEnabled(self.listPage<pages)
    self.pageLabel:SetText(FS.L.M_CHARACTER_PAGE..self.listPage.." / "..pages); self.pageLabel:SetShown(mode~=2)
    self.setName:SetShown(mode==2); self.createSet:SetShown(mode==2); if not InCombatLockdown() then self.equip:SetShown(mode==2) end; self.delete:SetShown(mode==2)
    if not InCombatLockdown() then
        local selected
        for _,entry in ipairs(entries) do if mode==2 and entry.id==self.selectedSet then selected=entry end end
        self.equip:SetAttribute("equipmentset",selected and selected.name or nil); self.equip:SetEnabled(selected~=nil)
        self.delete:SetEnabled(selected~=nil and C_EquipmentSet and C_EquipmentSet.DeleteEquipmentSet~=nil)
    end
    self.delete:SetText(self.confirmAction and FS.L.M_CHARACTER_CONFIRM_DELETE or FS.L.M_CHARACTER_DELETE_SET)
    for i,b in ipairs(self.sideTabs) do b:SetBackdropBorderColor(i==mode and .95 or .12,i==mode and .68 or .72,i==mode and .24 or .86,1) end
end
