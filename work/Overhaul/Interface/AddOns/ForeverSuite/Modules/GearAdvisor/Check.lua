local _,FS=...
local G,T,H=FS.modules.GearAdvisor,FS.Tools,FS.HUD
local slotNames=FS.modules.Gear.slotNames
local enchantSlots={[5]=true,[8]=true,[9]=true,[10]=true,[15]=true,[16]=true}
G.checkHelp={summary=FS.L.M_GEARADVISOR_GEAR_CHECK_SET_BONUSES_GEMS_AND,
    empty=FS.L.M_GEARADVISOR_NO_READABLE_EQUIPMENT,hint=FS.L.M_GEARADVISOR_LEAVE_COMBAT_AND_EQUIP_GEAR_IF}

function G:ChooseAdvisorView(view)
    if InCombatLockdown() then return end
    self:Data().view=view
    self.selected=nil; self.page=1; self.noticeUntil=nil
    if self.window then self.window.search:SetText("") end
    self:SettingsChanged()
end
G.actions[5]={label=FS.L.M_GEARADVISOR_GEAR_CHECK,run=function(self)
    if self:Data().view~="Gear check" then self:ChooseAdvisorView("Gear check") end
end}
function G:UpdateActionLabels()
    -- Set labels and visibility before the shared tool layout measures the rows.
    local buttons,view=self.window.actionButtons,self:Data().view
    buttons[1]:SetText(FS.L.M_GEARADVISOR_VIEW..view)
    buttons[2]:SetShown(view=="Weights")
    buttons[5]:SetText(view=="Gear check" and "Refresh" or "Gear check")
end

function G:RefreshOnTick()
    return self:Data().view~="Gear check"
end
function G:RefreshOnEvent(event)
    if event=="ITEM_DATA_LOAD_RESULT" then return false end -- Planner coalesces its own replies.
    if self:Data().view~="Gear check" then return true end
    return event=="PLAYER_EQUIPMENT_CHANGED" and not InCombatLockdown()
end
function G:QueueGearCheck()
    if self.checkQueued or InCombatLockdown() then return end
    self.checkQueued=true
    C_Timer.After(.2,function()
        self.checkQueued=nil
        if FS:IsModuleEnabled(self.name) and not InCombatLockdown() and self.window:IsShown()
            and self:Data().view=="Gear check" then self:Refresh() end
    end)
end

local function setName(id)
    local name=T:Text(T:Call(C_Item and C_Item.GetItemSetInfo or GetItemSetInfo,id))
    return name~="" and name or (FS.L.M_GEARADVISOR_SET..id)
end

-- Losing a piece can change an active effect independently of the stat score.
-- Check both displaced slots for two-handed weapons.
function G:SetWarning(row)
    if InCombatLockdown() or not row.slot or not row.upgrade then return end
    for slot=row.slot,row.location=="INVTYPE_2HWEAPON" and 17 or row.slot do
        local link=T:Call(GetInventoryItemLink,"player",slot)
        local old=link and self:Item(link)
        if old and T:Number(old.setID) and old.setID>0 and old.setID~=row.setID then
            return FS.L.M_GEARADVISOR_CHECK_SET_BONUS_BEFORE_REPLACING..setName(old.setID).." ("..slotNames[slot]..")"
        end
    end
end

