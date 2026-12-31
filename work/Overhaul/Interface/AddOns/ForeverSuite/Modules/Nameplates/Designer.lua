local _,FS=...
local N,H=FS.modules.Nameplates,FS.HUD
N.parts={{"name","Name"},{"healthText",FS.L.M_NAMEPLATES_HEALTH_TEXT},{"level","Level"},{"threat",FS.L.M_NAMEPLATES_THREAT_TEXT},{"cast",FS.L.M_NAMEPLATES_CAST_BAR}}
function N:SetDesignOption(option,value)
    if InCombatLockdown() then FS:Print(FS.L.M_NAMEPLATES_LEAVE_COMBAT_TO_EDIT_NAMEPLATES); return false end
    if option.min then
        value=FS.modules.Vendor:ValidNumber(tonumber(value),option.min,option.max)
        if not value then return false end
        if option.step>=1 then value=math.floor(value+.5) else value=math.floor(value*100+.5)/100 end
    elseif option.values then
        local valid=false; for _,choice in ipairs(option.values) do if choice==value then valid=true; break end end
        if not valid then return false end
    elseif type(value)~="boolean" then return false end
    FS.db.nameplates[option.key]=value; self:SettingsChanged(); return true
end
function N:MovePart(key,x,y)
    if InCombatLockdown() or not FS.db.nameplates.positions[key] or not FS.Tools:Number(x) or not FS.Tools:Number(y) then return false end
    local p=FS.db.nameplates.positions[key]; x=math.floor(math.max(-300,math.min(300,x))+.5); y=math.floor(math.max(-300,math.min(300,y))+.5)
    if p.x~=x or p.y~=y then p.x,p.y=x,y; self:SettingsChanged() end
    return true
end
function N:StopPartDrag()
    if self.dragPart then self.dragPart.drag=nil; self.dragPart=nil end
end
local rankPreviews={"elite","rare","rareelite","worldboss","normal"}
local rankLabels={"Elite","Rare","Rare elite","Boss","Normal"}
function N:UpdatePreview()
    local editor=self.editor; if not editor or not editor:IsShown() then return end
    local f,db=editor.preview,FS.db.nameplates; self:StyleCanvas(f,db)
    local palette=FS.Themes:Palette(); local accent=palette.accent
    local rank=editor.previewRank or 1
    local selected=not editor.previewOther
    f.fsRank=rankPreviews[rank]~="normal" and rankPreviews[rank] or nil
    f.name:SetText(FS.L.M_NAMEPLATES_FOREVERSUITE_TRAINING_TARGET); f.level:SetText(f.fsRank=="worldboss" and "??" or "60")
    local disposition=editor.previewDisposition or 1
    f.quest:SetShown(db.showQuest and disposition~=3)
    f.threat:SetText(db.showThreat and disposition==1 and FS.L.M_NAMEPLATES_YOU_HAVE_AGGRO or ""); f.threat:SetTextColor(1,.3,.2)
    local colorKey=disposition==2 and db.neutralColor or disposition==3 and db.friendlyColor or db.enemyColor
    f.health:SetMinMaxValues(0,10000); f.health:SetStatusBarColor(unpack(self.colors[colorKey]))
    if editor.reactionPreview then editor.reactionPreview:SetText(FS.L.M_NAMEPLATES_PREVIEW..({"Hostile","Neutral","Friendly"})[disposition]) end
    -- The Aura rules tab uses this space for the priority sample.
    editor.rankPreview:SetShown(self.editorGroup~=4)
    editor.targetPreview:SetShown(self.editorGroup~=4)
    editor.rankPreview:SetText("Rank"); FS.Eclipse:Value(editor.rankPreview,rankLabels[rank])
    FS.Eclipse:Toggle(editor.targetPreview,selected)
    self:PaintChrome(f,db,selected,palette)
    f:SetScale(math.min(db.scale*(selected and db.targetScale or 1),(editor.stage:GetWidth()-12)/(db.width+120),(editor.stage:GetHeight()-74)/(db.height+100)))
    FS.modules.UnitFrames:PaintCastTheme(f.cast,palette)
    f.cast:SetMinMaxValues(0,2); f.cast:SetValue(1.2); f.cast.label:SetText(FS.L.M_NAMEPLATES_FROSTBOLT); f.cast:SetStatusBarColor(unpack(self.colors[db.castColor] or accent)); f.cast:SetShown(db.showCast)
    f.cast.icon:SetTexture(H:SpellTexture(116,nil,135846)); f.cast.icon:SetShown(db.castIcon); f.cast.time:SetText(db.castTime and "1.2s" or "")
    self:PreviewSmart(f,db,disposition==1)
    self:AuraPreview(editor,db)
    f:Show()
    local regions={name=f.name,healthText=f.value,level=f.level,threat=f.threat,cast=f.cast,auras=f.auraAnchor}
    local shown={name=db.showName,healthText=db.showHealth,level=db.showLevel,threat=db.showThreat,cast=db.showCast,auras=db.debuffs}
    for key,handle in pairs(editor.handles) do
        handle:ClearAllPoints(); handle:SetAllPoints(regions[key]); handle:SetShown(shown[key]); handle:SetBackdropColor(accent[1],accent[2],accent[3],.04)
        local borderColor=key==self.selectedPart and palette.secondary or accent
        handle:SetBackdropBorderColor(borderColor[1],borderColor[2],borderColor[3],.72)
    end
    for key,b in pairs(editor.partButtons) do FS.Eclipse:Selected(b,key==self.selectedPart) end
    local p=db.positions[self.selectedPart or "name"]
    for _,axis in ipairs({"x","y"}) do if not editor[axis]:HasFocus() then editor[axis]:SetText(tostring(p[axis])) end end
    for _,cell in ipairs(editor.optionCells) do
        local option=cell.option
        if option then
            local value=db[option.key]
            if cell.input then if not cell.input:HasFocus() then cell.input:SetText(tostring(value)) end
            elseif option.values then cell:SetText(option.label); FS.Eclipse:Value(cell,value)
            else cell:SetText(option.label); FS.Eclipse:Toggle(cell,value==true) end
        end
    end
