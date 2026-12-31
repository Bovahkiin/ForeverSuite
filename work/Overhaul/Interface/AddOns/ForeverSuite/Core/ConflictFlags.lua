local _,FS=...
local T=FS.Tools
local unavailable="Could not verify the addon list. Check AddOns before switching."

-- Check the complete dependency order before setup commits anything.
-- Applying repeats the checks with the current character's live flags.
function FS.Compatibility:ChangeAddonFlags(plan,checkOnly)
    if InCombatLockdown() then return false,"Leave combat to switch addons." end
    if FS.databaseReadOnly then return false,"Saved settings are read-only." end
    if type(plan)~="table" then return false,unavailable end
    if not next(plan) then return true end
    local who=self:AddonCharacter()
    if not who then return false,"Your character is not ready yet." end
    local api=C_AddOns
    if not api or type(api.EnableAddOn)~="function" or type(api.DisableAddOn)~="function"
        or type(api.GetAddOnDependencies)~="function" then return false,unavailable end
    local count=T:Call(api.GetNumAddOns)
    if not T:Number(count) or count<1 or count>10000 or count%1~=0 then return false,unavailable end
    local index={}
    for i=1,count do
        local name,_,_,_,_,security=T:Call(api.GetAddOnInfo,i)
        if T:Text(name)=="" or index[name:lower()] then return false,unavailable end
        local key=name:lower()
        local on=self:EnableState(name,who)
        if on==nil then return false,unavailable end
        index[key]={name=name,on=on,want=on,locked=security~="INSECURE" or key:match("^blizzard_") or key:match("^foreversuite")}
    end
    local changes={}
    for name,want in pairs(plan) do
        local e=index[T:Text(name):lower()]
        if not e or e.name~=name or e.locked or type(want)~="boolean" then return false,unavailable end
        e.want=want
        if e.on~=want then changes[#changes+1]=e end
    end
    if #changes==0 then return true end
    for _,e in pairs(index) do
        if e.on or e.want then
            local deps={pcall(api.GetAddOnDependencies,e.name)}
            if not deps[1] then return false,unavailable end
            e.requires={}
            for i=2,#deps do
                local name=T:Text(deps[i])
                if name=="" then return false,unavailable end
                local dep=index[name:lower()]
                if e.want and dep and dep.on and not dep.want then
                    return false,e.name.." requires "..dep.name..". Disable "..e.name.." first."
                end
                if e.want and not (dep and dep.want) then e.missing=name
                elseif dep and (e.want or dep.on~=dep.want) then table.insert(e.requires,dep) end
            end
        end
    end
    -- Enable prerequisites first. Disable in the reverse order so a rollback
    -- can also restore prerequisites before their dependents.
    local order,reason={}
    local function visit(e)
        if e.done then return true end
        if e.visiting then return false end
        if e.missing then
            reason="Enable "..e.missing.." before using "..e.name.."."
            return false
        end
        e.visiting=true
        for _,dep in ipairs(e.requires) do if not visit(dep) then return false end end
        e.done=true
        if e.on~=e.want then table.insert(order,e.want and #order+1 or 1,e) end
        return true
    end
    for _,e in ipairs(changes) do if not visit(e) then return false,reason or unavailable end end
    if checkOnly then return true end
    for i,e in ipairs(order) do
        local ok,result=pcall(e.want and api.EnableAddOn or api.DisableAddOn,e.name,who)
        if not ok or result==false or self:EnableState(e.name,who)~=e.want then
            local restored=true
            for j=i,1,-1 do
                local old=order[j]
                if self:EnableState(old.name,who)~=old.on then
                    pcall(old.on and api.EnableAddOn or api.DisableAddOn,old.name,who)
                end
                if self:EnableState(old.name,who)~=old.on then restored=false end
            end
            if not restored then return false,"Could not restore every addon. Check AddOns before reloading." end
            return false,"Could not change "..e.name..". The previous settings were kept."
        end
    end
    return true
end
