local _,FS=...
local H,B,T=FS.HUD,FS.modules.Bags,FS.Tools
local P={views={}}
FS.GamePanels=P
local View={}
View.__index=View
local header="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Header.png"

function P:Register(key,def)
    self.views[key]=setmetatable({name=key,def=def,id="GamePanel"..key,tabs={}},View)
end
-- A service may only become available after its opening event loads the
-- Blizzard UI. Subscribe by preference, then check availability at use time.
function P:Configured(name)
    local v=self.views[name]
    if not v or not FS.db or FS.db.extras and FS.db.extras.nativeWindows==false then return false end
    if v.def.owner and not FS:IsModuleEnabled(v.def.owner) then return false end
    local option=v.def.option or name=="Guild" and "styleWindow"
    if option and FS.Compatibility:WindowOption(v.def.owner,option,FS.modules[v.def.owner]:Data()[option])==false then return false end
    if name=="WorldMap" and FS.Layout:IsExternallyManaged("WorldMapFrame") and not FS.Compatibility.fsWorldMap then return false end
    if name=="QuestLog" and FS.Compatibility.featureOff.questlog then return false end
    return true
end
function P:Enabled(name)
    if not self:Configured(name) then return false end
    local v=self.views[name]
    if v.def.available and not v.def.available() then return false end
    if v.def.ready and not v.def.ready() then return false end
    return true
end
function P:Label(parent,text,x,y,w,size,max,bold)
    local f=H:Label(parent,text,x,-y,w)
    if bold then f.fsFace=FS.boldFont end
    f.fsFontLimit=max or 18; FS:ApplyFont(f,size or 13,"")
    f:SetWordWrap(false)
    return f
end
function P:Button(host,title,x,y,w,fn)
    local b=H:Button(host,title,x,-y,w,fn)
    b.fsLabel.fsFontLimit=15; FS:ApplyFont(b.fsLabel,13,"")
    B:StorageSkin(b,"button")
    return b
end
local function fit(f,scale)
    return math.max(.1,math.min(scale,(UIParent:GetWidth()-24)/f:GetWidth(),(UIParent:GetHeight()-24)/f:GetHeight()))
end
function View:Fit()
    if InCombatLockdown() or not self.frame then return end
    if self.frame.fsEmbeddedInConfig then FS:FitDockedTool(self.frame); return end
    if P:PairBags(self) then return end
    if FS.Layout:ScreenPosition(self.id) then FS.Layout:Apply(self.id)
    else self.frame:SetScale(fit(self.frame,1)) end
