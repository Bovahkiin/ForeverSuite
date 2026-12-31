local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools
local function available()
    local api=C_LFGList
    return not not (api and api.GetAvailableCategories and api.GetAvailableActivities and api.GetActivityInfoTable
        and api.Search and api.GetSearchResultInfo and (api.GetFilteredSearchResults or api.GetSearchResults)
        and T:Call(api.IsPremadeGroupFinderEnabled)~=false)
end
local function usable()
    local ok,reason=T:Call(_G.C_LFGInfo and _G.C_LFGInfo.CanPlayerUseGroupFinder)
    if ok==false then return T:Text(reason)~="" and reason or "Group Finder is unavailable." end
end
local function leader()
    return not T:Call(_G.IsInGroup,_G.LE_PARTY_CATEGORY_HOME) or T:Call(_G.UnitIsGroupLeader,"player",_G.LE_PARTY_CATEGORY_HOME)==true
end
local function pages(v)
    local tabs={{key="categories",title="Categories",icon="Guide"}}
    if v.finder and v.finder.category then tabs[#tabs+1]={key="activities",title="Activities",icon="Guide"} end
    tabs[#tabs+1]={key="results",title="Results",icon="Friendly"}
    if C_LFGList.GetActiveEntryInfo then tabs[#tabs+1]={key="listing",title="My listing",icon="Star"} end
    if _G.C_LFGListRoles and _G.C_LFGListRoles.GetRoles and _G.C_LFGListRoles.SetRoles then
        tabs[#tabs+1]={key="roles",title="Roles",icon="Groups"}
    end
    return tabs
end
local function categoryName(id)
    local info=T:Call(C_LFGList.GetLfgCategoryInfo,id)
    local name=type(info)=="table" and T:Text(info.name) or T:Text(T:Call(C_LFGList.GetCategoryInfo,id))
    return name~="" and name or "Category "..id
end
local function activities(cat)
    local list=T:Call(C_LFGList.GetAvailableActivities,cat)
    local set,ids={},{}
    for _,id in ipairs(type(list)=="table" and list or {}) do
        if T:Number(id) and not set[id] then
            local info=T:Call(C_LFGList.GetActivityInfoTable,id)
            if type(info)=="table" and T:Text(info.fullName)~="" and (not T:Number(info.categoryID) or info.categoryID==cat) then
                ids[#ids+1]=id; set[id]=info
            end
        end
    end
    return ids,set
end
local function stillValid(r)
    for _,id in ipairs(T:Call(C_LFGList.GetAvailableCategories) or {}) do
        if T:Number(id) and id==r.category and categoryName(id)==r.categoryName then
            local list,set=activities(id)
            if not r.activity then return list end
            if set[r.activity] and T:Text(set[r.activity].fullName)==r.name then return {r.activity} end
        end
    end
end
local function search(v,r)
    local s=v.finder
    if not s or s.pending or InCombatLockdown() then return "Wait for the current search." end
    local problem=usable()
    if problem then return problem end
    local ids=stillValid(r)
    if not ids then return "Activities have changed. Select again." end
    if #ids==0 then return "No activities available in this category." end
    local token={}
    s.pending=token; s.message=nil
    local ok,result=pcall(C_LFGList.Search,r.category,0,0,nil,false,nil,ids)
    if not ok or not H:Safe(result) or result==false then s.pending=nil; return "WoW could not start this search." end
    s.query=r; s.category=r.category
    v:Select("results")
    C_Timer.After(12,function()
        if v.finder==s and s.pending==token then
            s.pending=nil; s.message="Search timed out. Try again."; v:Refresh()
        end
    end)
end
local function categories(v)
    local out={}
    local function choose(r) v.finder.category=r.category; v:Select("activities") end
    local function all(r) return search(v,r) end
    for _,id in ipairs(T:Call(C_LFGList.GetAvailableCategories) or {}) do
        if T:Number(id) then
            local name=categoryName(id)
            out[#out+1]={key=id,name=name,category=id,categoryName=name,sub="Group Finder",icon=132328,
                desc="Browse activities to search for a specific group or list yourself. Search all to see everyone in this category.",
                action="Activities",run=choose,extra="Search all",second=all}
        end
    end
    return out
end
local function active()
    local entry=T:Call(C_LFGList.GetActiveEntryInfo)
    if type(entry)=="table" then return entry end
end
local function listActivity(v,r)
    local s=v.finder
    if not s or s.pendingListing then return end
    if not leader() or active() or T:Call(C_LFGList.HasActiveEntryInfo) then return "Your listing or party changed." end
    local problem=usable()
    if problem then return problem end
    local ids=stillValid(r)
    if not ids then return "Activity is no longer available." end
    local roles=T:Call(_G.C_LFGListRoles and _G.C_LFGListRoles.GetRoles)
    if type(roles)=="table" and not T:Call(_G.IsInGroup) and not (roles.tank or roles.healer or roles.dps) then
        return "Select your roles first."
    end
    -- WoW shares the creation fields with its own editor. Never publish hidden
    -- text or erase an unsaved native draft without an explicit confirmation.
    C_LFGList.ClearCreationTextFields()
    if not C_LFGList.CreateListing({activityIDs=ids}) then return "WoW declined the listing. Check roles and requirements." end
    if v.finder~=s then return end
    s.pendingListing=not active() or nil
    v:Select("listing")
    if s.pendingListing then C_Timer.After(10,function()
        if v.finder==s and s.pendingListing then s.pendingListing=nil; v:Refresh() end
    end) end
end
local function activityRows(v)
    local cat=v.finder.category
    local label=categoryName(cat)
    local ids,set=activities(cat)
    local out={}
    local function find(r) return search(v,r) end
    local canList=leader() and C_LFGList.CreateListing and C_LFGList.ClearCreationTextFields and C_LFGList.GetActiveEntryInfo
        and not active() and not v.finder.pendingListing
    for _,id in ipairs(ids) do
        local info=set[id]
        local sub=label
        if T:Number(info.maxNumPlayers) and info.maxNumPlayers>0 then sub=info.maxNumPlayers.." players" end
        local desc=label
        if T:Number(info.minLevel) and info.minLevel>0 then desc=desc.."\nMinimum level  "..info.minLevel end
        if T:Number(info.ilvlSuggestion) and info.ilvlSuggestion>0 then desc=desc.."\nSuggested item level  "..info.ilvlSuggestion end
        local r={key=id,name=info.fullName,category=cat,categoryName=label,activity=id,sub=sub,desc=desc,icon=136054,action="Find groups",run=find}
        if canList then
            r.action="List group"; r.extra="Find groups"; r.second=find
            r.confirm="Publish a public listing for "..r.name.."? This clears any unsaved text from the WoW listing editor."
            r.run=function() return listActivity(v,r) end
        end
        out[#out+1]=r
    end
    return out
end
local function activityNames(info)
    local names,ids={},{}
    local list=H:Safe(info.activityIDs) and info.activityIDs
    if type(list)~="table" then list={info.activityID} end
    for _,id in ipairs(list) do
        if T:Number(id) then
            local entry=T:Call(C_LFGList.GetActivityInfoTable,id)
            ids[#ids+1]=id
            names[#names+1]=type(entry)=="table" and T:Text(entry.fullName)~="" and entry.fullName or "Activity "..id
        end
    end
    return table.concat(names,", "),table.concat(ids,",")
end
local function listing(v)
    local info=active()
    if not info then return {} end
    local label,key=activityNames(info)
    local title,comment=T:Text(info.name),T:Text(info.comment)
    local r={key=key,name=title~="" and title or label,sub="Listed",icon=132328,
        desc=label.."\n\n"..comment,extra="Edit in WoW",second=function() return P:Native(v) end}
    if leader() and key~="" and C_LFGList.RemoveListing then
        r.action="Delist"; r.confirm="Remove the active listing for "..label.."?"
        r.run=function()
            local current=active()
            if not current or not leader() then return "Your listing or party changed." end
            local _,now=activityNames(current)
            if key~=now or title~=T:Text(current.name) or T:Text(current.comment)~=comment then
                return "Listing changed. Select again."
            end
            return C_LFGList.RemoveListing()
        end
    end
    return {r}
end
local function result(id)
    local info=T:Call(C_LFGList.GetSearchResultInfo,id)
    if type(info)~="table" or not H:Safe(info.isDelisted) or info.isDelisted or not H:Safe(info.hasSelf) or info.hasSelf
        or not H:Safe(info.censored) or info.censored then return end
    local label,activitiesKey=activityNames(info)
    local name=T:Text(info.leaderName)
    local title=T:Text(info.name)
    if name=="" and title=="" then return end
    local count=T:Number(info.numMembers) and info.numMembers or 0
    local guid=T:Text(info.partyGUID)
    return {key=id,leader=name,guid=guid,name=name~="" and name or title,sub=count.."   ·   "..label,icon=132328,
        desc=label.."\n\n"..title.."\n"..T:Text(info.comment),count=count,activities=activitiesKey}
end
local function current(r)
    local live=result(r.key)
    if live and live.leader==r.leader and r.leader~="" and live.guid==r.guid and live.activities==r.activities then return live end
end
local function whisper(r)
    if not current(r) then return "Group changed. Search again." end
    return (ChatFrameUtil and ChatFrameUtil.SendTell or _G.ChatFrame_SendTell)(r.leader)
end
local function inviteAllowed()
    return leader() or T:Call(_G.UnitIsGroupAssistant,"player")
end
local function results(v)
    local s=v.finder
    if s.pending or s.message then return {} end
    local _,ids=T:Call(C_LFGList.GetFilteredSearchResults or C_LFGList.GetSearchResults)
    local out={}
    for _,id in ipairs(type(ids)=="table" and ids or {}) do
        local r=T:Number(id) and result(id)
        if r then
            if r.leader~="" then
                if ChatFrameUtil and ChatFrameUtil.SendTell or _G.ChatFrame_SendTell then r.extra="Whisper"; r.second=whisper end
                if r.count==1 and inviteAllowed() and (C_PartyInfo and C_PartyInfo.InviteUnit or _G.InviteUnit) then
                    r.action="Invite"; r.confirm="Invite "..r.leader.." to your group?"
                    r.run=function()
                        local row=current(r)
                        if not row or row.count~=1 or not inviteAllowed() then return "Group changed. Search again." end
                        return (C_PartyInfo and C_PartyInfo.InviteUnit or _G.InviteUnit)(r.leader)
                    end
                elseif r.extra then r.action="Whisper"; r.run=whisper; r.extra=nil; r.second=nil end
            end
            out[#out+1]=r
        end
    end
    return out
end
local function roles()
    local state=T:Call(_G.C_LFGListRoles.GetRoles) or T:Call(_G.C_LFGListRoles.GetSavedRoles)
    local out={}
    if type(state)~="table" then return out end
    local function toggle(r)
        local live=T:Call(_G.C_LFGListRoles.GetRoles) or T:Call(_G.C_LFGListRoles.GetSavedRoles)
        if not live or live[r.key]~=r.on or T:Call(_G.IsInGroup) then return "Your roles or party changed." end
        local nextRoles={tank=live.tank,healer=live.healer,dps=live.dps}
        nextRoles[r.key]=not r.on
        if not (nextRoles.tank or nextRoles.healer or nextRoles.dps) then return "Keep at least one role selected." end
        return _G.C_LFGListRoles.SetRoles(nextRoles,true)
    end
    for _,option in ipairs({{"tank","Tank",132341},{"healer","Healer",135940},{"dps","Damage",132147}}) do
        local on=state[option[1]]
        out[#out+1]={key=option[1],name=option[2],on=on,icon=option[3],sub=on and "Selected" or "Off",
            action=on and "Deselect" or "Select",run=toggle,disabled=T:Call(_G.IsInGroup)==true,
            desc="Choose the roles you can play when listed solo. WoW checks your class restrictions."}
    end
    return out
end
local builders={categories=categories,activities=activityRows,results=results,listing=listing,roles=roles}
local function render(v,host,page)
    local s=v.finder
    local empty="No activities currently available."
    if page.key=="results" then
        empty=s.pending and "Searching…" or s.message or "No groups found. Choose an activity or refresh."
        if s.query then v.subtitle:SetText(s.query.name) end
    elseif page.key=="listing" then
        empty=s.pendingListing and "Waiting for listing…" or s.listingMessage or "No listing. Choose an activity to list your group."
    elseif page.key=="activities" then v.subtitle:SetText(categoryName(s.category)) end
    local c=P:Catalog(v,host,page,{rows=builders[page.key],filters={{"All"}},empty=usable() or empty})
    if not c.refresh then
        c.refresh=P:Button(host,"Refresh",386,12,132,function()
            local currentSearch=v.finder
            if not currentSearch or not v:IsShown() or InCombatLockdown() then return end
            if v.page.key=="results" and currentSearch.query then
                local message=search(v,currentSearch.query)
                if message then v.subtitle:SetText(message) end
            else
                if v.page.key=="categories" or v.page.key=="activities" then T:Call(C_LFGList.RequestAvailableActivities) end
                v:Refresh()
            end
        end)
    end
    c.filterButton:Hide(); c.refresh:SetEnabled(page.key~="results" or not s.pending)
end
P:Register("Groups",{
    title="Group Finder",icon="Groups",available=available,pages=pages,custom=render,
    events={"LFG_LIST_ACTIVE_ENTRY_UPDATE","LFG_LIST_AVAILABILITY_UPDATE","LFG_LIST_SEARCH_RESULTS_RECEIVED",
        "LFG_LIST_SEARCH_RESULT_UPDATED","LFG_LIST_SEARCH_FAILED","LFG_LIST_ENTRY_CREATION_FAILED","LFG_LIST_ROLE_UPDATE","GROUP_ROSTER_UPDATE"},
    onOpen=function(v) v.finder={}; T:Call(C_LFGList.RequestAvailableActivities) end,
    event=function(v,event)
        local s=v.finder
        if not s then return false end
        if event=="LFG_LIST_SEARCH_RESULTS_RECEIVED" or event=="LFG_LIST_SEARCH_FAILED" then
            s.pending=nil; s.message=event=="LFG_LIST_SEARCH_FAILED" and "Search failed. Try refreshing." or nil
        elseif event=="LFG_LIST_SEARCH_RESULT_UPDATED" and v.page.key~="results" then return false
        elseif event=="LFG_LIST_ACTIVE_ENTRY_UPDATE" or event=="LFG_LIST_ENTRY_CREATION_FAILED" then
            s.pendingListing=nil; s.listingMessage=event=="LFG_LIST_ENTRY_CREATION_FAILED" and "Listing failed. Check roles and requirements." or nil
        end
    end,
    leave=function(v) P:ClearCatalog(v); v.finder=nil end,
})
