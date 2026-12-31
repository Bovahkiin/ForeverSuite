local _,FS=...
local P,T,V=FS.GamePanels,FS.Tools,FS.modules.Vendor
local function number(n) return T:Number(n) and n>=0 and n%1==0 end
local function count(fn,cap)
    local n=T:Call(fn)
    return number(n) and math.min(cap,n) or 0
end
local function rows(v)
    local list={}
    for i=1,count(v.def.size,v.def.cap) do
        local row=v.def.read(i)
        if row then list[#list+1]=row end
    end
    return list
end
local function act(v,entry)
    if not P:HasSession(v.name) or not v:IsShown() then return "Interaction ended." end
    -- Look up the selected record again. The server may have reordered slots
    -- or updated a fare since the confirmation was painted.
    local current=v.def.read(entry.index)
    if not current or current.key~=entry.key or not current.action or current.disabled then return "The offer changed. Please select it again." end
    if current.price then
        local money=T:Call(_G.GetMoney)
        if not number(money) or money<current.price then return "Not enough money." end
    end
    if v.submitted==entry.key then return "Waiting for the server." end
    v.submitted=entry.key
    local ok,result=pcall(v.def.use(),entry.index)
    if not ok or result==false then
        v.submitted=nil
        if v:IsShown() then P:Native(v) end
        return
    end
    C_Timer.After(1,function() if v.submitted==entry.key then v.submitted=nil; v:Refresh() end end)
    return "Request sent."
end
local function render(v,f,page)
    local options={filters=v.def.filters,empty=v.def.empty,rows=function()
        local data=rows(v)
        for _,entry in ipairs(data) do
            if entry.action then entry.run=function() return act(v,entry) end end
        end
        return data
    end}
    local c=P:Catalog(v,f,page,options)
    c.filterButton:SetEnabled(#options.filters>1)
end
local function register(name,def)
    def.custom=render
    def.event=function(v) if v.catalog then v.catalog.feedback=nil end end
    def.leave=function(v) v.submitted=nil; P:ClearCatalog(v) end
    def.pages=function() return {{key="list",title=def.heading}} end
    def.accept=function() return count(def.size,def.cap)>0 end
    P:Register(name,def)
end
local function loot(i)
    local icon,name,quantity,_,quality,locked,quest=T:Call(_G.GetLootSlotInfo,i)
    if T:Text(name)=="" then return end
    local link=T:Call(_G.GetLootSlotLink,i)
    local value=T:Text(link)~="" and link or name
    local label=number(quantity) and quantity>1 and " ×"..quantity or ""
    local r={key=table.concat({i,value,label},"/"),index=i,name=name,link=link,icon=icon,quest=quest,
        sub=locked and "Locked" or quest and "Quest item"..label or "Loot"..label,disabled=not not locked,action="Take",
        desc=value..label.."\n\n"..(locked and "This slot is locked." or "Select Take to loot this slot.")}
    if number(quality) and quality>=3 then r.confirm="Take "..name..label.."?" end
    return r
end
register("LootWindow",{title="Loot",heading="Available loot",owner="Loot",option="styleWindow",icon="Loot",
    summary="Review the contents of this source.",size=function() return GetNumLootItems() end,cap=200,
    available=function() return _G.GetNumLootItems and _G.GetLootSlotInfo and _G.LootSlot end,
    events={"LOOT_SLOT_CLEARED","LOOT_SLOT_CHANGED","LOOT_READY"},read=loot,use=function() return _G.LootSlot end,
    filters={{"All loot"},{"Quest items",function(e) return e.quest end},{"Unlocked",function(e) return not e.disabled end}},
    empty="No items remain in this view."})

local function train(i)
    local name,b,c,_,serviceRank=T:Call(_G.GetTrainerServiceInfo,i)
    if T:Text(name)=="" then return end
    local modern=type(c)=="number" or b=="available" or b=="used" or b=="unavailable"
    local status=modern and b or c
    local rank=T:Text(modern and serviceRank or b)
    local cost,talent,profession=T:Call(_G.GetTrainerServiceCost,i)
    local trainer=_G.C_Trainer
    local petType=_G.Enum and Enum.TrainerType and Enum.TrainerType.Pet
    local pet=petType~=nil and T:Call(trainer and trainer.GetTrainerType)==petType
    local price=not number(cost) and "Price unavailable" or pet and cost.." training points" or V:Money(cost)
    if talent==true or number(profession) and profession>0 then price=price.." · profession slot" end
    if number(talent) and talent>0 then price=price.." · "..talent.." talent points" end
    local level=T:Call(_G.GetTrainerServiceLevelReq,i)
    local label=name..(rank~="" and "  "..rank or "")
    local desc=T:Text(T:Call(_G.GetTrainerServiceDescription,i))
    if number(level) and level>0 then desc=desc.."\n\nRequired level   "..level end
    local enabled=status=="available" and number(cost)
    return {key=table.concat({i,label,price,tostring(status)},"/"),index=i,name=label,
        icon=T:Call(_G.GetTrainerServiceIcon,i),sub=status=="used" and "Learned" or enabled and price or "Unavailable",
        desc=desc.."\n\n"..price,status=status,dim=not enabled,price=not pet and cost or nil,
        action=enabled and "Learn" or nil,confirm="Learn "..label.." for "..price.."?"}
end
register("Trainer",{title="Trainer",heading="Skills & spells",icon="Skills",
    size=function() return GetNumTrainerServices() end,cap=1000,
    available=function() return _G.GetNumTrainerServices and _G.GetTrainerServiceInfo and _G.GetTrainerServiceCost and _G.BuyTrainerService end,
    read=train,use=function() return _G.BuyTrainerService end,events={"TRAINER_UPDATE","PLAYER_MONEY","LEARNED_SPELL_IN_SKILL_LINE"},
    filters={{"All services"},{"Available",function(e) return e.status=="available" end},{"Learned",function(e) return e.status=="used" end}},
    empty="No training matches this filter."})

local function flight(i)
    local name=T:Text(T:Call(_G.TaxiNodeName,i))
    local state=T:Text(T:Call(_G.TaxiNodeGetType,i))
    if name=="" or state=="" or state=="NONE" or state=="HIDDEN" then return end
    local fare=T:Call(_G.TaxiNodeCost,i)
    local current=state=="CURRENT"
    local enabled=state=="REACHABLE" and number(fare)
    local text=enabled and (fare==0 and "Free" or V:Money(fare)) or current and "You are here" or "No connection"
    local desc={name,text}
    if enabled then
        local legs=T:Call(_G.GetNumRoutes,i)
        if number(legs) then
            for n=1,math.min(legs,40) do
                local id=T:Call(_G.TaxiGetNodeSlot,i,n,false)
                local stop=number(id) and T:Text(T:Call(_G.TaxiNodeName,id))
                if stop and stop~="" then desc[#desc+1]=n.."   "..stop end
            end
        end
    end
    return {key=i.."/"..name.."/"..state.."/"..text,index=i,name=name,icon=132261,sub=text,
        desc=table.concat(desc,"\n\n"),action=enabled and "Fly" or nil,dim=not enabled,
        price=fare,confirm="Fly to "..name.." for "..text.."?"}
end
register("Flights",{title="Flight paths",heading="Destinations",owner="Map",icon="Map",
    size=function() return _G.NumTaxiNodes() end,cap=1000,
    available=function() return _G.NumTaxiNodes and _G.TaxiNodeName and _G.TaxiNodeGetType and _G.TaxiNodeCost and _G.TakeTaxiNode end,
    read=flight,use=function() return _G.TakeTaxiNode end,events={"PLAYER_MONEY"},
    filters={{"All flights"},{"Reachable",function(e) return e.action end}},
    empty="No known routes from this flight master."})
