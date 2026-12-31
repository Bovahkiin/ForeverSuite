local _,FS=...
local I={}; FS.Installer=I
local H=FS.HUD
local modules={"ActionBars","UnitFrames","Quests","Map","Chat","Nameplates","Buffs","Cooldowns","Combat"}
local titles={ActionBars="Action bars",UnitFrames="Unit frames",Quests="Quest tracker",Map="Map & navigation",Chat="Chat",Nameplates="Nameplates",Buffs="Buffs",Cooldowns="Cooldowns",Combat="Combat tracking"}
I.themeChoices={{"Celestial Titan","Celestial Titan"},{"Void Forge","Void Forge"},{"Emerald Dream","Emerald Dream"},{"Die-Hard Minimalist","Die-Hard Minimalist"},{"Legacy","Legacy"}}
function I:ThemeOptions()
    local list={}
    for _,name in ipairs(FS.Themes.names) do list[#list+1]=name end
    list[#list+1]="Legacy"
    return list
end
I.layouts={"Minimal","Layout 1","Advanced","Keep current"}
I.preferences={"Casual","PvE","PvP","Custom"}
local preferenceModules={
    Casual={Nameplates=false,Cooldowns=false,Combat=false},
    PvE={},
    PvP={Quests=false},
}
local steps={2,5,7,4,8,6}
local Bags=FS.modules.Bags

local function setupCandidates(category)
    local c=FS.Compatibility
    local list=c:Candidates(category)
    if category=="nameplates" then
        local paused=c:Data().pausedAddons
        for i=#list,1,-1 do
            local p=list[i]
            if p.provider and not p.active then
                local restore=false
                for _,name in ipairs(p.provider.addons) do
                    if type(paused)=="table" and paused[name] then restore=true end
                end
                if not restore then table.remove(list,i) end
            end
        end
    end
    return list
end
local function providerLabel(category,id)
    for _,candidate in ipairs(setupCandidates(category)) do
        if candidate.id==id then return candidate.label,true end
    end
    local provider=FS.Compatibility:Known(category,id)
    return (provider and provider.label or "Addon").." (unavailable)",false
end

-- Both setup pages edit the same choice. Remember the alternative so that
-- switching FS2 on and back off leaves a player's existing addon selected.
local function chooseNameplates(d,id,explicit)
    d.nameplates=id
    d.modules.Nameplates=id=="ForeverSuite"
    if not d.modules.Nameplates then d.otherNameplates=id end
    if explicit then d.nameplatesChosen=true end
end
function I:SelectPreference(name)
    local d=self.draft
    d.preference=name
    local overrides=preferenceModules[name]
    if overrides then
        for _,module in ipairs(modules) do
            if module~="Nameplates" and not FS.modules[module].conflictKey then d.modules[module]=overrides[module]~=false end
        end
        if not d.nameplatesChosen and not FS.modules.Nameplates.providerBlocked then
            chooseNameplates(d,overrides.Nameplates==false and "Blizzard" or "ForeverSuite")
        end
    end
end
function I:ThemeLabel(theme)
    return FS.Themes:DisplayName(theme)
end
local function keepAppearance(d)
    return not d.themeChosen and d.theme==FS.db.appearance.theme
end
local function applyTheme(d)
    local keep=keepAppearance(d)
    return FS.Themes:Set(d.theme,keep and FS.db.appearance.community or nil,keep and FS.db.appearance.editor or nil)
end
function I:LayoutChoices()
    return self.layoutOnly and FS.LayoutPresets.names or self.layouts
end

function I:StepIndex()
    for index, step in ipairs(steps) do if step == self.step then return index end end
    return 1
end

-- A paused module's effective state is off, but the user's setting underneath
-- it must be preserved. Project only settings Finish can actually change.
local function projected(d)
    local options={}
    for _,name in ipairs(modules) do
        if name~="Nameplates" and not FS.modules[name].conflictKey then options[name]=d.modules[name] end
    end
    return options
end
local function providerSignature(category)
    local c=FS.Compatibility
    local ids={c:Character()}
    for _,p in ipairs(setupCandidates(category)) do
        if p.provider then ids[#ids+1]=p.id..(p.active and "+" or "-")..(p.loaded and "+" or "-") end
    end
    return table.concat(ids,"|")
end
function I:ReadAddonChoices()
    local d,c=self.draft,FS.Compatibility
    local old=d.addons and d.addons[d.focus or 1]
    d.addons,d.index=c:SetupConflicts(projected(d))
    d.focus=1
    for i,r in ipairs(d.addons) do if old and r.key==old.key then d.focus=i end end
    d.proposal=nil
    for key,item in pairs(d.staged) do
        local r=d.index[key]
        if not r or r.signature~=item.row.signature then
            d.staged[key]=nil
            d.notice="Some choices no longer match the available features. Please review them again."
        end
    end
    return #d.addons>0 or c:NeedsChoice("waypoints") or c:NeedsChoice("nameplates")
end
function I:ReviewStep()
    self.step=self:ReadAddonChoices() and 8 or 6
    self:Refresh()
end

function I:Recommended()
    self:Draft()
    self.draft.layout = "Layout 1"
    self.draft.theme = self.themeChoices[1][2]
    self.draft.themeChosen=true
    self.draft.style = "Minimal"
    self.draft.scale = 1
    self.draft.preset = "Standard text"
    self.draft.storage = "Satchels"
    self:SelectPreference("Casual")
    self:ReviewStep()
end
function I:NeedsSetup() return FS.db and not FS.db.setup.completed and not FS.db.setup.dismissed end
function I:Draft()
    local active=FS.db.appearance.theme
    local chosen=(active=="Legacy" or FS.Themes:Index(active)) and active or self.themeChoices[1][2]
    self.draft={theme=chosen,style=FS.db.actionBars.style,scale=math.min(1.2,math.max(.8,FS.db.actionBars.scale)),modules={},staged={}}
    for _,name in ipairs(modules) do self.draft.modules[name]=FS:IsModuleEnabled(name) end
    local firstWelcome=FS.firstInstallation and not self.hasOpenedSetup
    self.draft.layout=self:NeedsSetup() and (firstWelcome or next(FS.db.layout.frames)==nil) and "Layout 1" or "Keep current"
    self.draft.nativeLayout=false
    self.draft.preference=firstWelcome and "Casual" or "Custom"
    self.draft.storage=Bags:StorageLayout()
    local compatibility=FS.Compatibility
    compatibility:SyncNameplates()
    chooseNameplates(self.draft,compatibility:NameplateChoice())
    local waypoint=compatibility:Data().waypoints
    local _,available=providerLabel("waypoints",waypoint)
    self.draft.waypoints=available and waypoint or "ForeverSuite"
    if firstWelcome then self:SelectPreference("Casual") end
    self.draft.initialArrow=self.draft.waypoints
end
function I:Dismiss()
    if self.themeOnly or self.layoutOnly then self.window:Hide(); if FS.window then FS:ShowConfig() end; return end
    if FS.firstInstallation then FS.db.patchLog.lastSeenVersion=FS.version end
    FS.db.setup.dismissed=true; FS.db.setup.welcomePending=false; self.window:Hide()
end
-- A parent feature going away can invalidate a second choice in the same
-- batch. Ask the player to choose again before changing any live settings.
local parents={fishing={"fast"},inventory={"bags"},storage={"bags"},stack={"bags","inventory"},
    tray={"buttons"},experience={"bars"}}
local function checkChoices(d)
    local c=FS.Compatibility
    if d.proposal then return false,"Confirm or cancel the pending choice first." end
    for _,category in ipairs({"waypoints","nameplates"}) do
        if d[category.."Chosen"] and d[category.."Signature"] and d[category.."Signature"]~=providerSignature(category) then
            return false,"Available addons changed. Choose "..category.." again."
        end
    end
    if not next(d.staged) then return true end
    local options=projected(d)
    for _,r in ipairs(d.addons) do
        local item=d.staged[r.key]
        if item then
            for _,key in ipairs(parents[r.key] or {}) do
                local parent=d.staged[key]
                if parent and (parent.id~="ForeverSuite" or parent.reload) then
                    return false,"Clear "..r.group.title.." or finish switching "..parent.row.group.title.." first.",r.key
                end
            end
            local ok,reason=c:ValidateConflict(item.row,item.id,item.review,options)
            if not ok then return false,r.group.title..". "..reason,r.key end
        end
    end
    return true
end
function I:ChoiceError(reason,key)
    local d=self.draft
    self.step=8
    self:ReadAddonChoices()
    for i,r in ipairs(d.addons) do if key==r.key then d.focus=i end end
    d.notice=(d.partial and "Earlier changes were saved. " or "")..reason
    FS:Print(d.notice)
    self:Refresh()
    return false
end
function I:Apply()
    if InCombatLockdown() then FS:Print("Leave combat to finish setup."); return false end
    if FS.databaseReadOnly then FS:Print("Saved settings are read-only."); return false end
    if FS.modules.Vendor.busy then FS:Print("Finish the current vendor action before applying setup."); return false end
    local d=self.draft; if not d then return false end
    local A=FS.modules.ActionBars
    local valid=false; for _,style in ipairs(A.styles) do if style==d.style then valid=true end end
    if not valid or type(d.scale)~="number" or d.scale<.8 or d.scale>1.2 then return false end
    if d.theme~="Legacy" and not FS.Themes:Index(d.theme) then return false end
    if not Bags.storageDescriptions[d.storage] then return false end
    local c=FS.Compatibility
    local ok,reason,key=checkChoices(d)
    if not ok then return self:ChoiceError(reason,key) end
    local changeArrow=d.waypointsChosen
    if changeArrow then
        local choices,message=c:WaypointChoices(d.waypoints)
        if not choices then return self:ChoiceError(message) end
    end
    if d.nameplatesChosen then
        local name,available=providerLabel("nameplates",d.nameplates)
        if not available then return self:ChoiceError(name..". Choose another nameplate option.") end
        local ready,message=c:ApplyNameplates(d.nameplates,true)
        if not ready then return self:ChoiceError(message) end
    end
    local plan,problem=FS.LayoutPresets:Prepare(d.layout or "Keep current",d.nativeLayout)
    if not plan then FS:Print(problem); return false end
    if not FS.LayoutPresets:Commit(d.layout or "Keep current",plan) then return false end
    FS.db.actionBars.style=d.style
    if d.preset then FS.Extensions:ApplyPreset(d.preset); FS.Typography:Apply() end
    local options=projected(d)
    for _,name in ipairs(modules) do
        if options[name]~=nil and FS:IsModuleEnabled(name)~=options[name] then FS:SetModuleEnabled(name,options[name]) end
    end
    if not applyTheme(d) then return false end
    if Bags:StorageLayout()~=d.storage then Bags:SetStorageLayout(d.storage) end
    d.partial=true
    if changeArrow then
        local changed,message=c:ApplyWaypoints(d.waypoints,true,false)
        if not changed then return self:ChoiceError(message or "Could not apply the navigation choice.") end
        d.waypointsChosen=nil
    end
    c:SyncNameplates()
    if d.nameplatesChosen then
        local changed,message,reload=c:ApplyNameplates(d.nameplates)
        if not changed then return self:ChoiceError(message or "Could not apply the nameplate choice.") end
        d.nameplatesChosen=nil
        d.needsReload=d.needsReload or reload
    elseif d.nameplates~=c:NameplateChoice() and not FS.modules.Nameplates.providerBlocked then
        FS:SetModuleEnabled("Nameplates",d.modules.Nameplates)
    end
    for _,r in ipairs(d.addons or {}) do
        local item=d.staged[r.key]
        if item then
            local applied,message,reload=c:ApplyConflict(item.row,item.id,item.review)
            if not applied then return self:ChoiceError(message,r.key) end
            d.staged[r.key]=nil
            d.needsReload=d.needsReload or reload
            FS.Extensions.skipUndo=true
        end
    end
    if d.addons then c:DeferCurrentChoices() end
    if FS.firstInstallation then FS.db.patchLog.lastSeenVersion=FS.version end
    FS.db.setup.completed=true; FS.db.setup.dismissed=false; FS.db.setup.welcomePending=false
    FS.Layout:ApplyAll(); FS.modules.Profiles:PersistCurrent()
    self.window:Hide(); FS:ShowConfig()
    -- The tour is always available from Settings, including after setup.
    if d.needsReload then FS:RequestReload() end
    return true
end
function I:ImportCommunityPreset()
    local P=FS.modules.Profiles
    local presetCode,imported
    local function returnToSetup()
        if imported then self:Draft(); self:ReviewStep()
        else self.step=6; self:Refresh() end
        self.window:Show()
    end
    FS.Extensions:TextDialog('Import community preset for setup','',false,
        function(code) presetCode=code; return P:ReviewAnyImport(code) end,
        function(review)
            local name=(review.preset and review.preset.name) or 'Imported'
            local applied,reason=P:ImportSelected(name,review)
            if not applied then return false,reason end
            imported=true
            if review.preset and presetCode then
                local saved,message=P:SaveCommunityPreset(presetCode)
                if not saved then FS:Print('Preset imported but not added to the local library: '..tostring(message)) end
            end
            return true
        end,
        returnToSetup,true,'Workbench')
end
local function at(frame,x,y) frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",x,-y) end
function I:Create()
    if self.window then return end
    local f=CreateFrame("Frame","ForeverSuiteInstaller",UIParent,"BackdropTemplate"); self.window=f
    FS.Eclipse:Surface(f,"window"); f:SetSize(760,680); f:SetPoint("CENTER"); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
    local logo=f:CreateTexture(nil,"ARTWORK"); logo:SetTexture(FS.logo); logo:SetSize(200,50); logo:SetPoint("TOPLEFT",24,-12)
    f.progress={}
    for i=1,#steps do
        local segment=f:CreateTexture(nil,"ARTWORK")
        segment:SetSize(42,4); segment:SetPoint("TOPRIGHT",-24-(#steps-i)*48,-35)
        f.progress[i]=segment
    end
    f.title=H:Label(f,"",24,-78,712,"ForeverSuiteFontLarge")
    f.description=H:Label(f,"",24,-112,712,"ForeverSuiteFontNormal")
    f.description:SetTextColor(.69,.7,.8)
    f.choices={}; for index=1,math.max(#FS.Themes.names+1,#I.preferences+#modules,#FS.LayoutPresets.names) do
        local button=H:Button(f,"",0,0,344,function()
            if self.step==2 then
                self.draft.theme=self.themeOnly and self:ThemeOptions()[index] or self.themeChoices[index][2]
                self.draft.themeChosen=true
            elseif self.step==3 then
                if index<=3 then self.draft.scale=({.8,1,1.2})[index]; self.draft.preset=nil
                else
                    self.draft.preset=({[4]='Readable text',[5]='Compact screen',[6]='Standard text'})[index]
                    self.draft.scale=index==4 and 1.2 or index==5 and .8 or 1
                end
            elseif self.step==4 then
                if self.preferences[index] then self:SelectPreference(self.preferences[index])
                else
                    local name=modules[index-#self.preferences]
                    local d=self.draft
                    if name=="Nameplates" then
                        chooseNameplates(d,d.modules.Nameplates and (d.otherNameplates or "Blizzard") or "ForeverSuite",true)
                        d.nameplatesSignature=providerSignature("nameplates")
                    elseif FS.modules[name].conflictKey then
                        FS:Print("Choose the addon for "..titles[name].." in the next step.")
                    else d.modules[name]=not d.modules[name] end
                end
            elseif self.step==5 then self.draft.layout=self:LayoutChoices()[index]
            elseif self.step==8 then
                self.draft.notice=nil
                if index==1 then
                    local candidates=setupCandidates("waypoints")
                    local current=0
                    for i,candidate in ipairs(candidates) do if candidate.id==self.draft.waypoints then current=i break end end
                    current=(current%#candidates)+1
                    self.draft.waypoints=candidates[current].id
                    self.draft.waypointsChosen=true
                    self.draft.waypointsSignature=providerSignature("waypoints")
                else
                    local candidates=setupCandidates("nameplates")
                    local current=0
                    for i,candidate in ipairs(candidates) do if candidate.id==self.draft.nameplates then current=i break end end
                    current=(current%#candidates)+1
                    chooseNameplates(self.draft,candidates[current].id,true)
                    self.draft.nameplatesSignature=providerSignature("nameplates")
                end
            elseif self.step==7 then self.draft.storage=Bags.storageLayouts[index] end
            self:Refresh()
        end)
        f.choices[index]=button
    end
    f.arrowAction=H:Button(f,"",24,-220,344,function()
        local d=self.draft
        if d.waypointsChosen then
            d.waypoints=d.initialArrow
            d.waypointsChosen=nil
        else
            d.waypoints="ForeverSuite"
            d.waypointsChosen=true
            d.waypointsSignature=providerSignature("waypoints")
        end
        d.notice=nil
        self:Refresh()
    end)
    f.plateAction=H:Button(f,"",392,-220,344,function()
        local d=self.draft
        if d.nameplatesChosen then
            d.nameplatesChosen=nil
            chooseNameplates(d,FS.Compatibility:NameplateChoice())
        else
            chooseNameplates(d,"ForeverSuite",true)
            d.nameplatesSignature=providerSignature("nameplates")
        end
        d.notice=nil
        self:Refresh()
    end)
    f.previewTitle=H:Label(f,"Preview",24,-280,712,"ForeverSuiteFontNormal")
    f.preview=CreateFrame("Frame",nil,f,"BackdropTemplate"); FS.Eclipse:Surface(f.preview,"card"); f.preview:SetSize(712,220)
    f.layoutPreview=FS.LayoutPresets:CreatePreview(f)
    f.storagePreview=Bags:CreateStoragePreview(f)
    f.nativeLayout=H:Button(f,"",24,-260,712,function() self.draft.nativeLayout=not self.draft.nativeLayout; self:Refresh() end)
    f.layoutHelp=H:Label(f,"",24,-260,712); f.layoutHelp:SetHeight(60)
    f.themeSample=CreateFrame("Frame",nil,f); f.themeSample:SetSize(712,44); f.themeSample:EnableMouse(false)
    f.themeSample.button=H:Button(f.themeSample,"Button preview",0,-5,185)
    f.themeSample.button:EnableMouse(false)
    f.themeSample.arrow=f.themeSample:CreateTexture(nil,"ARTWORK"); f.themeSample.arrow:SetSize(38,38)
    f.themeSample.arrow:SetPoint("LEFT",205,0)
    H:Label(f.themeSample,"Waypoint arrow",250,-13,200)
    f.themeSample.icons = {}
    for index, name in ipairs({"Character", "Bags", "Map"}) do
        local badge = f.themeSample:CreateTexture(nil, "ARTWORK")
        badge:SetSize(28, 28)
        badge:SetPoint("LEFT", 488 + (index - 1) * 37, 0)
        f.themeSample.icons[name] = badge
    end
    H:Label(f.themeSample, "Icons", 608, -13, 100)
    f.preview.player=FS.HUDSamples:Create(f.preview,"Unit:player")
    f.preview.target=FS.HUDSamples:Create(f.preview,"Unit:target")
    f.preview.nameplate=FS.HUDSamples:Create(f.preview,"boss")
    f.preview.player:SetScale(.84); f.preview.target:SetScale(.84)
    at(f.preview.player,18,16); at(f.preview.target,558,16); at(f.preview.nameplate,256,22)
    f.preview.quest=H:Label(f.preview,"Quest objectives\nFollow your waypoint",478,-75,214)
    f.preview.chat=H:Label(f.preview,"[Guild] Welcome to ForeverSuite!",16,-75,218)
    f.preview.waypoint=H:Label(f.preview,"Quest destination  |  150 yards",242,-75,225)
    f.preview.waypoint:SetJustifyH("CENTER")
    f.preview.activity=H:Label(f.preview,"",20,-194,672)
    f.preview.activity:SetJustifyH("CENTER"); f.preview.activity:SetHeight(20)
    f.preview.empty=H:Label(f.preview,"All preview modules are off. Enable a module above to see its example.",40,-75,632)
    f.preview.empty:SetJustifyH("CENTER"); f.preview.empty:SetHeight(80); f.preview.empty:Hide()
    f.preview.tray=CreateFrame("Frame",nil,f.preview,"BackdropTemplate"); H:Skin(f.preview.tray)
    f.preview.tiles={}
    for index=1,12 do
        local tile=CreateFrame("Frame",nil,f.preview,"BackdropTemplate"); tile:EnableMouse(false)
        tile.icon=tile:CreateTexture(nil,"ARTWORK"); tile.icon:SetPoint("TOPLEFT",3,-3); tile.icon:SetPoint("BOTTOMRIGHT",-3,3)
        tile.icon:SetTexture(FS.HUDSamples:ActionIcon(index)); tile.icon:SetTexCoord(.07,.93,.07,.93)
        tile.key=tile:CreateFontString(nil,"OVERLAY"); tile.key:SetFont(FS.boldFont,12,"OUTLINE"); tile.key:SetPoint("TOPRIGHT",-3,-2); tile.key:SetText(index==10 and "0" or index==11 and "-" or index==12 and "=" or tostring(index))
        f.preview.tiles[index]=tile
    end
    f.status=H:Label(f,"",24,-560,712)
    f.patch=H:Button(f,"Patch Log",24,-560,344,function() self.window:Hide(); FS:ShowPatchLog(true); FS.aboutReturn=false end)
    f.recommended=H:Button(f,"Use recommended settings",24,-560,344,function() self:Recommended() end)
    f.customize=H:Button(f,"Text and bar preview",392,-560,344,function() self.step=3; self:Refresh() end)
    f.importPreset=H:Button(f,"Import community preset",392,-560,344,function() self:ImportCommunityPreset() end)
    f.previous=H:Button(f,"Back",24,-620,170,function()
        if self.layoutOnly then
            self.layoutOnly=false; self.window:Hide()
            if FS.window then FS:ShowConfig() end
            return
        end
        if self:StepIndex()==1 and self.step~=3 then
            self.window:Hide(); FS:ShowConfig()
            return
        end
        self.step=self.step==3 and 6 or steps[math.max(1,self:StepIndex()-1)]; self:Refresh()
    end)
    f.later=H:Button(f,"Set up later",205,-620,220,function() self:Dismiss() end)
    f.next=H:Button(f,FS.Text.next,530,-620,206,function()
        if self.themeOnly then
            if applyTheme(self.draft) then FS.modules.Profiles:PersistCurrent(); self.window:Hide(); if FS.window then FS:ShowConfig() end end
        elseif self.layoutOnly then
            local plan,reason=FS.LayoutPresets:Prepare(self.draft.layout,self.draft.nativeLayout)
            if not plan then FS:Print(reason); return end
            if FS.LayoutPresets:Commit(self.draft.layout,plan) then
                FS.modules.Profiles:PersistCurrent(); self.window:Hide(); FS:ShowConfig()
            end
        elseif self.step==3 then self.step=6; self:Refresh()
        elseif self.step==6 then self:Apply()
        else self.step=steps[math.min(#steps,self:StepIndex()+1)]; self:Refresh() end
    end)
    FS.Eclipse:StyleButton(f.patch,"Scroll")
    FS.Eclipse:StyleButton(f.recommended,"Star")
    FS.Eclipse:StyleButton(f.customize,"Sliders")
    FS.Eclipse:StyleButton(f.importPreset,"Link")
    FS.Eclipse:Selected(f.next,true)
    UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteInstaller"
    f:Hide()
end
function I:Refresh()
    local f=self.window; local d=self.draft; if not f or not d then return end
    if self.step==8 and (not d.addons or d.lastStep==4) then self:ReadAddonChoices() end
    d.lastStep=self.step
    if f.addonPanel then f.addonPanel:SetShown(self.step==8) end
    local keep=keepAppearance(d)
    local community=keep and FS.db.appearance.community
    local themeLabel=community and community.name or self:ThemeLabel(d.theme)
    local plateLabel,waypointLabel="",""
    if self.step==6 or self.step==8 then
        plateLabel=providerLabel("nameplates",d.nameplates)
        waypointLabel=providerLabel("waypoints",d.waypoints or "ForeverSuite")
        if not d.waypointsChosen and FS.Compatibility:NeedsChoice("waypoints") then waypointLabel="Keep current" end
        if not d.nameplatesChosen and FS.Compatibility:NeedsChoice("nameplates") then plateLabel="Keep current" end
    end
    local titlesByStep={[2]="Choose your theme",[3]="Text and bar preview",[4]="Choose how you play",[5]="Choose your layout",[6]="Review your setup",[7]="Choose your bags and bank",[8]="Choose supported addons"}
    local descriptions={
        [2]=self.themeOnly and "Preview frames, buttons, icons and the waypoint arrow." or "Choose a palette to preview it on your frames, icons and buttons.",
        [3]="Preview text and action bar sizes. Text presets are saved when you finish setup.",
        [4]=d.preference=="Custom" and "Choose which modules to turn on." or "Casual keeps everyday tools handy. PvE adds combat tracking. PvP prioritizes buffs, cooldowns and nameplates.",
        [5]="Preview where your frames will be placed. Layouts fit the size of your screen.",
        [6]="Theme: "..themeLabel.."\nLayout: "..(FS.LayoutPresets.labels[d.layout] or d.layout).."\nBags & bank: "..d.storage.."\nPlay style: "..d.preference.."\nWaypoint: "..waypointLabel.." | Nameplates: "..plateLabel,
        [7]=Bags.storageDescriptions[d.storage],
        [8]="Click Waypoint or Nameplates to cycle through providers. Choose an addon per feature below. Only Apply & finish saves your choices.",
    }
    if keep and (community or FS.db.appearance.editor) then
        descriptions[2]="Keep your current "..themeLabel.." appearance or select a built-in theme to replace your custom colors and window settings."
    end
    if self.step==6 or self.step==8 then
        if d.waypointsChosen and #setupCandidates("waypoints")>1 then
            descriptions[self.step]=descriptions[self.step].."\nOther waypoint arrows will be turned off."
        end
        if d.nameplatesChosen and #setupCandidates("nameplates")>2 then
            descriptions[self.step]=descriptions[self.step].."\nOnly the chosen nameplate system will be enabled for this character."
        end
    end
    f.title:SetText(titlesByStep[self.step]); f.description:SetText(descriptions[self.step])
    local palette=FS.Themes:Palette()
    local current=self:StepIndex()
    for i,segment in ipairs(f.progress) do
        segment:SetShown(not self.layoutOnly and not self.themeOnly)
        segment:SetColorTexture(unpack(i<=current and palette.accent or palette.border))
    end
    local y=78+H:TextHeight(f.title,712,2)+10
    at(f.description,24,y)
    y=y+H:TextHeight(f.description,712,12)+18
    local themeOptions=self:ThemeOptions()
    local count=self.step==2 and (self.themeOnly and #themeOptions or #self.themeChoices) or self.step==3 and 6
        or self.step==4 and (#self.preferences+(d.preference=="Custom" and #modules or 0))
        or self.step==5 and #self:LayoutChoices() or self.step==7 and #Bags.storageLayouts or self.step==8 and 2 or 0
    local rowHeight=36
    for index,button in ipairs(f.choices) do
        button:SetShown(index<=count)
        if index<=count then
            local caption,selected,toggle
            if self.step==2 then
                local name=self.themeOnly and themeOptions[index] or self.themeChoices[index][2]
                caption=self:ThemeLabel(name); selected=d.theme==name and not community
                if not button.swatch then
                    button.swatch=button:CreateTexture(nil,"OVERLAY")
                    button.swatch:SetSize(13,13); button.swatch:SetPoint("LEFT",16,0)
                    button.swatch:SetTexture("Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\Dot.png")
                end
                button.swatch:SetVertexColor(unpack(FS.Themes:Palette(FS.Themes:Index(name) or false).accent))
            elseif self.step==3 then caption=({"Compact bars preview (80%)","Standard bars preview (100%)","Large bars preview (120%)","Readable text (18)","Compact text (12)","Standard text (14)"})[index]; selected=index<=3 and not d.preset and d.scale==({.8,1,1.2})[index] or index==4 and d.preset=='Readable text' or index==5 and d.preset=='Compact screen' or index==6 and d.preset=='Standard text'
            elseif self.step==4 then
                local preference=self.preferences[index]
                if preference then caption=preference; selected=d.preference==preference
                else local name=modules[index-#self.preferences]; caption=name=="Nameplates" and "FS2 nameplates" or titles[name]; toggle=d.modules[name] end
            elseif self.step==7 then
                caption=Bags.storageLayouts[index]; selected=d.storage==caption
            elseif self.step==8 then
                caption=index==1 and "Waypoint: "..waypointLabel or "Nameplates: "..plateLabel
                selected=index==1 and d.waypointsChosen or index==2 and d.nameplatesChosen
            else
                local name=self:LayoutChoices()[index]
                caption=FS.LayoutPresets.labels[name] or name
                selected=d.layout==name
            end
            if button.swatch then button.swatch:SetShown(self.step==2) end
            button:SetText(caption)
            FS.Eclipse:Toggle(button,toggle)
            FS.Eclipse:Selected(button,selected==true)
            rowHeight=math.max(rowHeight,H:FitButton(button,2,36)+9)
        end
    end
    for index=1,count do
        local b=f.choices[index]
        b:SetHeight(rowHeight-9)
        at(b,24+(index-1)%2*368,y+math.floor((index-1)/2)*rowHeight)
    end
    y=y+math.ceil(count/2)*rowHeight
    f.arrowAction:Hide(); f.plateAction:Hide()
    if self.step==8 then
        local extra=0
        if d.waypointsChosen or #setupCandidates("waypoints")>1 then
            f.arrowAction:SetText(d.waypointsChosen and "Clear waypoint choice" or "Use FS2 waypoint")
            f.arrowAction:Show(); at(f.arrowAction,24,y)
            extra=H:FitButton(f.arrowAction,2)+8
        end
        if d.nameplatesChosen or #setupCandidates("nameplates")>2 then
            f.plateAction:SetText(d.nameplatesChosen and "Clear nameplate choice" or "Use FS2 nameplates")
            f.plateAction:Show(); at(f.plateAction,392,y)
            extra=math.max(extra,H:FitButton(f.plateAction,2)+8)
        end
        y=self:DrawAddonChoices(y+extra+4)
    end
    f.nativeLayout:SetShown(self.step==5); f.layoutHelp:SetShown(self.step==5)
    if self.step==5 then
        f.nativeLayout:SetText("Game bars and chat: "..(d.layout=="Keep current" and "Unchanged" or d.nativeLayout and "Use this layout" or "Keep current game positions"))
        f.nativeLayout:SetEnabled(FS.LayoutPresets:NativeAvailable()==true and d.layout~="Keep current")
        at(f.nativeLayout,24,y); y=y+H:FitButton(f.nativeLayout,2)+10
        f.layoutHelp:SetText(FS.LayoutPresets.descriptions[d.layout] or "Choose a layout.")
        at(f.layoutHelp,24,y); y=y+H:TextHeight(f.layoutHelp,712,3)+12
    end
    f.previewTitle:SetShown(self.step~=8)
    if self.step~=8 then
        at(f.previewTitle,24,y); y=y+H:TextHeight(f.previewTitle,712,1)+8; at(f.preview,24,y)
    end
    local theme=FS.Themes:Index(d.theme)
    local previewTheme=community and FS.Themes.custom or theme or false
    f.preview:SetShown(self.step==4); f.layoutPreview:SetShown(self.step~=4 and self.step~=7 and self.step~=8)
    f.storagePreview:SetShown(self.step==7)
    if self.step==7 then
        at(f.storagePreview,24,y); Bags:PreviewStorage(f.storagePreview,d.storage,previewTheme)
    elseif self.step~=4 and self.step~=8 then
        at(f.layoutPreview,24,y)
        FS.LayoutPresets:Preview(f.layoutPreview,d.layout,previewTheme,d.scale,d.style)
        FS.Themes:Register(f.layoutPreview,"Panel",previewTheme)
        for _, item in pairs(f.layoutPreview.parts) do
            FS.Themes:Register(item.frame,"Panel",previewTheme)
            if item.frame.label then
                local size=item.kind=="quests" and 12 or d.preset=='Readable text' and 13 or d.preset=='Compact screen' and 9 or 10
                item.frame.label:SetFont(FS.font,size,""); item.frame.label:SetHeight(size+5)
            end
        end
    end
    local preview=f.preview
    if self.step~=8 then
        -- Welcome and text/size examples must work even when live modules are off.
        -- Only the module-choice page filters the illustration by the staged choices.
        local function show(name) return self.step~=4 or d.modules[name]==true end
        preview.player:SetShown(show("UnitFrames")); preview.target:SetShown(show("UnitFrames"))
        preview.quest:SetShown(show("Quests")); preview.chat:SetShown(show("Chat"))
        preview.nameplate:SetShown(show("Nameplates")); preview.waypoint:SetShown(show("Map"))
        local palette=FS.Themes:Palette(previewTheme)
        FS.HUDSamples:Paint(preview.player,palette)
        FS.HUDSamples:Paint(preview.target,palette)
        FS.HUDSamples:Paint(preview.nameplate,palette)
        preview.waypoint:SetTextColor(unpack(palette.accent))
        local any=false; for _,name in ipairs(modules) do any=any or d.modules[name]==true end
        local extras={}
        for _,name in ipairs({"Buffs","Cooldowns","Combat"}) do
            if d.modules[name] then extras[#extras+1]=titles[name] end
        end
        preview.activity:SetText(table.concat(extras,"  |  "))
        preview.activity:SetShown(self.step==4 and #extras>0)
        preview.empty:SetShown(self.step==4 and not any)
        for _,region in ipairs({preview.quest,preview.chat,preview.waypoint}) do region:SetFont(FS.font,d.preset=='Readable text' and 18 or d.preset=='Compact screen' and 12 or 13,""); region:SetHeight(44) end
        local size=36*d.scale; local gap=d.style=="Floating" and 5 or 2; local width=12*size+11*gap; local x=(712-width)/2
        for index,tile in ipairs(preview.tiles) do
            tile:SetSize(size,size); at(tile,x+(index-1)*(size+gap),140); tile:SetShown(show("ActionBars"))
            FS.modules.ActionBars:StyleTile(tile,d.style,true,previewTheme)
            FS.Themes:Register(tile,"Button",previewTheme)
            FS.modules.ActionBars:StyleIcon(tile.icon,tile,d.style,true)
        end
        preview.tray:ClearAllPoints(); preview.tray:SetPoint("TOPLEFT",x-5,-135); preview.tray:SetSize(width+10,size+10)
        preview.tray:SetFrameLevel(preview:GetFrameLevel()+1)
        for _,tile in ipairs(preview.tiles) do tile:SetFrameLevel(preview:GetFrameLevel()+2) end
        FS.modules.ActionBars:StyleTray(preview.tray,d.style,show("ActionBars"),previewTheme)
    end
    y=y+(self.step==4 and preview:GetHeight() or self.step==7 and f.storagePreview:GetHeight() or self.step==8 and 0 or f.layoutPreview:GetHeight())+16
    f.themeSample:SetShown(self.step==2)
    if self.step==2 then
        at(f.themeSample,24,y)
        FS.Themes:Register(f.themeSample.button,"Button",previewTheme)
        FS.Themes:Font(f.themeSample.button.fsLabel,previewTheme)
        f.themeSample.arrow:SetTexture(FS.LayoutPresets:PreviewArrow(previewTheme))
        for name, badge in pairs(f.themeSample.icons) do
            FS:SetMenuIcon(badge, name, previewTheme or 0)
        end
        f.themeSample:SetHeight(math.max(44,H:FitButton(f.themeSample.button,2)+10))
        y=y+f.themeSample:GetHeight()+8
    end
    local first=self.step==2 and not self.themeOnly
    f.recommended:SetShown(first); f.patch:SetShown(first); f.customize:SetShown(self.step==6); f.importPreset:SetShown(self.step==6)
    if first then
        at(f.recommended,24,y); at(f.patch,392,y)
        y=y+math.max(H:FitButton(f.recommended,2),H:FitButton(f.patch,2))+12
    elseif self.step==6 then
        at(f.customize,24,y); at(f.importPreset,392,y)
        y=y+math.max(H:FitButton(f.customize,2),H:FitButton(f.importPreset,2))+10
    end
    local summary=FS.LayoutPresets.labels[d.layout] or d.layout
    local status=self.themeOnly and "Apply style saves this appearance to your current profile."
        or self.layoutOnly and "Layout: "..summary
        or self.step==3 and "Optional preview"
        or "Step "..self:StepIndex().." / "..#steps
    if self.step==6 or self.step==8 then
        local choices=self:AddonSummary()
        if choices~="" then status=status.."   ·   "..choices end
        if self.step==8 and d.notice then status=status.."\n"..d.notice end
    end
    f.status:SetText(status); f.status:SetTextColor(unpack(palette.accent)); at(f.status,24,y); y=y+H:TextHeight(f.status,712,10)+16
    f.later:SetText((self.themeOnly or self.layoutOnly) and "Cancel" or "Set up later")
    f.previous:SetEnabled((self.layoutOnly or not self.themeOnly) and not d.proposal)
    f.next:SetEnabled(not d.proposal)
    f.next:SetText(self.themeOnly and "Apply style" or self.layoutOnly and "Apply layout" or self.step==6 and "Apply & finish" or self.step==3 and "Back to review" or FS.Text.next)
    local footer=0; for _,b in ipairs({f.previous,f.later,f.next}) do footer=math.max(footer,H:FitButton(b,2)) end
    at(f.previous,24,y); at(f.later,205,y); at(f.next,530,y); f:SetHeight(y+footer+24)
    f:SetScale(math.min(1,(UIParent:GetWidth()-48)/760,(UIParent:GetHeight()-48)/f:GetHeight()))
end
function I:Show()
    if InCombatLockdown() then FS:Print("Leave combat to open setup."); return false end
    self:Create(); self:Draft(); self.hasOpenedSetup=true; self.themeOnly=false; self.layoutOnly=false; self.step=2; FS.installerReturn=false
    FS:CloseOtherWindows(self.window); self:Refresh(); self.window:Show(); return true
end
function I:ShowThemes()
    if not self:Show() then return false end
    self.themeOnly=true; self.step=2; self:Refresh(); return true
end
function I:ShowLayouts()
    if not self:Show() then return false end
    self.layoutOnly=true; self.step=5; self.draft.layout="Keep current"; self.draft.nativeLayout=false
    self:Refresh(); return true
end
