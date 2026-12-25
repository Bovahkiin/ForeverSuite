local _,FS=...
local E,P=FS.Extensions,FS.modules.Profiles
local C={catalog={},themeLimit=40}
FS.Community=C
local function tr(key,...) return FS:Tr("MARKET_"..key,...) end
local function plain(s,max)
    return type(s)=="string" and #s<=max and s:find("%S") and not s:find("[|%c@<>`]")
end
local function rgb(hex)
    return {tonumber(hex:sub(1,2),16)/255,tonumber(hex:sub(3,4),16)/255,tonumber(hex:sub(5),16)/255}
end
local function blend(a,b,t)
    local result={}
    for i=1,3 do result[i]=a[i]*(1-t)+b[i]*t end
    return result
end
local function brightness(c) return c[1]*.2126+c[2]*.7152+c[3]*.0722 end
local themeFields={name=true,author=true,base=true,accent=true,surface=true,border=true}
function C:Theme(spec)
    if type(spec)~="table" or not plain(spec.name,32) or not plain(spec.author,32)
        or not FS.Themes:Index(spec.base) then return end
    for key in pairs(spec) do if not themeFields[key] then return end end
    for _,key in ipairs({"accent","surface","border"}) do
        if type(spec[key])~="string" or not spec[key]:match("^%x%x%x%x%x%x$") then return end
    end
    local light=brightness(rgb(spec.surface))
    if light>.26 or brightness(rgb(spec.accent))-light<.32 then return end
    return E.Copy(spec)
end
function C:Palette(spec)
    local p=E.Copy(FS.Themes:Palette(FS.Themes:Index(spec.base)))
    local surface,accent=rgb(spec.surface),rgb(spec.accent)
    p.surface,p.accent,p.border=surface,accent,rgb(spec.border)
    p.secondary=blend(accent,{1,1,1},.35)
    p.sidebar=blend(surface,{0,0,0},.36)
    p.slot=p.sidebar
    p.card=blend(surface,accent,.035)
    p.button=blend(surface,accent,.075)
    p.selected=blend(surface,accent,.19)
    p.headerTop=blend(surface,accent,.14)
    p.headerBot=surface
    return p
