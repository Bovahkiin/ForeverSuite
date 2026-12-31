local _,FS=...
local C,B,H,T=FS.modules.Character,FS.modules.Bags,FS.HUD,FS.Tools

-- The bank picker is shared code. Its owner, filters and callbacks are local
-- to the editor so switching windows cannot change a bank tab by accident.
local function createEditor()
    local cover=CreateFrame("Frame",nil,C.root,"BackdropTemplate")
    cover:SetAllPoints(C.root); cover:SetFrameLevel(C.root:GetFrameLevel()+70); cover:EnableMouse(true)
    cover:SetBackdrop({bgFile=H.texture}); cover:SetBackdropColor(.01,.01,.03,.77)
    local f=CreateFrame("Frame",nil,cover,"BackdropTemplate")
    f:SetPoint("CENTER"); f:SetSize(566,432); B:StorageSkin(f,"panel")
    f.cover=cover
    f.picker={TabIconID=FS.GuildBank.TabIconID,HideTabIcons=FS.GuildBank.HideTabIcons}
    f.heading=H:Label(f,"Equipment set",20,-16,500); FS:ApplyFont(f.heading,16)
    f.icon=f:CreateTexture(nil,"ARTWORK"); f.icon:SetPoint("TOPLEFT",21,-45); f.icon:SetSize(32,32)
    f.input=T:Edit(f,64,-46,480); f.input:SetMaxLetters(31)
    f.input:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    f.body=CreateFrame("Frame",nil,f); f.body:SetSize(524,264); f.body:SetPoint("TOPLEFT",21,-88)
    f.status=H:Label(f,"",21,-356,524); FS:ApplyFont(f.status,12)
    f.cancel=H:Button(f,"Cancel",21,-389,116,function() C:CloseSetEditor() end)
    f.update=H:Button(f,"Update gear",145,-389,172,function() C:ChooseSetSlots() end)
    f.save=H:Button(f,"Save name and icon",325,-389,220,function() C:SaveSetEditor() end)
    f.slots=CreateFrame("Frame",nil,f.body); f.slots:SetAllPoints(f.body); f.buttons={}
    for slot=1,19 do
        local x,y=(slot-1)%3,math.floor((slot-1)/3)
        local b=H:Button(f.slots,"",x*176,-y*37,172,function()
            local button=f.buttons[slot]
            button.include=not button.include
            B:StorageHighlight(button,button.include)
            button:SetText((button.include and "+ " or "– ")..C.slotLabels[slot])
        end)
        B:StorageSkin(b,"button"); f.buttons[slot]=b
    end
    f.close=FS.Eclipse:Close(f,function() C:CloseSetEditor() end)
    cover:Hide()
    return f
end

function C:CloseSetEditor()
    local f=self.setEditor
    if not f or not f.id then return end
    f.picker:HideTabIcons(); f.input:ClearFocus(); f.cover:Hide()
    f.picker.rows=nil; f.id=nil; f.replacing=nil
end

local function valid(f)
    if not f or not f.id or not C:IsOpen() or not C:CanOpen() or C.sideMode~=2 or C.page~=1 then return false end
    local name,icon=T:Call(C_EquipmentSet and C_EquipmentSet.GetEquipmentSetInfo,f.id)
    if name~=f.name or icon~=f.original or f.id~=C.selectedSet then
        C:CloseSetEditor(); C:RefreshCharacter()
        C.sideHeading:SetText("Set changed. Select it again.")
        return false
    end
    return true
end

function C:ShowSetEditor()
    local api=C_EquipmentSet
    if not self:CanOpen() or not self.selectedSet or not api then return end
    local name,icon=T:Call(api.GetEquipmentSetInfo,self.selectedSet)
    if not name or name~=self.selectedSetName then self:RefreshCharacter(); return end
    local f=self.setEditor or createEditor(); self.setEditor=f
    self.confirmAction=nil; self.setName:ClearFocus()
    f.id=self.selectedSet; f.name=name; f.original=icon; f.chosen=icon
    f.input:SetText(name); f.icon:SetTexture(icon); f.cover:Show()
    f.slots:Hide(); f.replacing=nil
    f.status:SetText("Set details and equipped items are saved separately.")
    f.heading:SetText("Equipment set")
    f.input:Show(); f.icon:Show()
    f.update:SetShown(api.SaveEquipmentSet and api.GetIgnoredSlots and api.ClearIgnoredSlotsForSave and api.IgnoreSlotForSave and true or false)
    f.save:SetText("Save name and icon"); f.save:SetEnabled(api.ModifyEquipmentSet~=nil)
    f.picker.rows=self:EquipmentSets()
    FS.GuildBank.ShowTabIcons(f.picker,f.body,icon,function(id)
        f.chosen=id; f.icon:SetTexture(id)
    end)
end

function C:ChooseSetSlots()
    local f=self.setEditor
    if not valid(f) then return end
    local ignored=T:Call(C_EquipmentSet.GetIgnoredSlots,f.id)
    if type(ignored)~="table" then f.status:SetText("Could not read the slots saved with this set."); return end
    f.picker:HideTabIcons(); f.input:ClearFocus(); f.input:Hide(); f.icon:Hide(); f.update:Hide()
    f.heading:SetText("Replace gear in "..f.name.."?")
    f.status:SetText("Selected slots (+) will use your current equipment. Other slots will be ignored.")
    f.save:SetText("Confirm replacement"); f.save:SetEnabled(true)
    for slot,b in ipairs(f.buttons) do
        b.include=not ignored[slot]
        b:SetText((b.include and "+ " or "– ")..self.slotLabels[slot]); B:StorageHighlight(b,b.include)
    end
    f.replacing=true; f.slots:Show()
end

local function replaceGear(f,api)
    local any=false
    for _,button in ipairs(f.buttons) do if button.include then any=true; break end end
    if not any then return false end
    local ok,result=pcall(function()
        api.ClearIgnoredSlotsForSave()
        for slot,button in ipairs(f.buttons) do if not button.include then api.IgnoreSlotForSave(slot) end end
        return api.SaveEquipmentSet(f.id)
    end)
    -- Ignore flags are shared client state, never leave them set on an error.
    T:Call(api.ClearIgnoredSlotsForSave)
    return ok and result~=false
end

function C:SaveSetEditor()
    local f,api=self.setEditor,C_EquipmentSet
    if not valid(f) then return end
    if f.replacing then
        if not replaceGear(f,api) then f.status:SetText("Select at least one slot and try again."); return end
    else
        local name=f.input:GetText():match("^%s*(.-)%s*$")
        if name=="" or not f.chosen then f.status:SetText("Choose a name and an icon first."); return end
        for _,entry in ipairs(self:EquipmentSets()) do
            if entry.id~=f.id and entry.name:lower()==name:lower() then f.status:SetText("This name is already in use."); return end
        end
        local ok,result=pcall(api.ModifyEquipmentSet,f.id,name,f.chosen)
        if not ok or result==false then f.status:SetText("Unable to update this set."); return end
        self.selectedSet=f.id; self.selectedSetName=name
    end
    self:CloseSetEditor(); self:RefreshCharacter()
end
