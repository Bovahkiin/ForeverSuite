local _,FS=...
local L,H,T=FS.Layout,FS.HUD,FS.Tools
local modes={"live","solo","party","raid"}
local party,raid="UnitGroup:party","UnitGroup:raid"

function L:CreateStudioControls()
    local o=self.overlay
    o.modes={}
    o.warning=H:Label(o.toolbar,"",12,0,736)
    if o.warning.SetMaxLines then o.warning:SetMaxLines(1) end
    o.warning:Hide()
    o.toolbar:SetFrameLevel(o:GetFrameLevel()+12)
    o.toolbar:SetMovable(true); o.toolbar:SetClampedToScreen(true)
    o.toolbar:RegisterForDrag("LeftButton")
    o.toolbar:SetScript("OnDragStart",function(b) b:StartMoving() end)
    o.toolbar:SetScript("OnDragStop",function(b) b:StopMovingOrSizing() end)
    for i,mode in ipairs(modes) do
        local b=H:Button(o.toolbar,FS:Tr("STUDIO_"..mode:upper()),0,0,120,function()
            if mode=="raid" and self.studioMode=="raid" then
                self.previewCount=({[40]=10,[10]=20,[20]=40})[self.previewCount or 40]
            end
            self:SetStudioMode(mode)
        end)
        if mode=="raid" then b:SetText(FS:Tr("STUDIO_RAID_SIZE",self.previewCount or 40)) end
        H:SetHelp(b,FS:Tr(mode=="raid" and "STUDIO_RAID_HELP" or "STUDIO_HELP"))
        o.modes[i]=b
    end
    o.samples={}
end

-- Only draw unprotected sample art. The real unit buttons keep their
-- visibility drivers, names, targets and click behavior.
local function createSample(o,id)
    local f=CreateFrame("Frame",nil,o,"BackdropTemplate")
    H:Skin(f); f:EnableMouse(false); f:SetFrameLevel(o:GetFrameLevel()+1)
    f.art=FS.HUDSamples:Create(f,id,true)
    if f.art then f.cells=f.art.cells end
    o.samples[id]=f
    return f
end

local function drawSample(o,box)
    local f=o.samples[box.id] or createSample(o,box.id)
    local width,height=box.w*2,box.h*2
    f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"BOTTOM",box.x,box.y)
    local p=FS.Themes:Palette()
    if f.sampleWidth~=width or f.sampleHeight~=height then
        f:SetSize(width,height); f.sampleWidth,f.sampleHeight=width,height
        if f.art then
            local scale=width/f.art:GetWidth()
            if f.art.paints then scale=math.min(scale,height/f.art:GetHeight()) end
            f.art:SetScale(scale)
        end
    end
    if f.art then
        FS.HUDSamples:Paint(f.art,p,box.id==raid and (L.previewCount or 40) or nil)
    end
    if f.palette~=p then
        f:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.48)
        f.palette=p
    end
    if box.overlap then f:SetBackdropBorderColor(1,.21,.18,1)
    else f:SetBackdropBorderColor(FS.Themes:Accent()) end
    f:Show()
end

local cardHandles={ExperienceBar=true,QuestTracker=true,LootFeed=true,SwingTimer=true}
function L:SizeHUDHandle(id,handle,scale)
    if not cardHandles[id] then return end
    local w,h=L:HudSize(id,L.studioMode)
    handle:SetSize(w*scale,h*scale)
    return true
end
local function sampleBounds(id,frame,p)
    local w,h=L:HudSize(id,L.studioMode)
    if id==raid then h=(L.previewCount or 40)/5*34 end
    if not w or (frame.IsForbidden and frame:IsForbidden()) then return end
    local x,y,scale
    if p then x,y,scale=p.x,p.y,p.scale or 1
    else
        local cx,cy=T:Call(frame.GetCenter,frame)
        if not T:Number(cx) or not T:Number(cy) then return end
        local ratio=frame:GetEffectiveScale()/UIParent:GetEffectiveScale()
        x,y,scale=cx*ratio-UIParent:GetWidth()/2,cy*ratio,frame:GetScale()
    end
    local extra=L:CastSpace(id)
    return {id=id,x=x,y=y-extra*scale/2,w=w*scale/2,h=(h+extra)*scale/2}
end

function L:ClearStudio()
    self.studioMode=nil; self.studioLast=nil; self.overlapCount=0
    local o=self.overlay
    if not o then return end
    for _,sample in pairs(o.samples) do sample:Hide() end
    for _,b in ipairs(o.modes) do b:SetEnabled(true); FS.Eclipse:Selected(b,false) end
    o.warning:Hide()
end

function L:SetStudioMode(mode)
    if not self.active or InCombatLockdown() then return end
    self:ClearStudio()
    self.multi={}
    if mode~="live" then self.studioMode=mode end
    self.overlay.modes[4]:SetText(FS:Tr("STUDIO_RAID_SIZE",self.previewCount or 40))
    for i,b in ipairs(self.overlay.modes) do
        b:SetEnabled(mode~=modes[i] or i==4)
        FS.Eclipse:Selected(b,mode==modes[i])
    end
    for id,handle in pairs(self.handles) do
        local visible=self.targets[id] and self:CanPosition(id)
        if self.studioMode then
            visible=visible and self:HudSize(id) and (id~=party or mode=="party") and (id~=raid or mode=="raid")
        end
        if visible then self:SizeHUDHandle(id,handle,self.targets[id].frame:GetScale()) end
        handle:SetShown(not not visible)
        if not visible and self.selected==id then self.selected=nil end
        if not visible and self.reference==id then self.reference=nil end
    end
    self.overlay.warning:SetShown(self.studioMode~=nil)
    if self.selected or self.targets["Unit:player"] then self:Select(self.selected or "Unit:player")
    else self:UpdateToolbar() end
end

function L:UpdateStudio(moving)
    if not self.active or not self.studioMode or InCombatLockdown() then return end
    local now=GetTime()
    if moving and self.studioLast and now-self.studioLast<.05 then return end
    self.studioLast=now
    local o=self.overlay
    local boxes={}
    self:BarBounds(boxes,UIParent:GetWidth(),UIParent:GetHeight())
    local native=#boxes
    for id,handle in pairs(self.handles) do
        local target=self.targets[id]
        if target and handle:IsShown() then
            local box=sampleBounds(id,target.frame,self.draft[id])
            if box then boxes[#boxes+1]=box
            elseif o.samples[id] then o.samples[id]:Hide() end
        end
    end
    local count,first,second=0
    for i=native+1,#boxes do
        local a=boxes[i]
        for j=1,i-1 do
            local b=boxes[j]
            if math.abs(a.x-b.x)<a.w+b.w-.01 and math.abs(a.y-b.y)<a.h+b.h-.01 then
                a.overlap=true; b.overlap=true; count=count+1
                if not first or a.id==self.selected or b.id==self.selected then first,second=a.id,b.id end
            end
        end
    end
    for i=native+1,#boxes do drawSample(o,boxes[i]) end
    self.overlapCount=count
    if count==0 then
        o.warning:SetTextColor(.28,.92,.72); o.warning:SetText(FS:Tr("STUDIO_CLEAR"))
    else
        local a=self.targets[first] and self.targets[first].title or first
        local b=self.targets[second] and self.targets[second].title or second
        o.warning:SetTextColor(1,.5,.38)
        o.warning:SetText(count==1 and FS:Tr("STUDIO_ONE",a,b) or FS:Tr("STUDIO_WARNING",count,a,b))
    end
end
