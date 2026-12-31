local _,FS=...
local L,T,H=FS.Layout,FS.Tools,FS.HUD
local gaps={0,4,8,12,16,24,32}
FS.defaults.layout.links={}

-- Store a relationship in the profile, never a WoW parent/child anchor.
-- Protected frames continue to use independent UIParent placements.
local function circular(links,id,anchor)
    local seen={}
    while anchor do
        if id==anchor or seen[anchor] then return true end
        seen[anchor]=true
        local link=links[anchor]
        anchor=type(link)=="table" and link.anchor
    end
    return false
end
local function valid(p)
    return type(p)=="table" and T:Number(p.x) and T:Number(p.y)
        and (p.scale==nil or (T:Number(p.scale) and p.scale>0))
end
function L:CopyLinks(links,frames)
    local copy={}
    if type(links)~="table" then return copy end
    for id,link in pairs(links) do
        if type(link)=="table" and self:HudSize(id) and self:HudSize(link.anchor)
            and valid(frames[id]) and valid(frames[link.anchor]) and not circular(links,id,link.anchor) then
            local gap=T:Number(link.gap) and math.max(0,math.min(32,math.floor(link.gap))) or 8
            copy[id]={anchor=link.anchor,gap=gap}
        end
    end
    return copy
end
local function position(id)
    local p=L.draft[id]
    if p then return p end
    local f=L.targets[id] and L.targets[id].frame
    if not f then return end
    local x,y=T:Call(f.GetCenter,f)
    if not T:Number(x) or not T:Number(y) then return end
    local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return {x=x*ratio-UIParent:GetWidth()/2,y=y*ratio,scale=f:GetScale()}
end
local function below(id,p,link,ref,w,h)
    local width,height=L:HudSize(id)
    local _,above=L:HudSize(link.anchor)
    if not width or not above or not p or not ref then return end
    local scale=p.scale or 1
    local y=ref.y-(above/2+L:CastSpace(link.anchor))*(ref.scale or 1)-link.gap-height*scale/2
    if y<(height/2+L:CastSpace(id))*scale or y+height*scale/2>h or math.abs(ref.x)+width*scale/2>w/2 then return end
    return {x=ref.x,y=y,scale=scale}
end
-- If a new screen size puts another panel in the way, retain the
-- fitted fallback and retry the saved link on the next resize.
local function clearSpace(blocks,id,p)
    if not blocks then return true end
    local width,height=L:HudSize(id)
    local extra=L:CastSpace(id)
    local y=p.y-extra*p.scale/2
    local halfW,halfH=width*p.scale/2,(height+extra)*p.scale/2
    local own
    for _,b in ipairs(blocks) do
        if b.id==id then own=b
        elseif not (id=="UnitGroup:party" and b.id=="UnitGroup:raid")
            and not (id=="UnitGroup:raid" and b.id=="UnitGroup:party")
            and math.abs(p.x-b.x)<halfW+b.w-.01 and math.abs(y-b.y)<halfH+b.h-.01 then return false end
    end
    if own then own.x,own.y=p.x,y end
    return true
end
function L:ResolveLinks(frames,links,w,h,live,blocks)
    if not links or not next(links) then return frames end
    local done={}
    local function resolve(id)
        local link=links[id]
        if done[id] or not link then return end
        done[id]=true
        resolve(link.anchor)
        local p=below(id,frames[id],link,frames[link.anchor],w,h)
        if p and clearSpace(blocks,id,p) then
            frames[id]=p
            if live then L:Apply(id) end
        end
    end
    if blocks then
        for _,block in ipairs(blocks) do resolve(block.id) end
    else
        for id in pairs(links) do resolve(id) end
    end
    return frames
end
function L:FollowLinks()
    if not self.draftLinks or not next(self.draftLinks) or InCombatLockdown() then return end
    self:ResolveLinks(self.draft,self.draftLinks,UIParent:GetWidth(),UIParent:GetHeight(),true)
end
function L:Detach(id)
    if not id or not self.draftLinks then return end
    self.draftLinks[id]=nil
    for child,link in pairs(self.draftLinks) do if link.anchor==id then self.draftLinks[child]=nil end end
