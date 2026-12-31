local _,FS=...
local C,H,T=FS.modules.Character,FS.HUD,FS.Tools
local changed="The list changed. Select the entry again."
local function flag(value)
    if H:Safe(value) and type(value)=="boolean" then return value end
end
local function number(value)
    if T:Number(value) then return value end
end
local function texture(value)
    if T:Number(value) and value>0 or T:Text(value)~="" then return value end
end
local function key(seen,prefix,id,name)
    local k=prefix..(id and id>0 and tostring(id) or name)
    seen[k]=(seen[k] or 0)+1
    return seen[k]==1 and k or (k..":"..seen[k])
end
local function invoke(fn,...)
    local ok,result=pcall(fn,...)
    if not ok or not H:Safe(result) or result==false then return "This action is unavailable." end
end
-- Both APIs expose mutable, one-based lists. An action is only valid for
-- the same entry in the same position, with the old toggle state intact.
local function action(row,label,fn,validate,...)
    if type(fn)~="function" then return end
    local args={...}
    row.actions[#row.actions+1]={label=label,run=function()
        if InCombatLockdown() then return "Leave combat to change this setting." end
        local reason=validate()
        if reason then return reason end
        return invoke(fn,unpack(args))
    end}
end
local function progress(row,n,maximum)
    if not T:Number(n) or not T:Number(maximum) or maximum<=0 then return end
    n=math.min(math.max(0,n),maximum)
    row.progress=n/maximum
    row.progressText=string.format("%.0f / %.0f",n,maximum)
end

local function faction(i)
    local api=_G.C_Reputation
    local d
    if api and api.GetFactionDataByIndex then
        d=T:Call(api.GetFactionDataByIndex,i)
    else
        local name,description,reaction,low,high,current,war,canWar,header,closed,hasRep,watch,child,id=T:Call(_G.GetFactionInfo,i)
        if not name then return end
        d={name=name,description=description,reaction=reaction,currentReactionThreshold=low,nextReactionThreshold=high,
            currentStanding=current,atWarWith=not not war,canToggleAtWar=canWar,isHeader=not not header,
            isCollapsed=not not closed,isHeaderWithRep=hasRep,isWatched=not not watch,isChild=child,factionID=id,
            canSetInactive=not header}
    end
    if type(d)~="table" or T:Text(d.name)=="" or not H:Safe(d.isHeader) or not H:Safe(d.factionID) then return end
    return d
end
local function active(i)
    local api=_G.C_Reputation
    if api and api.IsFactionActive then return flag(T:Call(api.IsFactionActive,i)) end
    if _G.IsFactionInactive then
        local inactive=flag(T:Call(_G.IsFactionInactive,i))
        if inactive~=nil then return not inactive end
    end
end
local function factionActions(row,d,i,hasRep,enabled)
    local api=_G.C_Reputation or {}
    local name,id=d.name,number(d.factionID)
    local header,closed=flag(d.isHeader),flag(d.isCollapsed)
    local watched,war=flag(d.isWatched),flag(d.atWarWith)
    local function verify(field,old,right)
        return function()
            local current=faction(i)
            if not current or current.name~=name or number(current.factionID)~=id or flag(current.isHeader)~=header
                or (right and flag(current[right])~=true) or (field and flag(current[field])~=old)
                or (not field and active(i)~=enabled) then return changed end
        end
    end
    if header and closed~=nil then
        local fn
        if closed then fn=api.ExpandFactionHeader or _G.ExpandFactionHeader
        else fn=api.CollapseFactionHeader or _G.CollapseFactionHeader end
        action(row,closed and "Expand" or "Collapse",fn,verify("isCollapsed",closed),i)
        if not hasRep then
            action(row,"Expand all",api.ExpandAllFactionHeaders,verify("isCollapsed",closed))
            action(row,"Collapse all",api.CollapseAllFactionHeaders,verify("isCollapsed",closed))
        end
    end
    if not hasRep then return end
    if watched~=nil then
        action(row,watched and "Stop tracking" or "Track reputation",api.SetWatchedFactionByIndex or _G.SetWatchedFactionIndex,
            verify("isWatched",watched,header and "isHeaderWithRep" or nil),watched and 0 or i)
    end
    if not header and war~=nil and flag(d.canToggleAtWar) then
        action(row,war and "End war" or "At war",api.ToggleFactionAtWar or _G.FactionToggleAtWar,
            verify("atWarWith",war,"canToggleAtWar"),i)
    end
    if enabled~=nil and flag(d.canSetInactive) then
        local label=enabled and "Move to inactive" or "Make active"
        local check=verify(nil,nil,"canSetInactive")
        if api.SetFactionActive then action(row,label,api.SetFactionActive,check,i,not enabled)
        elseif enabled then action(row,label,_G.SetFactionInactive,check,i)
        else action(row,label,_G.SetFactionActive,check,i) end
    end
