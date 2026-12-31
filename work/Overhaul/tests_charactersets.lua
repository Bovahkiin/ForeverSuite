local C=FS.modules.Character
local name,icon,drag="Raid",134400
local saves,renames,ignored,committed=0,0,{},nil
C_EquipmentSet={
    GetEquipmentSetIDs=function() return {23,24} end,
    GetEquipmentSetInfo=function(id)
        if id==23 then return name,icon,23,true else return "Quest",123,24,false end
    end,
    PickupEquipmentSet=function(id) drag=id end,
    ModifyEquipmentSet=function(id,newName,newIcon)
        assert(id==23)
        renames=renames+1; name=newName; icon=newIcon
    end,
    GetIgnoredSlots=function(id) assert(id==23); return {[4]=true,[19]=true} end,
    ClearIgnoredSlotsForSave=function() ignored={} end,
    IgnoreSlotForSave=function(slot) ignored[slot]=true end,
    SaveEquipmentSet=function(id) assert(id==23); committed=ignored; saves=saves+1 end,
}
C:ShowWindow(1)
C.sideTabs[2]:Click(); C.rows[1]:Click()
C.rows[1].scripts.OnDragStart(C.rows[1]); assert(drag==23)
C.editSet:Click()
local f=C.setEditor
assert(f.cover:IsShown() and f.picker.tabIcons.icons and not f.slots:IsShown())
f.input:SetText("Quest"); f.save:Click(); assert(f.id and renames==0)
f.input:SetText("New raid")
local pick=f.picker.tabIcons.cells[2]
local pickedID=pick.iconID; assert(pickedID and pickedID~=icon)
pick:Click(); f.save:Click()
assert(name=="New raid" and icon==pickedID and not f.id and renames==1 and saves==0)
assert(not f.cover:IsShown() and not f.picker.tabIcons.icons and C.equip:GetAttribute("equipmentset")==name)
C.editSet:Click(); f.update:Click()
assert(f.slots:IsShown() and f.replacing and saves==0 and not f.buttons[19].include)
f.buttons[4]:Click(); f.buttons[13]:Click(); f.save:Click()
assert(saves==1 and not committed[4] and committed[13] and committed[19] and not next(ignored))
C.editSet:Click(); f.update:Click(); name="Changed elsewhere"; f.save:Click()
assert(saves==1 and not f.id and not C.selectedSet)
C.rows[1]:Click(); C.editSet:Click(); f.update:Click(); C_EquipmentSet.SaveEquipmentSet=function() error("simulate failed save") end
f.save:Click(); assert(not next(ignored) and f.id)
f.cancel:Click(); assert(not f.id and not f.cover:IsShown())
C.editSet:Click(); C:ShowWindow(5); assert(not f.id and not f.picker.tabIcons.icons)
C:ShowWindow(1); C.editSet:Click(); C.root:Hide(); assert(not f.id and not f.cover:IsShown())
print("PASS: gear set names, icons, drag, explicit replacement, ignored slots, stale set and cleanup")
