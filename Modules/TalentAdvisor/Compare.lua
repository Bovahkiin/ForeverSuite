local _,FS=...
local A,H,T=FS.modules.TalentAdvisor,FS.HUD,FS.Tools

-- Explain only relationships in this allocation. Guide point order can be
-- generated from a final allocation, so it isn't a quotation from the guide.
function A:TalentReason(plan,id,ranks,rank)
    local c=self:Catalog()
    local node=c and c.nodes[id]
    if not node or not ranks or not ranks[id] or ranks[id]<=0 then return "" end
    rank=rank or ranks[id]
    local first,spent,earned,before,nextGate=0,0,0
    for i,point in ipairs(plan.order) do
        local n=c.nodes[point]
        if n and n.group==node.group then
            if point==id then
                earned=earned+1
                if earned==rank then first=i;before=spent end
            end
            if before and n.gate>before and not nextGate then nextGate=n end
            spent=spent+1
        end
    end
    local why={("Point %d in this plan takes %s to rank %d/%d."):format(first,node.name,rank,node.max)}
    if type(plan.optional)=="table" and plan.optional[id] then why[#why+1]="Marked flexible in this build." end
    local unlocks={}
    for _,other in pairs(c.nodes) do
        if other.pre==id and (ranks[other.id] or 0)>0 and other.preRank<=ranks[id] then
            unlocks[#unlocks+1]=other.name.." (requires rank "..other.preRank..")"
        end
    end
    if #unlocks>0 then
        table.sort(unlocks)
        why[#why+1]="The plan needs this talent for "..table.concat(unlocks,", ").."."
    elseif nextGate then
        why[#why+1]="Counts toward the "..nextGate.gate.." points in "..c.groups[node.group].." needed for "..nextGate.name.."."
    elseif node.pre~=0 then
        why[#why+1]="Requires "..c.nodes[node.pre].name.." at rank "..node.preRank.."."
    elseif node.gate>0 then
        why[#why+1]="Available after "..node.gate.." points in "..c.groups[node.group].."."
    else
        why[#why+1]="Part of the "..spent.."-point investment in "..c.groups[node.group].."."
    end
    return table.concat(why," ")
end

local function effect(node,rank)
    return T:Text(T:Call(C_Spell and C_Spell.GetSpellDescription,node.spells[rank] or node.spells[1]))
end
local function explain(title,lines)
    FS.Extensions:TextDialog(title,table.concat(lines,"\n"),true,nil,nil,function() A:ShowWindow() end,nil,"TalentAdvisor")
end
function A:ExplainNext(plan,id,ranks)
    local node=self:Catalog().nodes[id]
    local rank=(self.current[id] or 0)+1
    explain(node.name,{plan.name, self:TalentReason(plan,id,ranks,rank),effect(node,rank),T:Text(plan.orderKind)})
end

-- The two columns refer to plans by key. Never call Select, which would
-- replace the draft and could change the linked Gear Advisor scale.
local function choices(self,c)
    local selected=self:Selected()
    local list,lookup={},{}
    local function add(key,label,plan)
        local entry={key=key,label=label,plan=plan}
        list[#list+1]=entry
        lookup[key]=entry
    end
    if selected and selected.class==c.class then
        add("active",(self.draft and "Draft" or "Selected").." | "..T:Text(selected.name),selected)
    end
    local builds=self:Builds()
    table.sort(builds,function(a,b)
        local left,right=T:Text(a.name),T:Text(b.name)
        if left==right then return T:Text(a.id)<T:Text(b.id) end
        return left<right
    end)
    for _,b in ipairs(builds) do
        if b~=selected and T:Text(b.id)~="" and T:Text(b.name)~="" then
            local source=b.origin=="guide" and "Guide" or b.origin=="community" and "Community" or "Personal"
            add("build:"..b.id,source.." | "..T:Text(b.name),b)
        end
    end
    if self.currentReady then add("live","Learned talents") end
    return list,lookup
end

local function prepare(self,c,side)
    local ranks,reason
    if side.plan then ranks,reason=self:ValidatePlan(side.plan) else ranks=self.current end
    if not ranks then return nil,reason end
    local groups={0,0,0}
    for id,n in pairs(c.nodes) do groups[n.group]=groups[n.group]+(ranks[id] or 0) end
    side.ranks=ranks
    side.summary=table.concat(groups," / ")
    if side.plan then side.summary=side.summary.."  |  "..T:Text(side.plan.goal).."  |  "..T:Text(side.plan.scale) end
    return side
end

local function detail(sides,node)
    local lines={}
    for _,side in ipairs(sides) do
        local rank=side.ranks[node.id] or 0
        lines[#lines+1]=side.label.." | "..rank.."/"..node.max
        if rank>0 then
            if side.plan then lines[#lines+1]=A:TalentReason(side.plan,node.id,side.ranks) end
            lines[#lines+1]=effect(node,rank)
        end
        lines[#lines+1]=""
    end
    explain(node.name,lines)
end
local function sortNodes(a,b)
    if a.group~=b.group then return a.group<b.group end
    if a.row~=b.row then return a.row<b.row end
    if a.column~=b.column then return a.column<b.column end
    return a.id<b.id
end
local function pick(which)
    A.picking=which
    A.page=1
    A.message=nil
    A:RenderAdvisor()
end

function A:ComparePlans(f,c,rows,action)
    local list,lookup=choices(self,c)
    local keys=self.compareKeys or {}
    self.compareKeys=keys
    if self.picking then
        local which=self.picking
        f.note:SetText("Choose build "..(which==1 and "A" or "B")..". Your active build and draft stay unchanged.")
        for _,entry in ipairs(list) do
            local key=entry.key
            if key~=keys[3-which] then
                rows[#rows+1]={text=entry.label,run=function()
                    local valid,why=prepare(A,c,entry)
                    if not valid then A.message=why; A:RenderAdvisor(); return end
                    keys[which]=key
                    pick(nil)
                end}
            end
        end
        action("Cancel",function() A.picking=nil;A.page=1;A.message=nil end)
        return
    end
    local sides={}
    for i=1,2 do
        local entry=lookup[keys[i]]
        if entry then
            local side,why=prepare(self,c,entry)
            if side then sides[i]=side
            else self.message=why;keys[i]=nil end
        elseif keys[i] then
            keys[i]=nil
            self.message="A comparison build became unavailable. Check the column headings."
        end
    end
    for i=1,2 do
        if not sides[i] then
            for _,entry in ipairs(list) do
                if entry.key~=keys[3-i] and prepare(self,c,entry) then
                    sides[i]=entry;keys[i]=entry.key;break
                end
            end
        end
    end
    if not sides[1] or not sides[2] then
        f.note:SetText("Two readable builds are needed for comparison.")
        return
    end
    self.comparing=sides
    local changed=0
    for id,node in pairs(c.nodes) do
        local a,b=sides[1].ranks[id] or 0,sides[2].ranks[id] or 0
        if a~=b then changed=changed+1 end
        if a~=b or self.showShared and a>0 then rows[#rows+1]=node end
    end
    table.sort(rows,sortNodes)
    f.note:SetText(table.concat(c.groups," / ").."    |    "..changed.." rank differences. Click a heading to choose a build.")
    f.detail:SetText(changed==0 and "Identical talent ranks. Point order and gear settings may differ." or
        "Click either rank to see the talent effect, prerequisites and role in each plan.")
    action(self.showShared and "Differences only" or "Include shared talents",function() A.showShared=not A.showShared; A.page=1 end)
    action("Swap builds",function() keys[1],keys[2]=keys[2],keys[1] end)
    action("Refresh learned talents",function() A.dirty=true;A.message=nil end)
end

function A:DrawComparison(f,rows)
    if not f.columns then
        f.columns={}
        for i=1,2 do
            local col={}
            f.columns[i]=col
            col.header=H:Button(f,"",0,0,460,function() pick(i) end)
            for j=1,6 do
                local b=H:Button(f,"",0,0,460,function()
                    if A.comparing and col[j].node then detail(A.comparing,col[j].node) end
                end)
                b.fsLabel:SetJustifyH("LEFT")
                col[j]=b
            end
        end
    end
    for i,col in ipairs(f.columns) do
        local side=self.comparing[i]
        col.header:SetText((i==1 and "A   " or "B   ")..side.label.."\n"..side.summary)
        H:SetHelp(col.header,side.label.." | "..side.summary)
        col.header:Show()
        for j,b in ipairs(col) do
            local node=rows[(self.page-1)*6+j]
            b.node=node
            if node then
                local r=side.ranks[node.id] or 0
                local text=r.."/"..node.max.."    "..node.name.."   |   "..self.catalog.groups[node.group]
                b:SetText(text)
                H:SetHelp(b,text)
                b:Show()
            end
        end
    end
end
function A:LayoutComparison(f,y,at)
    for i=0,6 do
        local key=i==0 and "header" or i
        local a,b=f.columns[1][key],f.columns[2][key]
        if a:IsShown() then
            local h=math.max(H:FitButton(a,2,38),H:FitButton(b,2,38))
            at(a,24,y); at(b,496,y)
            a:SetHeight(h);b:SetHeight(h)
            y=y+h+8
        end
    end
    return y
end
