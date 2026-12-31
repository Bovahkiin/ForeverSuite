local _,FS=...
local P,T=FS.GamePanels,FS.Tools
local function number(n) if T:Number(n) then return n end end
local function text(s) if T:Text(s)~="" then return s end end
local function listCount(fn) return math.min(10000,number(T:Call(fn)) or 0) end
local function favorite(e,fn)
    if fn then
        e.extra=e.favorite and "Remove favorite" or "Add favorite"
        e.second=fn
    end
end
local changed="The collection changed. Select the entry again."
local function wrapped(e,api,id)
    if not api or not api.ClearFanfare then return end
    e.action="Unwrap"; e.sub="New"
    e.run=function() return api.ClearFanfare(id) end
end
local function sorted(a,b)
    if a.owned~=b.owned then return a.owned end
    if a.favorite~=b.favorite then return a.favorite end
    if a.name~=b.name then return a.name<b.name end
    return a.key<b.key
end

-- Mount actions use two different identifiers. Summoning takes a stable ID.
-- Favorites and pickup require a freshly validated index into the game list.
local function mountIndex(a,id)
    for i=1,listCount(a.GetNumDisplayedMounts) do
        local current=T:Call(a.GetDisplayedMountID,i)
        if not current and a.GetDisplayedMountInfo then current=select(12,T:Call(a.GetDisplayedMountInfo,i)) end
        if id==current then return i end
    end
end
local function mountFavorite(e)
    local a=_G.C_MountJournal
    local i=mountIndex(a,e.mount)
    if not i then return changed end
    local favoriteNow,allowed=T:Call(a.GetIsFavorite,i)
    if allowed==false then return "This mount cannot be favorited." end
    if favoriteNow~=e.favorite then return changed end
    return a.SetIsFavorite(i,not e.favorite)
end
local function mountPickup(e)
    local a=_G.C_MountJournal
    local i=mountIndex(a,e.mount)
    if i and a.Pickup then return a.Pickup(i) end
    if e.spellID and _G.C_Spell and _G.C_Spell.PickupSpell then return _G.C_Spell.PickupSpell(e.spellID) end
    return changed
end
local function mountUse(e)
    local a=_G.C_MountJournal
    local _,_,_,active,usable,_,_,_,_,_,owned=T:Call(a.GetMountInfoByID,e.mount)
    if not owned or active~=e.active then return changed end
    if active and (a.Dismiss or _G.Dismount) then return (a.Dismiss or _G.Dismount)() end
    if not usable then return "This mount cannot be used here." end
    return a.SummonByID(e.mount)
end
local function mountDetails(e)
    local d,description,source,_,_,_,_,_,blocked=T:Call(_G.C_MountJournal.GetMountInfoExtraByID,e.mount)
    if not blocked then e.displayID=number(d) end
    return (text(description) or "")..(text(source) and "\n\n"..source or "")