end
function View:Build()
    local d=self.def
    local f=CreateFrame("Frame","ForeverSuiteGamePanel"..self.name,UIParent,"SecureHandlerStateTemplate,BackdropTemplate")
    self.frame=f; f:Hide(); f:SetSize(912,632); f:SetPoint("CENTER",UIParent,"CENTER",0,0)
    f:SetFrameStrata("DIALOG"); f:SetMovable(true); f:EnableMouse(true); f:SetClampedToScreen(true)
    f.fsFitScale=fit; f.fsSuiteStyle=true; f.fsFontModule=d.owner or "Character"
    B:StorageSkin(f,"panel")
    f:SetAttribute("_onstate-combat","if newstate == 'combat' then self:Hide() end")
    if RegisterStateDriver then RegisterStateDriver(f,"combat",FS.L.M_BAGS_COMBAT_COMBAT_PEACE) end
    if UISpecialFrames then UISpecialFrames[#UISpecialFrames+1]=f:GetName() end
    local scene=f:CreateTexture(nil,"BACKGROUND",nil,3)
    scene:SetPoint("TOPLEFT",1,-1); scene:SetSize(910,78); scene:SetTexture(header)
    scene:SetTexCoord(.01,.99,.155,.323); scene:SetAlpha(.56)
    self.rail=f:CreateTexture(nil,"ARTWORK"); self.rail:SetPoint("TOPLEFT",1,-1); self.rail:SetSize(3,78)
    self.line=f:CreateTexture(nil,"ARTWORK"); self.line:SetPoint("TOPLEFT",1,-79); self.line:SetSize(910,1)
    local seal=f:CreateTexture(nil,"ARTWORK"); seal:SetPoint("TOPLEFT",15,-13); seal:SetSize(54,54)
    seal:SetTexture(H.eclipseArt.."Seal.png")
    self.title=P:Label(f,d.title,82,10,530,23,26)
    self.title.fsFace=FS.displayFont; FS:ApplyFont(self.title,23,"")
    self.subtitle=P:Label(f,"",82,45,560,13,17,true)
    self.badge=P:Label(f,"",660,30,192,14,17,true); self.badge:SetJustifyH("RIGHT")
    local drag=CreateFrame("Frame",nil,f); drag:SetSize(831,74); drag:SetPoint("TOPLEFT",8,-2)
    drag:EnableMouse(true); drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart",function()
        if not InCombatLockdown() and not f.fsEmbeddedInConfig and not self.bags then f.fsDirectDragging=true; f:StartMoving() end
    end)
    drag:SetScript("OnDragStop",function()
        if InCombatLockdown() or not f.fsDirectDragging then return end
        f:StopMovingOrSizing(); f.fsDirectDragging=nil; FS.Layout:Save(self.id,f)
    end)
    f.close=FS.Eclipse:Close(f,function() self:Close() end)
    if P:ClientFrame(self) then
        local b=P:Button(f,"WoW",777,23,56,function() P:Native(self) end)
        b:SetFrameLevel(drag:GetFrameLevel()+2)
        H:SetHelp(b,"Use the game controls for this window. FS2 returns next time.")
        self.badge:ClearAllPoints(); self.badge:SetPoint("TOPLEFT",564,-30); self.badge:SetWidth(201)
        self.clientButton=b
    end
    self.nav=CreateFrame("Frame",nil,f,"BackdropTemplate"); self.nav:SetPoint("TOPLEFT",16,-88); self.nav:SetSize(880,46)
    B:StorageSkin(self.nav,"header")
    self.host=CreateFrame("Frame",nil,f,"BackdropTemplate"); self.host:SetPoint("TOPLEFT",16,-144); self.host:SetSize(880,472)
    B:StorageSkin(self.host,"section")
    self.events=CreateFrame("Frame")
    self.events:SetScript("OnEvent",function(_,event,...)
        if not self:IsShown() or InCombatLockdown() then return end
        if event=="UI_SCALE_CHANGED" or event=="DISPLAY_SIZE_CHANGED" then self:Fit(); return end
        if d.event and d.event(self,event,...)==false then return end
        self:Refresh()
    end)
    f:SetScript("OnHide",function()
        self.pending=nil
        if P.active==self then P.active=nil end
        self:Watch(false)
        if InCombatLockdown() then
            self.deferred=true
            if P.service and P.service.name==self.name then P.service.restore=true end
        else self:Release() end
    end)
    FS.Layout:Register(self.id,f,d.title)
end
function View:IsShown() return self.frame and self.frame:IsShown() or false end
function View:Close()
    if self:IsShown() and not InCombatLockdown() then self.frame:Hide() end
end
function View:Watch(enable)
    for _,event in ipairs(self.def.events or {}) do FS:SetClientEventEnabled(self.events,event,enable) end
    FS:SetClientEventEnabled(self.events,"DISPLAY_SIZE_CHANGED",enable)
    FS:SetClientEventEnabled(self.events,"UI_SCALE_CHANGED",enable)
end
function View:Release()
    self.deferred=nil
    P:UnpairBags(self)
    P:EndInteraction(self)
    if self.frame.fsDirectDragging then self.frame:StopMovingOrSizing(); self.frame.fsDirectDragging=nil end
    if FS.Context then FS.Context:HideHost(self.frame) end
    if self.def.leave then self.def.leave(self) end
    if self.name=="Professions" and P.EndSession then P:EndSession() end
    GameTooltip:Hide()
end
function View:Paint(p)
    self.rail:SetColorTexture(unpack(p.accent)); self.line:SetColorTexture(unpack(p.border))
    self.subtitle:SetTextColor(unpack(p.secondary)); self.badge:SetTextColor(unpack(p.accent))
    for _,b in ipairs(self.tabs) do
        if b.key then
            local selected=b.key==self.page.key
            B:StorageHighlight(b,selected,false)
            b.rule:SetColorTexture(unpack(p.accent)); b.rule:SetShown(selected)
            if selected then b.fsLabel:SetTextColor(unpack(p.accent)) else b.fsLabel:SetTextColor(.94,.94,1) end
        end
    end
