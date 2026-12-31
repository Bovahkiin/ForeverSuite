local _, FS = ...
local L={targets={},handles={}}; FS.Layout=L
function L:Placements()
    return self.draft or FS.db.layout.frames
end
function L:IsExternallyManaged(id)
    if id~="WorldMapFrame" then return false end
    local map=FS.modules.Map
    return map and map.GetOpenMapAPI and map:GetOpenMapAPI()~=nil or false
end
-- Layout hooks survive module switches. They must be passive while another
-- addon owns a native frame, including a temporarily reparented minimap.
local nativeOwners={Chat="Chat",Minimap="Map",BagsBar="ActionBars",DamageMeter="Combat"}
function L:CanPosition(id)
    if self:IsExternallyManaged(id) then return false end
    if FS.Compatibility.featureOff.meter and (id=="DamageMeter" or id:match("^DamageMeter:")) then return false end
    local t=self.targets[id]
    if not t or not t.owner then return true end
    if (t.frame.IsForbidden and t.frame:IsForbidden()) or not FS:IsModuleEnabled(t.owner) then return false end
    if id=="Minimap" and t.frame:GetParent()~=t.parent then return false end
    if t.window then
        if FS.db.extras and FS.db.extras.nativeWindows==false then return false end
        if t.window[5] and not FS.db[FS.modules[t.owner].key][t.window[5]] then return false end
    end
    return true
end
function L:SyncNativeTargets()
    if self.applying or self.active or InCombatLockdown() then return end
    for id,t in pairs(self.targets) do
        if t.owner and not self:IsExternallyManaged(id) then
            local f=t.frame
            if not (f.IsForbidden and f:IsForbidden()) and (id~="Minimap" or f:GetParent()==t.parent) then
                if self:CanPosition(id) then
                    if t.suspended then t.suspended=nil; self:Apply(id) end
                else
                    t.suspended=true
                    local applied=t.applied
                    if applied then
                        t.applied=nil
                        local point,relative,anchor,x,y=f:GetPoint()
                        if f:GetNumPoints()==1 and point=="CENTER" and relative==UIParent and anchor=="BOTTOM"
                            and x==applied.x and y==applied.y and f:GetScale()==applied.scale then
                            self:RestoreTarget(id,true)
                        end
                    end
                end
            end
        end
    end
end
function L:QueueApply(id)
    if not self:CanPosition(id) then return end
    local target=self.targets[id]
    local native=target and FS.WindowManager and FS.WindowManager.native[target.frame]
    if (id=="CommunitiesFrame" or id=="GuildFrame") and native and native.placing then return end
    if (id=="CommunitiesFrame" or id=="GuildFrame") and target and FS.WindowManager
        and FS.WindowManager:StabilizeGuild(target.frame) then return end
    self.queued=self.queued or {}
    if self.queued[id] then return end; self.queued[id]=true
    C_Timer.After(0,function() self.queued[id]=nil; self:Apply(id) end)
end
function L:Register(id,frame,title,window)
    if self:IsExternallyManaged(id) then return end
    if FS.modules.ActionBars and FS.modules.ActionBars:IsNativeBar(id) then return end
    if not frame or (self.targets[id] and self.targets[id].frame==frame) then return end
    if self.targets[id] then FS.Visibility:Detach(id) end
    if frame.IsForbidden and frame:IsForbidden() then return end
    local owner=window and window[2] or nativeOwners[id] or (id:match("^DamageMeter:") and "Combat")
    self.targets[id]={frame=frame,title=title or id,points=FS.HUD:SavePoints(frame),scale=frame:GetScale(),
        owner=owner,window=window,parent=frame:GetParent()}
    if owner and not self:CanPosition(id) then self.targets[id].suspended=true end
    FS.Visibility:Attach(id)
    if self:IsFitted(id) then self.fit=nil; self:QueueFit() end
    self.hookedFrames=self.hookedFrames or setmetatable({},{__mode="k"})
    if not self.hookedFrames[frame] then
        self.hookedFrames[frame]=id
        frame:HookScript("OnShow",function() self:QueueApply(self.hookedFrames[frame]) end)
        self:WatchSize(id,frame)
        hooksecurefunc(frame,"SetPoint",function() if not self.applying then self:QueueApply(self.hookedFrames[frame]) end end)
        if id=="Minimap" then hooksecurefunc(frame,"SetScale",function() if not self.applying then self:QueueApply(self.hookedFrames[frame]) end end) end
    else
        self.hookedFrames[frame]=id
    end
    self:Apply(id)
