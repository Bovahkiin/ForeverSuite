local C,who=FS.Compatibility,UnitName("player")
local names={"Blizzard_Core","ForeverSuiteBeta","Locked","Core","Panel","Other","MissingDep"}
local on={Blizzard_Core=true,ForeverSuiteBeta=true,Locked=true,Core=true,Panel=true,Other=false,MissingDep=false}
local log,fail={},nil
local function write(name,player,v)
    assert(player==who and player and not TEST.combat and on[name]~=v)
    log[#log+1]=name
    on[name]=v
    if fail and fail(name,v) then error("Rejected after write") end
end
local api={
    GetNumAddOns=function() return #names end,
    GetAddOnInfo=function(i)
        local name=names[i]
        return name,name,"",true,"",name=="Locked" and "SECURE" or "INSECURE"
    end,
    GetAddOnEnableState=function(name,player) assert(player==who); return on[name] and 2 or 0 end,
    GetAddOnDependencies=function(name)
        if name=="Panel" then return "Blizzard_Core","cOrE" end
        if name=="MissingDep" then return "Absent" end
    end,
    EnableAddOn=function(n,p) write(n,p,true) end,
    DisableAddOn=function(n,p) write(n,p,false) end,
}
C_AddOns=api
local function denied(plan)
    local ok,reason=C:ChangeAddonFlags(plan)
    assert(ok==false and type(reason)=="string" and reason~="")
    return reason
end
TEST.combat=true; denied({Panel=false}); TEST.combat=false
FS.databaseReadOnly=true; denied({Panel=false}); FS.databaseReadOnly=false
local unit=UnitName; UnitName=function() return nil end
denied({Panel=false}); UnitName=unit
local get=api.GetAddOnDependencies
api.GetAddOnDependencies=nil; denied({Panel=false})
api.GetAddOnDependencies=function() error("Unavailable") end; denied({Panel=false})
api.GetAddOnDependencies=get
denied({Blizzard_Core=false}); denied({ForeverSuiteBeta=false}); denied({Locked=false})
denied({Gone=true}); denied({Other=1}); denied({MissingDep=true})
api.GetAddOnDependencies=function(name)
    if name=="Other" then return "Panel" end
    if name=="Core" then return "Absent" end
    return get(name)
end
assert(denied({Other=true}):find("Absent"))
api.GetAddOnDependencies=get
assert(denied({Core=false}):find("Panel"))
assert(C:ChangeAddonFlags({Core=true,Other=false}) and #log==0)
assert(C:ChangeAddonFlags({Core=false,Panel=false}))
assert(table.concat(log,",")=="Panel,Core")
denied({Panel=true})
log={}
assert(C:ChangeAddonFlags({Core=true,Panel=true}) and table.concat(log,",")=="Core,Panel")
log={}
fail=function(name,v) return name=="Other" and v end
denied({Core=false,Panel=false,Other=true})
assert(table.concat(log,",")=="Panel,Core,Other,Other,Core,Panel")
assert(on.Core and on.Panel and not on.Other and not on.MissingDep)
api.EnableAddOn=function() end
assert(denied({Panel=false,Other=true}):find("Check AddOns"))
print("PASS: character-only conflict changes, dependency order, reserved addons, verification and rollback")
