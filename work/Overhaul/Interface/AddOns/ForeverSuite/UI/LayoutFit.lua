local _,FS=...
local L,T=FS.Layout,FS.Tools
-- Authored positions use UIParent units (origin at bottom center). UIParent's
-- dimensions already account for UI scale, including fractional scale changes.
local hud={
    {"MainMenu",610,36},{"BagsBar",320,42},{"Chat",390,180},{"DamageMeter:1",400,180},
    {"Minimap",220,248},{"Clock",88,28},{"ExperienceBar",600,32},
    {"Unit:player",270,66},{"Unit:target",270,66},{"Unit:focus",270,66},
    {"Unit:pet",270,66},{"Unit:targettarget",270,66},
    {"UnitGroup:raid",552,272},{"UnitGroup:party",180,256},
    {"Waypoint",250,48},{"BuffReminder",260,54},{"QuestTracker",308,352},
    {"LootFeed",360,316},{"GearButton",116,36},{"AddonButtons",128,44},{"SwingTimer",240,66},{"CooldownStrip",226,34},
}
local sizes={}
for _,item in ipairs(hud) do sizes[item[1]]=item end
local bars={"MainActionBar","MainMenuBar","MultiBarBottomLeft","MultiBarBottomRight",
    "MultiBarLeft","MultiBarRight","MultiBar5","MultiBar6","MultiBar7","StanceBar","PetActionBar"}

function L:Viewport(value)
    if type(value)=="table" and T:Number(value.width) and T:Number(value.height)
        and value.width>=320 and value.height>=180 and value.width<=20000 and value.height<=10000 then
        return {width=value.width,height=value.height}
    end
end
function L:SourceViewport(layout)
    if not layout then return end
    if layout.viewport~=nil then return self:Viewport(layout.viewport) end
    -- The first three Discord starter layouts shared this exact 1600x900
    -- footer but predate viewport metadata. Leave unrelated legacy saves alone.
    local f=layout.frames
    if type(f)~="table" then return end
    local menu,bags=f.MainMenu,f.BagsBar
    if type(menu)=="table" and menu.x==555 and menu.y==26 and menu.scale==.75
        and type(bags)=="table" and bags.x==190 and bags.y==26 and bags.scale==.75
        and f.Chat and f["DamageMeter:1"] and f["UnitGroup:raid"] then
        return {width=1600,height=900}
    end
end
function L:IsFitted(id)
    local layout=FS.db and FS.db.layout
    return sizes[id] and layout and (layout.viewport or (layout.links and next(layout.links))) and layout.frames[id]
end
function L:WatchSize(id,frame)
    if not sizes[id] or id=="SwingTimer" then return end
    frame:HookScript("OnSizeChanged",function()
        if not self.applying and not self.active and self:IsFitted(self.hookedFrames[frame]) then self:QueueFit() end
    end)
end
function L:ExportViewport(layout)
    if not layout or not layout.frames then return end
    local source=self:SourceViewport(layout)
    if source then return source end
    for id in pairs(layout.frames) do
        if sizes[id] then return self:Viewport({width=UIParent:GetWidth(),height=UIParent:GetHeight()}) end
    end
end

