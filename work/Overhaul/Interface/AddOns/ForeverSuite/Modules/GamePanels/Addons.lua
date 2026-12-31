local _,FS=...
local P,T,C=FS.GamePanels,FS.Tools,FS.Compatibility
local function reserved(name)
    return name:lower():find("^blizzard_") or name:lower():find("^foreversuite")
end
local function dependencies(api,name)
    local list={pcall(api.GetAddOnDependencies,name)}
    if not list[1] then return end
    local out={}
    for i=2,#list do
        if T:Text(list[i])=="" then return end
        out[#out+1]=list[i]
    end
    return out
end
local function snapshot(api,who)
    local n=T:Call(api.GetNumAddOns)
    local list,byName={},{}
    if not T:Number(n) or n<1 or n>10000 then return list,byName end
    local complete=true
    for i=1,n do
        local name,title,notes,_,reason,security=T:Call(api.GetAddOnInfo,i)
        if T:Text(name)=="" then complete=false
        else
            local deps=dependencies(api,name)
            local on=C:EnableState(name,who)
            if (not deps or on==nil) and not name:lower():find("^blizzard_") then complete=false end
            local e={key=name,search=name,name=T:Text(title)~="" and title or name,notes=T:Text(notes),
                deps=deps or {},on=on,reason=T:Text(reason),locked=reserved(name) or security=="SECURE"}
            byName[name:lower()]=e
            if not name:lower():find("^blizzard_") then list[#list+1]=e end
        end
    end
    for _,e in pairs(byName) do
        for _,id in ipairs(e.deps) do
            local dependency=byName[id:lower()]
            if e.on and dependency then
                dependency.usedBy=dependency.usedBy or {}
                table.insert(dependency.usedBy,e.key)
            end
            if not dependency or not dependency.on then e.missing=true end
        end
    end
    for _,e in ipairs(list) do
        if e.locked then e.block="Managed by the game or ForeverSuite."
        elseif not complete or not who or FS.databaseReadOnly then e.block="Use the WoW button to manage these addons."
        elseif e.on and e.usedBy then e.block="Disable dependent addons first."
        elseif not e.on and e.missing then e.block="Enable the required addons first."
        elseif e.on and type(api.DisableAddOn)~="function" or not e.on and type(api.EnableAddOn)~="function" then e.block="Use the WoW button to change this addon." end
    end
    return list,byName
end
local function change(v,e,who)
    if not v:IsShown() or InCombatLockdown() or not who or C:AddonCharacter()~=who then return "Character unavailable." end
    local api=_G.C_AddOns
    local _,index=snapshot(api,who)
    local current=index[e.key:lower()]
    if not current or current.key~=e.key or current.on~=e.on or current.block then return "The list changed. Check the selection." end
    local fn=api.EnableAddOn
    if e.on then fn=api.DisableAddOn end
    local ok,result=pcall(fn,e.key,who)
    if not ok or result==false or C:EnableState(e.key,who)~=(not e.on) then return "Change unavailable. Use the WoW button." end
    C:SyncNameplates()
    C:QueueConflictScan()
    v.changed=true
    return "Saved for this character. Reload to apply."
end
local function rows(v)
    local api,who=_G.C_AddOns,C:AddonCharacter()
    local player=T:Text(T:Call(_G.UnitName,"player"))
    local list=snapshot(api,who)
    for _,e in ipairs(list) do
        local name=e.key
        local version=T:Text(T:Call(api.GetAddOnMetadata,name,"Version"))
        local icon=T:Text(T:Call(api.GetAddOnMetadata,name,"IconTexture"))
        e.icon=tonumber(icon) or icon~="" and icon or 134414
        e.loaded=T:Call(api.IsAddOnLoaded,name)==true
        local status=e.on==nil and "Unknown" or e.on and "Enabled" or "Disabled"
        e.sub=status..(e.loaded and " · Loaded" or " · Not loaded")
        local info={name..(version~="" and "   "..version or "")}
        if e.notes~="" then info[#info+1]=e.notes end
        if #e.deps>0 then info[#info+1]="Requires\n"..table.concat(e.deps,", ") end
        if e.usedBy then table.sort(e.usedBy);info[#info+1]="Required by\n"..table.concat(e.usedBy,", ") end
        if e.reason~="" and e.reason~="DISABLED" and not e.loaded then info[#info+1]=T:Text(_G["ADDON_"..e.reason])~="" and _G["ADDON_"..e.reason] or e.reason end
        if e.block then info[#info+1]=e.block
        else
            e.action=e.on and "Disable" or "Enable"
            e.confirm=e.action.." "..name.." for "..(player~="" and player or "this character").."? A reload is required."
            e.run=function() return change(v,e,who) end
        end
        e.desc=table.concat(info,"\n\n")
        if v.changed then
            e.extra="Reload UI"; e.second=function() FS:RequestReload() end
            e.hint="Changes take effect on reload."
        end
    end
    table.sort(list,function(a,b) return a.key:lower()<b.key:lower() end)
    return list
end
local options={rows=rows,empty="No installed addons match this filter.",
    filters={{"All addons"},{"Enabled",function(e) return e.on end},{"Disabled",function(e) return e.on==false end},
        {"Loaded",function(e) return e.loaded end},{"Dependencies",function(e) return e.usedBy or e.missing end}}}
P:Register("AddonManager",{title="AddOn Manager",icon="Stock",summary="Manage installed addons for this character.",
    available=function()
        local a=_G.C_AddOns
        return a and a.GetNumAddOns and a.GetAddOnInfo and a.GetAddOnEnableState and a.GetAddOnDependencies
    end,
    pages=function() return {{key="addons",title="Installed addons"}} end,
    events={"ADDON_LOADED"},
    custom=function(v,host,page) P:Catalog(v,host,page,options) end,
    leave=function(v) P:ClearCatalog(v) end})
