local _,FS=...
local P,T,B,H=FS.GamePanels,FS.Tools,FS.modules.Bags,FS.HUD
local pages={{key="account",title="Account macros",icon="Grid"},{key="character",title="Character macros",icon="Character"}}
local function limits()
    local c=_G.Constants and _G.Constants.MacroConsts or {}
    return c.MAX_ACCOUNT_MACROS or _G.MAX_ACCOUNT_MACROS or 120,
        c.MAX_CHARACTER_MACROS or _G.MAX_CHARACTER_MACROS or 18,
        c.MAX_MACRO_LENGTH or _G.MAX_MACRO_LENGTH or 255
end
local function read(id)
    local name,icon,body=T:Call(_G.GetMacroInfo,id)
    if type(name)~="string" or type(body)~="string" then return end
    -- GetMacroInfo may resolve an automatic '?' into a spell or item. Compare
    -- the saved choice, not a transient texture that changes with the target.
    local shown=FS.GuildBank:MacroTexture(icon)
    local selected=FS.GuildBank:MacroTexture(T:Call(_G.C_Macro and _G.C_Macro.GetSelectedMacroIcon,id))
    return {id=id,name=name,icon=selected or shown or 134400,texture=shown or selected or 134400,explicit=selected~=nil,body=body}
end
local function same(a,b)
    return a and b and a.name==b.name and a.body==b.body and a.icon==b.icon
end
local function current(e)
    local s=e.draft
    return not s.original or same(s.original,read(s.original.id))
end
local function changed(e)
    local s=e.draft
    local old=s.original
    return not old or old.name~=s.name or old.body~=s.body or old.icon~=s.icon
end
local function hideIcons(e)
    if e.picker then e.picker:HideTabIcons() end
    e.popup:Hide()
end
local function renderButtons(e)
    local s=e.draft
    local old=s.original
    local dirty=changed(e)
    local len=#s.body
    local nameLength=T:Call(_G.strlenutf8,s.name) or #s.name:gsub("[\128-\191]","")
    local issue
    if not s.name:find("%S") then issue="Enter a macro name."
    elseif nameLength>16 then issue="Use a name of 16 characters or fewer."
    elseif len>e.maxLength then issue="Shorten the macro before saving."
    elseif not old and e.total>=e.max then issue="There are no free slots." end
    e.preview:SetTexture(old and old.icon==s.icon and old.texture or s.icon)
    e.count:SetText(len.." / "..e.maxLength.." bytes")
    e.save:SetText(e.confirm=="save" and "Confirm" or old and "Save" or "Create")
    e.remove:SetText(e.confirm=="delete" and "Confirm delete" or "Delete")
    e.cancel:SetText(e.confirm and "Cancel" or "Revert")
    e.save:SetEnabled(not issue and dirty and e.confirm~="delete")
    e.remove:SetEnabled(old~=nil and not dirty and e.confirm~="save")
    e.new:SetEnabled(not e.confirm and e.total<e.max and (not dirty or not old and s.body=="" and s.name==""))
    e.note:SetText(e.error or (e.confirm=="delete" and ("Delete "..old.name.." permanently?"))
        or (e.confirm=="save" and (old and "Confirm changes to "..old.name.."." or "Confirm this new macro."))
        or issue or (dirty and "Unsaved draft. Save or revert before choosing another macro.") or "Drag an icon to an action bar.")
end
local function edit(e,row)
    hideIcons(e)
    e.draft={original=row,name=row and row.name or "",body=row and row.body or "",icon=row and row.icon or 134400}
    e.drafts[e.scope]=e.draft
    e.error=nil; e.confirm=nil
end
local function showDraft(e)
    e.setting=true
    e.name:SetText(e.draft.name); e.body:SetText(e.draft.body)
    e.setting=nil
    e.name:ClearFocus(); e.body:ClearFocus()
    T:SyncTextScroll(e.scroll,0,e.body)
    renderButtons(e)
