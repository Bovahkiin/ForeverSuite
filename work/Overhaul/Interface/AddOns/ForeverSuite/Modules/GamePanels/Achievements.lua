local _,FS=...
local P,T=FS.GamePanels,FS.Tools
local function available()
    return type(GetCategoryList)=="function" and type(GetCategoryNumAchievements)=="function" and type(GetAchievementInfo)=="function"
end
local function tracking()
    return _G.C_ContentTracking and _G.C_ContentTracking.GetTrackedIDs and Enum and Enum.ContentTrackingType and Enum.ContentTrackingType.Achievement
end
local function ids(recent)
    local mode=tracking()
    if not recent and mode then return T:Call(_G.C_ContentTracking.GetTrackedIDs,mode) or {} end
    local list={T:Call(recent and _G.GetLatestCompletedAchievements or _G.GetTrackedAchievements)}
    return type(list[1])=="table" and list[1] or list
end
local function tracked()
    local set={}
    for _,id in ipairs(ids(false)) do if T:Number(id) then set[id]=true end end
    return set
end
local function legacyCurrency()
    return Constants and Constants.LegacyConsts and Constants.LegacyConsts.LEGACY_POINTS_TRAIT_CURRENCY_ID
end
local function completed(done,earned)
    -- Legacy challenges must be earned on this character even for account-wide awards.
    return done and (not legacyCurrency() or earned~=false)
