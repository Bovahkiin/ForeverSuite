local _,FS=...
local P,B,H,T=FS.GamePanels,FS.modules.Bags,FS.HUD,FS.Tools
local lower=_G.strlower or string.lower
local function call(action,...)
    local ok,message=pcall(action,...)
    if not ok or message==false then return "This action is unavailable." end
    if type(message)=="string" then return message end
end
local function tooltip(b)
    local e=b.entry
    if not e then return end
    GameTooltip:SetOwner(b,"ANCHOR_RIGHT")
    local shown
    if e.slot and GameTooltip.SetSpellBookItem then shown=pcall(GameTooltip.SetSpellBookItem,GameTooltip,e.slot,e.bank)
    elseif e.link and GameTooltip.SetHyperlink then shown=pcall(GameTooltip.SetHyperlink,GameTooltip,e.link)
    elseif e.spellID and GameTooltip.SetSpellByID then shown=pcall(GameTooltip.SetSpellByID,GameTooltip,e.spellID) end
    if not shown then
        GameTooltip:AddLine(e.name,1,1,1,true)
        if e.sub then GameTooltip:AddLine(e.sub,.7,.75,1,true) end
    end
    if e.drag then GameTooltip:AddLine("Drag to an action bar",.55,.8,1) end
    GameTooltip:Show()
end
local function place(f,x,y,w,h)
    f:ClearAllPoints(); f:SetPoint("TOPLEFT",x,-y); f:SetSize(w,h)
end
local function clearModel(c)
    if c.model then
        if c.model.ClearModel then c.model:ClearModel() end
        c.model:Hide(); c.model=nil
    end
    c.previewKey=nil
end
local function preview(c,row)
    if c.previewKey==row.key then return c.model~=nil end
    clearModel(c)
    if not row.displayID and not row.sourceID then return end
    local kind=row.sourceID and "DressUpModel" or "PlayerModel"
    local model=c[kind]
    if not model then
        model=CreateFrame(kind,nil,c.detail); c[kind]=model
        place(model,12,76,314,162); model:EnableMouse(false)
    end
    if row.sourceID and model.TryOn then
        model:SetUnit("player")
        T:Call(model.TryOn,model,row.link or row.sourceID)
    elseif row.displayID and model.SetDisplayInfo then
        T:Call(model.SetDisplayInfo,model,row.displayID)
    else model:Hide();return end
    c.previewKey=row.key; c.model=model; c.facing=.22
    T:Call(model.SetFacing,model,c.facing); model:Show()
    return true
end
local function setSecure(c,kind,id)
    if c.kind==kind and c.value==id then return end
    local b=c.secure
    b:SetAttribute("type1",nil)
    if c.kind then b:SetAttribute(c.kind.."1",nil) end
    if kind and id then b:SetAttribute(kind.."1",id); b:SetAttribute("type1",kind) end
    c.kind=kind; c.value=id
end
local function detail(c,e)
    c.detail:SetShown(e~=nil); c.empty:SetShown(not e)
    c.selected=e; c.origin.entry=e
    if c.view.def.selectRow then c.view.def.selectRow(c.view,e) end
    if c.confirm and (not e or c.confirm~=e.key or e.confirm~=c.warning) then c.confirm=nil; c.warning=nil end
    if not e then setSecure(c); clearModel(c); return end
    local p=FS.Themes:Palette()
    c.icon:SetTexture(e.icon or 134400); c.title:SetText(e.name)
    c.sub:SetText(e.sub or ""); c.sub:SetTextColor(unpack(p.secondary))
    local desc=e.details and e.details(e) or e.desc or ""
    local model=preview(c,e)
    c.left:SetShown(not not model); c.right:SetShown(not not model)
    local top=model and 246 or 78
    local height=360-top
    place(c.body,12,top,314,height)
    place(c.scroll,10,9,287,height-18)
    if e.owned==false then desc="Not collected\n\n"..desc end
    if c.confirm then desc=c.warning.."\n\n"..desc end
    c.description:SetText(desc); c.description:SetHeight(0)
    local h=c.description:GetStringHeight()+8
    c.description:SetHeight(h); c.child:SetHeight(h)
    T:SyncTextScroll(c.scroll,c.lastKey~=e.key and 0 or nil,c.child)
    c.lastKey=e.key
    c.message:SetText(c.confirm and "Confirm below, or select another item to cancel." or c.feedback or e.hint or (e.drag and "Drag the icon to an action bar." or ""))
    c.message:SetTextColor(unpack(p.secondary))
    setSecure(c,e.kind,e.secureID)
    c.secure:SetShown(e.kind~=nil); c.main:SetShown(e.action~=nil and not e.kind)
    c.extra:SetShown(c.confirm~=nil or e.extra~=nil and e.second~=nil)
    local primary=e.kind and c.secure or c.main
    primary:SetText(c.confirm and "Confirm" or e.action or ""); primary:SetEnabled(e.disabled~=true)
    local w=(e.extra or c.confirm) and 152 or 314
    primary:SetWidth(w); primary.fsLabel:SetWidth(w-10)
    if c.confirm or e.extra then c.extra:SetText(c.confirm and "Cancel" or e.extra) end
