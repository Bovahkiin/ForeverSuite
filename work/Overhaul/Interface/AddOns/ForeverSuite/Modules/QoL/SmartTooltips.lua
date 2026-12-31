local _,FS=...
local S={view="Smart Tooltips"}
FS.SmartTooltips=S
local Q,T,E=FS.modules.QoL,FS.Tools,FS.Extensions
local options={
    {key="altItems",label="Saved quantities on other characters",help="Last recorded bags and personal banks across realms. Shared storage is excluded."},
    {key="craftUses",label="Crafting uses",help="Load the local profession catalog for recipe examples, including recipes you may not know."},
    {key="wishlistItems",label="Outstanding wishlist items",help="Show the source of matching goals in this profile. Acquired goals are hidden."},
}
for _,option in ipairs(options) do
    FS.defaults.qol[option.key]=false
    Q.options[#Q.options+1]=option
end

-- Build once when enabled. Hovering never loads data packs, opens the
-- profession UI or walks every recipe. Retain at most two examples per item.
function S:Index()
    if InCombatLockdown() then return end
    local catalog=FS.modules.Professions:LoadProfessionCatalog()
    if not catalog or self.catalog==catalog then return end
    local uses,counts={},{}
    for _,profession in pairs(catalog.professions) do
        for _,recipe in ipairs(profession.recipes) do
            local reagents=recipe[8]
            if type(reagents)=="table" and T:Text(recipe[2])~="" then
                for i=1,#reagents,2 do
                    local id=reagents[i]
                    local n=(counts[id] or 0)+1
                    counts[id]=n
                    if n<=2 and T:Number(reagents[i+1]) then
                        local prefix=uses[id] and uses[id]..", " or "Used in | "
                        uses[id]=prefix..recipe[2].." (needs "..reagents[i+1]..")"
                    end
                end
            end
        end
    end
    -- Only the finished line survives indexing. Repeated hovers reuse it.
    for id,n in pairs(counts) do
        if n>2 and uses[id] then uses[id]=uses[id].." +"..(n-2)..(n==3 and " recipe" or " recipes") end
    end
    self.catalog,self.uses=catalog,uses
end

local function quantity(section,id)
    local n=type(section)=="table" and type(section.counts)=="table" and section.counts[id]
    return T:Number(n) and n>0 and n%1==0 and n or 0
end
function S:AltLine(id)
    local current=E:CharacterKey()
    if not current then return end
    local bags,bank,characters=0,0,0
    local first,second,firstCount,secondCount
    for key,record in pairs(FS.Hub:Characters()) do
        if key~=current and type(key)=="string" and type(record)=="table" then
            local a,b=quantity(record.bags,id),quantity(record.bank,id)
            if a+b>0 then
                bags,bank,characters=bags+a,bank+b,characters+1
                if not first or key<first then
                    second,secondCount=first,firstCount
                    first,firstCount=key,a+b
                elseif not second or key<second then
                    second,secondCount=key,a+b
                end
            end
        end
    end
    if not first then return end
    local stock=bags>0 and bags.." in bags" or ""
    if bank>0 then stock=stock..(bags>0 and ", " or "")..bank.." in banks" end
    return "Alts (saved) | "..stock.." | "..first.." x"..firstCount
        ..(second and ", "..second.." x"..secondCount or "")..(characters>2 and " +"..(characters-2) or "")
end
local function wishlistLine(id)
    local count,source=0
    for _,goal in pairs(E:Data().wishlist) do
        if goal.item==id and not goal.acquired then
            local label=goal.instance..(goal.boss~="" and " / "..goal.boss or "")
            if not source or label<source then source=label end
            count=count+1
        end
    end
    if source then return "Wishlist | "..source..(count>1 and " +"..(count-1) or "") end
end
local glyph="|TInterface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local function note(t,line,icon,color)
    if not line then return end
    if not FS.db.extras or FS.db.extras.nativeWindows~=false then
        line=glyph..icon..".png:13:13:0:0|t  "..line
    end
    t:AddLine(line,color[1],color[2],color[3],true)
end
local mint={.53,.91,.72}
function S:Tooltip(t,data)
    if not t or not t.AddLine or (t.IsForbidden and t:IsForbidden()) or InCombatLockdown()
        or not FS.db or not FS:IsModuleEnabled("QoL") then return end
    local d=Q:Data()
    if not (d.altItems or d.craftUses or d.wishlistItems) then return end
    if not FS.HUD:Safe(data) then return end
    local id=type(data)=="table" and data.id
    if not FS.HUD:Safe(id) then return end
    if not T:Number(id) then
        local _,link=T:Call(t.GetItem,t)
        id=FS.modules.Vendor:ItemID(link)
    end
    if not id or id<=0 or id%1~=0 or t.fsSmartItem==id then return end
    local wanted=d.wishlistItems and wishlistLine(id)
    local alts=d.altItems and not FS.Compatibility.featureOff.counts and self:AltLine(id)
    local uses=d.craftUses and self.uses and self.uses[id]
    if not (wanted or alts or uses) then return end
    if not t.fsSmartHook and t.HasScript and t:HasScript("OnTooltipCleared") then
        t:HookScript("OnTooltipCleared",function(tip) tip.fsSmartItem=nil end)
        t.fsSmartHook=true
    end
    if t.fsSmartHook then t.fsSmartItem=id end
    local p=FS.Themes:Palette()
    note(t,wanted,"Star",p.secondary)
    note(t,alts,"Users",p.accent)
    note(t,uses,"Hammer",mint)
end
function S:Install()
    if self.installed then return end
    local function append(t,data) S:Tooltip(t,data) end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item,append)
    elseif GameTooltip and GameTooltip.HasScript and GameTooltip:HasScript("OnTooltipSetItem") then
        for _,name in ipairs({"GameTooltip","ItemRefTooltip","ShoppingTooltip1","ShoppingTooltip2"}) do
            local tip=_G[name]
            if tip and tip.HasScript and tip:HasScript("OnTooltipSetItem") then tip:HookScript("OnTooltipSetItem",append) end
        end
    else return end
    self.installed=true
end
function Q:StopCapture()
    S.catalog,S.uses=nil,nil
end
function Q:Apply()
    local d=self:Data()
    if d.craftUses then S:Index() else self:StopCapture() end
    if d.craftUses or d.altItems or d.wishlistItems then S:Install() end
end

function S:Report()
    local d,rows=Q:Data(),{}
    for i,option in ipairs(options) do
        local on=FS.Compatibility:WindowOption("QoL",option.key,d[option.key])
        rows[i]={id=option.key,text=(on and "[On] " or "[Off] ")..option.label,detailLine=option.help}
    end
    local status="Select a row and click Toggle. Only matching items show extra information outside combat."
    if not FS:IsModuleEnabled("QoL") then status="Enable Leveling & QoL to show these lines."
    elseif d.craftUses and not self.uses then status="Crafting examples require the ForeverSuite Profession Data pack." end
    return rows,{"Toggle","Alt Manager","Professions","Wishlist"},status
end
function S:Action(w,action,r)
    if action==1 and r then
        local d=Q:Data()
        if not FS.Compatibility:ToggleWindowOption("QoL",r.id) then d[r.id]=not d[r.id] end
        Q:SettingsChanged()
        FS.modules.Profiles:PersistCurrent()
    elseif action==2 then w:Choose("Alt Tracker")
    elseif action==3 then FS.modules.Professions:ShowWindow()
    elseif action==4 then w:Choose("Gear Wishlist") end
end
