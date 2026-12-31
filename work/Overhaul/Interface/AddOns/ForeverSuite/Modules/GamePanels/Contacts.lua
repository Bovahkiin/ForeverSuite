local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools
local function api(name,legacy)
    return C_FriendList and C_FriendList[name] or _G[legacy or name]
end
local function available()
    return not not (api("GetNumFriends") and api("GetFriendInfoByIndex","GetFriendInfo")
        or _G.C_BattleNet and _G.C_BattleNet.GetFriendAccountInfo and _G.BNGetNumFriends)
end
local function pages()
    local tabs={}
    if api("GetNumFriends") and api("GetFriendInfoByIndex","GetFriendInfo") then
        tabs[#tabs+1]={key="friends",title="Friends",count=api("GetNumFriends")}
    end
    if _G.C_BattleNet and _G.C_BattleNet.GetFriendAccountInfo and _G.BNGetNumFriends then
        tabs[#tabs+1]={key="bnet",title="Battle.net",count=_G.BNGetNumFriends}
    end
    if api("GetWhoInfo") and api("GetNumWhoResults") then
        tabs[#tabs+1]={key="who",title="Who",count=api("GetNumWhoResults"),icon="Friendly"}
    end
    if api("GetIgnoreName") and api("GetNumIgnores") then
        tabs[#tabs+1]={key="ignore",title="Ignored",count=api("GetNumIgnores")}
    end
    return tabs
end
local function yes(x) return H:Safe(x) and x==true end
local function member(tab,i)
    local r={index=i,tab=tab}
    if tab=="ignore" then
        r.name=T:Text(T:Call(api("GetIgnoreName"),i))
    elseif tab=="bnet" then
        local a=T:Call(_G.C_BattleNet and _G.C_BattleNet.GetFriendAccountInfo,i)
        if type(a)~="table" or not T:Number(a.bnetAccountID) then return end
        local g=H:Safe(a.gameAccountInfo) and a.gameAccountInfo or {}
        r.key=a.bnetAccountID
        -- Never keep a Real ID name or the private BattleTag suffix in the list.
        r.name=T:Text(a.battleTag):match("^[^#]+") or T:Text(g.characterName)
        if r.name=="" then r.name="Battle.net friend" end
        r.online=yes(g.isOnline) and not yes(a.appearOffline) and not yes(g.isAppearOffline)
        if r.online then
            r.character=T:Text(g.characterName); r.zone=T:Text(g.areaName); r.class=T:Text(g.className)
            r.level=g.characterLevel; r.client=T:Text(g.clientProgram)
        end
        r.note=T:Text(a.note)
    elseif tab=="who" then
        local a,g,l,_,class,area=T:Call(api("GetWhoInfo"),i)
        if type(a)=="table" then
            r.name=T:Text(a.fullName); r.guild=T:Text(a.fullGuildName); r.level=a.level
            r.class=T:Text(a.classStr); r.zone=T:Text(a.area)
        else r.name=T:Text(a); r.guild=T:Text(g); r.level=l; r.class=T:Text(class); r.zone=T:Text(area) end
        r.online=true
    else
        local a,l,class,area,connected,_,note=T:Call(api("GetFriendInfoByIndex","GetFriendInfo"),i)
        if type(a)=="table" then
            r.name=T:Text(a.name); r.key=T:Text(a.guid); r.online=yes(a.connected)
            r.level=a.level; r.class=T:Text(a.className); r.zone=T:Text(a.area); r.note=T:Text(a.notes)
            r.afk=yes(a.afk); r.busy=yes(a.dnd)
        else
            r.name=T:Text(a); r.online=yes(connected); r.level=l
            r.class=T:Text(class); r.zone=T:Text(area); r.note=T:Text(note)
        end
    end
    if r.name=="" or r.name==_G.UNKNOWN or r.name==_G.UNKNOWNOBJECT then return end
    if not r.key or r.key=="" then r.key=r.name end
    return r
end
local changed="The list changed. Select the contact again."
local function current(row)
    local live=member(row.tab,row.index)
    if live and live.key==row.key and live.name==row.name then return live end
end
local function whisper(row)
    local r=current(row)
    if not r or not r.online then return changed end
    local chat=_G.ChatFrameUtil or {}
    if row.tab=="bnet" then
        local a=T:Call(_G.C_BattleNet.GetFriendAccountInfo,r.index)
        if not a or not T:Number(a.bnetAccountID) or a.bnetAccountID~=row.key or T:Text(a.accountName)=="" then return changed end
        return (chat.SendBNetTell or _G.ChatFrame_SendBNetTell)(a.accountName)
    end
    return (chat.SendTell or _G.ChatFrame_SendTell)(r.name)
end
local function invite(row)
    local r=current(row)
    if not r or not r.online then return changed end
    return (C_PartyInfo and C_PartyInfo.InviteUnit or _G.InviteUnit)(r.name)
end
local function rows(v,page)
    local result={}
    local count=T:Call(page.count)
    local prefs=FS.modules.Social:Data()
    local chat=_G.ChatFrameUtil or {}
    for i=1,T:Number(count) and count or 0 do
        local row=member(page.key,i)
        if row then
            if page.key=="ignore" then
                row.icon=132331; row.sub="Ignored"; row.desc="Messages from this character are blocked."
                if api("DelIgnore") then
                    row.action="Stop ignoring"; row.confirm="Stop ignoring "..row.name.."?"
                    row.run=function()
                        if not current(row) then return changed end
                        return api("DelIgnore")(row.name)
                    end
                end
            else
                row.icon=row.online and 132328 or 132320; row.dim=not row.online
                row.sub=row.online and (row.busy and "Busy" or row.afk and "Away" or "Online") or "Offline"
                local parts={}
                local function add(s) if T:Text(s)~="" then parts[#parts+1]=s end end
                add(row.character); add(row.client); add(row.guild)
                if prefs.showLevel and T:Number(row.level) and row.level>0 then add("Level "..row.level) end
                if prefs.showClass then add(row.class) end
                if prefs.showZone then add(row.zone) end
                if #parts>0 then row.sub=row.sub.."   ·   "..parts[1] end
                if prefs.showNotes and T:Text(row.note)~="" then add("\nNote\n"..row.note) end
                row.desc=table.concat(parts,"\n")
                local bn=page.key=="bnet"
                if row.online and ((bn and (chat.SendBNetTell or _G.ChatFrame_SendBNetTell)) or
                    (not bn and (chat.SendTell or _G.ChatFrame_SendTell))) then row.action="Whisper"; row.run=whisper end
                if row.online and not bn and (C_PartyInfo and C_PartyInfo.InviteUnit or _G.InviteUnit) then
                    row.extra="Invite"; row.second=invite
                end
            end
            result[#result+1]=row
        end
    end
    T:SortPlayers(result,prefs)
    return result
end
local function cancel(s)
    s.fn=nil; s.row=nil; s.box:Hide(); s.input:ClearFocus(); s.input:SetText(""); s.title:SetText("")
end
local function submit(v)
    local s=v.contacts
    if not v:IsShown() or not s.fn or InCombatLockdown() then return end
    local value=s.input:GetText()
    if s.mode~="note" then value=value:match("^%s*(.-)%s*$") end
    if value:find("[\r\n|]") or (s.mode=="add" and value=="") then s.warning:SetText("Check the text and try again."); return end
    if s.row then
        local live=current(s.row)
        if not live or live.note~=s.row.note then
            cancel(s); v.catalog.feedback=changed; v:Refresh(); return
        end
    end
    local ok,result
    if s.mode=="remove" then ok,result=pcall(s.fn,s.row.name)
    elseif s.mode=="note" then ok,result=pcall(s.fn,s.row.name,value)
    elseif s.mode=="who" then ok,result=pcall(s.fn,value,Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social)
    else ok,result=pcall(s.fn,value) end
    if not ok or not H:Safe(result) or result==false then
        s.warning:SetText("WoW could not complete this action."); return
    end
    cancel(s); v:Refresh()
end
local function create(v,host)
    local c=v.catalog
    local s={}; v.contacts=s
    -- Keep navigation in the list footer. The management actions stay usable on empty lists.
    c.prev:SetWidth(70); c.prev:SetText("Prev"); c.next:SetWidth(68)
    c.next:ClearAllPoints(); c.next:SetPoint("TOPLEFT",438,-418)
    c.counter:SetWidth(122); c.counter:ClearAllPoints(); c.counter:SetPoint("TOPLEFT",73,-425)
    c.prev.fsLabel:SetWidth(62); c.next.fsLabel:SetWidth(60)
    local box=CreateFrame("Frame",nil,host,"BackdropTemplate"); s.box=box
    FS.modules.Bags:StorageSkin(box,"panel"); box:SetAllPoints(host); box:EnableMouse(true)
    box:SetFrameLevel(host:GetFrameLevel()+40)
    s.title=P:Label(box,"",180,124,520,18,19,true)
    s.input=T:Edit(box,180,-175,520)
    s.warning=P:Label(box,"",180,217,520,13)
    s.save=P:Button(box,"Save",180,258,250,function() submit(v) end)
    s.cancel=P:Button(box,"Cancel",450,258,250,function() cancel(s) end)
    s.input:SetScript("OnEscapePressed",function() cancel(s) end)
    s.input:SetScript("OnEnterPressed",function() submit(v) end)
    local function ask(mode,title,label,fn,row)
        if not v:IsShown() or not fn or InCombatLockdown() or s.fn then return end
        if row and not current(row) then v:Refresh(); return end
        s.mode=mode; s.row=row; s.fn=fn
        c.search:ClearFocus(); box:Show(); s.title:SetText(title); s.warning:SetText("")
        s.save:SetText(label); s.input:SetShown(mode~="remove")
        s.input:SetMaxLetters(mode=="note" and 255 or 80)
        s.input:SetText(mode=="note" and row.note or "")
        if mode~="remove" then s.input:SetFocus() end
    end
    s.add=P:Button(host,"Add",209,430,72,function()
        if c.tab=="who" then ask("who","Who search   ·   Name, level range or zone","Search",api("SendWho"))
        elseif c.tab=="ignore" then ask("add","Ignore character","Ignore",api("AddIgnore"))
        else ask("add","Character name or Name-Realm","Add friend",api("AddFriend")) end
    end)
    s.note=P:Button(host,"Note",286,430,70,function()
        if c.selected then ask("note","Private note for "..c.selected.name,"Save note",api("SetFriendNotes"),c.selected) end
    end)
    s.remove=P:Button(host,"Remove",361,430,84,function()
        if c.selected then ask("remove","Remove "..c.selected.name.." from your friends?","Remove friend",api("RemoveFriend"),c.selected) end
    end)
    cancel(s)
    return s
end
local function selection(v,r)
    if v.contacts then
        v.contacts.note:SetEnabled(r~=nil)
        v.contacts.remove:SetEnabled(r~=nil)
    end
end
local function render(v,host,page)
    local people=page.key=="friends" or page.key=="bnet"
    local online=people and FS.modules.Social:Data().onlineOnly
    local all={"All"}; local connected={"Online",function(r) return r.online end}
    local c=P:Catalog(v,host,page,{rows=rows,filters=people and (online and {connected,all} or {all,connected}) or {all},
        empty=page.key=="who" and "Run a Who search to find other players." or "No contacts in this view."})
    local s=v.contacts or create(v,host)
    if s.tab~=page.key then cancel(s); s.tab=page.key end
    s.add:SetText(page.key=="who" and "Find" or "Add")
    s.add:SetShown(not not (page.key=="friends" and api("AddFriend") or page.key=="ignore" and api("AddIgnore") or page.key=="who" and api("SendWho")))
    s.note:SetShown(page.key=="friends" and api("SetFriendNotes")~=nil)
    s.remove:SetShown(page.key=="friends" and api("RemoveFriend")~=nil)
    c.filterButton:SetEnabled(people); selection(v,c.selected)
end
P:Register("Contacts",{
    title="Contacts",icon="Social",owner="Social",option="styleContacts",available=available,pages=pages,
    summary="Search contacts or select a player to start a conversation.",
    events={"FRIENDLIST_UPDATE","IGNORELIST_UPDATE","WHO_LIST_UPDATE","BN_FRIEND_INFO_CHANGED","BN_FRIEND_LIST_SIZE_CHANGED",
        "BN_CONNECTED","BN_DISCONNECTED","BN_FRIEND_ACCOUNT_ONLINE","BN_FRIEND_ACCOUNT_OFFLINE"},
    onOpen=function() T:Call(api("ShowFriends")) end,
    custom=render,selectRow=selection,
    leave=function(v)
        if v.contacts then cancel(v.contacts) end
        P:ClearCatalog(v)
        local c=v.catalog
        if not c then return end
        c.title:SetText(""); c.sub:SetText(""); c.description:SetText(""); c.message:SetText("")
        for _,b in ipairs(c.buttons) do b.name:SetText(""); b.sub:SetText("") end
    end,
})
