local _,FS=...
local P,T,B=FS.GamePanels,FS.Tools,FS.modules.Bags
local art="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local function channel(i)
    local name,header,_,number,count,active=T:Call(_G.GetChannelDisplayInfo,i)
    if header or T:Text(name)=="" or not T:Number(number) or number<1 then return end
    return {name=name,number=number,count=T:Number(count) and count or 0,active=active~=false,index=i,key=number..":"..name}
end
local function resolve(entry)
    local current=channel(entry.index)
    if current and current.key==entry.key then return current end
end
local function rosterAPI()
    return _G.C_ChatInfo and _G.C_ChatInfo.GetChannelRosterInfo or _G.GetChannelRosterInfo
end
local function channels(v)
    local rows={}
    local count=T:Call(_G.GetNumDisplayChannels)
    for i=1,T:Number(count) and count or 0 do
        local row=channel(i)
        if row then
            row.icon=art.."ChatDots.png"
            row.sub="/"..row.number.."   ·   "..row.count.." members"
            row.desc="Use /"..row.number.." in chat to speak in this channel.\n\nUse the WoW window for voice chat, passwords and moderation."
            if rosterAPI() then
                row.extra="Members"
                row.second=function()
                    if v.dialog and v.dialog:IsShown() then return end
                    if not resolve(row) then return "Channel list changed." end
                    v.channel=row; v:Select("members")
                end
            end
            if _G.LeaveChannelByName then
                row.action="Leave"
                row.confirm="Leave "..row.name.."? You will stop receiving messages from this channel."
                row.run=function()
                    if v.dialog and v.dialog:IsShown() then return end
                    if not resolve(row) then return "Channel changed. No channel was left." end
                    if _G.GetChannelName and T:Call(_G.GetChannelName,row.name)~=row.number then return false end
                    local ok,result=pcall(_G.LeaveChannelByName,row.name)
                    if not ok or not FS.HUD:Safe(result) or result==false then return false end
                    v.channel=nil
                    return "Leave request sent."
                end
            end
            rows[#rows+1]=row
        end
    end
    return rows
end
local function members(v)
    local rows={}
    local current=v.channel and resolve(v.channel)
    if not current then return rows end
    v.subtitle:SetText(current.name.."   ·   "..current.count.." members")
    local get=rosterAPI()
    if not get then return rows end
    for i=1,current.count do
        local name,owner,mod=T:Call(get,current.index,i)
        if T:Text(name)~="" then
            local role=owner and "Owner" or mod and "Moderator" or "Member"
            local row={name=name,key=name,sub=role,icon=art..(owner and "Crown" or mod and "Shield" or "User")..".png",
                desc=current.name.."\n\n"..role}
            if _G.ChatFrame_SendTell then
                row.action="Whisper"
                row.hint="Opens an empty message."
                row.run=function() T:Call(_G.ChatFrame_SendTell,name) end
            end
            rows[#rows+1]=row
        end
    end
    return rows
end
local function hide(v)
    if v.dialog then
        local d=v.dialog
        d.pending=nil; d.input:ClearFocus(); d.input:SetText(""); d:Hide()
    end
end
local function join(v)
    local d=v.dialog
    if not v:IsShown() or not d:IsShown() or InCombatLockdown() then return end
    local name=d.input:GetText():match("^%s*(.-)%s*$")
    if name=="" or name:find("[|%c]") or name:match("^%d+$") then d.note:SetText("Enter a channel name."); return end
    local existing=T:Call(_G.GetChannelName,name)
    if T:Number(existing) and existing>0 then
        d.note:SetText("You already belong to this channel."); return
    end
    if d.pending~=name then
        d.pending=name; d.ok:SetText("Confirm join")
        d.note:SetText("Join or create this channel in your main chat window?"); return
    end
    d.pending=nil; d.ok:SetText("Join")
    local chat=_G.DEFAULT_CHAT_FRAME
    local id=T:Call(chat and chat.GetID,chat)
    if not T:Number(id) then d.note:SetText("Main chat is unavailable."); return end
    -- The first return indicates a zone channel, not whether the request succeeded.
    local ok=pcall(_G.JoinPermanentChannel,name,"",id,1)
    if not ok then d.note:SetText("Unable to join. Try the WoW window."); return end
    hide(v); v.catalog.feedback="Join request sent. Check chat for the result."; v:Refresh()
end
local function dialog(v,host)
    local d=CreateFrame("Frame",nil,host,"BackdropTemplate")
    v.dialog=d; d:SetSize(464,186); d:SetPoint("CENTER"); d:EnableMouse(true)
    d:SetFrameLevel(host:GetFrameLevel()+50); B:StorageSkin(d,"panel")
    P:Label(d,"Join a chat channel",18,16,420,17,19,true)
    d.input=T:Edit(d,18,-51,428); d.input:SetMaxLetters(31)
    d.note=P:Label(d,"",18,93,428,13,14)
    d.cancel=P:Button(d,"Cancel",18,132,205,function() hide(v) end)
    d.ok=P:Button(d,"Join",238,132,208,function() join(v) end)
    d.input:SetScript("OnEscapePressed",function() hide(v) end)
    d.input:SetScript("OnTextChanged",function()
        d.pending=nil; d.ok:SetText("Join"); d.note:SetText("For password-protected channels, use the WoW window.")
    end)
    d:Hide()
end
local channelOptions={rows=channels,empty="No numbered chat channels. Join one to get started.",
    filters={{"All channels"},{"Active",function(e) return e.active end}}}
local memberOptions={rows=members,empty="No visible members. Select a channel on the Channels tab.",
    filters={{"Everyone"},{"Moderators",function(e) return e.sub~="Member" end}}}
P:Register("Channels",{
    title="Chat Channels",icon="Chat",summary="Manage joined text channels. Use the WoW window for voice and moderation.",
    available=function() return not not (_G.GetChannelDisplayInfo and _G.GetNumDisplayChannels) end,
    pages=function() return {{key="channels",title="Channels",icon="Chat"},{key="members",title="Members",icon="Social"}} end,
    events={"CHANNEL_UI_UPDATE","CHANNEL_COUNT_UPDATE","CHANNEL_ROSTER_UPDATE","CHANNEL_LEFT"},
    event=function(v,event)
        if v.dialog and v.dialog:IsShown() then return false end
        -- Membership counts can change on every tick in a busy city. Keep
        -- the confirmation visible and verify the live channel on commit.
        if v.catalog and v.catalog.confirm and event=="CHANNEL_COUNT_UPDATE" then return false end
        return event~="CHANNEL_ROSTER_UPDATE" or v.page.key=="members"
    end,
    selectRow=function(v,row)
        if v.page.key=="channels" then v.channel=row end
    end,
    custom=function(v,host,page)
        if v.catalog and v.catalog.tab~=page.key then hide(v) end
        local c=P:Catalog(v,host,page,page.key=="channels" and channelOptions or memberOptions)
        if not v.join then
            dialog(v,host)
            v.join=P:Button(host,"Join channel",170,12,134,function()
                if InCombatLockdown() then return end
                if c.confirm then v:Render() end
                hide(v); v.dialog.note:SetText("For password-protected channels, use the WoW window.")
                v.dialog.ok:SetText("Join"); v.dialog:Show(); v.dialog.input:SetFocus()
            end)
        end
        local canJoin=page.key=="channels" and type(_G.JoinPermanentChannel)=="function"
        v.join:SetShown(canJoin)
        if canJoin then c.search:SetWidth(150); c.placeholder:SetWidth(106); c.placeholder:SetText("Search") end
    end,
    leave=function(v) hide(v); v.channel=nil; P:ClearCatalog(v) end,
})
