local _,FS=...
local P,T=FS.modules.Professions,FS.Tools
local branches={"Apprentice","Journeyman","Expert","Artisan"}
local gathering={
    [182]={
        {70,FS.L.M_PROFESSIONS_PEACEBLOOM_AND_SILVERLEAF_STARTING_ZONES_OR},
        {115,FS.L.M_PROFESSIONS_MAGEROYAL_AND_BRIARTHORN_DARKSHORE},
        {170,FS.L.M_PROFESSIONS_BRUISEWEED_AND_WILD_STEELBLOOM_HILLSBRAD_FOOTHILLS},
        {205,FS.L.M_PROFESSIONS_KINGSBLOOD_AND_GOLDTHORN_ARATHI_HIGHLANDS},
        {230,FS.L.M_PROFESSIONS_FIREBLOOM_AND_PURPLE_LOTUS_TANARIS},
        {270,FS.L.M_PROFESSIONS_SUNGRASS_THE_HINTERLANDS},
        {300,FS.L.M_PROFESSIONS_DREAMFOIL_AND_GROMSBLOOD_FELWOOD},
    },
    [186]={
        {65,FS.L.M_PROFESSIONS_COPPER_VEINS_STARTING_ZONES_OR_ZEPHRAS},
        {125,FS.L.M_PROFESSIONS_TIN_VEINS_WESTFALL_OR_SILVERPINE_FOREST},
        {175,FS.L.M_PROFESSIONS_IRON_DEPOSITS_ARATHI_HIGHLANDS},
        {245,FS.L.M_PROFESSIONS_MITHRIL_DEPOSITS_THE_HINTERLANDS},
        {275,FS.L.M_PROFESSIONS_SMALL_THORIUM_VEINS_UN_GORO_CRATER},
        {300,FS.L.M_PROFESSIONS_RICH_THORIUM_VEINS_BURNING_STEPPES},
    },
    [356]={
        {75,FS.L.M_PROFESSIONS_FISH_IN_YOUR_STARTING_ZONE_SUCH},
        {150,FS.L.M_PROFESSIONS_FISH_IN_ACCESSIBLE_CAPITAL_WATERS_SUCH},
        {225,FS.L.M_PROFESSIONS_FISH_IN_A_ZONE_YOUR_SKILL},
        {300,FS.L.M_PROFESSIONS_CONTINUE_IN_RELIABLE_WATERS_AFTER_UNLOCKING},
    },
    [393]={
        {75,FS.L.M_PROFESSIONS_SKIN_STARTER_BEASTS_DUROTAR_OR_ELWYNN},
        {125,FS.L.M_PROFESSIONS_SKIN_LEVEL_16_17_BEASTS_LOCH},
        {150,FS.L.M_PROFESSIONS_SKIN_LOWER_LEVEL_RAPTORS_IN_THE},
        {225,FS.L.M_PROFESSIONS_SKIN_BEASTS_IN_DUSKWOOD_OR_HILLSBRAD},
        {250,FS.L.M_PROFESSIONS_SKIN_YETIS_IN_FERALAS},
        {280,FS.L.M_PROFESSIONS_SKIN_RAVASAURS},
        {300,FS.L.M_PROFESSIONS_SKIN_DINOSAURS_IN_UN_GORO_CRATER},
    },
}
local rankGuides={
    [129]={
        [3]={125,0,FS.L.M_PROFESSIONS_READ_EXPERT_FIRST_AID_UNDER_WRAPS},
        [4]={225,35,FS.L.M_PROFESSIONS_COMPLETE_TRIAGE_WITH_DOCTOR_GREGORY_VICTOR},
    },
    [164]={[4]={200,35,FS.L.M_PROFESSIONS_BRIKK_KEENCRAFT_TEACHES_ARTISAN_BLACKSMITHING_IN}},
    [165]={[4]={200,35,FS.L.M_PROFESSIONS_VISIT_HAHRANA_IRONHIDE_IN_FERALAS_HORDE}},
    [171]={[4]={200,35,FS.L.M_PROFESSIONS_VISIT_ROGVAR_IN_STONARD_HORDE_OR}},
    [185]={
        [3]={125,0,FS.L.M_PROFESSIONS_READ_EXPERT_COOKBOOK_FROM_WULAN_HORDE},
        [4]={225,35,FS.L.M_PROFESSIONS_COMPLETE_CLAMLETTE_SURPRISE_WITH_DIRGE_QUIKCLEAVE},
    },
    [197]={[4]={200,35,FS.L.M_PROFESSIONS_VISIT_DARYL_STACK_IN_HILLSBRAD_FOOTHILLS}},
    [202]={[4]={200,35,FS.L.M_PROFESSIONS_BUZZEK_BRACKETSWING_TEACHES_ARTISAN_ENGINEERING_IN}},
    [333]={[4]={200,35,FS.L.M_PROFESSIONS_ANNORA_TEACHES_ARTISAN_ENCHANTING_INSIDE_ULDAMAN}},
    [356]={
        [3]={125,20,FS.L.M_PROFESSIONS_READ_EXPERT_FISHING_THE_BASS_AND},
        [4]={225,35,FS.L.M_PROFESSIONS_COMPLETE_NAT_PAGLE_ANGLER_EXTREME_IN},
    },
}

