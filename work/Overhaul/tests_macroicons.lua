local P=FS.GamePanels
local g=FS.GuildBank
local question=134400
local selected,texture,body=question,135988,"#showtooltip\n/cast Blink"
local lastName,lastIcon,writes,releases=nil,nil,0,0
GetNumMacros=function() return 1,0 end
GetMacroInfo=function(id) assert(id==1);return "Teleport",texture,body end
C_Macro={GetSelectedMacroIcon=function(id) assert(id==1);return selected end}
CreateMacro=function() error("Unexpected create") end
DeleteMacro=function() error("Unexpected delete") end
EditMacro=function(id,name,icon,newBody)
    assert(id==1)
    lastName,lastIcon=name,icon
    if icon then selected=icon end
    texture=selected==question and 136116 or selected
    body=newBody; writes=writes+1
    return id
end
GetFileIDFromPath=function(path) if path=="Interface\\Icons\\Spell_Arcane_Blink" then return 135988 end end
assert(g:MacroTexture("Interface/Icons/Spell_Arcane_Blink")==135988)
assert(not g:MacroTexture("Interface\\AddOns\\ForeverSuiteBeta\\Assets\\Eclipse\\Icons\\Moon.png"))
assert(not g:MacroTexture("Interface\\Icons\\..\\a"))
assert(g:MacroTexture("INV_Misc_QuestionMark")==question)
IconDataProviderMixin={}
IconDataProviderExtraType={None=0,Spellbook=1}
CreateAndInitFromMixin=function(mixin,kind)
    assert(mixin==IconDataProviderMixin and kind==1)
    return {
        GetNumIcons=function() return 74 end,
        GetIconByIndex=function(_,i)
            if i==1 then return question end
            if i==2 then return "Interface\\Icons\\Spell_Arcane_Blink" end
            if i==3 then return "Interface\\Icons\\INV_Sword_04" end
            if i==4 then return "135988" end
            if i==5 then return "Interface\\AddOns\\ForeverSuiteBeta\\Assets\\Eclipse\\Icons\\Moon.png" end
            return 500000+i
        end,
        Release=function() releases=releases+1 end,
    }
end
local v=P.views.Macros
assert(P:Show("Macros"))
local e=v.macros
local function input(box,value)
    box:SetText(value)
    box:GetScript("OnTextChanged")(box,true)
end
local function save()
    Click(e.save); assert(e.confirm=="save");Click(e.save)
    assert(not e.error and not e.confirm)
end
assert(e.draft.icon==question and e.preview:GetTexture()==texture and e.buttons[1].image:GetTexture()==texture)
Click(e.icon)
local f=e.picker.tabIcons
assert(releases==1 and #f.icons==72 and f.selected==question and f.cells[1].fsStorageSelected)
assert(f.icons[1]==question and f.icons[2]==135988 and f.icons[3]=="Interface\\Icons\\INV_Sword_04")
input(f.search,"#500074");assert(#f.matches==1 and f.cells[1].iconID==500074)
Click(f.locate);assert(f.page==1)
input(f.search,"sword");assert(#f.matches==1)
Click(f.cells[1]);assert(e.preview:GetTexture()=="Interface\\Icons\\INV_Sword_04" and not f.icons and writes==0)
save();assert(lastIcon=="INV_Sword_04" and not lastName and writes==1)
Click(e.icon);Click(f.cells[1]);save()
assert(lastIcon==question and e.draft.icon==question and e.preview:GetTexture()==136116)
input(e.body,"#showtooltip\n/cast Frostbolt")
texture=135846
v:Render()
assert(e.preview:GetTexture()==texture and e.draft.icon==question)
save();assert(not lastName and not lastIcon and selected==question and writes==3)
Click(e.icon);Click(f.cells[2]);save()
assert(lastIcon==135988 and selected==135988 and writes==4)
local realEdit=EditMacro
EditMacro=function(id) return id end
Click(e.icon);Click(f.cells[1]);Click(e.save);Click(e.save)
assert(e.error and e.draft.original.id==1 and not e.save:IsEnabled() and e.draft.icon==135988)
EditMacro=realEdit
IconDataProviderMixin=nil
C_Macro=nil
GetLooseMacroIcons=function(t) t[1]=111 end
GetMacroIcons=function(t) t[1]=222 end
GetLooseMacroItemIcons=function(t) t[1]=333 end
GetMacroItemIcons=function(t) t[1]="444" end
Click(e.icon)
assert(#f.icons==6 and f.icons[1]==question and f.icons[2]==111 and f.icons[3]==222 and f.icons[4]==333 and f.icons[5]==444)
Click(f.cells[5]);save();assert(selected==444 and e.buttons[1].image:GetTexture()==444)
input(e.body,"/wave");save();assert(not lastIcon and not lastName and selected==444)
v:Close(); assert(not f.icons and not e.popup:IsShown())
print("PASS: native Spellbook provider, selected vs automatic texture, paths, dynamic spell changes, body-only edits, fallback lists and release")
