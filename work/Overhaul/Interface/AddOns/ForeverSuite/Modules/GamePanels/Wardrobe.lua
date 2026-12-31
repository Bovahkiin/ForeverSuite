local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools
local changed="The collection changed. Select the item again."
local function number(n) if T:Number(n) then return n end end
local function id(n) if T:Number(n) and n>0 and n%1==0 then return n end end
local function bool(b) if H:Safe(b) and type(b)=="boolean" then return b end end
local function text(s) if T:Text(s)~="" then return s end end
local function link(s) if text(s) and s:find("|Hitem:",1,true) then return s end end
local function sortRows(a,b)
    if a.owned~=b.owned then return a.owned end
    if a.favorite~=b.favorite then return a.favorite end
    if a.name~=b.name then return a.name<b.name end
    return a.key<b.key
end
local function perform(fn,...)
    if type(fn)~="function" then return changed end
    local ok,result=pcall(fn,...)
    if not ok or not H:Safe(result) or result==false then return "WoW declined this action." end
end

-- Query one category at a time. Never modify the client's search text, class
-- filters or collected/uncollected checkboxes to populate the FS2 list.
function P:WardrobeCategories()
    local api=_G.C_TransmogCollection
    local list={}
    if not api or not api.GetCategoryAppearances then return list end
    -- Forever exposes Enum.TransmogCollectionType from Head through Paired.
    local limit=Enum and Enum.TransmogCollectionType and id(Enum.TransmogCollectionType.Paired) or 29
    for category=1,math.min(100,limit) do
        local name=text(T:Call(api.GetCategoryInfo,category))
        if name then
            local count=number(T:Call(api.GetCategoryCollectedCount,category))
            if count~=0 then list[#list+1]={key=category,title=name} end
        end
    end
    return list
end

-- A visual may have several item sources. Only an owned source can supply
-- its preview. Prefer a permanent source over a tradeable/returnable one.
local function getSource(api,visual,category)
    local sources=T:Call(api.GetAppearanceSources,visual,category)
    if type(sources)~="table" or not sources[1] then sources=T:Call(api.GetAllAppearanceSources,visual) end
    if type(sources)~="table" then return end
    local fallback
    for _,source in ipairs(sources) do
        if id(source) then source=T:Call(api.GetSourceInfo,source) end
        if type(source)=="table" and id(source.sourceID) and bool(source.isCollected)==true then
            local info=T:Call(api.GetAppearanceInfoBySource,source.sourceID)
            if type(info)=="table" and bool(info.sourceIsCollectedPermanent)==true then return source,true end
            fallback=fallback or source
        end
    end
    return fallback,false
end
local function favoriteAction(row,api,category,permanent)
    local visual,sourceID,old=row.visualID,row.sourceID,row.favorite
    if not api.SetIsAppearanceFavorite or not api.GetIsAppearanceFavorite or old==nil then return end
    row.action=old and "Remove favorite" or "Add favorite"
    if not old and not permanent then
        row.confirm="Favoriting this appearance may end its refund and trade period. Continue?"
    end
    local warning=row.confirm
    row.run=function(confirmed)
        if InCombatLockdown() then return "Leave combat to edit favorites." end
        if _G.C_TransmogCollection~=api or T:Call(api.GetIsAppearanceFavorite,visual)~=old then return changed end
        local fresh,safe=getSource(api,visual,category)
        if not fresh or fresh.sourceID~=sourceID then return changed end
        if not old and not safe then
            if not warning then return changed end
            if confirmed~=true then return warning end
        end
        return perform(api.SetIsAppearanceFavorite,visual,not old)
    end
end

local function appearance(api,category,title,entry)
    local visual=id(entry.visualID)
    if not visual or bool(entry.isCollected)~=true or bool(entry.isHideVisual) then return end
    local source,permanent=getSource(api,visual,category)
    if not source then return end
    local sourceID=source.sourceID
    local details=T:Call(api.GetAppearanceSourceInfo,sourceID)
    if type(details)~="table" then details={} end
    local itemID=id(source.itemID) or id(T:Call(api.GetSourceItemID,sourceID))
    local hyperlink=link(details.itemLink) or link(source.itemLink)
    local name=hyperlink and hyperlink:match("%[(.-)%]") or text(source.name)
    if not name and itemID then
        local item,cachedLink=T:Call(C_Item and C_Item.GetItemInfo or _G.GetItemInfo,itemID)
        name=text(item); hyperlink=hyperlink or link(cachedLink)
    end
    local favorite=bool(entry.isFavorite)
    if favorite==nil then favorite=bool(T:Call(api.GetIsAppearanceFavorite,visual)) end
    local sub=title..(favorite and "  ·  Favorite" or "")
    local desc=text(source.sourceText) or text(source.sourceDescription) or ""
    if bool(entry.isUsable)==false then desc=desc.."\nUnavailable for your current equipment." end
    if bool(entry.canDisplayOnPlayer)==false then desc=desc.."\nPreview unavailable for this character." end
    local row={key="visual:"..visual,sourceID=sourceID,visualID=visual,itemID=itemID,
        name=name or ("Appearance "..visual),link=hyperlink,sub=sub,desc=desc:gsub("^%s+",""),
        icon=id(details.icon) or id(source.icon) or id(T:Call(api.GetSourceIcon,sourceID)) or 134400,
        owned=true,favorite=favorite,loading=not name and itemID~=nil}
    favoriteAction(row,api,category,permanent)
    return row
end

function P:WardrobeRows(page)
    local rows,seen={},{}
    local api=_G.C_TransmogCollection
    local category=page and id(page.category)
    if not api or not category then return rows end
    local title=text(T:Call(api.GetCategoryInfo,category))
    if not title then return rows end
    local entries=T:Call(api.GetCategoryAppearances,category)
    if type(entries)~="table" then return rows end
    for _,entry in ipairs(entries) do
        if type(entry)=="table" and id(entry.visualID) and not seen[entry.visualID] then
            local row=appearance(api,category,title,entry)
            if row then seen[entry.visualID]=true; rows[#rows+1]=row end
        end
    end
    table.sort(rows,sortRows)
    return rows
end

local function heirloomsAvailable()
    return T:Call(_G.C_HeirloomInfo and _G.C_HeirloomInfo.HeirloomsAvailable)==true
end
local function heirloomAction(row,api,rank,pending)
    if not row.owned then return end
    local item=row.itemID
    if pending then
        if not api.UpgradeHeirloom or T:Call(api.CanHeirloomUpgradeFromPending,item)~=true then return end
        row.action="Upgrade heirloom"
        row.confirm="Use the selected upgrade on "..row.name.."?"
    elseif api.CreateHeirloom then row.action="Create heirloom"
    else return end
    local warning=row.confirm
    row.run=function(confirmed)
        if InCombatLockdown() then return "Leave combat to use heirlooms." end
        if _G.C_Heirloom~=api or not heirloomsAvailable() or T:Call(api.PlayerHasHeirloom,item)~=true then return changed end
        local _,_,_,_,current=T:Call(api.GetHeirloomInfo,item)
        if rank~=number(current) or pending~=(T:Call(api.IsPendingHeirloomUpgrade)==true) then return changed end
        if pending then
            if T:Call(api.CanHeirloomUpgradeFromPending,item)~=true or T:Call(_G.SpellCanTargetItemID)==false then return changed end
            if confirmed~=true then return warning end
            return perform(api.UpgradeHeirloom,item)
        end
        if T:Call(_G.SpellCanTargetItemID)==true then return "Finish targeting an item first." end
        return perform(api.CreateHeirloom,item)
    end
end

function P:HeirloomRows()
    local rows,seen={},{}
    local api=_G.C_Heirloom
    if not api or not heirloomsAvailable() then return rows end
    local items=T:Call(api.GetHeirloomItemIDs)
    if type(items)~="table" then
        items={}
        local n=number(T:Call(api.GetNumDisplayedHeirlooms)) or 0
        for i=1,math.min(n,2000) do items[#items+1]=id(T:Call(api.GetHeirloomItemIDFromDisplayedIndex,i)) end
    end
    local pending=T:Call(api.IsPendingHeirloomUpgrade)==true
    for _,item in ipairs(items) do
        if id(item) and not seen[item] then
            seen[item]=true
            local name,slot,pvp,icon,rank,source,_,level,minimum,maximum=T:Call(api.GetHeirloomInfo,item)
            local owned=bool(T:Call(api.PlayerHasHeirloom,item))
            if text(name) and owned~=nil then
                local info={}
                if text(slot) and slot:match("^INVTYPE_") then info[#info+1]=text(_G[slot]) end
                if pvp then info[#info+1]="PvP" end
                if number(rank) and owned then
                    local cap=number(T:Call(api.GetHeirloomMaxUpgradeLevel,item))
                    info[#info+1]="Upgrade "..rank..(cap and "/"..cap or "")
                end
                local lines={}
                if number(minimum) and number(maximum) and maximum>=minimum then
                    lines[#lines+1]="Levels "..minimum.." – "..maximum
                end
                if id(level) then lines[#lines+1]="Effective level "..level end
                if text(source) then lines[#lines+1]=source end
                local row={key="heirloom:"..item,itemID=item,name=name,icon=id(icon) or 134400,owned=owned,
                    sub=table.concat(info,"  ·  "),desc=table.concat(lines,"\n"),link=link(T:Call(api.GetHeirloomLink,item))}
                heirloomAction(row,api,number(rank),pending)
                rows[#rows+1]=row
            end
        end
    end
    table.sort(rows,sortRows)
    return rows
end
