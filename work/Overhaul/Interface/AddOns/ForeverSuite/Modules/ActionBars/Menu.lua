local _, FS = ...
local A,H = FS.modules.ActionBars,FS.HUD
A.menuButtons = {}; A.menuArt = {}
local entries = {
    {"CharacterMicroButton","Character",FS.L.M_ACTIONBARS_CHARACTER_INFO},{"ProfessionMicroButton","Professions","Professions"},{"PlayerSpellsMicroButton","Spells","Spellbook"},
    {"SpellbookMicroButton","Spells","Spellbook"},{"TalentMicroButton","Talents","Talents"},{"AchievementMicroButton","Achievements","Achievements"},
    {"LegacyMicroButton","Legacy","Legacy"},{"QuestLogMicroButton","Quests",FS.L.M_ACTIONBARS_QUEST_LOG},{"HousingMicroButton","Housing","Housing"},
    {"GuildMicroButton","Guild","Guild"},{"SocialsMicroButton","Social","Social"},{"LFDMicroButton","Groups",FS.L.M_ACTIONBARS_GROUP_FINDER},{"PvPMicroButton","PVP","PvP"},
    {"CollectionsMicroButton","Collections","Collections"},{"EJMicroButton","Guide",FS.L.M_ACTIONBARS_ADVENTURE_GUIDE},{"WorldMapMicroButton","Map",FS.L.M_ACTIONBARS_WORLD_MAP},
    {"StoreMicroButton","Store","Shop"},{"HelpMicroButton","Help","Help"},{"MainMenuMicroButton","Menu",FS.L.M_ACTIONBARS_GAME_MENU},
}
function A:QueueMenuWork(saved,art)
    if saved.slot==nil then return end
    if art then saved.artDirty=true else saved.layoutDirty=true end
    if self.menuWorkPending then return end
    self.menuWorkPending=true
    C_Timer.After(0,function()
        self.menuWorkPending=false
        if not self.active or not FS.db.actionBars.menu then return end
        for _,state in pairs(self.menuButtons) do
            if (state.layoutDirty or state.artDirty) and InCombatLockdown() then self.pending=true; return end
            if state.layoutDirty then state.layoutDirty=nil; self:EnforceMenuLayout(state) end
            if state.artDirty then state.artDirty=nil; self:HideMenuArt(state) end
        end
    end)
end
function A:EnforceMenuLayout(saved)
    if saved.settingLayout or not self.active or not FS.db.actionBars.menu or saved.slot==nil then return end
    if InCombatLockdown() then self.pending=true; return end
    saved.settingLayout=true
    local b=saved.proxy
    b:SetParent(self.menuRoot); b:SetScale(1); b:SetSize(36,36)
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",self.menuRoot,"TOPLEFT",saved.slot*41,0)
    saved.settingLayout=false
end
function A:HideMenuArt(saved)
    if saved.slot==nil then return end
    saved.settingArt=true
    for region in pairs(saved.art) do region:SetAlpha(0) end
    saved.settingArt=false
