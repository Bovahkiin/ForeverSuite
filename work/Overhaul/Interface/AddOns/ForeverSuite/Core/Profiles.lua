local _,FS=...
local P={name="Profiles"}; FS:RegisterModule(P.name,P)
local copy,sameValue=FS.CopySettings,FS.SameSettings
-- Personal lists belong to the player, not to a profile. They stay in db.extras
-- and are never copied into a profile, an export or a preset, and loading a
-- profile never replaces them. Settings that merely describe a layout stay in
-- profiles.
FS.PersonalKeys = {
    wishlist = true, runNotes = true, encounterLoot = true, guildNotes = true,
    guildFavorites = true, recentGroups = true, checklists = true, preparation = true,
    waypointQueue = true, routes = true, routeDetails = true, gatheringRuns = true,
}
-- Two personal lists are ordered arrays rather than maps. The waypoint queue keeps
-- the current order when profiles disagree; run history adds entries it does not
-- already have. Every other personal list is a map and is merged per key.
FS.PersonalLimits={routes=30,wishlist=100,checklists=20,preparation=20,
    waypointQueue=50,gatheringRuns=20,runNotes=100,encounterLoot=100,
    guildNotes=200,guildFavorites=200,recentGroups=100}
FS.checklistItemLimit=100
function FS:ListCapacity(key,list)
    local function fits(entries,limit)
        local n=0
        for _ in pairs(entries) do
            n=n+1
            if n>limit then return false end
        end
        return true
    end
    local limit=self.PersonalLimits[key]
    if limit and not fits(list,limit) then
        return false,("Too many entries in %s (limit %d)."):format(key,limit)
    end
    if key=="checklists" then
        for _,items in pairs(list) do
            if type(items)~="table" or not fits(items,self.checklistItemLimit) then
                return false,"Invalid checklist or more than 100 items."
            end
        end
    end
    if key=="waypointQueue" then
        for index in pairs(list) do
            if type(index)~="number" or index%1~=0 or index<1 or index>#list or index>limit then
                return false,"Invalid waypoint order."
            end
        end
    end
    return true
end

