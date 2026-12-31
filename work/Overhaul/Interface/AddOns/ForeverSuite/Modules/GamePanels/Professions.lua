local _,FS=...
local P,B,H,T=FS.GamePanels,FS.modules.Bags,FS.HUD,FS.Tools
local lower=_G.strlower or string.lower
local function number(n) if T:Number(n) then return n end end
local function positive(n) if T:Number(n) and n>0 then return n end end
local function flag(v) return H:Safe(v) and v==true end
local function texture(v) return positive(v) or (T:Text(v)~="" and v) or 134400 end
local function object(v) if H:Safe(v) and type(v)=="table" then return v end end
local function frame(parent,x,y,w,h,role)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetPoint("TOPLEFT",x,-y); f:SetSize(w,h)
    if role then B:StorageSkin(f,role) end
    return f
end
local function icon(parent,x,y,size)
    local t=parent:CreateTexture(nil,"ARTWORK")
    t:SetPoint("TOPLEFT",x,-y); t:SetSize(size,size); t:SetTexCoord(.07,.93,.07,.93)
    return t
end
local function card(parent,x,y,width,height,callback)
    local b=P:Button(parent,"",x,y,width,callback); b:SetHeight(height)
    b.icon=icon(b,7,5,height-10)
    b.name=P:Label(b,"",height+6,4,width-height-14,13,15,true)
    b.note=P:Label(b,"",height+6,height-19,width-height-14,11,13)
    b.note:SetTextColor(.72,.74,.84)
    b:HookScript("OnEnter",function()
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        if b.link and GameTooltip.SetHyperlink then GameTooltip:SetHyperlink(b.link)
        else GameTooltip:AddLine(b.name:GetText()); GameTooltip:AddLine(b.note:GetText(),.75,.8,1,true) end
        if b.help then GameTooltip:AddLine(b.help,.76,.85,1,true) end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave",function() GameTooltip:Hide() end)
    return b
end
local function tool(view,module,which,recipe,amount)
    if not view:IsShown() or InCombatLockdown() then return end
    FS.Context:Open(view.frame,module,which,function(m)
        if module=="Professions" then
            m:ClearPlan(); m.recipeView=recipe and 1 or 5
            if recipe then m:OnSelect(recipe,amount,true) end
        end
    end)
end

-- Camelot has two primary and up to five secondary professions. Nil positions
-- are meaningful. Spell offsets are relative to the player spell book.
local bank=function() return Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player or _G.BOOKTYPE_SPELL or "spell" end
local function professionSpell(slot)
    local api=_G.C_SpellBook
    local info=object(T:Call(api and api.GetSpellBookItemInfo,slot,bank()))
    local id=info and positive(info.spellID)
    if not id then
        local _,_,spell=T:Call(api and api.GetSpellBookItemType,slot,bank())
        local _,legacy=T:Call(_G.GetSpellBookItemInfo,slot,bank())
        id=positive(spell) or positive(legacy)
    end
    if not id then return end
    local spell=_G.C_Spell
    local name=T:Text(T:Call(spell and spell.GetSpellName or _G.GetSpellInfo,id))
    if name=="" then name=T:Text(T:Call(api and api.GetSpellBookItemName or _G.GetSpellBookItemName,slot,bank())) end
    if name=="" and info then name=T:Text(info.name) end
    local art=H:SpellTexture(nil,info and info.iconID)
    if not art then
        art=H:SpellTexture(id,T:Call(api and api.GetSpellBookItemTexture or _G.GetSpellBookItemTexture,slot,bank()),134400)
    end
    return {slot=slot,id=id,name=name,icon=art or 134400,
        passive=flag(info and info.isPassive) or flag(T:Call(spell and spell.IsSpellPassive,id)),
        opens=T:Call(C_TradeSkillUI and C_TradeSkillUI.CanTradeSkillShowCraftingUI,id)}
end
local function known()
    local rows,seen={},{}
    local indexes={T:Call(GetProfessions)}
    for i=1,7 do
        local index=positive(indexes[i])
        if index and not seen[index] then
            local name,art,rank,maximum,count,offset,line,bonus,_,_,rankName=T:Call(GetProfessionInfo,index)
            if T:Text(name)~="" then
                local row={name=name,icon=texture(art),rank=number(rank),maximum=positive(maximum),line=positive(line),
                    bonus=number(bonus) or 0,rankName=T:Text(rankName),primary=i<=2,spells={}}
                for j=1,math.min(4,number(count) or 0) do
                    local spell=number(offset) and professionSpell(offset+j)
                    if spell then row.spells[#row.spells+1]=spell end
                end
                rows[#rows+1]=row; seen[index]=true
            end
        end
    end
    if #rows==0 then
        for _,entry in ipairs(FS.Extensions:ObservedProfessions() or {}) do
            local spellID=T:Call(_G.C_Spell and _G.C_Spell.GetSpellIDForSpellIdentifier,entry.name)
            local spells={}
            if positive(spellID) then spells[1]={id=spellID,name=entry.name,icon=134400} end
            rows[#rows+1]={name=entry.name,icon=134400,rank=entry.skill,maximum=entry.maximum,rankName="",bonus=0,spells=spells}
        end
    end
    return rows
end

-- Read the live trade skill, never the selection or recipe rows of a native frame.
local function source()
    local api=C_TradeSkillUI or {}
    local ids=api.GetAllRecipeIDs or api.GetFilteredRecipeIDs
    if ids and api.GetRecipeInfo then
        local info=object(T:Call(api.GetChildProfessionInfo))
        if not info or not positive(info.professionID) then info=object(T:Call(api.GetBaseProfessionInfo)) end
        local line=info and (positive(info.parentProfessionID) or positive(info.professionID))
        local id,name,rank,max=T:Call(api.GetTradeSkillLine)
        line=line or positive(id)
        if line or (not api.GetBaseProfessionInfo and not api.GetChildProfessionInfo and not api.GetTradeSkillLine) then
            local list=object(T:Call(ids))
            if line or (list and #list>0) then
                if T:Text(name)=="" then name=T:Text(info and info.professionName) end
                return {mode="modern",line=line,name=name~="" and name or "Recipes",ids=list or {},
                    rank=number(info and info.skillLevel) or number(rank),maximum=positive(info and info.maxSkillLevel) or positive(max)}
            end
        end
    end
    local trade=positive(T:Call(_G.GetNumTradeSkills))
    if trade then
        local name,rank,max=T:Call(_G.GetTradeSkillLine)
        return {mode="trade",name=T:Text(name),rank=number(rank),maximum=positive(max),count=trade}
    end
    local craft=positive(T:Call(_G.GetNumCrafts))
    if craft then return {mode="craft",name=T:Text(T:Call(_G.GetCraftDisplaySkillLine)),count=craft} end
end
local function skillText(row)
    if not row.rank or not row.maximum then return "" end
    return row.rank..(row.bonus and row.bonus>0 and (" +"..row.bonus) or "").." / "..row.maximum
end
local function pages(view)
    local live=source()
    local before=view.trade
    if not live or not before or live.mode~=before.mode or live.line~=before.line or live.name~=before.name then
        view.recipeKey=nil; view.tradeChanged=true
    end
    view.trade=live
    local list={{key="book",title="Profession book",icon="Professions",summary="Select a profession to see its skills and recipes."}}
    if live then list[2]={key="recipes",title=live.name~="" and live.name or "Recipes",icon="Skills",summary="Recipes and materials"} end
    return list
end
local function secureSpell(parent,view,x,y)
    local b=CreateFrame("Button",nil,parent,"SecureActionButtonTemplate,BackdropTemplate")
    b:SetSize(216,48); b:SetPoint("TOPLEFT",x,-y); b:RegisterForClicks("LeftButtonUp")
    b:SetAttribute("useOnKeyDown",false); B:StorageSkin(b,"button")
    b.icon=icon(b,8,7,34)
    b.name=P:Label(b,"",50,6,158,13,15,true)
    b.note=P:Label(b,"",50,26,158,11,13)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart",function()
        if InCombatLockdown() or not b.spell or b.spell.passive then return end
        local api=_G.C_SpellBook
        if b.spell.slot and api and api.PickupSpellBookItem then api.PickupSpellBookItem(b.spell.slot,bank())
        elseif _G.C_Spell and _G.C_Spell.PickupSpell then _G.C_Spell.PickupSpell(b.spell.id)
        elseif _G.PickupSpell then _G.PickupSpell(b.spell.id) end
    end)
    b:SetScript("OnEnter",function()
        if not b.spell then return end
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(b.spell.id) else GameTooltip:AddLine(b.name:GetText()) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function() GameTooltip:Hide() end)
    b:HookScript("PostClick",function() if b.current and view:IsShown() then view:Select("recipes") end end)
    return b
end
local function showBook(view)
    local f=view.book
    local rows=known()
    local selected=rows[1]
    for _,row in ipairs(rows) do if row.name==view.tradeName then selected=row end end
    view.badge:SetText(#rows.." learned")
    f.empty:SetShown(not selected); f.detail:SetShown(selected~=nil)
    for i,b in ipairs(f.rows) do
        local row=rows[i]
        b:SetShown(row~=nil)
        if row then
            b.name:SetText(row.name); b.icon:SetTexture(row.icon)
            b.note:SetText((row.primary and "Primary" or "Secondary").."    "..skillText(row))
            B:StorageHighlight(b,selected==row,false)
        end
    end
    f.selected=selected
    if not selected then return end
    view.tradeName=selected.name
    f.title:SetText(selected.name); f.icon:SetTexture(selected.icon)
    f.rank:SetText(selected.rankName.."    "..skillText(selected))
    f.progress:SetShown(selected.rank~=nil and selected.maximum~=nil)
    f.progress:SetStatusBarColor(unpack(FS.Themes:Palette().accent))
    if selected.rank and selected.maximum then f.progress:SetValue(math.min(1,selected.rank/selected.maximum)) end
    local live=view.trade
    for i,b in ipairs(f.spells) do
        local spell=selected.spells[i]; b.spell=spell
        b.current=spell and live and live.line and live.line==selected.line and (spell.opens or (spell.opens==nil and i==1))
        b:SetShown(spell~=nil)
        local cast=spell and not spell.passive and not b.current
        b:SetAttribute("type",cast and "spell" or nil); b:SetAttribute("spell",cast and spell.id or nil)
        if spell then
            b.icon:SetTexture(spell.icon); b.name:SetText(spell.name~="" and spell.name or selected.name)
            b.note:SetText(b.current and "View recipes" or spell.passive and "Passive" or spell.opens and "Open recipes" or "Use skill")
        end
    end
    f.open:SetShown(#selected.spells==0 and selected.line~=nil and C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill~=nil or false)
    f.nodes:SetShown((selected.line==182 or selected.line==186 or selected.line==393) and FS:IsModuleEnabled("Map"))
    f.abandon:SetShown(selected.primary and selected.line and _G.StaticPopup_Show~=nil or false)
end
local function createBook(view,host)
    local f=frame(host,0,0,880,472); view.book=f
    f.rows={}; f.spells={}
    f.empty=P:Label(f,"No professions learned yet. Visit a trainer to get started.",30,75,322,15)
    f.empty:SetWordWrap(true)
    for i=1,7 do
        f.rows[i]=card(f,14,14+(i-1)*58,352,53,function(button) view.tradeName=button.name:GetText(); showBook(view) end)
    end
    P:Button(f,"Find trainers",14,427,171,function() tool(view,"Workbench","Trainer preview") end)
    P:Button(f,"Leveling routes",195,427,171,function() tool(view,"Professions") end)
    local d=frame(f,380,14,486,443,"section"); f.detail=d
    f.icon=icon(d,20,20,55); f.title=P:Label(d,"",90,24,370,19,22,true); f.rank=P:Label(d,"",90,54,370,13)
    f.progress=CreateFrame("StatusBar",nil,d,"BackdropTemplate"); B:StorageSkin(f.progress,"slot")
    f.progress:SetStatusBarTexture(H.eclipseBar); f.progress:SetSize(446,8); f.progress:SetPoint("TOPLEFT",20,-91); f.progress:SetMinMaxValues(0,1)
    P:Label(d,"Profession abilities",20,122,446,15,17,true)
    for i=1,4 do f.spells[i]=secureSpell(d,view,20+(i-1)%2*229,153+math.floor((i-1)/2)*56) end
    f.open=P:Button(d,"Open recipes",20,153,216,function()
        if not InCombatLockdown() and f.selected then T:Call(C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill,f.selected.line) end
    end)
    local hint=P:Label(d,"Select a skill to use it or drag its icon to an action bar. Open a crafting profession to browse learned recipes and plan materials.",20,286,444,13,15)
    hint:SetWordWrap(true); hint:SetHeight(76); hint:SetJustifyV("TOP")
    f.nodes=P:Button(d,"Show map nodes",20,392,216,function()
        if f.selected then FS.modules.Professions:ShowGatheringNodes(f.selected.name) end
    end)
    f.abandon=P:Button(d,"Unlearn profession",250,392,216,function()
        if not f.selected or InCombatLockdown() then return end
        for _,entry in ipairs(known()) do
            if entry.primary and entry.line==f.selected.line and entry.name==f.selected.name and entry.line then
                _G.StaticPopup_Show("UNLEARN_SKILL",entry.name,nil,entry.line)
                return
            end
        end
        showBook(view)
    end)
end

local ranks={[0]="Orange",[1]="Yellow",[2]="Green",[3]="Grey"}
local level={optimal=0,medium=1,easy=2,trivial=3}
local function readRecipe(live,index)
    local api=C_TradeSkillUI or {}
    if live.mode=="modern" then
        local id=positive(live.ids[index])
        local info=id and object(T:Call(api.GetRecipeInfo,id))
        if not info or T:Text(info.name)=="" or not H:Safe(info.learned) then return end
        local count=number(T:Call(api.GetCraftableCount,id)) or number(info.numAvailable)
        return {id=id,key=id,name=info.name,modern=true,learned=flag(info.learned),blocked=flag(info.disabled),
            count=count,icon=texture(info.icon),difficulty=number(info.relativeDifficulty),skillup=H:Safe(info.canSkillUp) and info.canSkillUp~=false}
    end
    local craft=live.mode=="craft"
    local name,kind,count,expanded
    if craft then
        local label,_,category,n,open=T:Call(_G.GetCraftInfo,index)
        name,kind,count,expanded=label,category,n,open
    else name,kind,count,expanded=T:Call(_G.GetTradeSkillInfo,index) end
    if T:Text(name)=="" then return end
    local id=live.mode..":"..index
    local header=kind=="header" or kind=="subheader"
    if header and expanded then return end
    return {id=id,key=id..name,name=name,index=index,craft=craft,header=header,learned=true,count=number(count),
        link=T:Call(craft and _G.GetCraftItemLink or _G.GetTradeSkillItemLink,index),
        icon=texture(T:Call(craft and _G.GetCraftIcon or _G.GetTradeSkillIcon,index)),difficulty=level[kind],skillup=true}
end
local function listRecipes(live)
    local out={}
    for i=1,math.min(12000,live.count or #live.ids) do
        local row=readRecipe(live,i)
        if row then out[#out+1]=row end
    end
    return out
end
local function liveRecipe(view,row)
    local current=source()
    local before=view.trade
    if not current or not before or not row or before.mode~=current.mode or before.line~=current.line or before.name~=current.name then return end
    local index=row.index
    if row.modern then
        for i,id in ipairs(current.ids) do if positive(id)==row.id then index=i; break end end
    end
    local checked=index and readRecipe(current,index)
    if checked and checked.key==row.key and checked.name==row.name and checked.header==row.header then return checked end
end
local function getItem(id)
    local api=C_Item or {}
    local name,link,_,_,_,_,_,_,_,art=T:Call(api.GetItemInfo or _G.GetItemInfo,id)
    local count=number(T:Call(api.GetItemCount or _G.GetItemCount,id,true))
    return {id=id,name=T:Text(name)~="" and name or "Item "..id,link=link,owned=count,
        icon=texture(art or T:Call(api.GetItemIconByID,id))}
end
local function inspect(row)
    local d={materials={},operation="Craft",link=row.link}
    if row.modern then
        local api=C_TradeSkillUI or {}
        local schema=object(T:Call(api.GetRecipeSchematic,row.id,false))
        local kind=Enum and Enum.TradeskillRecipeType or {}
        if not schema and api.GetRecipeSchematic then d.unavailable=true end
        if schema then
            local typeID=number(schema.recipeType)
            if typeID and typeID==kind.Enchant then d.operation="Enchant"
            elseif typeID and typeID==kind.Gathering then d.operation="Gather"
            elseif typeID and typeID==kind.Salvage then d.operation="Salvage" end
            if positive(schema.outputItemID) then
                local output=getItem(schema.outputItemID)
                d.link=output.link; d.icon=output.icon
            end
            d.made=positive(schema.quantityMin)
            for i,slot in ipairs(object(schema.reagentSlotSchematics) or {}) do
                local material={choices={},required=positive(slot.quantityRequired) or 1,
                    optional=H:Safe(slot.required) and slot.required==false,slot=number(slot.dataSlotIndex) or i}
                for _,reagent in ipairs(object(slot.reagents) or {}) do
                    local id=positive(reagent.itemID)
                    if id then
                        local item=getItem(id); item.reagent=reagent
                        material.choices[#material.choices+1]=item
                    end
                end
                d.materials[#d.materials+1]=material
            end
        end
        d.description=T:Text(T:Call(api.GetRecipeDescription,row.id,{}))
        d.source=T:Text(T:Call(api.GetRecipeSourceText,row.id))
        local remaining,_,charges,limit=T:Call(api.GetRecipeCooldown,row.id)
        if positive(limit) and number(charges) then d.charges=charges end
        if not positive(d.charges) then d.cooldown=positive(remaining) end
        local missing={}
        for _,requirement in ipairs(object(T:Call(api.GetRecipeRequirements,row.id)) or {}) do
            if not flag(requirement.met) and T:Text(requirement.name)~="" then missing[#missing+1]=requirement.name end
        end
        if #missing>0 then d.missing=table.concat(missing,", ") end
        if flag(T:Call(api.IsTradeSkillLinked)) or flag(T:Call(api.IsTradeSkillGuild)) then d.readonly=true end
    else
        local index=row.index
        local api=row.craft and "Craft" or "TradeSkill"
        local count=number(T:Call(_G["Get"..api.."NumReagents"],index)) or 0
        for i=1,count do
            local name,art,need,owned=T:Call(_G["Get"..api.."ReagentInfo"],index,i)
            local link=T:Call(_G["Get"..api.."ReagentItemLink"],index,i)
            local item={name=T:Text(name)~="" and name or "Reagent "..i,icon=texture(art),link=link,owned=number(owned),
                id=FS.modules.Vendor:ItemID(link)}
            d.materials[#d.materials+1]={choices={item},required=positive(need) or 1}
        end
        d.description=T:Text(T:Call(_G["Get"..api.."Description"],index))
        if not row.craft then
            d.made=positive(T:Call(_G.GetTradeSkillNumMade,index))
            d.cooldown=positive(T:Call(_G.GetTradeSkillCooldown,index))
            d.readonly=flag(T:Call(_G.IsTradeSkillLinked))
        end
    end
    return d
end

local function targetsItem(d)
    return d.operation=="Enchant" or d.operation=="Salvage"
end
local function targetItems(row,d)
    local result={}
    local api=C_TradeSkillUI or {}
    local salvage=d.operation=="Salvage"
    local items,allowed
    if salvage then
        local ids=object(T:Call(api.GetSalvagableItemIDs,row.id))
        if not ids then return result end
        allowed={}
        for _,id in ipairs(ids) do if positive(id) then allowed[id]=true end end
        items=T:Call(api.GetCraftingTargetItems,ids)
    else items=T:Call(api.GetEnchantItems,row.id) end
    for _,entry in ipairs(object(items) or {}) do
        local guid=object(entry) and entry.itemGUID or entry
        local loc=T:Call(C_Item and C_Item.GetItemLocation,guid)
        local link=loc and T:Call(C_Item and C_Item.GetItemLink,loc)
        local id=loc and positive(T:Call(C_Item and C_Item.GetItemID,loc))
        if loc and T:Text(guid)~="" and T:Text(link)~="" and (not salvage or id and allowed[id] and T:Call(loc.IsBagAndSlot,loc)) then
            result[#result+1]={id=guid,loc=loc,link=link,name=link}
        end
    end
    return result
end
local function chosen(f,slot,i)
    if #slot.choices==1 and not slot.optional then return slot.choices[1] end
    for _,choice in ipairs(slot.choices) do if f.choices[i]==choice.id then return choice end end
end
-- Copy choices onto the plan. The recipe view recycles its rows and indexes
-- when the filter, material page or profession changes.
local function plannedRecipe(view,f)
    local row=liveRecipe(view,f.selected)
    if row and row.modern and f.details then
        row.selectedReagents={}
        for i,slot in ipairs(f.details.materials) do
            local item=chosen(f,slot,i)
            if item then row.selectedReagents[slot.slot]=item.id end
        end
    end
    return row
end
local function quantity(f)
    local n=tonumber(f.amount:GetText())
    if positive(n) and n<=1000 and n%1==0 then return n end
end
-- The recipe count does not account for the selected alternatives or extras.
-- Multiple slots may draw on the same stack.
local function materialLimit(f,d)
    local totals,limit,short={},1000
    for i,slot in ipairs(d.materials) do
        local item=chosen(f,slot,i)
        if item and item.owned then
            local key=item.id or item
            totals[key]=(totals[key] or 0)+slot.required
            local available=math.floor(item.owned/totals[key])
            if available<limit then limit,short=available,item end
        end
    end
    return limit,short
end
local function check(f,row,d,n)
    if not row.learned then return "This recipe has not been learned." end
    if d.readonly then return "This recipe belongs to another player." end
    if d.unavailable then return "Waiting for recipe details." end
    if row.blocked or d.operation=="Gather" then return "This entry is for reference only." end
    if d.missing then return "Requires "..d.missing.."." end
    if d.cooldown then return "Ready in "..math.ceil(d.cooldown).."s." end
    if not n then return "Enter a whole number from 1 to 1000." end
    if d.charges and n>d.charges then return "Available charges  "..d.charges end
    if (row.craft or targetsItem(d)) and n~=1 then return "Choose one cast at a time." end
    if row.count and row.count<n then return "Not enough materials or requirements missing." end
    local limit,short=materialLimit(f,d)
    if limit<n then return "Not enough "..short.name.."." end
    local allocation={}
    for i,slot in ipairs(d.materials) do
        local item=chosen(f,slot,i)
        if item then
            if slot.optional or #slot.choices>1 then
                allocation[#allocation+1]={reagent=item.reagent,dataSlotIndex=slot.slot,quantity=slot.required}
            end
        elseif slot.optional and f.choices[i] then return "Optional material changed. Select it again."
        elseif not slot.optional and #slot.choices>1 then return "Choose materials for each open slot." end
    end
    if targetsItem(d) and not f.target then return "Choose the item to "..lower(d.operation).."." end
    if not row.count and not row.craft then return "Availability unknown. Refresh the profession." end
    local fn
    if row.modern then
        if d.operation=="Enchant" then fn=C_TradeSkillUI.CraftEnchant
        elseif d.operation=="Salvage" then fn=C_TradeSkillUI.CraftSalvage
        else fn=C_TradeSkillUI.CraftRecipe end
    elseif row.craft then fn=_G.DoCraft else fn=_G.DoTradeSkill end
    if not fn then return "Crafting is unavailable on this client." end
    return nil,fn,allocation
end
local function craft(view)
    local f=view.recipes
    if not view:IsShown() or view.page.key~="recipes" or InCombatLockdown() then return end
    local row=liveRecipe(view,f.selected)
    if not row then f.status:SetText("Recipe changed. Select it again."); view:Refresh(); return end
    local n=quantity(f)
    local d=inspect(row)
    if not f.details or f.details.operation~=d.operation then
        f.status:SetText("Recipe changed. Select it again."); view:Refresh(); return
    end
    local reason,fn,reagents=check(f,row,d,n)
    if reason then f.status:SetText(reason); return end
    local ok,result
    if targetsItem(d) then
        local location
        for _,item in ipairs(targetItems(row,d)) do if item.id==f.target then location=item.loc; break end end
        if not location or (d.operation=="Enchant" and T:Call(C_TradeSkillUI.IsEnchantTargetValid,row.id,f.target,reagents)==false) then
            f.confirm=nil
            f.status:SetText("Target changed. Select it again."); return
        end
        if d.operation=="Salvage" then
            if f.confirm~=f.target then
                f.confirm=f.target; f.status:SetText("The selected item will be consumed. Click again to confirm.")
                f.craft:SetText("Confirm salvage"); return
            end
            f.confirm=nil; f.craft:SetText("Salvage")
            ok,result=pcall(fn,row.id,1,location,reagents)
        else ok,result=pcall(fn,row.id,1,reagents,location) end
    elseif row.modern then ok,result=pcall(fn,row.id,n,reagents)
    elseif row.craft then ok,result=pcall(fn,row.index)
    else ok,result=pcall(fn,row.index,n) end
    f.amount:ClearFocus()
    f.status:SetText(ok and H:Safe(result) and result~=false and "Request sent to WoW." or "This recipe cannot be crafted now.")
end

local drawDetails
local function stopCooldown(f)
    if f.timer and f.timer.Cancel then f.timer:Cancel() end
    f.timer=nil; f.cooldownToken=nil
end
local function toggleFlag(view,tracked)
    if not view:IsShown() or InCombatLockdown() then return end
    local f=view.recipes
    local api=C_TradeSkillUI
    local row=liveRecipe(view,f.selected)
    if not api or not row or not row.modern or not row.learned then view:Refresh(); return end
    if tracked then
        local current=T:Call(api.IsRecipeTracked,row.id,false)
        if current~=nil and current==f.tracked then T:Call(api.SetRecipeTracked,row.id,not current,false) end
    else
        local current=T:Call(api.IsRecipeFavorite,row.id)
        if current~=nil and current==f.favorite then T:Call(api.SetRecipeFavorite,row.id,not current) end
    end
    view:Refresh()
end
local function chooseItem(f,slot,index,button)
    local list=index==0 and targetItems(f.selected,f.details) or slot.choices
    local current=index==0 and f.target or f.choices[index]
    local first=1
    for i,entry in ipairs(list) do if entry.id==current then first=i+1; break end end
    local id=list[first] and list[first].id
    if index==0 then
        f.target=id
        if id then button.link=list[first].link else button.link=nil end
    else f.choices[index]=id end
    drawDetails(f)
end
local function drawAmounts(f)
    f.confirm=nil
    local row,d=f.selected,f.details
    if not row or not d then return end
    local n=quantity(f)
    for i,b in ipairs(f.materials) do
        local index=(f.materialPage-1)*6+i
        local slot=d.materials[index]
        b:SetShown(slot~=nil); b.index=index
        if slot then
            local item=chosen(f,slot,index)
            local need=slot.required*(n or 1)
            local text=item and (item.owned or "?").." / "..need.." required" or #slot.choices.." options"
            if not item and #slot.choices==0 then text="Requires "..need end
            b.name:SetText(item and item.name or slot.optional and "Optional" or #slot.choices>1 and "Choose material" or "Other reagent")
            b.icon:SetTexture(item and item.icon or 134400)
            b.link=item and item.link
            b.help=(slot.optional or #slot.choices>1) and "Click to cycle material choices." or nil
            b.note:SetText(text)
            if item and item.owned and item.owned<need then b.note:SetTextColor(1,.48,.41)
            else b.note:SetTextColor(.72,.79,.9) end
        end
    end
    local reason=check(f,row,d,n)
    f.craft:SetEnabled(reason==nil); f.craft:SetText(d.operation)
    f.status:SetText(reason or ("Ready to "..lower(d.operation).."  ×"..n))
    f.plan:SetEnabled(n~=nil)
end
drawDetails=function(f)
    stopCooldown(f)
    local row=f.selected
    f.detail:SetShown(row~=nil); f.empty:SetShown(not row)
    if not row then f.details=nil; return end
    local d=inspect(row); f.details=d
    local api=C_TradeSkillUI
    f.tracked=nil; f.favorite=nil
    if api and row.modern and row.learned and not d.readonly then
        if api.SetRecipeTracked then f.tracked=T:Call(api.IsRecipeTracked,row.id,false) end
        if api.SetRecipeFavorite then f.favorite=T:Call(api.IsRecipeFavorite,row.id) end
    end
    f.track:SetShown(f.tracked~=nil); f.track:SetText(f.tracked and "Untrack" or "Track")
    f.star:SetShown(f.favorite~=nil); f.star:SetText(f.favorite and "Unfavorite" or "Favorite")
    local width=(f.tracked~=nil or f.favorite~=nil) and 275 or 392
    f.title:SetWidth(width); f.note:SetWidth(width)
    f.title:SetText(row.name)
    f.output.icon:SetTexture(d.icon and d.icon~=134400 and d.icon or row.icon)
    f.output.link=d.link
    local count=row.count and ("Available  "..row.count) or ""
    f.note:SetText(count..(d.made and ("    Yield  "..d.made) or "")..(row.difficulty and ("    "..(ranks[row.difficulty] or "")) or ""))
    local info=not row.learned and d.source~="" and d.source or d.description
    if d.missing then info="Requires "..d.missing..". "..(info or "") end
    if d.cooldown then
        local token={}
        f.cooldownToken=token
        local function ready()
            if f.cooldownToken==token and f.selected and f:IsShown() and not InCombatLockdown() then
                f.timer=nil; f.details=inspect(f.selected); drawAmounts(f)
            end
        end
        if C_Timer.NewTimer then f.timer=C_Timer.NewTimer(d.cooldown+.1,ready) else C_Timer.After(d.cooldown+.1,ready) end
    end
    f.description:SetText(info or ""); H:SetHelp(f.description,info~="" and info or nil)
    local pages=math.max(1,math.ceil(#d.materials/6))
    f.materialPage=math.min(f.materialPage,pages)
    f.sheet:SetText("Materials"..(pages>1 and "   "..f.materialPage.." / "..pages or ""))
    f.prevMat:SetShown(pages>1); f.nextMat:SetShown(pages>1)
    f.prevMat:SetEnabled(f.materialPage>1); f.nextMat:SetEnabled(f.materialPage<pages)
    f.none:SetShown(#d.materials==0)
    f.targetButton:SetShown(targetsItem(d))
    if targetsItem(d) then
        local selected
        for _,item in ipairs(targetItems(row,d)) do if item.id==f.target then selected=item; break end end
        if not selected then f.target=nil end
        f.targetButton:SetText(selected and selected.name or "Select target")
        H:SetHelp(f.targetButton,(selected and selected.name.."\n" or "").."Click to cycle eligible items.")
    end
    drawAmounts(f)
end
local function selectRecipe(view,row)
    local f=view.recipes
    if row and row.header then
        local current=liveRecipe(view,row)
        if current then
            if row.craft then T:Call(_G.ExpandCraftSkillLine,row.index)
            else T:Call(_G.ExpandTradeSkillSubClass,row.index) end
        end
        view:Refresh(); return
    end
    local key=row and row.key
    if key~=view.recipeKey then
        f.selected=nil; f.details=nil
        f.materialPage=1; f.choices={}; f.target=nil
        f.amount:SetText("1"); f.amount:ClearFocus()
    end
    view.recipeKey=key; f.selected=row
    for _,button in ipairs(f.rows) do B:StorageHighlight(button,row and row==button.recipe or false,false) end
    drawDetails(f)
end
local function drawList(view,delta)
    local f=view.recipes
    if not f.filtered then return end
    local size=#f.rows
    local pages=math.max(1,math.ceil(#f.filtered/size))
    f.page=math.min(pages,math.max(1,f.page+delta))
    f.previous:SetEnabled(f.page>1); f.next:SetEnabled(f.page<pages)
    f.counter:SetText(f.page.." / "..pages.."    ·    "..#f.filtered)
    local selected,first
    for i,b in ipairs(f.rows) do
        local row=f.filtered[(f.page-1)*size+i]
        b.recipe=row; b:SetShown(row~=nil)
        if row then
            b.name:SetText(row.name); b.icon:SetTexture(row.icon); b.link=row.link
            local note=row.header and "Expand group" or not row.learned and "Unlearned" or row.count and ("Available  "..row.count) or "Learned"
            b.note:SetText(note..(row.difficulty and ("    "..(ranks[row.difficulty] or "")) or ""))
            if not row.header then first=first or row end
            if view.recipeKey==row.key then selected=row end
        end
    end
    selectRecipe(view,selected or first)
end
local filters={"Learned","Craftable","Skill-ups","All recipes","Favorites"}
local function filter(view)
    local f=view.recipes
    local query=lower(f.search:GetText()):match("^%s*(.-)%s*$")
    f.hint:SetShown(f.search:GetText()==""); f.filter:SetText(filters[f.mode])
    if not f.data then return end
    local rows={}
    local selected
    for _,row in ipairs(f.data) do
        if (row.header or f.mode==4 or row.learned and (f.mode==1 or
            f.mode==5 and row.modern and flag(T:Call(C_TradeSkillUI and C_TradeSkillUI.IsRecipeFavorite,row.id)) or
            f.mode==2 and positive(row.count) and not row.blocked or
            f.mode==3 and row.difficulty and row.difficulty<3 and row.skillup)) and
            (query=="" or lower(row.name):find(query,1,true)) then
            rows[#rows+1]=row
            if row.key==view.recipeKey then selected=#rows end
        end
    end
    f.filtered=rows; f.page=selected and math.ceil(selected/#f.rows) or 1
    drawList(view,0)
end

local function createRecipes(view,host)
    local f=frame(host,0,0,880,472); view.recipes=f
    f.page=1; f.mode=1; f.materialPage=1; f.rows={}; f.materials={}
    f.search=T:Edit(f,14,-14,202); T:SearchField(f.search); f.search.fsFontLimit=17; FS:ApplyFont(f.search,13)
    f.hint=P:Label(f.search,"Search recipes",38,7,154,12,14)
    f.search:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    f.search:SetScript("OnTextChanged",function() filter(view) end)
    P:Button(f,"×",222,14,30,function() f.search:SetText(""); f.search:ClearFocus(); filter(view) end)
    f.filter=P:Button(f,filters[1],258,14,111,function()
        local n=view.trade and view.trade.mode=="modern" and C_TradeSkillUI.IsRecipeFavorite and #filters or #filters-1
        f.mode=f.mode%n+1; filter(view)
    end)
    H:SetHelp(f.filter,"Cycle learned, craftable, skill-ups, all recipes and available favorites.")
    for i=1,8 do
        f.rows[i]=card(f,14,54+(i-1)*46,355,42,function(b) selectRecipe(view,b.recipe) end)
    end
    f:EnableMouseWheel(true); f:SetScript("OnMouseWheel",function(_,delta) drawList(view,delta>0 and -1 or 1) end)
    f.previous=P:Button(f,"Previous",14,427,100,function() drawList(view,-1) end)
    f.next=P:Button(f,"Next",269,427,100,function() drawList(view,1) end)
    f.counter=P:Label(f,"",116,434,151,13,16,true); f.counter:SetJustifyH("CENTER")
    f.empty=P:Label(f,"No matching recipes. Try a different filter or choose another profession.",411,112,413,15,17,true)
    f.empty:SetWordWrap(true)
    local d=frame(f,383,14,483,443,"section"); f.detail=d
    f.output=CreateFrame("Button",nil,d); f.output:SetPoint("TOPLEFT",15,-12); f.output:SetSize(48,48)
    f.output.icon=icon(f.output,0,0,48)
    f.output:SetScript("OnEnter",function(b)
        if not f.selected then return end
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
        if b.link and GameTooltip.SetHyperlink then GameTooltip:SetHyperlink(b.link)
        elseif f.selected.modern and GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(f.selected.id)
        else GameTooltip:AddLine(f.selected.name) end
        GameTooltip:Show()
    end)
    f.output:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.output:SetScript("OnClick",function(b)
        if b.link and _G.HandleModifiedItemClick then _G.HandleModifiedItemClick(b.link) end
    end)
    f.title=P:Label(d,"",75,14,392,17,19,true); f.note=P:Label(d,"",75,40,392,13,15)
    f.track=P:Button(d,"Track",358,9,108,function() toggleFlag(view,true) end); f.track:SetHeight(26)
    f.star=P:Button(d,"Favorite",358,38,108,function() toggleFlag(view,false) end); f.star:SetHeight(26)
    f.description=P:Label(d,"",15,68,451,12,14); f.description:SetWordWrap(true)
    f.description:SetHeight(38); f.description:SetJustifyV("TOP")
    f.sheet=P:Label(d,"",15,116,174,13,15,true)
    f.targetButton=P:Button(d,"Select target",190,108,193,function(b) chooseItem(f,nil,0,b) end)
    f.prevMat=P:Button(d,"<",391,108,34,function() f.materialPage=math.max(1,f.materialPage-1); drawDetails(f) end)
    f.nextMat=P:Button(d,">",432,108,34,function() f.materialPage=f.materialPage+1; drawDetails(f) end)
    f.none=P:Label(d,"No materials listed for this recipe.",15,162,450,13)
    for i=1,6 do
        local x,y=(i-1)%2,math.floor((i-1)/2)
        f.materials[i]=card(d,15+x*229,148+y*50,222,45,function(b)
            local slot=f.details and f.details.materials[b.index]
            if slot and (#slot.choices>1 or slot.optional) then chooseItem(f,slot,b.index,b)
            elseif b.link and _G.HandleModifiedItemClick then _G.HandleModifiedItemClick(b.link) end
        end)
    end
    f.status=P:Label(d,"",15,308,451,13,15); f.status:SetWordWrap(true); f.status:SetHeight(38); f.status:SetJustifyV("TOP")
    f.amount=T:Edit(d,57,-351,70); f.amount.fsFontLimit=16; FS:ApplyFont(f.amount,14)
    f.amount:SetMaxLetters(4); f.amount:SetText("1")
    if f.amount.SetNumeric then f.amount:SetNumeric(true) end
    f.amount:SetScript("OnTextChanged",function() drawAmounts(f) end)
    f.amount:SetScript("OnEnterPressed",function(b) b:ClearFocus() end)
    local function adjust(n) f.amount:SetText(tostring(math.min(1000,math.max(1,n)))); drawAmounts(f) end
    f.less=P:Button(d,"−",15,351,36,function() adjust((quantity(f) or 1)-1) end)
    f.more=P:Button(d,"+",133,351,36,function() adjust((quantity(f) or 0)+1) end)
    f.max=P:Button(d,"Max",175,351,62,function()
        local row,details=f.selected,f.details
        if not row or not details then return end
        if row.craft or targetsItem(details) then adjust(1); return end
        local limit=materialLimit(f,details)
        adjust(math.min(limit,row.count or 1,details.charges or 1000))
    end)
    f.craft=P:Button(d,"Craft",247,351,220,function() craft(view) end)
    f.plan=P:Button(d,"Plan materials",15,397,220,function()
        local row=plannedRecipe(view,f)
        if row and quantity(f) then tool(view,"Professions",nil,row,quantity(f)) else view:Refresh() end
    end)
    f.shopping=P:Button(d,"Add missing to shopping",247,397,220,function()
        local row=plannedRecipe(view,f)
        if not row or not quantity(f) or not FS.Context:Allowed() then return end
        local m=FS.modules.Professions
        m:ClearPlan(); m.recipeView=1; m:OnSelect(row,quantity(f),true)
        m:AddPlanToShopping(); f.status:SetText(m.status)
        if m.window and m.window:IsShown() then m:Refresh() end
    end)
end

local function render(view,host,page)
    local recipes=page.key=="recipes"
    if view.book then view.book:SetShown(not recipes) end
    if view.recipes then
        view.recipes:SetShown(recipes)
        if not recipes then stopCooldown(view.recipes); view.recipes.confirm=nil end
    end
    if recipes then
        if not view.recipes then createRecipes(view,host) end
        local f=view.recipes
        if view.tradeChanged then
            f.data=nil; f.mode=1; f.search:SetText(""); f.amount:SetText("1")
            view.tradeChanged=nil
        end
        view.badge:SetText(skillText(view.trade))
        f.data=listRecipes(view.trade); filter(view)
    else
        if not view.book then createBook(view,host) end
        showBook(view)
    end
end
P:Register("Professions",{
    title="Professions",owner="Professions",icon="Professions",pages=pages,custom=render,
    events={"SKILL_LINES_CHANGED","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED","TRADE_SKILL_DETAILS_UPDATE",
        "TRADE_SKILL_ITEM_UPDATE","CRAFT_UPDATE","BAG_UPDATE_DELAYED","SPELLS_CHANGED","TRACKED_RECIPE_UPDATE","TRADE_SKILL_FAVORITES_CHANGED"},
    event=function(view,event)
        if event=="BAG_UPDATE_DELAYED" and view.page and view.page.key~="recipes" then return false end
        if not view.trade and (event=="TRADE_SKILL_LIST_UPDATE" or event=="TRADE_SKILL_DATA_SOURCE_CHANGED" or event=="CRAFT_UPDATE")
            and source() then view:Select("recipes"); return false end
    end,
    leave=function(view)
        view.trade=nil; view.recipeKey=nil
        local f=view.recipes
        if f then
            stopCooldown(f)
            f.data=nil; f.filtered=nil; f.selected=nil; f.details=nil; f.target=nil; f.choices=nil; f.confirm=nil
            f.search:ClearFocus(); f.amount:ClearFocus()
            for _,b in ipairs(f.rows) do b.recipe=nil end
        end
    end,
})