function P:LoadProfessionCatalog()
    if (not FS.ProfessionCatalog or not FS.GatheringCatalog) and not self.professionCatalogAttempted and not InCombatLockdown() then
        self.professionCatalogAttempted=true
        T:Call(C_AddOns and C_AddOns.LoadAddOn or LoadAddOn,"ForeverSuite_ProfessionData")
    end
    return FS.ProfessionCatalog
end

local function trainerDetails(catalog,ids)
    if #ids==0 then return end
    local locations={}
    for i=1,math.min(3,#ids) do
        local npc=catalog.trainers[ids[i]]
        if npc then
            local zone=npc[2]>0 and T:Call(C_Map and C_Map.GetMapInfo,npc[2])
            local name=npc[1]
            if type(zone)=="table" and T:Text(zone.name)~="" then
                name=("%s (%s %.1f, %.1f)"):format(name,zone.name,npc[3]*100,npc[4]*100)
            end
            locations[#locations+1]=name
        end
    end
    if #locations>0 then return table.concat(locations,"; ") end
end

local function trainingStep(catalog,profession,tier,rank)
    local text=branches[tier]..FS.L.M_PROFESSIONS_TRAINING_CAP..tier*75
    local trainers=rank and trainerDetails(catalog,rank[4])
    local guide=rankGuides[profession] and rankGuides[profession][tier]
    local skill=rank and rank[2]>0 and rank[2] or guide and guide[1]
    local player=rank and rank[3]>0 and rank[3] or guide and guide[2]
    local level=player and player>0 and (FS.L.M_PROFESSIONS_CHARACTER_LEVEL..player) or ""
    local requirement=skill and skill>0 and (FS.L.M_PROFESSIONS_SKILL..skill) or ""
    return {text=text..requirement..level,
        detailLine=trainers and (FS.L.M_PROFESSIONS_OBSERVED_TRAINERS..trainers) or guide and (FS.L.M_PROFESSIONS_GUIDE_REFERENCE..guide[3])
            or FS.L.M_PROFESSIONS_CHECK_THE_ACQUISITION_SOURCE_FOR_THIS}
end

function P:RecipeReferences()
    local catalog=self:LoadProfessionCatalog()
    if not catalog then return end
    if self.recipeRefCatalog==catalog and self.recipeRefCache then return self.recipeRefCache end
    local found={}
    for _,profession in pairs(catalog.professions) do
        for _,recipe in ipairs(profession.recipes) do found[recipe[1]]=recipe end
    end
    self.recipeRefCatalog=catalog; self.recipeRefCache=found
    return found
end

function P:KnownRecipeSource(recipe)
    if not recipe then return end
    local catalog=FS.ProfessionCatalog
    local trainers=catalog and trainerDetails(catalog,recipe[9]) or nil
    if trainers then return FS.L.M_PROFESSIONS_OBSERVED_TRAINERS..trainers end
    if recipe[7]==1 then return FS.L.M_PROFESSIONS_CLIENT_MARKS_THIS_RECIPE_AS_LEARNED end
end

local function recipeInputs(recipe,prices)
    local price,quantity=0,0
    for i=1,#recipe[8],2 do
        local id,count=recipe[8][i],recipe[8][i+1]
        local observed=P:UnitPrice(prices,id)
        quantity=quantity+count
        if price and observed then
            price=price+observed*count
        else
            price=nil
        end
    end
    return {recipe=recipe,price=price,quantity=quantity}
end

local function recipePriority(candidate,current)
    local recipe=candidate.recipe
    local yellow,gray=recipe[4],recipe[5]
    local color=current<yellow and 0 or current<(yellow+gray)/2 and 1 or 2
    local source=recipe[7]>0 and 0 or 3
    return source+color,color
end

function P:BuildProfessionRoute(professionID,first,last)
    local catalog=self:LoadProfessionCatalog()
    local profession=catalog and catalog.professions[professionID]
    if not profession then return end
    local plan={profession=professionID,first=first,last=last,rows={},materials={},unverified=false,gaps=false}
    local prices=FS.modules.AuctionHouse:Prices()
    local options,ingredients,itemIDs={},{},{}
    local function row(text,detail)
        plan.rows[#plan.rows+1]={text=text,detailLine=detail}
    end
    for _,recipe in ipairs(profession.recipes) do
        options[#options+1]=recipeInputs(recipe,prices)
    end
    local skill,tier=first,nil
    local segment
    local function finishSegment()
        if not segment then return end
        local recipe=segment.recipe
        if recipe then
            local source=self:KnownRecipeSource(recipe)
            if recipe[7]==0 then
                source=FS.L.M_PROFESSIONS_ESTIMATED_UNLOCK_SKILL_CONFIRM_THE_RECIPE
                plan.unverified=true
            end
            local caption=(FS.L.M_PROFESSIONS_D_D_S_D_CRAFTS):format(segment.first,segment.last,recipe[2],segment.crafts)
            if recipe[7]==0 then caption=caption..FS.L.M_PROFESSIONS_CHECK_SOURCE end
            if segment.color>0 then caption=caption..FS.L.M_PROFESSIONS_VARIABLE_GAINS end
            row(caption,source)
            for i=1,#recipe[8],2 do
                local id,count=recipe[8][i],recipe[8][i+1]*segment.crafts
                if not ingredients[id] then itemIDs[#itemIDs+1]=id end
                ingredients[id]=(ingredients[id] or 0)+count
            end
        else
            plan.gaps=true
            row((FS.L.M_PROFESSIONS_D_D_FIND_A_SKILL_UP):format(segment.first,segment.last))
        end
        segment=nil
    end
    while skill<last do
        local nextTier=math.floor(skill/75)+1
        if nextTier~=tier then
            finishSegment()
            tier=nextTier
            plan.rows[#plan.rows+1]=trainingStep(catalog,professionID,tier,profession.ranks[tier])
        end
        local cap=math.min(last,tier*75)
        if profession.gathering then
            local stages=gathering[professionID]
            if not stages then skill=cap else
            local advanced=false
            for _,stage in ipairs(stages) do
                if skill<stage[1] then
                    local nextSkill=math.min(cap,stage[1])
                    row(("%d–%d | %s"):format(skill,nextSkill,stage[2]))
                    skill=nextSkill; advanced=true
                    break
                end
            end
            if not advanced then skill=cap end
            end
        else
            local best,bestPriority,bestColor,bestPrice,bestQuantity
            for _,candidate in ipairs(options) do
                local recipe=candidate.recipe
                if recipe[3]<=skill and skill<recipe[5] then
                    local priority,color=recipePriority(candidate,skill)
                    local price=(candidate.price or math.huge)/recipe[6]
                    local quantity=candidate.quantity/recipe[6]
                    if not best or priority<bestPriority or priority==bestPriority and
                        (price<bestPrice or price==bestPrice and quantity<bestQuantity) then
                        best,bestPriority,bestColor,bestPrice,bestQuantity=recipe,priority,color,price,quantity
                    end
                end
            end
            if not segment or segment.recipe~=best or segment.color~=bestColor then
                finishSegment()
                segment={recipe=best,color=bestColor,first=skill,crafts=0}
            end
            local gain=best and math.max(1,best[6] or 1) or 1
            local points=best and math.max(1,math.min(gain,best[5]-skill)) or 1
            skill=math.min(skill+points,cap)
            segment.last=skill; segment.crafts=segment.crafts+1
        end
    end
    finishSegment()
    table.sort(itemIDs)
    for _,id in ipairs(itemIDs) do plan.materials[#plan.materials+1]={id=id,required=ingredients[id]} end
    return plan
end

function P:ShowLevelRoute(profession,text)
    if not profession then self.status=FS.L.M_PROFESSIONS_CHOOSE_A_PROFESSION_FIRST; return end
    local first,last=text:match("^%s*(%d+)%s+(%d+)%s*$")
    if not first then first,last=1,text:match("^%s*(%d+)%s*$") end
    if text:match("^%s*$") then first,last=1,300 end
    first,last=tonumber(first),tonumber(last)
    if not first or not last or first<1 or last<=first or last>300 then
        self.status=FS.L.M_PROFESSIONS_ENTER_A_TARGET_SKILL_OR_A
        return
    end
    local route=self:BuildProfessionRoute(profession,first,last)
    if not route then self.status=FS.L.M_PROFESSIONS_FOREVERSUITE_PROFESSION_DATA_COULD_NOT_LOAD; return end
    self.levelRoute=route
    self.selected=nil; self.page=1
    if self.window then self.window.search:SetText("") end
    self:Refresh()
end

function P:BuildLevelRoutes()
    local catalog=self:LoadProfessionCatalog()
    if not catalog then
        self.status=FS.L.M_PROFESSIONS_ENABLE_FOREVERSUITE_PROFESSION_DATA_IN_YOUR
        return
    end
    local route=self.levelRoute
    if route then
        self.rows=route.rows
        local profession=catalog.professions[route.profession]
        self.status=(FS.L.M_PROFESSIONS_S_D_D_ENTER_A_NEW):format(profession.name,route.first,route.last)
        if profession.gathering then return end
        self.status=self.status..FS.L.M_PROFESSIONS_SHOPPING_USES_THE_MINIMUM_DIRECT_REAGENTS
        if route.unverified then self.status=self.status..FS.L.M_PROFESSIONS_VERIFY_ESTIMATED_RECIPE_SOURCES end
        if route.gaps then self.status=self.status..FS.L.M_PROFESSIONS_SOME_SKILL_RANGES_NEED_ANOTHER_RECIPE end
        return
    end
    for id,profession in pairs(catalog.professions) do
        self.rows[#self.rows+1]={id=id,profession=id,text=profession.name..(profession.gathering and FS.L.M_PROFESSIONS_GATHERING or FS.L.M_PROFESSIONS_CRAFTING)}
    end
    table.sort(self.rows,function(a,b) return a.text<b.text end)
    self.status=FS.L.M_PROFESSIONS_CHOOSE_A_PROFESSION_FOR_A_1
end
