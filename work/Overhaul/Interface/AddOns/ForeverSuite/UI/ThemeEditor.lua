local _,FS=...
local T,H,F,P=FS.Themes,FS.HUD,FS.Typography,FS.modules.Profiles
local D={}
FS.ThemeEditor=D

local colors={{"accent","Accent"},{"surface","Background"},{"border","Border"}}
local choices={
    {"base","Base theme",T.names},
    {"opacity","Window opacity",{40,50,60,70,80,90,95,100}},
    {"background","Background",{"Solid","Textured"}},
    {"trim","Border",{"Fine","Bold"}},
    {"family","Global font",F.options[1].values},
    {"scale","Global text scale",F.options[2].values},
    {"weight","Font weight",F.options[4].values},
    {"outline","Text outline",F.options[5].values},
}
local function hex(c)
    return ("%02X%02X%02X"):format(math.floor(c[1]*255+.5),math.floor(c[2]*255+.5),math.floor(c[3]*255+.5))
end
local function percent(n) return math.floor(n+.5).."%" end

function D:PaletteFields(spec)
    local f=self.panel
    local pal=T:Palette(T:Index(self.draft.base))
    self.filling=true
    for _,pair in ipairs(colors) do
        local key=pair[1]
        f.controls[key]:SetText(spec and spec[key] or hex(pal[key]))
    end
    self.filling=nil
end

function D:Read()
    local d,f=self.draft,self.panel
    local spec={name="Custom palette",author="Local",base=d.base}
    for _,pair in ipairs(colors) do
        local key=pair[1]
        local value=f.controls[key]:GetText():gsub("^#",""):upper()
        if not value:match("^%x%x%x%x%x%x$") then return nil,"Enter six hex digits for "..pair[2].."." end
        spec[key]=value
    end
    if not FS.Community:Theme(spec) then return nil,"Choose a darker background or a brighter accent for readable text." end
    return spec
end

function D:Refresh()
    if self.filling or not self.draft then return end
    local d,f=self.draft,self.panel
    local spec,err=self:Read()
    for _,option in ipairs(choices) do
        local key=option[1]
        local value=key=="scale" and percent(d.scale*100) or key=="opacity" and percent(d.opacity) or d[key]
        f.controls[key]:SetText(option[2])
        FS.Eclipse:Value(f.controls[key],key=="base" and T:DisplayName(value) or value)
    end
    f.apply:SetEnabled(spec~=nil)
    f.status:SetText(err or "Preview only. Applying saves a restore point and keeps module font overrides.")
    if not spec then self:Layout();return end
    local pal=FS.Community:Palette(spec)
    local sample=f.sample
    T:Register(sample,"Panel",T:Index(d.base))
    T:WindowSurface(sample,d,pal)
    for _,pair in ipairs(colors) do
        local key=pair[1]
        f.controls[key].chip:SetColorTexture(unpack(pal[key]))
    end
    sample.title:SetTextColor(unpack(pal.accent))
    sample.fill:SetColorTexture(unpack(pal.accent))
    sample.track:SetColorTexture(unpack(pal.sidebar))
    local global=FS.db.typography.global
    local path=d.weight=="Bold" and F.boldFont or F.families[d.family]
    local flags=d.outline=="Thin" and "OUTLINE" or d.outline=="Thick" and "THICKOUTLINE" or ""
    local size=global.size>0 and global.size or 15
    sample.title:SetFont(path,math.min(36,size*d.scale),flags)
    sample.caption:SetFont(path,math.min(36,(global.size>0 and size or 12)*d.scale),flags)
    self:Layout()
end

