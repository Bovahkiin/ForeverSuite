local _,FS=...
local C,H,T,E,P=FS.Community,FS.HUD,FS.Tools,FS.Extensions,FS.modules.Profiles
local function tr(key,...) return FS:Tr("MARKET_"..key,...) end
local function panel(title,back)
    local f=CreateFrame("Frame",nil,FS:CreateConfigWindow().bodyContent)
    f:SetSize(880,552)
    f.title=H:Label(f,title,24,-22,580,"ForeverSuiteFontLarge")
    FS:ApplyFont(f.title,20)
    f.back=H:Button(f,FS.Text.back,696,-14,152,back)
    f.note=H:Label(f,"",24,-60,824)
    f.status=H:Label(f,"",24,-493,824)
    return f
end
local function button(f,key,x,y,width,action)
    local b=H:Button(f,tr(key),x,-y,width,action)
    H:FitButton(b,2,34)
    return b
end
local function showThemes() C:ShowThemes() end
local function showGuild() C:ShowGuild() end

local function creator(f)
    local item=f.selected or C.catalog[1]
    E:Form(tr("CREATE"),{
        {label=tr("NAME"),limit=32},
        {label=tr("AUTHOR"),limit=32},
        {label=tr("BASE"),value=FS.Themes:Index(item.base),limit=1},
        {label=tr("ACCENT"),value=item.accent,limit=6},
        {label=tr("SURFACE"),value=item.surface,limit=6},
        {label=tr("BORDER"),value=item.border,limit=6},
    },function(name,author,base,accent,surface,border)
        local checked=C:Theme({name=name,author=author,base=FS.Themes.names[tonumber(base)],
            accent=accent:upper(),surface=surface:upper(),border=border:upper()})
        if not checked then return false,tr("INVALID") end
        f.draft=checked
        return true
    end,FS.Text.preview,showThemes,"Profiles")
end
local function importTheme(f)
    local dialog=E:TextDialog(tr("PASTE_THEME"),"",false,function(code) return C:ReadTheme(code) end,
        function(item) f.draft=item; return true end,showThemes,false,"Profiles")
    if dialog then dialog.apply:SetText(tr("SHOW")); dialog.status:SetText(tr("IMPORT_HINT")) end
end
local function shareTheme(f)
    local post,message=C:ThemePost(f.selected)
    if not post then f.status:SetText(message); return end
    local dialog=E:TextDialog(tr("SUBMIT"),post,true,nil,nil,showThemes,false,"Profiles")
    if dialog then dialog.status:SetText(tr("SUBMIT_HINT",P.presetDirectory)) end
end
local function preview(f)
    local box=CreateFrame("Frame",nil,f,"BackdropTemplate")
    box:SetSize(412,230); box:SetPoint("TOPLEFT",436,-108)
    box:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8",edgeFile="Interface\\Buttons\\WHITE8X8",edgeSize=1})
    box.name=H:Label(box,"",18,-18,376)
    box.author=H:Label(box,"",18,-50,376)
    box.header=box:CreateTexture(nil,"BACKGROUND",nil,3)
    box.header:SetSize(408,42); box.header:SetPoint("TOPLEFT",2,-2)
    box.sample=H:Label(box,tr("SAMPLE"),18,-88,368)
    box.bar=box:CreateTexture(nil,"ARTWORK")
    box.bar:SetPoint("TOPLEFT",18,-118); box.bar:SetSize(298,8)
    box.colors={}
    for i=1,3 do
        local swatch=box:CreateTexture(nil,"ARTWORK")
        swatch:SetPoint("TOPLEFT",18+(i-1)*126,-148); swatch:SetSize(116,24)
        box.colors[i]={swatch=swatch,caption=H:Label(box,"",18+(i-1)*126,-180,116)}
    end
    function box:Paint(item)
        self:SetShown(item~=nil)
        if not item then return end
        local pal=C:Palette(item)
        self:SetBackdropColor(unpack(pal.surface)); self:SetBackdropBorderColor(unpack(pal.border))
        self.header:SetColorTexture(unpack(pal.headerTop))
        self.name:SetText(item.name); self.name:SetTextColor(unpack(pal.accent))
        self.author:SetText(item.author.."  /  "..FS.Themes:DisplayName(item.base))
        self.sample:SetTextColor(unpack(pal.secondary)); self.bar:SetColorTexture(unpack(pal.accent))
        for i,k in ipairs({"accent","surface","border"}) do
            self.colors[i].swatch:SetColorTexture(unpack(pal[k]))
            self.colors[i].caption:SetText("#"..item[k])
        end
    end
    return box