end
local function draw(e)
    local result={}
    local query=e.search:GetText():lower()
    e.placeholder:SetShown(query=="")
    for _,row in ipairs(e.rows) do
        if query=="" or row.name:lower():find(query,1,true) then result[#result+1]=row end
    end
    local n=math.max(1,math.ceil(#result/42))
    e.page=math.min(math.max(e.page,1),n)
    e.previous:SetEnabled(e.page>1); e.next:SetEnabled(e.page<n)
    e.counter:SetText(e.page.." / "..n)
    local old=e.draft.original
    for i,b in ipairs(e.buttons) do
        local row=result[(e.page-1)*42+i]
        b.macro=row; b:SetShown(row~=nil)
        if row then
            b.image:SetTexture(row.texture)
            B:StorageHighlight(b,old and old.id==row.id or false)
            H:SetHelp(b,row.name)
        end
    end
    e.empty:SetShown(#result==0)
end
local function selectMacro(b)
    local e=b.owner
    if not b.macro or InCombatLockdown() then return end
    if changed(e) and (e.draft.original or e.draft.name~="" or e.draft.body~="") then
        e.error="Save or revert your draft first."; renderButtons(e); return
    end
    edit(e,b.macro); showDraft(e); draw(e)
end
local function pickup(b)
    local row=b.macro
    if row and not InCombatLockdown() and same(row,read(row.id)) then T:Call(_G.PickupMacro,row.id) end
end
local function commit(e,kind)
    if InCombatLockdown() or not e.view:IsShown() then return end
    local s=e.draft
    local old=s.original
    if kind=="delete" and (not old or changed(e)) then return end
    if e.confirm~=kind then
        e.error=nil; e.confirm=kind; renderButtons(e); return
    end
    e.confirm=nil
    -- Macro indices can move after a rename, deletion, or another addon's
    -- update. Never apply a confirmation to a different macro in that slot.
    if not current(e) then e.error="This slot has changed. Revert to load it again."; renderButtons(e); return end
    local ok,id,iconMismatch
    if kind=="delete" then
        ok=pcall(_G.DeleteMacro,old.id)
        ok=ok and not same(old,read(old.id))
    else
        local name=s.name:match("^%s*(.-)%s*$")
        local icon=s.icon
        if type(icon)=="string" then icon=icon:match("([^\\]+)$") end
        if old then
            if old.icon==s.icon then icon=nil end
            local rename
            if old.name~=name then rename=name end
            ok,id=pcall(_G.EditMacro,old.id,rename,icon,s.body)
        else
            ok,id=pcall(_G.CreateMacro,name,icon,s.body,e.scope=="character")
        end
        local result=ok and T:Number(id) and read(id)
        ok=result and result.name==name and result.body==s.body
        iconMismatch=ok and icon and result.explicit and result.icon~=s.icon
    end
    if not ok then e.error="WoW could not confirm the change. Review the macro list."; renderButtons(e); return end
    e.drafts[e.scope]=nil; e.draft=nil; e.target=id
    e.search:SetText(""); e.view:Render()
    if iconMismatch then
        e.error="WoW saved a different icon. Check the selection before editing again."
        renderButtons(e)
    end
end
local function build(v,f)
    local e={view=v,buttons={},drafts={},page=1}
    v.macros=e
    e.search=T:Edit(f,14,-14,220); T:SearchField(e.search)
    e.placeholder=P:Label(e.search,"Search macros",38,7,166,13,14)
    e.search:SetScript("OnTextChanged",function() if e.draft then e.page=1; draw(e) end end)
    e.search:SetScript("OnEnterPressed",function(b) b:ClearFocus() end)
    e.new=P:Button(f,"New",242,14,80,function()
        edit(e); showDraft(e); draw(e); e.name:SetFocus()
    end)
    for i=1,42 do
        local b=CreateFrame("Button",nil,f,"BackdropTemplate")
        e.buttons[i]=b; b.owner=e
        b:SetSize(46,46); b:SetPoint("TOPLEFT",14+(i-1)%6*52,-56-math.floor((i-1)/6)*52)
        B:StorageSkin(b,"slot")
        b.image=b:CreateTexture(nil,"ARTWORK"); b.image:SetPoint("CENTER"); b.image:SetSize(40,40)
        b.image:SetTexCoord(.07,.93,.07,.93)
        b:RegisterForDrag("LeftButton"); b:SetScript("OnDragStart",pickup); b:SetScript("OnClick",selectMacro)
    end
    e.empty=P:Label(f,"No macros in this view",20,197,288,14,16,true); e.empty:SetJustifyH("CENTER")
    e.previous=P:Button(f,"Previous",14,425,102,function() e.page=e.page-1; draw(e) end)
    e.next=P:Button(f,"Next",220,425,102,function() e.page=e.page+1; draw(e) end)
    e.counter=P:Label(f,"",123,432,90,13,15); e.counter:SetJustifyH("CENTER")
    e.preview=f:CreateTexture(nil,"ARTWORK"); e.preview:SetPoint("TOPLEFT",340,-14); e.preview:SetSize(50,50)
    P:Label(f,"Macro name",404,11,220,12,14,true)
    e.name=T:Edit(f,404,-33,293)
    e.icon=P:Button(f,"Choose icon",705,33,159,function()
        if InCombatLockdown() then return end
        local g=FS.GuildBank
        e.picker=e.picker or {HideTabIcons=g.HideTabIcons}
        e.popup:Show()
        g.ShowMacroIcons(e.picker,e.slot,e.draft.icon,function(id)
            hideIcons(e); e.draft.icon=id; e.confirm=nil; e.error=nil; renderButtons(e)
        end)
    end)
    H:SetHelp(e.icon,"Choose a WoW spell or item icon. Select the question mark to let WoW choose automatically.")
    P:Label(f,"Commands",340,80,224,14,15,true)
    e.count=P:Label(f,"",626,80,238,13,15); e.count:SetJustifyH("RIGHT")
    local box=CreateFrame("Frame",nil,f); box:SetPoint("TOPLEFT",340,-106); box:SetSize(524,258)
    local scroll=T:ScrollFrame(box); e.scroll=scroll
    scroll:SetPoint("TOPLEFT",8,-8); scroll:SetSize(490,242)
    local body=CreateFrame("EditBox",nil,scroll); e.body=body
    body:SetAutoFocus(false); body:SetMultiLine(true); body:SetSize(490,242); FS:ApplyFont(body,14,"")
    scroll:SetScrollChild(body)
    body:SetScript("OnEscapePressed",function(b) b:ClearFocus() end)
    body:SetScript("OnCursorChanged",function(b,x,y,w,h)
        local pos=scroll:GetVerticalScroll()
        if -y<pos then pos=-y elseif -y+h>pos+242 then pos=-y+h-242 end
        T:SyncTextScroll(scroll,pos,b)
    end)
    body:SetScript("OnSizeChanged",function() T:SyncTextScroll(scroll,nil,body) end)
    local function input()
        if e.setting or not e.draft then return end
        e.draft.name=e.name:GetText(); e.draft.body=e.body:GetText()
        e.error=nil; e.confirm=nil; renderButtons(e)
    end
    body:SetScript("OnTextChanged",input); e.name:SetScript("OnTextChanged",input)
    e.name:SetScript("OnEnterPressed",function() e.name:ClearFocus(); body:SetFocus() end)
    e.note=P:Label(f,"",340,376,524,13,15); e.note:SetHeight(38); e.note:SetWordWrap(true)
    e.remove=P:Button(f,"Delete",340,425,154,function() commit(e,"delete") end)
    e.cancel=P:Button(f,"Revert",522,425,158,function()
        if e.confirm then e.confirm=nil; renderButtons(e); return end
        e.target=e.draft.original and e.draft.original.id; e.drafts[e.scope]=nil; e.draft=nil; v:Render()
    end)
    e.save=P:Button(f,"Save",690,425,174,function() commit(e,"save") end)
    e.popup=CreateFrame("Frame",nil,f,"BackdropTemplate"); B:StorageSkin(e.popup,"panel")
    e.popup:SetFrameLevel(f:GetFrameLevel()+30); e.popup:SetSize(554,330)
    e.popup:SetPoint("CENTER"); e.popup:EnableMouse(true); e.popup:Hide()
    e.slot=CreateFrame("Frame",nil,e.popup); e.slot:SetPoint("TOPLEFT",15,-48); e.slot:SetSize(524,266)
    P:Label(e.popup,"Choose a macro icon",16,13,410,16,19,true)
    FS.Eclipse:Close(e.popup,function() hideIcons(e) end)
    return e
end
local function render(v,f,page)
    local e=v.macros or build(v,f)
    local account,character,maxLength=limits()
    local n,m=T:Call(_G.GetNumMacros)
    local personal=page.key=="character"
    local total=personal and m or n
    local base=personal and account or 0
    e.max=personal and character or account; e.maxLength=maxLength
    e.total=T:Number(total) and math.min(total,e.max) or 0
    local changedScope=e.scope~=page.key
    if changedScope then
        hideIcons(e); e.error=nil; e.confirm=nil; e.scope=page.key; e.draft=nil
        e.search:SetText(""); e.page=1
    end
    e.rows={}
    for i=1,e.total do
        local entry=read(i+base)
        if entry then e.rows[#e.rows+1]=entry end
    end
    if not e.draft then
        local draft=e.drafts[e.scope]
        if draft and (not draft.original or draft.original.name~=draft.name or draft.original.body~=draft.body or draft.original.icon~=draft.icon) then
            e.draft=draft
        else
            local target=e.target and read(e.target)
            edit(e,target or e.rows[1])
            if target then e.page=math.ceil((target.id-base)/42) end
        end
        e.target=nil; showDraft(e)
    elseif not changed(e) and not current(e) then
        edit(e,e.rows[1]); showDraft(e)
    elseif e.draft.original then
        local original=e.draft.original
        local row=e.rows[original.id-base]
        if same(original,row) then original.texture=row.texture end
    end
    e.note:SetTextColor(unpack(FS.Themes:Palette().secondary))
    v.badge:SetText(e.total.." / "..e.max.." slots")
    draw(e); renderButtons(e)
end
P:Register("Macros",{
    title="Macros",icon="Bindings",summary="Drag a saved macro to your bars. Changes are saved only after confirmation.",
    available=function()
        return not not (_G.GetNumMacros and _G.GetMacroInfo and _G.EditMacro and _G.CreateMacro and _G.DeleteMacro)
    end,
    pages=function() return pages end,custom=render,events={"UPDATE_MACROS"},
    leave=function(v)
        local e=v.macros
        if e then
            hideIcons(e); e.confirm=nil; e.scope=nil; e.draft=nil; e.error=nil
            e.name:ClearFocus(); e.body:ClearFocus(); e.search:ClearFocus()
        end
    end,
})
