local _,FS=...
local P={name="Profiles"}; FS:RegisterModule(P.name,P)
local function copy(v)
    if type(v)~="table" then return v end
    local out={}; for k,value in pairs(v) do out[k]=copy(value) end; return out
end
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
local ARRAY_RULE = { waypointQueue = "keep", gatheringRuns = "append" }
local function sameValue(a, b)
    if a == b then return true end
    if type(a) ~= "table" or type(b) ~= "table" then return false end
    for k, v in pairs(a) do if not sameValue(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
-- Combines one personal list (key) with a copy from another profile.
local function mergePersonal(key, current, other)
    if current == nil then return copy(other) end
    if other == nil then return current end
    if type(current) ~= "table" or type(other) ~= "table" then return current end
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
        elseif type(have) == "table" and type(value) == "table" and tonumber(have.time) and tonumber(value.time) and value.time > have.time then
            current[item] = copy(value)
        end
    end
    return current
end

FS.MergePersonal = mergePersonal

-- Upgrade to version 4: gather every personal list from all saved profiles into
-- the one account-wide copy, then remove them from the profiles. Copies removed
-- from profiles are kept in profiles.personalBackup so nothing is lost; the
-- settings backup (profile backup slot) keeps the pre-upgrade data as well.
FS:RegisterMigration(4, "Personal lists moved out of profiles", function(data)
    local extras = type(data.extras) == "table" and data.extras or {}
    data.extras = extras
    if type(data.profiles) ~= "table" then
        -- A single profile or an import: it never carries personal lists.
        for key in pairs(FS.PersonalKeys) do extras[key] = nil end
        return
    end
    local removed, names = {}, {}
    for name in pairs(data.profiles.saved or {}) do names[#names + 1] = name end
    table.sort(names)
    for _, name in ipairs(names) do
        local snapshot = data.profiles.saved[name]
        if type(snapshot) == "table" and type(snapshot.extras) == "table" then
            removed[name] = {}
            for key in pairs(FS.PersonalKeys) do
                if snapshot.extras[key] ~= nil then
                    removed[name][key] = snapshot.extras[key]
                    extras[key] = mergePersonal(key, extras[key], snapshot.extras[key])
                    snapshot.extras[key] = nil
                end
            end
        end
    end
    data.profiles.personalBackup = { time = time and time() or 0, lists = removed }
end)

-- Adds back every list kept in the upgrade backup. Only adds: nothing the player
-- has now is removed or overwritten by a copy except timed records that are newer.
function P:RestorePersonalLists()
    local backup = FS.db.profiles.personalBackup
    if type(backup) ~= "table" or type(backup.lists) ~= "table" then return false end
    for _, lists in pairs(backup.lists) do
        for key in pairs(FS.PersonalKeys) do
            if lists[key] ~= nil then FS.db.extras[key] = mergePersonal(key, FS.db.extras[key], lists[key]) end
        end
    end
    return true
end

function P:Allowed()
    if FS.databaseReadOnly then FS:Print("Saved settings are read-only because their format could not be loaded safely. Update the addon before changing profiles."); return false end
    if InCombatLockdown() then FS:Print("Leave combat to change profiles."); return false end
    if FS.modules.Vendor and FS.modules.Vendor.busy then FS:Print("Stop the current vendor action before changing profiles."); return false end
    return true
end
function P:Snapshot()
    local out={}; for k,v in pairs(FS.db) do if k~="profiles" and k~="patchLog" and k~="setup" and k~="compatibility" then out[k]=copy(v) end end
    if type(out.extras)=="table" then for key in pairs(FS.PersonalKeys) do out.extras[key]=nil end end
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
    if self.Backup and FS.db.profiles.saved[name] then self:Backup(name,FS.db.profiles.saved[name],"Before save") end
    FS.db.profiles.saved[name]=self:Snapshot(); FS.db.profiles.current=name; self:RefreshSettings(); return true
end
function P:Load(name)
    if not self:Allowed() or not FS.db.profiles.saved[name] then return false end
    local selected=copy(FS.db.profiles.saved[name])
    local migrated,info=FS:MigrateData(selected)
    if migrated=="newer" then FS:Print("This profile was saved by a newer ForeverSuite. Update the addon to load it."); return false end
    if migrated==false then FS:ReportMigrationFailure(info); return false end
    if FS.Extensions then FS.Extensions:FinishGathering('Profile changed') end
    if FS.Layout.active then FS.Layout:Stop() end
    local manager=FS.db.profiles
    local currentSnapshot=self:Snapshot()
    if self.Backup then self:Backup(manager.current,currentSnapshot,"Before profile switch") end
    manager.saved[manager.current]=currentSnapshot; manager.saved[name]=copy(selected)
    local preference=copy(FS.db.patchLog); local setup=copy(FS.db.setup); local data=selected; data.profiles=manager; data.profiles.current=name; data.patchLog=preference; data.setup=setup
    data.compatibility=copy(FS.db.compatibility)
    -- Personal lists are not part of any profile: keep the ones the player has now.
    data.extras=data.extras or {}
    for key in pairs(FS.PersonalKeys) do data.extras[key]=FS.db.extras[key] end
    local oldLayout=FS.db.layout.frames
    ForeverSuiteDB=data; FS:InitializeDatabase()
    if FS.Extensions then FS.Extensions:Normalize(); FS.Extensions:Refresh(); if FS.Extensions.workbench then FS.Extensions.workbench.selected=nil end end
    FS.Layout.applying=true
    local ok,err=pcall(function()
        for id in pairs(oldLayout) do
            local target=FS.Layout.targets[id]
            if target and not FS.Layout:IsExternallyManaged(id) and not FS.db.layout.frames[id] then FS.HUD:RestorePoints(target.frame,target.points); target.frame:SetScale(target.scale) end
        end
    end)
    FS.Layout.applying=false
    if not ok then error(err,0) end
    if FS.Themes then FS.Themes:Refresh() end
    for _,module in FS:EachModule() do if module.SettingsChanged and module~=self then module:SettingsChanged() end end
    FS.modules.Bags:Refresh(); FS:UpdateMinimapButton(); FS.Layout:ApplyAll(); FS:RefreshConfig(); self:RefreshSettings(); if FS.Typography then FS.Typography:Apply() end
    if FS.Compatibility then FS.Compatibility:Scan() end
    return true
end
function P:NormalizeSettings()
    local db=FS.db.profiles
    if type(db.current)~="string" or db.current=="" then db.current="Default" end
    for name,data in pairs(db.saved) do if type(name)~="string" or type(data)~="table" then db.saved[name]=nil end end
    if type(db.communityPresets)~="table" then db.communityPresets={} end
    local names={}
    for id,preset in pairs(db.communityPresets) do
        if type(id)~="string" or type(preset)~="table" or type(preset.code)~="string" then db.communityPresets[id]=nil
        else names[#names+1]={id=id,time=tonumber(preset.received) or 0} end
    end
    table.sort(names,function(a,b) if a.time~=b.time then return a.time>b.time end return a.id<b.id end)
    for i=41,#names do db.communityPresets[names[i].id]=nil end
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
    hint:ClearAllPoints(); hint:SetPoint("LEFT",edit,"LEFT",10,0); hint:SetTextColor(.5,.65,.75,1)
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
function P:EnsurePanel(parent)
    if self.panel then return self.panel end
    local H=FS.HUD
    local p=CreateFrame("Frame",nil,parent,"BackdropTemplate"); self.panel=p
    H:Skin(p); p:SetWidth(852); p:SetBackdropColor(.025,.038,.058,1); p:SetBackdropBorderColor(.32,.58,.82,.85)
    p:EnableMouse(true)
    p.title=H:Label(p,"",14,-12,824); p.title:SetTextColor(.75,.88,1,1)
    p.scrollBox=CreateFrame("Frame",nil,p,"BackdropTemplate"); H:Skin(p.scrollBox); p.scrollBox:SetSize(824,116); p.scrollBox:EnableMouse(true)
    if p.scrollBox.SetClipsChildren then p.scrollBox:SetClipsChildren(true) end
    p.scroll=CreateFrame("ScrollFrame",nil,p.scrollBox,"UIPanelScrollFrameTemplate"); p.scroll:SetSize(796,108); p.scroll:SetPoint("TOPLEFT",4,-4); p.scroll:EnableMouse(true)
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
    p.editHint=H:Label(p.scrollBox,"Paste your exported layout & settings string here...",10,-8,780)
    p.editHint:SetTextColor(.5,.65,.75,1)
    p.controls=CreateFrame("Frame",nil,p); p.controls:EnableMouse(true)
    p.status=H:Label(p.controls,"",14,-4,824)
    p.reviewText=H:Label(p.controls,"",14,-40,824)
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
    end
    function p:UpdateReview()
        local review=self.mode=="import" and self.candidate
        self.reviewText:SetShown(not not review)
        for _,button in ipairs(self.reviewButtons) do button:SetShown(not not review) end
        self.selectAll:SetShown(not not review)
        if not review then
            self.apply:SetEnabled(false)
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
        self.reviewButtons[2]:SetText(review.selected[section.key] and "Included (click to remove)" or "Include section")
        self.reviewButtons[3]:SetEnabled(self.sectionIndex<#review.sections)
        self.selectAll:SetText(count==#review.sections and "Clear all" or "Select all")
        self.apply:SetEnabled(count>0)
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
        if p.mode=="export" then edit:SetFocus(); edit:HighlightText(); return end
        edit:ClearFocus()
        local current=edit:GetText() or ""
        p.lastText=current; p.pastedCode=current
        local review,message,incoming=self:ReviewAnyImport(current)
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
        if review.preset and p.pastedCode then self:SaveCommunityPreset(p.pastedCode) end
        local ok,message=self:ImportSelected(profileName,review)
        if ok then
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
    edit:SetScript("OnTextChanged",function()
        if p.clearingText then return end
        local current=edit:GetText() or ""
        p:SyncHint(); p:ResizeEdit()
        if p.mode=="import" and current~=p.lastText then
            p.lastText=current; p.candidate=nil; p.previewIncoming=nil
            p.status:SetText("Paste a ForeverSuite layout & settings or community preset string, then click Preview.")
            p:UpdateReview(); FS:LayoutConfigText()
        end
    end)
    p:Hide()
    return p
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
    local p=self:EnsurePanel(host)
    p.mode="export"; p.candidate=nil; p.previewIncoming=nil; p.lastText=code
    p.title:SetText("Export: "..name)
    p.clearingText=true; p.edit:SetText(code); p.clearingText=nil
    p.status:SetText("Click Select all, then Ctrl+C to copy. Paste this string in Profiles -> Import or Setup -> Import community preset.")
    p.preview:SetText("Select all"); p.apply:Hide()
    p:SyncHint(); p:UpdateReview(); p:Show()
    FS:LayoutConfigText()
    return true
end
function P:ShowInlineImport()
    if not self:Allowed() then return false end
    local host=(FS.window and FS.window.bodyContent) or (self.bar and self.bar:GetParent())
    if not host then return self.OpenImportDialog and self:OpenImportDialog(nil,function() FS:ShowWorkspacePage("profiles") end) end
    local p=self:EnsurePanel(host)
    p.mode="import"; p.candidate=nil; p.previewIncoming=nil; p.lastText=""; p.pastedCode=nil
    p.title:SetText("Import UI layout & settings")
    p.clearingText=true; p.edit:SetText(""); p.clearingText=nil
    p.status:SetText("Paste a ForeverSuite layout & settings or community preset string, then click Preview.")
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
    f:SetBackdropColor(.035,.05,.075,1); f:SetBackdropBorderColor(.4,.65,.9,.85)
    f.heading=H:Label(f,"PROFILES",14,-14,180); f.heading:SetTextColor(.4,.65,.9); f.heading:Hide()
    f.current=H:Label(f,"",14,-12,824)
    f.name=FS.Tools:Edit(f,14,-34,184)
    f.name:SetMaxLetters(32)
    f.nameHint,f.syncNameHint=attachPlaceholder(f.name,"Type profile name")
    local function save()
        local name=f.name:GetText():match("^%s*(.-)%s*$")
        if name=="" then name=FS.db.profiles.current end
        if self:Save(name) then self.selected=name; f.name:SetText(""); f.name:ClearFocus(); f.syncNameHint(); self:RefreshSettings() end
    end
    f.name:SetScript("OnEnterPressed",save)
    f.save=H:Button(f,"Save",208,-34,140,save)
    f.choice=H:Button(f,"",358,-34,260,function() self:Cycle() end)
    f.choice:SetScript("OnEnter",function(b) GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine(self.selected or FS.db.profiles.current); GameTooltip:AddLine("Click to choose a saved profile. Use loads it.",.8,.9,1,true); GameTooltip:Show() end)
    f.choice:SetScript("OnLeave",function() GameTooltip:Hide() end)
    f.use=H:Button(f,"Use",628,-34,210,function() self:Load(self.selected) end)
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
        if FS.modules.Workbench then FS.modules.Workbench:Choose("Profiles") end
    end)
    f.library:SetScript("OnEnter",function(b)
        GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine("Profile Center")
        GameTooltip:AddLine("Browse your saved community presets library, restore pre-import backups and manage character login profiles.",.8,.9,1,true); GameTooltip:Show()
    end)
    f.library:SetScript("OnLeave",function() GameTooltip:Hide() end)
    self:SettingsChanged(); return f
end
function P:LayoutBar(top)
    local f=self.bar; if not f then return end
    local function size(r) local _,n=r:GetFont(); return n or 14 end
    local line=size(f.current)+6
    f:ClearAllPoints(); f:SetPoint("TOPLEFT",24,-top)
    f.heading:Hide()
    f:SetWidth(852)
    f.current:ClearAllPoints(); f.current:SetPoint("TOPLEFT",14,-12); f.current:SetWidth(824); f.current:SetHeight(line)
    if f.current.SetMaxLines then f.current:SetMaxLines(1) end
    local y=12+line+8; local row=math.max(30,size(f.name)+12)
    for _,b in ipairs({f.save,f.choice,f.use}) do local t=b.fsLabel or b.GetFontString and b:GetFontString(); if t then row=math.max(row,size(t)+12) end end
    local level=f:GetFrameLevel()
    f.name:SetFrameLevel(level+2)
    for _,entry in ipairs({{f.name,14,184},{f.save,208,140},{f.choice,358,260},{f.use,628,210}}) do
        local b=entry[1]; b:ClearAllPoints(); b:SetPoint("TOPLEFT",entry[2],-y); b:SetSize(entry[3],row)
        local t=b.fsLabel or b.GetFontString and b:GetFontString(); if t then t:SetWidth(entry[3]-12); t:SetHeight(row-6); if t.SetMaxLines then t:SetMaxLines(1) end end
    end
    if f.nameHint then f.nameHint:SetWidth(164); f.nameHint:SetHeight(row-6); f.syncNameHint() end
    local y2=y+row+8; local row2=row
    for _,b in ipairs({f.export,f.import,f.library}) do
        local t=b and (b.fsLabel or b.GetFontString and b:GetFontString())
        if t then row2=math.max(row2,size(t)+12) end
    end
    for _,entry in ipairs({{f.export,14,270},{f.import,294,270},{f.library,574,264}}) do
        local b=entry[1]
        if b then
            b:ClearAllPoints(); b:SetPoint("TOPLEFT",entry[2],-y2); b:SetSize(entry[3],row2)
            local t=b.fsLabel or b.GetFontString and b:GetFontString(); if t then t:SetWidth(entry[3]-12); t:SetHeight(row2-6); if t.SetMaxLines then t:SetMaxLines(1) end end
        end
    end
    f:SetHeight(y2+row2+10)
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
    for _,f in ipairs({self.bar or false,self.settings or false}) do if f then
        f.current:SetText("Current profile: "..FS.db.profiles.current); f.choice:SetText("Choose: "..self.selected)
    end end
end