end

local function standing(row,d,id)
    local rank=number(d.reaction)
    row.value=rank and (T:Text(_G["FACTION_STANDING_LABEL"..rank])~="" and _G["FACTION_STANDING_LABEL"..rank]
        or FS.Extensions.standingNames[rank]) or ""
    local low,high,current=number(d.currentReactionThreshold),number(d.nextReactionThreshold),number(d.currentStanding)
    if low and high and current then progress(row,current-low,high-low) end
    local api=_G.C_Reputation
    if not id or id<=0 or not api then return end
    local friendship=T:Call(_G.C_GossipInfo and _G.C_GossipInfo.GetFriendshipReputation,id)
    if type(friendship)=="table" and T:Number(friendship.friendshipFactionID) and friendship.friendshipFactionID>0 then
        local start,limit,points=number(friendship.reactionThreshold),number(friendship.nextThreshold),number(friendship.standing)
        row.value=T:Text(friendship.reaction)
        row.progress,row.progressText=nil,nil
        if start and limit and points then progress(row,points-start,limit-start)
        elseif H:Safe(friendship.nextThreshold) and friendship.nextThreshold==nil then
            row.progress,row.progressText=1,"Maximum rank"
        end
    elseif T:Call(api.IsMajorFaction,id) and _G.C_MajorFactions then
        local renown=T:Call(_G.C_MajorFactions.GetMajorFactionData,id)
        if type(renown)=="table" and T:Number(renown.renownLevel) then
            row.value="Renown "..renown.renownLevel
            row.progress,row.progressText=nil,nil
            if T:Call(_G.C_MajorFactions.HasMaximumRenown,id) then
                row.progress,row.progressText=1,"Maximum renown"
            else progress(row,renown.renownReputationEarned,renown.renownLevelThreshold) end
        end
    end
    if T:Call(api.IsFactionParagonForCurrentPlayer,id) then
        local total,threshold,_,pending=T:Call(api.GetFactionParagonInfo,id)
        if T:Number(total) and T:Number(threshold) and threshold>0 then
            progress(row,total%threshold,threshold)
            row.value="Paragon"
            if pending then row.description=row.description.."\nReward available." end
        end
    end
