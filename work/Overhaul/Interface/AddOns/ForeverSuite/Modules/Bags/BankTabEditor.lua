local _,FS=...
local K,G,B=FS.modules.Bank,FS.GuildBank,FS.modules.Bags
local T,H=FS.Tools,FS.HUD
local Editor={}
FS.BankTabEditor=Editor

-- The two owners keep independent snapshots and never share tab contents.
local function label(f,title,x,y,w,size)
    local t=H:Label(f,title,x,-y,w)
    B:StorageText(t); FS:ApplyFont(t,size or 13,"")
    t:SetWordWrap(false)
    return t
end
local function button(f,title,x,y,w,action)
    local b=H:Button(f,title,x,-y,w,action)
    b:RegisterForClicks("LeftButtonUp")
    B:StorageSkin(b,"button")
    return b
end

local function close(self)
    local d=self.tabDialog
    if not d or not d.action then return end
    local editing=d.action=="edit"
    d.action,d.snapshot,d.icon,d.originalID=nil,nil,nil,nil
    if editing then
        self:HideTabIcons()
        d.name:ClearFocus(); d.name:SetText(""); d.preview:SetTexture(nil)
    end
    d.shade:Hide()
end
G.CloseTabDialog=close
K.CloseTabDialog=close

function Editor.Start(owner,action,snapshot)
    local f,d=owner.window,owner.tabDialog
    if f.storageMenu then f.storageMenu:Hide() end
    f.search:ClearFocus()
    local ledger=f.ledger
    if ledger and ledger.history then ledger.history.search:ClearFocus() end
    if ledger and ledger.note then ledger.note.edit:ClearFocus() end
    d.action,d.snapshot=action,snapshot
    if d.buy then d.buy:SetShown(action=="buy") end
    d.edit:SetShown(action=="edit")
    d.shade:Show()
end

function Editor.Input(d)
    local name=T:Text(d.name:GetText()):gsub('"',""):match("^%s*(.-)%s*$")
    if name=="" or name:find("[|%c]") then return nil,"Enter a plain tab name." end
    local _,letters=name:gsub("[^\128-\191]","")
    if letters>16 then return nil,"Use up to 16 characters." end
    if not d.icon then return nil,"Choose an icon for this tab." end
    if d.snapshot.name==name and d.icon==d.originalID then return nil,"Choose a new name or icon." end
    return name
end
function Editor.Update(d)
    if not d or d.action~="edit" then return end
    local name,reason=Editor.Input(d)
    d.feedback:SetText(reason or ("Tab "..d.snapshot.tab.."  ·  "..name))
    d.save:SetEnabled(name~=nil)
end

function Editor.Create(owner,save)
    if owner.tabDialog then return owner.tabDialog end
    local d={}
    owner.tabDialog=d
    local shade=CreateFrame("Frame",nil,owner.window)
    d.shade=shade; shade:Hide(); shade:SetAllPoints(owner.window)
    shade:SetFrameLevel(owner.window:GetFrameLevel()+50)
    shade:EnableMouse(true); shade:EnableMouseWheel(true)
    shade:SetScript("OnMouseWheel",function() end)
    local bg=shade:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(); bg:SetColorTexture(.015,.016,.029,.76)
    function d.panel(w,h)
        local f=CreateFrame("Frame",nil,shade,"BackdropTemplate")
        f:SetSize(w,h); f:SetPoint("CENTER"); B:StorageSkin(f,"panel")
        f.cancel=button(f,"Cancel",18,h-48,94,function() owner:CloseTabDialog() end)
        return f
    end
    local edit=d.panel(560,440)
    d.edit=edit
    d.heading=label(edit,"",18,15,524,18)
    local tile=CreateFrame("Frame",nil,edit,"BackdropTemplate")
    tile:SetPoint("TOPLEFT",18,-48); tile:SetSize(50,50); B:StorageSkin(tile,"slot")
    d.preview=tile:CreateTexture(nil,"ARTWORK")
    d.preview:SetSize(44,44); d.preview:SetPoint("CENTER"); d.preview:SetTexCoord(.07,.93,.07,.93)
    label(edit,"Tab name",82,48,460,12)
    d.name=T:Edit(edit,82,-68,460); d.name:SetMaxLetters(16)
    d.name:SetScript("OnEscapePressed",function() owner:CloseTabDialog() end)
    d.name:SetScript("OnEnterPressed",function(b) b:ClearFocus() end)
    d.name:SetScript("OnTextChanged",function() Editor.Update(d) end)
    d.icons=CreateFrame("Frame",nil,edit)
    d.icons:SetPoint("TOPLEFT",18,-113); d.icons:SetSize(524,264)
    d.feedback=label(edit,"",120,400,280,12)
    d.save=button(edit,"Save changes",410,392,132,save)
    return d
end


function Editor.Show(owner,p,title)
    local d=owner.tabDialog
    Editor.Start(owner,"edit",p)
    d.heading:SetText(title)
    d.preview:SetTexture(p.icon)
    d.originalID=owner:TabIconID(p.icon) or owner:TabIconID(d.preview:GetTexture())
    d.icon=d.originalID
    d.name:SetText(p.name)
    owner:ShowTabIcons(d.icons,d.icon,function(id)
        if d.action~="edit" or d.snapshot~=p then return end
        d.icon=owner:TabIconID(id)
        d.preview:SetTexture(d.icon)
        Editor.Update(d)
    end)
    Editor.Update(d)
end
