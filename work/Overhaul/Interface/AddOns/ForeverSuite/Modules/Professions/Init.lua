local _,FS=...
local T=FS.Tools
local P=T:Module("Professions","professions",FS.L.M_PROFESSIONS_PROFESSIONS,FS.L.M_PROFESSIONS_BROWSE_THE_OPEN_PROFESSION_S_RECIPES,{craftableOnly=false,showCounts=true,sort="Original",missingOnly=false,countAltStock=false,expandSubrecipes=false},{"TRADE_SKILL_SHOW","TRADE_SKILL_LIST_UPDATE","TRADE_SKILL_DATA_SOURCE_CHANGED","TRADE_SKILL_CLOSE","CRAFT_SHOW","CRAFT_UPDATE","BAG_UPDATE_DELAYED","SKILL_LINES_CHANGED"})
P.options={{key="craftableOnly",label=FS.L.M_PROFESSIONS_ONLY_SHOW_CRAFTABLE_RECIPES},{key="showCounts",label=FS.L.M_PROFESSIONS_SHOW_CRAFTABLE_QUANTITY},{key="sort",label=FS.L.M_PROFESSIONS_RECIPE_ORDER,values={"Original","Name","Craftable"}},{key="missingOnly",label=FS.L.M_PROFESSIONS_ONLY_SHOW_MISSING_MATERIALS},{key="countAltStock",label=FS.L.M_PROFESSIONS_COUNT_LAST_SEEN_ALT_STOCK_FOR},{key="expandSubrecipes",label=FS.L.M_PROFESSIONS_EXPAND_LEARNED_INTERMEDIATE_RECIPES}}
FS.defaults.professions.customRecipes=true
table.insert(P.options,{key="customRecipes",label="Use FS2 crafting window",help="Turn off to keep the WoW recipe window and addon controls such as Craft Journal. The FS2 profession book stays available."})
local recipeViews={"Recipes","Skill-ups","Market",FS.L.M_PROFESSIONS_RECIPE_BOOK,FS.L.M_PROFESSIONS_LEVEL_ROUTES}
local difficultyLabels={[0]="Orange",[1]="Yellow",[2]="Green"}
local legacyDifficulty={optimal=0,medium=1,easy=2}
local function whole(value)
    return T:Number(value) and value>0 and value%1==0
end
function P:UnitPrice(prices,id)
    local A=FS.modules.AuctionHouse
    local observation=prices[id]
    local price=A and A.PriceOf(observation) or nil
    if observation and A.KindOf(observation)=="per item" and T:Number(price) and price>0 then
        return price
    end
end
local function money(amount)
    return FS.modules.Vendor:Money(math.abs(amount))
end
function P:RecipeValue(row,prices)
    local cost,output,copies=0,nil,nil
    local function add(id,quantity)
        if not whole(id) or not whole(quantity) then return false end
        local price=self:UnitPrice(prices,id)
        if not price then return false end
        cost=cost+price*quantity
        return cost<=100000000000
    end
    if row.modern then
        local api=C_TradeSkillUI
        local schema=T:Call(api and api.GetRecipeSchematic,row.id,false)
        if type(schema)~="table" or type(schema.reagentSlotSchematics)~="table" then return end
        if T:Number(schema.recipeType) and schema.recipeType~=1 and schema.recipeType~=3 then return end
        for _,slot in ipairs(schema.reagentSlotSchematics) do
            if slot.required~=false then
                local reagent=type(slot.reagents)=="table" and #slot.reagents==1 and slot.reagents[1]
                if not reagent or not add(reagent.itemID,slot.quantityRequired) then return end
            end
        end
        output,copies=schema.outputItemID,schema.quantityMin
    else
        local getCount=row.craft and GetCraftNumReagents or GetTradeSkillNumReagents
        local getInfo=row.craft and GetCraftReagentInfo or GetTradeSkillReagentInfo
        local getLink=row.craft and GetCraftReagentItemLink or GetTradeSkillReagentItemLink
        local count=T:Call(getCount,row.index)
        if not T:Number(count) or count<0 then return end
        for i=1,count do
            local _,_,quantity=T:Call(getInfo,row.index,i)
            local id=FS.modules.Vendor:ItemID(T:Call(getLink,row.index,i))
            if not add(id,quantity) then return end
        end
        output=FS.modules.Vendor:ItemID(row.link)
        if not row.craft then copies=T:Call(GetTradeSkillNumMade,row.index) end
    end
    local sale=whole(output) and whole(copies) and self:UnitPrice(prices,output)
    local margin=sale and sale*copies<=100000000000 and sale*copies-cost or nil
    return cost,margin