end
function L:PairAction(action,direction)
    if not self.active or not self.draftLinks or InCombatLockdown() or not FS.modules.Profiles:Allowed() then return false end
    local id,ref=self.selected,self.reference
    if not id then return false end
    local link=self.draftLinks[id]
    if action=="link" and link then
        self.draftLinks[id]=nil; self:RecordEdit(); return true
    end
    if action=="gap" then
        local gap=link and link.gap or self.linkGap or 8
        local i=1
        for j,value in ipairs(gaps) do if value==gap then i=j end end
        self.linkGap=gaps[(i-1+(direction or 1))%#gaps+1]
        if not link then self:RecordEdit(); return true end
        ref=link.anchor
    end
    if not ref or ref==id or not self.targets[ref] or not self.targets[id] then return false end
    local p,a=position(id),position(ref)
    if not p or not a then return false end
    if action=="width" then
        local f,g=self.targets[id].frame,self.targets[ref].frame
        local width=f:GetWidth()*(f:GetParent() or UIParent):GetEffectiveScale()
        if width<=0 then return false end
        local scale=g:GetWidth()*g:GetEffectiveScale()/width
        if scale<.6 or scale>1.4 then FS:Print(FS:Tr("STUDIO_WIDTH_LIMIT")); return false end
        self.draft[id]={x=p.x,y=p.y,scale=scale}
        self:ConstrainSaved(id)
    else
        if not self:HudSize(id) or not self:HudSize(ref) then return false end
        if circular(self.draftLinks,id,ref) then FS:Print(FS:Tr("STUDIO_CYCLE")); return false end
        local nextLink={anchor=ref,gap=self.linkGap or 8}
        local result=below(id,p,nextLink,a,UIParent:GetWidth(),UIParent:GetHeight())
        if not result then FS:Print(FS:Tr("STUDIO_SPACE")); return false end
        self.draft[ref],self.draft[id],self.draftLinks[id]=a,result,nextLink
    end
    self:Apply(id); self:FollowLinks()
    local handle=self.handles[id]
    if handle then
        local target=self.targets[id]
        handle:ClearAllPoints(); handle:SetPoint("CENTER",target.frame,"CENTER")
        handle.caption:SetText(target.title.."  "..math.floor(target.frame:GetScale()*100+.5).."%")
        if id=="SwingTimer" then handle:SetSize(240*target.frame:GetScale(),66*target.frame:GetScale()) end
    end
    self:RecordEdit()
    return true
end
function L:CreatePairControls(o)
    o.widthMatch=H:Button(o.toolbar,FS:Tr("STUDIO_WIDTH"),12,0,234,function() self:PairAction("width") end)
    o.link=H:Button(o.toolbar,"",262,0,234,function() self:PairAction("link") end)
    o.gap=H:Button(o.toolbar,"",512,0,234,function(_,button) self:PairAction("gap",button=="RightButton" and -1 or 1) end)
    o.gap:RegisterForClicks("LeftButtonUp","RightButtonUp")
    H:SetHelp(o.gap,FS:Tr("STUDIO_SPACING_HELP")); H:SetHelp(o.link,FS:Tr("STUDIO_SPACING_HELP"))
end
function L:PairControls(y,canAlign)
    local o=self.overlay
    local link=self.draftLinks and self.draftLinks[self.selected]
    local pair=canAlign and self:HudSize(self.selected) and self:HudSize(self.reference)
    o.link:SetText(FS:Tr(link and "STUDIO_UNLINK" or "STUDIO_LINK"))
    o.gap:SetText(FS:Tr("STUDIO_GAP",link and link.gap or self.linkGap or 8))
    o.link:SetEnabled(not not (link or pair)); o.gap:SetEnabled(not not (link or pair))
    o.widthMatch:SetEnabled(not not canAlign)
    local height=0
    for i,b in ipairs({o.widthMatch,o.link,o.gap}) do
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",12+(i-1)*250,-y)
        height=math.max(height,H:FitButton(b,2))
    end
    return y+height+10
end