end
local function draw(c)
    local first=(c.page-1)*12
    local total=#c.filtered
    local pages=math.max(1,math.ceil(total/12))
    local pal=FS.Themes:Palette()
    c.prev:SetEnabled(c.page>1); c.next:SetEnabled(c.page<pages)
    c.counter:SetText(c.page.." / "..pages.."    ·    "..total.." results")
    c.counter:SetTextColor(unpack(pal.secondary))
    local selected
    for i,b in ipairs(c.buttons) do
        local row=c.filtered[first+i]
        b.entry=row; b:SetShown(row~=nil)
        if row then
            local active=row.key==c.key
            if active then selected=row end
            b.icon:SetTexture(row.icon or 134400); b.icon:SetDesaturated(row.owned==false or row.dim or false)
            b.name:SetText(row.name)
            if b.star then
                b.star:SetShown(not not row.favorite)
                b.sub:SetWidth(row.favorite and 163 or 184)
            end
            b.sub:SetText(row.sub or "")
            b.name:SetTextColor(.94,.94,1)
            if active then b.name:SetTextColor(unpack(pal.accent)) end
            b.sub:SetTextColor(unpack(pal.secondary))
            B:StorageHighlight(b,active,false)
        end
    end
    c.empty:SetText(c.search:GetText()~="" and "No matches. Try another search." or c.options.empty or "No entries available.")
    detail(c,selected)
    if c.options.cooldowns then c.options.cooldowns(c) end