end
function N:EditorGroup(index)
    if not self.editor then return end
    self.editorGroup=index; local f=self.editor
    f.important:SetShown(index==5)
    f.smartHint:SetShown(index==5)
    for _,cell in ipairs(f.optionCells or {}) do cell:Hide() end
    f.optionCells={}
    f.groupCells=f.groupCells or {}
    local cells=f.groupCells[index]
    if not cells then
        cells={}; f.groupCells[index]=cells
        for i,option in ipairs(self.designGroups[index].options) do
            local x,y=16+(i-1)%2*472,-394-math.floor((i-1)/2)*36
            local cell=H:Button(f,"",x,y,452,function(_,mouse)
                if option.min then return end
                local value=FS.db.nameplates[option.key]
                if option.values then
                    local current=1; for j,choice in ipairs(option.values) do if value==choice then current=j; break end end
                    value=option.values[(current-1+(mouse=="RightButton" and -1 or 1))%#option.values+1]
                else value=not value end
                self:SetDesignOption(option,value)
            end)
            cell.option=option; cells[#cells+1]=cell; cell:RegisterForClicks("LeftButtonUp","RightButtonUp")
            H:SetHelp(cell,option.help)
            if option.min then
                H:Label(cell,option.label,8,-6,286)
                cell.input=FS.Tools:Edit(cell,338,0,72); cell.input:SetHeight(30)
                local function submit(input)
                    if not self:SetDesignOption(option,input:GetText()) then f.message:SetText(FS.L.M_NAMEPLATES_ENTER_A_VALUE_FROM..option.min.." to "..option.max..".") end
                    input:ClearFocus(); input:SetText(tostring(FS.db.nameplates[option.key]))
                end
                cell.input:SetScript("OnEnterPressed",submit)
                cell.input:SetScript("OnEditFocusLost",function(input) if input:GetText()~=tostring(FS.db.nameplates[option.key]) then submit(input) end end)
                cell.input:SetScript("OnEscapePressed",function(input) input:SetText(tostring(FS.db.nameplates[option.key])); input:ClearFocus() end)
                H:Button(cell,"-",306,0,28,function() self:SetDesignOption(option,math.max(option.min,FS.db.nameplates[option.key]-option.step)) end)
                H:Button(cell,"+",414,0,28,function() self:SetDesignOption(option,math.min(option.max,FS.db.nameplates[option.key]+option.step)) end)
            end
        end
    end
    for _,cell in ipairs(cells) do cell:Show(); f.optionCells[#f.optionCells+1]=cell end
    for i,button in ipairs(f.groupButtons or {}) do FS.Eclipse:Selected(button,i==index) end
    self:UpdatePreview()
end
function N:CreateDesigner()
    if self.editor then return self.editor end
    local f=CreateFrame("Frame","ForeverSuiteNameplateDesigner",UIParent,"BackdropTemplate"); self.editor=f; self.window=f; FS.Eclipse:Surface(f,"window")
    f:SetSize(960,650); f:SetPoint("CENTER"); f:SetScale(math.min(1,(UIParent:GetWidth()-32)/960,(UIParent:GetHeight()-32)/650)); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
    local glyph=FS.Eclipse:Icon(f,FS.Eclipse:ModuleIcon("Nameplates"),26); glyph:SetPoint("TOPLEFT",20,-14)
    local heading=H:Label(f,"Nameplate Designer",58,-14,650)
    heading.fsFace=FS.boldFont; FS:ApplyFont(heading,20); heading:SetHeight(26)
    H:Button(f,FS.L.M_NAMEPLATES_BACK_TO_SETTINGS,742,-12,198,function() f:Hide(); FS:ConfigureModule(self.name) end)
    H:Label(f,FS.L.M_NAMEPLATES_DRAG_THE_OUTLINED_PARTS_ENTER_NUMBERS,20,-55,918)
    f.stage=CreateFrame("Frame",nil,f,"BackdropTemplate"); FS.Eclipse:Surface(f.stage,"card"); f.stage:SetSize(696,260); f.stage:SetPoint("TOPLEFT",244,-84); f.stage:SetClipsChildren(true)
    H:Label(f.stage,FS.L.M_NAMEPLATES_EXAMPLE_TARGET_PREVIEW_FITS_THIS_PANEL,12,-10,660)
    f.reactionPreview=H:Button(f.stage,FS.L.M_NAMEPLATES_PREVIEW_HOSTILE,12,-222,204,function()
        f.previewDisposition=(f.previewDisposition or 1)%3+1;self:UpdatePreview()
    end)
    H:SetHelp(f.reactionPreview,FS.L.M_NAMEPLATES_CYCLE_HOSTILE_NEUTRAL_AND_FRIENDLY_EXAMPLES)
    f.rankPreview=H:Button(f.stage,"Rank",226,-222,220,function()
        f.previewRank=(f.previewRank or 1)%#rankPreviews+1; self:UpdatePreview()
    end)
    H:SetHelp(f.rankPreview,"Cycle through elite, rare, rare elite, boss and normal enemies in this preview.")
    f.targetPreview=H:Button(f.stage,"Current target",456,-222,228,function()
        f.previewOther=not f.previewOther; self:UpdatePreview()
    end)
    H:SetHelp(f.targetPreview,"Compare the selected and unselected states without changing the saved design.")
    f.preview=self:CreateCanvas(f.stage); f.preview:SetPoint("CENTER",f.stage,"CENTER",0,0); f.preview.cast:SetScript("OnUpdate",nil)
    self:CreateAuras(f.preview)
    f.partButtons={}; f.handles={}; self.selectedPart="name"
    for i,entry in ipairs(self.parts) do
        local key,label=entry[1],entry[2]
        f.partButtons[key]=H:Button(f,label,16,-84-(i-1)*31,208,function() self.selectedPart=key; self:UpdatePreview() end)
        local handle=CreateFrame("Frame",nil,f.preview,"BackdropTemplate"); handle:SetBackdrop({bgFile=H.texture,edgeFile=H.texture,edgeSize=1}); handle:SetFrameLevel(f.preview:GetFrameLevel()+20); handle:EnableMouse(true); handle:RegisterForDrag("LeftButton"); f.handles[key]=handle
        handle:SetScript("OnMouseDown",function() self.selectedPart=key; self:UpdatePreview() end)
        handle:SetScript("OnDragStart",function(h)
            if InCombatLockdown() or not GetCursorPosition then return end
            local x,y=GetCursorPosition(); if not FS.Tools:Number(x) or not FS.Tools:Number(y) then return end
            self.selectedPart=key; local p=FS.db.nameplates.positions[key]
            h.drag={x=x,y=y,px=p.x,py=p.y,scale=f.preview:GetEffectiveScale()}; self.dragPart=h; self:UpdatePreview()
        end)
        handle:SetScript("OnUpdate",function(h)
            local drag=h.drag; if not drag then return end
            if InCombatLockdown() then self:StopPartDrag(); return end
            local x,y=GetCursorPosition()
            if FS.Tools:Number(x) and FS.Tools:Number(y) and drag.scale>0 then self:MovePart(key,drag.px+(x-drag.x)/drag.scale,drag.py+(y-drag.y)/drag.scale) end
        end)
        handle:SetScript("OnDragStop",function() self:StopPartDrag(); self:UpdatePreview() end)
    end
    H:Label(f,FS.L.M_NAMEPLATES_POSITION_X,16,-280,98); H:Label(f,FS.L.M_NAMEPLATES_POSITION_Y,126,-280,98)
    for i,axis in ipairs({"x","y"}) do
        local input=FS.Tools:Edit(f,16+(i-1)*110,-300,98); f[axis]=input
        local function submit(b)
            local value=tonumber(b:GetText()); local p=FS.db.nameplates.positions[self.selectedPart]
            if not FS.Tools:Number(value) or value<-300 or value>300 or not self:MovePart(self.selectedPart,axis=="x" and value or p.x,axis=="y" and value or p.y) then f.message:SetText(FS.L.M_NAMEPLATES_POSITIONS_MUST_BE_BETWEEN_300_AND) end
            b:ClearFocus(); b:SetText(tostring(p[axis]))
        end
        input:SetScript("OnEnterPressed",submit); input:SetScript("OnEditFocusLost",function(b) if b:GetText()~=tostring(FS.db.nameplates.positions[self.selectedPart][axis]) then submit(b) end end)
        input:SetScript("OnEscapePressed",function(b) b:SetText(tostring(FS.db.nameplates.positions[self.selectedPart][axis])); b:ClearFocus() end)
    end
    f.important=H:Button(f,"Edit important spell IDs",488,-466,452,function()
        if not InCombatLockdown() then FS.modules.Workbench:Choose("Important casts") end
    end)
    f.smartHint=H:Label(f,"Hostile previews show aggro, execute range and an interruptible cast. Switch to Neutral to preview fading.",16,-514,914)
    f.groupButtons={}; for i,group in ipairs(self.designGroups) do f.groupButtons[i]=H:Button(f,group.name,16+(i-1)*129,-352,121,function() self:EditorGroup(i) end) end
    H:Button(f,FS.L.M_NAMEPLATES_RESET_SELECTED_POSITION,662,-352,278,function() local p=self.designDefaults.positions[self.selectedPart]; self:MovePart(self.selectedPart,p.x,p.y) end)
    f.message=H:Label(f,FS.L.M_NAMEPLATES_SAVED_AUTOMATICALLY_VISIBILITY_AND_V_STAY,16,-582,920)
    local presets={"Normal","Compact","Large","Minimal"}
    for i,name in ipairs(presets) do H:Button(f,name,16+(i-1)*138,-610,128,function() self:ApplyPreset(name) end) end
    H:Button(f,FS.L.M_NAMEPLATES_SAVE_CURRENT_PROFILE,584,-610,216,function() local P=FS.modules.Profiles; if P:Save(FS.db.profiles.current) then f.message:SetText(FS.L.M_NAMEPLATES_CURRENT_PROFILE_UPDATED) end end)
    f.close=H:Button(f,FS.L.M_NAMEPLATES_CLOSE,812,-610,128,function() f:Hide() end)
    f:SetScript("OnHide",function() self:StopPartDrag(); GameTooltip:Hide() end)
    UISpecialFrames[#UISpecialFrames+1]=f:GetName(); f:Hide(); self:EditorGroup(1); return f
end
function N:ShowWindow(inCenter)
    if InCombatLockdown() then FS:Print(FS.L.M_NAMEPLATES_LEAVE_COMBAT_TO_OPEN_THE_NAMEPLATE); return end
    self:NormalizeSettings()
    local f=self:CreateDesigner()
    if FS:UseToolPage(f,inCenter) then
        if not FS:ShowToolPage(f,"Nameplate Designer") then return end
    else
        FS:CloseOtherWindows(f); f:Show()
    end
    f.close:SetText(f.fsEmbeddedInConfig and FS.Text.back or FS.L.M_NAMEPLATES_CLOSE)
    self:UpdatePreview()
end
function N:CreateSettings(host)
    local f=CreateFrame("Frame",nil,host,"BackdropTemplate"); H:Skin(f); self.settings=f
    f:SetSize(892,420); f:SetPoint("TOPLEFT",24,FS.settingsTop); f:SetFrameLevel(host:GetFrameLevel()+30); f:EnableMouse(true)
    f.back=H:Button(f,FS.L.M_NAMEPLATES_BACK_TO_CONTROL_CENTER,20,-12,220,function() FS:ClearEmbedded(true) end); H:Label(f,FS.L.M_NAMEPLATES_NAMEPLATE_SETTINGS,260,-20,590)
    H:Label(f,FS.L.M_NAMEPLATES_DESIGN_YOUR_PLATES_WITH_A_LIVE,20,-70,850)
    f.size=H:Button(f,"",20,-110,400,function() local db=FS.db.nameplates; db.scale=db.scale>=1.4 and .6 or math.floor((db.scale+.1)*10+.5)/10; self:SettingsChanged() end)
    for i,entry in ipairs({{"enemies","Enemies"},{"friendlyPlayers",FS.L.M_NAMEPLATES_FRIENDLY_PLAYERS},{"friendlyNPCs",FS.L.M_NAMEPLATES_FRIENDLY_NPCS}}) do
        local key=entry[1]; f[key]=H:Button(f,"",i==1 and 450 or i==2 and 20 or 450,i==1 and -110 or -160,400,function() FS.db.nameplates[key]=not FS.db.nameplates[key]; self:SettingsChanged() end)
    end
    f.enabled=H:Button(f,"FS2 nameplates",20,-210,400,function()
        if not FS.Beginner:Allowed() then return end
        if FS:SetModuleEnabled(self.name,not FS:IsModuleEnabled(self.name))~=false then FS.modules.Profiles:PersistCurrent() end
    end)
    f.provider=H:Button(f,"Choose nameplate addon",450,-210,400,function() FS.Compatibility:Show("nameplates") end)
    f.status=H:Label(f,"",20,-254,830); f.status:SetHeight(62)
    f.designer=H:Button(f,FS.L.M_NAMEPLATES_OPEN_NAMEPLATE_DESIGNER,20,-330,830,function() self:ShowWindow() end)
    H:Label(f,FS.L.M_NAMEPLATES_DESIGNS_ARE_INCLUDED_IN_PROFILES_NAMEPLATES,20,-380,850)
    self:RefreshSettings(); f:Hide(); return f
end
function N:RefreshSettings()
    local f=self.settings
    if f and f.size then
        local db=FS.db.nameplates
        f.size:SetText((FS.L.M_NAMEPLATES_SIZE:gsub("[:%s]+$",""))); FS.Eclipse:Value(f.size,math.floor(db.scale*100+.5).."%")
        for _,entry in ipairs({{"enemies","Enemies"},{"friendlyPlayers",FS.L.M_NAMEPLATES_FRIENDLY_PLAYERS},{"friendlyNPCs",FS.L.M_NAMEPLATES_FRIENDLY_NPCS}}) do
            local control=f[entry[1]]
            control:SetText(entry[2]); FS.Eclipse:Toggle(control,db[entry[1]]==true)
        end
        FS.Eclipse:Toggle(f.enabled,FS:IsModuleEnabled(self.name))
        f.status:SetText(self.appearancePending and FS.L.M_NAMEPLATES_APPEARANCE_CHANGES_APPLY_WHEN_COMBAT_ENDS or FS.Compatibility:NameplateStatus())
    end
    self:UpdatePreview()
end
