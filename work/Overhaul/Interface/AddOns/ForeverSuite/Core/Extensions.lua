local _,FS=...
local E={chat={},loot={items=0,value=0,unknown=0},undo={},alerts={},notifications={},noticeTimes={},audit={}}; FS.Extensions=E
E.alertCategories={'Keyword','Important cast','Waypoint arrival','Low durability','Level up','Low stock','Rare or elite','Run note','Wishlist acquired'}
local alertCategory={}
for _,category in ipairs(E.alertCategories) do alertCategory[category]=true end
local alertDefaults={sound='Silent',channel='SFX',popup=false,history=true}
local runAlertDefaults={sound='Silent',channel='SFX',popup=true,history=false}
local textLocaleKeys={
    tools="TEXT_TOOLS",apply="TEXT_APPLY",preview="TEXT_PREVIEW",cancel="TEXT_CANCEL",
    clear="TEXT_CLEAR",back="TEXT_BACK",close="TEXT_CLOSE",previous="TEXT_PREVIOUS",
    next="TEXT_NEXT",enabled="TEXT_ENABLED",disabled="TEXT_DISABLED",
    unavailable="TEXT_UNAVAILABLE",leaveCombat="TEXT_LEAVE_COMBAT",
}
FS.Text={}
function FS:SyncTextLocale()
    for field,key in pairs(textLocaleKeys) do
        FS.Text[field]=self:Tr(key)
    end
end
FS:SyncTextLocale()
FS.defaults.extras={palette="Original",nativeWindows=true,keywordsEnabled=false,captureChat=false,trackGroups=false,showPrivateNotes=false,
    discovery={enabled=false,elites=false,portrait=true},preparation={},wishlist={},runNotes={},encounterLoot={},
    keywords={},guildNotes={},guildFavorites={},recentGroups={},checklists={},npcRules={},importantSpells={},settingFavorites={},alerts={},waypointQueue={},contexts={},routes={},routeDetails={},gatheringRuns={}}
local copy,sameValue=FS.CopySettings,FS.SameSettings
E.Copy=copy
local listLimits=FS.PersonalLimits
function E:Allowed() return not InCombatLockdown() and not FS.databaseReadOnly and not (FS.modules.Vendor and FS.modules.Vendor.busy) end
function E:Data() return FS.db.extras end
local function runNoteKey(instance,boss)
    instance=FS.Tools:Text(instance):match('^%s*(.-)%s*$')
    boss=FS.Tools:Text(boss):match('^%s*(.-)%s*$')
    if instance=='' or boss=='' or #instance>80 or #boss>80 or instance:find('[|%c]') or boss:find('[|%c]') then return end
    return instance:lower()..'\031'..boss:lower(),instance,boss
end
function E:RunNote(instance,boss)
    local key=runNoteKey(instance,boss)
    return key and self:Data().runNotes[key] or nil
end
function E:SaveRunNote(instance,boss,note)
    if not self:Allowed() then return false,'Finish your current action before editing notes.' end
    local key,cleanInstance,cleanBoss=runNoteKey(instance,boss)
    note=FS.Tools:Text(note):match('^%s*(.-)%s*$')
    if not key or note=='' or #note>200 or note:find('[|%c]') then return false,'Enter an instance, boss and a plain-text note of up to 200 characters.' end
    local notes=self:Data().runNotes
    if not notes[key] then
        local count=0
        for _ in pairs(notes) do count=count+1 end
        if count>=100 then return false,'You can keep up to 100 run notes.' end
    end
    notes[key]={instance=cleanInstance,boss=cleanBoss,note=note}
    return true
end
local function wishlistEntry(instance,boss,item)
    instance=FS.Tools:Text(instance):match('^%s*(.-)%s*$')
    boss=FS.Tools:Text(boss):match('^%s*(.-)%s*$')
    if instance=='' or #instance>80 or #boss>80 or instance:find('[|%c]') or boss:find('[|%c]') then return end
    if not FS.Tools:Number(item) or item<1 or item>100000000 or item%1~=0 then return end
    return {instance=instance,boss=boss,item=item},instance:lower()..'\031'..boss:lower()..'\031'..item
end
function E:WishlistGoalForDrop(instance,boss,item)
    local _,key=wishlistEntry(instance,boss,item)
    if not key then return end
    local wishlist=self:Data().wishlist
    local goal=wishlist[key]
    if not goal then
        _,key=wishlistEntry(instance,'',item)
        goal=wishlist[key]
    end
    if goal then return goal,key end
end
function E:AddWishlistItem(instance,boss,item)
    if not self:Allowed() then return false,'Finish your current action before changing the wishlist.' end
    local entry,key=wishlistEntry(instance,boss,tonumber(item))
    if not entry then return false,'Enter an instance name and a valid item ID.' end
    local wishlist=self:Data().wishlist
    if wishlist[key] then return false,'That item is already on the wishlist for this source.' end
    local count=0
    for _ in pairs(wishlist) do count=count+1 end
        if count>=listLimits.wishlist then return false,'The wishlist holds up to 100 goals.' end
    entry.acquired=false; wishlist[key]=entry
    return true
end
local function routeName(name)
    if type(name)~="string" then return end
    name=name:match("^%s*(.-)%s*$")
    if #name>0 and #name<=40 and not name:find("[|%c]") then return name end
end
local function routeStops(stops)
    if type(stops)~="table" or #stops==0 or #stops>50 then return end
    local result={}
    for index,stop in pairs(stops) do
        if type(index)~="number" or index%1~=0 or index<1 or index>#stops or type(stop)~="table"
            or not FS.Tools:Number(stop.map) or stop.map<1 or stop.map%1~=0
            or not FS.Tools:Number(stop.x) or stop.x<0 or stop.x>1
            or not FS.Tools:Number(stop.y) or stop.y<0 or stop.y>1 then return end
        local name=type(stop.name)=="string" and stop.name or ""
        if #name>60 or name:find("[|%c]") then return end
        result[index]={map=stop.map,x=stop.x,y=stop.y,name=name~="" and name or "Waypoint"}
    end
    for i=1,#stops do if not result[i] then return end end
    return result
end
local function routeDetails(raw)
    if type(raw)~="table" then return end
    local function clean(value,limit)
        if value==nil then return "" end
        if type(value)~="string" or #value>limit or value:find("[|%c]") then return end
        return value:match("^%s*(.-)%s*$")
    end
    local profession,source=clean(raw.profession,32),clean(raw.source,100)
    if not profession or not source then return end
    local minimum,maximum=clean(raw.minimum,4),clean(raw.maximum,4)
    if not minimum or not maximum then return end
    if minimum~="" or maximum~="" then
        if profession=="" or not minimum:match("^%d+$") or not maximum:match("^%d+$")
            or tonumber(minimum)<1 or tonumber(maximum)<tonumber(minimum) then return end
        minimum,maximum=tostring(tonumber(minimum)),tostring(tonumber(maximum))
    end
    return {profession=profession,source=source,minimum=minimum,maximum=maximum}
end
function E:RouteTags(details)
    if not details or details.profession=="" then return "" end
    return details.profession..(details.minimum~="" and (" "..details.minimum.."-"..details.maximum) or "")
end
local function storeRouteDetails(entries,name,details)
    if details and (details.profession~="" or details.source~="") then entries[name]=details
    else entries[name]=nil end
end
function E:RouteLibraryFull()
    local count=0
    for _ in pairs(self:Data().routes) do
        count=count+1
        if count>=listLimits.routes then return true end
    end
    return false
end
function E:SaveRoute(name,stops,replace,details)
    if not self:Allowed() then return false,"Finish your current action before saving a route." end
    name=routeName(name)
    if not name then return false,"Enter a route name of 1 to 40 characters." end
    local route=routeStops(stops)
    if not route then return false,"A route needs 1 to 50 valid stops." end
    local data=self:Data()
    local routes=data.routes
    local metadata=details~=nil and routeDetails(details)
    if details~=nil and not metadata then return false,"Invalid profession, skill range or route source." end
    if routes[name] and not replace then return false,"That route name already exists." end
    if not routes[name] and self:RouteLibraryFull() then return false,"The library holds up to 30 routes." end
    routes[name]=route
    if metadata then storeRouteDetails(data.routeDetails,name,metadata) end
    return true