local function bonuses(set,slot,link)
    if set.read or not C_TooltipInfo then return end
    local tip=slot and T:Call(C_TooltipInfo.GetInventoryItem,"player",slot) or T:Call(C_TooltipInfo.GetHyperlink,link)
    if type(tip)~="table" or not H:Safe(tip.lines) or type(tip.lines)~="table" then return end
    for _,line in ipairs(tip.lines) do
        if H:Safe(line) and type(line)=="table" then
            local text=T:Text(line.leftText):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            local required=text:match("^%s*%((%d+)%)%s*[^:]+:%s*%S")
            if required then
                local n=tonumber(required)
                if n>0 and n<=18 then set.effects[n]=text; set.read=true end
            elseif text:match("^%s*Set:%s*%S") then
                set.active[#set.active+1]=text
                set.read=true
            end
        end
    end
end

G.ReadSetBonuses=bonuses
G.SetName=setName
local function setRow(set,complete)
    local notes={}
    for _,text in ipairs(set.active) do notes[#notes+1]=text end
    local active,nextAt=0,nil
    for n=1,18 do
        if set.effects[n] then
            if n<=set.count then active=active+1 else nextAt=nextAt or n end
            notes[#notes+1]=(n<=set.count and FS.L.M_GEARADVISOR_MET or complete and FS.L.M_GEARADVISOR_REQUIRES or "")..set.effects[n]
        end
    end
    local summary=set.name.." | "..set.count..FS.L.M_GEARADVISOR_EQUIPPED_2
    if not complete then summary=summary..FS.L.M_GEARADVISOR_CHECK_REMAINING_GEAR
    elseif not set.read then summary=summary..FS.L.M_GEARADVISOR_BONUS_DETAILS_UNAVAILABLE
    else
        if active>0 then summary=summary.." | "..active..(active==1 and FS.L.M_GEARADVISOR_BONUS_REACHED or FS.L.M_GEARADVISOR_BONUSES_REACHED) end
        if nextAt then summary=summary.." | "..(nextAt-set.count)..FS.L.M_GEARADVISOR_MORE_FOR..nextAt..FS.L.M_GEARADVISOR_PIECES end
        if #set.active>0 then summary=summary.." | "..set.active[1] end
    end
    return {id="set"..set.id,text=summary,detailLine=table.concat(notes,"\n"),link=set.link}
end

-- The original equipped link preserves permanent enchant and gem IDs even
-- when the item's cached base link omits them. Missing fields are unknown.
local function enhancements(slot,item,link)
    local notes,detail={},{}
    local review=false
    local fields={}
    local tail=link:match("item:%d+:([%d:]*)")
    if tail then
        for field in (tail..":"):gmatch("(%d*):") do
            fields[#fields+1]=tonumber(field) or 0
            if #fields==5 then break end
        end
    end
    if fields[1] and fields[1]>0 then
        notes[#notes+1]="Enchanted"
        detail[#detail+1]=FS.L.M_GEARADVISOR_PERMANENT_ENCHANT..fields[1]
    elseif enchantSlots[slot] or slot==17 and (item.location=="INVTYPE_SHIELD" or item.classID==2) then
        if fields[1] then
            notes[#notes+1]=FS.L.M_GEARADVISOR_CHECK_ENCHANT
            detail[#detail+1]=FS.L.M_GEARADVISOR_NO_PERMANENT_ENCHANT_DETECTED_CHECK_WHETHER
            review=true
        else notes[#notes+1]=FS.L.M_GEARADVISOR_ENCHANT_UNKNOWN end
    end
    local stats=T:Call(C_Item and C_Item.GetItemStats or GetItemStats,link)
    local sockets=0
    if type(stats)=="table" then
        for key,count in pairs(stats) do
            if T:Text(key):match("^EMPTY_SOCKET_") and T:Number(count) and count>0 then sockets=sockets+count end
        end
    end
    local filled,unknown=0,false
    for i=1,4 do
        local gemID=fields[i+1]
        if i<=sockets or (gemID and gemID>0) then
            local name=T:Text(T:Call(C_Item and C_Item.GetItemGem or GetItemGem,link,i))
            if name~="" or gemID and gemID>0 then
                filled=filled+1
                detail[#detail+1]=name~="" and name or (FS.L.M_GEARADVISOR_GEM_2..gemID)
            elseif not gemID then unknown=true end
        end
    end
    if sockets>4 or unknown then notes[#notes+1]=FS.L.M_GEARADVISOR_CHECK_SOCKETS_MANUALLY
    elseif sockets>filled then
        local empty=sockets-filled
        notes[#notes+1]=empty..(empty==1 and FS.L.M_GEARADVISOR_EMPTY_SOCKET or FS.L.M_GEARADVISOR_EMPTY_SOCKETS)
        review=true
    elseif filled>0 then notes[#notes+1]=filled..(filled==1 and FS.L.M_GEARADVISOR_GEM or FS.L.M_GEARADVISOR_GEMS)
    elseif type(stats)~="table" then notes[#notes+1]=FS.L.M_GEARADVISOR_SOCKETS_UNKNOWN end
    return notes,detail,review
end

function G:BuildGearCheck()
    self.rows={}; self.checkPending={}
    if InCombatLockdown() then self.status=FS.L.M_GEARADVISOR_GEAR_CHECK_RESUMES_AFTER_COMBAT; return end
    if type(GetInventoryItemLink)~="function" then self.status=FS.L.M_GEARADVISOR_EQUIPMENT_LINKS_ARE_UNAVAILABLE; return end
    local sets,ordered,other={},{},{}
    local missing,review,unreadable=0,0,0
    for slot=1,18 do
        if slot~=4 then
            local readable,raw=pcall(GetInventoryItemLink,"player",slot)
            local link=readable and T:Text(raw) or ""
            local id=tonumber(link:match("item:(%d+)")) or T:Call(GetInventoryItemID,"player",slot)
            local item=link~="" and self:Item(link)
            local label=slotNames[slot]
            if item then
                local notes,details,check=enhancements(slot,item,link)
                if T:Number(item.setID) and item.setID>0 then
                    local set=sets[item.setID]
                    if not set then
                        set={id=item.setID,name=setName(item.setID),count=0,link=link,effects={},active={}}
                        ordered[#ordered+1]=set; sets[item.setID]=set
                    end
                    set.count=set.count+1
                    bonuses(set,slot,link)
                    details[#details+1]=set.name
                end
                local text=label.." | "..item.name
                if #notes>0 then text=text.." | "..table.concat(notes,", ") end
                local row={id=slot,link=link,text=text,detailLine=table.concat(details,"\n")}
                if check then review=review+1; self.rows[#self.rows+1]=row
                else other[#other+1]=row end
            elseif not readable or not H:Safe(raw) or link~="" or T:Number(id) or T:Call(GetInventoryItemTexture,"player",slot) then
                unreadable=unreadable+1
                if T:Number(id) then self.checkPending[id]=true end
                self.rows[#self.rows+1]={id=slot,text=label..FS.L.M_GEARADVISOR_ITEM_DATA_UNAVAILABLE}
            elseif slot~=17 and slot~=18 then
                missing=missing+1
                self.rows[#self.rows+1]={id=slot,text=label..FS.L.M_GEARADVISOR_EMPTY_SLOT_2}
            end
        end
    end
    for _,set in ipairs(ordered) do self.rows[#self.rows+1]=setRow(set,unreadable==0) end
    for _,row in ipairs(other) do self.rows[#self.rows+1]=row end
    self.status=(FS.L.M_GEARADVISOR_D_EMPTY_SLOTS_D_TO_REVIEW):format(missing,review,#ordered,unreadable)
end
