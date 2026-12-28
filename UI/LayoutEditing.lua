local _,FS=...
local L,T,H=FS.Layout,FS.Tools,FS.HUD
FS.defaults.layout.grid=32
FS.defaults.layout.magnet=false

local function position(id)
    local f=L.targets[id] and L.targets[id].frame
    if not f or L:IsExternallyManaged(id) then return end
    local p=L.draft[id]
    if p then return p end
    local x,y=T:Call(f.GetCenter,f)
    if not T:Number(x) or not T:Number(y) then return end
    local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    return {x=x*ratio-UIParent:GetWidth()/2,y=y*ratio,scale=f:GetScale()}
end
local function half(id,p)
    local f=L.targets[id].frame
    local ratio=(f:GetParent() or UIParent):GetEffectiveScale()*(p.scale or 1)/UIParent:GetEffectiveScale()/2
    return f:GetWidth()*ratio,(id=="SwingTimer" and 66 or f:GetHeight())*ratio
end
local function copy(t)
    local out={}
    for id,p in pairs(t) do
        out[id]={x=p.x,y=p.y,scale=p.scale,anchor=p.anchor,gap=p.gap}
    end
    return out
end
local function snapshot()
    return {frames=copy(L.draft),links=copy(L.draftLinks),snap=L.draftSnap,grid=L.draftGrid,magnet=L.draftMagnet,gap=L.linkGap}
end
function L:BeginHistory()
    self.draftGrid=FS.db.layout.grid
    self.draftMagnet=FS.db.layout.magnet
    self.multi={}
    self.edits={snapshot()}; self.editIndex=1