end
function C:ReputationRows()
    local api=_G.C_Reputation
    local count=T:Call(api and api.GetNumFactions or _G.GetNumFactions)
    local rows,seen={},{}
    if not T:Number(count) then return rows end
    local group
    for i=1,math.min(count,2000) do
        local d=faction(i)
        if d then
            local header=flag(d.isHeader)
            local id=number(d.factionID)
            local hasRep=not header or flag(d.isHeaderWithRep)
            local row={title=d.name,key=key(seen,header and "group:" or "faction:",id,d.name),actions={},
                description=T:Text(d.description),value=flag(d.isCollapsed) and "Closed" or "Open"}
            if header and not flag(d.isChild) then group=d.name end
            local status={}
            if header then status[1]="Category" elseif group then status[1]=group end
            if hasRep then
                standing(row,d,id)
                if flag(d.isWatched) then status[#status+1]="Tracked" end
                if flag(d.atWarWith) then status[#status+1]="At war" end
                if flag(d.isAccountWide) then status[#status+1]="Account" end
            end
            local enabled
            if hasRep and flag(d.canSetInactive) then enabled=active(i) end
            if enabled==false then status[#status+1]="Inactive" end
            row.subtitle=table.concat(status,"  ·  ")
            factionActions(row,d,i,hasRep,enabled)
            rows[#rows+1]=row
        end
    end
    return rows
end

local function currency(i)
    local api=_G.C_CurrencyInfo
    local d
    if api and api.GetCurrencyListInfo then
        d=T:Call(api.GetCurrencyListInfo,i)
    else
        local name,header,expanded,unused,watched,n,icon,maximum,weekly,earned=T:Call(_G.GetCurrencyListInfo,i)
        if not name then return end
        d={name=name,isHeader=not not header,isHeaderExpanded=not not expanded,isTypeUnused=not not unused,
            isShowInBackpack=not not watched,quantity=n,iconFileID=icon,maxQuantity=maximum,
            canEarnPerWeek=weekly,quantityEarnedThisWeek=earned}
    end
    if type(d)~="table" or T:Text(d.name)=="" or not H:Safe(d.isHeader) or not H:Safe(d.currencyID) then return end
    return d
end
local function currencyActions(row,d,i)
    local api=_G.C_CurrencyInfo or {}
    local name,id,header=d.name,number(d.currencyID),flag(d.isHeader)
    local function verify(field,old)
        return function()
            local current=currency(i)
            if not current or current.name~=name or number(current.currencyID)~=id or flag(current.isHeader)~=header
                or flag(current[field])~=old then return changed end
            if field=="isShowInBackpack" and not old then
                local bag=_G.BackpackTokenFrame
                local max=T:Call(bag and bag.GetMaxTokensWatched,bag)
                local count=T:Call(_G.GetNumWatchedTokens)
                if T:Number(max) and T:Number(count) and count>=max then return "Untrack another currency first." end
            end
        end
    end
    if header then
        local expanded=flag(d.isHeaderExpanded)
        if expanded~=nil then
            action(row,expanded and "Collapse" or "Expand",api.ExpandCurrencyList or _G.ExpandCurrencyList,
                verify("isHeaderExpanded",expanded),i,not expanded)
        end
        return
    end
    local watched,unused=flag(d.isShowInBackpack),flag(d.isTypeUnused)
    if watched~=nil then
        action(row,watched and "Stop tracking" or "Track in bags",api.SetCurrencyBackpack or _G.SetCurrencyBackpack,
            verify("isShowInBackpack",watched),i,not watched)
    end
    if unused~=nil then
        action(row,unused and "Mark as used" or "Mark as unused",api.SetCurrencyUnused or _G.SetCurrencyUnused,
            verify("isTypeUnused",unused),i,not unused)
    end
end
function C:CurrencyRows()
    local api=_G.C_CurrencyInfo or {}
    local count=T:Call(api.GetCurrencyListSize or _G.GetCurrencyListSize)
    local rows,seen={},{}
    if not T:Number(count) then return rows end
    local group
    for i=1,math.min(count,2000) do
        local d=currency(i)
        if d then
            local header=flag(d.isHeader)
            local id=number(d.currencyID)
            local row={title=d.name,key=key(seen,header and "category:" or "currency:",id,d.name),
                actions={},icon=texture(d.iconFileID),description=T:Text(d.description)}
            if header then
                group=d.name
                row.value=flag(d.isHeaderExpanded) and "Open" or "Closed"
                row.subtitle="Category"
            else
                local link=T:Text(T:Call(api.GetCurrencyListLink or _G.GetCurrencyListLink,i))
                if link:find("|Hcurrency:",1,true) or link:find("|Hitem:",1,true) then row.link=link end
                local n=number(d.quantity)
                row.value=n and H:Number(n) or "—"
                local status={}
                if group then status[1]=group end
                if flag(d.isShowInBackpack) then status[#status+1]="Tracked" end
                if flag(d.isTypeUnused) then status[#status+1]="Unused" end
                if flag(d.isAccountWide) then status[#status+1]="Account" end
                row.subtitle=table.concat(status,"  ·  ")
                local details={}
                if row.description~="" then details[#details+1]=row.description end
                if n then details[#details+1]="Balance  "..n end
                if T:Number(d.maxQuantity) and d.maxQuantity>0 then
                    local earned=flag(d.useTotalEarnedForMaxQty)
                    local total=n
                    if earned then total=number(d.totalEarned) end
                    progress(row,total,d.maxQuantity)
                    if earned and row.progress then row.progressText="Earned  "..row.progressText end
                end
                local week=number(d.quantityEarnedThisWeek)
                if week and T:Number(d.maxWeeklyQuantity) and d.maxWeeklyQuantity>0 then
                    if not row.progress then
                        progress(row,week,d.maxWeeklyQuantity)
                        row.progressText="Weekly  "..row.progressText
                    else details[#details+1]="Weekly  "..week.." / "..d.maxWeeklyQuantity end
                elseif week and flag(d.canEarnPerWeek) then details[#details+1]="This week  "..week end
                row.description=table.concat(details,"\n")
            end
            currencyActions(row,d,i)
            rows[#rows+1]=row
        end
    end
    return rows
end