end
local function pages()
    local entries={{key="categories",title="Categories"},{key="browse",title="Achievements",icon="Reputation"}}
    if _G.GetLatestCompletedAchievements then entries[#entries+1]={key="recent",title="Recent",icon="Cooldowns"} end
    if tracking() or _G.GetTrackedAchievements then entries[#entries+1]={key="tracked",title="Tracked",icon="Star"} end
    return entries
end
local function label(id)
    local name,parent=T:Call(_G.GetCategoryInfo,id)
    local group=T:Number(parent) and parent>0 and T:Text(T:Call(_G.GetCategoryInfo,parent)) or ""
    if T:Text(name)=="" then name="Category "..id end
    return name,group
end
local function categories(v)
    local out={}
    for _,id in ipairs(T:Call(GetCategoryList) or {}) do
        if T:Number(id) then
            local total,done=T:Call(GetCategoryNumAchievements,id)
            if T:Number(total) and total>0 then
                local name,parent=label(id)
                local progress=(T:Number(done) and done or 0).." / "..total.." completed"
                out[#out+1]={key=id,name=name,sub=parent~="" and parent or progress,icon=236681,
                    desc=(parent~="" and parent.."\n\n" or "")..progress,action="Browse",run=function(r)
                        local n=T:Call(GetCategoryNumAchievements,r.key)
                        if not T:Number(n) or n<=0 then return "Category changed. Select another category." end
                        v.achievementCategory=r.key; v:Select("browse")
                    end}
            end
        end
    end
    return out
end
local function criteria(r)
    local lines={r.desc}
    local total=T:Call(_G.GetAchievementNumCriteria,r.key)
    if T:Number(total) then
        for i=1,total do
            local name,_,done,qty,required,_,_,_,progress=T:Call(_G.GetAchievementCriteriaInfo,r.key,i)
            if T:Text(name)~="" or T:Text(progress)~="" then
                local labelText=T:Text(name)
                if T:Text(progress)~="" and progress~=name then labelText=labelText.."  "..progress
                elseif T:Number(required) and required>1 and T:Number(qty) then labelText=labelText.."  "..qty.." / "..required end
                lines[#lines+1]=(done and "[+] " or "[ ] ")..labelText
            end
        end
    end
    return table.concat(lines,"\n\n")
end
local function track(r)
    local id,name,_,done,_,_,_,_,_,_,_,_,earned=T:Call(GetAchievementInfo,r.key)
    if id~=r.key or name~=r.name or tracked()[id]~=r.tracked or completed(done,earned) and not r.tracked then
        return "Achievement changed. Select it again."
    end
    local mode=tracking()
    if mode then
        if r.tracked then _G.C_ContentTracking.StopTracking(mode,id,Enum.ContentTrackingStopType.Manual)
        elseif _G.C_ContentTracking.StartTracking(mode,id)~=nil then return "Unable to track this achievement." end
    else return (r.tracked and _G.RemoveTrackedAchievement or _G.AddTrackedAchievement)(id) end
end
local function link(r)
    local value=T:Text(T:Call(_G.GetAchievementLink,r.key))
    if value=="" or value~=r.link then return "Achievement link changed." end
    if not (ChatFrameUtil and ChatFrameUtil.InsertLink or _G.ChatEdit_InsertLink)(value) then
        return "Open chat before inserting a link."
    end
end
local function rows(v,page)
    if page.key=="categories" then return categories(v) end
    local out,watch={},tracked()
    local mode=tracking()
    local currency=legacyCurrency()
    local function add(id,name,points,accountComplete,m,d,y,desc,_,icon,reward,_,earned)
        if not T:Number(id) or T:Text(name)=="" then return end
        local complete=completed(accountComplete,earned)
        if currency then
            local value=T:Call(C_Traits and C_Traits.GetTraitCurrencyForAchievement,currency,id)
            if T:Number(value) then points=value end
        end
        local state=complete and "Completed" or watch[id] and "Tracked" or "In progress"
        local text=T:Text(desc)
        if complete and T:Number(m) and T:Number(d) and T:Number(y) then
            text=text..("\n\nEarned %04d-%02d-%02d"):format(y<100 and y+2000 or y,m,d)
        end
        if accountComplete and earned==false then text=text.."\nEarned on another character." end
        if T:Text(reward)~="" then text=text.."\n\nReward\n"..reward end
        local row={key=id,name=name,icon=icon,complete=not not complete,tracked=watch[id],desc=text,details=criteria,
            sub=state..(T:Number(points) and "   ·   "..points.." points" or "")}
        local canTrack,canStop
        if mode then
            canTrack=_G.C_ContentTracking.StartTracking
            canStop=_G.C_ContentTracking.StopTracking and Enum.ContentTrackingStopType and Enum.ContentTrackingStopType.Manual
        elseif _G.GetTrackedAchievements then canTrack=_G.AddTrackedAchievement; canStop=_G.RemoveTrackedAchievement end
        if row.tracked and canStop or not row.tracked and not complete and canTrack then
            row.action=row.tracked and "Stop tracking" or "Track"; row.run=track
        end
        local value=T:Text(T:Call(_G.GetAchievementLink,id))
        if value~="" then
            row.link=value
            if ChatFrameUtil and ChatFrameUtil.InsertLink or _G.ChatEdit_InsertLink then
                row.extra="Link in chat"; row.second=link
            end
        end
        out[#out+1]=row
    end
    if page.key=="browse" then
        local category=v.achievementCategory
        if not category then
            local first=categories(v)[1]
            category=first and first.key; v.achievementCategory=category
        end
        if category then
            local count=T:Call(GetCategoryNumAchievements,category)
            v.subtitle:SetText((label(category)))
            for i=1,T:Number(count) and count or 0 do add(T:Call(GetAchievementInfo,category,i)) end
        end
    else
        for _,id in ipairs(ids(page.key=="recent")) do
            if T:Number(id) then add(T:Call(GetAchievementInfo,id)) end
        end
    end
    if v.targetAchievement then
        v.catalog.key=v.targetAchievement
        v.targetAchievement=nil
    end
    return out
end
local function render(v,host,page)
    local filters={{"All"}}
    if page.key=="browse" then
        filters[2]={"In progress",function(r) return not r.complete end}
        filters[3]={"Completed",function(r) return r.complete end}
    end
    local c=P:Catalog(v,host,page,{rows=rows,filters=filters,empty=page.key=="tracked" and "No tracked achievements." or "No achievements available."})
    c.filterButton:SetEnabled(#filters>1)
    local points=T:Call(_G.GetTotalAchievementPoints)
    if T:Number(points) and not legacyCurrency() then v.badge:SetText(points.." points") end
end
P:Register("Achievements",{
    title="Achievements",icon="Achievements",available=available,pages=pages,custom=render,
    route=function(v,key)
        if not T:Number(key) then return key end
        local cat=T:Call(_G.GetAchievementCategory,key)
        if T:Number(cat) then
            v.achievementCategory=cat; v.targetAchievement=key
            if v.catalog then v.catalog.tab=nil end
            return "browse"
        end
    end,
    events={"ACHIEVEMENT_EARNED","CRITERIA_UPDATE","TRACKED_ACHIEVEMENT_LIST_CHANGED","TRACKED_ACHIEVEMENT_UPDATE","CONTENT_TRACKING_UPDATE"},
    leave=function(v) P:ClearCatalog(v); v.achievementCategory=nil; v.targetAchievement=nil end,
})