end
function E:PreviewRoute(code)
    local payload,message=self:Decode(code)
    if not payload then return nil,message end
    if type(payload)~="table" or payload.kind~="route" or payload.version~=1 then return nil,"Unknown route format." end
    local name,stops=routeName(payload.name),routeStops(payload.stops)
    if not name or not stops then return nil,"The route has an invalid name or stops." end
    local details=payload.details~=nil and routeDetails(payload.details)
    if payload.details~=nil and not details then return nil,"The route has invalid profession or source details." end
    if self:Data().routes[name] then return nil,"That route name already exists. Rename the local route first." end
    local message="Import "..name.." with "..#stops.." stops."
    local tags=self:RouteTags(details or nil)
    if tags~="" then message=message.." "..tags.."." end
    if details and details.source~="" then message=message.." Source listed by the author: "..details.source end
    return {name=name,stops=stops,details=details or nil},message
end
function E:RenameRoute(previous,newName,details)
    if not self:Allowed() then return false,"Finish your current action first." end
    local data=self:Data()
    local routes=data.routes
    local stops=routes[previous]
    if not stops then return false,"That route is no longer available." end
    if newName=="" then routes[previous]=nil; data.routeDetails[previous]=nil; return true end
    newName=routeName(newName)
    if not newName then return false,"Enter a route name of 1 to 40 characters." end
    if newName~=previous and routes[newName] then return false,"That route name already exists." end
    local metadata=details~=nil and routeDetails(details)
    if details~=nil and not metadata then return false,"Enter a profession and two whole skill levels in ascending order, or leave both levels empty. Use plain text for the source." end
    storeRouteDetails(data.routeDetails,newName,metadata or data.routeDetails[previous])
    if newName~=previous then
        routes[newName]=stops
        routes[previous]=nil
        data.routeDetails[previous]=nil
    end
    return true
end
function E:SaveContext(name)
    if not self:Allowed() or name=="" or #name>32 or name:find("[|%c]") then return false end
    local contexts=self:Data().contexts
    if not contexts[name] then
        local count=0
        for _ in pairs(contexts) do count=count+1 end
        if count>=12 then return false end
    end
    contexts[name]={
        layout=copy(FS.db.layout), alerts=copy(self:Data().alerts),
        tracker=FS.db.quests.tracker,
    }
    FS.modules.Profiles:PersistCurrent()
    return true
end
function E:UseContext(name)
    if not self:Allowed() then return false end
    local preset=self:Data().contexts[name]
    if type(preset)~="table" or type(preset.layout)~="table" or type(preset.layout.frames)~="table"
        or type(preset.alerts)~="table" or type(preset.tracker)~="boolean" then return false end
    local layout=FS.Layout
    layout:Stop()
    local previous=FS.db.layout.frames
    FS.db.layout=copy(preset.layout)
    FS:ApplyDefaults(FS.db.layout,FS.defaults.layout)
    layout:Normalize()
    self:Data().alerts=copy(preset.alerts)
    FS.db.quests.tracker=preset.tracker
    self:Normalize()
    for id in pairs(previous) do
        if not FS.db.layout.frames[id] then layout:RestoreTarget(id) end
    end
    FS.modules.Quests:SettingsChanged()
    FS.modules.Map:SettingsChanged()
    layout:ApplyAll()
    FS.modules.Profiles:PersistCurrent()
    return true