end
function L:Apply(id)
    if self.applying or InCombatLockdown() or not FS.db then return end
    if not self:CanPosition(id) then return end
    if FS.modules.ActionBars and FS.modules.ActionBars:IsNativeBar(id) then return end
    local target=self.targets[id]; local saved=self:ScreenPosition(id)
    if not target or not saved then return end
    if (id=="MainMenu" or id=="BagsBar" or id:find("Bar")) and not FS:IsModuleEnabled("ActionBars") then return end
    local f=target.frame
    if f.fsContextHost or f.fsEmbeddedInConfig then return end
    if f.fsDirectDragging or f.fsCharacterPair or f.fsServicePair then return end
    if id=="ControlCenter" and f==FS.window and FS.LayoutConfigText then FS:LayoutConfigText(); return end
    local scale=saved.scale or 1
    if f.fsFitScale then scale=f:fsFitScale(scale) end
    local parent=f:GetParent() or UIParent
    local ratio=parent:GetEffectiveScale()*scale/UIParent:GetEffectiveScale()
    local halfWidth=math.min(UIParent:GetWidth()/2,f:GetWidth()*ratio/2)
    local halfHeight=math.min(UIParent:GetHeight()/2,(id=="SwingTimer" and 66 or f:GetHeight())*ratio/2)
    -- The client can report a temporary smaller viewport during startup.
    -- Constrain the visual only; restoring must never rewrite saved positions.
    local centerX=math.max(-UIParent:GetWidth()/2+halfWidth,math.min(UIParent:GetWidth()/2-halfWidth,saved.x))
    local centerY=math.max(halfHeight,math.min(UIParent:GetHeight()-halfHeight,saved.y))
    -- Saved centers are UIParent units. SetPoint offsets use the scaled
    -- frame's units, so convert them before anchoring the resized frame.
    local offsetX,offsetY=centerX/ratio,centerY/ratio
    local point,relative,anchor,x,y=f:GetPoint()
    if f:GetNumPoints()==1 and point=="CENTER" and relative==UIParent and anchor=="BOTTOM" and x==offsetX and y==offsetY and f:GetScale()==scale then return end
    if target.owner and not target.applied then
        target.points=FS.HUD:SavePoints(f); target.scale=f:GetScale()
    end
    self:RememberPreview(id)
    self.applying=true
    local ok,err=pcall(function()
        f:SetScale(scale); f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"BOTTOM",offsetX,offsetY)
    end)
    self.applying=false
    if not ok then error(err,0) end
    if target.owner then
        -- Native frames may round the requested offsets at fractional UI scales.
        local _,_,_,actualX,actualY=f:GetPoint()
        target.applied={x=actualX,y=actualY,scale=f:GetScale()}
    end
    if id=="Unit:player" then FS.modules.UnitFrames:ApplyPetDefault()
    elseif id=="Unit:target" then FS.modules.UnitFrames:ApplyTargetTargetDefault() end
end
function L:ConstrainSaved(id)
    if self:IsExternallyManaged(id) then return end
    if not self.draft and self:IsFitted(id) then return end
    local target=self.targets[id]; local saved=self:Placements()[id]
    if not target or not saved then return end
    local f=target.frame; local parent=f:GetParent() or UIParent
    local scale=saved.scale or 1; if f.fsFitScale then scale=f:fsFitScale(scale) end
    local ratio=parent:GetEffectiveScale()*scale/UIParent:GetEffectiveScale()
    local halfWidth=math.min(UIParent:GetWidth()/2,f:GetWidth()*ratio/2)
    local halfHeight=math.min(UIParent:GetHeight()/2,f:GetHeight()*ratio/2)
    saved.x=math.max(-UIParent:GetWidth()/2+halfWidth,math.min(UIParent:GetWidth()/2-halfWidth,saved.x))
    saved.y=math.max(halfHeight,math.min(UIParent:GetHeight()-halfHeight,saved.y))
end
function L:ApplyAll()
    self.fit,self.fitSource=nil,nil
    self:SyncNativeTargets()
    for id in pairs(self.targets) do self:Apply(id) end
    FS.modules.UnitFrames:ApplyPetDefault()
    FS.modules.UnitFrames:ApplyTargetTargetDefault()
