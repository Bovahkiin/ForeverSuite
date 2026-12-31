local _,FS=...
local C=FS.Compatibility
C.featureSwitches={}
C.featureReload={}
function C:RegisterFeatureSwitch(key,id,resolve)
    local group=self.featureSwitches[key] or {}
    assert(not group[id] and type(resolve)=="function")
    self.featureSwitches[key]=group
    group[id]=resolve
end

-- Better Vendor Price registers an unconditional tooltip hook. There is no
-- separate on/off switch. Only this verified exception can change addon flags.
C:RegisterFeatureSwitch("stack","BetterVendorPrice",function()
    return {flag=true,scope="character",reload=true}
end)

local stale="The active profile or settings changed. Refresh the list and review again."
local function scalar(v)
    return type(v)=="boolean" or type(v)=="number" or type(v)=="string"
end
local function resolve(key,id)
    local fn=C.featureSwitches[key] and C.featureSwitches[key][id]
    if not fn then return nil,"No supported switch for "..id.."." end
    local ok,d,reason=pcall(fn)
    if not ok or not d then return nil,ok and reason or ("Could not read "..id.." settings.") end
    d.id=id
    d.identity=d.identity or ""
    if d.flag then
        if key~="stack" or id~="BetterVendorPrice" or not C:Installed(id) then return nil,stale end
        d.key,d.old,d.off="addon",C:Enabled(id),false
    else
        local f=d.fields[1]
        local read,value=pcall(function() return f.ref[f.key] end)
        if not read or not FS.HUD:Safe(value) or not (scalar(value) or value==nil and f.allowNil) then
            return nil,stale
        end
        d.ref,d.key,d.old,d.off=f.ref,f.key,value,f.off
    end
    return d
end

-- Save primitive values only. Table references and callbacks never enter a
-- profile or SavedVariables. A different external profile needs its own review.
local function snapshots(key,id,create)
    local t=create and C:Data() or FS.db.compatibility.characters[C:Character()]
    if type(t)~="table" then return end
    for _,k in ipairs({"pausedFeatures",key,id}) do
        if type(t[k])~="table" then
            if not create then return end
            t[k]={}
        end
        t=t[k]
    end
    return t
end
local function original(key,d)
    local records=snapshots(key,d.id)
    local rec=records and records[d.identity]
    if type(rec)=="table" and rec.scope==d.scope and rec.key==d.key and rec.off==d.off and d.old==d.off
        and (scalar(rec.value) or rec.value==nil and d.fields and d.fields[1].allowNil) then return rec end
end
function C:FeatureOwned(key,id)
    if not snapshots(key,id) then return false end
    local d=resolve(key,id)
    return d and original(key,d)~=nil or false
end

local function description(d,disable)
    local verb=disable and "Turn off " or "Restore "
    if d.flag then
        return (disable and "Disable" or "Enable").." the ENTIRE Better Vendor Price addon for this character. It has no separate tooltip switch."
    end
    local scope=d.scope=="account" and "ALL characters" or d.scope=="profile" and "shared profile '"..d.identity.."'" or "this character"
    return verb..d.id.."'s matching option ("..scope..")."..(d.note and " "..d.note or "")
end

function C:FeaturePlan(r,choice)
    local disable=choice=="ForeverSuite"
    local plan={disable=disable,signature=r.signature,steps={},reload=false}
    local messages={}
    for _,id in ipairs(r.addons) do
        if disable~=r.owned[id] then
            local d,err=resolve(r.key,id)
            if not d then return nil,err end
            if disable then
                if d.old==d.off then return nil,stale end
                d.new=d.off
            else
                local rec=original(r.key,d)
                if not rec then return nil,stale end
                d.new=rec.value
            end
            plan.steps[#plan.steps+1]=d
            plan.reload=plan.reload or d.reload
            messages[#messages+1]=description(d,disable)
        end
    end
    if not disable then
        messages[#messages+1]="Pause only this FS2 feature for this character."
        if #r.addons>1 then messages[#messages+1]="Multiple external addons will remain active." end
    elseif #plan.steps==0 then messages[1]="The matching external options are already off." end
    if plan.reload then messages[#messages+1]="Requires /reload." end
    plan.message=table.concat(messages," ")
    return plan
end

local function samePlan(a,b)
    if type(b)~="table" or type(b.steps)~="table" or a.disable~=b.disable or a.signature~=b.signature or a.message~=b.message
        or a.reload~=b.reload or #a.steps~=#b.steps then return false end
    for i,d in ipairs(a.steps) do
        local old=b.steps[i]
        if type(old)~="table" or d.id~=old.id or d.ref~=old.ref or d.key~=old.key or d.old~=old.old or d.new~=old.new
            or d.scope~=old.scope or d.identity~=old.identity or d.reload~=old.reload then return false end
    end
    return true
end
local function write(d,value,disabling)
    d.ref[d.key]=value
    if d.after and d.after(disabling)==false then return false end
    return d.ref[d.key]==value
end
local function unchanged(key,d,expected)
    local check=resolve(key,d.id)
    return check and check.ref==d.ref and check.key==d.key and check.identity==d.identity and check.old==expected
end
local function applyFields(plan,key)
    local touched=0
    local function apply()
        for i,d in ipairs(plan.steps) do
            if InCombatLockdown() or not unchanged(key,d,d.old) then return false end
            touched=i
            if not write(d,d.new,plan.disable) then return false end
        end
        -- A later callback may have changed an earlier field or active profile.
        for _,d in ipairs(plan.steps) do if not unchanged(key,d,d.new) then return false end end
        return true
    end
    local ok,done=pcall(apply)
    if ok and done then return true end
    local restored=true
    for i=touched,1,-1 do
        local d=plan.steps[i]
        local success,verified=pcall(write,d,d.old,not plan.disable)
        if not success or not verified then restored=false end
    end
    return false,restored and "The switch failed. Previous settings were restored." or
        "The switch failed. Some settings could not be restored. Check the listed addons before reloading."
end
function C:SwitchFeatures(r,choice,review,validateOnly)
    if FS.databaseReadOnly or InCombatLockdown() or FS.modules.Vendor.busy then return false,"Cannot change settings right now." end
    local plan,reason=self:FeaturePlan(r,choice)
    if not plan then return false,reason end
    if (#plan.steps>0 or review) and not samePlan(plan,review) then return false,stale end
    if #plan.steps==0 then return true end
    local ok,err
    if plan.steps[1].flag then
        ok,err=self:ChangeAddonFlags({BetterVendorPrice=not plan.disable},validateOnly)
    elseif validateOnly then
        return true
    else
        ok,err=applyFields(plan,r.key)
    end
    if not ok then return false,err end
    if validateOnly then return true end
    for _,d in ipairs(plan.steps) do
        local records=snapshots(r.key,d.id,true)
        records[d.identity]=plan.disable and {scope=d.scope,key=d.key,value=d.old,off=d.off} or nil
    end
    if plan.reload then self.featureReload[r.key]=choice end
    return true,nil,plan.reload
end