end
function P:Build()
    self.rows={}; local API=C_TradeSkillUI; local db=self:Data()
    local enumerate=API and (API.GetAllRecipeIDs or API.GetFilteredRecipeIDs)
    local view=self.recipeView or 1
    if view==5 then self:BuildLevelRoutes(); return end
    local references=view==4 and not self.materials and self:RecipeReferences()
    local prices=(view==2 or view==3) and not self.materials and FS.modules.AuctionHouse:Prices()
    local function addRecipe(row)
        if view==2 and row.difficulty==nil then return end
        if view~=4 and db.craftableOnly and row.count<=0 then return end
        local caption=row.name
        if view==4 then
            local base=row.learned==false and FS.L.WORD_UNLEARNED or FS.L.WORD_LEARNED
            caption="["..base.."] "..caption
            local source=row.modern and T:Text(T:Call(API.GetRecipeSourceText,row.id))
            if (not source or source=="") and row.modern and references then
                source=self:KnownRecipeSource(references[row.id])
            end
            if source and source~="" then row.detailLine=source; row.searchText=caption.." "..source end
        elseif db.showCounts then
            caption=caption..FS.L.M_PROFESSIONS_CRAFTABLE..row.count
        end
        if view==2 then caption=caption.." | "..difficultyLabels[row.difficulty] end
        if prices then
            row.cost,row.margin=self:RecipeValue(row,prices)
            if row.cost~=nil then
                row.detailLine=FS.L.M_PROFESSIONS_COST..money(row.cost)..FS.L.M_PROFESSIONS_PER_CRAFT
                caption=caption.." | "..row.detailLine
            elseif view==3 then
                caption=caption..FS.L.M_PROFESSIONS_PRICE_UNAVAILABLE
            end
            if view==3 and row.margin~=nil then
                local margin=(row.margin<0 and "-" or "+")..money(row.margin)
                caption=row.name.." | "..margin..FS.L.M_PROFESSIONS_BEFORE_FEES
                row.detailLine=row.detailLine.." | "..margin..FS.L.M_PROFESSIONS_BEFORE_FEES
            end
        end
        row.text=caption
        self.rows[#self.rows+1]=row
    end
    if self.materials then
        self:SyncPlanOptions()
        for _,row in ipairs(self.expanded and self.expanded.rows or self.materials) do
            local owned=T:Number(row.owned) and row.owned or 0
            if not db.missingOnly or owned<(row.required or 0) then
                self.rows[#self.rows+1]=row
            end
        end
    elseif enumerate and API.GetRecipeInfo then
        for _,id in ipairs(T:Call(enumerate) or {}) do
            local info=T:Call(API.GetRecipeInfo,id)
            if type(info)=="table" and T:Text(info.name)~="" and FS.HUD:Safe(info.learned) and (info.learned or view==4) then
                local count=T:Call(API.GetCraftableCount,id) or info.numAvailable
                count=T:Number(count) and count or 0
                local difficulty=info.relativeDifficulty
                if not T:Number(difficulty) or not difficultyLabels[difficulty]
                    or not FS.HUD:Safe(info.canSkillUp) or info.canSkillUp==false
                    or not FS.HUD:Safe(info.disabled) or info.disabled==true then difficulty=nil end
                addRecipe({id=id,name=info.name,count=count,learned=info.learned==true,
                    difficulty=difficulty,modern=true})
            end
        end
    else
        for i=1,(T:Call(GetNumTradeSkills) or 0) do
            local name,kind,count=T:Call(GetTradeSkillInfo,i)
            if name and kind~="header" then
                addRecipe({id="trade:"..i,index=i,name=name,count=T:Number(count) and count or 0,
                    difficulty=legacyDifficulty[kind],link=T:Call(GetTradeSkillItemLink,i)})
            end
        end
        for i=1,(T:Call(GetNumCrafts) or 0) do
            local name,sub,kind,count=T:Call(GetCraftInfo,i)
            if name and kind~="header" then
                addRecipe({id="craft:"..i,index=i,craft=true,name=name,count=T:Number(count) and count or 0,
                    difficulty=legacyDifficulty[kind],link=T:Call(GetCraftItemLink,i)})
            end
        end
    end
    if not self.materials and (view~=1 or db.sort~="Original") then table.sort(self.rows,function(a,b)
        if view==2 then
            if a.difficulty~=b.difficulty then return a.difficulty<b.difficulty end
            if (a.count>0)~=(b.count>0) then return a.count>0 end
            if a.cost~=b.cost then return (a.cost or math.huge)<(b.cost or math.huge) end
        elseif view==3 then
            if a.margin~=b.margin then return (a.margin or -math.huge)>(b.margin or -math.huge) end
        end
        if db.sort=="Craftable" and a.count~=b.count then return a.count>b.count end
        if a.name~=b.name then return a.name<b.name end
        return tostring(a.id)<tostring(b.id)
    end) end
    self.status=self.materials and (FS.L.M_PROFESSIONS_MATERIALS_FOR..(self.quantity or 1)..FS.L.M_PROFESSIONS_CRAFTS_ENTER_A_QUANTITY_THEN_CLICK) or FS.L.M_PROFESSIONS_OPEN_A_PROFESSION_IN_THE_GAME
    if self.materials and db.expandSubrecipes then
        if self.expanded then
            self.status=FS.L.M_PROFESSIONS_INTERMEDIATE_CRAFTS_ARE_LISTED_IN_ORDER
        else
            self.status=FS.L.M_PROFESSIONS_INTERMEDIATE_PLANNING_IS_UNAVAILABLE_FOR_THIS
        end
    end
    if self.materials and self.planRecipe and self.planRecipe.detailLine then
        self.status=self.planRecipe.detailLine..". "..self.status
    elseif not self.materials and view==2 then
        local best=self.rows[1]
        self.status=best and (FS.L.M_PROFESSIONS_TRY..best.name..FS.L.M_PROFESSIONS_FIRST_ORDERED_BY_SKILL_UP_COLOR)
            or FS.L.M_PROFESSIONS_OPEN_A_PROFESSION_WITH_LEARNED_RECIPES
    elseif not self.materials and view==3 then
        self.status=FS.L.M_PROFESSIONS_ESTIMATES_PER_CRAFT_USE_SAVED_UNIT
    elseif not self.materials and view==4 then
        self.status=FS.L.M_PROFESSIONS_SEARCH_RECIPES_EXPOSED_BY_THE_OPEN
    end
    if not GetNumTradeSkills and not GetNumCrafts and not enumerate then self.status=FS.L.M_PROFESSIONS_RECIPE_ENUMERATION_IS_NOT_EXPOSED_BY end
end
local function ownedItem(id,bank)
    return T:Call(C_Item and C_Item.GetItemCount,id,bank) or T:Call(GetItemCount,id,bank)
end
-- One snapshot per distinct ingredient, shared by repeated slots and nested recipes.
local function inventory(self)
    local data=FS.modules.AuctionHouse:Data()
    local now=T:Call(time)
    return {bank=data.countBank,alts=self:Data().countAltStock,items={},now=T:Number(now) and now or nil}
end
local function ingredient(plan,id)
    if not plan.items[id] then
        local item={same=0,other=0,now=plan.now}
        FS.Extensions:ObservedStock(id,false,item)
        local n=ownedItem(id,plan.bank)
        if T:Number(n) and n>=0 and n%1==0 then item.owned=n end
        item.allowed=plan.alts and item.owned and item.same or 0
        plan.items[id]=item
    end
    return plan.items[id]
end
local function age(stamp,now)
    if not T:Number(now) or not stamp or stamp<=0 or now<stamp then return "age unknown" end
    local seconds=now-stamp
    if seconds<60 then return "just now" end
    if seconds<3600 then return math.floor(seconds/60).."m ago" end
    if seconds<86400 then return math.floor(seconds/3600).."h ago" end
    return math.floor(seconds/86400).."d ago"
end
local function showStock(row,item,credit)
    if not item or item.same+item.other==0 then return end
    row.altCredit=credit
    row.text=row.text.." | Alts: "..credit.." counted"
    local lines={"Shopping credit from alt bags: "..credit}
    if item.same>0 then
        lines[#lines+1]="This realm: "..item.same.." (oldest record: "..age(item.sameTime,item.now)..")"
    end
    if item.other>0 then
        lines[#lines+1]="Other realms: "..item.other.." (excluded, oldest record: "..age(item.otherTime,item.now)..")"
    end
    if credit>0 then lines[#lines+1]="Verify the recorded stock and transfer it before crafting." end
    row.detailLine=table.concat(lines,"\n")
end
function P:ExpandPlan(root,materials,plan)
    local api=C_TradeSkillUI
    local enumerate=api and (api.GetAllRecipeIDs or api.GetFilteredRecipeIDs)
    if not root.modern or not enumerate or not api.GetRecipeSchematic then return end
    local recipes={}
    for _,id in ipairs(T:Call(enumerate) or {}) do
        local info=T:Call(api.GetRecipeInfo,id)
        if id~=root.id and type(info)=="table" and FS.HUD:Safe(info.learned) and info.learned then
            local schema=T:Call(api.GetRecipeSchematic,id,false)
            if schema and whole(schema.outputItemID) and whole(schema.quantityMin) and type(schema.reagentSlotSchematics)=="table" then
                local inputs={}
                for _,slot in ipairs(schema.reagentSlotSchematics) do
                    if slot.required~=false then
                        local reagent=slot.reagents and #slot.reagents==1 and slot.reagents[1]
                        if not reagent or not whole(reagent.itemID) or not whole(slot.quantityRequired) then inputs=nil; break end
                        inputs[#inputs+1]={id=reagent.itemID,count=slot.quantityRequired}
                    end
                end
                if inputs and #inputs>0 then
                    local item=schema.outputItemID
                    if recipes[item]==nil then
                        recipes[item]={yield=schema.quantityMin,inputs=inputs,name=T:Text(info.name)}
                    else recipes[item]=false end
                end
            end
        end
    end
    plan=plan or inventory(self)
    local result={rows={},goals={},missing={},credits={},skipped=false}
    local stock,active={},{}
    local steps=0
    local function requireItem(id,count,depth)
        steps=steps+1
        if steps>500 or count>100000 or depth>16 then return false end
        local item=ingredient(plan,id)
        if not item.owned then return false end
        if stock[id]==nil then stock[id]=item.owned+item.allowed end
        local used=math.min(stock[id],count)
        stock[id]=stock[id]-used; count=count-used
        -- Spend personal stock first. Crafted surplus never restores a spent alt credit.
        local credit=item.allowed-stock[id]
        if credit>(result.credits[id] or 0) then result.credits[id]=credit end
        if count==0 then return true end
        local recipe=recipes[id]
        if active[id] then return false end
        if not recipe then
            result.missing[id]=(result.missing[id] or 0)+count
            return true
        end
        active[id]=true
        local crafts=math.ceil(count/recipe.yield)
        for _,input in ipairs(recipe.inputs) do
            if not requireItem(input.id,input.count*crafts,depth+1) then return false end
        end
        active[id]=nil
        stock[id]=stock[id]+crafts*recipe.yield-count
        local name=recipe.name~="" and recipe.name or (FS.L.M_PROFESSIONS_ITEM..id)
        result.rows[#result.rows+1]={material=true,required=crafts,owned=0,text=FS.L.M_PROFESSIONS_CRAFT..crafts.." x "..name}
        return true
    end
    for _,row in ipairs(materials) do
        if row.choice or row.optional or not whole(row.id) then
            result.skipped=true
            result.rows[#result.rows+1]=row
        elseif whole(row.required) and not requireItem(row.id,row.required,0) then return end
    end
    local ids={}
    for id in pairs(stock) do
        if result.missing[id] or result.credits[id] then ids[#ids+1]=id end
    end
    table.sort(ids)
    for _,id in ipairs(ids) do
        local count,credit=result.missing[id],result.credits[id] or 0
        local item=plan.items[id]
        if count then
            local goal=item.owned+count
            if goal>100000 then return end
            result.goals[id]=goal
        end
        local name,link=T:Call(C_Item and C_Item.GetItemInfo,id)
        local action=count and FS.L.M_PROFESSIONS_STILL_NEED or "Transfer from alts: "
        local row={material=true,link=link,id=id,required=count or credit,owned=0,
            text=action..(count or credit).." x "..(T:Text(name)~="" and name or (FS.L.M_PROFESSIONS_ITEM..id))}
        showStock(row,item,credit)
        result.rows[#result.rows+1]=row
    end
    if #result.rows==0 then
        result.rows[1]={material=true,required=1,owned=0,text=FS.L.M_PROFESSIONS_ALL_REQUIRED_MATERIALS_ARE_AVAILABLE}
    end
    return result
end
function P:OnSelect(row,quantity,deferRefresh)
    if not deferRefresh and self.planRecipe~=row then self.contextFollowSelection=nil end
    if self.recipeView==5 then
        if row and row.profession then self:ShowLevelRoute(row.profession,"") end
        return
    end
    if not row or row.material then return end
    if not self.materials and self.window then
        self.recipeSearch=self.window.search:GetText()
        self.window.search:SetText("")
    end
    self.planRecipe=row
    self.quantity=quantity or 1
    local rows,plan={},inventory(self)
    local function add(name,link,id,required,owned,choice,optional)
        local need=(T:Number(required) and required or 0)*self.quantity
        local item=whole(id) and ingredient(plan,id)
        local credit=0
        if item and item.owned then
            owned=item.owned
            if not choice and not optional then
                -- Allocate each bag unit to just one required slot.
                local before=item.required or 0
                item.required=before+need
                credit=math.min(item.allowed,math.max(0,item.required-owned))
                    -math.min(item.allowed,math.max(0,before-owned))
                owned=math.max(0,owned-before)
            end
        end
        local material={material=true,link=link,id=id,required=need,owned=owned,choice=choice,optional=optional,
            text=(optional and FS.L.M_PROFESSIONS_OPTIONAL or choice and FS.L.M_PROFESSIONS_CHOOSE_ONE or "")..name..FS.L.M_PROFESSIONS_NEED..need..
                (T:Number(owned) and FS.L.M_PROFESSIONS_HAVE..owned or FS.L.M_PROFESSIONS_STOCK_UNKNOWN)}
        showStock(material,item,credit)
        rows[#rows+1]=material
    end
    if row.modern then
        local schema=T:Call(C_TradeSkillUI and C_TradeSkillUI.GetRecipeSchematic,row.id,false)
        local itemInfo=C_Item and C_Item.GetItemInfo or GetItemInfo
        for i,slot in ipairs(schema and schema.reagentSlotSchematics or {}) do
            local picks=row.selectedReagents
            local selected=picks and picks[T:Number(slot.dataSlotIndex) and slot.dataSlotIndex or i]
            local optional=slot.required==false
            if selected or not picks or not optional then
                local found=false
                for _,reagent in ipairs(slot.reagents or {}) do
                    if not selected or selected==reagent.itemID then
                        found=true
                        local id=whole(reagent.itemID) and reagent.itemID or nil
                        local name,link
                        if id then name,link=T:Call(itemInfo,id) end
                        add(name or (id and FS.L.M_PROFESSIONS_ITEM..id or FS.L.M_PROFESSIONS_UNKNOWN_REAGENT),
                            link,id,slot.quantityRequired,nil,
                            not selected and #slot.reagents>1,not selected and optional)
                        if selected then break end
                    end
                end
                if selected and not found then
                    -- Never silently substitute a different item on a bag-driven refresh.
                    add(FS.L.M_PROFESSIONS_UNKNOWN_REAGENT,nil,nil,slot.quantityRequired,nil,true,false)
                end
            end
        end
    else
        local getCount=row.craft and GetCraftNumReagents or GetTradeSkillNumReagents
        local getInfo=row.craft and GetCraftReagentInfo or GetTradeSkillReagentInfo
        local getLink=row.craft and GetCraftReagentItemLink or GetTradeSkillReagentItemLink
        for i=1,(T:Call(getCount,row.index) or 0) do
            local name,_,required,owned=T:Call(getInfo,row.index,i)
            if name then
                local link=T:Call(getLink,row.index,i)
                add(name,link,FS.modules.Vendor:ItemID(link),required,owned)
            end
        end
    end
    self.materials=rows
    plan.expand=self:Data().expandSubrecipes
    self.stockPlan=plan
    self.expanded=plan.expand and self:ExpandPlan(row,rows,plan) or nil
    self.page=1
    if not deferRefresh then self:Refresh() end
end
function P:ClearPlan(returnToResults)
    self.contextFollowSelection=nil
    local search=self.recipeSearch
    self.materials=nil; self.expanded=nil; self.planRecipe=nil; self.quantity=nil; self.selected=nil; self.page=1
    self.recipeSearch=nil
    self.stockPlan=nil
    if self.window and returnToResults and search then self.window.search:SetText(search) end
end
function P:SyncPlanOptions(checkStock)
    if not self.planRecipe then return end
    local plan,data=self.stockPlan,self:Data()
    local changed=not plan or plan.alts~=data.countAltStock or plan.expand~=data.expandSubrecipes
        or plan.bank~=FS.modules.AuctionHouse:Data().countBank
    -- A shopping click may precede BAG_UPDATE_DELAYED, or follow removal of an alt.
    -- Only revisit the learned recipe tree if the inputs really changed.
    if checkStock and not changed then
        local fresh=inventory(self)
        for id,old in pairs(plan.items) do
            local item=ingredient(fresh,id)
            if item.owned~=old.owned or item.same~=old.same or item.other~=old.other
                or item.sameTime~=old.sameTime or item.otherTime~=old.otherTime then
                changed=true
                break
            end
        end
    end
    if changed then
        self:OnSelect(self.planRecipe,self.quantity,true)
        if checkStock then self:Build() end
    end
end
function P:AddPlanToShopping(materials)
    if not materials and (not self.materials or not self.planRecipe) then self.status=FS.L.M_PROFESSIONS_SELECT_A_RECIPE_FIRST; return end
    local db=FS.modules.AuctionHouse:Data()
    if not materials then self:SyncPlanOptions(true) end
    if not materials and self.expanded then
        local count=0
        for id,goal in pairs(self.expanded.goals) do
            db.shopping[id]=math.max(db.shopping[id] or 0,goal)
            count=count+1
        end
        self.status=(FS.L.M_PROFESSIONS_SHOPPING_LIST_D_REAGENT_GOALS_COVERED):format(count)..
            (next(self.expanded.credits) and FS.L.M_PROFESSIONS_INCLUDES_LAST_SEEN_ALT_BAGS_TRANSFER or "")..
            (self.expanded.skipped and FS.L.M_PROFESSIONS_SOME_REAGENTS_NEED_MANUAL_REVIEW or "")
        return
    end
    local totals, skipped={},false
    for _,row in ipairs(materials or self.materials) do
        if row.choice or row.optional or not row.id then skipped=true
        elseif row.required>0 then totals[row.id]=(totals[row.id] or 0)+row.required end
    end
    local count,usedAltStock,plan=0,false,materials and inventory(self) or self.stockPlan
    for id,total in pairs(totals) do
        local item=ingredient(plan,id)
        local owned=item.owned
        if not owned then skipped=true
        else
            local credit=math.min(math.max(0,total-owned),item.allowed)
            local goal=total-credit
            usedAltStock=usedAltStock or credit>0
            if goal>100000 then skipped=true
            elseif owned<goal then
                db.shopping[id]=math.max(db.shopping[id] or 0,goal)
                count=count+1
            end
        end
    end
    self.status=(FS.L.M_PROFESSIONS_SHOPPING_LIST_D_REAGENT_GOALS_COVERED):format(count)..
        (usedAltStock and FS.L.M_PROFESSIONS_INCLUDES_LAST_SEEN_ALT_BAGS_TRANSFER or "")..
        (skipped and FS.L.M_PROFESSIONS_SOME_REAGENTS_NEED_MANUAL_REVIEW or "")
end
function P:Event(event)
    if event=="TRADE_SKILL_CLOSE" or event=="TRADE_SKILL_SHOW" or event=="TRADE_SKILL_DATA_SOURCE_CHANGED" or event=="CRAFT_SHOW" then
        self:ClearPlan()
        if not (self.window and self.window:IsShown()) then self:SyncLifecycle() end
    elseif event=="BAG_UPDATE_DELAYED" and self.planRecipe and self.window and self.window:IsShown() then
        self:OnSelect(self.planRecipe,self.quantity,true)
    end
end
P.noWindowTick=true
function P:WantsEvent(event,shown)
    -- Invalidate a retained recipe if the crafting source changes while
    -- the planner is hidden. Bag counts and list updates only matter on screen.
    return shown or self.planRecipe and (event=="TRADE_SKILL_CLOSE" or event=="TRADE_SKILL_SHOW"
        or event=="TRADE_SKILL_DATA_SOURCE_CHANGED" or event=="CRAFT_SHOW")
end
local settingsChanged=P.SettingsChanged
function P:SettingsChanged()
    settingsChanged(self)
    self:SyncGatheringWatcher()
    if FS.initialized and not FS.GamePanels:UsesCustomRecipes() then FS.GamePanels:Sync() end
end
function P:StopCapture() self:ClearPlan() end
local render=P.Render
function P:Render()
    if self.window then
        local buttons=self.window.actionButtons
        buttons[2]:SetText(self.recipeView==5 and FS.L.M_PROFESSIONS_PLAN_RANGE or FS.L.WORD_MATERIALS)
        buttons[4]:SetText(FS.L.M_PROFESSIONS_VIEW_2..recipeViews[self.recipeView or 1])
    end
    render(self)
end
P.actions={
    {label=FS.L.M_PROFESSIONS_BACK,run=function(self)
        if self.recipeView==5 then
            self.levelRoute=nil; self.selected=nil; self.page=1
            self.window.search:SetText("")
        else
            self:ClearPlan(true)
        end
    end},
    {label=FS.L.M_PROFESSIONS_MATERIALS,run=function(self,text)
        if self.recipeView==5 then return self:ShowLevelRoute(self.levelRoute and self.levelRoute.profession,text) end
        local row=self.materials and self.planRecipe or self.selected
        if not row then self.status=FS.L.M_PROFESSIONS_SELECT_A_RECIPE_FIRST; return end
        local quantity=text=="" and (self.quantity or 1) or tonumber(text)
        if not T:Number(quantity) or quantity<1 or quantity>1000 or quantity%1~=0 then
            self.status=FS.L.M_PROFESSIONS_ENTER_A_WHOLE_QUANTITY_FROM_1; return
        end
        self:OnSelect(row,quantity)
    end},
    {label=FS.L.M_PROFESSIONS_SHOPPING_LIST,run=function(self)
        if self.recipeView==5 then
            local route=self.levelRoute
            if not route or #route.materials==0 then self.status=FS.L.M_PROFESSIONS_CHOOSE_A_CRAFTING_ROUTE_WITH_MATERIAL; return end
            self:AddPlanToShopping(route.materials)
        else
            self:AddPlanToShopping()
        end
    end},
    {label=FS.L.M_PROFESSIONS_VIEW,run=function(self)
        self.recipeView=(self.recipeView or 1)%#recipeViews+1
        self:ClearPlan()
        self.levelRoute=nil
        self.window.search:SetText("")
    end},
}