end
local function themePanel()
    local f=panel(tr("TITLE"),function() FS:ShowThemePicker() end)
    f.note:SetText(tr("BROWSE"))
    f.search=T:Edit(f,24,-108,256)
    T:SearchField(f.search)
    f.search:SetScript("OnTextChanged",function() f.page=1; f:List() end)
    f.filter=button(f,"ALL",290,108,132,function() f.savedOnly=not f.savedOnly; f.page=1; f:List() end)
    f.page=1
    f.preview=preview(f)
    f.rows={}
    for i=1,5 do
        local b=H:Button(f,"",24,-152-(i-1)*49,398,function()
            f:Select(f.rows[i].entry)
        end)
        b.swatch=b:CreateTexture(nil,"OVERLAY"); b.swatch:SetSize(12,12); b.swatch:SetPoint("LEFT",13,0)
        b.swatch:SetTexture("Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\Dot.png")
        f.rows[i]=b
    end
    f.previous=button(f,"PREV",24,402,122,function() f.page=f.page-1; f:List() end)
    f.counter=H:Label(f,"",172,-411,110)
    f.next=button(f,"NEXT",300,402,122,function() f.page=f.page+1; f:List() end)
    f.install=button(f,"INSTALL",436,354,200,function()
        local ok,msg=C:Install(f.selected)
        if ok then f:Select(f.selected) end
        f.status:SetText(msg)
    end)
    f.save=button(f,"SAVE",648,354,200,function()
        local ok,msg=C:SaveTheme(f.selected)
        if ok then f:List(f.selected) end
        f.status:SetText(msg)
    end)
    f.share=button(f,"SUBMIT",436,402,200,function() shareTheme(f) end)
    f.remove=button(f,"REMOVE",648,402,200,function()
        if not E:Allowed() or not f.selected then return end
        C:Library()[E:Encode(f.selected)]=nil
        f:List(); f.status:SetText(tr("REMOVED"))
    end)
    f.create=button(f,"CREATE",24,450,190,function() creator(f) end)
    f.import=button(f,"PASTE_THEME",224,450,198,function() importTheme(f) end)
    f.discord=button(f,"DISCORD",436,450,412,function()
        local dialog=E:TextDialog(tr("DISCORD"),P.presetDirectory,true,nil,nil,showThemes,false,"Profiles")
        if dialog then dialog.status:SetText(tr("FIND",P.presetInvite)) end
    end)
    FS.Eclipse:StyleButton(f.discord,"Link")
    FS.Eclipse:Selected(f.install,true)
    function f:Select(item)
        self.selected=item
        local saved=item and C:Library()[E:Encode(item)]~=nil
        self.save:SetEnabled(item~=nil and not saved)
        self.remove:SetEnabled(not not saved)
        self.install:SetEnabled(item~=nil)
        self.share:SetEnabled(item~=nil)
        self.preview:Paint(item)
        local selected=item and E:Encode(item)
        for _,b in ipairs(self.rows) do
            local current=selected and b.entry and selected==E:Encode(b.entry)
            FS.Eclipse:Selected(b,current)
            b:SetEnabled(not current)
        end
        local active=FS.db.appearance.community
        self.status:SetText(item and tr("ACTIVE",active and active.name or FS.Themes:DisplayName(FS.db.appearance.theme)) or tr("EMPTY"))
    end
    function f:List(chosen)
        local items,seen={},{}
        local search=self.search:GetText():lower()
        local function add(spec)
            local item=C:Theme(spec)
            if not item then return end
            local id=E:Encode(item)
            if not seen[id] and (item.name.." "..item.author.." "..item.base.." "..FS.Themes:DisplayName(item.base)):lower():find(search,1,true) then
                items[#items+1]=item; seen[id]=true
            end
        end
        if not self.savedOnly then for _,item in ipairs(C.catalog) do add(item) end end
        for _,item in pairs(C:Library()) do add(item) end
        table.sort(items,function(a,b)
            if a.name==b.name then return E:Encode(a)<E:Encode(b) end
            return a.name<b.name
        end)
        local pages=math.max(1,math.ceil(#items/5))
        self.page=math.max(1,math.min(pages,self.page))
        self.filter:SetText(tr(self.savedOnly and "ALL" or "SAVED_ONLY"))
        self.counter:SetText(self.page.." / "..pages)
        self.previous:SetEnabled(self.page>1); self.next:SetEnabled(self.page<pages)
        for i,b in ipairs(self.rows) do
            local item=items[5*(self.page-1)+i]
            b.entry=item; b:SetShown(item~=nil)
            if item then
                b:SetText(item.name.."  /  "..item.author)
                b.swatch:SetVertexColor(unpack(C:Palette(item).accent))
                H:FitButton(b,2,38)
                b.fsLabel:SetWidth(338)
            end
        end
        self:Select(chosen or self.rows[1].entry)
    end
    return f
end
function C:ShowThemes()
    if not P:Allowed() then return end
    self.gallery=self.gallery or themePanel()
    local f=self.gallery
    FS:ShowEmbedded(f,"settings")
    f:List(f.draft or f.selected)
    if f.draft then f.status:SetText(tr("DRAFT")); f.draft=nil end
end

local function importGuild(f,code)
    local name=f.destination:GetText()
    if not f.key or f.key~=FS.GuildTools:Identity() then f.status:SetText(tr("CHANGED")); return end
    if not C:NewProfileName(name) then f.status:SetText(tr("DESTINATION")); return end
    local dialog=E:TextDialog(tr("RECEIVE"),code or "",false,function(text)
        return C:ReviewGuild(text)
    end,function(review)
        return C:ApplyGuild(review,name)
    end,showGuild,true,"Profiles")
    if dialog then
        dialog.status:SetText(tr("IMPORT_GUILD",name))
        if code then dialog.preview:Click() end
    end
end
local function exportGuild(f,send)
    local key=FS.GuildTools:Identity()
    if not key or key~=f.key then f.status:SetText(tr("CHANGED")); return end
    local code,msg=C:GuildCode(f.profile,f.sections)
    if not code then f.status:SetText(msg); return end
    if not send then
        E:TextDialog(tr("CODE"),code,true,nil,nil,showGuild,false,"Profiles")
        return
    end
    local confirmed=false
    E:Form(tr("CONFIRM",f.profile,select(2,FS.GuildTools:Identity())),{
        {label=tr("TYPE"),limit=4},
    },function(answer)
        if answer~="SEND" then return false,tr("TYPE") end
        if key~=FS.GuildTools:Identity() or code~=C:GuildCode(f.profile,f.sections) then return false,tr("CHANGED") end
        confirmed=true
        return true
    end,tr("SEND"),function()
        showGuild()
        if not confirmed then return end
        f:Update(tr("SENDING"))
        local ok,message=C:SendGuild(key,code,function(result) f:Update(result) end)
        if not ok then f:Update(message) end
    end,"Profiles")
end
local function guildPanel()
    local f=panel(tr("GUILD"),function() FS:ShowWorkspacePage("profiles") end)
    f.note:SetText(tr("PRIVACY"))
    f.sections={}
    f.profileButton=button(f,"PROFILE",24,107,402,function()
        local names=P:Names()
        for i,name in ipairs(names) do if name==f.profile then f.profile=names[i%#names+1]; break end end
        f:Update()
    end)
    f.guild=H:Label(f,"",446,-116,406)
    f.buttons={}
    for i,key in ipairs(C.sections) do
        local b=button(f,"SELECT",24+(i-1)%3*278,156+math.floor((i-1)/3)*45,266,function()
            f.sections[key]=not f.sections[key] or nil
            f:Update()
        end)
        f.buttons[key]=b
    end
    f.copy=button(f,"CODE",24,343,266,function() exportGuild(f,false) end)
    f.send=button(f,"SEND",302,343,266,function() exportGuild(f,true) end)
    f.clear=button(f,"CLEAR",580,343,266,function() f.sections={}; f:Update() end)
    f.hint=H:Label(f,tr("NEW_PROFILE"),24,-399,824)
    f.destination=T:Edit(f,24,-439,266); f.destination:SetMaxLetters(32)
    f.import=button(f,"PASTE",302,439,184,function() importGuild(f) end)
    f.review=button(f,"RECEIVE",496,439,184,function()
        if C.received and f.key==FS.GuildTools:Identity() then importGuild(f,C.received.code) end
    end)
    f.dismiss=button(f,"DISMISS",690,439,156,function() C.received=nil; f:Update() end)
    function f:Update(msg)
        self.profileButton:SetText(tr("USING",self.profile))
        local count=0
        for key,b in pairs(self.buttons) do
            local selected=self.sections[key]
            if selected then count=count+1 end
            b:SetText(tr(key:upper()))
            FS.Eclipse:Toggle(b,not not selected)
            H:FitButton(b,2,36)
        end
        self.guild:SetText(self.guildName or tr("NEED_GUILD"))
        self.copy:SetEnabled(self.key~=nil and count>0)
        self.send:SetEnabled(count>0 and C.listening~=nil and not C.sending)
        self.import:SetEnabled(self.key~=nil)
        self.review:SetEnabled(C.received~=nil)
        self.dismiss:SetEnabled(C.received~=nil)
        self.status:SetText(msg or C.received and tr("RECEIVED",C.received.sender)
            or tr(C.listening and "LISTENING" or "OFFLINE"))
    end
    f:SetScript("OnHide",function() C:Listen(nil) end)
    return f
end
function C:ShowGuild(profile)
    if not P:Allowed() then return end
    self.guildPanel=self.guildPanel or guildPanel()
    local f=self.guildPanel
    local key,name=FS.GuildTools:Identity()
    if key~=f.key then f.sections={}; f.profile=nil end
    f.key,f.guildName=key,name
    local saved=FS.db.profiles.saved
    f.profile=saved[profile] and profile or saved[f.profile] and f.profile or FS.db.profiles.current
    if f.destination:GetText()=="" or saved[f.destination:GetText()] then
        local i=1
        while saved["Guild "..i] do i=i+1 end
        f.destination:SetText("Guild "..i)
    end
    FS:ShowEmbedded(f,"profiles")
    self:Listen(key)
    f:Update()
end
