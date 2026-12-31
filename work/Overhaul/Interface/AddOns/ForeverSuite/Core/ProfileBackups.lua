local _,FS=...
local P,E=FS.modules.Profiles,FS.Extensions
local B={view="Profile Backup Manager"}
FS.ProfileBackups=B

local function insert(manager,name,data,reason,version)
    if type(manager.backups)~="table" then manager.backups={} end
    local list=manager.backups
    local item={name=name,data=data,reason=reason or "Replaced",version=version,time=time and time() or 0}
    table.insert(list,1,item)
    while #list>FS.profileBackupLimit do table.remove(list) end
    return item
end

function P:Backup(name,data,reason)
    if not self:Allowed() then return end
    return insert(FS.db.profiles,name,self:Snapshot(data),reason,FS.version)
end

-- Run before defaults and normalizers touch settings. The marker lives outside
-- snapshots so loading an older profile cannot trigger another upgrade backup.
function B:OnLoad(data,fresh,migrated)
    local major,minor,patch,build=FS.BuildVersion(FS.version)
    if not major then return end
    if type(data.profiles)~="table" then data.profiles={} end
    local manager=data.profiles
    local previous=manager.lastAddonVersion
    if not previous and type(data.patchLog)=="table" then previous=data.patchLog.lastSeenVersion end
    local a,b,c,d=FS.BuildVersion(previous)
    local upgrade=a and (major>a or major==a and (minor>b or minor==b and (patch>c or patch==c and build>d)))
    if migrated then
        -- The schema migration already retained the original, unmigrated data.
        local item=type(manager.backups)=="table" and manager.backups[1]
        if type(item)=="table" then item.version=a and previous or nil end
    elseif not fresh and (upgrade or not a and type(manager.saved)=="table") then
        local name=type(manager.current)=="string" and manager.current~="" and manager.current or "Default"
        local reason=upgrade and ("Before update to "..FS.version) or "Before first version check"
        insert(manager,name,P:Snapshot(data),reason,a and previous or nil)
    end
    manager.lastAddonVersion=FS.version
end

local function usable(item)
    if type(item)~="table" or type(item.data)~="table" or type(item.name)~="string" or item.name=="" then return false end
    local found=false
    for key,value in pairs(item.data) do
        if type(key)~="string" or key=="profiles" then return false end
        if type(FS.defaults[key])=="table" and type(value)~="table" then return false end
        if type(FS.defaults[key])=="table" then found=true end
    end
    return found
end

function P:RestoreBackup(index)
    local item=FS.db.profiles.backups[index]
    if not usable(item) or not self:Allowed() then return false end
    local backup=FS.db.profiles.personalBackup
    if (tonumber(item.migrationFrom or item.data.schemaVersion) or 4)<4 and type(backup)=="table" and backup.deferred then
        return false,"Free space and run /fs restore lists before restoring these settings."
    end
    -- Load migrates a copy before making any change to the saved profiles.
    return self:Load(item.name,nil,item.data,"Before restore")
end

local function clean(value)
    return type(value)=="string" and value:gsub("[|%c]"," ") or ""
end
local function describe(item)
    local stamp=tonumber(item.time)
    local when=stamp and stamp>0 and stamp<4102444800 and FS.Tools:Call(date,"%Y-%m-%d %H:%M",stamp)
    local version=FS.BuildVersion(item.version) and ("  |  v"..clean(item.version)) or ""
    return clean(item.name).."  |  "..clean(item.reason),(when or "Unknown date")..version
end

function B:Report()
    local rows={}
    for i,item in ipairs(FS.db.profiles.backups) do
        local title,details=describe(item)
        rows[i]={id=item,backup=item,text=title.."  |  "..details,detailLine=details}
    end
    return rows,{"Create","Compare","Restore","Delete"},
        #rows.."/"..FS.profileBackupLimit.." restore points. The oldest expires first. Active profile: "..clean(FS.db.profiles.current)
end

local function findItem(item)
    for i,entry in ipairs(FS.db.profiles.backups) do if entry==item then return i end end
end

function B:Action(w,action,row)
    local manager=FS.db.profiles
    local current=manager.current
    local function reopen() w:Choose(B.view,nil,"") end
    local function unchanged() return manager==FS.db.profiles and current==manager.current and P:Allowed() end
    local changed="Profiles or backups changed. Cancel and select again."
    if action==1 then
        E:Form("Create a restore point for "..clean(current),{{label="Label (optional)",limit=40}},function(label)
            if not unchanged() then return false,changed end
            label=label:match("^%s*(.-)%s*$")
            if label:find("[|%c]") then return false,"Use plain text for the label." end
            return P:Backup(current,nil,label~="" and label or "Manual backup")~=nil
        end,"Create",reopen)
        return
    end
    local item=row and row.backup
    if not item or not findItem(item) then w.status=changed;return end
    local title,details=describe(item)
    if action==2 then
        if not usable(item) then w.status="Invalid restore point.";return end
        local incoming=P:Snapshot(item.data)
        local review,message=P:ReviewSections(incoming,"Matches the active profile.",nil,true)
        local lines={title,details,"","Compared with "..clean(current)}
        if not review then lines[#lines+1]=message
        else
            for _,section in ipairs(review.sections) do
                local fields=#section.changes>0 and "  -  "..table.concat(section.changes,", ") or ""
                lines[#lines+1]=clean(section.key..fields)
            end
        end
        E:TextDialog("Compare profile settings",table.concat(lines,"\n"),true,nil,nil,reopen)
    elseif action==3 or action==4 then
        local restore=action==3
        local heading=restore and "Restore and activate profile "..clean(item.name).."?" or "Permanently delete this restore point?"
        local form=E:Form(heading,{},function()
            local index=findItem(item)
            if not index or not unchanged() then return false,changed end
            if restore then
                local restored,reason=P:RestoreBackup(index)
                if not restored then return false,reason or "Cannot restore these settings. Check the backup and addon version." end
            else table.remove(manager.backups,index) end
            return true
        end,restore and "Restore profile" or "Delete backup",reopen)
        if form then form.status:SetText(title.."\n"..details) end
    end
end
