local _,FS=...
local P,B,H,T=FS.GamePanels,FS.modules.Bags,FS.HUD,FS.Tools
local lower=_G.strlower or string.lower
local pages={
    {key="roster",title="Roster",icon="Groups"},{key="info",title="Guild info",icon="Guild"},
    {key="history",title="Activity",icon="Statistics"},{key="ranks",title="Ranks",icon="Reputation"},
}
local visitor={{key="finder",title="Find a guild",icon="Guild"}}
local stale="The guild or your permissions changed. Select the entry again."
local unavailable="WoW could not complete this action."
local function api(name,legacy)
    return (_G.C_GuildInfo and _G.C_GuildInfo[name]) or (legacy and _G[legacy])
end
local function number(n) return T:Number(n) and n or 0 end
local function yes(v) return H:Safe(v) and (v==true or v==1) end
local function allowed(fn) return yes(T:Call(fn)) end
local function trim(s) return T:Text(s):match("^%s*(.-)%s*$") end
local function nameOf(rank) return T:Text(T:Call(_G.GuildControlGetRankName,rank)) end
local function rankCount() return math.min(20,number(T:Call(_G.GuildControlGetNumRanks))) end
local function identity()
    if T:Call(_G.IsInGuild)==false then return end
    local name,rank,level,realm=T:Call(_G.GetGuildInfo,"player")
    if T:Text(name)=="" then return end
    return (T:Text(realm)~="" and realm or T:Text(T:Call(_G.GetRealmName))).."|"..name,name,T:Text(rank),level
end
local function request(fn,...)
    if type(fn)~="function" or InCombatLockdown() then return unavailable end
    local ok,result=pcall(fn,...)
    if not ok or not H:Safe(result) or result==false then return unavailable end
end
local function canViewOfficer() return allowed(api("CanViewOfficerNote","CanViewOfficerNote")) end
local function lastSeen(index)
    local years,months,days,hours=T:Call(_G.GetGuildRosterLastOnline,index)
    if not T:Number(years) then return "Offline" end
    if years>0 then return "Last online "..years.."y ago" end
    if number(months)>0 then return "Last online "..months.."mo ago" end
    if number(days)>0 then return "Last online "..days.."d ago" end
    return number(hours)>0 and "Last online "..hours.."h ago" or "Last online within an hour"
end
local function entry(i,viewOfficer)
    local name,rank,order,level,class,zone,note,officer,online,status,_,_,_,mobile,_,_,guid=T:Call(_G.GetGuildRosterInfo,i)
    if T:Text(name)=="" or name==_G.UNKNOWN or name==_G.UNKNOWNOBJECT then return end
    local available=yes(online)
    local state=available and (status==1 and "Away" or status==2 and "Busy" or "Online") or (yes(mobile) and "Mobile" or "Offline")
    return {key=T:Text(guid)~="" and guid or name,guid=T:Text(guid)~="" and guid or nil,index=i,
        name=name,rank=T:Text(rank),order=order,level=level,class=T:Text(class),zone=T:Text(zone),note=T:Text(note),
        officer=viewOfficer and T:Text(officer) or nil,online=available,state=state}
end
-- Roster indices move during sorting and membership updates. Resolve every
-- action against the same GUID and original name before changing anything.
local function current(row)
    if not row then return end
    local live=entry(row.index,canViewOfficer())
    if live and live.key==row.key and live.name==row.name and live.order==row.order then return live end
end
local function isSelf(row)
    local guid=T:Call(_G.UnitGUID,"player")
    if row.guid and guid then return row.guid==guid end
    local name,realm=T:Call(_G.UnitFullName or UnitName,"player")
    if T:Text(name)=="" then return false end
    realm=T:Text(realm)~="" and realm or T:Text(T:Call(_G.GetNormalizedRealmName))
    return row.name==name or row.name==name.."-"..realm