end
function A:CreateMenuProxy(native, name, label)
    local saved = self.menuButtons[native]; if saved then return saved end
    local b=native
    saved={proxy=b,parent=native:GetParent(),scale=native:GetScale(),alpha=native:GetAlpha(),mouse=native:IsMouseEnabled(),width=native:GetWidth(),height=native:GetHeight(),points=H:SavePoints(native),art={}}
    self.menuButtons[native]=saved
    saved.border=CreateFrame("Frame",nil,b,"BackdropTemplate")
    saved.border:SetBackdrop({bgFile=H.texture})
    saved.border:SetBackdropColor(0,0,0,0)
    saved.border.ignoreInLayout=true
    saved.border:SetAllPoints(); saved.border:SetFrameLevel(math.max(0,b:GetFrameLevel()-1)); saved.border:EnableMouse(false)
    for _,region in ipairs({b:GetRegions()}) do
        if region.GetObjectType and region:GetObjectType()=="Texture" then
            saved.art[region]=region:GetAlpha()
            hooksecurefunc(region,"SetAlpha",function()
                if self.active and FS.db.actionBars.menu and not saved.settingArt then
                    self:QueueMenuWork(saved,true)
                end
            end)
        end
    end
    local icon=b:CreateTexture(nil,"OVERLAY"); icon:SetSize(31,31); icon:SetPoint("CENTER"); FS:SetMenuIcon(icon,name); saved.icon=icon
    icon.ignoreInLayout=true
    for _,method in ipairs({"SetPoint","SetSize","SetWidth","SetHeight","SetScale","SetParent"}) do
        hooksecurefunc(native,method,function()
            if not saved.settingLayout and not self.applying and self.active and FS.db.actionBars.menu then self:QueueMenuWork(saved) end
        end)
    end
    saved.animation = FS:ClickEffect(b)
    b:HookScript("OnEnter", function()
        if saved.slot==nil or not self.active or not FS.db.actionBars.menu then return end
        self:HideMenuArt(saved)
        local c=FS.Themes:Palette().accent
        saved.border:SetBackdropColor(c[1],c[2],c[3],.22)
        GameTooltip:SetOwner(b,"ANCHOR_TOP",0,8)
        local title,tooltip=label or name,native.tooltipText
        if H:Safe(tooltip) and type(tooltip)=="string" and tooltip~="" then
            if tooltip==title or tooltip:sub(1,#title+2)==title.." (" then
                title=tooltip
                tooltip=nil
            end
        else tooltip=nil end
        GameTooltip:AddLine(title)
        if tooltip then GameTooltip:AddLine(tooltip,.86,.91,.97,true) end
        if not native:IsEnabled() and native.disabledTooltip then GameTooltip:AddLine(native.disabledTooltip,1,0.5,0.3,true) end
        GameTooltip:Show()
    end)
    b:HookScript("OnLeave",function()
        if saved.slot==nil or not self.active or not FS.db.actionBars.menu then return end
        self:HideMenuArt(saved); saved.border:SetBackdropColor(0,0,0,0); GameTooltip:Hide()
    end)
    b:HookScript("OnMouseDown",function() if self.active and FS.db.actionBars.menu then self:HideMenuArt(saved) end end)
    b:HookScript("OnMouseUp",function() if self.active and FS.db.actionBars.menu then self:HideMenuArt(saved) end end)
    saved.notice = b:CreateTexture(nil,"OVERLAY"); saved.notice:SetSize(5,5); saved.notice:SetPoint("TOPRIGHT",-2,-2)
    saved.notice.ignoreInLayout=true
    saved.notice:SetColorTexture(0.95,0.68,0.24,1); saved.notice:Hide()
    -- Skin the real hardware-click target; never synthesize a click on a restricted native button.
    return saved
end
-- One clock on our menu instead of permanent frame hooks on Blizzard buttons.
-- Restored or replaced buttons remain in the cache but no longer need updates.
local elapsed=0
local function updateMenuStatus(_,delta)
    elapsed=elapsed+delta
    if elapsed<.25 then return end
    elapsed=0
    if not A.active or not FS.db.actionBars.menu then return end
    for native,saved in pairs(A.menuButtons) do
        if saved.slot~=nil and not (native.IsForbidden and native:IsForbidden()) and native:IsShown() then
            local disabled=not native:IsEnabled()
            if saved.disabled~=disabled then
                saved.icon:SetDesaturated(disabled)
                saved.disabled=disabled
            end
            local notice=(native.HasNotification and native:HasNotification()) or (native.IsPulsing and native:IsPulsing()) or false
            notice=not not notice
            if saved.notice:IsShown()~=notice then saved.notice:SetShown(notice) end
        end
    end
end
-- Own the click targets for replacement windows. Native micro buttons retain
-- their scripts and are restored if their corresponding replacement is off.
local panels={CharacterMicroButton="Character",SpellbookMicroButton="Spellbook",TalentMicroButton="Talents",
    AchievementMicroButton="Achievements",QuestLogMicroButton="QuestLog",WorldMapMicroButton="WorldMap",
    SocialsMicroButton="Contacts",EJMicroButton="Journal",LFDMicroButton="Groups",PvPMicroButton="Battlegrounds",
    MainMenuMicroButton="GameMenu",
    GuildMicroButton="Guild",ProfessionMicroButton="Professions",CollectionsMicroButton="Collections"}
function A:PlacePanelButton(name,entry,enabled,position)
    self.panelButtons=self.panelButtons or {}
    local b=self.panelButtons[name]
    if not enabled then if b then b:Hide() end; return end
    if not b then
        b=CreateFrame("Button",nil,self.menuRoot,"BackdropTemplate"); self.panelButtons[name]=b
        if name=="Character" then self.characterButton=b end
        b:SetSize(36,36); b:SetBackdrop({bgFile=H.texture}); b:SetBackdropColor(0,0,0,0)
        b.icon=b:CreateTexture(nil,"OVERLAY"); b.icon:SetSize(31,31); b.icon:SetPoint("CENTER")
        FS:SetMenuIcon(b.icon,entry[2]); H:SetHelp(b,entry[3])
        b:HookScript("OnEnter",function() b:SetBackdropColor(.48,.4,.86,.22) end)
        b:HookScript("OnLeave",function() b:SetBackdropColor(0,0,0,0) end)
        FS.Widgets:ClickOnce(b,function()
            if name=="Character" then FS.modules.Character:ToggleWindow(1)
            else FS.GamePanels:Toggle(name) end
        end)
    end
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",self.menuRoot,"TOPLEFT",position*41,0); b:Show()
end
-- The client's layout manager can show the bottom micro bar again after
-- login or a layout change. Keep the hardware buttons used by FS2 on our
-- own bar and hide only the original container, leaving its anchors intact.
local function inside(frame,container)
    while frame and frame~=UIParent do
        if frame==container then return true end
        if not frame.GetParent or frame.IsForbidden and frame:IsForbidden() then break end
        frame=frame:GetParent()
    end
end
local function checkMenuContainer(container)
    if A.nativeMenuContainer~=container or not A.menuActive or A.menuHidePending then return end
    A.menuHidePending=true
    C_Timer.After(0,function()
        A.menuHidePending=nil
        if A.menuActive and A.active and FS.db.actionBars.menu then A:SyncMenuContainer() end
    end)
end
local function menuContainer(self)
    local container=self.menuActive and _G.MicroMenuContainer or nil
    if container and (container==UIParent or container==_G.MicroMenu or not container.IsShown
        or container.IsForbidden and container:IsForbidden() or inside(self.menuRoot,container)
        or inside(_G.BagsBar or _G.MainMenuBarBagButtons,container)) then return nil end
    return container
end
function A:SyncMenuContainer()
    if InCombatLockdown() then self.pending=true; return end
    local container=menuContainer(self)
    local previous=self.nativeMenuContainer
    if previous~=container then
        self.nativeMenuContainer=nil
        if previous and self.nativeMenuShown and not (previous.IsForbidden and previous:IsForbidden()) and not previous:IsShown() then
            previous:Show()
        end
        self.nativeMenuShown=nil
        if not container then return end
        self.nativeMenuContainer=container
        self.nativeMenuShown=container:IsShown()
        self.menuContainerHooks=self.menuContainerHooks or {}
        if not self.menuContainerHooks[container] then
            self.menuContainerHooks[container]=true
            container:HookScript("OnShow",checkMenuContainer)
        end
    end
    if container and container:IsShown() then container:Hide() end
end
function A:ApplyMenu()
    if InCombatLockdown() then self.pending=true; return end
    local enabled=self.active and FS.db.actionBars.menu
    if not enabled and not self.menuActive then return end
    self.menuActive=enabled
    local container=menuContainer(self)
    -- Forever exposes separate Spellbook and Talent buttons; its combined
    -- PlayerSpells button must not add a second route to the same panels.
    local combined=SpellbookMicroButton and TalentMicroButton and PlayerSpellsMicroButton
    if combined and not (combined.IsForbidden and combined:IsForbidden()) and
        (self.combinedOriginal or enabled and not (container and inside(combined,container))) then
        if not self.combinedOriginal then self.combinedOriginal={alpha=combined:GetAlpha(),mouse=combined:IsMouseEnabled()} end
        combined:SetAlpha(enabled and 0 or self.combinedOriginal.alpha)
        combined:EnableMouse(not enabled and self.combinedOriginal.mouse or false)
        if not enabled then self.combinedOriginal=nil end
    end
    local forever=FS.client and FS.client.isForever
    self.suppressedForeverButtons=self.suppressedForeverButtons or {}
    local omit={}
    if forever then
        omit.HousingMicroButton=true
        omit.EJMicroButton=true
        -- On Forever the achievement entry point opens the Legacy challenges.
        omit.AchievementMicroButton=LegacyMicroButton and not (LegacyMicroButton.IsForbidden and LegacyMicroButton:IsForbidden())
    end
    if not self.menuRoot then
        self.menuRoot=CreateFrame("Frame","ForeverSuiteMainMenu",UIParent,"SecureHandlerStateTemplate")
        self.menuRoot:SetSize(780,36); self.menuRoot:SetPoint("TOPLEFT",UIParent,"TOPLEFT",16,-16)
    end
    self.menuRoot:SetShown(enabled)
    if MicroMenu then
        for _,key in ipairs({"BorderArt","BackgroundArt","Background"}) do
            local region=MicroMenu[key]
            if region then
                if self.menuArt[region]==nil then self.menuArt[region]=region:GetAlpha() end
                region:SetAlpha(enabled and 0 or self.menuArt[region])
            end
        end
    end
    local position,hasNative=0,false
    if enabled and FS.GamePanels:Enabled("Spellbook") and FS.GamePanels:Enabled("Talents") then
        omit.PlayerSpellsMicroButton=true
    end
    for _,entry in ipairs(entries) do
        local native=_G[entry[1]]
        local name=panels[entry[1]]
        if name then
            local use=enabled and (name=="Character" and FS:IsModuleEnabled("Character") or FS.GamePanels:Enabled(name))
            self:PlacePanelButton(name,entry,use,position)
            if use then omit[entry[1]]=true; position=position+1 end
        end
        if native and native~=combined and not (native.IsForbidden and native:IsForbidden()) then
            local suppressed=self.suppressedForeverButtons[native]
            if enabled and omit[entry[1]] then
                if self.menuButtons[native] and self.menuButtons[native].slot~=nil then
                    self:PlaceMenuButton(native,entry,false)
                end
                -- Older clients may have free-standing buttons. Only those
                -- need individual suppression outside the native container.
                if not (container and inside(native,container)) then
                    if not suppressed then self.suppressedForeverButtons[native]={alpha=native:GetAlpha(),mouse=native:IsMouseEnabled()} end
                    native:SetAlpha(0); native:EnableMouse(false)
                end
            else
                if suppressed then
                    native:SetAlpha(suppressed.alpha); native:EnableMouse(suppressed.mouse)
                    self.suppressedForeverButtons[native]=nil
                end
                if enabled or self.menuButtons[native] then
                    self:PlaceMenuButton(native,entry,enabled,position)
                    if enabled then hasNative=true end
                    if enabled and native:IsShown() then position=position+1 end
                end
            end
        end
    end
    self:SyncMenuContainer()
    self.menuRoot:SetScript("OnUpdate",hasNative and updateMenuStatus or nil)
    if enabled then self.menuRoot:SetWidth(math.max(36,position*41-5)) else self.menuArt={} end
end
function A:PlaceMenuButton(native,entry,enabled,position)
    local saved=self:CreateMenuProxy(native,entry[2],entry[3])
    if enabled then
        if saved.slot==nil then
            saved.parent,saved.scale,saved.alpha=native:GetParent(),native:GetScale(),native:GetAlpha()
            saved.mouse,saved.width,saved.height=native:IsMouseEnabled(),native:GetWidth(),native:GetHeight()
            saved.points=H:SavePoints(native)
            for region in pairs(saved.art) do saved.art[region]=region:GetAlpha() end
        end
        saved.slot=position; self:EnforceMenuLayout(saved)
        native:SetAlpha(1); native:EnableMouse(true)
        self:HideMenuArt(saved)
        saved.icon:Show(); saved.border:Show()
    elseif saved.slot~=nil then
        saved.slot,saved.layoutDirty,saved.artDirty=nil,nil,nil
        native:SetParent(saved.parent); native:SetScale(saved.scale)
        native:SetAlpha(saved.alpha); native:EnableMouse(saved.mouse); native:SetSize(saved.width,saved.height)
        H:RestorePoints(native,saved.points)
        for region,alpha in pairs(saved.art) do region:SetAlpha(alpha) end
        saved.icon:Hide(); saved.border:Hide(); saved.notice:Hide()
    end
end
local function skinDividers(bar,saved)
    for _,key in ipairs({"HorizontalDividersPool","VerticalDividersPool"}) do
        local pool=bar[key]
        if pool and pool.EnumerateActive then
            for divider in pool:EnumerateActive() do
                if saved.art[divider]==nil then saved.art[divider]=divider:GetAlpha() end
                divider:SetAlpha(0)
            end
        end
    end
end
function A:ApplyBagBar()
    if InCombatLockdown() then self.pending=true; return end
    local bar=BagsBar or MainMenuBarBagButtons
    if not self.active then
        local saved=bar and self.originals[bar]
        if saved and not (bar.IsForbidden and bar:IsForbidden()) then
            H:RestorePoints(bar,saved.points); bar:SetScale(saved.scale)
        end
        for b,skin in pairs(self.bagSkins or {}) do
            if not (b.IsForbidden and b:IsForbidden()) then
                for r,alpha in pairs(skin.regions) do
                    local current=r:GetAlpha()
                    if H:Safe(current) and current==0 and H:Safe(alpha) then r:SetAlpha(alpha) end
                end
                for r,font in pairs(skin.fonts) do
                    FS:ReleaseFont(r); r.fsFontModule=nil
                    if font[1] then r:SetFont(unpack(font)) end
                end
                skin.regions,skin.fonts={},{}
            end
        end
        return
    end
    if not bar or (bar.IsForbidden and bar:IsForbidden()) then return end
    local saved=self:Remember(bar)
    bar:ClearAllPoints(); bar:SetPoint("BOTTOMRIGHT",UIParent,"BOTTOMRIGHT",-16,16); bar:SetScale(1)
    for _,key in ipairs({"BorderArt","BackgroundArt","Background","EndCaps","NineSlice"}) do
        local region=bar[key]
        if region then
            if saved.art[region]==nil then saved.art[region]=region:GetAlpha() end
            region:SetAlpha(0)
        end
    end
    self.dividerHooks=self.dividerHooks or {}
    if bar.UpdateDividers and not self.dividerHooks[bar] then
        self.dividerHooks[bar]=true; hooksecurefunc(bar,"UpdateDividers",function()
            local current=self.originals[bar]
            if not self.active or not current or current.dividersPending then return end
            current.dividersPending=true
            C_Timer.After(0,function()
                current.dividersPending=false
                if not self.active or self.originals[bar]~=current then return end
                if not InCombatLockdown() then skinDividers(bar,current) else self.pending=true end
            end)
        end)
    end
    skinDividers(bar,saved)
    self:AnchorGearIndicator()
    self.bagSkins=self.bagSkins or {}
    local buttons={}; local seen={}
    local function add(b) if b and not seen[b] then seen[b]=true; buttons[#buttons+1]=b end end
    for _,name in ipairs({"MainMenuBarBackpackButton","CharacterBag0Slot","CharacterBag1Slot","CharacterBag2Slot","CharacterBag3Slot","CharacterReagentBag0Slot","KeyRingButton","BagBarExpandToggle"}) do add(_G[name]) end
    if MainMenuBarBagManager and MainMenuBarBagManager.EnumerateBagButtons then
        for _,b in MainMenuBarBagManager:EnumerateBagButtons() do add(b) end
    end
    for _,b in ipairs(buttons) do
        if b and not (b.IsForbidden and b:IsForbidden()) then
            local skin=self.bagSkins[b]
            if not skin then
                skin={regions={},fonts={}}; self.bagSkins[b]=skin
                skin.border=self:CreateDecoration(b)
                skin.border.ignoreInLayout=true
                skin.border:SetAllPoints(b); skin.border:SetFrameLevel(math.max(0,b:GetFrameLevel()-1)); skin.border:EnableMouse(false)
            end
            if not next(skin.regions) then
                for _,key in ipairs({"NormalTexture","SlotArt","SlotBackground","Border","IconBorder","Background","BorderArt","BackgroundArt"}) do
                    local r=b[key]; if r then skin.regions[r]=r:GetAlpha() end
                end
                local normal=b.GetNormalTexture and b:GetNormalTexture(); if normal then skin.regions[normal]=normal:GetAlpha() end
            end
            if b.GetRegions then
                for _,r in ipairs({b:GetRegions()}) do
                    local layer=r.GetDrawLayer and r:GetDrawLayer()
                    if r~=b.icon and r~=b.Icon and r.GetObjectType and r:GetObjectType()=="Texture" and (layer=="BACKGROUND" or layer=="BORDER") then
                        if skin.regions[r]==nil then skin.regions[r]=r:GetAlpha() end
                    end
                end
            end
            self:SetDecorationShown(skin.border,self.active)
            self:StyleTile(skin.border,FS.db.actionBars.style,false)
            for _,key in ipairs({"Count","HotKey"}) do
                local text=b[key]
                if text and text.GetFont then
                    if not skin.fonts[text] then skin.fonts[text]={text:GetFont()} end
                    text.fsFontModule="ActionBars"; FS:ApplyFont(text)
                end
            end
            for r in pairs(skin.regions) do r:SetAlpha(0) end
            -- Do not replace or crop the original bag icon.
        end
    end
end

function A:AnchorGearIndicator()
    local G=FS.modules.Gear; local bar=BagsBar or MainMenuBarBagButtons
    if G and G.indicator and bar and not FS.db.layout.frames.GearButton then
        G.indicator:ClearAllPoints(); G.indicator:SetPoint("RIGHT",bar,"LEFT",-10,0)
    end
end