end
local function filter(c,reset)
    if not c.data then return end
    if reset then c.key=nil; c.feedback=nil; c.confirm=nil end
    local query=lower(c.search:GetText()):match("^%s*(.-)%s*$")
    c.placeholder:SetShown(query=="")
    local matches,index={},nil
    local f=c.options.filters[c.filter]
    c.filterButton:SetText(f[1])
    for _,row in ipairs(c.data) do
        if (not f[2] or f[2](row)) and (query=="" or lower(row.name):find(query,1,true) or lower(row.sub or ""):find(query,1,true) or row.search and lower(row.search):find(query,1,true)) then
            matches[#matches+1]=row
            if row.key==c.key then index=#matches end
        end
    end
    c.filtered=matches
    c.page=index and math.ceil(index/12) or 1
    c.key=matches[index or 1] and matches[index or 1].key
    draw(c)
end
local function turn(c,delta)
    local page=c.page+delta
    if not c.filtered or page<1 or page>math.ceil(#c.filtered/12) then return end
    c.page=page; c.key=c.filtered[(page-1)*12+1].key; c.feedback=nil; draw(c)
end
local function invoke(c,action)
    local row=c.selected
    if InCombatLockdown() or not row or not c.view:IsShown() then return end
    if c.confirm and action=="second" then c.confirm=nil; draw(c); return end
    if not row[action] then return end
    if action=="run" and row.disabled then return end
    if action=="run" and row.confirm then
        if c.confirm~=row.key then
            c.confirm=row.key; c.warning=row.confirm; c.lastKey=nil; draw(c); return
        end
        c.confirm=nil; c.feedback=call(row.run,true)
    elseif row.sourceID or row.itemID and c.tab=="heirlooms" then c.feedback=call(row[action])
    else c.feedback=call(row[action],row) end
    if c.view:IsShown() then c.view:Render() end
end
local function drag(button)
    local row=button.entry
    if not InCombatLockdown() and row and row.drag then
        local feedback=call(row.drag,row)
        if feedback then FS:Print(feedback) end
    end
end
local function build(v,f)
    local c={view=v,buttons={}}
    v.catalog=c
    local list=CreateFrame("Frame",nil,f); place(list,12,12,506,448)
    list:EnableMouseWheel(true); list:SetScript("OnMouseWheel",function(_,d) turn(c,d>0 and -1 or 1) end)
    c.search=T:Edit(list,0,0,292); T:SearchField(c.search); c.search.fsFontLimit=18; FS:ApplyFont(c.search,14)
    c.placeholder=P:Label(c.search,"Search",38,7,229,13,14); c.placeholder:SetTextColor(.64,.64,.76)
    c.search:SetScript("OnTextChanged",function() filter(c,true) end)
    c.search:SetScript("OnEnterPressed",function(box) box:ClearFocus() end)
    c.clear=P:Button(list,"Clear",300,0,66,function() c.search:SetText(""); c.search:ClearFocus(); filter(c,true) end)
    c.filterButton=P:Button(list,"",374,0,132,function()
        local options={}
        for i,entry in ipairs(c.options.filters) do
            options[i]={name=entry[1],selected=i==c.filter,choose=function() c.filter=i; filter(c,true) end}
        end
        B:StorageMenu(f,c.filterButton,options)
    end)
    for i=1,12 do
        local b=CreateFrame("Button",nil,list,"BackdropTemplate"); c.buttons[i]=b
        B:StorageSkin(b,"button"); place(b,((i-1)%2)*256,40+math.floor((i-1)/2)*62,250,57)
        b.icon=b:CreateTexture(nil,"ARTWORK"); place(b.icon,8,8,41,41); b.icon:SetTexCoord(.07,.93,.07,.93)
        b.name=P:Label(b,"",58,8,184,14,16,true); b.sub=P:Label(b,"",58,31,184,12,14)
        if v.name=="Collections" then
            b.star=FS.Eclipse:Icon(b,"Star",15); b.star:SetPoint("BOTTOMRIGHT",-9,10)
        end
        b:RegisterForDrag("LeftButton"); b:SetScript("OnDragStart",drag)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnClick",function(btn,mouse)
            local e=btn.entry
            if not e or InCombatLockdown() then return end
            if e.link and T:Call(_G.IsModifiedClick,"CHATLINK") then
                local chat=_G.ChatFrameUtil
                T:Call(chat and chat.InsertLink or _G.ChatEdit_InsertLink,e.link); return
            end
            if e.drag and T:Call(_G.IsModifiedClick,"PICKUPACTION") then drag(btn); return end
            c.feedback=nil; c.confirm=nil; c.key=e.key; draw(c)
            if mouse=="RightButton" and e.second then invoke(c,"second") end
        end)
        b:SetScript("OnEnter",function(btn) B:StorageHighlight(btn,btn.fsStorageSelected,true); tooltip(btn) end)
        b:SetScript("OnLeave",function(btn) B:StorageHighlight(btn,btn.fsStorageSelected,false); GameTooltip:Hide() end)
    end
    c.prev=P:Button(list,"Previous",0,418,103,function() turn(c,-1) end)
    c.next=P:Button(list,"Next",403,418,103,function() turn(c,1) end)
    c.counter=P:Label(list,"",110,425,286,13,16,true); c.counter:SetJustifyH("CENTER")
    c.empty=P:Label(f,"",540,190,306,15,17,true); c.empty:SetWordWrap(true); c.empty:SetJustifyH("CENTER")
    local d=CreateFrame("Frame",nil,f,"BackdropTemplate"); c.detail=d
    place(d,530,12,338,448); B:StorageSkin(d,"section")
    local origin=CreateFrame("Button",nil,d); place(origin,12,12,52,52); c.origin=origin
    origin:RegisterForDrag("LeftButton"); origin:SetScript("OnDragStart",drag); origin:SetScript("OnEnter",tooltip)
    origin:SetScript("OnLeave",function() GameTooltip:Hide() end)
    c.icon=origin:CreateTexture(nil,"ARTWORK"); c.icon:SetAllPoints(); c.icon:SetTexCoord(.06,.94,.06,.94)
    c.title=P:Label(d,"",75,9,251,16,16,true); c.title:SetWordWrap(true); c.title:SetHeight(38)
    c.sub=P:Label(d,"",75,48,251,12,14)
    local function rotate(delta)
        if c.model then c.facing=c.facing+delta; T:Call(c.model.SetFacing,c.model,c.facing) end
    end
    c.left=P:Button(d,"<",12,203,32,function() rotate(-.45) end)
    c.right=P:Button(d,">",294,203,32,function() rotate(.45) end)
    c.body=CreateFrame("Frame",nil,d,"BackdropTemplate"); c.scroll=T:ScrollFrame(c.body)
    c.child=CreateFrame("Frame",nil,c.scroll); c.child:SetSize(287,1); c.scroll:SetScrollChild(c.child)
    c.description=P:Label(c.child,"",0,0,287,14,20); c.description:SetWordWrap(true)
    c.message=P:Label(d,"",12,369,314,12,13); c.message:SetWordWrap(true); c.message:SetHeight(32)
    c.main=P:Button(d,"",12,405,152,function() invoke(c,"run") end)
    c.extra=P:Button(d,"",171,405,155,function() invoke(c,"second") end)
    local secure=CreateFrame("Button",nil,d,"SecureActionButtonTemplate,BackdropTemplate"); c.secure=secure
    place(secure,12,405,152,30); B:StorageSkin(secure,"button")
    secure:RegisterForClicks("LeftButtonUp"); secure:SetAttribute("useOnKeyDown",false)
    secure.fsLabel=FS.Widgets:Label(secure); secure.fsLabel.fsFontLimit=15; secure.fsLabel:SetPoint("CENTER"); secure:SetFontString(secure.fsLabel)
    FS.Eclipse:StyleButton(secure)
    return c
end
local function chooseCategory(c)
    local f=c.view.host
    if c.categories and c.categories:IsShown() then c.categories:Hide(); return end
    local box=c.categories
    if not box then
        box=CreateFrame("Frame",nil,f,"BackdropTemplate"); c.categories=box
        B:StorageSkin(box,"panel"); box:SetFrameLevel(f:GetFrameLevel()+40)
        box:EnableMouse(true); box.cells={}
        P:Label(box,"Choose a slot",14,12,430,16,19,true)
        FS.Eclipse:Close(box,function() box:Hide() end)
    end
    local entries=c.view.page.categories
    place(box,10,48,660,math.ceil(#entries/3)*36+52)
    for i,entry in ipairs(entries) do
        local b=box.cells[i]
        if not b then
            b=P:Button(box,"",10+(i-1)%3*214,42+math.floor((i-1)/3)*36,208,function(btn)
                box:Hide(); c.view.category=btn.id; c.key=nil; c.feedback=nil
                c.search:SetText(""); c.view:Render()
            end)
            box.cells[i]=b
        end
        b:SetText(entry.title); b.id=entry.key; b:Show(); B:StorageHighlight(b,entry.key==c.view.category)
    end
    for i=#entries+1,#box.cells do box.cells[i]:Hide() end
    box:Show()
end
function P:Catalog(v,host,page,options)
    local c=v.catalog or build(v,host)
    c.data=nil; c.options=options; c.confirm=nil
    if c.tab~=page.key then
        c.filter=1; c.tab=page.key; c.key=nil; c.feedback=nil; c.lastKey=nil
        c.search:SetText(""); c.search:ClearFocus()
        if host.storageMenu then host.storageMenu:Hide() end
    end
    if c.categories then c.categories:Hide() end
    if page.categories and page.categories[1] then
        if not c.categoryButton then c.categoryButton=P:Button(host,"",170,12,134,function() chooseCategory(c) end) end
        local selected=page.categories[1]
        for _,entry in ipairs(page.categories) do if entry.key==v.category then selected=entry; break end end
        page.category=selected.key; v.category=selected.key
        c.categoryButton:SetText(selected.title); c.categoryButton:Show()
        H:SetHelp(c.categoryButton,"Change equipment slot")
        c.search:SetWidth(150); c.placeholder:SetWidth(106); c.placeholder:SetText("Search")
    else
        if c.categoryButton then c.categoryButton:Hide() end
        c.search:SetWidth(292); c.placeholder:SetWidth(229); c.placeholder:SetText("Search "..page.title)
    end
    c.data=options.rows(v,page)
    v.badge:SetText(options.badge and options.badge(c.data) or #c.data.." entries")
    filter(c,false)
    return c
end
function P:ClearCatalog(v)
    local c=v.catalog
    if not c then return end
    c.data=nil; c.filtered=nil; c.selected=nil; c.tab=nil; c.key=nil; c.feedback=nil
    c.origin.entry=nil; c.confirm=nil; c.warning=nil; c.search:ClearFocus(); c.search:SetText("")
    if c.categories then c.categories:Hide() end
    if v.host.storageMenu then v.host.storageMenu:Hide() end
    for _,b in ipairs(c.buttons) do b.entry=nil end
    setSecure(c); clearModel(c)
end
