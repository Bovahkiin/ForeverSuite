local _,FS=...
local T={}; FS.Tools=T
local emptyRows={}
-- Keep nil positions and trailing nils without allocating a table per API call.
local function safeResults(ok,...)
    if not ok then return nil end
    local count=select("#",...)
    if count==0 then return nil end
    for i=1,count do
        if not FS.HUD:Safe((select(i,...))) then return nil end
    end
    return ...
end
function T:Call(fn,...)
    if type(fn)~="function" then return nil end
    return safeResults(pcall(fn,...))
end
function T:Number(value) return FS.HUD:Safe(value) and type(value)=="number" and value==value and math.abs(value)<1e15 end
function T:Text(value) return FS.HUD:Safe(value) and type(value)=="string" and value or "" end
function T:Edit(parent,x,y,width)
    local f=CreateFrame("EditBox",nil,parent,"BackdropTemplate"); FS.Eclipse:Surface(f,"input"); f:SetSize(width,30); f:SetPoint("TOPLEFT",x,y)
    f:EnableMouse(true); if f.SetMouseClickEnabled then f:SetMouseClickEnabled(true) end
    if f.SetTextInsets then f:SetTextInsets(10,10,0,0) end
    f:SetFrameLevel(parent:GetFrameLevel()+2)
    f:SetAutoFocus(false); FS:ApplyFont(f,14,""); f:SetText("")
    f:SetScript("OnMouseDown",function(b) b:SetFocus() end)
    f:SetScript("OnEscapePressed",function(b) b:ClearFocus() end); return f
end
function T:SearchField(input)
    local glyph=FS.Eclipse:Icon(input,"Search",17)
    glyph:SetPoint("LEFT",input,"LEFT",12,0)
    input:SetTextInsets(38,12,0,0)
    return glyph
end

-- Both profile import and standalone text dialogs share a narrow scroll track.
-- Height changes also happen when the preview opens, without an edit event.
function T:SyncTextScroll(scroll,offset,edit)
    if scroll.fsSyncing then return end
    edit=edit or scroll.fsEdit or (scroll.GetScrollChild and scroll:GetScrollChild())
    if not edit then return end
    scroll.fsEdit=edit
    local h=scroll:GetHeight()
    if h<=0 then return end
    local maximum=math.max(0,edit:GetHeight()-h)
    local value=math.max(0,math.min(maximum,offset or scroll:GetVerticalScroll()))
    local bar=scroll.fsBar
    scroll.fsSyncing=true
    if maximum~=scroll.fsMaximum or scroll.fsViewport~=h then
        scroll.fsMaximum=maximum; scroll.fsViewport=h
        local track=math.max(16,h-8)
        bar:SetHeight(track)
        bar:SetMinMaxValues(0,math.max(1,maximum))
        bar:GetThumbTexture():SetHeight(math.min(track,math.max(24,track*h/(h+maximum))))
        bar:SetShown(maximum>0)
    end
    bar:SetValue(value)
    if value~=scroll:GetVerticalScroll() then scroll:SetVerticalScroll(value) end
    scroll.fsSyncing=nil
end
function T:ScrollFrame(parent)
    local scroll=CreateFrame("ScrollFrame",nil,parent)
    FS.Eclipse:Surface(parent,"input")
    local bar=CreateFrame("Slider",nil,parent,"BackdropTemplate")
    scroll.fsBar=bar
    bar:SetWidth(8); bar:SetPoint("TOPRIGHT",-8,-8)
    bar:SetOrientation("VERTICAL"); bar:SetValueStep(1); bar:SetObeyStepOnDrag(true)
    bar:SetThumbTexture(FS.HUD.texture)
    local thumb=bar:GetThumbTexture(); thumb:SetSize(5,24)
    FS.Themes:Paint(thumb,"SetVertexColor",.67,.57,1,1)
    bar:Hide()
    local function wheel(_,delta) T:SyncTextScroll(scroll,scroll:GetVerticalScroll()-delta*51) end
    bar:SetScript("OnValueChanged",function(_,value) T:SyncTextScroll(scroll,value) end)
    scroll:SetScript("OnVerticalScroll",function(_,value) T:SyncTextScroll(scroll,value) end)
    scroll:EnableMouseWheel(true); scroll:SetScript("OnMouseWheel",wheel)
    bar:EnableMouseWheel(true); bar:SetScript("OnMouseWheel",wheel)
    return scroll