end
local function roster(s)
    local data=FS.modules.Guild:Data()
    local rows,n={},0
    local officer=canViewOfficer()
    local total=math.min(1000,number(T:Call(_G.GetNumGuildMembers)))
    for i=1,total do
        local row=entry(i,officer)
        if row then
            if row.online then n=n+1 end
            if row.online or not s.onlineOnly then
                local info={row.state}
                if data.showRank and row.rank~="" then info[#info+1]=row.rank end
                if data.showLevel and T:Number(row.level) then info[#info+1]="Lv "..row.level end
                if data.showClass and row.class~="" then info[#info+1]=row.class end
                if data.showZone and row.zone~="" then info[#info+1]=row.zone end
                if data.showNotes and row.note~="" then info[#info+1]=row.note end
                row.caption=table.concat(info,"   ·   ")
                row.search=lower(table.concat({row.name,row.rank,row.class,row.zone,row.note}," "))
                rows[#rows+1]=row
            end
        end
    end
    T:SortPlayers(rows,data)
    s.view.badge:SetText(n.." / "..total.." online")
    return rows
end

local function closePrompt(s)
    local box=s.prompt
    if not box then return end
    box.edit:ClearFocus(); box.edit:SetText(""); box.execute=nil; box.officer=nil; box.overlay:Hide()
end
local function ask(s,title,description,button,original,limit,execute)
    local box=s.prompt
    if not box then
        local overlay=CreateFrame("Frame",nil,s.view.host,"BackdropTemplate")
        overlay:SetAllPoints(s.view.host); overlay:EnableMouse(true); overlay:SetFrameLevel(s.view.host:GetFrameLevel()+55)
        overlay:SetBackdrop({bgFile=H.texture}); overlay:SetBackdropColor(.01,.01,.03,.77)
        box=CreateFrame("Frame",nil,overlay,"BackdropTemplate"); box.overlay=overlay; s.prompt=box
        box:SetSize(536,344); box:SetPoint("CENTER"); B:StorageSkin(box,"panel")
        box.title=P:Label(box,"",18,16,500,18,21,true)
        box.body=P:Label(box,"",18,51,500,14,16); box.body:SetWordWrap(true)
        box.input=CreateFrame("Frame",nil,box,"BackdropTemplate")
        box.input:SetSize(500,148); box.input:SetPoint("TOPLEFT",18,-106)
        box.scroll=T:ScrollFrame(box.input); box.scroll:SetSize(471,128); box.scroll:SetPoint("TOPLEFT",10,-10)
        local e=CreateFrame("EditBox",nil,box.scroll); box.edit=e
        e:SetMultiLine(true); e:SetAutoFocus(false); e:SetSize(471,128); e.fsFontLimit=16; FS:ApplyFont(e,14)
        box.scroll:SetScrollChild(e)
        local measure=P:Label(box,"",0,0,471,14,16); measure:SetWordWrap(true); measure:Hide()
        e:SetScript("OnMouseDown",function(input) input:SetFocus() end)
        box.scroll:SetScript("OnMouseDown",function() e:SetFocus() end)
        e:SetScript("OnTextChanged",function(input)
            measure:SetFont(input:GetFont()); measure:SetText(input:GetText())
            input:SetHeight(math.max(128,measure:GetStringHeight()+18)); T:SyncTextScroll(box.scroll,nil,input)
        end)
        e:SetScript("OnCursorChanged",function(_,_,y,_,height)
            local offset=box.scroll:GetVerticalScroll()
            if -y<offset then T:SyncTextScroll(box.scroll,-y,e)
            elseif -y+height>offset+128 then T:SyncTextScroll(box.scroll,-y+height-128,e) end
        end)
        e:SetScript("OnEscapePressed",function() closePrompt(s) end)
        box.status=P:Label(box,"",18,262,500,12,14)
        box.cancel=P:Button(box,"Cancel",18,298,140,function() closePrompt(s) end)
        box.confirm=P:Button(box,"",288,298,230,function()
            if not box.execute or InCombatLockdown() or not s.view:IsShown() then return end
            if s.guildKey~=identity() then closePrompt(s); s.view:Refresh(); return end
            local execute=box.execute
            local message=execute(box.edit:GetText())
            if box.execute~=execute then return end -- A review step installed its own confirmation.
            if message then box.status:SetText(message); return end
            closePrompt(s)
            s.notice="Request sent. Waiting for the guild to update."
            s.status:SetText(s.notice)
            s.view:Refresh()
        end)
    end
    box.title:SetText(title); box.body:SetText(description); box.confirm:SetText(button)
    box.status:SetText(""); box.execute=execute
    box.edit:ClearFocus()
    box.overlay:Show(); box.input:SetShown(original~=nil)
    if original~=nil then
        box.edit:SetMaxLetters(limit); box.edit:SetText(original)
        if box.edit.SetCursorPosition then box.edit:SetCursorPosition(0) end
        T:SyncTextScroll(box.scroll,0,box.edit); box.edit:SetFocus()
    end
end
local function add(actions,label,run) actions[#actions+1]={label=label,run=run} end
local function work(actions,view,text,search)
    if FS:IsModuleEnabled("Workbench") then
        add(actions,text,function() FS.modules.Workbench:Choose(view,nil,search) end)
    end
end
local function canNote(row,public)
    if public then return isSelf(row) or allowed(_G.CanEditPublicNote) end
    return canViewOfficer() and allowed(api("CanEditOfficerNote","CanEditOfficerNote"))
end
local function notes(s,actions,row,public)
    local legacy=public and _G.GuildRosterSetPublicNote or not public and _G.GuildRosterSetOfficerNote
    if not canNote(row,public) or not (row.guid and api("SetNote") or legacy) then return end
    local title=public and "Public note" or "Officer note"
    local field=public and "note" or "officer"
    add(actions,title,function()
        local target=current(row)
        if not target or not canNote(target,public) then s.view:Refresh(); return end
        ask(s,title.."   ·   "..target.name,public and "Visible to guild members." or "Only visible to members with officer note access.",
            "Save note",target[field],31,function(input)
                local live=current(target)
                if not live or not canNote(live,public) or live[field]~=target[field] then return stale end
                input=input:gsub("[\r\n]"," ")
                if live.guid and api("SetNote") then return request(api("SetNote"),live.guid,input,public) end
                return request(legacy,live.index,input)
            end)
        s.prompt.officer=not public
    end)
end
local function canManage(row)
    local _,_,_,order=identity()
    return T:Number(order) and T:Number(row.order) and order<row.order and not isSelf(row)
end
local function assignable(row,rank)
    local _,_,_,order=identity()
    if not canManage(row) or rank<=order+1 or rank>rankCount() or rank==row.order+1 then return false end
    local promote=rank<row.order+1
    if not allowed(promote and _G.CanGuildPromote or not promote and _G.CanGuildDemote) then return false end
    if row.guid and api("SetGuildRankOrder") then
        local check=api("IsGuildRankAssignmentAllowed")
        return not check or yes(T:Call(check,row.guid,rank))
    end
    return math.abs(rank-row.order-1)==1 and (promote and api("Promote","GuildPromote") or not promote and api("Demote","GuildDemote"))
end
local function memberActions(s,actions,row)
    if row.online and not isSelf(row) then
        if _G.ChatFrame_SendTell then add(actions,"Whisper",function()
            if current(row) then T:Call(_G.ChatFrame_SendTell,row.name) end
        end) end
        local invite=_G.C_PartyInfo and _G.C_PartyInfo.InviteUnit or _G.InviteUnit
        if invite then add(actions,"Invite to group",function()
            local live=current(row)
            if live and live.online then s.status:SetText(request(invite,row.name) or "Group invite requested.") end
        end) end
    end
    work(actions,"Guild notes","Private notes",row.name)
    notes(s,actions,row,true); notes(s,actions,row,false)
    if not canManage(row) then return end
    local ranks={}
    for index=2,rankCount() do
        if assignable(row,index) then
            local title=nameOf(index)
            ranks[#ranks+1]={name=title,choose=function()
                ask(s,"Change rank","Assign "..row.name.." to "..title.."?","Change rank",nil,nil,function()
                    local live=current(row)
                    if not live or not assignable(live,index) or nameOf(index)~=title then return stale end
                    if live.guid and api("SetGuildRankOrder") then return request(api("SetGuildRankOrder"),live.guid,index) end
                    if index<live.order+1 then return request(api("Promote","GuildPromote"),live.name) end
                    return request(api("Demote","GuildDemote"),live.name)
                end)
            end}
        end
    end
    if #ranks>0 then add(actions,"Change rank",function(button) B:StorageMenu(s.detail,button,ranks) end) end
    if allowed(_G.CanGuildRemove) and (row.guid and api("RemoveFromGuild") or _G.GuildUninvite) then
        add(actions,"Remove member",function()
            ask(s,"Remove member","Remove "..row.name.." from "..s.guildName.."?","Confirm removal",nil,nil,function()
                local live=current(row)
                if not live or not allowed(_G.CanGuildRemove) or not canManage(live) then return stale end
                if live.guid and api("RemoveFromGuild") then return request(api("RemoveFromGuild"),live.guid) end
                return request(_G.GuildUninvite,live.name)
            end)
        end)
    end
end

local function inviteGuild(s)
    if s.guildKey~=identity() or not allowed(_G.CanGuildInvite) then return end
    ask(s,"Invite to "..s.guildName,"Enter a character name, including the realm for cross-realm invites.",
        "Send invitation","",95,function(input)
            input=trim(input)
            if input=="" or input:find("[%s|%c]") then return "Enter a valid character name." end
            if not allowed(_G.CanGuildInvite) then return stale end
            if yes(T:Call(api("MemberExistsByName"),input)) then return "This character is already a member." end
            return request(api("Invite","GuildInvite"),input)
        end)
end
local function infoRows()
    local rows={
        {key="motd",name="Message of the day",caption="Guild announcement",icon="Chat",
            get=api("GetMOTD","GetGuildRosterMOTD"),set=api("SetMOTD","GuildSetMOTD"),can=_G.CanEditMOTD,limit=255},
        {key="info",name="Guild information",caption="About your guild",icon="Guide",
            get=api("GetInfoText","GetGuildInfoText"),set=api("SetInfoText","SetGuildInfoText"),can=_G.CanEditGuildInfo,limit=499},
        {key="tools",name="Guild tools",caption="Events, supplies and profiles",icon="Guild"},
    }
    for i=1,math.min(30,number(T:Call(_G.GetNumGuildChallenges))) do
        local id,current,goal,detail=T:Call(_G.GetGuildChallengeInfo,i)
        if T:Number(id) and T:Number(current) and T:Number(goal) and goal>0 then
            rows[#rows+1]={key="challenge:"..id,name=_G["GUILD_CHALLENGE_TYPE"..id] or "Guild challenge",
                caption=current.." / "..goal,body=T:Text(detail),icon="Achievements"}
        end
    end
    return rows
end
local function infoDetails(s,row,actions)
    if row.body then return row.body end
    if row.get then
        local value=T:Call(row.get)
        if row.set and allowed(row.can) and type(value)=="string" then
            add(actions,"Edit",function()
                ask(s,row.name,"Visible to all guild members.","Save changes",value,row.limit,function(input)
                    if not allowed(row.can) or T:Call(row.get)~=value then return stale end
                    return request(row.set,input)
                end)
            end)
        end
        return T:Text(value)~="" and value or "No text has been posted."
    end
    if row.key~="tools" then return "The guild has not provided this information yet." end
    work(actions,"Guild Tools","Guild Tools")
    work(actions,"Guild notes","Private notes")
    if FS.Community and FS.Community.ShowGuild then add(actions,"Guild profiles",function() FS.Community:ShowGuild() end) end
    if api("Leave","GuildLeave") and T:Call(_G.IsGuildLeader)==false then
        add(actions,"Leave guild",function()
            ask(s,"Leave guild","Type "..s.guildName.." to confirm leaving this guild.","Leave guild","",100,function(input)
                if trim(input)~=s.guildName then return "The guild name does not match." end
                if T:Call(_G.IsGuildLeader)~=false then return stale end
                return request(api("Leave","GuildLeave"))
            end)
        end)
    end
    return "Use Guild Tools to plan events, track attendance and prepare supplies.\n\nPrivate notes are stored in FS2. Officer notes are only available on the member's roster card when your rank permits it."
end

local function logTime(year,month,day,hour)
    local relative=T:Call(_G.TimeUtil and _G.TimeUtil.GetRecentTimeDate,year,month,day,hour)
    if T:Text(relative)~="" then return relative end
    if T:Number(year) and T:Number(month) and T:Number(day) then return string.format("%d-%02d-%02d",year,month,day) end
    return ""
end
local function history(news)
    local rows={}
    if news then
        for i=1,math.min(1000,number(T:Call(_G.GetNumGuildNews))) do
            local d=T:Call(api("GetGuildNewsInfo"),i)
            if type(d)=="table" and not yes(d.isHeader) then
                local who,what=T:Text(d.whoText),T:Text(d.whatText)
                if who~="" or what~="" then
                    rows[#rows+1]={key="news:"..i,name=who~="" and who or "Guild news",icon="Achievements",
                        caption=logTime(d.year,d.month,d.day,0),body=(yes(d.isSticky) and "Pinned\n\n" or "")..what}
                end
            end
        end
    else
        for i=math.min(1000,number(T:Call(_G.GetNumGuildEvents))),1,-1 do
            local kind,first,second,rank,y,m,d,h=T:Call(_G.GetGuildEventInfo,i)
            if T:Text(kind)~="" then
                local template=_G["GUILDEVENT_TYPE_"..kind:upper()]
                local summary=T:Call(string.format,template,first or "Unknown",second or "Unknown",rank or "")
                rows[#rows+1]={key="event:"..i,name=kind:sub(1,1):upper()..kind:sub(2).."   ·   "..T:Text(first),
                    caption=logTime(y,m,d,h),icon="Groups",body=summary or table.concat({kind,T:Text(first),T:Text(second),T:Text(rank)},"  ")}
            end
        end
    end
    return rows
end

-- GuildControl uses one shared rank cursor. Select it only after the leader
-- chooses a rank, then reselect and re-read it at the hardware confirmation.
-- GetGuildBankTabInfo describes the player, not the rank being edited.
local bankFunctions={
    "GuildControlSetRank","GuildControlSaveRank","GuildControlSetRankFlag","GetNumGuildBankTabs",
    "GetGuildBankTabInfo","GetGuildBankTabPermissions","SetGuildBankTabPermissions","SetGuildBankTabItemWithdraw",
    "GetGuildBankWithdrawGoldLimit","SetGuildBankWithdrawGoldLimit",
}
local function bankAllowed(rank,name)
    if InCombatLockdown() or rank<2 or rank>rankCount() or name=="" or nameOf(rank)~=name
        or not allowed(_G.IsGuildLeader) or not allowed(_G.C_GuildBank and _G.C_GuildBank.IsGuildBankEnabled)
        or type(api("GuildControlGetRankFlags"))~="function" then return false end
    for _,key in ipairs(bankFunctions) do if type(_G[key])~="function" then return false end end
    return true
end
local function bankRows(s)
    local rank,name=s.inspectRank,s.inspectName
    if not s.bankMode or not rank or s.guildKey~=identity() or not bankAllowed(rank,name) then return end
    local flags=T:Call(api("GuildControlGetRankFlags"),rank)
    if type(flags)~="table" or not H:Safe(flags[15]) or not H:Safe(flags[16])
        or type(flags[15])~="boolean" or type(flags[16])~="boolean" then return end
    if request(_G.GuildControlSetRank,rank) then return end
    local total=T:Call(_G.GetNumGuildBankTabs)
    local gold=T:Call(_G.GetGuildBankWithdrawGoldLimit)
    if not T:Number(total) or total<0 or total>32 or not T:Number(gold) then return end
    local rows={{key="bank:gold",index=rank,rankName=name,bank=true,icon="Currency",name="Gold and repairs",
        caption=name.."   ·   "..gold.." gold per day",repair=flags[15],withdraw=flags[16],limit=gold}}
    for tab=1,total do
        local title,icon=T:Call(_G.GetGuildBankTabInfo,tab)
        local view,deposit,_,limit=T:Call(_G.GetGuildBankTabPermissions,tab)
        if T:Text(title)~="" and T:Number(limit) then
            rows[#rows+1]={key="bank:"..tab,index=rank,rankName=name,bank=true,icon="Bank",tab=tab,
                name=title,tabIcon=icon,view=yes(view),deposit=yes(deposit),limit=limit,
                caption=name.."   ·   "..(yes(view) and limit.." stacks per day" or "Hidden")}
        end
    end
    return rows
end
local function sameBankRow(s,row)
    if s.key~="ranks" or s.selected~=row.key or s.inspectRank~=row.index or s.inspectName~=row.rankName then return false end
    for _,live in ipairs(bankRows(s) or {}) do
        if live.key==row.key then
            return live.name==row.name and live.tabIcon==row.tabIcon and live.limit==row.limit and live.view==row.view
                and live.deposit==row.deposit and live.repair==row.repair and live.withdraw==row.withdraw
        end
    end
    return false
end
local function editLimit(s,row)
    local amount=row.tab and "stacks" or "gold"
    local title=row.rankName.."   ·   "..row.name
    local digits=row.tab and 6 or 7
    local current=tostring(row.limit)
    ask(s,title,"Daily limit in "..amount..". Enter a whole number up to "..string.rep("9",digits)..".",
        "Review limit",#current<=digits and current or "",digits,function(input)
            input=trim(input)
            if not input:match("^%d+$") or #input>digits then return "Enter a whole number within the limit." end
            local value=tonumber(input)
            if value==row.limit then return "Choose a different amount." end
            if not sameBankRow(s,row) then return stale end
            ask(s,title,"Change the daily limit from "..current.." to "..value.." "..amount.."?","Confirm limit",nil,nil,function()
                if not sameBankRow(s,row) then return stale end
                if row.tab then return request(_G.SetGuildBankTabItemWithdraw,row.tab,value) end
                local failed=request(_G.SetGuildBankWithdrawGoldLimit,value)
                if failed then return failed end
                return request(_G.GuildControlSaveRank)
            end)
        end)
end
local function bankDetails(s,row,actions)
    local function toggle(label,enabled,option)
        local title=(enabled and "Disable " or "Allow ")..label
        add(actions,title,function()
            ask(s,row.name,title.." for "..row.rankName.." in "..s.guildName.."?","Confirm change",nil,nil,function()
                if not sameBankRow(s,row) then return stale end
                if row.tab then return request(_G.SetGuildBankTabPermissions,row.tab,option,not enabled) end
                return request(_G.GuildControlSetRankFlag,option,not enabled)
            end)
        end)
    end
    local function permission(value) return value and "Allowed" or "Not allowed" end
    local heading="Rank   "..row.rankName.."\n\n"
    if row.tab then
        toggle("view",row.view,1)
        if row.view then
            toggle("deposits",row.deposit,2)
            add(actions,"Stacks per day",function() editLimit(s,row) end)
        end
        return heading.."Tab "..row.tab.."   ·   "..row.name.."\n\nView   "..permission(row.view)..
            (row.view and "\nDeposit   "..permission(row.deposit).."\nDaily withdrawal   "..row.limit.." stacks"
                or "\n\nAllow viewing before changing deposits or withdrawals.")
    end
    toggle("repairs",row.repair,15); toggle("gold",row.withdraw,16)
    if row.repair or row.withdraw then add(actions,"Gold per day",function() editLimit(s,row) end) end
    return heading.."Repairs   "..permission(row.repair).."\nGold withdrawals   "..permission(row.withdraw)..
        "\n\nDaily limit   "..row.limit.." gold\n\nThis changes the allowance for this rank. It does not move gold."
end

local function rankRows(s)
    local rows={}
    if s.bankMode then
        local bank=bankRows(s)
        if bank then return bank end
        closePrompt(s)
        s.bankMode=nil; s.inspectRank=nil; s.inspectName=nil
        s.notice="Rank or bank access changed. Select the rank again."
    end
    if s.inspectRank then
        local flags=T:Call(api("GuildControlGetRankFlags"),s.inspectRank)
        if type(flags)~="table" or nameOf(s.inspectRank)~=s.inspectName then
            s.inspectRank=nil
        else
            for i=1,math.max(#flags,number(_G.NUM_RANK_FLAGS)) do
                local label=T:Text(_G["GUILDCONTROL_OPTION"..i])
                if i~=14 and label~="" and H:Safe(flags[i]) and type(flags[i])=="boolean" then
                    rows[#rows+1]={key="flag:"..i,index=s.inspectRank,flag=i,name=label,icon="Bindings",enabled=flags[i],
                        caption=s.inspectName.."   ·   "..(flags[i] and "Allowed" or "Not allowed")}
                end
            end
            return rows
        end
    end
    for i=1,rankCount() do
        local title=nameOf(i)
        if title~="" then rows[#rows+1]={key="rank:"..i,index=i,name=title,icon="Reputation",caption="Rank "..i} end
    end
    return rows
end
local function canDeleteRank(index)
    local count=rankCount()
    if index<2 or index>count or count<=2 or T:Call(_G.GetNumMembersInRank,index)~=0 then return false end
    if index==count then
        local previous=T:Call(api("GuildControlGetRankFlags"),index-1)
        return type(previous)=="table" and H:Safe(previous[18]) and not previous[18]
    end
    return true
end
local function canMove(index,up)
    local higher,lowerRank=T:Call(_G.GuildControlGetAllowedShifts,index)
    return up and yes(higher) or not up and yes(lowerRank)
end
local function rankDetails(s,row,actions)
    local rank=row.index
    local leader=allowed(_G.IsGuildLeader)
    if row.bank then return bankDetails(s,row,actions) end
    if row.flag then
        local name=s.inspectName
        local bankFlag=row.flag==15 or row.flag==16 or row.flag==19
        if leader and rank>1 and _G.GuildControlSetRank and _G.GuildControlSetRankFlag and row.flag~=18
            and (not bankFlag or bankAllowed(rank,name)) then
            local action=row.enabled and "Revoke" or "Allow"
            add(actions,action,function()
                ask(s,action.." permission",action.." “"..row.name.."” for "..name.."?","Confirm change",nil,nil,function()
                    local flags=T:Call(api("GuildControlGetRankFlags"),rank)
                    if bankFlag and not bankAllowed(rank,name) then return stale end
                    if not allowed(_G.IsGuildLeader) or nameOf(rank)~=name or type(flags)~="table"
                        or not H:Safe(flags[row.flag]) or flags[row.flag]~=row.enabled then return stale end
                    local failed=request(_G.GuildControlSetRank,rank)
                    if failed then return failed end
                    return request(_G.GuildControlSetRankFlag,row.flag,not row.enabled)
                end)
            end)
        end
        return "Rank   "..name.."\n\n"..row.name.."\n"..(row.enabled and "Allowed" or "Not allowed")
    end
    local flags=T:Call(api("GuildControlGetRankFlags"),rank)
    local granted={}
    if type(flags)=="table" then
        for i=1,math.max(#flags,number(_G.NUM_RANK_FLAGS)) do
            local label=T:Text(_G["GUILDCONTROL_OPTION"..i])
            if i~=14 and label~="" and yes(flags[i]) then granted[#granted+1]=label end
        end
        add(actions,"Permissions",function()
            s.inspectRank=rank; s.inspectName=row.name; s.search:SetText(""); s.view:Select("ranks")
        end)
        if leader and bankAllowed(rank,row.name) then
            add(actions,"Bank permissions",function()
                s.inspectRank=rank; s.inspectName=row.name; s.bankMode=true
                s.search:SetText(""); s.view:Select("ranks")
            end)
        end
    end
    local limit=T:Number(_G.MAX_GUILDRANKS) and _G.MAX_GUILDRANKS or 10
    if leader and _G.GuildControlAddRank and rankCount()<limit then
        add(actions,"Add rank",function()
            ask(s,"Add rank","Choose a name for the new guild rank.","Create rank","",15,function(input)
                if not allowed(_G.IsGuildLeader) or rankCount()>=limit then return stale end
                local name=trim(input)
                if name=="" or name:find("[|%c]") then return "Enter a valid rank name." end
                for i=1,rankCount() do if lower(nameOf(i))==lower(name) then return "That rank already exists." end end
                return request(_G.GuildControlAddRank,name)
            end)
        end)
    end
    if leader and _G.GuildControlSetRank and _G.GuildControlSaveRank then
        add(actions,"Rename",function()
            ask(s,"Rename rank","Choose a new name for "..row.name..".","Rename",row.name,15,function(input)
                if not allowed(_G.IsGuildLeader) or nameOf(rank)~=row.name then return stale end
                local name=trim(input)
                if name=="" or name:find("[|%c]") then return "Enter a valid rank name." end
                for i=1,rankCount() do if lower(nameOf(i))==lower(name) then return "That rank already exists." end end
                local failed=request(_G.GuildControlSetRank,rank)
                if failed then return failed end
                return request(_G.GuildControlSaveRank,name)
            end)
        end)
    end
    if leader and rank>1 then
        local function change(label,fn,up)
            add(actions,label,function()
                ask(s,label,label.."   ·   "..row.name.."?",label,nil,nil,function()
                    if not allowed(_G.IsGuildLeader) or nameOf(rank)~=row.name or not canMove(rank,up) then return stale end
                    return request(fn,rank)
                end)
            end)
        end
        if canMove(rank,true) and _G.GuildControlShiftRankUp then change("Move up",_G.GuildControlShiftRankUp,true) end
        if canMove(rank,false) and _G.GuildControlShiftRankDown then change("Move down",_G.GuildControlShiftRankDown,false) end
        if _G.GuildControlDelRank and canDeleteRank(rank) then
            add(actions,"Delete rank",function()
                ask(s,"Delete rank","Type "..row.name.." to permanently delete this empty rank.","Delete rank","",15,function(input)
                    if not allowed(_G.IsGuildLeader) or nameOf(rank)~=row.name or not canDeleteRank(rank) then return stale end
                    if trim(input)~=row.name then return "The rank name does not match." end
                    return request(_G.GuildControlDelRank,rank)
                end)
            end)
        end
    end
    if type(flags)~="table" then return "Permission details unavailable." end
    return "Granted permissions\n\n"..(#granted>0 and table.concat(granted,"\n") or "No permissions listed.")
end

local function finderAPI()
    local f=_G.C_ClubFinder
    if f and f.RequestClubsList and f.ReturnMatchingGuildList and T:Call(f.ShouldShowClubFinder)~=false
        and not T:Call(f.GetClubFinderDisableReason) then return f end
end
local function finderRows()
    local apiFinder=finderAPI()
    local list=apiFinder and T:Call(apiFinder.ReturnMatchingGuildList)
    local rows={}
    if type(list)=="table" then
        for _,g in ipairs(list) do
            if type(g)=="table" and T:Text(g.name)~="" and T:Text(g.clubFinderGUID)~="" and not yes(g.isReported) then
                rows[#rows+1]={key=g.clubFinderGUID,name=g.name,caption=T:Text(g.realmName).."   ·   "..number(g.numActiveMembers).." members",
                    body=T:Text(g.comment),icon="Guild"}
            end
        end
    end
    return rows
end
local function finderDetails(s,row,actions)
    local f=finderAPI()
    local codes=_G.Enum and _G.Enum.PlayerClubRequestStatus
    if not f then return "" end
    local status=T:Call(f.GetPlayerClubApplicationStatus,row.key)
    if codes and status and status==codes.Pending and f.CancelMembershipRequest then
        add(actions,"Withdraw",function()
            ask(s,"Withdraw application","Cancel the request to join "..row.name.."?","Withdraw",nil,nil,function()
                if status~=T:Call(f.GetPlayerClubApplicationStatus,row.key) then return stale end
                return request(f.CancelMembershipRequest,row.key)
            end)
        end)
    elseif f.RequestMembershipToClub and (not status or codes and status==codes.None) then
        local spec=_G.C_SpecializationInfo
        local index=T:Call(spec and spec.GetSpecialization or _G.GetSpecialization)
        local id,name=T:Call(spec and spec.GetSpecializationInfo or _G.GetSpecializationInfo,index)
        if T:Number(id) and T:Text(name)~="" then
            add(actions,"Apply",function()
                ask(s,"Apply to "..row.name,"Apply as "..name..". Include an optional message.","Send application","",255,function(input)
                    if status~=T:Call(f.GetPlayerClubApplicationStatus,row.key) then return stale end
                    return request(f.RequestMembershipToClub,row.key,input,{id})
                end)
            end)
        end
    end
    return row.body
end

local function describe(s,row,actions)
    if s.key=="roster" then
        memberActions(s,actions,row)
        local data={row.online and row.state or lastSeen(row.index),row.zone,"","Public note",row.note~="" and row.note or "No note."}
        if row.officer~=nil then
            data[#data+1]=""; data[#data+1]="Officer note"; data[#data+1]=row.officer~="" and row.officer or "No note."
        end
        return table.concat(data,"\n"),row.rank.."   ·   Level "..number(row.level).."   "..row.class
    elseif s.key=="info" then return infoDetails(s,row,actions)
    elseif s.key=="ranks" then return rankDetails(s,row,actions)
    elseif s.key=="finder" then return finderDetails(s,row,actions) end
    return row.body
end

local function hideMenu(s)
    local menu=s.detail.storageMenu
    if menu then
        menu:Hide()
        for _,b in ipairs(menu.rows) do b.entry=nil end
    end
end
local function draw(s)
    hideMenu(s)
    local pal=FS.Themes:Palette()
    local rows=s.filtered
    local pagesCount=math.max(1,math.ceil(#rows/8))
    s.number=math.max(1,math.min(pagesCount,s.number))
    s.prev:SetEnabled(s.number>1); s.next:SetEnabled(s.number<pagesCount)
    s.count:SetText(s.number.." / "..pagesCount.."    ·    "..#rows)
    local currentRow
    for i,b in ipairs(s.rows) do
        local row=rows[(s.number-1)*8+i]
        b.data=row; b:SetShown(row~=nil)
        if row then
            local selected=row.key==s.selected
            if selected then currentRow=row end
            b.nameLine:SetText(row.name); b.small:SetText(row.caption)
            b.nameLine:SetTextColor(unpack(selected and pal.accent or {.94,.94,1}))
            b.small:SetTextColor(unpack(row.online and pal.secondary or {.72,.72,.82}))
            FS:SetMenuIcon(b.icon,row.icon or (row.online and "Friendly" or "Character"))
            b.icon:SetDesaturated(s.key=="roster" and not row.online)
            B:StorageHighlight(b,selected)
        else b.nameLine:SetText(""); b.small:SetText("") end
    end
    s.title:SetText(currentRow and currentRow.name or (s.key=="finder" and "Find a guild" or "No entries"))
    FS:SetMenuIcon(s.icon,currentRow and currentRow.icon or (s.key=="roster" and "Character" or "Guild"))
    local actions={}
    local body,caption
    if currentRow then body,caption=describe(s,currentRow,actions)
    elseif s.key=="finder" then
        if finderAPI() then body="Enter a guild name and select Search to browse guilds recruiting on this realm."
        else body="Your character is not in a guild. Ask a guild member for an invitation. The guild finder is unavailable on this client." end
    else body=s.search:GetText()~="" and "No matches. Try another search." or "No entries available for this view." end
    s.subtitle:SetText(caption or (currentRow and currentRow.caption or ""))
    s.subtitle:SetTextColor(unpack(pal.secondary))
    local top=400-math.ceil(#actions/2)*36
    for i,a in ipairs(actions) do
        local b=s.actions[i]
        if not b then
            b=P:Button(s.detail,"",0,0,211,function(button)
                if button.run and s.view:IsShown() and not InCombatLockdown() and s.guildKey==identity() then button.run(button) end
            end)
            s.actions[i]=b
        end
        b:ClearAllPoints(); b:SetPoint("TOPLEFT",11+((i-1)%2)*217,-(top+math.floor((i-1)/2)*36))
        b:SetText(a.label); b.run=a.run; b:Show()
    end
    for i=#actions+1,#s.actions do s.actions[i].run=nil; s.actions[i]:Hide() end
    s.track:SetHeight(top-85); s.scroll:SetHeight(top-105)
    s.body:SetText(body or ""); s.body:SetHeight(0)
    local height=s.body:GetStringHeight()+8
    s.body:SetHeight(height); s.child:SetHeight(height)
    T:SyncTextScroll(s.scroll,s.last~=s.selected and 0 or nil,s.child)
    s.last=s.selected
end

local function filter(s,reset)
    if not s.data then return end
    local term=lower(trim(s.search:GetText()))
    s.placeholder:SetShown(term=="")
    local found,list=nil,{}
    for _,row in ipairs(s.data) do
        if term=="" or s.key=="finder" or (row.search or lower(row.name.." "..row.caption.." "..(row.body or ""))):find(term,1,true) then
            list[#list+1]=row
            if not reset and row.key==s.selected then found=#list end
        end
    end
    s.filtered=list; s.number=found and math.ceil(found/8) or 1
    s.selected=list[found or 1] and list[found or 1].key
    draw(s)
end
local function turn(s,delta)
    if not s.filtered then return end
    local first=s.filtered[(s.number+delta-1)*8+1]
    if first then s.number=s.number+delta; s.selected=first.key; draw(s) end
end
local function queries(s)
    if s.key=="history" then
        if s.news then T:Call(_G.QueryGuildNews) else T:Call(_G.QueryGuildEventLog) end
    elseif s.key=="finder" then
        local f=finderAPI()
        if not f then return end
        local term=trim(s.search:GetText())
        if T:Call(f.IsValidSearchString,term)==false then s.status:SetText("Enter a valid search term."); return end
        s.status:SetText(request(f.RequestClubsList,true,term,{}) or "Guild search requested.")
        s.search:ClearFocus()
    else T:Call(api("GuildRoster","GuildRoster")) end
end
local function secondary(s)
    if s.key=="roster" then s.onlineOnly=not s.onlineOnly
    elseif s.key=="ranks" then s.inspectRank=nil; s.inspectName=nil; s.bankMode=nil
    elseif s.key=="history" then s.news=not s.news; queries(s)
    elseif s.key=="finder" then queries(s); return end
    s.selected=nil; s.search:SetText(""); s.view:Select(s.key)
end

local function create(view,host)
    local s={view=view,rows={},actions={},onlineOnly=FS.modules.Guild:Data().onlineOnly}
    s.search=T:Edit(host,12,-12,240); T:SearchField(s.search)
    s.search.fsFontLimit=16; FS:ApplyFont(s.search,13)
    s.placeholder=P:Label(s.search,"",38,7,190,12,14)
    s.placeholder:SetTextColor(.69,.7,.79)
    s.search:SetScript("OnTextChanged",function(input)
        s.placeholder:SetShown(input:GetText()==""); filter(s,true)
    end)
    s.search:SetScript("OnEnterPressed",function(input)
        input:ClearFocus(); if s.key=="finder" then queries(s) end
    end)
    s.clear=P:Button(host,"",258,12,32,function()
        s.search:SetText(""); s.search:ClearFocus(); filter(s,true)
    end)
    FS.Eclipse:Icon(s.clear,"Close",14):SetPoint("CENTER"); H:SetHelp(s.clear,"Clear search")
    s.option=P:Button(host,"",296,12,111,function() secondary(s) end)
    local list=CreateFrame("Frame",nil,host); list:SetPoint("TOPLEFT",12,-51); list:SetSize(395,368)
    list:EnableMouseWheel(true); list:SetScript("OnMouseWheel",function(_,d) turn(s,d>0 and -1 or 1) end)
    for i=1,8 do
        local b=P:Button(list,"",0,(i-1)*46,395,function(button)
            if button.data then s.selected=button.data.key; s.status:SetText(""); draw(s) end
        end)
        b:SetHeight(42); b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetSize(27,27); b.icon:SetPoint("LEFT",9,0)
        b.nameLine=P:Label(b,"",44,4,340,14,15,true)
        b.small=P:Label(b,"",44,23,340,11,13); s.rows[i]=b
    end
    s.prev=P:Button(host,"",12,431,37,function() turn(s,-1) end)
    s.next=P:Button(host,"",159,431,37,function() turn(s,1) end)
    for _,button in ipairs({s.prev,s.next}) do
        local icon=FS.Eclipse:Icon(button,"Chevron",16); icon:SetPoint("CENTER")
        if button==s.prev then icon:SetTexCoord(1,0,0,1) end
        H:SetHelp(button,button==s.prev and "Previous page" or "Next page")
    end
    s.count=P:Label(host,"",49,439,110,12,13,true); s.count:SetJustifyH("CENTER")
    s.refresh=P:Button(host,"Refresh",202,431,95,function() queries(s); view:Refresh() end)
    s.invite=P:Button(host,"Invite",303,431,104,function() inviteGuild(s) end)
    local detail=CreateFrame("Frame",nil,host,"BackdropTemplate"); s.detail=detail
    detail:SetSize(450,408); detail:SetPoint("TOPLEFT",418,-12); B:StorageSkin(detail,"panel")
    s.icon=detail:CreateTexture(nil,"ARTWORK"); s.icon:SetSize(44,44); s.icon:SetPoint("TOPLEFT",14,-14)
    s.title=P:Label(detail,"",68,13,367,18,21,true)
    s.subtitle=P:Label(detail,"",68,41,367,13,15)
    s.track=CreateFrame("Frame",nil,detail,"BackdropTemplate"); s.track:SetPoint("TOPLEFT",11,-72); s.track:SetSize(428,200)
    s.scroll=T:ScrollFrame(s.track); s.scroll:SetPoint("TOPLEFT",12,-10); s.scroll:SetSize(394,180)
    s.child=CreateFrame("Frame",nil,s.scroll); s.child:SetSize(394,1); s.scroll:SetScrollChild(s.child)
    s.body=P:Label(s.child,"",0,0,394,14,19); s.body:SetWordWrap(true)
    s.status=P:Label(host,"",418,431,316,12,13); s.status:SetWordWrap(true); s.status:SetHeight(30)
    s.chat=P:Button(host,"Guild chat",742,431,126,function()
        if s.guildKey and s.guildKey==identity() then T:Call(_G.ChatFrame_OpenChat,"/g ") end
    end)
    return s
end

local function release(view)
    local s=view.guild
    if not s then return end
    closePrompt(s); hideMenu(s)
    s.key=nil; s.guildKey=nil; s.data=nil; s.filtered=nil; s.selected=nil; s.inspectRank=nil
    s.bankMode=nil; s.inspectName=nil
    s.notice=nil; s.news=nil; s.last=nil
    s.search:ClearFocus(); s.search:SetText(""); s.body:SetText(""); s.status:SetText("")
    for _,b in ipairs(s.actions) do b.run=nil end
    for _,b in ipairs(s.rows) do b.data=nil; b.nameLine:SetText(""); b.small:SetText("") end
end

local function render(view,host,page)
    local s=view.guild or create(view,host); view.guild=s
    local key,name,rank=identity()
    if s.guildKey~=key then release(view) end
    s.guildKey=key; s.guildName=name
    local changed=s.key~=page.key
    if changed then
        closePrompt(s); s.data=nil; s.filtered=nil; s.selected=nil; s.inspectRank=nil; s.notice=nil
        s.bankMode=nil; s.inspectName=nil
        s.key=page.key; s.search:ClearFocus(); s.search:SetText("")
        if s.key=="history" then queries(s) end
        if s.key=="info" then T:Call(_G.RequestGuildChallengeInfo) end
    end
    if s.prompt and s.prompt.execute and s.prompt.officer and not canViewOfficer() then closePrompt(s) end
    view.subtitle:SetText(name and (name.."   ·   "..rank) or "No guild membership")
    view.badge:SetText("")
    if page.key=="roster" then s.data=roster(s)
    elseif page.key=="info" then s.data=infoRows()
    elseif page.key=="history" then s.data=history(s.news)
    elseif page.key=="ranks" then s.data=rankRows(s)
    else s.data=finderRows() end
    if page.key~="roster" and #s.data>0 then view.badge:SetText(#s.data.." entries") end
    s.status:SetText(s.notice or "")
    local news=api("GetGuildNewsInfo") and _G.GetNumGuildNews
    local option=(page.key=="roster" and (s.onlineOnly and "Show all" or "Online only"))
        or (page.key=="history" and news and (s.news and "Event log" or "News"))
        or (page.key=="ranks" and s.inspectRank and "All ranks")
        or (page.key=="finder" and finderAPI() and "Search")
    s.option:SetShown(not not option); s.option:SetText(option or "")
    s.chat:SetShown(key~=nil and _G.ChatFrame_OpenChat~=nil and T:Call(api("CanSpeakInGuildChat"))~=false)
    s.invite:SetShown(key~=nil and allowed(_G.CanGuildInvite) and api("Invite","GuildInvite")~=nil)
    local search=page.key~="finder" or finderAPI()~=nil
    s.refresh:SetShown(page.key~="finder")
    s.search:SetShown(search); s.clear:SetShown(search)
    s.prev:SetShown(search); s.next:SetShown(search); s.count:SetShown(search)
    s.placeholder:SetText(s.inspectRank and "Search permissions" or page.key=="finder" and "Guild name" or "Search "..lower(page.title))
    filter(s,false)
end

P:Register("Guild",{
    title="Guild",icon="Guild",owner="Guild",
    events={"GUILD_ROSTER_UPDATE","GUILD_RANKS_UPDATE","GUILD_RANKS_UPDATE_ACTIVE_PLAYER","PLAYER_GUILD_UPDATE",
        "GUILD_MOTD","GUILD_CHALLENGE_UPDATED","GUILD_EVENT_LOG_UPDATE","GUILD_NEWS_UPDATE","GUILDBANK_UPDATE_TABS","CLUB_FINDER_CLUB_LIST_RETURNED",
        "CLUB_FINDER_APPLICATIONS_UPDATED","CLUB_FINDER_CLUB_REPORTED"},
    pages=function() return identity() and pages or visitor end,
    onOpen=function() if identity() then T:Call(api("GuildRoster","GuildRoster")) end end,
    event=function(view,event,canRequest)
        if event=="GUILD_ROSTER_UPDATE" and yes(canRequest) then T:Call(api("GuildRoster","GuildRoster")) end
        local s=view.guild
        if not s then return end
        if event=="GUILDBANK_UPDATE_TABS" and not s.bankMode then return false end
        if event=="GUILD_CHALLENGE_UPDATED" and s.key~="info" then return false end
        if (event=="GUILD_EVENT_LOG_UPDATE" or event=="GUILD_NEWS_UPDATE") and s.key~="history" then return false end
        if event:find("CLUB_FINDER",1,true) and s.key~="finder" then return false end
        s.notice=nil
    end,
    custom=render,leave=release,
})
