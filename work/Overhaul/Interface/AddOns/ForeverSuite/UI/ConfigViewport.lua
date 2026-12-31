local _,FS=...
function FS:CreateConfigViewport(f)
    local scroll=CreateFrame("ScrollFrame",nil,f); f.bodyScroll=scroll
    scroll:EnableMouseWheel(true); scroll:SetClipsChildren(true)
    if scroll.SetMouseClickEnabled then scroll:SetMouseClickEnabled(false) end
    local content=CreateFrame("Frame",nil,scroll); f.bodyContent=content; content:SetWidth(f.contentWidth); content:SetPoint("TOPLEFT",0,0); scroll:SetScrollChild(content)
    f.bodyNodes={f.clearModuleSearch,f.moduleFilterButton,f.emptyModules,f.modulesHeading,f.profilesHeading,
        f.setup,f.tour,f.layoutPresets,f.patchLog,f.credits,f.reload,f.reset,
        f.minimap,f.welcome,f.gameWindows,f.typography,f.appearance,f.tools,f.undo,f.conflicts,
        f.recovery,f.disableAll,f.favorites,f.nextSteps}
    for _,card in pairs(f.cards) do f.bodyNodes[#f.bodyNodes+1]=card.card end
    for _,node in ipairs(f.bodyNodes) do node:SetParent(content) end
    scroll:SetScript("OnMouseWheel",function(_,delta) self:ScrollConfig((f.scrollOffset or 0)-delta*(f.scrollStep or 60)) end)
    local bar=CreateFrame("Slider",nil,f,"BackdropTemplate"); f.bodyScrollbar=bar; self.HUD:Skin(bar)
    bar:SetWidth(12); bar:SetOrientation("VERTICAL"); bar:SetMinMaxValues(0,1); bar:SetValueStep(1); bar:SetObeyStepOnDrag(true)
    bar:SetThumbTexture(self.HUD.texture); local thumb=bar:GetThumbTexture(); thumb:SetSize(10,36); thumb:SetVertexColor(.12,.72,.86,1)
    bar:SetScript("OnValueChanged",function(_,value) if not f.updatingScrollbar then self:ScrollConfig(value) end end)
    bar:EnableMouseWheel(true); bar:SetScript("OnMouseWheel",scroll:GetScript("OnMouseWheel"))
end
function FS:ScrollConfig(value)
    local f=self.window; if not f or not f.bodyScroll then return end
    value=math.max(0,math.min(f.scrollMaximum or 0,value or 0)); f.scrollOffset=value
    if f.section=="library" and not f.embeddedPage then self.Eclipse:ScrollLibrary(f,value) end
    f.bodyScroll:SetVerticalScroll(value)
    f.updatingScrollbar=true; f.bodyScrollbar:SetValue(value); f.updatingScrollbar=false
end
function FS:FitConfigViewport(bodyTop,contentBottom)
    local f=self.window
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local saved=self.db.layout.frames.ControlCenter
    local frameWidth,height=f:GetWidth(),760
    local scale=math.max(.1,math.min(saved and saved.scale or 1,(w-32)/frameWidth,(h-32)/height))
    f:SetScale(scale)
    local viewport=math.max(1,height-bodyTop-14)
    f.bodyTop=bodyTop
    f.bodyScroll:ClearAllPoints(); f.bodyScroll:SetPoint("TOPLEFT",f.contentLeft,-bodyTop); f.bodyScroll:SetSize(f.contentWidth,viewport)
    f.bodyContent:SetSize(f.contentWidth,math.max(1,contentBottom+12))
    if f.bodyScroll.UpdateScrollChildRect then f.bodyScroll:UpdateScrollChildRect() end
    f.scrollMaximum=math.max(0,f.bodyContent:GetHeight()-viewport)
    local bar=f.bodyScrollbar
    bar:ClearAllPoints(); bar:SetPoint("TOPLEFT",f.contentLeft+f.contentWidth+6,-bodyTop-8)
    bar:SetHeight(viewport-16); bar:SetWidth(6); bar:SetMinMaxValues(0,f.scrollMaximum)
    local thumb=bar:GetThumbTexture()
    thumb:SetSize(5,math.max(40,math.floor((viewport-16)*viewport/(viewport+f.scrollMaximum))))
    thumb:SetVertexColor(self.Themes:Accent())
    bar:SetShown(f.scrollMaximum>0)
    f.scrollStep=62
    self:ScrollConfig(f.scrollOffset)
    local hw,hh=frameWidth*scale/2,height*scale/2
    local x=saved and saved.x or self.db.window.x; local y=saved and saved.y or h/2+self.db.window.y
    x=math.max(-w/2+hw+16,math.min(w/2-hw-16,x)); y=math.max(hh+16,math.min(h-hh-16,y))
    f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"BOTTOM",x/scale,y/scale)
    self:FitDockedTool(f.embeddedPage)
end