end
function C:RegisterTheme(spec)
    local checked=self:Theme(spec)
    if not checked then return false,"invalid theme" end
    if #self.catalog>=50 then return false,"catalog full" end
    for _,other in ipairs(self.catalog) do
        if other.name==checked.name and other.author==checked.author then return false,"duplicate theme" end
    end
    self.catalog[#self.catalog+1]=checked
    return true
end
for i,row in ipairs({
    {"Sunset Harbor","FFB668","161F30","B47648"},
    {"Rose Quartz","FF9ACA","261A2C","AB648B"},
    {"Tidal Grove","66EFCA","09252B","369D98"},
    {"Polar Night","AED3FF","141925","546E9A"},
}) do
    C:RegisterTheme({name=row[1],author="ForeverSuite",base=FS.Themes.names[i],accent=row[2],surface=row[3],border=row[4]})
end

function C:ThemePost(spec)
    local checked=self:Theme(spec)
    if not checked then return nil,tr("INVALID") end
    return "ForeverSuiteTheme "..checked.name.."\n```text\n"..E:Encode({theme=checked,version=1}).."\n```"
end
function C:ReadTheme(text)
    if type(text)~="string" or #text>1024 then return nil,tr("INVALID") end
    text=text:match("^%s*(.-)%s*$")
    local code=text:match("^ForeverSuiteTheme [^\r\n]+\r?\n```text\r?\n(FS1:[^\r\n]+)\r?\n```$")
        or text:match("^```text\r?\n(FS1:[^\r\n]+)\r?\n```$") or text
    local parsed=E:Decode(code)
    local checked=type(parsed)=="table" and parsed.version==1 and self:Theme(parsed.theme)
    if not checked or code~=E:Encode({theme=checked,version=1}) then return nil,tr("INVALID") end
    return checked,tr("REVIEW",checked.name,checked.author)
end
function C:Library()
    local saved=FS.db.profiles.themes
    return type(saved)=="table" and saved or {}
end
function C:SaveTheme(spec)
    local checked=self:Theme(spec)
    if not checked or not E:Allowed() then return false,tr("INVALID") end
    local saved=self:Library()
    local id=E:Encode(checked)
    if not saved[id] then
        local n=0
        for _ in pairs(saved) do n=n+1 end
        if n>=self.themeLimit then return false,tr("FULL",self.themeLimit) end
        saved[id]=checked
        FS.db.profiles.themes=saved
    end
    return true,tr("SAVED")
end
function C:Install(spec)
    local checked=self:Theme(spec)
    if not checked or not E:Allowed() then return false,tr("INVALID") end
    local ok,message=self:SaveTheme(checked)
    if not ok then return false,message end
    P:Backup(FS.db.profiles.current,P:Snapshot(),"Before theme install")
    if not FS.Themes:Set(checked.base,checked) then return false,tr("INVALID") end
    P:PersistCurrent()
    return true,tr("INSTALLED",checked.name)
end

-- Guild payloads are constructed from a positive list. No general profile
-- serializer is used to decide what leaves this installation.
C.sections={"layout","appearance","actionBars","unitFrames","nameplates","combat","lootFeed","quests","bags","chat","map","qol"}
local fields={
    actionBars={"menu","mouseover","fade","scale","style"},
    unitFrames={"showParty","showRaid","showFocus","showTargetTarget","showPet","scale"},
    nameplates={"showHealth","showName","showCast","showThreat","showLevel","showQuest","onlyMine","castIcon","classColors","outline","targetHighlight","threatColors"},
    combat={"showRates","swingTimer","swingRanged","selfOnly"},
    lootFeed={"items","money","currencies","reputation","skills","crafted","owned","interactive","showInCombat","merge","width","duration","visible","textSize","growth","quality"},
    quests={"smartRoute","nearby","tracker","worldMap","hideComplete","minimap"},
    bags={"showNewLoot","showCooldowns","showRecent","showEmpty","scale","storageLayout"},
    chat={"timestamps","styleWindow","styleInput","styleTabs","styleButtons","fade","outline","fontSize","backgroundOpacity"},
    map={"navigation","worldControls","worldRoute","navHideCombat","trail","navDistance","navTitle","minimapRoute"},
    qol={"showToNext","showXP","showRested","showQuestTip"},
}
local function permitted(section,key,value)
    if type(value)~=type(FS.defaults[section][key]) then return false end
    if type(value)=="boolean" then return true end
    if key=="scale" then return value>=.6 and value<=1.4 end
    if key=="backgroundOpacity" then return value>=0 and value<=1 end
    if key=="fontSize" then return value>=8 and value<=32 and value%1==0 end
    if key=="storageLayout" then return FS.modules.Bags.storageDescriptions[value]~=nil end
    local m=section=="actionBars" and FS.modules.ActionBars or FS.modules.LootFeed
    local values=key=="style" and m.styles
    for _,option in ipairs(m.options) do if option.key==key then values=option.values end end
    for _,v in ipairs(values or {}) do if v==value then return true end end
    return false
end
local function collect(source,selected,export)
    local result={}
    for _,key in ipairs(C.sections) do
        local data=source[key]
        if selected[key] and type(data)=="table" then
            if key=="layout" then
                local hud=P:PublicSettings({layout=data,appearance={theme="Legacy"}})
                if not hud then return end
                result.layout=hud.layout
                if export then result.layout.viewport=FS.Layout:ExportViewport(data) end
            elseif key=="appearance" then
                if data.theme~="Legacy" and not FS.Themes:Index(data.theme) then return end
                result.appearance={theme=data.theme}
            else
                local section={}
                for _,field in ipairs(fields[key]) do
                    local value=data[field]
                    if permitted(key,field,value) then section[field]=value end
                end
                if next(section) then result[key]=section end
            end
        end
    end
    if next(result) then return result end
end
function C:GuildCode(profile,selected)
    if not E:Allowed() or not FS.GuildTools:Identity() then return nil,tr("NEED_GUILD") end
    local data=profile==FS.db.profiles.current and FS.db or FS.db.profiles.saved[profile]
    if type(data)~="table" or type(selected)~="table" then return nil,tr("SELECT") end
    local sections=collect(data,selected,true)
    if not sections then return nil,tr("SELECT") end
    return E:Encode({guild=1,sections=sections})
end
function C:ReadGuild(code)
    if type(code)~="string" or #code>12000 then return end
    local parsed=E:Decode(code)
    if type(parsed)~="table" or parsed.guild~=1 or type(parsed.sections)~="table" then return end
    local checked=collect(parsed.sections,parsed.sections,false)
    if checked and E:Encode({guild=1,sections=checked})==code then return checked end
end
function C:ReviewGuild(code)
    if not E:Allowed() or not FS.GuildTools:Identity() then return nil,tr("NEED_GUILD") end
    local sections=self:ReadGuild(FS.Tools:Text(code):match("^%s*(.-)%s*$"))
    if not sections then return nil,tr("BAD_PROFILE") end
    local incoming={schemaVersion=FS.schemaVersion}
    for key,part in pairs(sections) do
        if key=="layout" or key=="appearance" then incoming[key]=part
        else
            local merged=E.Copy(FS.db[key])
            for field,value in pairs(part) do merged[field]=value end
            incoming[key]=merged
        end
    end
    local review,msg=P:ReviewSections(incoming,tr("MATCH"),sections.layout and "hud-v1" or nil)
    if not review then return nil,msg end
    review.guild=FS.GuildTools:Identity()
    review.code=code
    return review,tr("COMPARE")
end
function C:NewProfileName(name)
    return plain(name,32) and not name:match("^%s") and not name:match("%s$")
        and not FS.db.profiles.saved[name] and name~=FS.db.profiles.current
end
function C:ApplyGuild(review,name)
    if not E:Allowed() or not review.guild or review.guild~=FS.GuildTools:Identity()
        or review.profile~=FS.db.profiles.current then return false,tr("CHANGED") end
    if not self:NewProfileName(name) then
        return false,tr("DESTINATION")
    end
    -- Rebuild from current local values so toggling an unrelated setting
    -- while the preview is open cannot revert it when applying the share.
    local fresh,message=self:ReviewGuild(review.code)
    if not fresh then return false,message end
    fresh.selected=review.selected
    fresh.preset={scope="hud-v1"}
    return P:ImportSelected(name,fresh)
end
