local _,FS=...
local P,T,E=FS.GamePanels,FS.Tools,FS.Extensions
local function available()
    return E and type(E.JournalInstances)=="function" and type(E.JournalEncounters)=="function" or false
end
local function open(v)
    local j={instances=E:JournalInstances(),waiting={}}
    v.journal=j
    local known={}
    for _,instance in ipairs(j.instances) do known[instance.name:lower()]=instance end
    -- Forever exposes only part of the encounter journal. Use the same on-demand
    -- source catalog as Gear Advisor without loading item details until needed.
    local catalog=FS.modules.GearAdvisor:LoadGearCatalog()
    j.catalog=catalog
    for index,source in ipairs(catalog and catalog.sources or {}) do
        if source[1]=="Boss" and T:Text(source[2])~="" and T:Text(source[3])~="" then
            local name=source[2]:lower()
            local instance=known[name]
            if not instance then
                instance={id="Dungeon:"..name,name=source[2],kind="Dungeon",source="Gear catalog"}
                j.instances[#j.instances+1]=instance; known[name]=instance
            end
            instance.sources=instance.sources or {}
            instance.sources[index]=source[3]
        end
    end
    table.sort(j.instances,function(a,b) return a.name<b.name end)
    for _,instance in ipairs(j.instances) do
        if instance.kind=="Raid" then j.hasRaids=true else j.hasDungeons=true end
    end
end
local function pages(v)
    local j=v.journal
    local tabs={}
    if not j or j.hasDungeons or not j.hasRaids then tabs[#tabs+1]={key="dungeons",title="Dungeons",icon="Guide"} end
    if j and j.hasRaids then tabs[#tabs+1]={key="raids",title="Raids",icon="Groups"} end
    if j and j.instance then
        tabs[#tabs+1]={key="bosses",title="Bosses",icon="Enemy"}
        if j.boss and j.boss.section and _G.C_EncounterJournal and _G.C_EncounterJournal.GetSectionInfo then
            tabs[#tabs+1]={key="abilities",title="Abilities",icon="Spells"}
        end
        tabs[#tabs+1]={key="loot",title="Loot",icon="Loot"}
    end
    return tabs
end
local function selectInstance(j,instance)
    if j.instance==instance then return end
    j.instance=instance; j.boss=nil; j.loot=nil; j.waiting={}
    local bosses=E:JournalEncounters(instance)
    local byName={}
    for _,boss in ipairs(bosses) do
        byName[boss.name:lower()]=boss
        if T:Number(boss.id) then
            local name,_,id,root=T:Call(_G.EJ_GetEncounterInfo,boss.id)
            if name==boss.name and id==boss.id and T:Number(root) and root>0 then boss.section=root end
        end
    end
    local sources={}
    for id,name in pairs(instance.sources or {}) do
        local boss=byName[name:lower()]
        if not boss then
            boss={name=name,description="",items={}}
            bosses[#bosses+1]=boss; byName[name:lower()]=boss
        end
        sources[id]=boss
    end
    j.bosses=bosses; j.sources=sources
    if not instance.journalID then table.sort(bosses,function(a,b) return a.name<b.name end) end
end
local function instances(v,page)
    local rows={}
    local raid=page.key=="raids"
    local function choose(r)
        selectInstance(v.journal,r.instance)
        v.journal.boss=nil
        v:Select("bosses")
    end
    local function drops(r)
        selectInstance(v.journal,r.instance)
        v.journal.boss=nil
        v:Select("loot")
    end
    for _,instance in ipairs(v.journal.instances) do
        if raid==(instance.kind=="Raid") then
            local name,description,_,icon=T:Call(_G.EJ_GetInstanceInfo,instance.journalID)
            if not instance.journalID or name~=instance.name then description=nil; icon=nil end
            local sub=instance.source
            if instance.minimum then sub="Level "..instance.minimum..(instance.maximum and "–"..instance.maximum or "+") end
            local text=T:Text(description)
            if text~="" then text=text.."\n\n" end
            text=text..instance.kind.."   ·   "..instance.source
            if instance.sources and instance.source~="Gear catalog" then text=text.."\nIncludes Gear Advisor drops." end
            rows[#rows+1]={key=instance.id,instance=instance,name=instance.name,sub=sub,desc=text,icon=icon or (raid and 136116 or 136054),
                action="Bosses",run=choose,extra="All loot",second=drops}
        end
    end
    return rows
end
local function bosses(v)
    local j=v.journal
    local result={}
    local function drops(r) j.boss=r.encounter; v:Select("loot") end
    local function abilities(r) j.boss=r.encounter; v:Select("abilities") end
    local function notes() FS.modules.Workbench:Choose("Run Notes",j.instance) end
    for _,boss in ipairs(j.bosses) do
        local text=boss.description
        local note=E:RunNote(j.instance.name,boss.name)
        if note then text=text.."\n\nRun note\n"..T:Text(note.note) end
        if text=="" then text="Open Loot to see cataloged and observed items for this boss." end
        local row={name=boss.name,key=boss.name,icon=132155,encounter=boss,sub=j.instance.name,desc=text,action="Loot",run=drops}
        if boss.section and _G.C_EncounterJournal and _G.C_EncounterJournal.GetSectionInfo then
            row.extra="Abilities"; row.second=abilities
        elseif FS.modules.Workbench and FS:IsModuleEnabled("Workbench") then
            row.extra="Run notes"; row.second=notes
        end
        result[#result+1]=row
    end
    return result
end
local function abilities(v)
    local out,seen={},{}
    local boss=v.journal.boss
    local function visit(id,depth)
        while T:Number(id) and id>0 and not seen[id] and depth<=24 and #out<800 do
            seen[id]=true
            local s=T:Call(_G.C_EncounterJournal.GetSectionInfo,id)
            if type(s)~="table" then return end
            if FS.HUD:Safe(s.filteredByDifficulty) and not s.filteredByDifficulty then
                if T:Text(s.title)~="" then
                    local link=T:Text(s.link)
                    out[#out+1]={key=id,name=s.title,sub=boss.name,desc=T:Text(s.description),
                        icon=T:Number(s.abilityIcon) and s.abilityIcon>0 and s.abilityIcon or 136048,
                        link=link~="" and link or nil,spellID=T:Number(s.spellID) and s.spellID>0 and s.spellID or nil}
                end
                visit(s.firstChildSectionID,depth+1)
            end
            id=s.siblingSectionID
        end
    end
    visit(boss.section,1)
    return out
end
-- Expand the item/source index once per selected instance, not on item-cache updates.
local function indexLoot(j)
    local drops={}
    for _,boss in ipairs(j.bosses) do
        local set={}; drops[boss]=set
        for id in pairs(boss.items) do set[id]="Observed" end
    end
    if next(j.sources) then
        for id,item in pairs(j.catalog.items or {}) do
            for _,index in ipairs(item[3]) do
                local boss=j.sources[index]
                if boss then drops[boss][id]=drops[boss][id] or "Gear catalog" end
            end
        end
    end
    j.loot=drops
end
local function loot(v)
    local j=v.journal
    if not j.loot then indexLoot(j) end
    local rows={}
    local function goal(r)
        if v.journal~=j or not j.loot[r.encounter] or not j.loot[r.encounter][r.itemID] then return "Drop changed." end
        local existing,key=E:WishlistGoalForDrop(j.instance.name,r.encounter.name,r.itemID)
        if existing then
            if FS:IsModuleEnabled("Workbench") then FS.modules.Workbench:FocusWishlistGoal(key)
            else return "Enable Workbench to edit goals." end
            return
        end
        if r.wanted then return "The wishlist changed. Select the item again." end
        local ok,reason=E:AddWishlistItem(j.instance.name,r.encounter.name,r.itemID)
        return ok and "Added to Gear Wishlist." or reason
    end
    local function all() j.boss=nil; v:Render() end
    j.waiting={}
    for _,boss in ipairs(j.bosses) do
        if not j.boss or j.boss==boss then
            for id,source in pairs(j.loot[boss]) do
                local name,link,_,_,_,_,_,_,_,icon=T:Call(C_Item and C_Item.GetItemInfo or _G.GetItemInfo,id)
                if T:Text(name)=="" then name="Item "..id; j.waiting[id]=true end
                local item=E:WishlistGoalForDrop(j.instance.name,boss.name,id)
                local status=item and (item.acquired and "Acquired" or "Wanted") or source
                local row={key=boss.name..":"..id,itemID=id,name=name,link=link,icon=icon,encounter=boss,wanted=item~=nil,
                    sub=boss.name.."   ·   "..status,desc=j.instance.name.."\n"..boss.name.."\n\n"..source.."   ·   Item "..id,
                    action=item and "View goal" or "Add to wishlist",run=goal}
                if j.boss then row.extra="All bosses"; row.second=all end
                rows[#rows+1]=row
            end
        end
    end
    table.sort(rows,function(a,b)
        if a.encounter~=b.encounter then return a.encounter.name<b.encounter.name end
        return a.itemID<b.itemID
    end)
    return rows
end
local function render(v,host,page)
    local j=v.journal
    local fn=({bosses=bosses,loot=loot,abilities=abilities})[page.key] or instances
    local filters={{"All"}}
    if fn==loot then filters[2]={"Wishlist",function(r) return r.wanted end} end
    if fn~=instances then
        v.subtitle:SetText(j.instance.name..(fn~=bosses and j.boss and "   ·   "..j.boss.name or ""))
    end
    local c=P:Catalog(v,host,page,{rows=fn,filters=filters,
        empty=fn==loot and "No cataloged or observed drops for this view." or "No entries reported by the game or gear catalog."})
    c.filterButton:SetEnabled(#filters>1)
end
P:Register("Journal",{
    title="Adventure Guide",icon="Guide",available=available,pages=pages,onOpen=open,custom=render,
    events={"GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT"},
    event=function(v,_,id,ok)
        local j=v.journal
        if not j or not T:Number(id) or not j.waiting[id] or v.page.key~="loot" or ok==false then return false end
        j.waiting[id]=nil
    end,
    leave=function(v) P:ClearCatalog(v); v.journal=nil end,
})