end
-- Only move our own menu, never the game's meter or protected action bars.
function L:AvoidMeterOverlap()
    if self.active or self.applying or InCombatLockdown() or not FS.db or not FS:IsModuleEnabled("ActionBars") or not FS.db.actionBars.menu then return end
    if self:IsFitted("MainMenu") and self:IsFitted("DamageMeter:1") then return end
    local menu=FS.modules.ActionBars.menuRoot
    if not menu or not menu:IsShown() then return end
    local function bounds(f)
        if not f or not f.GetRect or not f:IsShown() or (f.IsForbidden and f:IsForbidden()) then return end
        local x,y,w,h=FS.Tools:Call(f.GetRect,f)
        if not FS.Tools:Number(x) or not FS.Tools:Number(y) or not FS.Tools:Number(w) or not FS.Tools:Number(h) or w<=0 or h<=0 then return end
        local scale=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
        return x*scale,y*scale,w*scale,h*scale
    end
    local seen,meters={},{}
    local function add(f) if f and not seen[f] then seen[f]=true; meters[#meters+1]=f end end
    if DamageMeter and DamageMeter.ForEachSessionWindow and DamageMeter.windowDataList then DamageMeter:ForEachSessionWindow(add) end
    for i=1,5 do add(_G["DamageMeterSessionWindow"..i]) end
    if #meters==0 then add(DamageMeter) end
    if #meters==0 then return end
    local x,y,w,h=bounds(menu); if not x then return end
    local changed=false
    for _,meter in ipairs(meters) do
        local mx,my,mw,mh=bounds(meter)
        if mx and mh<UIParent:GetHeight()/2 and x<mx+mw+12 and x+w>mx-12 and y<my+mh+12 and y+h>my-12 then
            local below=my-12-h
            if below>=8 then y=below
            else x=math.min(UIParent:GetWidth()-w-8,mx+mw+12) end
            changed=true
        end
    end
    if changed then
        local position={x=x+w/2-UIParent:GetWidth()/2,y=y+h/2,scale=menu:GetScale()}
        FS.db.layout.frames.MainMenu=self:ReferencePosition("MainMenu",position)
        self.fit=nil
        self:Apply("MainMenu")
    end
end
function L:Collect()
    local U,A=FS.modules.UnitFrames,FS.modules.ActionBars
    for _,unit in ipairs({"player","target","targettarget","focus","pet"}) do
        local label=unit=="player" and "Player" or unit=="target" and "Target" or unit=="targettarget" and "Target of Target" or unit=="pet" and "Pet" or "Focus"
        self:Register("Unit:"..unit,U.frames[unit],label)
    end
    for kind,header in pairs(U.groups or {}) do self:Register("UnitGroup:"..kind,header,kind=="party" and "Party" or "Raid") end
    for _,name in ipairs({"MainActionBar","MainMenuBar","MultiBarBottomLeft","MultiBarBottomRight","MultiBarLeft","MultiBarRight","StanceBar","PetActionBar","BagsBar"}) do
        if not (name=="MainMenuBar" and MainActionBar) then self:Register(name,_G[name],name) end
    end
    self:Register("Chat",_G.ChatFrame1,"Chat")
    local minimap=MinimapCluster and MinimapCluster.SetScale and MinimapCluster or Minimap
    self:Register("Minimap",minimap,"Minimap")
    self:Register("MainMenu",A.menuRoot,"Main Menu")
    self:Register("CharacterInfo",FS.modules.Character.root,"Character Info")
    self:Register("ControlCenter",FS.window,"Control Center")
    self:Register("Bags",FS.modules.Bags.window,"Inventory")
    self:Register("Gear",FS.modules.Gear.window,"Gear Overview")
    self:Register("GearButton",FS.modules.Gear.indicator,"Gear Button")
    self:Register("Vendor",FS.modules.Vendor.window,"Vendor & Junk")
    self:Register("JunkReview",FS.modules.Vendor.saleReview,"Junk Review")
    if FS.modules.Combat and FS.modules.Combat.SwingEnabled and FS.modules.Combat:SwingEnabled() then
        FS.modules.Combat:EnsureSwingFrame()
    end
end
function L:UpdateGrid()
    local f=self.overlay; if not f then return end
    f.gridLines=f.gridLines or {}
    local count=0
    local r,g,b=FS.Themes:Accent()
    if f.centerVertical then
        f.centerVertical:SetColorTexture(r,g,b,.65)
        f.centerHorizontal:SetColorTexture(r,g,b,.65)
    end
    local grid=self.draftGrid or FS.db.layout.grid or 32
    for _,axis in ipairs({"vertical","horizontal"}) do
        local half=(axis=="vertical" and UIParent:GetWidth() or UIParent:GetHeight())/2
        for step=-math.floor(half/grid),math.floor(half/grid) do
            if step~=0 then
                count=count+1
                local line=f.gridLines[count]
                if not line then line=f:CreateTexture(nil,"BACKGROUND"); f.gridLines[count]=line end
                line:SetColorTexture(r,g,b,.14)
                line:ClearAllPoints(); line:SetSize(1,1)
                if axis=="vertical" then
                    line:SetPoint("TOP",f,"TOP",step*grid,0); line:SetPoint("BOTTOM",f,"BOTTOM",step*grid,0)
                else
                    line:SetPoint("LEFT",f,"LEFT",0,step*grid); line:SetPoint("RIGHT",f,"RIGHT",0,step*grid)
                end
                line:Show()
            end
        end
    end
    for i=count+1,#f.gridLines do f.gridLines[i]:Hide() end
end
function L:CreateGrid()
    if self.overlay then self:UpdateGrid(); return end
    local H=FS.HUD; local f=CreateFrame("Frame","ForeverSuiteMoveFrames",UIParent,"BackdropTemplate"); self.overlay=f
    f:SetAllPoints(); f:SetFrameStrata("DIALOG"); f:EnableMouse(false)
    f:SetScript("OnSizeChanged",function() L:UpdateGrid() end)
    f.centerVertical=f:CreateTexture(nil,"ARTWORK")
    f.centerVertical:SetWidth(2)
    f.centerVertical:SetPoint("TOP",f,"TOP",0,0)
    f.centerVertical:SetPoint("BOTTOM",f,"BOTTOM",0,0)
    f.centerHorizontal=f:CreateTexture(nil,"ARTWORK")
    f.centerHorizontal:SetHeight(2)
    f.centerHorizontal:SetPoint("LEFT",f,"LEFT",0,0)
    f.centerHorizontal:SetPoint("RIGHT",f,"RIGHT",0,0)
    self:UpdateGrid()
    local toolbar=CreateFrame("Frame",nil,f,"BackdropTemplate"); FS.Eclipse:Surface(toolbar,"window")
    f.toolbar=toolbar; toolbar:SetSize(760,112); toolbar:SetPoint("TOP",0,-120); toolbar:EnableMouse(true)
    f.studioIcon=FS.Eclipse:Icon(toolbar,"Layout",22)
    f.studioIcon:SetPoint("TOPLEFT",12,-12)
    f.studioTitle=H:Label(toolbar,"Layout Studio",46,-12,702,"ForeverSuiteFontLarge")
    f.toolbarHint=H:Label(toolbar,"",12,-45,736)
    f.toolbarHint:SetTextColor(.69,.7,.8)
    f.save=H:Button(toolbar,"Save",12,-30,132,function() self:SaveChanges(false) end)
    f.done=H:Button(toolbar,"Save & close",154,-30,132,function() self:SaveChanges(true) end)
    f.snap=H:Button(toolbar,"",296,-30,142,function() self.draftSnap=not self.draftSnap; self:RecordEdit() end)
    f.reset=H:Button(toolbar,"Reset positions",448,-30,142,function() self:Reset() end)
    f.close=H:Button(toolbar,"Cancel",600,-30,148,function()
        self:Stop(); FS:ShowConfig()
    end)
    f.selection=H:Label(toolbar,"Click a handle for alignment tools.",12,-98,736)
    -- Action bars are protected Blizzard frames, so they are moved in Edit Mode, not here.
    f.actionBars=H:Button(toolbar,"Action bars: Edit Mode",12,-66,220,function()
        local A=FS.modules.ActionBars; if A and A.OpenNativeLayout then A:OpenNativeLayout() end
    end)
    f.center=H:Button(toolbar,"Center selected frame",12,-110,234,function() self:AlignSelected("center") end)
    f.below=H:Button(toolbar,"Below player frame",262,-110,234,function() self:AlignSelected("below") end)
    f.restore=H:Button(toolbar,"Restore this frame",512,-110,234,function() self:AlignSelected("restore") end)
    f.sameHeight=H:Button(toolbar,"Align to same height",12,-150,234,function() self:AlignSelected("height") end)
    f.leftEdges=H:Button(toolbar,"Align left edges",262,-150,234,function() self:AlignSelected("left") end)
    f.mirror=H:Button(toolbar,"Mirror player / target",512,-150,234,function() self:AlignSelected("mirror") end)
    FS.Eclipse:StyleButton(f.save,"Check")
    FS.Eclipse:Selected(f.done,true)
    FS.Eclipse:StyleButton(f.actionBars,"Layout")
    self:CreateStudioControls()
    self:CreatePairControls(f)
    self:CreateEditControls(f)
    f:Hide(); UISpecialFrames[#UISpecialFrames+1]="ForeverSuiteMoveFrames"
    f:SetScript("OnHide",function() if self.active then self:Stop() end end)
end
function L:UpdateToolbar()
    local f=self.overlay; if not f then return end
    f.snap:SetText("Snap to grid")
    FS.Eclipse:Toggle(f.snap,not not self.draftSnap)
    local y=18+math.max(22,FS.HUD:TextHeight(f.studioTitle,702,2))
    f.toolbarHint:ClearAllPoints(); f.toolbarHint:SetPoint("TOPLEFT",12,-y)
    y=y+FS.HUD:TextHeight(f.toolbarHint,736,2)+16
    local height=0
    for _,b in ipairs({f.save,f.done,f.snap,f.reset,f.close}) do
        local point={b:GetPoint()}; b:ClearAllPoints(); b:SetPoint("TOPLEFT",point[4] or point[2],-y)
        height=math.max(height,FS.HUD:FitButton(b,3))
    end
    y=y+height+10
    if f.actionBars then
        f.actionBars:ClearAllPoints(); f.actionBars:SetPoint("TOPLEFT",12,-y)
        height=FS.HUD:FitButton(f.actionBars,2)
        for i,b in ipairs(f.modes) do
            b:ClearAllPoints(); b:SetPoint("TOPLEFT",242+(i-1)*128,-y)
            height=math.max(height,FS.HUD:FitButton(b,2))
        end
        y=y+height+10
        if self.studioMode then
            f.warning:ClearAllPoints(); f.warning:SetPoint("TOPLEFT",12,-y)
            local _,size=f.warning:GetFont()
            f.warning:SetHeight((size or 14)+8); y=y+(size or 14)+14
        end
    end
    f.selection:ClearAllPoints(); f.selection:SetPoint("TOPLEFT",12,-y)
    y=y+FS.HUD:TextHeight(f.selection,736,2)+10
    height=0
    for i,b in ipairs({f.center,f.below,f.restore}) do
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",12+(i-1)*250,-y)
        b:SetEnabled(self.selected~=nil)
        height=math.max(height,FS.HUD:FitButton(b,2))
    end
    y=y+height+8; height=0
    local canAlign=self.selected and self.reference and self.selected~=self.reference
    local canMirror=self.selected=="Unit:player" or self.selected=="Unit:target"
    for i,b in ipairs({f.sameHeight,f.leftEdges,f.mirror}) do
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",12+(i-1)*250,-y)
        b:SetEnabled(b==f.mirror and canMirror or (not not canAlign))
        height=math.max(height,FS.HUD:FitButton(b,2))
    end
    f.toolbar:SetHeight(self:EditControls(self:PairControls(y+height+8,canAlign)))
    f.toolbar:SetScale(math.min(1,(UIParent:GetWidth()-24)/760,(UIParent:GetHeight()-40)/f.toolbar:GetHeight()))
    self:UpdateStudio()
end
function L:Select(id,asReference)
    if not self.active or not self.targets[id] or self:IsExternallyManaged(id) then return end
    if asReference then
        self.reference=self.reference~=id and id or nil
    else
        self.selected=id
    end
    local selected=self.selected and self.targets[self.selected].title or "Left-click a frame"
    local reference=self.reference and self.targets[self.reference].title or "Right-click another frame"
    self.overlay.selection:SetText("Selected: "..selected.."   |   Reference: "..reference)
    local palette=FS.Themes:Palette()
    for key,handle in pairs(self.handles) do
        if key==self.selected or (self.multi and self.multi[key]) then handle:SetBackdropBorderColor(unpack(palette.accent))
        elseif key==self.reference then handle:SetBackdropBorderColor(unpack(palette.secondary))
        else handle:SetBackdropBorderColor(unpack(palette.border)) end
    end
    self:UpdateToolbar()
end
function L:RestoreTarget(id,releasing)
    if not releasing and not self:CanPosition(id) then return end
    local target=self.targets[id]
    if not target then return end
    target.applied=nil
    self:RememberPreview(id)
    self.applying=true
    local ok,err=pcall(function()
        FS.HUD:RestorePoints(target.frame,target.points)
        target.frame:SetScale(target.scale)
    end)
    self.applying=false
    if not ok then error(err,0) end
    if id=="Unit:pet" or id=="Unit:player" then FS.modules.UnitFrames:ApplyPetDefault()
    elseif id=="Unit:targettarget" or id=="Unit:target" then FS.modules.UnitFrames:ApplyTargetTargetDefault() end
end
function L:AlignSelected(action)
    if not self.active or not self.selected or not FS.modules.Profiles:Allowed() then return false end
    local id=self.selected
    if self:IsExternallyManaged(id) then return false end
    local target=self.targets[id]
    local f=target.frame
    if action=="mirror" then
        if id~="Unit:player" and id~="Unit:target" then return false end
        local otherId=id=="Unit:player" and "Unit:target" or "Unit:player"
        local other=self.targets[otherId]
        if not other or self:IsExternallyManaged(otherId) then return false end
        local saved=self.draft[id]
        local centerX,centerY,scale
        if saved and FS.Tools:Number(saved.x) and FS.Tools:Number(saved.y) then
            centerX,centerY,scale=saved.x,saved.y,saved.scale or f:GetScale()
        else
            local x,y=f:GetCenter()
            local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
            if not FS.Tools:Number(x) or not FS.Tools:Number(y) then return false end
            centerX,centerY,scale=x*ratio-UIParent:GetWidth()/2,y*ratio,f:GetScale()
        end
        self.draftLinks[otherId]=nil
        self.draft[otherId]={x=-centerX,y=centerY,scale=scale}
        self:ConstrainSaved(otherId); self:Apply(otherId); self:FollowLinks()
        local otherHandle=self.handles[otherId]
        if otherHandle then
            otherHandle:ClearAllPoints(); otherHandle:SetPoint("CENTER",other.frame,"CENTER")
            otherHandle.caption:SetText(other.title.."  "..math.floor(other.frame:GetScale()*100+.5).."%")
        end
        FS:Print("Mirrored "..other.title.." to match "..target.title..".")
        self:RecordEdit()
        return true
    end
    if action=="restore" then
        self:Detach(id); self.draft[id]=nil
        self:RestoreTarget(id)
    else
        local usesReference=action=="height" or action=="left"
        local anchor=action=="below" and self.targets["Unit:player"] or usesReference and self.targets[self.reference]
        if action=="below" and (not anchor or id=="Unit:player") then
            FS:Print("Choose another frame to place below the player frame."); return false
        end
        if usesReference and (not anchor or anchor==target) then return false end
        local x,y=f:GetCenter()
        local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
        if not FS.Tools:Number(x) or not FS.Tools:Number(y) then return false end
        local placement={x=0,y=y*ratio,scale=f:GetScale()}
        if anchor then
            local px,py=anchor.frame:GetCenter()
            if not FS.Tools:Number(px) or not FS.Tools:Number(py) then return false end
            local anchorRatio=anchor.frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
            local anchorX=px*anchorRatio-UIParent:GetWidth()/2
            if action=="height" then
                placement.x=x*ratio-UIParent:GetWidth()/2
                placement.y=py*anchorRatio
            elseif action=="left" then
                placement.x=anchorX-anchor.frame:GetWidth()*anchorRatio/2+f:GetWidth()*ratio/2
            else
                placement.x=anchorX
                placement.y=py*anchorRatio-anchor.frame:GetHeight()*anchorRatio/2-f:GetHeight()*ratio/2-10
            end
        end
        self.draftLinks[id]=nil
        self.draft[id]=placement
        self:ConstrainSaved(id); self:Apply(id)
    end
    self:FollowLinks()
    local handle=self.handles[id]
    handle:ClearAllPoints(); handle:SetPoint("CENTER",f,"CENTER")
    self:SizeHUDHandle(id,handle,f:GetScale())
    handle.caption:SetText(target.title.."  "..math.floor(f:GetScale()*100+.5).."%")
    self:RecordEdit()
    return true
end
function L:Checkpoint()
    self.draft={}
    for id in pairs(FS.db.layout.frames) do
        local v=self:IsFitted(id) and self:ScreenFrames()[id] or FS.db.layout.frames[id]
        self.draft[id]={x=v.x,y=v.y,scale=v.scale}
    end
    self.draftLinks=self:CopyLinks(FS.db.layout.links,self.draft)
    self.draftSnap=FS.db.layout.snap
    self:BeginHistory()
    self.beforeVisual={}
end
function L:RememberPreview(id)
    if not self.draft or self.beforeVisual[id] then return end
    local frame=self.targets[id].frame
    self.beforeVisual[id]={frame=frame,points=FS.HUD:SavePoints(frame),scale=frame:GetScale()}
end
local function stopHandleUpdates(handle)
    handle:SetScript("OnUpdate",nil)
    handle.resize:SetScript("OnUpdate",nil)
end
function L:HideExternalHandle(id)
    local h=self.handles[id]
    if not h or not h:IsShown() then return end
    h.dragging=false
    h.resizeStart=nil
    stopHandleUpdates(h)
    h:StopMovingOrSizing()
    h:Hide()
    if self.selected==id then self.selected=nil end
    if self.reference==id then self.reference=nil end
    if self.active then
        local selected=self.selected and self.targets[self.selected].title or "Left-click a frame"
        local reference=self.reference and self.targets[self.reference].title or "Right-click another frame"
        self.overlay.selection:SetText("Selected: "..selected.."   |   Reference: "..reference)
        self:UpdateToolbar()
    end
end
function L:SaveChanges(close)
    if not self.active then return false end
    if InCombatLockdown() or FS.modules.Vendor.busy then FS:Print("Leave combat and finish vendor actions before saving the layout."); return false end
    for id,h in pairs(self.handles) do
        if h.resizeStart then self:Resize(id,h); h.resizeStart=nil end
        if h.dragging then h.dragging=false; h:StopMovingOrSizing(); self:Save(id,h) end
        stopHandleUpdates(h)
    end
    local saved={}
    for id,p in pairs(self.draft) do
        local old=self:IsFitted(id) and self:ScreenFrames()[id]
        if old and p.x==old.x and p.y==old.y and p.scale==old.scale then
            saved[id]=FS.db.layout.frames[id]
        else saved[id]=self:ReferencePosition(id,p) end
    end
    FS.db.layout.links=self:CopyLinks(self.draftLinks,saved)
    FS.db.layout.frames=saved
    self.fit=nil
    FS.db.layout.snap=self.draftSnap
    FS.db.layout.grid,FS.db.layout.magnet=self.draftGrid,self.draftMagnet
    FS.modules.Profiles:PersistCurrent(); self:Checkpoint()
    if self.selected then self:Select(self.selected) end
    FS:Print("Layout saved to profile "..FS.db.profiles.current..".")
    self.overlay.toolbarHint:SetText("Saved to profile: "..FS.db.profiles.current..". Cancel reverts changes made after this save.")
    self:UpdateToolbar()
    if close then self:Stop(); FS:ShowConfig() end
    return true
end
function L:Save(id,handle,scale,dragging)
    if InCombatLockdown() or self:IsExternallyManaged(id) then return end
    local f=self.targets[id].frame
    local x,y=handle:GetCenter(); local ux=UIParent:GetCenter(); local ratio=handle:GetEffectiveScale()/UIParent:GetEffectiveScale()
    if not x or not y or not ux then return end
    x,y=x*ratio-ux,y*ratio
    local snap=FS.db.layout.snap
    if self.active then
        if not dragging then x,y=self:SnapPoint(id,x,y,scale or f:GetScale()) end
        if self.multi[id] and not scale and not handle.resizeStart and (handle.dragging or not dragging) then
            if self:MoveSelection(id,x,y,dragging) then
                if not dragging then handle:ClearAllPoints(); handle:SetPoint("CENTER",f,"CENTER") end
                return
            end
        end
    elseif snap and not dragging then
        local centerY=UIParent:GetHeight()/2
        local grid=FS.db.layout.grid or 32
        x=math.floor(x/grid+0.5)*grid; y=centerY+math.floor((y-centerY)/grid+0.5)*grid
    end
    local positions=self:Placements()
    scale=scale or f:GetScale()
    local current=self:ScreenPosition(id)
    if dragging and current and current.x==x and current.y==y and current.scale==scale then return end
    local pos={x=x,y=y,scale=scale}
    if dragging and handle.dragging and self.draftLinks and self.draftLinks[id] then
        self.draftLinks[id]=nil
        self:UpdateToolbar()
    end
    if not self.draft and FS.db.layout.links then FS.db.layout.links[id]=nil end
    positions[id]=self.draft and pos or self:ReferencePosition(id,pos)
    if not self.draft and self:IsFitted(id) then
        self.fit=nil
        self:QueueFit()
    end
    self:ConstrainSaved(id)
    self:Apply(id)
    self:FollowLinks()
    -- Directly dragged windows already have their UIParent anchor from Apply.
    -- Only a separate Layout Studio handle should follow the target frame.
    if not dragging and handle~=f then
        handle:ClearAllPoints(); handle:SetPoint("CENTER",f,"CENTER")
        self:SizeHUDHandle(id,handle,f:GetScale())
        if handle.caption then handle.caption:SetText(self.targets[id].title.."  "..math.floor(f:GetScale()*100+.5).."%") end
    end
    if self.active and not dragging then self:RecordEdit() else self:UpdateStudio(dragging) end
end
function L:Resize(id,handle)
    local start=handle.resizeStart
    if InCombatLockdown() then self:Stop(); return end
    if not start or not self.active or self:IsExternallyManaged(id) then return end
    local x,y=GetCursorPosition(); local uiScale=UIParent:GetEffectiveScale()
    local delta=((x-start.x)-(y-start.y))/uiScale
    local scale=math.max(.6,math.min(1.4,start.scale+delta/200))
    if start.lastScale==scale then return end
    start.lastScale=scale
    self.draft[id]={x=start.centerX,y=start.centerY,scale=scale}
    self:ConstrainSaved(id)
    self:Apply(id)
    self:FollowLinks()
    self:SizeHUDHandle(id,handle,scale)
    handle.caption:SetText(self.targets[id].title.."  "..math.floor(scale*100+.5).."%")
    self:UpdateStudio(true)
end
function L:Start()
    if InCombatLockdown() then FS:Print("Leave combat to move frames."); return end
    if self.active then self:Stop(); return end
    self:RestorePreview()
    self:CreateGrid(); self:Collect()
    -- Make the empty feed movable before the first drop, without adding any loot.
    if FS:IsModuleEnabled("LootFeed") then FS.modules.LootFeed:CreateFeed() end
    self:Checkpoint()
    self.selected=nil; self.reference=nil
    self.overlay.selection:SetText("Shift-click to move frames together. Right-click a reference. X from center, Y from bottom.")
    FS:CloseSettingsScreens()
    if FS.window then FS.window:Hide() end
    self.active=true; self.overlay.toolbarHint:SetText((FS:Tr("STUDIO_HINT"):gsub("^Layout Studio%s+·%s+",""))); self.overlay:Show(); self:UpdateToolbar()
    FS.Visibility:Refresh()
    FS.modules.Combat:SetSwingPreview(true)
    for id,target in pairs(self.targets) do
        if self:CanPosition(id) then
            local h=self.handles[id]
            if not h then
                h=CreateFrame("Frame",nil,self.overlay,"BackdropTemplate"); FS.HUD:Skin(h); self.handles[id]=h
                h:SetFrameLevel(self.overlay:GetFrameLevel()+3)
                h:SetSize(160,36); h:SetMovable(true); h:EnableMouse(true); h:EnableMouseWheel(true); h:RegisterForDrag("LeftButton"); h:SetClampedToScreen(true)
                h.caption=FS.HUD:Label(h,target.title,8,-10,124)
                h.resize=CreateFrame("Button",nil,h,"BackdropTemplate"); FS.HUD:Skin(h.resize)
                h.resize:SetSize(24,24); h.resize:SetPoint("BOTTOMRIGHT",h,"BOTTOMRIGHT",-2,2)
                h.resize:SetFrameLevel(h:GetFrameLevel()+2); h.resize:EnableMouse(true); h.resize:RegisterForDrag("LeftButton")
                local arrow=FS.Eclipse:Icon(h.resize,"Arrow",16); arrow:SetPoint("CENTER")
                if arrow.SetRotation then arrow:SetRotation(-math.pi/4) end
                local function resizeUpdate() self:Resize(id,h) end
                local function begin()
                    if not self.active or InCombatLockdown() or h.resizeStart then return end
                    self:Save(id,h,nil,true)
                    local placement=self.draft[id]; if not placement then return end
                    local x,y=GetCursorPosition(); h.resizeStart={x=x,y=y,scale=target.frame:GetScale(),centerX=placement.x,centerY=placement.y}
                    h.resize:SetScript("OnUpdate",resizeUpdate)
                end
                local function finish()
                    if not h.resizeStart then return end
                    self:Resize(id,h); h.resizeStart=nil
                    h.resize:SetScript("OnUpdate",nil)
                    self:RecordEdit()
                end
                h.resize:SetScript("OnMouseDown",function(_,button) if button=="LeftButton" then begin() end end)
                h.resize:SetScript("OnDragStart",begin)
                h.resize:SetScript("OnMouseUp",finish); h.resize:SetScript("OnDragStop",finish)
                h.resize:SetScript("OnEnter",function(b) GameTooltip:SetOwner(b,"ANCHOR_RIGHT"); GameTooltip:AddLine("Drag to resize"); GameTooltip:AddLine("Outward: larger. Inward: smaller."); GameTooltip:Show() end)
                h.resize:SetScript("OnLeave",function() GameTooltip:Hide() end)
                local function dragUpdate(frame)
                    if frame.dragging and self.active and not InCombatLockdown() then self:Save(id,frame,nil,true) end
                end
                h:SetScript("OnDragStart",function(frame)
                    self:Select(id)
                    if not InCombatLockdown() then
                        frame.dragging=true; frame:StartMoving()
                        frame:SetScript("OnUpdate",dragUpdate)
                    end
                end)
                h:SetScript("OnMouseDown",function(_,button) self:Pick(id,button=="RightButton",FS.Tools:Call(IsShiftKeyDown)) end)
                h:SetScript("OnDragStop",function(frame)
                    if not frame.dragging then return end
                    frame.dragging=false; frame:SetScript("OnUpdate",nil); frame:StopMovingOrSizing(); self:Save(id,frame)
                end)
                h:SetScript("OnMouseWheel",function(frame,delta)
                    local scale=math.max(0.6,math.min(1.4,target.frame:GetScale()+delta*0.05)); self:Save(id,frame,scale)
                end)
            end
            h:ClearAllPoints()
            -- Small frames (such as the clock) keep their handle above them, so the frame stays visible.
            if (target.frame:GetWidth() or 0) < 120 then h:SetPoint("BOTTOM",target.frame,"TOP",0,2) else h:SetPoint("CENTER",target.frame,"CENTER") end
            -- Hidden windows and the target frame still have movable handles.
            h.caption:SetText(target.title.."  "..math.floor(target.frame:GetScale()*100+.5).."%")
            if self:SizeHUDHandle(id,h,target.frame:GetScale()) then
                h.fsThemeTransparent=true; h:SetBackdropColor(0,0,0,0)
                h.caption:ClearAllPoints(); h.caption:SetWidth(230); h.caption:SetJustifyH("CENTER")
                if id=="ExperienceBar" then h.caption:SetPoint("TOP",h,"BOTTOM",0,-3)
                else h.caption:SetPoint("BOTTOM",h,"TOP",0,3) end
                h.resize:ClearAllPoints(); h.resize:SetPoint("TOPLEFT",h,"TOPRIGHT",2,0)
            end
            h:SetBackdropBorderColor(unpack(FS.Themes:Palette().border))
            h:Show()
        end
    end
    self.overlay.modes[1]:SetEnabled(false)
    FS.Eclipse:Selected(self.overlay.modes[1],true)
end
function L:Stop()
    if not self.active then return end
    self.active=false
    FS.modules.Combat:SetSwingPreview(false)
    FS.Visibility:Refresh()
    self:ClearStudio()
    self.draft=nil; self.draftLinks=nil
    self.edits,self.editIndex,self.multi,self.draftGrid=nil,nil,nil,nil
    for _,h in pairs(self.handles) do
        h.dragging=false; h.resizeStart=nil; stopHandleUpdates(h); h:StopMovingOrSizing(); h:Hide()
    end
    if self.overlay then self.overlay:Hide() end
    if not InCombatLockdown() then self:RestorePreview() end
end
function L:RestorePreview()
    if not self.beforeVisual or self.active then return end
    self.applying=true
    local ok,err=pcall(function()
        for id,state in pairs(self.beforeVisual) do
            local target=self.targets[id]
            if target and target.frame==state.frame and not self:IsExternallyManaged(id) then
                FS.HUD:RestorePoints(state.frame,state.points)
                state.frame:SetScale(state.scale)
            end
        end
    end)
    self.applying=false
    if not ok then error(err,0) end
    self.beforeVisual=nil
    self:ApplyAll()
    return true
end
function L:Reset()
    if InCombatLockdown() or not self.active then return end
    local previous=self.draft
    self.draft={}; self.draftLinks={}
    if self:IsExternallyManaged("WorldMapFrame") then self.draft.WorldMapFrame=previous.WorldMapFrame end
    self.applying=true
    local ok,err=pcall(function()
        for id,target in pairs(self.targets) do
            if not self:IsExternallyManaged(id) then
                self:RememberPreview(id)
                FS.HUD:RestorePoints(target.frame,target.points); target.frame:SetScale(target.scale)
            end
        end
    end)
    self.applying=false
    if not ok then error(err,0) end
    FS.modules.UnitFrames:SettingsChanged(); FS.modules.ActionBars:SettingsChanged()
    FS.modules.Nameplates:SettingsChanged()
    if FS.modules.Character then FS.modules.Character:SettingsChanged() end
    for id,handle in pairs(self.handles) do
        if self:IsExternallyManaged(id) then
            self:HideExternalHandle(id)
        else
            local target=self.targets[id]
            handle.dragging=false; handle.resizeStart=nil; stopHandleUpdates(handle); handle:StopMovingOrSizing()
            handle:ClearAllPoints(); handle:SetPoint("CENTER",target.frame,"CENTER")
            self:SizeHUDHandle(id,handle,target.frame:GetScale())
            handle.caption:SetText(target.title.."  "..math.floor(target.frame:GetScale()*100+.5).."%")
        end
    end
    self:RecordEdit()
end
function L:Normalize()
    local V=FS.modules.Vendor
    self.fit,self.fitSource=nil,nil
    local grid=FS.db.layout.grid
    if grid~=8 and grid~=16 and grid~=32 and grid~=64 then FS.db.layout.grid=32 end
    FS.db.layout.viewport=self:SourceViewport(FS.db.layout)
    for id,p in pairs(FS.db.layout.frames) do
        if type(p)~="table" or not V:ValidNumber(p.x,-10000,10000) or not V:ValidNumber(p.y,0,10000) then FS.db.layout.frames[id]=nil
        else p.scale=V:ValidNumber(p.scale,0.6,1.4) or 1 end
    end
    FS.db.layout.links=self:CopyLinks(FS.db.layout.links,FS.db.layout.frames)
end
local events=CreateFrame("Frame")
FS:RegisterClientEvent(events,"PLAYER_REGEN_DISABLED"); FS:RegisterClientEvent(events,"PLAYER_REGEN_ENABLED")
FS:RegisterClientEvent(events,"PLAYER_ENTERING_WORLD")
FS:RegisterClientEvent(events,"DISPLAY_SIZE_CHANGED"); FS:RegisterClientEvent(events,"UI_SCALE_CHANGED")
FS:RegisterClientEvent(events,"EDIT_MODE_LAYOUTS_UPDATED")
events:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_DISABLED" then L:Stop()
    elseif event=="PLAYER_ENTERING_WORLD" or event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" or event=="EDIT_MODE_LAYOUTS_UPDATED" then
        L:QueueFit()
    elseif not L:RestorePreview() then L:ApplyAll() end
end)