end
function E:Trim(map,limit)
    local count=0
    for _ in pairs(map) do
        count=count+1
        if count>limit then break end
    end
    if count<=limit then return end
    local keys={}; for key,value in pairs(map) do keys[#keys+1]={key=key,time=type(value)=="table" and tonumber(value.time) or 0} end
    table.sort(keys,function(a,b) if a.time~=b.time then return a.time>b.time end; return tostring(a.key)<tostring(b.key) end)
    for i=limit+1,#keys do map[keys[i].key]=nil end
end
function E:Normalize()
    FS:ApplyDefaults(FS.db.extras,FS.defaults.extras); local d=self:Data()
    if self.dataRef~=d then
        self.dataRef=d; self.queueActive=false; self.queueTarget=nil
        FS.modules.Map.activeGatheringProfession=nil
        if self.gathering then self:StopGatheringCapture() end
        for name,stops in pairs(d.routes) do
            d.routes[name]=routeName(name)==name and routeStops(stops) or nil
        end
        self:Trim(d.routes,listLimits.routes)
        local details={}
        for name in pairs(d.routes) do
            storeRouteDetails(details,name,routeDetails(d.routeDetails[name]))
        end
        d.routeDetails=details
        local wishlist={}
        for _,raw in pairs(d.wishlist) do
            if type(raw)=='table' then
                local entry,key=wishlistEntry(raw.instance,raw.boss,raw.item)
                if entry then entry.acquired=raw.acquired==true; wishlist[key]=entry end
            end
        end
        self:Trim(wishlist,listLimits.wishlist); d.wishlist=wishlist
        local notes={}
        for _,raw in pairs(d.runNotes) do
            if type(raw)=='table' then
                local key,instance,boss=runNoteKey(raw.instance,raw.boss)
                if key and type(raw.note)=='string' and #raw.note>0 and #raw.note<=200 and not raw.note:find('[|%c]') then
                    notes[key]={instance=instance,boss=boss,note=raw.note}
                end
            end
        end
        self:Trim(notes,100); d.runNotes=notes
    end
    if FS.db.workbench then FS.db.workbench.enabled=true end
    for name,preset in pairs(d.contexts) do
        if type(name)~="string" or #name==0 or #name>32 or name:find("[|%c]") or type(preset)~="table" then d.contexts[name]=nil end
    end
    self:Trim(d.contexts,12)
    if d.palette~="Original" and d.palette~="Color-friendly" and d.palette~="High contrast" then d.palette="Original" end
    for _,key in ipairs({"guildNotes","guildFavorites","recentGroups","checklists","npcRules","importantSpells","settingFavorites","alerts"}) do
        for id,value in pairs(d[key]) do if type(id)~="string" and type(id)~="number" then d[key][id]=nil
            elseif type(value)~="string" and type(value)~="boolean" and type(value)~="table" then d[key][id]=nil end end
        self:Trim(d[key],key=="settingFavorites" and 100 or 200)
    end
    for id,note in pairs(d.guildNotes) do
        if type(note)~="string" or note:find("[|%c]") then d.guildNotes[id]=nil else d.guildNotes[id]=note:sub(1,256) end
    end
    for _,key in ipairs({'guildFavorites','settingFavorites'}) do for id,value in pairs(d[key]) do if value~=true or type(id)~='string' then d[key][id]=nil end end end
    for id,r in pairs(d.recentGroups) do
        if type(id)~='string' or type(r)~='table' or type(r.name)~='string' or r.name:find('[|%c]') or type(r.time)~='number' or r.time~=r.time or r.time<0 then d.recentGroups[id]=nil else r.name=r.name:sub(1,100) end
    end
    for category,a in pairs(d.alerts) do
        if not alertCategory[category] then d.alerts[category]=nil
        else
            if type(a)~='table' then a={}; d.alerts[category]=a end
            FS:ApplyDefaults(a,category=='Run note' and runAlertDefaults or alertDefaults)
            if a.sound~='Bell' and a.sound~='Ready' and a.sound~='Warning' then a.sound='Silent' end
            if a.channel~='Master' and a.channel~='Dialog' then a.channel='SFX' end
        end
    end
    for id,rule in pairs(d.npcRules) do if not FS.Tools:Number(id) or id<1 or id%1~=0 or type(rule)~="table" then d.npcRules[id]=nil end end
    self:Trim(d.npcRules,64); self:Trim(d.recentGroups,100)
    for id,value in pairs(d.importantSpells) do if not FS.Tools:Number(id) or id<1 or id%1~=0 or value~=true then d.importantSpells[id]=nil end end
    local keywords={}; for _,word in ipairs(d.keywords) do if type(word)=="string" and #word>=2 and #word<=64 and not word:find('|',1,true) and #keywords<20 then keywords[#keywords+1]=word end end; d.keywords=keywords
    -- Refreshing a tool must not replace the live queue or clone every
    -- valid stop. Compact in place and rebuild only noncanonical entries.
    local queue,kept=d.waypointQueue,0
    for _,p in ipairs(queue) do
        if kept==50 then break end
        if type(p)=="table" and FS.Tools:Number(p.map) and p.map>=1 and p.map%1==0 and FS.Tools:Number(p.x) and FS.Tools:Number(p.y) and p.x>=0 and p.x<=1 and p.y>=0 and p.y<=1 then
            local wpName=type(p.name)=="string" and not p.name:find("[|%c]") and p.name:sub(1,60) or "Waypoint"
            local clean=p.name==wpName
            for key in pairs(p) do
                if key~="map" and key~="x" and key~="y" and key~="name" then clean=false; break end
            end
            kept=kept+1
            queue[kept]=clean and p or {map=p.map,x=p.x,y=p.y,name=wpName}
        end
    end
    for key in pairs(queue) do
        if type(key)~="number" or key<1 or key>kept or key%1~=0 then queue[key]=nil end
    end
    for name,list in pairs(d.checklists) do
        if type(name)~="string" or #name==0 or #name>32 or name:find("[|%c]") or type(list)~="table" then d.checklists[name]=nil
        else self:Trim(list,FS.checklistItemLimit); for id,count in pairs(list) do if not FS.Tools:Number(id) or id<1 or id%1~=0 or not FS.Tools:Number(count) or count<1 or count>100000 then list[id]=nil else list[id]=math.floor(count) end end end
    end; self:Trim(d.checklists,listLimits.checklists)
    for name,target in pairs(d.preparation) do
        if type(name)~='string' or #name==0 or #name>32 or name:find('[|%c]') or type(target)~='table' then d.preparation[name]=nil end
    end
    self:Trim(d.preparation,listLimits.preparation)
    local manager=FS.db.profiles
    if type(manager.backups)~="table" then manager.backups={} end
    if type(manager.characters)~="table" then manager.characters={} end
    for i=#manager.backups,1,-1 do local b=manager.backups[i]; if type(b)~='table' or type(b.name)~='string' or type(b.data)~='table' or type(b.reason)~='string' then table.remove(manager.backups,i) end end
    for key,name in pairs(manager.characters) do if type(key)~='string' or type(name)~='string' then manager.characters[key]=nil end end
    while #manager.backups>FS.profileBackupLimit do table.remove(manager.backups) end
end
-- Length-delimited data, not executable Lua. Parser limits protect pasted imports.
local maxTableEntries=10000
function E:Encode(value)
    local count=0
    local function encode(v,depth)
        count=count+1; assert(depth<=20 and count<=50000,"Profile too complex")
        local t=type(v)
        if t=="string" then assert(#v<=16384,"String too long"); return 's'..#v..':'..v end
        if t=="boolean" then return v and 'b1' or 'b0' end
        if t=="number" then assert(v==v and math.abs(v)<1e12,"Invalid number"); return 'n'..string.format('%.17g',v)..';' end
        assert(t=="table","Unsupported profile value")
        local keys={}
        for k in pairs(v) do
            assert(type(k)=="number" or type(k)=="string","Invalid key")
            assert(#keys<maxTableEntries,"Profile section exceeds the data limit")
            keys[#keys+1]=k
        end
        table.sort(keys,function(a,b) if type(a)~=type(b) then return type(a)<type(b) end; return a<b end)
        local out={'t'..#keys..':'}; for _,k in ipairs(keys) do out[#out+1]=encode(k,depth+1); out[#out+1]=encode(v[k],depth+1) end; return table.concat(out)
    end
    local out='FS1:'..encode(value,0); assert(#out<=200000,"Profile exceeds 200 KB"); return out
end
function E:Decode(text)
    local ok,value=pcall(function()
        if type(text)=="string" then text=text:match('^%s*(.-)%s*$') end
        assert(type(text)=="string" and #text<=200000 and text:sub(1,4)=='FS1:',"Not a ForeverSuite export")
        local at,nodes=5,0
        local function amount(delimiter,maximum)
            local endAt=text:find(delimiter,at,true); assert(endAt,"Truncated data")
            local digits=text:sub(at,endAt-1); assert(digits:match('^%d+$'),"Invalid length")
            local n=tonumber(digits); assert(n and n<=maximum,"Data limit exceeded"); at=endAt+1; return n
        end
        local function read(depth)
            nodes=nodes+1; assert(depth<=20 and nodes<=50000,"Profile too complex")
            local tag=text:sub(at,at); at=at+1
            if tag=='s' then local n=amount(':',16384); assert(at+n-1<=#text,"Truncated string"); local s=text:sub(at,at+n-1); at=at+n; return s end
            if tag=='b' then local b=text:sub(at,at); assert(b=='0' or b=='1',"Invalid boolean"); at=at+1; return b=='1' end
            if tag=='n' then local e=text:find(';',at,true); assert(e,"Invalid number"); local n=tonumber(text:sub(at,e-1)); assert(n and n==n and math.abs(n)<1e12,"Invalid number"); at=e+1; return n end
            assert(tag=='t',"Unknown data tag"); local n=amount(':',maxTableEntries); local result,seen={},{}
            for _=1,n do local k=read(depth+1); assert((type(k)=='number' or type(k)=='string') and not seen[k],"Invalid or duplicate key"); seen[k]=true; result[k]=read(depth+1) end; return result
        end
        local result=read(0); assert(at==#text+1,"Trailing data"); return result
    end)
    if ok then return value end; return nil,tostring(value)
end
local P=FS.modules.Profiles
-- Only these lists can cross the full settings export/import boundary. Keys
-- for guild favourites identify players even when the notes have been removed.
local sharedLists={wishlist=true,checklists=true,preparation=true,waypointQueue=true,routes=true,routeDetails=true}
-- A local profile can remember these choices. A pasted profile cannot opt the
-- player into capturing chat, recording names or displaying their private notes.
local localFields={
    extras={"captureChat","trackGroups","showPrivateNotes","keywordsEnabled","keywords"},
    talentAdvisor={"selected","activeBundle"},
}
local function exportSettings(self)
    local data=self:Snapshot()
    if data.extras then
        for key in pairs(sharedLists) do
            data.extras[key]=copy(FS.db.extras[key])
        end
    end
    -- Strip retired/unrecognized SavedVariables sections so exports always pass validation.
    for key,value in pairs(data) do
        if FS.defaults[key]==nil or type(value)~=type(FS.defaults[key]) then data[key]=nil end
    end
    for _,section in pairs(data) do if type(section)=="table" then section.history=nil end end
    for key,fields in pairs(localFields) do
        if data[key] then for _,field in ipairs(fields) do data[key][field]=nil end end
    end
    return data
end
function P:Export()
    local data=exportSettings(self)
    local ok,encoded=pcall(E.Encode,E,{format=1,settings=data})
    if not ok then return nil,tostring(encoded) end
    return encoded
end
function P:ExportCommunity(name,description,author,version)
    name=type(name)=='string' and name:match('^%s*(.-)%s*$') or ''
    if #name<1 or #name>32 or name:find('[|%c]') then return nil,'Enter a plain-text preset name between 1 and 32 characters.' end
    description=type(description)=='string' and description:match('^%s*(.-)%s*$') or ''
    author=type(author)=='string' and author:match('^%s*(.-)%s*$') or ''
    version=type(version)=='string' and version:match('^%s*(.-)%s*$') or ''
    if #description>256 or #author>64 or #version>32 or description:find('[|%c]') or author:find('[|%c]') or version:find('[|%c]') then return nil,'Preset metadata is invalid or too long.' end
    local settings=exportSettings(self)
    local layout=settings.layout
    if layout then layout.viewport=FS.Layout:ExportViewport(layout) end
    local ok,encoded=pcall(E.Encode,E,{
        format=1,
        preset={
            name=name,
            description=description,
            author=author,
            version=version,
        },
        settings=settings,
    })
    if not ok then return nil,tostring(encoded) end
    return encoded
end
-- Re-read local fields on apply, in case the player changed them after Preview.
-- A direct Import can omit a section entirely, unlike a selective import.
local function preserveLocal(settings,complete)
    for key,fields in pairs(localFields) do
        if settings[key] or complete then
            settings[key]=settings[key] or {}
            for _,field in ipairs(fields) do settings[key][field]=copy(FS.db[key][field]) end
        end
    end
    if complete then
        for key,defaults in pairs(FS.defaults) do
            if type(defaults)=="table" and type(defaults.history)=="table" then
                settings[key]=settings[key] or {}
                settings[key].history=copy(FS.db[key].history)
            end
        end
    end
end
local function validateSettingsTable(parsed)
    if type(parsed)~="table" or parsed.format~=1 or type(parsed.settings)~="table" then return nil,"Unknown export format" end
    if type(parsed.preset)=="table" and parsed.preset.scope~=nil and not P:ValidPublicPreset(parsed) then
        return nil,FS:Tr("PRESET_UNSUPPORTED")
    end
    local count=0
    for key,value in pairs(parsed.settings) do
        if key=="profiles" or key=="setup" or key=="patchLog" or key=="compatibility" or FS.defaults[key]==nil or type(value)~=type(FS.defaults[key]) then return nil,"Invalid settings section: "..tostring(key) end
        count=count+1
    end
    if count==0 then return nil,"Empty profile" end
    for key,list in pairs(parsed.settings.extras or {}) do
        if sharedLists[key] and type(list)=="table" then
            local fits,message=FS:ListCapacity(key,list)
            if not fits then return nil,message end
        end
    end
    local canonical=pcall(E.Encode,E,parsed)
    if not canonical then return nil,'Profile exceeds the supported data limits.' end
    preserveLocal(parsed.settings,false)
    return parsed.settings,"Validated "..count.." settings sections. Import replaces only the named profile; a backup is kept."
end
function P:PreviewImport(text)
    local parsed,err=E:Decode(text); if not parsed then return nil,err end
    return validateSettingsTable(parsed)
end
local function communitySettings(parsed)
    if type(parsed)~="table" or parsed.format~=1 or type(parsed.settings)~="table" or type(parsed.preset)~="table" then
        return nil,"Unknown community preset format"
    end
    local preset=parsed.preset
    for _,field in ipairs({"name","description","author","version"}) do
        if preset[field]~=nil and type(preset[field])~="string" then return nil,"Invalid community preset metadata" end
    end
    local settings,message=validateSettingsTable(parsed)
    if not settings then return nil,message end
    preset.name=type(preset.name)=='string' and preset.name:match('^%s*(.-)%s*$') or ''
    preset.description=type(preset.description)=='string' and preset.description:match('^%s*(.-)%s*$') or ''
    preset.author=type(preset.author)=='string' and preset.author:match('^%s*(.-)%s*$') or ''
    preset.version=type(preset.version)=='string' and preset.version:match('^%s*(.-)%s*$') or ''
    if #preset.name<1 or #preset.name>32 or #preset.description>256 or #preset.author>64 or #preset.version>32
        or preset.name:find('[|%c]') or preset.description:find('[|%c]') or preset.author:find('[|%c]') or preset.version:find('[|%c]') then
        return nil,"Invalid community preset metadata"
    end
    return settings,preset
end
function P:PreviewCommunityImport(text)
    local parsed,err=E:Decode(text)
    if not parsed then return nil,err end
    return communitySettings(parsed)
end
-- Personal lists are not in profile backups. Reject an overflowing merge
-- before loading the profile, otherwise Normalize could evict existing entries.
local function checkListCapacity(incoming)
    for key,limit in pairs(listLimits) do
        local additions,existing=incoming[key],FS.db.extras[key]
        if sharedLists[key] and type(additions)=="table" then
            local ok,message=FS:ListCapacity(key,additions)
            if not ok then return false,message end
        end
        if sharedLists[key] and key~="waypointQueue" and type(additions)=="table" and next(additions) then
            local count=0
            for _ in pairs(existing) do count=count+1 end
            for id in pairs(additions) do
                if existing[id]==nil then count=count+1 end
                if count>limit then
                    return false,"Too many entries in "..key.." (limit "..limit.."). Free space or deselect Extras."
                end
            end
        end
    end
    return true
end
-- Only local UI state can authorize imported vendor actions. Re-read live
-- protections on Apply so an old preview cannot drop a newly protected item.
local function prepareVendor(incoming,approved)
    local current=FS.db.vendor
    if not incoming then return copy(current) end
    FS:ApplyDefaults(incoming,FS.defaults.vendor)
    for id,keep in pairs(current.alwaysKeep) do
        if keep then incoming.alwaysKeep[id]=true end
    end
    for id,rule in pairs(current.rules) do
        local minimum=math.max(rule.keep or 0,rule.target or 0)
        if minimum>0 or not rule.junk then
            local other=incoming.rules[id]
            if type(other)~="table" then other={}; incoming.rules[id]=other end
            local keep=FS.modules.Vendor:ValidNumber(other.keep,0,100000) or 0
            other.keep=math.max(keep,minimum)
            if not rule.junk then other.junk=false end
        end
    end
    if not approved then
        incoming.mode="manual"
        incoming.autoRepair=false
        incoming.autoRestock=false
        if current.protectRare then incoming.protectRare=true end
    end
    return incoming
end

local function saveImport(self,name,data,importVendor,approved)
    if not self:Allowed() or type(data)~="table" or type(name)~="string" then return false end
    name=name:match('^%s*(.-)%s*$'); if #name<1 or #name>32 then return false end
    local checked=copy(data)
    -- Personal lists from an import join the player's own lists. They are never stored in a profile.
    local incomingPersonal=type(checked.personalLists)=="table" and checked.personalLists or {}
    checked.personalLists=nil
    if checked.extras then
        for key in pairs(FS.PersonalKeys) do
            if checked.extras[key]~=nil and incomingPersonal[key]==nil then incomingPersonal[key]=checked.extras[key] end
            checked.extras[key]=nil
        end
    end
    local fits,message=checkListCapacity(incomingPersonal)
    if not fits then return false,message end
    if importVendor then checked.vendor=prepareVendor(checked.vendor,approved) end
    preserveLocal(checked,true)
    local loaded=self:Load(name,nil,checked,"Before import")
    if not loaded then return false end
    local mergedAny=false
    for key,value in pairs(incomingPersonal) do
        if sharedLists[key] and type(value)=="table" and next(value) then
            FS.db.extras[key]=FS.MergePersonal(key,FS.db.extras[key],value)
            mergedAny=true
        end
    end
    if mergedAny and FS.Extensions then
        FS.Extensions.dataRef=nil
        FS.Extensions:Normalize()
    end
    return loaded
end
function P:Import(name,data)
    local ok,code=pcall(E.Encode,E,{format=1,settings=data})
    local checked=ok and self:PreviewImport(code)
    if not checked then return false end
    return saveImport(self,name,checked,true,false)
end

function P:ReviewImport(code)
    return self:ReviewAnyImport(code)
end
local function reviewCommunity(self,parsed)
    local incoming,preset=communitySettings(parsed)
    if not incoming then return nil,preset end
    local review,message=self:ReviewSections(incoming,"This preset matches your current settings.",preset.scope)
    if not review then return nil,message,incoming end
    review.preset=preset
    local version=preset.version~="" and " v"..preset.version or ""
    return review,"Community preset: "..preset.name..version..(preset.author~="" and " by "..preset.author or "")..". Click Select all or Include section, then Apply.",incoming
end
function P:ReviewCommunityImport(code)
    local parsed,err=E:Decode(code)
    if not parsed then return nil,err end
    return reviewCommunity(self,parsed)
end
function P:ReviewAnyImport(code,online)
    local parsed,err=E:Decode(code)
    if not parsed then return nil,err end
    if online and (type(parsed)~="table" or type(parsed.preset)~="table" or parsed.preset.scope~="hud-v1") then
        return nil,FS:Tr("PRESET_UNSUPPORTED")
    end
    if type(parsed)=="table" and parsed.preset~=nil then return reviewCommunity(self,parsed) end
    local incoming,message=validateSettingsTable(parsed)
    if not incoming then return nil,message end
    local review,reviewMsg=self:ReviewSections(incoming,"This export matches your current settings.")
    return review,reviewMsg,incoming
end
function P:OpenExportDialog(defaultName,onReturn)
    if not self:Allowed() then return false end
    local initial=type(defaultName)=='string' and defaultName:match('^%s*(.-)%s*$') or ''
    if initial=='' then initial=FS.db.profiles.current end
    E:Form('Export UI layout & settings',{
        {label='Preset name (used when importing in Setup or Profiles)',value=initial,limit=32},
        {label='Description (optional)',limit=256},
        {label='Author (optional)',limit=64},
        {label='Version (optional)',limit=32},
    },function(presetName,description,author,version)
        local code,message=self:ExportCommunity(presetName,description,author,version)
        if not code then return false,message end
        local saved,saveMessage=self:SaveCommunityPreset(code)
        if not saved then FS:Print('Preset exported but not added to the local library: '..tostring(saveMessage)) end
        local dialog=E:TextDialog('Export: '..presetName,code,true,nil,nil,onReturn,false,'Profiles')
        if dialog then
            dialog.status:SetText('Select all, then Ctrl+C. Paste in Profiles -> Import layout & settings or Setup -> Import community preset.')
            dialog:Layout()
        end
        return true
    end,'Export string',onReturn,'Profiles')
    return true
end
function P:OpenImportDialog(defaultName,onReturn)
    if not self:Allowed() then return false end
    local fallback=type(defaultName)=='string' and defaultName:match('^%s*(.-)%s*$') or ''
    if fallback=='' then fallback='Imported' end
    local pastedCode
    local dialog=E:TextDialog('Import UI layout & settings','',false,
        function(code)
            pastedCode=code
            return self:ReviewAnyImport(code)
        end,
        function(review)
            local profileName=(review.preset and review.preset.name) or fallback
            local applied,reason=self:ImportSelected(profileName,review)
            if not applied then return false,reason end
            if review.preset and pastedCode then
                local saved,saveMessage=self:SaveCommunityPreset(pastedCode)
                if not saved then FS:Print('Preset imported but not added to the local library: '..tostring(saveMessage)) end
            end
            return true
        end,onReturn,true,'Profiles')
    if dialog then
        dialog.status:SetText('Paste a ForeverSuite layout & settings or community preset string, then click Preview.')
        dialog:Layout()
    end
    return true
end
function P:ReviewSaved(name)
    if name==FS.db.profiles.current then return nil,"This profile is already active." end
    local saved=FS.db.profiles.saved[name]
    if not saved then return nil,"This profile is no longer available." end
    return self:ReviewSections(copy(saved),"This profile matches your current settings.")
end
function P:ReviewSections(incoming,unchanged,scope,fullRestore)
    local baseline=self:Snapshot()
    if scope=="hud-v1" then incoming.layout=self:MergePublicLayout(incoming.layout,baseline.layout) end
    local migrated=FS:MigrateData(incoming)
    if migrated=="newer" then return nil,"This profile was saved by a newer ForeverSuite version. Update the addon to use it." end
    if migrated==false then return nil,"This profile could not be upgraded to the current settings format." end
    if fullRestore then
        FS:ApplyDefaults(incoming,FS.defaults)
        incoming=self:Snapshot(incoming)
    end
    incoming.schemaVersion=nil
    local sections={}
    local personalLists
    for key,value in pairs(incoming) do
        local current=baseline[key]
        if type(value)=="table" then
            if not fullRestore then value.history=type(current)=="table" and copy(current.history) or nil end
            if type(FS.defaults[key])=="table" then FS:ApplyDefaults(value,FS.defaults[key]) end
            if key=="quests" then value.partyProgress=nil end
            -- A list can be the only change. Compare the effective merge without
            -- touching the player's lists or treating omitted entries as deletions.
            if key=="extras" then
                personalLists={}
                for personal in pairs(FS.PersonalKeys) do
                    local list=value[personal]
                    value[personal]=nil
                    if not fullRestore and sharedLists[personal] and type(list)=="table" and next(list) then
                        local existing=FS.db.extras[personal]
                        if not sameValue(existing,list) and not sameValue(existing,FS.MergePersonal(personal,copy(existing),list)) then
                            personalLists[personal]=list
                        end
                    end
                end
            end
        end
        local additions=key=="extras" and personalLists and next(personalLists)
        if additions or not sameValue(current,value) then
            local changes={}
            if additions then for field in pairs(personalLists) do changes[#changes+1]=field end end
            if type(current)=="table" and type(value)=="table" then
                for field,setting in pairs(value) do
                    if not sameValue(current[field],setting) then changes[#changes+1]=tostring(field) end
                end
                for field in pairs(current) do
                    if value[field]==nil then changes[#changes+1]=tostring(field) end
                end
                table.sort(changes)
            end
            sections[#sections+1]={key=key,changes=changes}
        end
    end
    if fullRestore then
        for key in pairs(baseline) do
            if key~="schemaVersion" and incoming[key]==nil then sections[#sections+1]={key=key,changes={"reset"}} end
        end
    end
    if #sections==0 then return nil,unchanged end
    table.sort(sections,function(a,b) return a.key<b.key end)
    return {incoming=incoming,sections=sections,selected={},profile=FS.db.profiles.current,personalLists=personalLists},
        "Compared with your active profile. Click Select all or Include section, then Apply."
end

function P:ImportSelected(name,review)
    if FS.db.profiles.current~=review.profile then
        return false,"Your active profile changed. Click Preview to compare again."
    end
    if #name>32 then return false,"Use a profile name of 32 characters or fewer." end
    local data=self:Snapshot()
    local included=false
    for _,section in ipairs(review.sections) do
        if review.selected[section.key] then
            local current=data[section.key]
            local incoming
            if section.key=="layout" and review.preset and review.preset.scope=="hud-v1" then
                incoming=self:MergePublicLayout(review.incoming.layout,current)
            else incoming=copy(review.incoming[section.key]) end
            if type(incoming)=="table" then incoming.history=type(current)=="table" and copy(current.history) or nil end
            data[section.key]=incoming
            included=true
        end
    end
    if not included then return false,"Select at least one section." end
    if not self:Allowed() then return false,"Finish your current action before applying the profile." end
    if review.selected.extras then data.personalLists=review.personalLists end
    return saveImport(self,name,data,review.selected.vendor,review.vendorConsent==true)
end
function E:CharacterKey()
    local name=FS.Tools:Call(UnitName,"player"); local realm=FS.Tools:Call(GetNormalizedRealmName) or FS.Tools:Call(GetRealmName) or "Realm"
    return FS.Tools:Text(name)~="" and name..'-'..realm or nil
end
function E:StockRecords()
    return FS.Hub:Characters()
end
function E:RecordStock()
    if not self:Allowed() or not FS.Hub:Writable() then return false end
    local key=self:CharacterKey()
    if not key or not C_Container or not C_Container.GetContainerNumSlots or not C_Container.GetContainerItemInfo then return false end
    local ok,_,counts,unknown=pcall(FS.modules.Vendor.Snapshot,FS.modules.Vendor)
    if not ok or type(counts)~="table" or unknown~=0 then return false end
    local records=self:StockRecords()
    local record=type(records[key])=="table" and records[key] or {}
    local stamp=time and time() or 0
    FS.Hub:Identify(record,key)
    record.bags={counts=counts,time=stamp}; record.time=stamp
    records[key]=record
    FS.Hub:Trim()
    return true
end
local function foreverProfessions()
    local T=FS.Tools
    if not Enum or not Enum.Profession or not C_TradeSkillUI or not C_TradeSkillUI.GetProfessionSkillLineID
        or not C_SkillInfo or not C_SkillInfo.GetSkillLineInfoByID then return end
    local rows,seen={},{}
    for _,name in ipairs({"FirstAid","Blacksmithing","Leatherworking","Alchemy","Herbalism","Cooking","Mining",
        "Tailoring","Engineering","Enchanting","Fishing","Skinning"}) do
        local profession=Enum.Profession[name]
        local id=T:Number(profession) and T:Call(C_TradeSkillUI.GetProfessionSkillLineID,profession)
        if T:Number(id) and id>0 and not seen[id] then
            seen[id]=true
            local skill=T:Call(C_SkillInfo.GetSkillLineInfoByID,id)
            if type(skill)=="table" and T:Text(skill.name)~="" and T:Number(skill.rank)
                and T:Number(skill.maxRank) and skill.rank>0 and skill.maxRank>=skill.rank then
                rows[#rows+1]={name=skill.name,skill=skill.rank,maximum=skill.maxRank}
            end
        end
    end
    table.sort(rows,function(a,b) return a.name<b.name end)
    return rows
end
function E:ObservedProfessions()
    if type(GetProfessions)~="function" or type(GetProfessionInfo)~="function" then return foreverProfessions() end
    local values={pcall(GetProfessions)}
    if not values[1] then return foreverProfessions() end
    local rows,seen={},{}
    for index=2,9 do
        local id=values[index]
        if not FS.HUD:Safe(id) or (id~=nil and not FS.Tools:Number(id)) then return end
        if id and id>0 and not seen[id] then
            local name,_,skill,maximum=FS.Tools:Call(GetProfessionInfo,id)
            if FS.Tools:Text(name)=="" or not FS.Tools:Number(skill) or not FS.Tools:Number(maximum) or skill<0 or maximum<skill then return end
            seen[id]=true
            rows[#rows+1]={name=name,skill=skill,maximum=maximum}
        end
    end
    table.sort(rows,function(a,b) return a.name<b.name end)
    return rows
end
local standingNames={[1]="Hated",[2]="Hostile",[3]="Unfriendly",[4]="Neutral",[5]="Friendly",[6]="Honored",[7]="Revered",[8]="Exalted"}
E.standingNames=standingNames
function E:ObservedReputations()
    local T=FS.Tools
    local api=C_Reputation
    local count=T:Call(api and api.GetNumFactions or GetNumFactions)
    if not T:Number(count) or count<=0 then return nil end
    local watchedName
    if api and type(api.GetWatchedFactionData)=="function" then
        local w=T:Call(api.GetWatchedFactionData)
        if type(w)=="table" and T:Text(w.name)~="" then watchedName=w.name end
    elseif type(GetWatchedFactionInfo)=="function" then
        local w=T:Call(GetWatchedFactionInfo)
        if T:Text(w)~="" then watchedName=w end
    end
    local items,seen={},{}
    for i=1,math.min(count,500) do
        local data=api and type(api.GetFactionDataByIndex)=="function" and T:Call(api.GetFactionDataByIndex,i) or nil
        local name,standing,barMin,barMax,barValue,factionID,isHeader,hasRep,isWatched
        if type(data)=="table" then
            name=T:Text(data.name)
            standing=T:Number(data.reaction) and data.reaction or nil
            barMin=T:Number(data.currentReactionThreshold) and data.currentReactionThreshold or 0
            barMax=T:Number(data.nextReactionThreshold) and data.nextReactionThreshold or 0
            barValue=T:Number(data.currentStanding) and data.currentStanding or 0
            factionID=T:Number(data.factionID) and data.factionID or nil
            isHeader=data.isHeader==true; hasRep=data.isHeaderWithRep==true
            isWatched=data.isWatched==true
        elseif type(GetFactionInfo)=="function" then
            local n,_,s,bMin,bMax,bVal,_,_,hdr,_,hRep,isW,_,fid=T:Call(GetFactionInfo,i)
            name=T:Text(n)
            standing=T:Number(s) and s or nil
            barMin=T:Number(bMin) and bMin or 0
            barMax=T:Number(bMax) and bMax or 0
            barValue=T:Number(bVal) and bVal or 0
            factionID=T:Number(fid) and fid or nil
            isHeader=hdr==true; hasRep=hRep==true; isWatched=isW==true
        end
        if name and name~="" and standing and (not isHeader or hasRep) and not seen[name] then
            seen[name]=true
            local current=math.max(0,barValue-barMin)
            local span=math.max(0,barMax-barMin)
            local watched=isWatched or (watchedName~=nil and name==watchedName)
            if watched and not watchedName then watchedName=name end
            items[#items+1]={id=factionID,name=name,standing=standing,value=current,max=span,watched=watched or nil}
        end
    end
    table.sort(items,function(a,b)
        if (a.watched==true)~=(b.watched==true) then return a.watched==true end
        return a.name<b.name
    end)
    return {items=items,watched=watchedName}
end
function E:RecordReputations()
    if not self:Allowed() then return false,"Leave combat or finish the current vendor action before recording." end
    if not FS.Hub:Writable() then return false,"Character data is read-only. Update ForeverSuite to record reputations." end
    local key=self:CharacterKey()
    if not key then return false,"The current character is unavailable." end
    local reps=self:ObservedReputations()
    if not reps or #reps.items==0 then return false,"No readable reputation factions available." end
    local records=self:StockRecords()
    local record=type(records[key])=="table" and records[key] or {}
    local stamp=time and time() or 0
    FS.Hub:Identify(record,key)
    record.reputations={items=reps.items,watched=reps.watched,time=stamp}
    record.time=stamp; records[key]=record; FS.Hub:Trim()
    return true,"Recorded "..#reps.items.." factions for "..key.."."
end
local function achievementCriteria(id)
    if type(GetAchievementNumCriteria)~="function" or type(GetAchievementCriteriaInfo)~="function" then return 0,0 end
    local T=FS.Tools
    local count=T:Call(GetAchievementNumCriteria,id)
    if not T:Number(count) or count<=0 then return 0,0 end
    local done,total=0,math.min(count,50)
    for i=1,total do
        local _,_,complete=T:Call(GetAchievementCriteriaInfo,id,i)
        if complete==true then done=done+1 end
    end
    return done,total
end
function E:ObservedAchievements(summaryOnly)
    local T=FS.Tools
    if type(GetCategoryList)~="function" or type(GetCategoryNumAchievements)~="function" or type(GetAchievementInfo)~="function" then
        return nil
    end
    local categories=T:Call(GetCategoryList)
    if type(categories)~="table" then return nil end
    local items,seen={},{}
    local completedCount,totalPoints,observed=0,0,0
    for _,catID in ipairs(categories) do
        if observed>=1000 then break end
        if T:Number(catID) then
            local catName,isLegacy
            if not summaryOnly then
                catName=type(GetCategoryInfo)=="function" and T:Text(T:Call(GetCategoryInfo,catID)) or ("Category "..catID)
                local lowCat=catName:lower()
                isLegacy=lowCat:find("legacy",1,true)~=nil or lowCat:find("challenge",1,true)~=nil or lowCat:find("forever",1,true)~=nil
            end
            local total=T:Call(GetCategoryNumAchievements,catID)
            if T:Number(total) and total>0 then
                for i=1,math.min(total,200) do
                    if observed>=1000 then break end
                    local id,name,points,completed,_,_,_,description=T:Call(GetAchievementInfo,catID,i)
                    if T:Number(id) and not seen[id] and T:Text(name)~="" then
                        seen[id]=true
                        local pts=T:Number(points) and points or 0
                        local done=completed==true
                        observed=observed+1
                        if done then completedCount=completedCount+1; totalPoints=totalPoints+pts end
                        if not summaryOnly then
                            local doneCrit,totalCrit=achievementCriteria(id)
                            items[#items+1]={id=id,name=name,points=pts,completed=done,category=catName,legacy=isLegacy,
                                doneCriteria=doneCrit,totalCriteria=totalCrit,description=T:Text(description)}
                        end
                    end
                end
            end
        end
    end
    if summaryOnly then return {completed=completedCount,total=observed,points=totalPoints} end
    table.sort(items,function(a,b)
        if a.legacy~=b.legacy then return a.legacy end
        if a.completed~=b.completed then return not a.completed end
        if a.category~=b.category then return a.category<b.category end
        return a.name<b.name
    end)
    return {items=items,completed=completedCount,total=#items,points=totalPoints}
end
function E:RecordAchievements()
    if not self:Allowed() then return false,"Leave combat or finish the current vendor action before recording." end
    if not FS.Hub:Writable() then return false,"Character data is read-only. Update ForeverSuite to record achievements." end
    local key=self:CharacterKey()
    if not key then return false,"The current character is unavailable." end
    local data=self:ObservedAchievements(true)
    if not data or data.total==0 then return false,"No readable achievements or Legacy Challenges available." end
    local records=self:StockRecords()
    local record=type(records[key])=="table" and records[key] or {}
    local stamp=time and time() or 0
    FS.Hub:Identify(record,key)
    record.achievements={completed=data.completed,total=data.total,points=data.points,time=stamp}
    record.time=stamp; records[key]=record; FS.Hub:Trim()
    return true,"Recorded "..data.completed.." / "..data.total.." achievements ("..data.points.." pts) for "..key.."."
end
function E:RecordCharacter()
    if not self:Allowed() then return false,"Leave combat or finish the current vendor action before recording." end
    if not FS.Hub:Writable() then return false,"Character data is read-only because it was saved by a newer ForeverSuite version. Update the addon to record characters." end
    local key=self:CharacterKey()
    if not key then return false,"The current character is unavailable." end
    local bags=self:RecordStock()
    local records=self:StockRecords()
    local record=type(records[key])=="table" and records[key] or {}
    FS.Hub:Identify(record,key)
    local stamp=time and time() or 0
    local professions=self:ObservedProfessions()
    if professions then record.professions={items=professions,time=stamp} end
    local reps=self:ObservedReputations()
    local repRead=reps and #reps.items>0
    if repRead then record.reputations={items=reps.items,watched=reps.watched,time=stamp} end
    local achs=self:ObservedAchievements(true)
    local achRead=achs and achs.total>0
    if achRead then record.achievements={completed=achs.completed,total=achs.total,points=achs.points,time=stamp} end
    local ok,gear=pcall(FS.modules.Gear.Snapshot,FS.modules.Gear)
    local gearRead=ok and type(gear)=="table" and not gear.incomplete and FS.Tools:Number(gear.equipped) and gear.equipped>0 and type(gear.items)=="table"
    if gearRead then
        local items={}
        for _,row in ipairs(gear.items) do
            if row.equipped then
                items[#items+1]={slot=row.label,id=FS.Tools:Number(row.id) and row.id or nil,
                    name=FS.Tools:Text(row.name),level=row.itemLevel}
            end
        end
        record.gear={items=items,level=gear.averageItemLevel,lowest=gear.lowest,time=stamp}
    end
    local recorded={}
    if bags then recorded[#recorded+1]="bags" end
    if professions then recorded[#recorded+1]="professions" end
    if gearRead then recorded[#recorded+1]="gear" end
    if repRead then recorded[#recorded+1]="reputations" end
    if achRead then recorded[#recorded+1]="achievements" end
    if #recorded==0 then return false,"No readable sections. Previous records were kept." end
    record.time=stamp; records[key]=record; FS.Hub:Trim()
    local partial=#recorded<5 and " Previous records were kept for unreadable sections." or ""
    return true,"Updated "..table.concat(recorded,", ").."."..partial
end
-- Optional detail is supplied only by the planner. Plain aggregate queries
-- require no temporary tables or clock reads.
function E:ObservedStock(id,sameRealmOnly,detail)
    local total=0
    local current=self:CharacterKey()
    if not current then return total end
    local realm=current:match("^[^-]+%-(.+)$")
    for key,record in pairs(self:StockRecords()) do
        local bags=type(record)=="table" and record.bags
        if type(key)=="string" and key~=current and type(bags)=="table" and type(bags.counts)=="table" then
            local n=bags.counts[id]
            if FS.Tools:Number(n) and n>0 and n%1==0 then
                local same=realm and key:match("^[^-]+%-(.+)$")==realm
                if same or not sameRealmOnly then total=total+n end
                if detail then
                    local group=same and "same" or "other"
                    local date=same and "sameTime" or "otherTime"
                    -- An undated record must never inherit the newest login time.
                    local stamp=detail.now and FS.Tools:Number(bags.time) and bags.time>0 and bags.time<=detail.now and bags.time or 0
                    detail[group]=detail[group]+n
                    detail[date]=math.min(detail[date] or stamp,stamp)
                end
            end
        end
    end
    return total
end
function P:AssignCharacter(name)
    if not E:Allowed() or (name and not FS.db.profiles.saved[name]) then return false end
    local key=E:CharacterKey(); if not key then return false end
    FS.db.profiles.characters[key]=name; return true
end
function E:SettingsSnapshot()
    if not FS.db then return end
    local out={}
    for key,value in pairs(FS.db) do
        if key~="profiles" and key~="patchLog" and key~="setup" and key~="workbench" and key~="compatibility" then
            if type(value)~="table" then out[key]=value
            else local section={}; out[key]=section
                for k,v in pairs(value) do if type(v)~="table" then section[k]=v end end
            end
        end
    end
    out.appearance=copy(FS.db.appearance)
    out.typography=copy(FS.db.typography); out.layout=copy(FS.db.layout); out.nameplates.positions=copy(FS.db.nameplates.positions)
    for _,key in ipairs({'keywords','checklists','npcRules','importantSpells','settingFavorites','alerts','guildFavorites','guildNotes'}) do out.extras[key]=copy(FS.db.extras[key]) end
    return out
end
function E:ResetUndo()
    self.undo={}
    -- An outer SettingAction may still hold the previous profile's snapshot.
    self.skipUndo=(self.actionDepth or 0)>0
end
function E:RememberChange(before)
    if (self.actionDepth or 0)>0 then return end
    if self.skipUndo then self.skipUndo=false; return end
    if not before or self.undoing or not self:Allowed() then return end
    local after=self:SettingsSnapshot()
    if not sameValue(before,after) then
        -- Store per-record inverses, never an entire personal list.
        local changes={}
        for key in pairs(FS.PersonalKeys) do
            local old,new=before.extras[key],after.extras[key]
            if old and new then
                for id,value in pairs(old) do
                    if not sameValue(value,new[id]) then
                        changes[#changes+1]={key=key,id=id,old=value,expected=new[id]}
                    end
                end
                for id,value in pairs(new) do
                    if old[id]==nil then changes[#changes+1]={key=key,id=id,expected=value} end
                end
                before.extras[key]=nil
            end
        end
        table.insert(self.undo,1,{settings=before,changes=changes})
        if #self.undo>10 then table.remove(self.undo) end
    end
end
local function packResults(...) return select('#',...),{...} end
function FS:NavigateAction(callback,...)
    if not callback then return end
    local count,result=packResults(pcall(callback,...))
    if not result[1] then error(result[2],0) end
    if count>1 then return unpack(result,2,count) end
end
function FS:SettingAction(callback,...)
    if not callback then return end
    local E=self.Extensions
    local before=E and (E.actionDepth or 0)==0 and E:SettingsSnapshot()
    if E then E.actionDepth=(E.actionDepth or 0)+1 end
    local count,result=packResults(pcall(callback,...))
    if E then E.actionDepth=E.actionDepth-1 end
    if not result[1] then error(result[2],0) end
    if E then E:RememberChange(before); if E.UpdateFilters and FS.db then E:UpdateFilters() end; if E.SyncEvents and FS.db then E:SyncEvents() end end
    if count>1 then return unpack(result,2,count) end
end
function E:Undo()
    if not self:Allowed() then FS:Print(FS.Text.leaveCombat); return false end
    if not self.undo[1] then FS:Print('No settings change to undo.'); return false end
    local action=self.undo[1]
    local snapshot=action.settings
    local staged={}
    for _,change in ipairs(action.changes) do
        local key,id=change.key,change.id
        local list=staged[key] or copy(FS.db.extras[key])
        if not sameValue(list[id],change.expected) then
            FS:Print("Personal data changed since this action. Undo cancelled.")
            return false
        end
        list[id]=change.old
        staged[key]=list
    end
    for key,list in pairs(staged) do
        local fits,message=FS:ListCapacity(key,list)
        if not fits then FS:Print(message); return false end
    end
    table.remove(self.undo,1); self.undoing=true
    for _,change in ipairs(action.changes) do FS.db.extras[change.key][change.id]=change.old end
    local previousFrames=FS.db.layout.frames
    for key,value in pairs(snapshot) do
        if key=="appearance" then FS.db.appearance=copy(value)
        elseif type(value)=="table" and type(FS.db[key])=="table" then
            for k in pairs(FS.db[key]) do
                if type(FS.db[key][k])~="table" and value[k]==nil then FS.db[key][k]=nil end
            end
            for k,v in pairs(value) do FS.db[key][k]=copy(v) end
        else FS.db[key]=value end
    end
    FS.Visibility:Configure()
    FS.Performance:ConfigureDynamic()
    for _,module in FS:EachModule() do if module.SettingsChanged then module:SettingsChanged() end end
    for id in pairs(previousFrames) do
        if not FS.db.layout.frames[id] then FS.Layout:RestoreTarget(id) end
    end
    FS.Layout:ApplyAll()
    FS.Typography:Apply(); FS.Themes:Refresh(); self:Refresh(); FS:RefreshConfig()
    FS.GamePanels:Sync()
    FS.Context:Discover()
    FS.modules.Profiles:PersistCurrent()
    FS.Compatibility:QueueConflictScan()
    self.undoing=false; self.skipUndo=(self.actionDepth or 0)>0; return true
end
function E:AlertOptions(category,edit)
    local data=self:Data().alerts[category]
    if type(data)=="table" then return data end
    local defaults=category=='Run note' and runAlertDefaults or alertDefaults
    if not edit then return defaults end
    data=copy(defaults)
    self:Data().alerts[category]=data
    return data
end
local alertKits={Bell=(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON) or 856,
    Ready=(SOUNDKIT and SOUNDKIT.READY_CHECK) or 8960,Warning=(SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959}
function E:Alert(category,force,detail,portraitUnit)
    if not alertCategory[category] then return false end
    local data=self:AlertOptions(category)
    local now=GetTime(); local last=self.alerts[category]
    local quiet=FS.AFK and FS.AFK.active
    local kit=alertKits[data.sound]
    local played=not quiet and kit~=nil and type(PlaySound)=="function" and (force or not last or now-last>=10)
    if played then
        local channel=data.channel
        if channel~="Master" and channel~="Dialog" then channel="SFX" end
        local ok,result=pcall(PlaySound,kit,channel)
        played=ok and result~=false
    end
    if played and not force then self.alerts[category]=now end
    if not force then
        local previous=self.noticeTimes[category]
        local popup=not quiet and data.popup and (not previous or now-previous>=10)
        if data.history~=false or popup then
            local message=FS.Tools:Text(detail)
            if message~='' then message=message:gsub('[|%c]',''):sub(1,category=='Run note' and 240 or 150) end
            if data.history~=false then FS.Notifications:Record(category,message,now) end
            if popup then
                self:ShowAlertPopup(category,message,portraitUnit)
                self.noticeTimes[category]=now
            end
        end
    end
    return played
end
function E:ShowAlertPopup(category,message,portraitUnit)
    local f=self.alertPopup
    if not f then
        f=CreateFrame('Frame',nil,UIParent,'BackdropTemplate')
        self.alertPopup=f
        FS.Eclipse:Surface(f,'card')
        f:SetFrameStrata('HIGH'); f:SetPoint('TOP',UIParent,'TOP',0,-112)
        f:SetWidth(460); f:EnableMouse(false)
        f.alertIcon=FS.Eclipse:Icon(f,"Bell",22); f.alertIcon:SetPoint("LEFT",16,0)
        f.label=FS.HUD:Label(f,'',50,-12,394)
        f.label.fsFace=FS.boldFont; FS:ApplyFont(f.label,13)
        f.portrait=f:CreateTexture(nil,'ARTWORK')
        f.portrait:SetSize(40,40); f.portrait:SetPoint('LEFT',12,0)
    end
    local portrait=portraitUnit and type(SetPortraitTexture)=='function' and pcall(SetPortraitTexture,f.portrait,portraitUnit)
    f.portrait:SetShown(not not portrait)
    f.alertIcon:SetShown(not portrait)
    local width=portrait and 380 or 394
    f.label:ClearAllPoints(); f.label:SetPoint('TOPLEFT',portrait and 64 or 50,-12); f.label:SetWidth(width)
    f.label:SetText(message~='' and (category..'   ·   '..message) or category)
    f:SetHeight(math.max(portrait and 56 or 0,FS.HUD:TextHeight(f.label,width,category=='Run note' and 6 or 3)+24))
    f:SetScale(math.min(1,math.max(.2,(UIParent:GetWidth()-24)/460)))
    f:Show()
    local token={}
    f.token=token
    C_Timer.After(category=='Run note' and 8 or 4,function() if f.token==token then f:Hide() end end)
end
function E:ApplyPalette()
    self.originalColors=self.originalColors or copy(FS.moduleCardColors)
    local palette=self:Data().palette
    local colors={{.15,.65,.90},{.95,.60,.10},{.80,.45,.70},{.10,.70,.50},{.95,.85,.25},{.40,.65,.95}}
    local names={}; for name in pairs(self.originalColors) do names[#names+1]=name end; table.sort(names)
    for i,name in ipairs(names) do
        local c=palette=="Original" and self.originalColors[name] or colors[(i-1)%#colors+1]
        FS.moduleCardColors[name]=copy(c)
        if FS.window and FS.window.cards[name] then local card=FS.window.cards[name]; if card.rail then card.rail:SetColorTexture(unpack(c)) end end
    end
end
function E:Refresh()
    self:Normalize(); self:ApplyPalette()
    if self.UpdateFilters then self:UpdateFilters() end
    if self.SyncEvents then self:SyncEvents() end
    if self.SyncDiscovery then self:SyncDiscovery() end
    FS:RefreshConfig()
end
function E:ApplyPreset(name)
    if name=="Standard text" then FS.db.typography.global.size=14; FS.db.typography.global.outline="Thin"
    elseif name=="Readable text" then FS.db.typography.global.size=18; FS.db.typography.global.outline="Thin"
    elseif name=="Compact screen" then FS.db.typography.global.size=12; FS.db.unitFrames.scale=.85 end
    if name=='Compact screen' then for _,unit in ipairs({'player','target','focus'}) do local layout=FS.db.layout.frames['Unit:'..unit]; if layout then layout.scale=.85 end end end
end
