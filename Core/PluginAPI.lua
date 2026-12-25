local _,FS=...
local plugins={tools={},listeners={ready={},module={},profile={},theme={}}}
FS.Plugins=plugins
local api={version=1}
function FS:GetAPI(version)
    if version==1 then return api end
    return nil,"unsupported version"
end

local function call(callback,...)
    local ok,reason=pcall(callback,...)
    if not ok then
        local errors=FS.runtimeErrors or {}
        FS.runtimeErrors=errors
        if #errors>=10 then table.remove(errors,1) end
        errors[#errors+1]="PLUGIN_ERROR | "..tostring(reason):sub(1,240)
    end
    return ok
end
function plugins:Emit(event,...)
    local list=self.listeners[event]
    if not list or #list==0 then return end
    local snapshot={unpack(list)}
    for _,item in ipairs(snapshot) do if item.callback then call(item.callback,...) end end
end
function api:On(event,callback)
    local list=plugins.listeners[event]
    if not list or type(callback)~="function" then return nil,"invalid subscription" end
    if event=="ready" and FS.initialized then call(callback); return function() end end
    if #list>=100 then return nil,"listener limit" end
    local item={callback=callback}
    list[#list+1]=item
    return function()
        item.callback=nil
        for i,v in ipairs(list) do if v==item then table.remove(list,i); break end end
    end
end
function api:State()
    local db=FS.db
    return {ready=FS.initialized==true,version=FS.version,profile=db and db.profiles.current,
        theme=db and db.appearance.theme,combat=InCombatLockdown()==true}
end
function api:IsEnabled(name)
    return FS.modules[name]~=nil and FS:IsModuleEnabled(name)
end
local function plain(s,max)
    return type(s)=="string" and #s<=max and s:find("%S") and not s:find("[|%c]")
end
function api:RegisterTool(id,title,description,callback)
    if not plain(id,48) or not id:match("^[%w_%.%-]+$") or not plain(title,48) or not plain(description,160)
        or type(callback)~="function" then return false,"invalid tool" end
    id="plugin."..id
    for _,item in ipairs(plugins.tools) do if item.id==id then return false,"duplicate tool" end end
    if #plugins.tools>=50 then return false,"tool limit" end
    local tool={id=id,title=title,description=description,action=title,icon="Guide",
        searchText=title.." "..description.." plugin",open=function()
            if FS.initialized and not InCombatLockdown() then call(callback) end
        end}
    plugins.tools[#plugins.tools+1]=tool
    local tools=FS.Workspace.tools
    if tools then
        tools[#tools+1]=tool
        if FS.window:IsShown() and not InCombatLockdown() then FS:LayoutConfigText() end
    end
    return true
end
function api:RegisterTheme(spec)
    return FS.Community:RegisterTheme(spec)
end