local function reserve(blocks,id,x,y,w,h)
    blocks[#blocks+1]={id=id,x=x,y=y,w=w/2,h=h/2}
end
local function reserveNative(blocks,name,w,h)
    local f=_G[name]
    if not f or not f.GetRect or (f.IsForbidden and f:IsForbidden()) or not f:IsShown() then return end
    if f.IsVisible and not f:IsVisible() then return end
    local x,y,width,height=T:Call(f.GetRect,f)
    if not T:Number(x) or not T:Number(y) or not T:Number(width) or not T:Number(height) then return end
    local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    width,height=width*ratio,height*ratio
    if width>0 and height>0 and width<w and height<h then
        reserve(blocks,name,x*ratio+width/2-w/2,y*ratio+height/2,width,height)
    end
end
function L:BarBounds(blocks,w,h)
    for _,name in ipairs(bars) do reserveNative(blocks,name,w,h) end
end
function L:HudSize(id,fullPage)
    local item=sizes[id]
    if not item then return end
    local width,height=item[2],item[3]
    local target=self.targets[id]
    local f=target and target.frame
    if f and not (f.IsForbidden and f:IsForbidden()) then
        local parent=f:GetParent() or UIParent
        local ratio=parent:GetEffectiveScale()/UIParent:GetEffectiveScale()
        local fw,fh=f:GetWidth(),f:GetHeight()
        if T:Number(fw) and fw>0 then width=fw*ratio end
        if id~="SwingTimer" and T:Number(fh) and fh>0 then height=fh*ratio end
    end
    -- A short quest log should not pull other panels into the next page of objectives.
    if fullPage and id=="QuestTracker" then height=math.max(height,item[3]) end
    return width,height
end
-- Anchors refer to the 66 px unit button. Its joined cast strip occupies
-- the space below, including while hidden, so casting never shifts the layout.
local casts={["Unit:player"]=true,["Unit:target"]=true,["Unit:focus"]=true,["Unit:pet"]=true}
function L:CastSpace(id)
    return casts[id] and FS.modules.UnitFrames.castHeight or 0
end
local function clamp(v,lo,hi) return math.max(lo,math.min(hi,v)) end
-- Search the nearest free position along obstacle edges. Party and raid
-- headers occupy the same slot in mutually exclusive visibility states.
local function place(blocks,id,x,y,width,height,w,h,pad)
    local hw,hh=width/2,height/2
    local left,right,bottom,top=hw+pad-w/2,w/2-hw-pad,hh+pad,h-hh-pad
    if left>right or bottom>top then return end
    local bestX,bestY,best
    local function try(px,py)
        if px<left or px>right or py<bottom or py>top then return end
        local distance=(x-px)^2+(y-py)^2
        if best and distance>=best then return end
        for _,b in ipairs(blocks) do
            if not (id=="UnitGroup:party" and b.id=="UnitGroup:raid")
                and math.abs(px-b.x)<hw+b.w+pad-.001 and math.abs(py-b.y)<hh+b.h+pad-.001 then return end
        end
        bestX,bestY,best=px,py,distance
    end
    local cx,cy=clamp(x,left,right),clamp(y,bottom,top)
    try(cx,cy)
    if best then return bestX,bestY end
    for _,b in ipairs(blocks) do
        try(b.x-b.w-pad-hw,cy); try(b.x+b.w+pad+hw,cy)
        try(cx,b.y-b.h-pad-hh); try(cx,b.y+b.h+pad+hh)
    end
    if not best then
        -- A corner between two obstacles can require movement on both axes.
        for _,a in ipairs(blocks) do
            for _,b in ipairs(blocks) do
                local dx,dy=a.w+pad+hw,b.h+pad+hh
                try(a.x-dx,b.y-dy); try(a.x+dx,b.y-dy)
                try(a.x-dx,b.y+dy); try(a.x+dx,b.y+dy)
            end
        end
    end
    return bestX,bestY
end
-- Put additional space between the center and the side panels on wide
-- monitors. The footer stays together. The same mapping works in reverse.
local function horizontal(id,x,width,screen,factor,inverse)
    local extra=(screen-width*factor)/2
    local footer=id=="MainMenu" or id=="BagsBar" or id=="GearButton"
    local inner=width*(footer and 0 or .22)
    local outer=width*(footer and .05 or .28)
    local d,sign=math.abs(x),x<0 and -1 or 1
    if inverse then
        if d<=inner*factor then return x/factor end
        if d>=outer*factor+extra then return sign*(d-extra)/factor end
        return sign*(inner+(d-inner*factor)*(outer-inner)/((outer-inner)*factor+extra))
    end
    return x*factor+sign*extra*clamp((d-inner)/(outer-inner),0,1)
end
function L:FitLayout(layout,w,h)
    local source=self:SourceViewport(layout)
    if w<320 or h<180 then return layout.frames end
    local links=self:CopyLinks(layout.links,layout.frames)
    if not source then
        if not next(links) then return layout.frames end
        local copy={}
        for id,p in pairs(layout.frames) do copy[id]=p end
        return self:ResolveLinks(copy,links,w,h)
    end
    local sx,sy=w/source.width,h/source.height
    local factor=math.min(sx,sy,1.4)
    local pad=math.max(2,math.min(8,5*factor))
    local result,blocks={},{}
    for id,p in pairs(layout.frames) do result[id]=p end
    self:BarBounds(blocks,w,h)
    if not layout.frames.Chat then reserveNative(blocks,"ChatFrame1",w,h) end
    for _,item in ipairs(hud) do
        local id=item[1]
        local p=layout.frames[id]
        if type(p)=="table" and T:Number(p.x) and T:Number(p.y) then
            local width,height=self:HudSize(id,true)
            local extra=self:CastSpace(id)
            height=height+extra
            local base=T:Number(p.scale) and clamp(p.scale,.6,1.4) or 1
            local scale=math.min(1.4,base*factor,(w-pad*2)/width,(h-pad*2)/height)
            local x,y=horizontal(id,p.x,source.width,w,factor),p.y*sy
            local fx,fy
            for attempt=1,6 do
                fx,fy=place(blocks,id,x,y-extra*scale/2,width*scale,height*scale,w,h,pad)
                if fx or attempt==6 then break end
                scale=scale*.85
            end
            fx=fx or clamp(x,(width*scale-w)/2,(w-width*scale)/2)
            fy=fy or clamp(y-extra*scale/2,height*scale/2,h-height*scale/2)
            result[id]={x=fx,y=fy+extra*scale/2,scale=scale}
            reserve(blocks,id,fx,fy,width*scale,height*scale)
        end
    end
    return self:ResolveLinks(result,links,w,h,false,blocks)
end
function L:ScreenFrames()
    local layout=FS.db.layout
    if not layout.viewport and not (layout.links and next(layout.links)) then return layout.frames end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if not self.fit or self.fitSource~=layout.frames or w~=self.fitWidth or h~=self.fitHeight then
        self.fit=self:FitLayout(layout,w,h)
        self.fitSource,self.fitWidth,self.fitHeight=layout.frames,w,h
    end
    return self.fit
end
function L:ScreenPosition(id)
    if self.draft then return self.draft[id] end
    if self:IsFitted(id) then return self:ScreenFrames()[id] end
    return FS.db.layout.frames[id]
end
-- Move Frames edits the visible geometry. Only convert edited HUD entries
-- back to the original canvas so repeated resizes never accumulate rounding.
function L:ReferencePosition(id,p)
    local source=FS.db.layout.viewport
    if not source or not sizes[id] then return p end
    local sx,sy=UIParent:GetWidth()/source.width,UIParent:GetHeight()/source.height
    if sx<=0 or sy<=0 then return p end
    local factor=math.min(sx,sy,1.4)
    local x=horizontal(id,p.x,source.width,UIParent:GetWidth(),factor,true)
    return {x=x,y=p.y/sy,scale=clamp(p.scale/factor,.6,1.4)}
end
function L:QueueFit()
    if self.viewportPending or InCombatLockdown() then return end
    self.viewportPending=true
    C_Timer.After(0,function()
        self.viewportPending=false
        if FS.db and not InCombatLockdown() and not self.active then self:ApplyAll() end
    end)
end
