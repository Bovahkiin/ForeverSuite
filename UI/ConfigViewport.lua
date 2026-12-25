local _,FS=...
function FS:CreateConfigViewport(f)
    local scroll=CreateFrame("ScrollFrame",nil,f); f.bodyScroll=scroll
    scroll:EnableMouseWheel(true); scroll:SetClipsChildren(true)
    if scroll.SetMouseClickEnabled then scroll:SetMouseClickEnabled(false) end
    local content=CreateFrame("Frame",nil,scroll); f.bodyContent=content; content:SetWidth(f.contentWidth); content:SetPoint("TOPLEFT",0,0); scroll:SetScrollChild(content)
    f.bodyNodes={f.clearModuleSearch,f.moduleFilterButton,f.emptyModules,f.settingsHeading,f.modulesHeading,f.profilesHeading,
        f.general,f.minimap,f.welcome,f.help,f.typography,f.appearance,f.tools,f.undo,f.addons,f.recovery,f.workbench,f.disableAll,f.favorites,f.nextSteps,f.included,f.modulesPage,f.characterOverview}
    for _,card in pairs(f.cards) do f.bodyNodes[#f.bodyNodes+1]=card.card end
    for _,node in ipairs(f.bodyNodes) do node:SetParent(content) end
    f.minimap.label:SetParent(content); f.welcome.label:SetParent(content)
    scroll:SetScript("OnMouseWheel",function(_,delta) self:ScrollConfig((f.scrollOffset or 0)-delta*(f.scrollStep or 60)) end)
    local bar=CreateFrame("Slider",nil,f,"BackdropTemplate"); f.bodyScrollbar=bar; self.HUD:Skin(bar)
    bar:SetWidth(12); bar:SetOrientation("VERTICAL"); bar:SetMinMaxValues(0,1); bar:SetValueStep(1); bar:SetObeyStepOnDrag(true)
    bar:SetThumbTexture(self.HUD.texture); local thumb=bar:GetThumbTexture(); thumb:SetSize(10,36); thumb:SetVertexColor(.12,.72,.86,1)
    bar:SetScript("OnValueChanged",function(_,value) if not f.updatingScrollbar then self:ScrollConfig(value) end end)
    bar:EnableMouseWheel(true); bar:SetScript("OnMouseWheel",scroll:GetScript("OnMouseWheel"))
    local scrollX=f.contentLeft+f.contentWidth+4
    f.scrollUp=self.HUD:Button(f,"^",scrollX,-200,14,function() self:ScrollConfig((f.scrollOffset or 0)-(f.scrollStep or 60)) end)
    f.scrollDown=self.HUD:Button(f,"v",scrollX,-700,14,function() self:ScrollConfig((f.scrollOffset or 0)+(f.scrollStep or 60)) end)
end
function FS:ScrollConfig(value)
    local f=self.window; if not f or not f.bodyScroll then return end
    value=math.max(0,math.min(f.scrollMaximum or 0,value or 0)); f.scrollOffset=value
    f.bodyScroll:SetVerticalScroll(value)
    f.updatingScrollbar=true; f.bodyScrollbar:SetValue(value); f.updatingScrollbar=false
    f.scrollUp:SetEnabled(value>0); f.scrollDown:SetEnabled(value<(f.scrollMaximum or 0))
end
-- Keep the main tabs fixed. Only the shortcuts scroll on small screens or
-- with large fonts, independently of the selected page.
function FS:CreateQuickLinksViewport(f)
    local scroll=CreateFrame("ScrollFrame",nil,f); f.quickScroll=scroll
    scroll:SetClipsChildren(true); scroll:EnableMouseWheel(true)
    local content=CreateFrame("Frame",nil,scroll); content:SetSize(f.sidebarWidth-32,1)
    scroll:SetScrollChild(content); scroll.content=content
    local bar=CreateFrame("Slider",nil,f,"BackdropTemplate"); scroll.bar=bar; self.HUD:Skin(bar)
    bar:SetWidth(10); bar:SetOrientation("VERTICAL"); bar:SetValueStep(1); bar:SetObeyStepOnDrag(true)
    bar:SetThumbTexture(self.HUD.texture); bar:GetThumbTexture():SetSize(8,28); bar:GetThumbTexture():SetVertexColor(.12,.72,.86,1)
    bar:SetScript("OnValueChanged",function(_,value) scroll:SetVerticalScroll(value) end)
    scroll:SetScript("OnMouseWheel",function(_,delta)
        local offset=math.max(0,math.min(scroll.maximum,scroll:GetVerticalScroll()-delta*scroll.step))
        scroll:SetVerticalScroll(offset); bar:SetValue(offset)
    end)
    for _,b in ipairs(f.quickLinks) do b:SetParent(content) end
end
local function layoutQuickLinks(f,height)
    local scroll=f.quickScroll
    local width,h=f.sidebarWidth-32,height-f.quickTop-14
    scroll:ClearAllPoints(); scroll:SetPoint("TOPLEFT",16,-f.quickTop); scroll:SetSize(width,h)
    local y=0
    for _,b in ipairs(f.quickLinks) do
        local tool=b.quickTool
        if tool then b:SetEnabled(FS:IsModuleEnabled("Workbench") and (not tool.owner or FS:IsModuleEnabled(tool.owner))) end
        local label=b.fsLabel
        label:SetJustifyH("LEFT"); label:ClearAllPoints(); label:SetPoint("LEFT",b,"LEFT",12,0)
        local bh=math.max(30,FS.HUD:TextHeight(label,width-20,3)+10)
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",0,-y); b:SetSize(width,bh)
        y=y+bh+6
    end
    scroll.content:SetHeight(y-6)
    if scroll.UpdateScrollChildRect then scroll:UpdateScrollChildRect() end
    scroll.maximum=math.max(0,y-6-h); scroll.step=f.quickLinks[1]:GetHeight()+6
    local offset=math.min(scroll.maximum,scroll:GetVerticalScroll())
    local bar=scroll.bar
    bar:ClearAllPoints(); bar:SetPoint("TOPLEFT",scroll,"TOPRIGHT",2,0); bar:SetHeight(h)
    bar:SetMinMaxValues(0,math.max(1,scroll.maximum)); bar:SetValue(offset); bar:SetShown(scroll.maximum>0)
    scroll:SetVerticalScroll(offset)
end
function FS:FitConfigViewport(bodyTop,contentBottom,footer,naturalHeight)
    local f=self.window; if not f or not f.bodyScroll then return end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight(); local saved=self.db.layout.frames.ControlCenter
    local requested=saved and saved.scale or 1
    local frameWidth=f:GetWidth()
    local scale=math.min(requested,(w-32)/frameWidth)
    local minimum=math.max(bodyTop+footer+48+120,f.quickTop+148)
    scale=math.max(.1,math.min(scale,(h-32)/minimum))
    local height=math.min(naturalHeight,(h-32)/scale)
    f:SetHeight(height); f:SetScale(scale)
    layoutQuickLinks(f,height)
    local viewport=math.max(1,height-bodyTop-footer-48)
    f.bodyTop=bodyTop
    f.bodyScroll:ClearAllPoints(); f.bodyScroll:SetPoint("TOPLEFT",f.contentLeft,-bodyTop); f.bodyScroll:SetSize(f.contentWidth,viewport)
    f.bodyContent:SetSize(f.contentWidth,math.max(1,contentBottom+12))
    if f.bodyScroll.UpdateScrollChildRect then f.bodyScroll:UpdateScrollChildRect() end
    f.scrollMaximum=math.max(0,f.bodyContent:GetHeight()-viewport)
    local scrollX=f.contentLeft+f.contentWidth+4
    local bar=f.bodyScrollbar; bar:ClearAllPoints(); bar:SetPoint("TOPLEFT",scrollX,-bodyTop-25); bar:SetHeight(math.max(1,viewport-50)); bar:SetMinMaxValues(0,f.scrollMaximum)
    f.scrollUp:ClearAllPoints(); f.scrollUp:SetPoint("TOPLEFT",scrollX,-bodyTop); f.scrollUp:SetHeight(22)
    f.scrollDown:ClearAllPoints(); f.scrollDown:SetPoint("TOPLEFT",scrollX,-bodyTop-viewport+22); f.scrollDown:SetHeight(22)
    for _,b in ipairs({f.scrollUp,f.scrollDown}) do
        b.fsLabel:SetFont(self.font,12,""); b.fsLabel:SetWidth(14); b.fsLabel:SetHeight(16)
    end
    for _,control in ipairs({bar,f.scrollUp,f.scrollDown}) do control:SetShown(f.scrollMaximum>0) end
    local _,size=f.cards.Bags.heading:GetFont(); f.scrollStep=math.max(40,(size or 14)*3)
    self:ScrollConfig(f.scrollOffset)
    local hw,hh=frameWidth*scale/2,height*scale/2
    local x=saved and saved.x or self.db.window.x; local y=saved and saved.y or h/2+self.db.window.y
    x=math.max(-w/2+hw+16,math.min(w/2-hw-16,x)); y=math.max(hh+16,math.min(h-hh-16,y))
    f:ClearAllPoints(); f:SetPoint("CENTER",UIParent,"BOTTOM",x/scale,y/scale)
end
