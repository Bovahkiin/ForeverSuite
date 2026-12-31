local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools
local function number(n) if T:Number(n) then return n end end
local function text(s) if T:Text(s)~="" then return s end end
local function banks()
    local bank=Enum and Enum.SpellBookSpellBank
    if _G.C_SpellBook and _G.C_SpellBook.GetSpellBookItemInfo then
        return bank and bank.Player or 0,bank and bank.Pet or 1
    end
    return _G.BOOKTYPE_SPELL or "spell",_G.BOOKTYPE_PET or "pet"
end
local function pages(v)
    local api=_G.C_SpellBook or {}
    local player,pet=banks()
    local count=number(T:Call(api.GetNumSpellBookSkillLines or _G.GetNumSpellTabs)) or 0
    local all={key="all",title="All spells",icon="Spells",lines={}}
    local result={all}
    for i=1,math.min(80,count) do
        local name,icon,offset,amount,hidden
        if api.GetSpellBookSkillLineInfo then
            local d=T:Call(api.GetSpellBookSkillLineInfo,i)
            if type(d)=="table" then
                name,icon,offset,amount=d.name,d.iconID,d.itemIndexOffset,d.numSpellBookItems
                hidden=not H:Safe(d.shouldHide) or d.shouldHide
            end
        else name,icon,offset,amount=T:Call(_G.GetSpellTabInfo,i) end
        if not hidden and text(name) and number(offset) and number(amount) and amount>0 then
            local line={title=name,icon=H:SpellTexture(nil,icon),offset=offset,count=amount,bank=player}
            all.lines[#all.lines+1]=line
            if #result<6 then result[#result+1]={key="line"..i,title=name,texture=line.icon,icon="Spells",lines={line}} end
        end
    end
    local n=number(T:Call(api.HasPetSpells or _G.HasPetSpells))
    if n and n>0 then
        result[#result+1]={key="pet",title="Pet",icon="Pet",lines={{count=n,offset=0,bank=pet,title="Pet",pet=true}}}
    end
    if not v.tools then
        v.tools=true
        v.badge:ClearAllPoints(); v.badge:SetPoint("TOPRIGHT",-200,-30); v.badge:SetWidth(110)
        v.subtitle:SetWidth(493)
        FS.Context:Attach(v.frame,{label="Spell tools",y=-25,entries=function(host) return FS.Context:SpellEntries(host) end})
    end
    return result
end
local function get(slot,bank)
    local api=_G.C_SpellBook
    if api and api.GetSpellBookItemInfo then
        local d=T:Call(api.GetSpellBookItemInfo,slot,bank)
        if type(d)=="table" and H:Safe(d.itemType) and H:Safe(d.isPassive) and H:Safe(d.isOffSpec) then return d end
    else
        local kind,id=T:Call(_G.GetSpellBookItemInfo,slot,bank)
        local name,rank=T:Call(_G.GetSpellBookItemName,slot,bank)
        if kind then
            return {name=name,subName=rank,itemType=kind,spellID=id,actionID=id,
                iconID=T:Call(_G.GetSpellBookItemTexture,slot,bank),isPassive=T:Call(_G.IsPassiveSpell,slot,bank)}
        end
    end
end
local function live(row)
    local d=get(row.slot,row.bank)
    return d and number(d.actionID)==row.actionID and number(d.spellID)==row.baseID and text(d.name)==row.name
end
local function pickup(row)
    if not live(row) then return "The spellbook changed. Select the spell again." end
    local api=_G.C_SpellBook
    return (api and api.PickupSpellBookItem or _G.PickupSpellBookItem)(row.slot,row.bank)
end
local function toggle(row)
    if not live(row) then return "Pet abilities have changed." end
    local api=_G.C_SpellBook or {}
    local allowed,active=T:Call(api.GetSpellBookItemAutoCast or _G.GetSpellAutocast,row.slot,row.bank)
    if not allowed or active~=row.autocast then return "Pet abilities have changed." end
    return (api.ToggleSpellBookItemAutoCast or _G.ToggleSpellAutocast)(row.slot,row.bank)
end
local function details(row)
    local api=_G.C_SpellBook or {}
    local description=row.slot and text(T:Call(api.GetSpellBookItemDescription,row.slot,row.bank))
    if not description and row.spellID then
        description=text(T:Call(_G.C_Spell and _G.C_Spell.GetSpellDescription or _G.GetSpellDescription,row.spellID))
    end
    local level=row.slot and number(T:Call(api.GetSpellBookItemLevelLearned,row.slot,row.bank))
    local parts={row.school}
    if level and level>0 then parts[#parts+1]="Learned at level "..level end
    if row.autocast~=nil then parts[#parts+1]=row.autocast and "Autocast enabled" or "Autocast disabled" end
    if description then parts[#parts+1]=description end
    return table.concat(parts,"\n\n")
end
local function addFlyout(rows,group)
    local _,_,count=T:Call(_G.GetFlyoutInfo,group.actionID)
    for i=1,math.min(100,number(count) or 0) do
        local id,override,known,name=T:Call(_G.GetFlyoutSlotInfo,group.actionID,i)
        id=number(override) and override>0 and override or number(id)
        if id and known then
            local spell=_G.C_Spell or {}
            name=text(name) or text(T:Call(spell.GetSpellName or _G.GetSpellInfo,id))
            if name then
                local function lift() return (spell.PickupSpell or _G.PickupSpell)(id) end
                rows[#rows+1]={key=group.key..":"..id,name=name,sub=group.name,school=group.name,details=details,spellID=id,
                    link=text(T:Call(spell.GetSpellLink or _G.GetSpellLink,id)),icon=H:SpellTexture(id),
                    kind="spell",secureID=id,action="Cast",drag=(spell.PickupSpell or _G.PickupSpell) and lift}
            end
        end
    end
end
local function rows(_,page)
    local out={}
    local api=_G.C_SpellBook or {}
    local kinds=Enum and Enum.SpellBookItemType or {}
    for _,line in ipairs(page.lines or {}) do
        for i=1,math.min(line.count,2000) do
            local slot,bank=line.offset+i,line.bank
            local d=get(slot,bank)
            if d and text(d.name) and H:Safe(d.actionID) and H:Safe(d.spellID) then
                local kind=d.itemType
                local future=kind=="FUTURESPELL" or kind~=nil and kind==kinds.FutureSpell
                local flyout=kind=="FLYOUT" or kind~=nil and kind==kinds.Flyout
                local id=number(d.spellID) or not flyout and number(d.actionID)
                local passive=d.isPassive or T:Call(api.IsSpellBookItemPassive,slot,bank)
                local low=T:Call(api.IsSpellBookItemLowRank,slot,bank)
                local state=future and "Not learned" or d.isOffSpec and "Other spec" or passive and "Passive" or flyout and "Flyout" or "Active"
                local rank=text(d.subName)
                -- A slot may have its own art (pet actions, overrides and flyouts).
                -- Only query the book again if the primary icon is unavailable.
                local icon=H:SpellTexture(nil,d.iconID)
                if not icon then
                    local slotIcon=T:Call(api.GetSpellBookItemTexture,slot,bank)
                    icon=H:SpellTexture(id,slotIcon)
                end
                local row={name=d.name,school=line.title,sub=rank and rank.."  ·  "..state or state,details=details,
                    slot=slot,bank=bank,baseID=number(d.spellID),actionID=number(d.actionID),spellID=id,icon=icon,
                    key=bank..":"..slot..":"..tostring(d.actionID or id),passive=passive,future=future,low=low,
                    dim=future or d.isOffSpec or false,link=text(T:Call(api.GetSpellBookItemLink or _G.GetSpellLink,slot,bank))}
                if not row.dim and not passive then
                    if api.PickupSpellBookItem or _G.PickupSpellBookItem then row.drag=pickup end
                    if not flyout and (id or line.pet) then
                        row.action="Cast"; row.kind="spell"; row.secureID=line.pet and (number(d.spellID) or d.name) or id
                    end
                    if line.pet then
                        local allowed,on=T:Call(api.GetSpellBookItemAutoCast or _G.GetSpellAutocast,slot,bank)
                        if allowed and (api.ToggleSpellBookItemAutoCast or _G.ToggleSpellAutocast) then
                            row.autocast=on; row.extra=on and "Stop autocast" or "Start autocast"; row.second=toggle
                        end
                    end
                end
                out[#out+1]=row
                if flyout and not row.dim then addFlyout(out,row) end
            end
        end
    end
    return out
end
-- Only touch visible icons on a cooldown tick, never enumerate the book.
local function cooldown(button)
    local row=button.entry
    local cd=button.spellCooldown
    if not row or not row.slot or row.dim or row.passive then
        if cd then cd:Hide() end
        return
    end
    local api=_G.C_SpellBook
    local info=T:Call(api and api.GetSpellBookItemCooldown,row.slot,row.bank)
    local start,duration,rate
    if type(info)=="table" then
        start,duration,rate=number(info.startTime),number(info.duration),number(info.modRate)
    end
    if not start or not duration or duration<=0 then
        if cd then cd:Hide() end
        return
    end
    if not cd then
        cd=CreateFrame("Cooldown",nil,button,"CooldownFrameTemplate")
        cd:SetAllPoints(button.icon or button); cd:EnableMouse(false); button.spellCooldown=cd
    end
    cd:SetCooldown(start,duration,rate or 1); cd:Show()
end
local function cooldowns(c)
    for _,button in ipairs(c.buttons) do cooldown(button) end
    cooldown(c.origin)
end
local options={rows=rows,cooldowns=cooldowns,empty="No spells in this view.",filters={
    {"All ranks"},{"Highest ranks",function(e) return not e.low and not e.future end},
    {"Active",function(e) return not e.dim and not e.passive end},{"Passive",function(e) return e.passive end},
    {"Not learned",function(e) return e.future end},
}}
P:Register("Spellbook",{
    title="Spellbook",icon="Spells",pages=pages,
    summary="Select an ability to cast it or drag its icon to your action bars.",
    events={"SPELLS_CHANGED","LEARNED_SPELL_IN_SKILL_LINE","SPELL_TEXT_UPDATE","PET_BAR_UPDATE","UNIT_PET","PLAYER_LEVEL_UP","SPELL_UPDATE_COOLDOWN"},
    event=function(v,event,unit)
        if event=="SPELL_UPDATE_COOLDOWN" then
            if v.catalog then cooldowns(v.catalog) end
            return false
        end
        if event=="UNIT_PET" and (not H:Safe(unit) or unit~="player") then return false end
        if event=="PET_BAR_UPDATE" and v.page and v.page.key~="pet" then return false end
    end,
    custom=function(v,host,page) P:Catalog(v,host,page,options) end,
    selectRow=function(v,row)
        FS.Context.spellHost=v.frame; FS.Context.spellID=row and row.spellID or nil
    end,
    leave=function(v)
        FS.Context.spellHost=nil; FS.Context.spellID=nil; P:ClearCatalog(v)
    end,
})