end
local function mounts()
    local rows={}
    local a=_G.C_MountJournal or {}
    local ids=T:Call(a.GetMountIDs)
    if type(ids)~="table" then
        ids={}
        for i=1,listCount(a.GetNumDisplayedMounts) do ids[#ids+1]=number(T:Call(a.GetDisplayedMountID,i)) end
    end
    for _,id in ipairs(ids) do
        if number(id) and id>0 then
            local name,spell,icon,active,usable,_,star,_,_,hidden,owned=T:Call(a.GetMountInfoByID,id)
            if text(name) and not hidden then
                local e={key="mount:"..id,mount=id,name=name,spellID=number(spell),icon=number(icon),owned=owned==true,
                    active=active,favorite=star==true,details=mountDetails,
                    sub=active and "Mounted" or not owned and "Not collected" or usable and "Available" or "Unavailable here"}
                if T:Call(a.NeedsFanfare,id) then wrapped(e,a,id)
                elseif owned then
                    if a.SummonByID then
                        e.action=active and "Dismount" or "Summon"; e.run=mountUse; e.disabled=not active and not usable
                    end
                    if a.Pickup or (_G.C_Spell and _G.C_Spell.PickupSpell) then e.drag=mountPickup end
                    if a.GetIsFavorite and a.SetIsFavorite then favorite(e,mountFavorite) end
                end
                rows[#rows+1]=e
            end
        end
    end
    table.sort(rows,sorted); return rows
end

local function petValid(e)
    local a=_G.C_PetJournal
    return e.guid and T:Call(a.GetPetInfoByPetID,e.guid)==e.species
end
local function petFavorite(e)
    local a=_G.C_PetJournal
    if not petValid(e) or T:Call(a.PetIsFavorite,e.guid)~=e.favorite then return changed end
    return a.SetFavorite(e.guid,e.favorite and 0 or 1)
end
local function petUse(e)
    local a=_G.C_PetJournal
    if not petValid(e) or (T:Call(a.IsCurrentlySummoned,e.guid)==true)~=e.active then return changed end
    if e.active then return a.DismissSummonedPet(e.guid) end
    if T:Call(a.PetIsSummonable,e.guid)==false then return "This companion cannot be summoned here." end
    return a.SummonPetByGUID(e.guid)
end
local function petPickup(e)
    if not petValid(e) then return changed end
    return _G.C_PetJournal.PickupPet(e.guid)
end
local function petDetails(e)
    local a=_G.C_PetJournal
    local display,description,source
    if e.guid then
        local _,_,_,_,_,model,_,_,_,_,_,how,info=T:Call(a.GetPetInfoByPetID,e.guid)
        display,description,source=model,info,how
    else
        local _,_,_,_,how,info,_,_,_,_,_,model=T:Call(a.GetPetInfoBySpeciesID,e.species)
        display,description,source=model,info,how
    end
    e.displayID=number(display)
    return (text(description) or "")..(text(source) and "\n\n"..source or "")
end
local function pets()
    local rows,seen={},{}
    local a=_G.C_PetJournal or {}
    local function add(i,guid,species,owned,custom,level,star,revoked,name,icon)
        if not text(name) or not number(species) or (guid and seen[guid]) then return end
        if guid then seen[guid]=true end
        local active=guid and T:Call(a.IsCurrentlySummoned,guid)==true or false
        local e={key="pet:"..(text(guid) or species..":"..i),guid=guid,species=species,name=text(custom) or name,
            icon=number(icon),favorite=star==true,active=active,owned=owned==true,details=petDetails,
            sub=active and "Summoned" or revoked and "Unavailable" or not owned and "Not collected" or text(custom) and name
                or number(level) and level>1 and "Level "..level or "Companion"}
        if guid and T:Call(a.PetNeedsFanfare,guid) then wrapped(e,a,guid)
        elseif owned and guid and not revoked then
            if (active and a.DismissSummonedPet) or (not active and a.SummonPetByGUID) then
                e.action=active and "Dismiss" or "Summon"; e.run=petUse
            end
            if a.PickupPet then e.drag=petPickup end
            if a.SetFavorite and a.PetIsFavorite then favorite(e,petFavorite) end
        end
        rows[#rows+1]=e
    end
    for i=1,listCount(a.GetNumPets) do add(i,T:Call(a.GetPetInfoByIndex,i)) end
    -- Include owned companions even if another addon left a journal filter on.
    local all=T:Call(a.GetOwnedPetIDs)
    if type(all)=="table" then
        for i,guid in ipairs(all) do
            if text(guid) and not seen[guid] then
                local species,custom,level,_,_,_,star,name,icon=T:Call(a.GetPetInfoByPetID,guid)
                add(i,guid,species,true,custom,level,star,T:Call(a.PetIsRevoked,guid),name,icon)
            end
        end
    end
    table.sort(rows,sorted); return rows
end

local function toyPickup(e)
    if not T:Call(_G.PlayerHasToy,e.toy) then return changed end
    return _G.C_ToyBox.PickupToyBoxItem(e.toy)
end
local function toyFavorite(e)
    local a=_G.C_ToyBox
    if T:Call(a.GetIsFavorite,e.toy)~=e.favorite then return changed end
    return a.SetIsFavorite(e.toy,not e.favorite)
end
local function toyDetails(e)
    local spellName,spell=T:Call(C_Item and C_Item.GetItemSpell or _G.GetItemSpell,e.toy)
    return text(T:Call(_G.C_Spell and _G.C_Spell.GetSpellDescription,spell)) or text(spellName) or e.link or e.name
end
local function toys()
    local rows,seen={},{}
    local a=_G.C_ToyBox or {}
    for i=1,listCount(a.GetNumFilteredToys) do
        local id=number(T:Call(a.GetToyFromIndex,i))
        if id and id>0 and not seen[id] then
            seen[id]=true
            local item,name,icon,star,isNew=T:Call(a.GetToyInfo,id)
            if not item then
                rows[#rows+1]={key="toy:"..id,itemID=id,name="Toy "..id,loading=true,owned=false,favorite=false,sub="Loading"}
            elseif item==id then
                local owned=T:Call(_G.PlayerHasToy,id)==true
                local e={key="toy:"..id,name=text(name) or "Toy "..id,owned=owned,favorite=star==true,icon=number(icon),
                    toy=id,itemID=id,link=text(T:Call(a.GetToyLink,id)),details=toyDetails,loading=not text(name),
                    sub=owned and "Collected" or "Not collected"}
                local box=_G.C_ToyBoxInfo
                if isNew or T:Call(box and box.NeedsFanfare,id) then wrapped(e,box,id)
                elseif owned then
                    e.action="Use toy"; e.kind="toy"; e.secureID=id
                    if a.PickupToyBoxItem then e.drag=toyPickup end
                    if a.GetIsFavorite and a.SetIsFavorite then favorite(e,toyFavorite) end
                end
                rows[#rows+1]=e
            end
        end
    end
    table.sort(rows,sorted); return rows
end

local filters={{"All"},{"Collected",function(e) return e.owned end},{"Favorites",function(e) return e.favorite end},
    {"Missing",function(e) return not e.owned end}}
local function badge(data)
    local owned=0
    for _,e in ipairs(data) do if e.owned then owned=owned+1 end end
    return owned.." / "..#data.." collected"
end
local function pages()
    local out={}
    if _G.C_MountJournal then out[#out+1]={key="mounts",title="Mounts",icon="Mounts",rows=mounts} end
    if _G.C_PetJournal then out[#out+1]={key="pets",title="Companions",icon="Pet",rows=pets} end
    if _G.C_ToyBox then out[#out+1]={key="toys",title="Toys",icon="Collections",rows=toys} end
    if T:Call(_G.C_HeirloomInfo and _G.C_HeirloomInfo.HeirloomsAvailable) and _G.C_Heirloom then
        out[#out+1]={key="heirlooms",title="Heirlooms",icon="Equipment",rows=function() return P:HeirloomRows() end}
    end
    if _G.C_TransmogCollection then
        out[#out+1]={key="appearances",title="Appearances",icon="Character",rows=function(_,page) return P:WardrobeRows(page) end}
    end
    return out
end
local function render(v,host,page)
    if not v.catalog or v.catalog.tab~=page.key then
        if page.key=="toys" then T:Call(_G.C_ToyBox.ForceToyRefilter)
        elseif page.key=="appearances" then T:Call(_G.C_TransmogCollection.UpdateUsableAppearances) end
    end
    if page.key=="appearances" then page.categories=P:WardrobeCategories() end
    local f=page.key=="appearances" and {filters[2],filters[3]} or page.key=="heirlooms" and {filters[1],filters[2],filters[4]} or filters
    local c=P:Catalog(v,host,page,{rows=page.rows or function() return {} end,filters=f,badge=badge,
        empty="No items in this view."})
    v.loading=nil
    for _,row in ipairs(c.data) do
        if row.loading and row.itemID then v.loading=v.loading or {}; v.loading[row.itemID]=true end
    end
end
local targets={NEW_MOUNT_ADDED="mounts",MOUNT_JOURNAL_USABILITY_CHANGED="mounts",PLAYER_MOUNT_DISPLAY_CHANGED="mounts",
    MOUNT_JOURNAL_SEARCH_UPDATED="mounts",PET_JOURNAL_LIST_UPDATE="pets",COMPANION_UPDATE="pets",
    TOYS_UPDATED="toys",NEW_TOY_ADDED="toys",HEIRLOOMS_UPDATED="heirlooms",HEIRLOOM_UPGRADE_TARGETING_CHANGED="heirlooms",
    TRANSMOG_COLLECTION_UPDATED="appearances",TRANSMOG_COLLECTION_ITEM_FAVORITE_UPDATE="appearances",
    TRANSMOG_COLLECTION_SOURCE_ADDED="appearances",TRANSMOG_COLLECTION_SOURCE_REMOVED="appearances"}
local events={"GET_ITEM_INFO_RECEIVED"}
for name in pairs(targets) do events[#events+1]=name end
P:Register("Collections",{
    title="Collections",icon="Collections",pages=pages,custom=render,events=events,
    summary="Select an entry to preview it. Right-click a companion, mount or toy to change favorites.",
    event=function(v,event,id)
        if event=="GET_ITEM_INFO_RECEIVED" then return v.loading and number(id) and v.loading[id] or false end
        if not v.page or v.page.key~=targets[event] then return false end
    end,
    leave=function(v) v.loading=nil; P:ClearCatalog(v) end,
})