end
local function rowKey(row)
    return row and (row.id or row.roll or row.index or row.command or row.name or row.pin or row.text)
end
local function matchingPage(rows,query,offset,size)
    local page,count={},0
    for _,row in ipairs(rows) do
        local searchable=row.searchText or row.text or ""
        if string.find(string.lower(searchable),query,1,true) then
            count=count+1
            if count>offset and count<=offset+size then page[#page+1]=row end
        end
    end
    return page,count
end
function T:Module(name,key,title,description,defaults,events)
    local M={name=name,key=key,title=title,description=description,options={},actions={},rows={}}
    defaults.enabled=true; FS.defaults[key]=defaults; FS:RegisterModule(name,M)
    function M:Data() return FS.db[self.key] end
    function M:NormalizeSettings()
        FS:ApplyDefaults(self:Data(),FS.defaults[self.key])
        for _,option in ipairs(self.options) do if option.values then
            local valid=false; for _,value in ipairs(option.values) do if self:Data()[option.key]==value then valid=true; break end end
            if not valid then self:Data()[option.key]=FS.defaults[self.key][option.key] end
        end end
        if self.Normalize then self:Normalize() end
    end
    function M:RefreshSettings()
        if not self.settings then return end
        for i,option in ipairs(self.options) do
            local value=FS.Compatibility:WindowOption(self.name,option.key,self:Data()[option.key])
            local caption=FS:OptionText(value)
            if option.format then caption=option.format(value) end
            local button=self.settings[option.key]
            if not option.values and type(value)=="boolean" then
                button:SetText(option.label)
                FS.Eclipse:Toggle(button,value)
            elseif #tostring(caption)<=16 then
                button:SetText(option.label)
                FS.Eclipse:Value(button,tostring(caption))
            else
                FS.Eclipse:Value(button,nil)
                button:SetText(option.label.."  ·  "..caption)
            end
            button:SetShown(not self.settings.optionPages or math.floor((i-1)/12)+1==self.settings.optionsPage)
        end
        local f=self.settings
        if f.open then f.open:SetEnabled(FS:IsModuleEnabled(self.name)) end
        if f.optionPages then
            f.optionsPageLabel:SetText(FS.L.M_TOOLS_SETTINGS_3..f.optionsPage.." / "..f.optionPages)
            f.previousOptions:SetEnabled(f.optionsPage>1); f.nextOptions:SetEnabled(f.optionsPage<f.optionPages)
        end
        if f.LayoutText then f:LayoutText() end
    end
    function M:CreateSettings(host)
        local H=FS.HUD; local f=CreateFrame("Frame",nil,host,"BackdropTemplate"); self.settings=f; H:Skin(f)
        f.fsFontModule=self.name
        f:SetBackdropColor(unpack(FS.Themes:Palette().surface))
        f:SetSize(900,420); f:SetPoint("TOPLEFT",24,FS.settingsTop); f:SetFrameLevel(host:GetFrameLevel()+30); f:EnableMouse(true)
        f.back=H:Button(f,FS.Text.back,632,-16,244,function() f:Hide() end)
        local help=T:GetToolHelp(self)
        local badge=FS.Eclipse:Icon(f,FS.Eclipse:ModuleIcon(self.name),24)
        badge:SetPoint("TOPLEFT",24,-21)
        FS.Eclipse:StyleButton(f.back,"Home")
        f.heading=H:Label(f,self.title..FS.L.M_TOOLS_SETTINGS_2,64,-20,556)
        f.heading.fsFace=FS.boldFont
        FS:ApplyFont(f.heading,19)
        f.heading:SetTextColor(.99,.96,.89,1)
        f.description=H:Label(f,help.summary or self.description,24,-65,852,"ForeverSuiteFontNormal")
        f.description:SetTextColor(.72,.72,.82,1)
        H:SetHelp(f.description,self.description)
        local compact=#self.options>12
        if compact then f.optionPages=math.ceil(#self.options/12); f.optionsPage=1 end
        for i,option in ipairs(self.options) do
            local slot=compact and (i-1)%12 or i-1
            f[option.key]=H:Button(f,"",24+slot%2*432,-110-math.floor(slot/2)*50,420,function()
                if self.name=="Map" and option.key=="navigation" and not FS.Compatibility:RequestWaypointToggle() then return end
                if option.values then
                    local index=1; for j,value in ipairs(option.values) do if self:Data()[option.key]==value then index=j%#option.values+1; break end end
                    self:Data()[option.key]=option.values[index]
                elseif not FS.Compatibility:ToggleWindowOption(self.name,option.key) then self:Data()[option.key]=not self:Data()[option.key] end
                self:SettingsChanged()
            end)
            H:SetHelp(f[option.key],option.help)
        end
        if compact then
            f.previousOptions=H:Button(f,FS.L.M_TOOLS_PREVIOUS_SETTINGS,20,-318,170,function() f.optionsPage=math.max(1,f.optionsPage-1); self:RefreshSettings() end)
            f.nextOptions=H:Button(f,FS.L.M_TOOLS_NEXT_SETTINGS,700,-318,170,function() f.optionsPage=math.min(f.optionPages,f.optionsPage+1); self:RefreshSettings() end)
            f.optionsPageLabel=H:Label(f,"",330,-322,240)
            f.optionsPageLabel:SetJustifyH("CENTER")
        end
        f.hint=H:Label(f,FS.L.M_TOOLS_SAVED_AUTOMATICALLY,20,compact and -355 or -335,850)
        H:SetHelp(f.hint,self.settingsHint)
        f.open=H:Button(f,self.openLabel or FS.L.M_TOOLS_OPEN..self.title,24,compact and -380 or -370,852,function()
            if self.settingsAction then self:settingsAction() else self:ShowWindow() end
        end)
        FS.Eclipse:StyleButton(f.open,FS.Eclipse:ModuleIcon(self.name))
        local module=self
        function f:LayoutText()
            local function at(frame,x,y) frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",x,-y) end
            local header=math.max(H:FitButton(self.back,2,38),H:TextHeight(self.heading,556,2)+8)
            local descriptionTop=math.max(65,12+header+10)
            at(self.description,24,descriptionTop)
            local descriptionHeight=H:TextHeight(self.description,852,3)
            local start=math.max(110,descriptionTop+descriptionHeight+12)
            start=FS.Beginner:AdvancedTop(self,start)
            local rowHeight=50
            for _,option in ipairs(module.options) do rowHeight=math.max(rowHeight,H:FitButton(self[option.key],3,42)+8) end
            for i,option in ipairs(module.options) do
                local slot=compact and (i-1)%12 or i-1
                local b=self[option.key]
                at(b,24+slot%2*432,start+math.floor(slot/2)*rowHeight)
                b:SetHeight(rowHeight-8)
            end
            local bottom=start+math.ceil(math.min(#module.options,12)/2)*rowHeight
            if compact then
                local navigationHeight=math.max(H:FitButton(self.previousOptions,2,34),H:FitButton(self.nextOptions,2,34),H:TextHeight(self.optionsPageLabel,240,2))
                at(self.previousOptions,24,bottom+4); at(self.nextOptions,706,bottom+4)
                at(self.optionsPageLabel,330,bottom+4+(navigationHeight-self.optionsPageLabel:GetHeight())/2)
                bottom=bottom+navigationHeight+16
            else bottom=bottom+12 end
            at(self.hint,24,bottom); bottom=bottom+H:TextHeight(self.hint,852,3)+10
            at(self.open,24,bottom); local height=bottom+H:FitButton(self.open,2,40)+10
            if self.clear then
                at(self.clear,24,height); self.clear:SetWidth(852)
                height=height+H:FitButton(self.clear,2,40)+10
            end
            self:SetHeight(math.max(240,height))
            if self.fsSettingsBound then FS:FitSettingsViewport(self)
            else self:SetScale(math.min(1,(UIParent:GetWidth()-40)/900,(UIParent:GetHeight()-40)/self:GetHeight())) end
        end
        self:RefreshSettings(); f:Hide(); return f
    end
    function M:CreateWindow()
        if self.window then return self.window end
        local H=FS.HUD; local f=CreateFrame("Frame","ForeverSuite"..self.name.."Window",UIParent,"BackdropTemplate"); self.window=f
        FS.Eclipse:Surface(f,"window")
        f.fsFontModule=self.name
        f:SetSize(660,540); f:SetPoint("CENTER"); f:SetScale(math.min(1,(UIParent:GetWidth()-32)/660,(UIParent:GetHeight()-32)/540))
        f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(b) if not b.fsEmbeddedInConfig and not InCombatLockdown() then b:StartMoving() end end)
        f:SetScript("OnDragStop",function(b)
            if b.fsEmbeddedInConfig then return end
            b:StopMovingOrSizing(); FS.Layout:Save("Tool:"..self.name,b,b:GetScale())
        end)
        f:SetScript("OnHide",function(b) b:StopMovingOrSizing(); GameTooltip:Hide() end)
        f.moduleIcon=FS.Eclipse:Icon(f,self.name=="Workbench" and "Grid" or FS.Eclipse:ModuleIcon(self.name),24)
        f.moduleIcon:SetPoint("TOPLEFT",16,-16)
        f.heading=H:Label(f,self.title,52,-16,286)
        f.heading.fsFace=FS.boldFont
        FS:ApplyFont(f.heading,18)
        f.heading:SetTextColor(.99,.96,.89,1)
        f.dismiss=FS.Eclipse:Close(f,function() f:Hide() end)
        f.control=H:Button(f,FS.L.M_TOOLS_CONTROL_CENTER,460,-10,148,function()
            if f.fsEmbeddedInConfig then FS:ClearEmbedded(true) else FS:ShowConfig() end
        end)
        f.toolSettings=H:Button(f,FS.L.M_TOOLS_SETTINGS,350,-10,104,function()
            if self.name=="Workbench" then self:ShowViewSettings(self:Data().view,self.selected and self.selected.name)
            else FS.Beginner:ShowModule(self.name) end
        end)
        FS.Eclipse:StyleButton(f.control,"Home")
        FS.Eclipse:StyleButton(f.toolSettings,"Sliders")
        f.summary=H:Label(f,"",16,-54,628)
        f.summary:SetTextColor(.78,.78,.88,1)
        f.search=T:Edit(f,16,-54,628); f.search:SetScript("OnTextChanged",function()
            self.page=1; self.selected=nil; self:Render()
        end)
        T:SearchField(f.search)
        f.searchHint=H:Label(f.search,FS.L.M_TOOLS_SEARCH,38,0,574)
        f.searchHint:SetTextColor(.64,.64,.76,1)
        f.searchHint:ClearAllPoints()
        f.searchHint:SetPoint("LEFT",f.search,"LEFT",38,0)
        f.status=H:Label(f,"",16,-94,628); f.status:SetHeight(40)
        f.status:SetTextColor(.82,.79,.92,1)
        f.emptyTitle=H:Label(f,"",32,0,596)
        f.emptyTitle.fsFace=FS.boldFont; FS:ApplyFont(f.emptyTitle,16)
        f.emptyText=H:Label(f,"",32,0,596)
        f.emptyText:SetTextColor(.69,.69,.79,1)
        f.emptyIcon=FS.Eclipse:Icon(f,"Search",26)
        f.emptyIcon:SetPoint("TOPLEFT",f.emptyTitle,"TOPLEFT",-42,-1)
        f.emptyAction=H:Button(f,"",32,0,276,function()
            local help=T:GetToolHelp(self)
            if help.start then help.start(self) end
        end)
        f.cells={}
        for i=1,9 do
            local b=H:Button(f,"",16,-140-(i-1)*32,628,function() self.selected=f.cells[i].row; if self.OnSelect then self:OnSelect(self.selected) end; self:Render() end)
            b.fsLabel:SetJustifyH("LEFT")
            b.fsLabel.fsFace=FS.font; FS:ApplyFont(b.fsLabel,13)
            b.focusRail=b:CreateTexture(nil,"ARTWORK")
            b.focusRail:SetPoint("TOPLEFT",1,-2); b.focusRail:SetPoint("BOTTOMLEFT",1,2)
            b.focusRail:SetWidth(3); b.focusRail.fsSuiteStyle=true; b.focusRail.ignoreInLayout=true
            FS.Themes:Paint(b.focusRail,"SetColorTexture",.67,.57,1,1)
            b.focusRail:Hide()
            b:HookScript("OnEnter",function(c)
                if c.row then
                    GameTooltip:SetOwner(c,"ANCHOR_RIGHT")
                    if c.row.link then GameTooltip:SetHyperlink(c.row.link) else GameTooltip:AddLine(c.row.text,1,1,1,true) end
                    if c.row.detailLine then GameTooltip:AddLine(c.row.detailLine,1,1,1,true) end
                    GameTooltip:Show()
                end
            end)
            b:HookScript("OnLeave",function() GameTooltip:Hide() end); f.cells[i]=b
        end
        f.previous=H:Button(f,FS.Text.previous,16,-438,110,function() self.page=math.max(1,(self.page or 1)-1); self:Render() end)
        f.pageLabel=H:Label(f,"",142,-446,235); f.pageLabel:SetJustifyH("CENTER")
        f.next=H:Button(f,FS.Text.next,384,-438,110,function() self.page=(self.page or 1)+1; self:Render() end)
        f.close=H:Button(f,FS.Text.close,510,-438,134,function() f:Hide() end)
        local actionStart= #self.actions>3 and 206 or 316
        f.input=T:Edit(f,16,-480,actionStart-26)
        f.inputLabel=H:Label(f,"",16,0,628)
        f.inputHint=H:Label(f.input,"",10,0,600)
        f.inputHint:ClearAllPoints()
        f.inputHint:SetPoint("LEFT",f.input,"LEFT",10,0)
        f.input:SetScript("OnTextChanged",function()
            if T.UpdateToolControls then T:UpdateToolControls(self) end
        end)
        f.actionButtons={}
        for i,action in ipairs(self.actions) do f.actionButtons[i]=H:Button(f,action.label,actionStart+(i-1)*110,-480,104,function()
            local before=self.status; action.run(self,f.input:GetText())
            if self.status~=before then self.notice=self.status; self.noticeUntil=GetTime()+6 end
            self:Refresh()
        end) end
        function f:LayoutText()
            local function at(frame,x,y) frame:ClearAllPoints(); frame:SetPoint("TOPLEFT",x,-y) end
            -- Drawers and the Control Center share the live controls. Lay out
            -- both from the current host, including on the way back out.
            local body=self.fsToolDock and FS.window.contentWidth-48 or 628
            local extra=body-628
            self:SetWidth(body+32)
            at(self.heading,52,16)
            at(self.toolSettings,346+extra,10); self.toolSettings:SetWidth(108)
            at(self.control,460+extra,10)
            self.search:SetWidth(body); self.status:SetWidth(body)
            local headingWidth=extra+(self.fsContextLauncher and self.fsContextLauncher:IsShown() and 172 or self.toolSettings:IsShown() and 286 or 398)
            local y=math.max(56,H:TextHeight(self.heading,headingWidth,2)+28,H:FitButton(self.control,2,34)+22,H:FitButton(self.toolSettings,2,34)+22)
            if self.section then
                self.section:SetWidth(body-120)
                at(self.section,136,y); at(self.previousSection,16,y)
                y=y+math.max(H:FitButton(self.section,2,34),H:FitButton(self.previousSection,2,34))+10
            end
            at(self.summary,16,y); y=y+H:TextHeight(self.summary,body,2)+12
            if self.statistics and self.statistics:IsShown() then
                at(self.statistics,16,y); y=y+self.statistics:LayoutMetrics(body)+10
            end
            local _,searchSize=self.search:GetFont(); self.search:SetHeight(math.max(36,(searchSize or 14)+12)); at(self.search,16,y)
            H:TextHeight(self.searchHint,body-54,1)
            y=y+self.search:GetHeight()+12
            at(self.status,16,y)
            local hasStatus=(self.status:GetText() or "")~=""
            self.status:SetShown(hasStatus)
            if hasStatus then y=y+H:TextHeight(self.status,body,3)+12 end
            local listWidth=self.fsGatherList and math.floor((body-12)*.47) or body
            local rowHeight=34
            for i=1,math.min(#self.cells,self.visibleRows or 0) do
                local b=self.cells[i]
                b:SetWidth(listWidth)
                rowHeight=math.max(rowHeight,H:FitButton(b,2,self.fsGatherList and 44 or 34))
            end
            for i,b in ipairs(self.cells) do
                at(b,16,y+(i-1)*(rowHeight+5)); b:SetHeight(rowHeight)
            end
            if self.fsGatherList then
                local height=math.max(302,self.visibleRows*(rowHeight+5)-5)
                FS.GamePanels:LayoutGatherPreview(self,16+listWidth+12,y,body-listWidth-12,height)
                y=y+height+14
            elseif self.grid and (self.visibleRows or 0)>0 then
                for i,b in ipairs(self.grid) do at(b,16+extra/2+(i-1)%7*90,y+math.floor((i-1)/7)*52) end
                y=y+math.ceil(self.visibleRows/7)*52+10
            elseif self.visibleRows==0 then
                at(self.emptyTitle,72,y+12); y=y+H:TextHeight(self.emptyTitle,body-72,2)+20
                at(self.emptyText,72,y); y=y+H:TextHeight(self.emptyText,body-72,3)+14
                if self.emptyAction:IsShown() then at(self.emptyAction,72,y); self.emptyAction:SetWidth(276); y=y+H:FitButton(self.emptyAction,2,36)+14 end
                y=y+12
            else y=y+(self.visibleRows or 0)*(rowHeight+5)+10 end
            if self.input:IsShown() then
                at(self.inputLabel,16,y); y=y+H:TextHeight(self.inputLabel,body,1)+5
                local _,inputSize=self.input:GetFont(); self.input:SetSize(body,math.max(36,(inputSize or 14)+12))
                at(self.input,16,y); H:TextHeight(self.inputHint,body-28,1)
                y=y+self.input:GetHeight()+12
            end
            local shown=0
            for _,b in ipairs(self.actionButtons) do if b:IsShown() then shown=shown+1 end end
            local columns=shown==4 and 2 or math.min(3,math.max(1,shown))
            local width=(body-(columns-1)*8)/columns
            local actionHeight=0
            for _,b in ipairs(self.actionButtons) do
                if b:IsShown() then b:SetWidth(width); actionHeight=math.max(actionHeight,H:FitButton(b,2,36)) end
            end
            local slot=0
            for _,b in ipairs(self.actionButtons) do if b:IsShown() then
                at(b,16+slot%columns*(width+8),y+math.floor(slot/columns)*(actionHeight+8))
                b:SetHeight(actionHeight); slot=slot+1
            end end
            y=y+math.ceil(shown/columns)*(actionHeight+8)+8
            if self.pageLabel:IsShown() then
                self.previous:SetWidth(146); self.next:SetWidth(146)
                local footer=math.max(H:TextHeight(self.pageLabel,body-324,2),H:FitButton(self.previous,2,34),H:FitButton(self.next,2,34))
                at(self.previous,16,y); at(self.next,498+extra,y)
                self.previous:SetHeight(footer); self.next:SetHeight(footer)
                at(self.pageLabel,178,y+(footer-self.pageLabel:GetHeight())/2)
                y=y+footer+16
            end
            self:SetHeight(math.max(250,y))
            if self.fsToolDock then
                if FS.window.embeddedPage==self and self.fsToolDock.height~=self:GetHeight() then
                    self.fsToolDock.height=self:GetHeight()
                    FS:LayoutConfigText()
                end
                return
            end
            local saved=FS.db.layout.frames["Tool:"..self.fsToolName]
            self:SetScale(math.min(saved and saved.scale or 1,(UIParent:GetWidth()-32)/660,(UIParent:GetHeight()-32)/self:GetHeight()))
        end
        f.fsToolName=self.name
        f:HookScript('OnShow',function() if self.SyncLifecycle then self:SyncLifecycle() end end)
        f:HookScript('OnHide',function() if self.SyncLifecycle then self:SyncLifecycle() end end)
        UISpecialFrames[#UISpecialFrames+1]=f:GetName(); f:Hide(); FS.Layout:Register("Tool:"..self.name,f,self.title); return f
    end
    function M:Render()
        local f=self.window; if not f or not f:IsShown() then return end
        local rows=self.DisplayRows and self:DisplayRows() or self.rows or emptyRows
        local query=string.lower(f.search:GetText() or "")
        local size=math.min(#f.cells,f.fsContextRows or #f.cells)
        local gather=self.gatherFilter and self:Data().view=="Route Library"
        if gather then size=math.min(size,6) end
        local requested=math.max(1,self.page or 1)
        local offset=(requested-1)*size
        local count=#rows
        local matches
        if query~="" then matches,count=matchingPage(rows,query,offset,size) end
        local pages=math.max(1,math.ceil(count/size))
        self.page=math.min(requested,pages)
        if self.page~=requested then
            offset=(self.page-1)*size
            if matches then matches=matchingPage(rows,query,offset,size) end
        end
        local selectedKey=rowKey(self.selected)
        self.selected=nil
        if selectedKey~=nil then
            for _,row in ipairs(rows) do
                if rowKey(row)==selectedKey and (query=="" or string.find(string.lower(row.searchText or row.text or ""),query,1,true)) then
                    self.selected=row; break
                end
            end
        end
        local drawer=f.fsContextHost and not f.grid
        f.close:SetShown(not not drawer); f.dismiss:SetShown(not drawer)
        if drawer then f.status:Show() end
        f.visibleRows=0
        f.fsGatherList=gather and count>0
        f.fsGatherSelection=nil
        for i,b in ipairs(f.cells) do
            if i>size then b.row=nil elseif matches then b.row=matches[i] else b.row=rows[offset+i] end
            local caption=b.row and (b.row.listCaption or b.row.text) or ""; b:SetText(caption); b:SetShown(b.row~=nil)
            b:SetEnabled(not b.row or b.row.selectable~=false)
            if b.row then
                f.visibleRows=f.visibleRows+1
                -- Resolve only the spell rows on this page, after filtering.
                local spell=b.row.displaySpell
                if spell or b.fsSpellRow then
                    FS.Eclipse:GameIcon(b,spell and FS.HUD:SpellTexture(spell,nil,134400))
                    b.fsSpellRow=spell
                end
                local selected=self.selected~=nil and rowKey(b.row)==selectedKey
                if selected and f.fsGatherList then f.fsGatherSelection=b.row end
                FS.Eclipse:Selected(b,selected)
                b.focusRail:SetShown(selected)
            end
        end
        -- A previous page must never leave Load/Start pointing at a hidden route.
        if gather and not f.fsGatherSelection then self.selected=nil end
        if not f.fsGatherList and f.gatherPreview then f.gatherPreview.frame:Hide() end
        f.emptyIcon:SetShown(f.visibleRows==0 and not drawer)
        f.pageLabel:SetText(FS.L.M_TOOLS_PAGE..self.page.." / "..pages.."   ·   "..count..FS.L.M_TOOLS_ENTRIES)
        f.status:SetText(self.noticeUntil and GetTime()<self.noticeUntil and self.notice or self.status or (count==0 and FS.L.M_TOOLS_NO_ENTRIES_TO_SHOW_YET or FS.L.M_TOOLS_SELECT_AN_ENTRY_FOR_DETAILS))
        if T.UpdateToolControls then T:UpdateToolControls(self,count,pages) end
        if f.LayoutText then f:LayoutText() end
    end
    function M:Refresh() if self.Build then self:Build() end; self:Render() end
    function M:ShowWindow(inCenter)
        if not FS:IsModuleEnabled(self.name) then FS:Print(FS.L.M_TOOLS_ENABLE..self.title..FS.L.M_TOOLS_IN_THE_CONTROL_CENTER_FIRST); return end
        if InCombatLockdown() then FS:Print(FS.L.M_TOOLS_LEAVE_COMBAT_TO_OPEN_THIS_WINDOW); return end
        local f=self:CreateWindow()
        if FS:UseToolPage(f,inCenter) then
            if not FS:ShowToolPage(f,self.title) then return end
        else
            FS:CloseOtherWindows(f); f:Show()
        end
        self:Refresh()
        return f
    end
    function M:SettingsChanged()
        self:NormalizeSettings()
        if FS.Compatibility.conflictModules[self.name] then FS.Compatibility:QueueConflictScan() end
        if InCombatLockdown() then
            self.pending=true
            if self.events then FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",true) end
            return
        end
        self.pending=false
        self:SyncLifecycle()
        self:RefreshSettings()
        if not FS:IsModuleEnabled(self.name) then if self.StopCapture then self:StopCapture() end; if self.window then self.window:Hide() end; return end
        if self.Apply then self:Apply() end
        if self.window and self.window:IsShown() then self:Refresh() end
    end
    -- Keep declared events separate from live registrations. An unsubscribed
    -- event must be available again when its feature or window reopens.
    local function syncEvents(self,list,active,shown)
        if not list then return end
        for _,event in ipairs(list) do
            if event~="PLAYER_REGEN_ENABLED" then
                local wanted=active and (event~="COMBAT_LOG_EVENT_UNFILTERED" or CombatLogGetCurrentEventInfo)
                    and (not self.WantsEvent or self:WantsEvent(event,shown))
                FS:SetClientEventEnabled(self.events,event,wanted)
            end
        end
    end
    function M:SyncLifecycle()
        if not self.events or not self.ticker then return end
        local active=FS:IsModuleEnabled(self.name)
        local shown=active and self.window and self.window:IsShown() or false
        FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",active or self.pending)
        self.lifecycleActive=active
        syncEvents(self,events,active,shown)
        syncEvents(self,self.extraEvents,active,shown)
        self.runTick=active and self.Tick and (not self.WantsTick or self:WantsTick()) or false
        local callback=(self.runTick or (shown and not self.noWindowTick)) and self.ticker or nil
        if self.events:GetScript("OnUpdate")~=callback then
            self.tickElapsed=0
            self.events:SetScript("OnUpdate",callback)
        end
    end
    function M:Initialize()
        self.events=CreateFrame("Frame")
        FS:SetClientEventEnabled(self.events,"PLAYER_REGEN_ENABLED",true)
        self.events:SetScript("OnEvent",function(_,event,...)
            if event=="PLAYER_REGEN_ENABLED" then if self.pending then self:SettingsChanged() else self:SyncLifecycle() end; if FS:IsModuleEnabled(self.name) and self.Event then self:Event(event,...) end; return end
            if not FS:IsModuleEnabled(self.name) then return end
            if self.Event then self:Event(event,...) end
            if self.window and self.window:IsShown() and (not self.RefreshOnEvent or self:RefreshOnEvent(event,...)) then
                self:Refresh()
            end
        end)
        self.tickElapsed=0
        self.ticker=function(_,dt)
            self.tickElapsed=self.tickElapsed+dt
            local interval=FS.Performance.reduced and (self.name=="Quests" or self.name=="Map") and 3 or 1
            if self.tickElapsed<interval then return end
            self.tickElapsed=0
            if FS:IsModuleEnabled(self.name) then
                if self.runTick then self:Tick() end
                if not self.noWindowTick and self.window and self.window:IsShown() and (not self.RefreshOnTick or self:RefreshOnTick()) then self:Refresh() end
            end
        end
        self:SettingsChanged()
    end
    return M
end
