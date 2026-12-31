local _,FS=...
local G,B,H,T=FS.GuildBank,FS.modules.Bags,FS.HUD,FS.Tools
local columns,pageSize=13,65

-- The guild API saves FileIDs, even when the previous texture came back as
-- an Interface path. Never silently replace an unknown icon on a rename.
local function fileID(id)
    if T:Number(id) and id>0 and id%1==0 and id<=2147483647 then return id end
end
function G:TabIconID(texture)
    if not H:Safe(texture) then return end
    if type(texture)=="number" then return fileID(texture) end
    if type(texture)~="string" or texture=="" then return end
    if texture:match("^%d+$") then return fileID(tonumber(texture)) end
    local path=texture:gsub("/","\\")
    if not path:find("\\",1,true) then path="Interface\\Icons\\"..path end
    if path:lower():gsub("%.blp$","")=="interface\\icons\\inv_misc_questionmark" then return 134400 end
    return fileID(T:Call(_G.GetFileIDFromPath,path))
end

-- Macro clients can also return short texture names. Only accept the game's
-- icon namespace, never an AddOns path from an existing macro or a preview.
function G:MacroTexture(texture)
    if not H:Safe(texture) then return end
    if type(texture)=="number" then return fileID(texture) end
    if type(texture)~="string" or texture=="" then return end
    if texture:match("^%d+$") then return fileID(tonumber(texture)) end
    local path=texture:gsub("/","\\")
    if not path:find("\\",1,true) then path="Interface\\Icons\\"..path end
    local lower=path:lower()
    if not lower:match("^interface\\icons\\[^\\:]+$") or lower:find("..",1,true) then return end
    return self:TabIconID(path) or path
end

