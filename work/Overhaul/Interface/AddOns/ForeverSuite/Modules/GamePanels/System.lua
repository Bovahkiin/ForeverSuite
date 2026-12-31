local _,FS=...
local P,H,T,B=FS.GamePanels,FS.HUD,FS.Tools,FS.modules.Bags

-- Leave hardware-only actions, account settings and final exit confirmations
-- to their own handlers. Only open a destination after an explicit click.
local function showFrame(frame)
    if not frame or frame.IsForbidden and frame:IsForbidden() then return false end
    if _G.ShowUIPanel then _G.ShowUIPanel(frame) else frame:Show() end
    return frame:IsShown()
end
local function menuActions(inCenter)
    local actions={}
    local function add(icon,name,description,fn)
        if fn then actions[#actions+1]={icon=icon,name=name,summary=description,run=fn} end
    end
    add("Character","Return to game","Close this menu.",function() if inCenter then FS.window:Hide() end end)
    add("Grid","Control Center","Manage modules, tools and profiles.",function() FS:ShowConfig() end)
    add("ActionBars","Layout Studio","Arrange your interface.",function() FS.Layout:Start() end)
    add("Menu","Options","Game, sound, graphics and accessibility.",_G.Settings and _G.Settings.OpenToCategory and function()
        if _G.SettingsPanel and _G.SettingsPanel.Open then _G.SettingsPanel:Open()
        elseif _G.SettingsPanel then return showFrame(_G.SettingsPanel)
        else return false end
    end or _G.InterfaceOptionsFrame and function() return showFrame(_G.InterfaceOptionsFrame) end)
    add("Bindings","Key bindings","Change shortcuts for your action buttons.",FS.modules.Bindings.OpenQuickBindings and function() FS.modules.Bindings:OpenQuickBindings() end)
    add("Spells","Macros","Edit, arrange or create a macro.",P:Enabled("Macros") and function() return P:Show("Macros",nil,inCenter) end)
    add("Stock","AddOns","Manage installed addons.",P:Enabled("AddonManager") and function() return P:Show("AddonManager",nil,inCenter) end or _G.AddonList and function() return showFrame(_G.AddonList) end or _G.AddonList_Show)
    add("Help","Support","Open game help.",_G.ToggleHelpFrame or _G.HelpFrame and function() return showFrame(_G.HelpFrame) end)
    add("Cooldowns","Reload UI","Request a user interface reload.",_G.ReloadUI and function() FS:RequestReload() end)
    -- Both protected actions require a real click on Blizzard's own menu.
    -- Hand off once, without simulating a click or starting an exit timer.
    actions[#actions+1]={icon="Menu",name="Log out / Exit game",
        summary="Choose Log Out or Exit Game in the WoW menu.",native=true}
    return actions
end
local function renderMenu(v,f)
    v.buttons=v.buttons or {}
    local p=FS.Themes:Palette()
    local actions=menuActions(v.frame.fsEmbeddedInConfig)
    for i,action in ipairs(actions) do
        local b=v.buttons[i]
        if not b then
            b=CreateFrame("Button",nil,f,"BackdropTemplate")
            v.buttons[i]=b
            b:SetPoint("TOPLEFT",14+((i-1)%2)*430,-13-math.floor((i-1)/2)*75)
            b:SetSize(422,68); B:StorageSkin(b,"button")
            b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetSize(38,38); b.icon:SetPoint("LEFT",12,0)
            b.name=P:Label(b,"",62,10,343,16,18,true); b.hint=P:Label(b,"",62,35,346,13,15)
            FS.Widgets:ClickOnce(b,function()
                if not v:IsShown() or InCombatLockdown() then return end
                local entry=b.entry
                if not entry then return end
                if entry.native then
                    if not P:Native(v) then b.hint:SetText("WoW menu unavailable. Try again in a moment.") end
                    return
                end
                v:Close()
                local ok,result=pcall(entry.run)
                if not ok or result==false then
                    if P:Show("GameMenu") then P:Native(v) end
                end
            end,{noHighlight=true})
        end
        b.entry=action; b.name:SetText(action.name)
        b.hint:SetText(action.summary); b.hint:SetTextColor(unpack(p.secondary))
        FS:SetMenuIcon(b.icon,action.icon); b:Show()
    end
    for i=#actions+1,#v.buttons do v.buttons[i]:Hide(); v.buttons[i].entry=nil end
end
P:Register("GameMenu",{title="Game menu",icon="Menu",available=function() return _G.GameMenuFrame and _G.GameMenuFrame.IsShown end,
    pages=function() return {{key="menu",title="Game & interface"}} end,custom=renderMenu})

local function renderBook(v,f)
    if not v.reader then
        local c={}; v.reader=c
        local body=CreateFrame("Frame",nil,f,"BackdropTemplate"); body:SetPoint("TOPLEFT",18,-18); body:SetSize(844,382)
        c.scroll=T:ScrollFrame(body); c.scroll:SetSize(753,340); c.scroll:SetPoint("TOPLEFT",42,-20)
        c.child=CreateFrame("Frame",nil,c.scroll); c.child:SetSize(750,1); c.scroll:SetScrollChild(c.child)
        c.text=P:Label(c.child,"",0,0,746,16,21); c.text:SetWordWrap(true)
        c.prev=P:Button(f,"Previous page",18,418,180,function()
            if P:HasSession("Reader") and not InCombatLockdown() and (T:Call(_G.ItemTextGetPage) or 0)>1 then T:Call(_G.ItemTextPrevPage) end
        end)
        c.next=P:Button(f,"Next page",682,418,180,function()
            if P:HasSession("Reader") and not InCombatLockdown() and T:Call(_G.ItemTextHasNextPage) then T:Call(_G.ItemTextNextPage) end
        end)
        c.count=P:Label(f,"",210,424,460,14,16,true); c.count:SetJustifyH("CENTER")
    end
    local c=v.reader
    local n=T:Call(_G.ItemTextGetPage)
    local text=T:Text(T:Call(_G.ItemTextGetText))
    if text:lower():find("<html",1,true) and P:HasSession("Reader") then P:Native(v);return end
    c.text:SetText(text~="" and text or "Loading…"); c.text:SetHeight(0)
    local h=c.text:GetStringHeight()+12; c.text:SetHeight(h); c.child:SetHeight(h)
    T:SyncTextScroll(c.scroll,c.page~=n and 0 or nil,c.child); c.page=n
    c.count:SetText(T:Number(n) and n>0 and ("Page "..n) or "")
    c.next:SetEnabled(not not T:Call(_G.ItemTextHasNextPage)); c.prev:SetEnabled(T:Number(n) and n>1)
end
P:Register("Reader",{title="Reader",icon="Quests",events={"ITEM_TEXT_READY","ITEM_TEXT_TRANSLATION"},
    available=function() return _G.ItemTextGetText and _G.ItemTextGetTitle and _G.ItemTextGetPage end,
    accept=function() return not T:Text(T:Call(_G.ItemTextGetText)):lower():find("<html",1,true) end,
    pages=function() return {{key="read",title=T:Text(T:Call(_G.ItemTextGetTitle))}} end,
    custom=renderBook,leave=function(v) if v.reader then v.reader.text:SetText(""); v.reader.page=nil end end})

local slots={"Head","Neck","Shoulders","Shirt","Chest","Waist","Legs","Feet","Wrists","Hands","Ring 1","Ring 2","Trinket 1","Trinket 2","Back","Main hand","Off hand","Ranged","Tabard"}
local function gear(v,page)
    local result={}
    local unit=P.service and P.service.frame.unit
    if T:Text(unit)=="" or T:Call(_G.UnitGUID,unit)~=v.inspectGUID then return result end
    local name=T:Text(T:Call(_G.UnitName,unit))
    local class=T:Text(T:Call(_G.UnitClass,unit))
    v.subtitle:SetText(name.."    ·    "..class)
    for i,slot in ipairs(slots) do
        local link=T:Text(T:Call(_G.GetInventoryItemLink,unit,i))
        if link~="" and (page.key=="all" or page.key=="weapons" and i>=16 and i<=18) then
            local icon=T:Call(_G.GetInventoryItemTexture,unit,i)
            local level=T:Call(_G.C_Item and C_Item.GetDetailedItemLevelInfo or _G.GetDetailedItemLevelInfo,link)
            local own=T:Text(T:Call(_G.GetInventoryItemLink,"player",i))
            local row={key=i..link,name=link:match("%[(.-)%]") or slot,sub=slot..(T:Number(level) and "   ·   "..level or ""),
                desc=link.."\n\n"..slot..(own~="" and "\n\nYour equipment\n"..own or ""),icon=icon,link=link}
            if _G.DressUpItemLink then
                row.action="Try on"; row.run=function()
                    if T:Call(_G.UnitGUID,unit)==v.inspectGUID and T:Call(_G.GetInventoryItemLink,unit,i)==link then
                        T:Call(_G.DressUpItemLink,link)
                    end
                end
            end
            result[#result+1]=row
        end
    end
    return result
end
P:Register("Inspect",{title="Inspect",icon="Gear",owner="Character",
    available=function() return _G.GetInventoryItemLink and _G.UnitGUID end,
    accept=function(frame) return T:Text(frame.unit)~="" and T:Text(T:Call(_G.UnitGUID,frame.unit))~="" end,
    onOpen=function(v) v.inspectGUID=T:Call(_G.UnitGUID,P.service.frame.unit) end,
    events={"INSPECT_READY","UNIT_INVENTORY_CHANGED","PLAYER_TARGET_CHANGED"},
    event=function(v)
        local unit=P.service and P.service.frame.unit
        if not unit or T:Call(_G.UnitGUID,unit)~=v.inspectGUID then v:Close(); return false end
    end,
    pages=function() return {{key="all",title="Equipment"},{key="weapons",title="Weapons"}} end,
    custom=function(v,f,page)
        local c=P:Catalog(v,f,page,{rows=gear,empty="Waiting for equipment or no items equipped.",filters={{"All slots"}}})
        c.filterButton:SetEnabled(false)
    end,
    leave=function(v) P:ClearCatalog(v); v.inspectGUID=nil end})