end
function View:Render(key)
    if not self:IsShown() or InCombatLockdown() then return end
    self.pending=nil
    local d=self.def
    local pages=d.pages(self)
    if not pages or not pages[1] then pages={{key="empty",title=d.title}} end
    key=key or (self.page and self.page.key)
    local selected=pages[1]
    local stride=math.floor(872/#pages)
    for i,entry in ipairs(pages) do
        if entry.key==key then selected=entry end
        local b=self.tabs[i]
        if not b then
            b=P:Button(self.nav,"",0,0,100,function(button) self:Select(button.key) end)
            self.tabs[i]=b
            b.image=b:CreateTexture(nil,"ARTWORK"); b.image:SetSize(22,22); b.image:SetPoint("LEFT",9,0)
            b.fsLabel:ClearAllPoints(); b.fsLabel:SetPoint("LEFT",38,0); b.fsLabel:SetJustifyH("LEFT"); b.fsLabel:SetWordWrap(false)
            b.rule=b:CreateTexture(nil,"OVERLAY"); b.rule:SetPoint("BOTTOMLEFT",2,1); b.rule:SetPoint("BOTTOMRIGHT",-2,1); b.rule:SetHeight(2)
        end
        b.key=entry.key; b:SetText(entry.title); b:SetSize(stride-4,38); b.fsLabel:SetWidth(stride-49)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",6+(i-1)*stride,-4)
        if entry.texture or type(entry.icon)=="number" then
            FS:ClearMenuIcon(b.image); b.image:SetTexture(entry.texture or entry.icon); b.image:SetTexCoord(.07,.93,.07,.93)
        else FS:SetMenuIcon(b.image,entry.icon or d.icon) end
        H:SetHelp(b,entry.title); b:Show()
    end
    for i=#pages+1,#self.tabs do self.tabs[i].key=nil; self.tabs[i]:Hide() end
    self.page=selected; self.pages=pages
    self.subtitle:SetText(selected.summary or d.summary or selected.title)
    if self.clientButton then self.clientButton:SetShown(P:HasClient(self)) end
    self.badge:SetText(T:Text(T:Call(UnitName,"player")))
    self:Paint(FS.Themes:Palette())
    d.custom(self,self.host,selected)
end
-- A later data update must not leave the original NPC interaction invisible.
function View:RenderUpdate(key)
    if not P:HasSession(self.name) then return self:Render(key) end
    local ok,message=pcall(self.Render,self,key)
    if not ok then
        P:Native(self)
        FS:Print("Using game controls for "..self.name..". "..T:Text(message))
    end
end
function View:Select(key) self:RenderUpdate(key) end
function View:Refresh()
    if not self:IsShown() or self.pending then return end
    local token={}
    self.pending=token
    C_Timer.After(.08,function() if self.pending==token then self:RenderUpdate() end end)
end
function P:Show(name,key,inCenter)
    if not self:Enabled(name) or InCombatLockdown() then return false end
    local v=self.views[name]
    local service=self:IsInteraction(name)
    if service and not self:HasSession(name) then return false end
    if not v.frame then v:Build() end
    -- Links followed inside a tool (e.g. quest -> map) stay in the same
    -- workspace. Keyboard shortcuts and NPC interactions have their own UI.
    local center=FS.window
    if inCenter==nil then inCenter=center and center:IsShown() and center.embeddedPage end
    if v.deferred then v:Release() end
    self.opening=name
    local opening
    if inCenter and not service then
        opening=not v:IsShown()
        if not FS:ShowToolPage(v.frame,v.def.title,true) then self.opening=nil; return false end
    else
        FS:CloseOtherWindows(v.frame)
        opening=not v:IsShown()
        if opening then v:Fit(); v.frame:Show() end
    end
    self.opening=nil
    self.active=v
    if opening then
        v.page=nil; v:Watch(true)
        if v.def.onOpen then v.def.onOpen(v) end
    end
    if v.def.route then key=v.def.route(v,key) end
    v:Render(key)
    return true
end
function P:Toggle(name,key)
    local v=self.views[name]
    if not v or InCombatLockdown() or not self:Enabled(name) then return end
    if key=="pet" and name=="Spellbook" then
        local api=_G.C_SpellBook
        local count=T:Call(api and api.HasPetSpells or _G.HasPetSpells)
        if not T:Number(count) or count<1 then return end
    elseif key and name=="Collections" then
        local available=false
        for _,entry in ipairs(v.def.pages(v)) do if entry.key==key then available=true; break end end
        if not available then return end
    end
    if v:IsShown() and (not key or v.page and v.page.key==key) then v:Close()
    else self:Show(name,key,false) end
end
function P:CloseOther(keep,host)
    local v=self.active
    if v and v.frame~=keep and v.frame~=host and not self:IsCompanion(v,keep,host) then v:Close() end
    local request=self.pendingService
    if request and keep and keep~=request.frame and keep~=FS.modules.Bags.window and keep~=self.views[request.name].frame then
        self.pendingService=nil
    end
    -- A new foreground choice wins over an earlier trade event, even when
    -- the client has not created its native frame yet.
    if self.tradeToken then
        local panel=self.views.Professions.frame
        if not panel or (keep~=panel and host~=panel) then self:EndSession() end
    end
end