local ARRAY_RULE = { waypointQueue = "keep", gatheringRuns = "append" }
-- Combines one personal list (key) with a copy from another profile.
local function mergePersonal(key, current, other)
    if type(other) ~= "table" then return current end
    if type(current) ~= "table" then return copy(other) end
    local rule = ARRAY_RULE[key]
    if rule == "keep" then
        if #current == 0 then return copy(other) end
        return current
    elseif rule == "append" then
        for _, value in ipairs(other) do
            local found = false
            for _, have in ipairs(current) do if sameValue(have, value) then found = true; break end end
            if not found then current[#current + 1] = copy(value) end
        end
        return current
    end
    -- Maps: keys only the copy has are added. A key both have keeps the current
    -- entry, unless both are timed records and the copy is newer.
    for item, value in pairs(other) do
        local have = current[item]
        if have == nil then current[item] = copy(value)
        elseif type(have) == "table" and type(value) == "table" then
            local previous,incoming=tonumber(have.time),tonumber(value.time)
            if previous and incoming and incoming>previous then current[item]=copy(value) end
        end
    end
    return current
end

FS.MergePersonal = mergePersonal

-- Upgrade to version 4: gather every personal list from all saved profiles into
-- the one account-wide copy, then remove them from the profiles. Copies removed
-- from profiles are kept in profiles.personalBackup so nothing is lost; the
-- settings backup (profile backup slot) keeps the pre-upgrade data as well.
FS:RegisterMigration(4, "Personal lists moved out of profiles", function(data, scope)
    if scope ~= "account" then
        -- A single profile or an import: it never carries personal lists.
        -- Do not create Extras in a partial import that omitted that section.
        if type(data.extras)=="table" then
            for key in pairs(FS.PersonalKeys) do data.extras[key] = nil end
        end
        return
    end
    local extras = type(data.extras) == "table" and data.extras or {}
    data.extras = extras
    local removed, names, deferred = {}, {}, false
    -- Prepare the manager inside the migration so rollback still has the untouched input.
    if type(data.profiles)~="table" then data.profiles={} end
    local manager=data.profiles
    if type(manager.saved)~="table" then manager.saved={} end
    if type(manager.current)~="string" or manager.current=="" then manager.current="Default" end
    if not next(manager.saved) then
        -- The settings restore intentionally skips personal data. Keep a separate
        -- recovery copy for /fs restore lists, outside all shareable snapshots.
        local account={}
        for key in pairs(FS.PersonalKeys) do
            if type(extras[key])=="table" then account[key]=copy(extras[key]) end
        end
        if next(account) then removed.Account=account end
    end
    for name in pairs(manager.saved) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local snapshot = data.profiles.saved[name]
        if type(snapshot) == "table" and type(snapshot.extras) == "table" then
            removed[name] = {}
            for key in pairs(FS.PersonalKeys) do
                if snapshot.extras[key] ~= nil then
                    removed[name][key] = snapshot.extras[key]
                    -- Keep overflow in personalBackup until the player frees space.
                    local merged=mergePersonal(key,copy(extras[key]),snapshot.extras[key])
                    if type(merged)=="table" and FS:ListCapacity(key,merged) then
                        extras[key]=merged
                    else deferred=true end
                    snapshot.extras[key] = nil
                end
            end
        end
    end
    data.profiles.personalBackup = { time = time and time() or 0, lists = removed, deferred = deferred }
end)

-- Adds back every list kept in the upgrade backup. Only adds: nothing the player
-- has now is removed or overwritten by a copy except timed records that are newer.
function P:RestorePersonalLists()
    local backup = FS.db.profiles.personalBackup
    if type(backup) ~= "table" or type(backup.lists) ~= "table" then return false end
    if not self:Allowed() then return false end
    -- Stage all profiles together. A later Normalize must never evict a live entry.
    local staged={}
    for _,lists in pairs(backup.lists) do
        if type(lists)=="table" then
            for key in pairs(FS.PersonalKeys) do
                if type(lists[key])=="table" then
                    local current=staged[key] or copy(FS.db.extras[key])
                    staged[key]=mergePersonal(key,current,lists[key])
                end
            end
        end
    end
    for key,list in pairs(staged) do
        local fits,reason=FS:ListCapacity(key,list)
        if not fits then return false,"Nothing restored. "..reason.." Free space and retry." end
    end
    local changed=false
    for key,list in pairs(staged) do
        -- Preserve live references, especially the active waypoint queue.
        local current=FS.db.extras[key]
        for id,value in pairs(list) do
            if not sameValue(current[id],value) then current[id]=value; changed=true end
        end
    end
    if not changed then return false,"No missing personal entries to restore." end
    backup.deferred=false
    return true
end

function P:Allowed()
    if FS.databaseReadOnly then FS:Print("Saved settings are read-only because their format could not be loaded safely. Update the addon before changing profiles."); return false end
    if InCombatLockdown() then FS:Print("Leave combat to change profiles."); return false end
    if FS.modules.Vendor and FS.modules.Vendor.busy then FS:Print("Stop the current vendor action before changing profiles."); return false end
    return true
end
function P:Snapshot(source)
    local out={}
    for k,v in pairs(source or FS.db) do
        if k=="extras" and type(v)=="table" then
            out.extras={}
            for key,value in pairs(v) do
                if not FS.PersonalKeys[key] then out.extras[key]=copy(value) end
            end
        elseif k~="profiles" and k~="patchLog" and k~="setup" and k~="compatibility" then
            out[k]=copy(v)
        end
    end
    if type(out.quests)=="table" then out.quests.partyProgress=nil end
    return out
end
function P:PersistCurrent()
    if not FS.db or not FS.db.profiles then return end
    local manager=FS.db.profiles
    if type(manager.current)=="string" and type(manager.saved)=="table" then
        manager.saved[manager.current]=self:Snapshot()
    end
end
function P:Names()
    local names={}; for name in pairs(FS.db.profiles.saved) do names[#names+1]=name end; table.sort(names); return names
end
function P:Save(name)
    if not self:Allowed() then return false end
    name=type(name)=="string" and name:match("^%s*(.-)%s*$") or ""
    if name=="" or #name>32 then FS:Print("Enter a profile name between 1 and 32 characters."); return false end
    local manager=FS.db.profiles
    if self.Backup and manager.saved[name] then self:Backup(name,manager.saved[name],"Before save") end
    local snapshot=self:Snapshot()
    if name~=manager.current then
        manager.saved[manager.current]=copy(snapshot)
        FS.Extensions:ResetUndo()
    end
    manager.saved[name]=snapshot; manager.current=name
    self:ManualProfileChoice(); self:RefreshSettings(); return true
end
function P:Load(name,reason,replacement,backupReason)
    if not self:Allowed() then return false end
    local source=replacement or FS.db.profiles.saved[name]
    if type(source)~="table" then return false end
    local selected=self:Snapshot(source)
    local migrated,info=FS:MigrateData(selected)
    if migrated=="newer" then FS:Print("This profile was saved by a newer ForeverSuite. Update the addon to load it."); return false end
    if migrated==false then FS:ReportMigrationFailure(info); return false end
    if FS.Extensions then FS.Extensions:FinishGathering('Profile changed') end
    if FS.Layout.active then FS.Layout:Stop() end
    local manager=FS.db.profiles
    local currentSnapshot=self:Snapshot()
    -- Switching already persists the outgoing profile. Protect the actual overwrite.
    if reason~="automatic" and reason~="login" then
        if replacement and name~=manager.current and manager.saved[name] then
            self:Backup(name,manager.saved[name],backupReason)
        else
            self:Backup(manager.current,currentSnapshot,backupReason or "Before profile switch")
        end
    end
    manager.saved[manager.current]=currentSnapshot; manager.saved[name]=copy(selected)
    local preference=copy(FS.db.patchLog); local setup=copy(FS.db.setup); local data=selected; data.profiles=manager; data.profiles.current=name; data.patchLog=preference; data.setup=setup
    data.compatibility=copy(FS.db.compatibility)
    -- Only a local settings click may opt the player into party messages.
    if type(data.quests)~="table" then data.quests={} end
    data.quests.partyProgress=FS.db.quests.partyProgress==true
    -- Personal lists are not part of any profile: keep the ones the player has now.
    if type(data.extras)~="table" then data.extras={} end
    for key in pairs(FS.PersonalKeys) do data.extras[key]=FS.db.extras[key] end
    local oldLayout=FS.db.layout.frames
    ForeverSuiteDB=data; FS:InitializeDatabase()
    FS.Extensions:ResetUndo()
    FS:SelectLocale()
    if not reason then self:ManualProfileChoice() end
    if FS.Extensions then FS.Extensions:Normalize(); FS.Extensions:Refresh(); if FS.Extensions.workbench then FS.Extensions.workbench.selected=nil end end
    FS.Layout.applying=true
    local ok,err=pcall(function()
        for id in pairs(oldLayout) do
            local target=FS.Layout.targets[id]
            if target and FS.Layout:CanPosition(id) and not FS.db.layout.frames[id] then
                FS.HUD:RestorePoints(target.frame,target.points); target.frame:SetScale(target.scale); target.applied=nil
            end
        end
    end)
    FS.Layout.applying=false
    if not ok then error(err,0) end
    if FS.Themes then FS.Themes:Refresh() end
    for _,module in FS:EachModule() do if module.SettingsChanged and module~=self then module:SettingsChanged() end end
    -- The profile can change multiple window owners without touching a card.
    FS.GamePanels:Sync()
    FS.Context:Discover()
    FS.modules.Bags:Refresh(); FS:UpdateMinimapButton(); FS.Layout:ApplyAll(); FS:RefreshConfig(); self:RefreshSettings(); if FS.Typography then FS.Typography:Apply() end
    -- Automatic swaps can happen while a module or tool is open. Rebind its buttons
    -- and editable fields to the new profile, including temporary deep links.
    if FS.window and FS.window:IsShown() then
        FS.Beginner:RefreshOpenSettings(FS.window)
    end
    if FS.Compatibility then FS.Compatibility:Scan() end
    FS.Plugins:Emit("profile",name,reason or "manual")
    return true
end
local presetFields={name=32,description=256,author=64,version=32}
function P:NormalizeSettings()
    local db=FS.db.profiles
    if type(db.current)~="string" or db.current=="" then db.current="Default" end
    for name,data in pairs(db.saved) do if type(name)~="string" or type(data)~="table" then db.saved[name]=nil end end
    if type(db.communityPresets)~="table" then db.communityPresets={} end
    local names={}
    for id,preset in pairs(db.communityPresets) do
        if type(id)~="string" or type(preset)~="table" or type(preset.code)~="string" then db.communityPresets[id]=nil
        else
            -- Keep the saved code usable even if an older entry lost its title.
            for key,limit in pairs(presetFields) do
                local text=preset[key]
                if type(text)~="string" or #text>limit or text:find("[|%c]") then preset[key]="" end
            end
            if preset.name=="" then preset.name="Unnamed preset" end
            local stamp=tonumber(preset.received)
            names[#names+1]={id=id,time=FS.Tools:Number(stamp) and stamp or 0}
        end
    end
    table.sort(names,function(a,b) if a.time~=b.time then return a.time>b.time end return a.id<b.id end)
    for i=41,#names do db.communityPresets[names[i].id]=nil end
end
-- A public post starts with an empty table. Never derive it from a full
-- export, which can include personal lists and user-defined frame names.
local publicFrames={
    ["Unit:player"]=true,["Unit:target"]=true,["Unit:targettarget"]=true,["Unit:focus"]=true,["Unit:pet"]=true,
    ["UnitGroup:party"]=true,["UnitGroup:raid"]=true,MainActionBar=true,MainMenuBar=true,MultiBarBottomLeft=true,
    MultiBarBottomRight=true,MultiBarLeft=true,MultiBarRight=true,StanceBar=true,PetActionBar=true,BagsBar=true,
    Minimap=true,MainMenu=true,Chat=true,Clock=true,ExperienceBar=true,AddonButtons=true,QuestTracker=true,
    BuffReminder=true,SwingTimer=true,CooldownStrip=true,Waypoint=true,LootFeed=true,GearButton=true,["DamageMeter:1"]=true,
}
local function publicSettings(data)
    if type(data.appearance)~="table" or type(data.layout)~="table" or type(data.layout.frames)~="table" then return end
    local theme=data.appearance.theme
    if theme~="Legacy" and not FS.Themes:Index(theme) then return end
    local frames={}
    local T=FS.Tools
    for id,pos in pairs(data.layout.frames) do
        if publicFrames[id] and type(pos)=="table" and T:Number(pos.x) and math.abs(pos.x)<=10000
            and T:Number(pos.y) and pos.y>=0 and pos.y<=10000 then
            local scale=T:Number(pos.scale) and pos.scale>=.6 and pos.scale<=1.4 and pos.scale or 1
            frames[id]={x=pos.x,y=pos.y,scale=scale}
        end
    end
    local viewport=FS.Layout:Viewport(data.layout.viewport)
    if data.layout.viewport~=nil and not viewport then return end
    return {schemaVersion=FS.schemaVersion,appearance={theme=theme},layout={snap=data.layout.snap==true,frames=frames,viewport=viewport}}
end
function P:PublicSettings(data) return publicSettings(data) end
P.presetInvite="https://discord.gg/wmBcax2bvJ"
P.presetDirectory="https://discord.com/channels/1571494973394649169/1585879031465910394"
local discordTag="ForeverSuitePreset"
local function discordTitle(name,version,plain)
    local title=name.." v"..version
    return discordTag.." "..(plain and title or "`"..title.."`")
end
-- Accept a whole Discord message, its fenced block or the raw FS1 line.
-- Leave any other input intact so the decoder rejects extra text or codes.
local function readDiscordPost(text)
    local body=text:match("^%s*(.-)%s*$")
    local title,block=body:match("^("..discordTag.." [^\r\n]+)\r?\n(.+)$")
    body=block or body
    local code=body:match("^```text\r?\n(FS1:[^\r\n]+)\r?\n```$")
    return code or body,title
end
local function publicMetadata(name,version)
    if #name<1 or #name>32 or name:find("[|%c@<>`]") or name:find("^%s") or name:find("%s$") then return end
    if #version>32 or not version:match("^%d[%w._%-]*$") then return end
    return {scope="hud-v1",name=name,version=version}
end
function P:PreparePublicPreset(name,version)
    if not self:Allowed() then return nil,FS.Text.leaveCombat end
    name=type(name)=="string" and name:match("^%s*(.-)%s*$") or ""
    version=type(version)=="string" and version:match("^%s*(.-)%s*$") or ""
    local preset=publicMetadata(name,version)
    if not preset then return nil,FS:Tr("PRESET_INVALID") end
    local settings=publicSettings(FS.db)
    if not settings then return nil,FS:Tr("PRESET_UNSUPPORTED") end
    settings.layout.viewport=FS.Layout:ExportViewport(settings.layout)
    local code=FS.Extensions:Encode({format=1,preset=preset,settings=settings})
    return code,self.presetDirectory
end
function P:ValidPublicPreset(parsed)
    local preset=parsed.preset
    if type(preset.name)~="string" or type(preset.version)~="string" then return false end
    local metadata=publicMetadata(preset.name,preset.version)
    local settings=publicSettings(parsed.settings)
    return metadata and settings and sameValue(parsed,{format=1,preset=metadata,settings=settings})
end
-- The baseline is already a snapshot. Preserve the local window positions
-- and the client's native layout backups even when importing a new HUD.
function P:MergePublicLayout(layout,baseline)
    local frames={}
    for id,position in pairs(layout.frames) do
        if publicFrames[id] then frames[id]=position end
    end
    for id,position in pairs(baseline.frames) do
        -- Earlier HUD codes did not include the primary meter.
        if not publicFrames[id] or (id=="DamageMeter:1" and not frames[id]) then frames[id]=position end
    end
    local merged={}
    for key,value in pairs(baseline) do merged[key]=value end
    merged.frames=frames; merged.snap=layout.snap; merged.preset=nil; merged.links={}
    merged.viewport=FS.Layout:SourceViewport(layout)
    return merged
end
function P:CommunityPresetNames()
    self:NormalizeSettings()
    local names={}
    for id,preset in pairs(FS.db.profiles.communityPresets) do
        names[#names+1]={id=id,preset=preset}
    end
    table.sort(names,function(a,b)
        local an=a.preset.name or a.id
        local bn=b.preset.name or b.id
        if an:lower()==bn:lower() then return a.id<b.id end
        return an:lower()<bn:lower()
    end)
    return names
end
function P:SaveCommunityPreset(code)
    if not self:Allowed() then return false,"Finish your current action before saving a community preset." end
    local settings,preset=FS.modules.Profiles:PreviewCommunityImport(code)
    if not settings then return false,preset end
    self:NormalizeSettings()
    local library=FS.db.profiles.communityPresets
    local base="preset:"..preset.name:lower():gsub("[^%w]+","-"):gsub("^%-+",""):gsub("%-+$","")
    if base=="preset:" then base="preset:"..tostring(time and time() or 0) end
    if preset.scope=="hud-v1" then base="hud:"..preset.version..":"..base end
    local id=base
    local suffix=2
    while library[id] and library[id].name~=preset.name do
        id=base.."-"..suffix
        suffix=suffix+1
    end
    local count=0
    for _ in pairs(library) do count=count+1 end
    if not library[id] and count>=40 then return false,"Keep up to 40 community presets." end
    library[id]={name=preset.name,description=preset.description,author=preset.author,version=preset.version,code=code,received=time and time() or 0}
    return true,id
end
function P:RemoveCommunityPreset(id)
    if not self:Allowed() then return false end
    if type(id)~="string" or not FS.db.profiles.communityPresets[id] then return false end
    FS.db.profiles.communityPresets[id]=nil
    return true
end
function P:SettingsChanged()
    self:NormalizeSettings()
    if not FS.db.profiles.saved[FS.db.profiles.current] then FS.db.profiles.saved[FS.db.profiles.current]=self:Snapshot() end
    self:RefreshSettings()
end
function P:Initialize()
    self:NormalizeSettings()
    if not FS.db.profiles.saved[FS.db.profiles.current] then FS.db.profiles.saved[FS.db.profiles.current]=self:Snapshot() end
end
function P:Cycle()
    local names=self:Names(); local index=1
    for i,name in ipairs(names) do if name==self.selected then index=i%#names+1; break end end
    self.selected=names[index] or FS.db.profiles.current; self:RefreshSettings()
end
local function settingLabel(key)
    local label=tostring(key):gsub("(%l)(%u)","%1 %2")
    return (label:gsub("^%l",string.upper))
end
local function attachPlaceholder(edit,text)
    local hint=FS.HUD:Label(edit,text,10,0,170)
    hint:ClearAllPoints(); hint:SetPoint("LEFT",edit,"LEFT",10,0); hint:SetTextColor(.66,.67,.78,1)
    if hint.SetMaxLines then hint:SetMaxLines(1) end
    local function sync()
        local focused=edit.HasFocus and edit:HasFocus()
        hint:SetShown(not focused and (edit:GetText() or "")=="")
    end
    edit:HookScript("OnTextChanged",sync)
    edit:HookScript("OnEditFocusGained",sync)
    edit:HookScript("OnEditFocusLost",sync)
    sync()
    return hint,sync
end
-- Consent belongs to a single review, never to a serialized preset.
function P:LayoutVendorConsent(panel,x,y,width)
    local review=type(panel.candidate)=="table" and panel.candidate
    local v=review and review.selected and review.selected.vendor and review.incoming and review.incoming.vendor
    local actions={}
    if v then
        if v.mode=="auto" or v.mode=="custom" then actions[#actions+1]="auto-sell ("..v.mode..")" end
        if v.autoRepair then actions[#actions+1]="auto-repair" end
        if v.autoRestock then actions[#actions+1]="auto-buy stock" end
        if v.protectRare==false and FS.db.vendor.protectRare then actions[#actions+1]="disable rare protection" end
    end
    local b=panel.vendorConsent
    if #actions==0 then
        if review then review.vendorConsent=nil end
        if b then b:Hide() end
        return y
    end
    if not b then
        b=FS.HUD:Button(panel.controls,"",x,0,width,function()
            local active=panel.candidate
            if not active or not active.selected.vendor or not self:Allowed() then return end
            active.vendorConsent=not active.vendorConsent
            if panel==self.panel then FS:LayoutConfigText() else panel:Layout() end
        end)
        panel.vendorConsent=b
    end
    b:SetText((review.vendorConsent and "Allowed - click to block: " or "Blocked - click to allow: ")..table.concat(actions,", "))
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",x,-y); b:Show()
    return y+FS.HUD:FitButton(b,2)+10
end

function P:EnsurePanel(parent)
    if self.panel then return self.panel end
    local H=FS.HUD
    local p=CreateFrame("Frame",nil,parent,"BackdropTemplate"); self.panel=p
    FS.Eclipse:Surface(p,"card"); p:SetWidth(852)
    p:EnableMouse(true)
    p.title=H:Label(p,"",14,-12,824,"ForeverSuiteFontNormal"); p.title.fsFace=FS.boldFont; FS:ApplyFont(p.title,16)
    p.scrollBox=CreateFrame("Frame",nil,p,"BackdropTemplate"); H:Skin(p.scrollBox); p.scrollBox:SetSize(824,116); p.scrollBox:EnableMouse(true)
    if p.scrollBox.SetClipsChildren then p.scrollBox:SetClipsChildren(true) end
    p.scroll=FS.Tools:ScrollFrame(p.scrollBox); p.scroll:SetSize(796,108); p.scroll:SetPoint("TOPLEFT",4,-4); p.scroll:EnableMouse(true)
    if p.scroll.SetClipsChildren then p.scroll:SetClipsChildren(true) end
    local edit=CreateFrame("EditBox",nil,p.scroll); p.edit=edit
    edit:SetMultiLine(true); edit:SetAutoFocus(false); edit:EnableMouse(true)
    if edit.SetMouseClickEnabled then edit:SetMouseClickEnabled(true) end
    if edit.SetTextInsets then edit:SetTextInsets(6,6,4,4) end
    edit:SetWidth(788); edit:SetHeight(108); edit:SetMaxLetters(200000); FS:ApplyFont(edit,12)
    p.scroll:SetScrollChild(edit)
    edit:SetScript("OnMouseDown",function(b) b:SetFocus() end)
    edit:SetScript("OnEscapePressed",function(b) b:ClearFocus() end)
    p.scrollBox:SetScript("OnMouseDown",function() edit:SetFocus() end)
    p.scroll:SetScript("OnMouseDown",function() edit:SetFocus() end)
    p.editHint=H:Label(p.scrollBox,"",10,-8,780)
    p.editHint:SetTextColor(.66,.67,.78,1)
    p.controls=CreateFrame("Frame",nil,p); p.controls:EnableMouse(true)
    p.status=H:Label(p.controls,"",14,-4,824)
    p.reviewText=H:Label(p.controls,"",14,-40,824)
    function p:SetAddress(url)
        if url and not self.address then
            self.publicName=FS.Tools:Edit(self,14,0,320); self.publicName:SetMaxLetters(32)
            self.publicVersion=FS.Tools:Edit(self,344,0,184); self.publicVersion:SetMaxLetters(32)
            attachPlaceholder(self.publicName,FS:Tr("PRESET_NAME")):SetWidth(300)
            attachPlaceholder(self.publicVersion,FS:Tr("PRESET_VERSION")):SetWidth(164)
            self.share=H:Button(self,FS:Tr("PRESET_SHARE"),538,0,300,function() P:ShowPublicPost() end)
            self.address=FS.Tools:Edit(self,14,0,414)
            local function selectLink(link)
                self.address:SetText(link)
                self.address:SetFocus(); self.address:HighlightText()
            end
            self.selectAddress=H:Button(self,FS:Tr("PRESET_ADDRESS"),438,0,200,function() selectLink(self.url) end)
            self.selectInvite=H:Button(self,FS:Tr("PRESET_INVITE"),648,0,190,function() selectLink(P.presetInvite) end)
        end
        self.url=url
        if self.address then
            self.address:ClearFocus(); self.address:SetText(url or "")
            self.address:SetShown(url~=nil); self.selectAddress:SetShown(url~=nil); self.selectInvite:SetShown(url~=nil)
        end
        self.editHint:SetText(url and FS:Tr("PRESET_PASTE") or "Paste your exported layout & settings string here...")
    end
    function p:SyncHint()
        local empty=(self.edit:GetText() or "")==""
        self.editHint:SetShown(self.mode=="import" and empty)
    end
    function p:ResizeEdit()
        local _,size=self.edit:GetFont(); size=size or 12
        local value=self.edit:GetText() or ""; local _,breaks=value:gsub("\n","")
        local height=(math.ceil(#value/math.max(1,math.floor(788/(size*.65))))+breaks+1)*(size+3)
        self.edit:SetHeight(math.max(self.scroll:GetHeight(),height))
        if self.scroll.UpdateScrollChildRect then self.scroll:UpdateScrollChildRect() end
        FS.Tools:SyncTextScroll(self.scroll,nil,self.edit)
    end
    function p:UpdateReview()
        local review=self.mode=="import" and self.candidate
        self.reviewText:SetShown(not not review)
        for _,button in ipairs(self.reviewButtons) do button:SetShown(not not review) end
        self.selectAll:SetShown(not not review)
        if not review then
            self.apply:SetEnabled(false)
            FS.Eclipse:Selected(self.apply,false)
            return
        end
        local section=review.sections[self.sectionIndex]
        local count=0; for _ in pairs(review.selected) do count=count+1 end
        local labels={}
        for i=1,math.min(6,#section.changes) do labels[i]=settingLabel(section.changes[i]) end
        local fields=table.concat(labels,", ")
        if #section.changes>6 then fields=fields..(" and %d more"):format(#section.changes-6) end
        self.reviewText:SetText(("%d / %d  |  %s  |  %d selected\n%s"):format(
            self.sectionIndex,#review.sections,settingLabel(section.key),count,fields~="" and fields or "Value changed"))
        self.reviewButtons[1]:SetEnabled(self.sectionIndex>1)
        FS.Eclipse:Toggle(self.reviewButtons[2],not not review.selected[section.key])
        self.reviewButtons[3]:SetEnabled(self.sectionIndex<#review.sections)
        self.selectAll:SetText(count==#review.sections and "Clear all" or "Select all")
        self.apply:SetEnabled(count>0)
        FS.Eclipse:Selected(self.apply,count>0)
    end
    p.reviewButtons={
        H:Button(p.controls,"Previous section",14,0,198,function() p.sectionIndex=p.sectionIndex-1; p:UpdateReview(); FS:LayoutConfigText() end),
        H:Button(p.controls,"Include section",222,0,198,function()
            local review=p.candidate; if not review then return end
            local key=review.sections[p.sectionIndex].key
            review.selected[key]=not review.selected[key] or nil
            p:UpdateReview(); FS:LayoutConfigText()
        end),
        H:Button(p.controls,"Next section",430,0,198,function() p.sectionIndex=p.sectionIndex+1; p:UpdateReview(); FS:LayoutConfigText() end),
    }
    p.selectAll=H:Button(p.controls,"Select all",638,0,200,function()
        local review=p.candidate; if not review then return end
        local count=0; for _ in pairs(review.selected) do count=count+1 end
        if count==#review.sections then review.selected={}
        else for _,section in ipairs(review.sections) do review.selected[section.key]=true end end
        p:UpdateReview(); FS:LayoutConfigText()
    end)
    p.preview=H:Button(p.controls,"Preview",14,0,264,function()
        if p.mode=="export" then
            if p.url then edit:SetText(p.lastText) end
            edit:SetFocus(); edit:HighlightText(); return
        end
        edit:ClearFocus()
        local current=edit:GetText() or ""
        p.lastText=current
        local code,title=current
        if p.url then code,title=readDiscordPost(current) end
        local review,message,incoming=self:ReviewAnyImport(code,p.url~=nil)
        if title and review and title~=discordTitle(review.preset.name,review.preset.version)
            and title~=discordTitle(review.preset.name,review.preset.version,true) then
            review,message,incoming=nil,FS:Tr("PRESET_TITLE_MISMATCH"),nil
        end
        p.pastedCode=review and code or nil
        p.candidate=review; p.sectionIndex=1
        p.previewIncoming=(review and review.incoming) or (type(incoming)=="table" and incoming) or nil
        p.status:SetText(message or "Invalid import.")
        p:UpdateReview(); FS:LayoutConfigText()
    end)
    p.apply=H:Button(p.controls,"Apply",294,0,264,function()
        if not self:Allowed() then p.status:SetText(FS.Text.leaveCombat); return end
        edit:ClearFocus()
        local review=p.candidate; if not review then return end
        local fallback=self.bar and self.bar.name and self.bar.name:GetText():match("^%s*(.-)%s*$") or ""
        if fallback=="" then fallback="Imported" end
        local profileName=(review.preset and review.preset.name) or fallback
        local ok,message=self:ImportSelected(profileName,review)
        if ok then
            if review.preset and p.pastedCode then
                local saved,reason=self:SaveCommunityPreset(p.pastedCode)
                if not saved then FS:Print(reason) end
            end
            p.mode=nil; p.candidate=nil; p.previewIncoming=nil; p:Hide()
            if self.bar and self.bar.name then self.bar.name:SetText("") end
            self:RefreshSettings(); FS:RefreshConfig()
        elseif message then
            p.status:SetText(message); FS:LayoutConfigText()
        end
    end)
    p.close=H:Button(p.controls,"Close",574,0,264,function()
        edit:ClearFocus(); p.mode=nil; p.candidate=nil; p.previewIncoming=nil; p:Hide(); FS:LayoutConfigText()
    end)
    FS.Eclipse:StyleButton(p.preview,"Eye")
    FS.Eclipse:StyleButton(p.apply,"Check")
    edit:SetScript("OnTextChanged",function()
        if p.clearingText then return end
        local current=edit:GetText() or ""
        p:SyncHint(); p:ResizeEdit()
        if p.mode=="import" and current~=p.lastText then
            p.lastText=current; p.candidate=nil; p.previewIncoming=nil; p.pastedCode=nil
            p.status:SetText(p.importHelp)
            p:UpdateReview(); FS:LayoutConfigText()
        end
    end)
    p:Hide()
    return p
end
local function showCopyPanel(p,title,code,help,url)
    p.scroll:SetVerticalScroll(0)
    p.mode="export"; p.candidate=nil; p.previewIncoming=nil; p.lastText=code; p.pastedCode=nil
    p:SetAddress(url)
    p.title:SetText(title)
    p.clearingText=true; p.edit:SetText(code); p.clearingText=nil
    p.status:SetText(help)
    p.preview:SetText(url and FS:Tr("PRESET_POST") or "Select all"); p.apply:Hide()
    p:SyncHint(); p:UpdateReview(); p:Show()
    FS:LayoutConfigText()
    return true
end
function P:ShowPublicPost()
    local p=self.panel
    local name=p.publicName:GetText():match("^%s*(.-)%s*$")
    local version=p.publicVersion:GetText():match("^%s*(.-)%s*$")
    local code,url=self:PreparePublicPreset(name,version)
    if not code then p.status:SetText(url); FS:LayoutConfigText(); return false end
    p.publicName:ClearFocus(); p.publicVersion:ClearFocus()
    local post=discordTitle(name,version).."\n```text\n"..code.."\n```"
    -- Count bytes conservatively so multibyte names never exceed the message limit.
    local help=#post>2000 and FS:Tr("PRESET_FILE_HELP") or FS:Tr("PRESET_POST_HELP")
    return showCopyPanel(p,FS:Tr("PRESET_POST_TITLE",name,version),post,help,url)
end
function P:ShowInlineExport()
    if not self:Allowed() or not self.ExportCommunity then return false end
    local host=(FS.window and FS.window.bodyContent) or (self.bar and self.bar:GetParent())
    if not host then return self.OpenExportDialog and self:OpenExportDialog(nil,function() FS:ShowWorkspacePage("profiles") end) end
    local name=self.bar and self.bar.name and self.bar.name:GetText():match("^%s*(.-)%s*$") or ""
    if name=="" then name=FS.db.profiles.current end
    local code,err=self:ExportCommunity(name,"","",FS.version or "")
    if not code then FS:Print(err or "Could not export profile."); return false end
    self:SaveCommunityPreset(code)
    return showCopyPanel(self:EnsurePanel(host),"Export: "..name,code,
        "Click Select all, then Ctrl+C to copy. Paste this string in Profiles -> Import or Setup -> Import community preset.")
end
function P:ShowInlineImport(online)
    if not self:Allowed() then return false end
    local host=(FS.window and FS.window.bodyContent) or (self.bar and self.bar:GetParent())
    if not host then return self.OpenImportDialog and self:OpenImportDialog(nil,function() FS:ShowWorkspacePage("profiles") end) end
    local p=self:EnsurePanel(host)
    p.scroll:SetVerticalScroll(0)
    p.mode="import"; p.candidate=nil; p.previewIncoming=nil; p.lastText=""; p.pastedCode=nil
    p:SetAddress(online and self.presetDirectory or nil)
    p.title:SetText(online and FS:Tr("PRESET_DIRECTORY") or "Import UI layout & settings")
    p.clearingText=true; p.edit:SetText(""); p.clearingText=nil
    p.importHelp=online and FS:Tr("PRESET_BROWSE_HELP") or "Paste a ForeverSuite layout & settings or community preset string, then click Preview."
    p.status:SetText(p.importHelp)
    p.preview:SetText(FS.Text.preview); p.apply:Show(); p.apply:SetEnabled(false)
    p:SyncHint(); p:UpdateReview(); p:Show()
    FS:LayoutConfigText()
    return true
end
function P:LayoutPanel(top)
    local p=self.panel
    if not p or not p:IsShown() then return 0 end
    local H=FS.HUD
    if FS.window and FS.window.bodyContent and p:GetParent()~=FS.window.bodyContent then p:SetParent(FS.window.bodyContent) end
    local baseLevel=p:GetFrameLevel()
    p.scrollBox:SetFrameLevel(baseLevel+1); p.scroll:SetFrameLevel(baseLevel+2); p.edit:SetFrameLevel(baseLevel+3)
    p.controls:SetFrameLevel(baseLevel+10)
    for _,button in ipairs({p.reviewButtons[1],p.reviewButtons[2],p.reviewButtons[3],p.selectAll,p.preview,p.apply,p.close}) do
        button:SetFrameLevel(baseLevel+12)
    end
    p:ClearAllPoints(); p:SetPoint("TOPLEFT",24,-top); p:SetWidth(852)
    local y=12+H:TextHeight(p.title,824,1)+10
    -- Showing a different set of controls must not recreate the import,
    -- change the chosen sections, or erase a draft Discord post.
    local sharing=p.url~=nil and p.mode=="import" and FS.db.setup.advancedModules==true
    if p.publicName then
        if not sharing and p.publicName:IsShown() then p.publicName:ClearFocus(); p.publicVersion:ClearFocus() end
        p.publicName:SetShown(sharing); p.publicVersion:SetShown(sharing); p.share:SetShown(sharing)
    end
    if p.url then
        if sharing then
            local h=math.max(30,H:FitButton(p.share,2))
            for _,entry in ipairs({{p.publicName,14},{p.publicVersion,344},{p.share,538}}) do
                local b=entry[1]; b:SetFrameLevel(baseLevel+3); b:SetHeight(h)
                b:ClearAllPoints(); b:SetPoint("TOPLEFT",entry[2],-y)
            end
            y=y+h+10
        end
        p.address:SetFrameLevel(baseLevel+3)
        p.address:ClearAllPoints(); p.address:SetPoint("TOPLEFT",14,-y); p.address:SetSize(824,32)
        y=y+42
        p.selectAddress:SetWidth(407); p.selectInvite:SetWidth(407)
        local height=math.max(30,H:FitButton(p.selectAddress,2),H:FitButton(p.selectInvite,2))
        for _,entry in ipairs({{p.selectAddress,14},{p.selectInvite,431}}) do
            local b=entry[1]; b:SetFrameLevel(baseLevel+3); b:SetHeight(height)
            b:ClearAllPoints(); b:SetPoint("TOPLEFT",entry[2],-y)
        end
        y=y+height+10
    end
    local showVisual=p.mode=="import" and type(p.previewIncoming)=="table" and FS.LayoutPresets and FS.LayoutPresets.PreviewSettings
    local boxHeight=showVisual and 74 or 116
    p.scrollBox:SetSize(824,boxHeight); p.scroll:SetSize(796,boxHeight-8)
    p.scrollBox:ClearAllPoints(); p.scrollBox:SetPoint("TOPLEFT",14,-y)
    p:ResizeEdit()
    y=y+boxHeight+10
    if showVisual then
        if not p.layoutPreview then p.layoutPreview=FS.LayoutPresets:CreatePreview(p) end
        p.layoutPreview:SetWidth(824)
        p.layoutPreview:SetFrameLevel(baseLevel+8)
        p.layoutPreview:ClearAllPoints(); p.layoutPreview:SetPoint("TOPLEFT",14,-y)
        FS.LayoutPresets:PreviewSettings(p.layoutPreview,p.previewIncoming,240)
        p.layoutPreview:Show()
        y=y+p.layoutPreview:GetHeight()+10
    elseif p.layoutPreview then
        p.layoutPreview:Hide()
    end
    local controlsTop=y
    p.controls:ClearAllPoints(); p.controls:SetPoint("TOPLEFT",0,-controlsTop); p.controls:SetPoint("BOTTOMRIGHT",0,0)
    p.status:ClearAllPoints(); p.status:SetPoint("TOPLEFT",14,-2)
    local cy=2+H:TextHeight(p.status,824,3)+10
    if p.mode=="import" and p.candidate then
        p.reviewText:ClearAllPoints(); p.reviewText:SetPoint("TOPLEFT",14,-cy)
        cy=cy+H:TextHeight(p.reviewText,824,3)+8
        local rh=0
        for i,button in ipairs({p.reviewButtons[1],p.reviewButtons[2],p.reviewButtons[3],p.selectAll}) do
            button:ClearAllPoints(); button:SetPoint("TOPLEFT",({14,222,430,638})[i],-cy)
            rh=math.max(rh,H:FitButton(button,2))
        end
        cy=cy+rh+10
    end
    cy=self:LayoutVendorConsent(p,14,cy,824)
    local bh=0
    local buttons=p.mode=="export" and {{p.preview,14,404},{p.close,434,404}} or {{p.preview,14,264},{p.apply,294,264},{p.close,574,264}}
    for _,entry in ipairs(buttons) do
        local b=entry[1]; b:SetWidth(entry[3]); b:ClearAllPoints(); b:SetPoint("TOPLEFT",entry[2],-cy)
        bh=math.max(bh,H:FitButton(b,2))
    end
    p:SetHeight(controlsTop+cy+bh+14)
    return p:GetHeight()
end
function P:CreateBar(host)
    if self.bar then return self.bar end
    local H=FS.HUD; local f=CreateFrame("Frame",nil,host,"BackdropTemplate"); self.bar=f
    H:Skin(f); f:SetSize(852,118); f:SetPoint("TOPLEFT",24,-88); f:SetFrameLevel(host:GetFrameLevel()+5)
    FS.Eclipse:Surface(f,"card")
    f.current=H:Label(f,"",14,-14,354,"ForeverSuiteFontNormal")
    f.current.fsFace=FS.boldFont; FS:ApplyFont(f.current,15)
    f.autoStatus=H:Label(f,"",580,-14,258)
    f.autoStatus:SetJustifyH("RIGHT")
    f.autoStatus:SetTextColor(.69,.7,.8)
    H:SetHelp(f.autoStatus,"Open Advanced to change automatic profile rules.")
    f.name=FS.Tools:Edit(f,14,-34,184)
    f.name:SetMaxLetters(32)
    f.nameHint,f.syncNameHint=attachPlaceholder(f.name,"Type profile name")
    local function save()
        local name=f.name:GetText():match("^%s*(.-)%s*$")
        if FS.db.setup.advancedModules~=true and (name=="" or FS.db.profiles.saved[name]) then return end
        if name=="" then name=FS.db.profiles.current end
        if self:Save(name) then
            self.selected=name; f.name:SetText(""); f.name:ClearFocus(); f.syncNameHint()
            self:RefreshSettings(); FS:LayoutConfigText()
        end
    end
    f.name:SetScript("OnEnterPressed",save)
    f.save=H:Button(f,"Save",208,-34,140,save)
    f.choice=H:Button(f,"",358,-34,260,function() self:Cycle() end)
    f.choice:SetScript("OnEnter",function(b) GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine(self.selected or FS.db.profiles.current); GameTooltip:AddLine("Click to choose a saved profile. Use loads it.",.8,.9,1,true); GameTooltip:Show() end)
    f.choice:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.use=H:Button(f,"Use profile",628,-34,210,function()
        if self.selected~=FS.db.profiles.current then self:Load(self.selected) end
    end)
    function f:RefreshName()
        local advanced=FS.db.setup.advancedModules==true
        local name=self.name:GetText():match("^%s*(.-)%s*$")
        local exists=FS.db.profiles.saved[name]~=nil
        local canSave=advanced or (name~="" and not exists)
        if self.save:IsEnabled()~=canSave then
            self.save:SetEnabled(canSave)
            FS.Eclipse:Selected(self.save,false)
        end
        if advanced then
            self.save:SetText(exists and name~=FS.db.profiles.current and "Overwrite profile" or "Save profile")
        else
            self.save:SetText(exists and "Name already in use" or "Save copy")
        end
    end
    f.name:HookScript("OnTextChanged",function() f:RefreshName() end)
    H:SetHelp(f.name,"Enter a new name to copy your current settings and switch to that profile.")
    f.export=H:Button(f,"Export layout & settings",14,-72,270,function()
        self:ShowInlineExport()
    end)
    f.export:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine("Export layout & settings")
        GameTooltip:AddLine("Creates a shareable string with your UI layout, theme, modules and settings right here. Paste it in Profiles -> Import or Setup -> Import community preset.",.8,.9,1,true); GameTooltip:Show()
    end)
    f.export:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.import=H:Button(f,"Import layout & settings",294,-72,270,function()
        self:ShowInlineImport()
    end)
    f.import:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine("Import layout & settings")
        GameTooltip:AddLine("Paste an exported layout & settings or community preset string right here to preview the layout and apply it without reopening Setup.",.8,.9,1,true); GameTooltip:Show()
    end)
    f.import:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.library=H:Button(f,"Profile Center",574,-72,264,function()
        if not self:Allowed() then return end
        if not FS:IsModuleEnabled("Workbench") then return FS.Beginner:ShowModule("Workbench") end
        FS.modules.Workbench:Choose("Profiles")
    end)
    f.library:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine("Profile Center")
        GameTooltip:AddLine("Browse your saved community presets library, restore pre-import backups and manage character login profiles.",.8,.9,1,true); GameTooltip:Show()
    end)
    f.library:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.browse=H:Button(f,FS:Tr("PRESET_BROWSE"),668,-72,170,function() self:ShowInlineImport(true) end)
    f.guild=H:Button(f,FS:Tr("MARKET_GUILD"),378,-8,192,function() FS.Community:ShowGuild(self.selected) end)
    f.backups=H:Button(f,"Backups",14,-72,268,function()
        if self:Allowed() then FS.Workspace:OpenTool(FS.Workspace.byID.backups) end
    end)
    H:SetHelp(f.backups,"Compare saved settings or restore a previous version of a profile.")
    self:CreateSwitchControls(f)
    FS.Eclipse:StyleButton(f.save,"Plus")
    FS.Eclipse:StyleButton(f.use,"Check")
    FS.Eclipse:StyleButton(f.import,"Arrow")
    FS.Eclipse:StyleButton(f.export,"Arrow")
    FS.Eclipse:StyleButton(f.guild,"Users")
    FS.Eclipse:StyleButton(f.backups,"Reset")
    FS.Eclipse:StyleButton(f.library,"Layers")
    FS.Eclipse:StyleButton(f.browse,"Link")
    self:SettingsChanged(); return f
end
function P:LayoutBar(top)
    local f=self.bar; if not f then return end
    local advanced=FS.db.setup.advancedModules==true
    local H=FS.HUD
    if f.advanced~=advanced then
        f.advanced=advanced
        f.guild:SetShown(advanced); f.library:SetShown(advanced); f.backups:SetShown(advanced)
        f.switch:SetShown(advanced); f.export:SetShown(advanced)
        if not advanced then f.rules:Hide() end
        f.nameHint:SetText(advanced and "Type profile name" or "New profile name")
        f:RefreshName()
        self:RefreshSwitchControls()
    end
    f:ClearAllPoints(); f:SetPoint("TOPLEFT",24,-top)
    f:SetWidth(852)
    local function place(widget,x,y,width)
        widget:ClearAllPoints(); widget:SetPoint("TOPLEFT",x,-y); widget:SetWidth(width)
    end
    local line=math.max(H:TextHeight(f.current,554,2),advanced and H:FitButton(f.switch,2,36) or H:TextHeight(f.autoStatus,258,2))
    place(f.current,14,14+(line-f.current:GetHeight())/2,554)
    if advanced then place(f.switch,580,14,258)
    else place(f.autoStatus,580,14+(line-f.autoStatus:GetHeight())/2,258) end
    local y=14+line+14
    local function row(first,second,third)
        local width=third and 268 or (first==f.name or first==f.choice) and 546 or 407
        place(first,14,y,width)
        place(second,24+width,y,third and 268 or 814-width)
        local height=H:FitButton(second,2,40)
        if first==f.name then
            local _,size=f.name:GetFont()
            height=math.max(height,(size or 14)+12)
            f.nameHint:SetSize(width-20,height-6); f.syncNameHint()
        else height=math.max(height,H:FitButton(first,2,40)) end
        if third then
            place(third,570,y,268)
            height=math.max(height,H:FitButton(third,2,40))
            third:SetHeight(height)
        end
        first:SetHeight(height); second:SetHeight(height)
        y=y+height+10
    end
    f.name:SetFrameLevel(f:GetFrameLevel()+2)
    local showChoice=advanced or f.choice:IsEnabled()
    f.choice:SetShown(showChoice); f.use:SetShown(showChoice)
    if showChoice then row(f.choice,f.use) end
    row(f.name,f.save)
    row(f.import,f.browse,advanced and f.export or nil)
    if advanced then row(f.library,f.guild,f.backups) end
    f:SetHeight(self:LayoutSwitchControls(f,y+4))
end
function P:CreateSettings(host)
    local H=FS.HUD; local f=CreateFrame("Frame",nil,host,"BackdropTemplate"); self.settings=f; H:Skin(f)
    f:SetSize(892,420); f:SetPoint("TOPLEFT",24,FS.settingsTop); f:SetFrameLevel(host:GetFrameLevel()+30); f:EnableMouse(true)
    H:Button(f,"Back to Control Center",20,-12,220,function() f:Hide() end)
    f.current=H:Label(f,"",260,-20,590)
    H:Label(f,"Save your layout, enabled modules and item rules as a named profile. Switching keeps the latest changes in your previous profile.",20,-70,850)
    f.name=FS.Tools:Edit(f,20,-125,400); f.name:SetMaxLetters(32)
    f.nameHint=attachPlaceholder(f.name,"Type profile name")
    f.name:SetScript("OnEnterPressed",function(b) self:Save(b:GetText()); b:ClearFocus() end)
    H:Button(f,"Save as profile",450,-125,400,function() self:Save(f.name:GetText()) end)
    f.choice=H:Button(f,"",20,-190,400,function() self:Cycle() end)
    H:Button(f,"Use selected profile",450,-190,400,function() self:Load(self.selected) end)
    f.export=H:Button(f,"Export layout & settings",20,-255,400,function()
        if self.OpenExportDialog then self:OpenExportDialog(f.name:GetText(),function() FS:ConfigureModule("Profiles") end) end
    end)
    f.import=H:Button(f,"Import layout & settings",450,-255,400,function()
        if self.OpenImportDialog then self:OpenImportDialog(f.name:GetText(),function() FS:ConfigureModule("Profiles") end) end
    end)
    H:Label(f,"Export creates a shareable string that works in both Profiles -> Import and Setup -> Import community preset. Changes to a profile are kept automatically when you switch away.",20,-315,850)
    self:RefreshSettings(); f:Hide(); return f
end
function P:RefreshSettings()
    if not FS.db.profiles.saved[FS.db.profiles.current] then FS.db.profiles.saved[FS.db.profiles.current]=self:Snapshot() end
    if not self.selected or not FS.db.profiles.saved[self.selected] then self.selected=FS.db.profiles.current end
    if FS.window and FS.window.current then FS.window.current.name:SetText(FS.db.profiles.current) end
    for _,f in ipairs({self.bar or false,self.settings or false}) do if f then
        f.current:SetText("Current profile: "..FS.db.profiles.current); f.choice:SetText("Choose: "..self.selected)
    end end
    if self.bar then
        local chosen=self.selected~=FS.db.profiles.current
        local saved=FS.db.profiles.saved
        local first=next(saved)
        local multiple=first~=nil and next(saved,first)~=nil
        self.bar.choice:SetEnabled(multiple)
        FS.Eclipse:Selected(self.bar.choice,false)
        if not multiple then self.bar.choice:SetText("No other profiles yet") end
        self.bar.use:SetText(chosen and "Use profile" or "Already active")
        self.bar.use:SetEnabled(chosen)
        FS.Eclipse:Selected(self.bar.use,chosen)
        self.bar:RefreshName()
    end
    self:RefreshSwitchControls()
end