-- Keep useful bank categories first even on clients without an icon list.
-- Resolve these classic items locally, without requesting full item data.
local examples={
    {2447,"Herbs"},{10620,"Ore"},{12359,"Bars"},{14047,"Cloth"},{8170,"Leather"},
    {16204,"Enchanting"},{12361,"Gems"},{13446,"Healing potions"},{13444,"Mana potions"},
    {8076,"Food"},{8079,"Water"},{14551,"Armor"},{17182,"Weapons"},{17020,"Reagents"},
    {6948,"Hearthstone"},{4470,"Wood"},{2835,"Stone"},{4306,"Silk"},{8171,"Hides"},
}
local function loadIcons(f,owner,macro)
    local icons,names,seen={},{},{}
    local function add(texture,name)
        local id
        if macro then id=G:MacroTexture(texture) else id=G:TabIconID(texture) end
        if not id then return end
        if not seen[id] then
            icons[#icons+1]=id
            seen[id]=true
        end
        if not name and type(texture)=="string" and not texture:match("^%d+$") then
            name=texture:match("([^/\\]+)$")
        end
        if name and not names[id] then names[id]=name end
    end
    if not macro then add(f.selected) end
    add(134400,macro and "Question mark · Automatic" or "Question mark")
    if not macro then
        add(133784,"Gold coins")
        add(133628,"Bags")
        add(134827,"Potions")
        add(134414,"Gems")
        if C_Item and C_Item.GetItemIconByID then
            for _,example in ipairs(examples) do add(T:Call(C_Item.GetItemIconByID,example[1]),example[2]) end
        end
        for _,tab in ipairs(owner.tabs or {}) do if tab.view~=false then add(tab.icon,tab.name) end end
        for _,row in ipairs(owner.rows or {}) do if row.id then add(row.icon,row.name) end end
    end

    -- Own the provider rather than borrowing (or releasing) the game's.
    -- Only a flat list of unique IDs survives until this editor closes.
    local before=#icons
    local kinds=_G.IconDataProviderExtraType
    if kinds and _G.IconDataProviderMixin then
        local provider=T:Call(_G.CreateAndInitFromMixin,_G.IconDataProviderMixin,macro and kinds.Spellbook or kinds.None)
        if type(provider)=="table" then
            local total=T:Call(provider.GetNumIcons,provider)
            if T:Number(total) and total>0 and total<=100000 then
                for i=1,total do add((T:Call(provider.GetIconByIndex,provider,i))) end
            end
            T:Call(provider.Release,provider)
        end
    end
    if #icons==before then
        for _,key in ipairs({"GetLooseMacroIcons","GetMacroIcons","GetLooseMacroItemIcons","GetMacroItemIcons"}) do
            local list={}
            T:Call(_G[key],list)
            for _,icon in ipairs(list) do add(icon) end
        end
    end
    if macro then add(f.selected) end
    f.icons,f.names=icons,names
end
local function paint(f,page)
    if not f.icons then return end
    local list=f.matches or f.icons
    local pages=math.max(1,math.ceil(#list/pageSize))
    page=math.max(1,math.min(page,pages))
    f.page=page
    for i,b in ipairs(f.cells) do
        local id=list[(page-1)*pageSize+i]
        if b.iconID~=id then
            if GameTooltip.IsOwned and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
            b.iconID=id; b.image:SetTexture(id)
            if type(id)=="number" then H:SetHelp(b,(f.names[id] and f.names[id].."  ·  " or "").."#"..id)
            elseif id then H:SetHelp(b,f.names[id] or id)
            else b.fsHelp=nil end
        end
        B:StorageHighlight(b,id~=nil and id==f.selected)
        b:SetShown(id~=nil)
    end
    f.prev:SetEnabled(page>1); f.next:SetEnabled(page<pages)
    f.status:SetText(#list==0 and "No matching icons" or string.format("Page %d / %d  ·  %d icons",page,pages,#list))
end
-- A single keystroke can match thousands of FileIDs. Compare their digits
-- directly to avoid creating a temporary string for every icon.
local function hasDigits(id,target,base)
    while id>=base/10 do
        if id%base==target then return true end
        id=math.floor(id/10)
    end
end
local function filter(f,jump)
    if not f.icons then return end
    local query=f.search:GetText():lower():match("^%s*(.-)%s*$")
    f.placeholder:SetShown(query=="")
    f.matches=nil
    local page=1
    if query~="" then
        local exact=tonumber(query:match("^#(%d+)$"))
        local numeric=tonumber(query:match("^%d+$"))
        local base=numeric and 10^#query
        local matches={}
        for _,id in ipairs(f.icons) do
            local caption=f.names[id]
            if id==exact or (numeric and type(id)=="number" and hasDigits(id,numeric,base))
                or (caption and caption:lower():gsub("_"," "):find(query,1,true)) then
                matches[#matches+1]=id
            end
        end
        f.matches=matches
    elseif jump then
        for i,id in ipairs(f.icons) do
            if id==f.selected then page=math.ceil(i/pageSize); break end
        end
    end
    paint(f,page)
end
local function label(parent,text,x,y,w)
    local t=H:Label(parent,text,x,-y,w)
    B:StorageText(t); FS:ApplyFont(t,12,""); t:SetWordWrap(false)
    return t
end
local function button(f,title,x,y,w,action)
    local b=H:Button(f,title,x,-y,w,action)
    B:StorageSkin(b,"button")
    return b
end
local function create(parent)
    local f=CreateFrame("Frame",nil,parent)
    f:SetAllPoints(parent); f:EnableMouseWheel(true)
    f:SetScript("OnMouseWheel",function(_,d) paint(f,f.page+(d>0 and -1 or 1)) end)
    f.search=T:Edit(f,0,0,292); T:SearchField(f.search); f.search:SetMaxLetters(80)
    f.placeholder=label(f.search,"Search category, item or ID",38,8,240)
    f.placeholder:SetTextColor(.69,.7,.79)
    local function clear()
        f.search:ClearFocus(); f.search:SetText(""); filter(f)
    end
    f.search:SetScript("OnTextChanged",function(_,user) if user then filter(f) end end)
    f.search:SetScript("OnEscapePressed",clear)
    f.search:SetScript("OnEnterPressed",function(e) e:ClearFocus() end)
    f.clear=button(f,"Clear",300,0,78,clear)
    f.locate=button(f,"Show selected",386,0,138,function()
        f.search:ClearFocus(); f.search:SetText(""); filter(f,true)
    end)
    local function pick(b)
        if not b.iconID or not f.onPick or InCombatLockdown() then return end
        f.selected=b.iconID; f.locate:SetEnabled(true); f.search:ClearFocus()
        paint(f,f.page)
        f.onPick(b.iconID)
    end
    local function enter(b) B:StorageHighlight(b,b.iconID==f.selected,true) end
    local function leave(b) B:StorageHighlight(b,b.iconID==f.selected) end
    f.cells={}
    for i=1,pageSize do
        local b=CreateFrame("Button",nil,f,"BackdropTemplate")
        f.cells[i]=b
        b:SetPoint("TOPLEFT",4+((i-1)%columns)*40,-38-math.floor((i-1)/columns)*39)
        b:SetSize(36,36); B:StorageSkin(b,"slot")
        b.image=b:CreateTexture(nil,"ARTWORK"); b.image:SetSize(30,30)
        b.image:SetPoint("CENTER"); b.image:SetTexCoord(.07,.93,.07,.93)
        b:RegisterForClicks("LeftButtonUp")
        b:SetScript("OnClick",pick); b:SetScript("OnEnter",enter); b:SetScript("OnLeave",leave)
    end
    f.prev=button(f,"Previous",0,234,100,function() paint(f,f.page-1) end)
    f.next=button(f,"Next",424,234,100,function() paint(f,f.page+1) end)
    f.status=label(f,"",108,242,308); f.status:SetJustifyH("CENTER")
    return f
end
function G:HideTabIcons()
    local f=self.tabIcons
    if not f or not f.icons then return end
    f.onPick,f.icons,f.names,f.matches,f.selected=nil,nil,nil,nil,nil
    f.search:ClearFocus(); f.search:SetText("")
    for _,b in ipairs(f.cells) do
        if b.iconID then
            if GameTooltip.IsOwned and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
            b.iconID=nil; b.fsHelp=nil; b.image:SetTexture(nil); b:Hide()
        end
    end
    f:Hide()
end
local function showIcons(self,parent,current,onPick,macro)
    self:HideTabIcons()
    local f=self.tabIcons or create(parent)
    self.tabIcons=f
    if f:GetParent()~=parent then f:SetParent(parent); f:ClearAllPoints(); f:SetAllPoints(parent) end
    if macro then f.selected=G:MacroTexture(current) else f.selected=self:TabIconID(current) end
    f.placeholder:SetText(macro and "Search icon name or ID" or "Search category, item or ID")
    f.onPick=onPick; f.locate:SetEnabled(f.selected~=nil)
    loadIcons(f,self,macro); filter(f,macro); f:Show()
    return f
end
function G:ShowTabIcons(parent,current,onPick)
    return showIcons(self,parent,current,onPick,false)
end
function G:ShowMacroIcons(parent,current,onPick)
    return showIcons(self,parent,current,onPick,true)
end

local K=FS.modules.Bank
K.TabIconID=G.TabIconID
K.ShowTabIcons=G.ShowTabIcons
K.HideTabIcons=G.HideTabIcons
