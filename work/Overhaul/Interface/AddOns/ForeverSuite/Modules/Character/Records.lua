local _,FS=...
local C,H,T=FS.modules.Character,FS.HUD,FS.Tools
local function number(v)
    if T:Number(v) then return v end
end
local function flag(v)
    return H:Safe(v) and (v==true or v==1)
end
local function texture(v)
    if T:Number(v) and v>0 or T:Text(v)~="" then return v end
end
local function add(lines,s)
    if T:Text(s)~="" then lines[#lines+1]=s end
end
local function progress(row,n,maximum)
    if not T:Number(n) or not T:Number(maximum) or maximum<=0 then return end
    row.progress=math.min(1,math.max(0,n/maximum))
    row.progressText=string.format("%.0f / %.0f",n,maximum)
end

-- Skills in Forever use a flat, mutable list. The legacy API exposes the
-- inverse state (isExpanded) and has no stable numeric skill identifier.
local function skillAPI()
    local api=_G.C_SkillInfo
    if api and api.GetNumSkillLines and api.GetSkillLineInfo then return api end
    return _G
end
local function skillAt(api,index)
    local d
    if api==_G then
        local name,header,expanded,rank,temp,modifier,maxRank,_,_,_,_,_,description=T:Call(api.GetSkillLineInfo,index)
        d={name=name,isHeader=flag(header),isCollapsed=not flag(expanded),rank=rank,tempPoints=temp,
            modifier=modifier,maxRank=maxRank,description=description}
    else
        d=T:Call(api.GetSkillLineInfo,index)
    end
    if type(d)~="table" or T:Text(d.name)=="" or not H:Safe(d.skillID) or not H:Safe(d.isHeader)
        or not H:Safe(d.isCollapsed) or not H:Safe(d.parentSkillLineID) or not H:Safe(d.skillLineCategoryID) then return end
    if (number(d.parentSkillLineID) or 0)~=0 or (flag(d.isHeader) and d.skillID or d.skillLineCategoryID)==7 then return end
    return d
end

local melee={[43]=true,[44]=true,[54]=true,[55]=true,[136]=true,[160]=true,[172]=true,
    [173]=true,[229]=true,[162]=true,[3014]=true}
local ranged={[45]=true,[46]=true,[176]=true,[226]=true,[228]=true}
local function weaponDetails(lines,id,skill)
    if not (FS.client and FS.client.isForever) or not (melee[id] or ranged[id]) then return end
    local level=number(T:Call(_G.UnitLevel,"player"))
    if not level or level<1 then return end
    -- Forever compares weapon skill with five defense points per enemy level.
    add(lines,string.format("\nHit and critical strike adjustments\nSame level  %+.2f%%\nLevel 63 raid boss  %+.2f%%",
        (skill-5*level)*.04,(skill-315)*.04))
    if melee[id] then
        local chance=number(T:Call(_G.GetGlancingBlowChance,skill,315))
        local penalty=number(T:Call(_G.GetGlancingBlowPenalty,skill,315))
        if chance then add(lines,string.format("Glancing chance  %.0f%%",100*chance)) end
        if penalty then add(lines,string.format("Glancing penalty  %.0f%%",100*penalty)) end
    end
end

local function skillRow(d,key,group)
    local rank,maximum=number(d.rank),number(d.maxRank)
    local row={key=key,title=d.name,subtitle=group,value=""}
    local lines={}
    add(lines,d.description)
    if rank and maximum and maximum>1 then
        progress(row,rank,maximum)
        row.value=row.progressText
        local modifier,temp=number(d.modifier) or 0,number(d.tempPoints) or 0
        if d.skillID==95 then
            local _,bonus=T:Call(_G.UnitDefenseSkill,"player")
            modifier=number(bonus) or modifier
        end
        if modifier~=0 then add(lines,string.format("Skill bonus  %+.0f",modifier)) end
        if temp~=0 then add(lines,string.format("Temporary bonus  %+.0f",temp)) end
        if modifier~=0 or temp~=0 then add(lines,"Effective skill  "..(rank+modifier+temp)) end
        weaponDetails(lines,d.skillID,rank+modifier)
    elseif rank and rank>0 then
        row.value="Learned"
    end
    row.description=table.concat(lines,"\n")
    return row
end

local pinnedSkill
local function skillAction(row,d,index)
    local id,title,header,closed=number(d.skillID),d.name,flag(d.isHeader),flag(d.isCollapsed)
    local key=row.key
    local label
    if header then
        local api=skillAPI()
        if type(api[closed and "ExpandSkillHeader" or "CollapseSkillHeader"])~="function" then return end
        label=closed and "Expand" or "Collapse"
    else
        label=pinnedSkill==key and "Unpin skill" or "Pin skill"
    end
    row.actions={{label=label,run=function()
        local api=skillAPI()
        local live=skillAt(api,index)
        if not live or number(live.skillID)~=id or live.name~=title or flag(live.isHeader)~=header
            or header and flag(live.isCollapsed)~=closed then
            return "The skill list changed. Select the entry again."
        end
        if not header then
            if pinnedSkill==key then pinnedSkill=nil else pinnedSkill=key end
            return
        end
        if InCombatLockdown() then return "Leave combat to change this setting." end
        local fn=api[closed and "ExpandSkillHeader" or "CollapseSkillHeader"]
        local ok,result=pcall(fn,index)
        if not ok or not H:Safe(result) or result==false then return "This skill group cannot be changed." end
    end}}
end

function C:SkillRows()
    local rows,seen,api={},{},skillAPI()
    local count=number(T:Call(api.GetNumSkillLines)) or 0
    local group="Skills"
    for index=1,math.min(count,1000) do
        local d=skillAt(api,index)
        if d then
            local header=flag(d.isHeader)
            local id=number(d.skillID)
            local key=(header and "skills:" or "skill:")..(id and id>0 and id or (header and "" or group.."/")..d.name)
            seen[key]=(seen[key] or 0)+1
            if seen[key]>1 then key=key..":"..seen[key] end
            local row
            if header then
                group=d.name
                row={key=key,title=group,header=true,value=flag(d.isCollapsed) and "Collapsed" or "Expanded",
                    subtitle="Skill group",description=T:Text(d.description)}
            else
                row=skillRow(d,key,group)
            end
            skillAction(row,d,index)
            if pinnedSkill==key then
                row.subtitle="Pinned · "..group
                table.insert(rows,1,row)
            else
                rows[#rows+1]=row
            end
        end
    end
    if count==0 and FS.Extensions then
        local observed=T:Call(FS.Extensions.ObservedProfessions,FS.Extensions)
        if type(observed)=="table" then
            for _,p in ipairs(observed) do
                rows[#rows+1]=skillRow({name=p.name,rank=p.skill,maxRank=p.maximum},"profession:"..p.name,"Professions")
            end
        end
    end
    return rows
end

-- Forever stores seasonal PvP rank as major faction 2800. Its level progress
-- resets each rank, while the weekly limit is measured in total points.
local RANK_FACTION=2800
local function rankName(rank)
    if rank==0 then return T:Text(_G.PVP_RANK_0_NAME)~="" and _G.PVP_RANK_0_NAME or "Unranked" end
    local first=_G.Enum and _G.Enum.PvPRanks and number(_G.Enum.PvPRanks.Rank_1)
    local side=T:Call(_G.UnitFactionGroup,"player")
    if first and (side=="Alliance" or side=="Horde") then
        local key="PVP_RANK_"..(first+rank-1).."_"..(side=="Alliance" and 1 or 0)
        local title=T:Text(T:Call(_G.GetText,key,T:Call(_G.UnitSex,"player")))
        if title~="" and title~=key then return title end
    end
    return "Rank "..rank
end

local function nextRewards(rows,api,rank,maximum)
    if not maximum or maximum>100 or not api.GetRenownRewardsForLevel then return end
    for target=rank+1,maximum do
        local rewards=T:Call(api.GetRenownRewardsForLevel,RANK_FACTION,target)
        if type(rewards)=="table" and #rewards>0 then
            local lines,icon={}
            for _,reward in ipairs(rewards) do
                if H:Safe(reward) and type(reward)=="table" then
                    add(lines,reward.description)
                    icon=icon or texture(reward.icon)
                end
            end
            if #lines>0 then
                local faction=T:Call(_G.UnitFactionGroup,"player")
                if faction=="Horde" then add(lines,_G.PVP_RANK_REWARDS_VENDOR_HORDE)
                elseif faction=="Alliance" then add(lines,_G.PVP_RANK_REWARDS_VENDOR_ALLIANCE) end
                rows[#rows+1]={key="pvp:rewards",title="Next rewards",value="Rank "..target,subtitle=rankName(target),
                    description=table.concat(lines,"\n\n"),icon=icon}
                return
            end
        end
    end
end

local function seasonalRank(rows)
    local api=_G.C_MajorFactions
    if not (FS.client and FS.client.isForever and api) then return end
    local d=T:Call(api.GetMajorFactionProgressionInfo,RANK_FACTION)
    if type(d)~="table" then return end
    local rank,points,maximum=number(d.renownLevel),number(d.renownReputationEarned),number(d.maxLevel)
    if not rank or rank<0 then return end
    local season=number(T:Call(_G.GetCurrentArenaSeason))
    local seasonName=season and season>0 and "Season "..season or "PvP season"
    local row={key="pvp:rank",title=rankName(rank),value="Rank "..rank,subtitle=seasonName}
    local lines={}
    if maximum and rank>=maximum then
        add(lines,"Maximum rank reached")
        progress(row,rank,maximum)
    else
        progress(row,points,d.renownLevelThreshold)
        add(lines,"Next rank  "..rankName(rank+1))
    end
    local seconds=number(T:Call(_G.C_SeasonInfo and _G.C_SeasonInfo.GetTimeUntilCurrentPVPSeasonEnd))
    if seconds and seconds>0 then
        add(lines,string.format("Season remaining  %dd %dh %dm",math.floor(seconds/86400),math.floor(seconds/3600)%24,
            math.floor(seconds/60)%60))
    end
    row.description=table.concat(lines,"\n")
    rows[#rows+1]=row
    local function total(level)
        if T:Number(level) and level>=0 then return number(T:Call(api.GetTotalReputationForRenownLevel,RANK_FACTION,level)) end
    end
    local base,cap,previous=total(rank),total(d.currentWeekProgressiveMaxLevel),total(d.previousWeekProgressiveMaxLevel)
    local limit=total(maximum)
    if base and points then
        local earned=base+points
        local cumulative={key="pvp:points",title="Rank points",value=tostring(earned),subtitle=seasonName}
        local details={}
        if cap and cap>0 then
            add(details,"Weekly cap  "..cap.." points")
            if previous and cap>previous then add(details,"Increase this week  +"..(cap-previous)) end
            progress(cumulative,earned,cap)
        end
        if limit and limit>0 then
            add(details,"Rank "..maximum.." requires "..limit.." points this season.")
            if not cumulative.progress then progress(cumulative,earned,limit) end
        end
        cumulative.description=table.concat(details,"\n")
        rows[#rows+1]=cumulative
    end
    nextRewards(rows,api,rank,maximum)
end

local function legacyRank(rows)
    local rank=number(T:Call(_G.UnitPVPRank,"player"))
    if not rank then return end
    local title,level=T:Call(_G.GetPVPRankInfo,rank,"player")
    local row={key="pvp:rank",title=T:Text(title)~="" and title or "PvP rank",value=tostring(number(level) or rank),
        subtitle="Honor rank"}
    local fraction=number(T:Call(_G.GetPVPRankProgress))
    if fraction and fraction>=0 and fraction<=1 then
        row.progress=fraction
        row.progressText=string.format("%.1f%%",fraction*100)
    end
    rows[#rows+1]=row
end

function C:PvPRows()
    local rows={}
    seasonalRank(rows)
    if #rows==0 then legacyRank(rows) end
    local honor=number(T:Call(_G.UnitHonor,"player"))
    local level=number(T:Call(_G.UnitHonorLevel,"player"))
    if honor or level then
        local row={key="pvp:honor",title="Honor",value=level and "Level "..level or tostring(honor),
            subtitle=honor and honor.." honor points" or "Honor level"}
        progress(row,honor,T:Call(_G.UnitHonorMax,"player"))
        rows[#rows+1]=row
    end
    local function kills(id,title,count)
        if T:Number(count) and count>=0 then
            local row={key="pvp:"..id,title=title,subtitle="Honorable kills",value=tostring(count)}
            rows[#rows+1]=row
            return row
        end
    end
    kills("session","This session",T:Call(_G.GetPVPSessionStats))
    kills("week","This week",T:Call(_G.GetPVPThisWeekStats))
    local count,second,third=T:Call(_G.GetPVPLifetimeStats)
    local life=kills("lifetime","Lifetime",count)
    local highest=number(third) or number(second)
    if life and highest and highest>0 then
        local title=T:Text(T:Call(_G.GetPVPRankInfo,highest,"player"))
        if title~="" then life.description="Highest rank  "..title end
    end
    return rows
end

-- Blizzard's category list is sparse, and child categories can precede
-- their parents. Keep the client's order within each level of the tree.
local collapsed={}
local function statisticTree(source)
    local order,nodes,roots={},{},{}
    for index,id in pairs(source) do
        if T:Number(index) and T:Number(id) and id>=0 then order[#order+1]=index end
    end
    table.sort(order)
    for _,index in ipairs(order) do
        local id=source[index]
        if not nodes[id] then
            local name,parent=T:Call(_G.GetCategoryInfo,id)
            if T:Text(name)~="" then
                nodes[id]={id=id,name=name,parent=number(parent),children={}}
            end
        end
    end
    for _,index in ipairs(order) do
        local node=nodes[source[index]]
        if node and not node.added then
            local parent=nodes[node.parent]
            local list=parent and parent.children or roots
            list[#list+1]=node
            node.added=true
        end
    end
    return roots
end

local function statistics(rows,id,path)
    local count=number(T:Call(_G.GetCategoryNumAchievements,id)) or 0
    local seen={}
    for i=1,math.min(count,5000) do
        local quantity,skip,stat=T:Call(_G.GetStatistic,id,i)
        if not flag(skip) and T:Number(stat) and stat>0 and not seen[stat] then
            local _,name,_,_,_,_,_,description,_,icon=T:Call(_G.GetAchievementInfo,stat)
            if T:Text(name)~="" then
                local value=number(quantity) or T:Text(quantity)
                if value=="" or value==0 or value=="0" then value="--" end
                rows[#rows+1]={key="stat:"..id..":"..stat,title=name,subtitle=path,value=tostring(value),
                    description=T:Text(description),icon=texture(icon)}
                seen[stat]=true
            end
        end
    end
end

local function category(rows,node,parent)
    local id,title=node.id,node.name
    local path=parent and parent.." / "..title or title
    local closed=collapsed[id]
    local row={key="category:"..id,title=title,header=true,value=closed and "Collapsed" or "Expanded",
        subtitle=parent or "Statistics",description=path}
    row.actions={{label=closed and "Expand" or "Collapse",run=function()
        if collapsed[id]~=closed or T:Call(_G.GetCategoryInfo,id)~=title then
            return "The categories changed. Select the entry again."
        end
        collapsed[id]=not closed
    end}}
    rows[#rows+1]=row
    if closed then return end
    statistics(rows,id,path)
    for _,child in ipairs(node.children) do category(rows,child,path) end
end

function C:StatisticRows()
    local rows={}
    local source=T:Call(_G.GetStatisticsCategoryList)
    if type(source)=="table" then
        for _,root in ipairs(statisticTree(source)) do category(rows,root) end
    end
    return rows
end