function D:Cycle(option)
    local key,values=option[1],option[3]
    local nextValue=values[1]
    for i,value in ipairs(values) do if value==self.draft[key] then nextValue=values[i%#values+1];break end end
    self.draft[key]=nextValue
    if key=="base" then self:PaletteFields() end
    self:Refresh()
end

function D:Reset()
    self.draft={base=self.draft.base,opacity=100,background="Solid",trim="Fine",family="Default",scale=1,weight="Default",outline="Default"}
    self:PaletteFields()
    self:Refresh()
end

function D:Apply()
    local d,f=self.draft,self.panel
    if not d or not P:Allowed() then return false end
    if self.db~=FS.db or self.profile~=FS.db.profiles.current then
        f.status:SetText("Profile changed. Reopen Theme Editor to edit that profile.")
        return false
    end
    local spec,err=self:Read()
    if not spec then f.status:SetText(err);return false end
    local current=FS.db.appearance.community
    if current and current.base==spec.base and current.accent==spec.accent and current.surface==spec.surface and current.border==spec.border then
        spec=current
    end
    local style={opacity=d.opacity,background=d.background,trim=d.trim}
    local global=FS.db.typography.global
    local fontsChanged=global.family~=d.family or global.scale~=d.scale or global.weight~=d.weight or global.outline~=d.outline
    local previous=FS.db.appearance.editor
    if previous and previous.opacity==d.opacity and previous.background==d.background and previous.trim==d.trim
        and current==spec and not fontsChanged then
        f.status:SetText("No changes to apply.")
        return false
    end
    P:Backup(self.profile,nil,"Before theme edit")
    if not T:Set(d.base,spec,style) then return false end
    if fontsChanged then
        global.family,global.scale,global.weight,global.outline=d.family,d.scale,d.weight,d.outline
        F:Apply()
    end
    P:PersistCurrent()
    self:Refresh()
    f.status:SetText("Applied to "..self.profile..". Restore the previous look in /fs backups.")
    return true
end

local function at(frame,x,y)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT",x,-y)
end

function D:Layout()
    local f=self.panel
    local y=16+math.max(H:TextHeight(f.heading,550,2),H:FitButton(f.back,2,34))+14
    at(f.note,24,y)
    y=y+H:TextHeight(f.note,824,3)+14
    for i=1,#choices,2 do
        local a,b=f.controls[choices[i][1]],f.controls[choices[i+1][1]]
        at(a,24,y);at(b,442,y)
        local height=math.max(H:FitButton(a,2,40),H:FitButton(b,2,40))
        a:SetHeight(height); b:SetHeight(height)
        y=y+height+10
    end
    local titleHeight,fieldHeight=0,36
    for i,pair in ipairs(colors) do
        local field=f.controls[pair[1]]
        at(field.label,24+(i-1)*280,y)
        titleHeight=math.max(titleHeight,H:TextHeight(field.label,264,2))
        local _,size=field:GetFont()
        fieldHeight=math.max(fieldHeight,(size or 14)+12)
    end
    y=y+titleHeight+5
    for i,pair in ipairs(colors) do
        local field=f.controls[pair[1]]
        at(field,24+(i-1)*280,y)
        field:SetHeight(fieldHeight)
    end
    y=y+fieldHeight+15
    local sample=f.sample
    at(sample,24,y)
    local height=14+H:TextHeight(sample.title,776,2)+8
    at(sample.caption,22,height)
    height=height+H:TextHeight(sample.caption,776,2)+12
    at(sample.track,22,height);sample:SetHeight(height+24)
    y=y+sample:GetHeight()+14
    at(f.status,24,y)
    y=y+H:TextHeight(f.status,824,3)+14
    at(f.reset,24,y);at(f.apply,442,y)
    f:SetHeight(y+math.max(H:FitButton(f.reset,2,36),H:FitButton(f.apply,2,36))+24)
    if FS.window.embeddedPage==f then FS:LayoutConfigText() end
end

function D:Create()
    local f=CreateFrame("Frame",nil,FS:CreateConfigWindow().bodyContent)
    f:SetSize(872,540)
    f.controls={}
    f.heading=H:Label(f,"Theme Editor",24,-18,550,"ForeverSuiteFontLarge")
    FS:ApplyFont(f.heading,20)
    f.back=H:Button(f,"Back to Themes",596,-16,252,function() FS:ShowThemePicker() end)
    f.note=H:Label(f,"Window styles affect the Control Center and tool windows. Changing the base replaces the three colors. Enter hex colors such as #AA91FF.",24,0,824)
    for _,option in ipairs(choices) do
        local entry=option
        f.controls[entry[1]]=H:Button(f,"",0,0,406,function() D:Cycle(entry) end)
    end
    for _,pair in ipairs(colors) do
        local input=FS.Tools:Edit(f,0,0,264)
        input:SetMaxLetters(7)
        input.label=H:Label(f,pair[2],0,0,264)
        input.chip=input:CreateTexture(nil,"ARTWORK")
        input.chip:SetSize(24,22);input.chip:SetPoint("RIGHT",-10,0)
        input:SetTextInsets(10,44,0,0)
        input:SetScript("OnTextChanged",function() D:Refresh() end)
        input:SetScript("OnEnterPressed",function(field) field:ClearFocus() end)
        f.controls[pair[1]]=input
    end
    local sample=CreateFrame("Frame",nil,f,"BackdropTemplate")
    f.sample=sample
    sample.fsThemeSample=true
    sample:SetSize(824,110)
    sample:SetBackdrop({bgFile=H.texture,edgeFile=H.texture,edgeSize=1})
    sample.title=H:Label(sample,"ForeverSuite    /    Group ready",22,-14,776)
    sample.caption=H:Label(sample,"Dungeon progress    3 of 4 bosses",22,0,776)
    sample.track=sample:CreateTexture(nil,"ARTWORK");sample.track:SetSize(780,7)
    sample.fill=sample:CreateTexture(nil,"OVERLAY");sample.fill:SetSize(585,7);sample.fill:SetPoint("LEFT",sample.track,"LEFT")
    f.status=H:Label(f,"",24,0,824)
    f.reset=H:Button(f,"Reset preview",0,0,406,function() D:Reset() end)
    f.apply=H:Button(f,"Apply to profile",0,0,406,function() D:Apply() end)
    FS.Eclipse:StyleButton(f.reset,"Reset")
    FS.Eclipse:StyleButton(f.apply,"Check")
    FS.Eclipse:Selected(f.apply,true)
    f:SetScript("OnHide",function() D.db=nil;D.profile=nil;D.draft=nil end)
    return f
end

function D:Show()
    if not P:Allowed() then return end
    self.panel=self.panel or self:Create()
    if not FS:ShowEmbedded(self.panel,"settings") then return end
    local a,global=FS.db.appearance,FS.db.typography.global
    local style=a.editor or {}
    self.db,self.profile=FS.db,FS.db.profiles.current
    self.draft={base=T:Index(a.theme) and a.theme or T.names[1],family=global.family,scale=global.scale,
        weight=global.weight,outline=global.outline,opacity=style.opacity or 100,trim=style.trim or "Fine",background=style.background or "Textured"}
    self:PaletteFields(a.community)
    self:Refresh()
    return self.panel
end