end
-- Called at gesture boundaries, never on a drag tick.
function L:RecordEdit()
    if not self.active or not self.edits then return end
    local history=self.edits
    for i=#history,self.editIndex+1,-1 do history[i]=nil end
    history[#history+1]=snapshot()
    if #history>21 then table.remove(history,1) end
    self.editIndex=#history
    self:UpdateToolbar()
end
function L:HistoryStep(delta)
    if not self.active or InCombatLockdown() or not self.edits then return end
    local state=self.edits[self.editIndex+delta]
    if not state then return end
    self.editIndex=self.editIndex+delta
    local previous=self.draft
    self.draft,self.draftLinks=copy(state.frames),copy(state.links)
    self.draftSnap,self.draftGrid,self.draftMagnet,self.linkGap=state.snap,state.grid,state.magnet,state.gap
    for id,h in pairs(self.handles) do
        local target=self.targets[id]
        if target and not self:IsExternallyManaged(id) then
            if self.draft[id] then self:Apply(id)
            elseif previous[id] then self:RestoreTarget(id) end
            local f=target.frame
            h:ClearAllPoints(); h:SetPoint("CENTER",f,"CENTER")
            h.caption:SetText(target.title.."  "..math.floor(f:GetScale()*100+.5).."%")
            if id=="SwingTimer" then h:SetSize(240*f:GetScale(),66*f:GetScale()) end
        end
    end
    self:UpdateGrid(); self:UpdateToolbar()
end

local function closer(best,offset)
    if math.abs(offset)<=7 and (not best or math.abs(offset)<math.abs(best) or
        (math.abs(offset)==math.abs(best) and offset<best)) then return offset end
    return best
end
-- Match centers, aligned edges and touching edges of nearby visible HUD frames.
local function edge(best,d,a,b)
    best=closer(best,d)
    best=closer(closer(best,d-a+b),d+a-b)
    return closer(closer(best,d+a+b),d-a-b)
end
function L:SnapPoint(id,x,y,scale)
    local dx,dy
    if self.draftMagnet and self:HudSize(id) then
        local w,h=half(id,{scale=scale})
        for key,handle in pairs(self.handles) do
            if key~=id and handle:IsShown() and self:HudSize(key) and not self.multi[key] and
                not (self.draftLinks[key] and self.draftLinks[key].anchor==id) then
                local p=position(key)
                if p then
                    local a,b=half(key,p)
                    if math.abs(p.y-y)<=b+h+40 then dx=edge(dx,p.x-x,w,a) end
                    if math.abs(p.x-x)<=a+w+40 then dy=edge(dy,p.y-y,h,b) end
                end
            end
        end
    end
    local grid=self.draftGrid or 32
    local cy=UIParent:GetHeight()/2
    return dx and x+dx or self.draftSnap and math.floor(x/grid+.5)*grid or x,
        dy and y+dy or self.draftSnap and cy+math.floor((y-cy)/grid+.5)*grid or y
end
function L:Pick(id,reference,extend)
    if not self.active or InCombatLockdown() then return end
    if not reference then
        if extend and self.selected then
            if self.multi[id] then
                self.multi[id]=nil
                local remaining=next(self.multi)
                if not remaining or not next(self.multi,remaining) then self.multi={} end
                self:Select(self.selected==id and (remaining or id) or self.selected)
                return
            end
            self.multi[self.selected]=true
            self.multi[id]=true
        elseif not self.multi[id] then self.multi={} end
    end
    self:Select(id,reference)
end
function L:MoveSelection(id,x,y,moving)
    if not self.active or InCombatLockdown() or not T:Number(x) or not T:Number(y) then return false end
    local base=position(id)
    if not base then return false end
    local dx,dy=x-base.x,y-base.y
    local points={[id]=base}
    if self.multi[id] then
        for key in pairs(self.multi) do
            if self.handles[key] and self.handles[key]:IsShown() then points[key]=position(key) end
        end
    end
    local w,h=UIParent:GetWidth()/2,UIParent:GetHeight()
    for key,p in pairs(points) do
        local a,b=half(key,p)
        dx=math.max(-w+a-p.x,math.min(w-a-p.x,dx))
        dy=math.max(b-p.y,math.min(h-b-p.y,dy))
    end
    for key,p in pairs(points) do
        local link=self.draftLinks[key]
        if link and not points[link.anchor] then self.draftLinks[key]=nil end
        self.draft[key]={x=p.x+dx,y=p.y+dy,scale=p.scale}
        self:Apply(key)
    end
    self:FollowLinks()
    if moving then self:UpdateStudio(true) else self:RecordEdit() end
    return true
end
function L:CreateEditControls(o)
    local parent=o.toolbar
    o.backEdit=H:Button(parent,"Undo",12,0,85,function() self:HistoryStep(-1) end)
    o.forwardEdit=H:Button(parent,"Redo",103,0,85,function() self:HistoryStep(1) end)
    o.spacing=H:Button(parent,"",194,0,110,function()
        self.draftGrid=({[8]=16,[16]=32,[32]=64,[64]=8})[self.draftGrid] or 32
        self:UpdateGrid(); self:RecordEdit()
    end)
    o.magnets=H:Button(parent,"",310,0,132,function() self.draftMagnet=not self.draftMagnet; self:RecordEdit() end)
    o.xLabel=H:Label(parent,"X",450,0,15); o.yLabel=H:Label(parent,"Y",554,0,15)
    o.editX=T:Edit(parent,467,0,82); o.editY=T:Edit(parent,570,0,82)
    local function submit()
        local x,y=tonumber(o.editX:GetText()),tonumber(o.editY:GetText())
        o.editX:ClearFocus(); o.editY:ClearFocus()
        if not self:MoveSelection(self.selected,x,y) then FS:Print("Select a frame and enter numeric X and Y coordinates.") end
    end
    o.place=H:Button(parent,"Apply",658,0,90,submit)
    o.editX:SetScript("OnEnterPressed",submit); o.editY:SetScript("OnEnterPressed",submit)
    H:SetHelp(o.place,"X is relative to screen center. Y starts at the bottom. Shift-click to group frames. Coordinates bypass snapping.")
    H:SetHelp(o.magnets,"Snap HUD edges or centers within 7 UI units when dropping a frame.")
end
function L:EditControls(y)
    local o=self.overlay
    local function at(f,x,offset) f:ClearAllPoints(); f:SetPoint("TOPLEFT",x,-y-(offset or 0)) end
    o.backEdit:SetEnabled(self.editIndex and self.editIndex>1 or false)
    o.forwardEdit:SetEnabled(self.edits and self.editIndex<#self.edits or false)
    o.spacing:SetText("Grid "..(self.draftGrid or 32))
    o.magnets:SetText(self.draftMagnet and "Magnets on" or "Magnets off")
    local height=30
    for _,b in ipairs({o.backEdit,o.forwardEdit,o.spacing,o.magnets,o.place}) do
        local _,_,_,x=b:GetPoint()
        if not x then x=select(2,b:GetPoint()) end
        at(b,x); height=math.max(height,H:FitButton(b,2))
    end
    at(o.xLabel,450,7); at(o.yLabel,554,7); at(o.editX,467); at(o.editY,570)
    local p=self.selected and self.draft and position(self.selected)
    o.place:SetEnabled(not not p)
    o.editX:SetText(p and ("%.2f"):format(p.x) or "")
    o.editY:SetText(p and ("%.2f"):format(p.y) or "")
    return y+height+10
end
