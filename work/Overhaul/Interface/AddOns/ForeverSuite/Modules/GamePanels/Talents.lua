local _,FS=...
local P,H,T=FS.GamePanels,FS.HUD,FS.Tools
local lower=_G.strlower or string.lower
local function number(n) if T:Number(n) then return n end end
local function text(s) if T:Text(s)~="" then return s end end
local function activeGroup()
    return number(T:Call(C_SpecializationInfo and C_SpecializationInfo.GetActiveSpecGroup)) or 1
end
local function groupCount()
    return math.min(2,math.max(1,number(T:Call(_G.GetNumSpecGroups)) or 1))
end
local function configID(group)
    local spec=C_SpecializationInfo
    local id=number(T:Call(spec and spec.GetCombatConfigIDForSpecGroup,group))
    if id then return id end
    if group==activeGroup() then return number(T:Call(C_ClassTalents and C_ClassTalents.GetActiveConfigID)) end
end
local function pages()
    local active=activeGroup()
    local list={}
    for i=1,groupCount() do
        local name=i==1 and "Primary" or "Secondary"
        local page={key=tostring(i),title=name..(i==active and "  ·  Active" or ""),icon="Talents"}
        if i==active then table.insert(list,1,page) else list[#list+1]=page end
    end
    return list
end

-- The shipped Forever catalog provides coordinates and prerequisites, never
-- the player's ranks. Match the live spell and rank cap before enabling edits.
local function readNode(api,config,id,n,model)
    local purchased=number(n.ranksPurchased)
    if not purchased or purchased<0 or number(n.maxRanks)~=model.max or purchased>model.max
        or not H:Safe(n.entryIDs) or type(n.entryIDs)~="table" then return end
    local matched,entryID,definition
    for _,entry in ipairs(n.entryIDs) do
        local info=number(entry) and T:Call(api.GetEntryInfo,config,entry)
        local d=type(info)=="table" and number(info.definitionID) and T:Call(api.GetDefinitionInfo,info.definitionID)
        if type(d)=="table" then
            local spell,override=number(d.spellID),number(d.overriddenSpellID)
            for _,expected in ipairs(model.spells) do
                if spell==expected or override==expected then
                    matched,entryID,definition=spell and spell>0 and spell or override,entry,d
                    break
                end
            end
        end
        if matched then break end
    end
    if not matched or not H:Safe(n.isDisplayError) then return end
    local buy,refund=n.canPurchaseRank,n.canRefundRank
    if not H:Safe(buy) or not H:Safe(refund) then return end
    if buy==nil then buy=T:Call(api.CanPurchaseRank,config,id,entryID) end
    if refund==nil then refund=T:Call(api.CanRefundRank,config,id) end
    local spell=C_Spell and T:Call(C_Spell.GetSpellInfo,matched)
    return {rank=purchased,buy=buy==true and purchased<model.max,refund=refund==true and purchased>0,invalid=n.isDisplayError,
        spell=matched,name=text(definition.overrideName) or type(spell)=="table" and text(spell.name) or model.name,
        icon=H:SpellTexture(nil,definition.overrideIcon) or H:SpellTexture(nil,type(spell)=="table" and spell.iconID)
            or H:SpellTexture(matched,nil,model.icon),
        description=text(definition.overrideDescription)}
end

local function snapshot(page)
    local advisor=FS.modules.TalentAdvisor
    local group=tonumber(page.key)
    local s={group=group,active=activeGroup(),catalog=advisor:Catalog(),ranks={},nodes={},spent={0,0,0},total=0}
    local api,classes=C_Traits or {},C_ClassTalents or {}
    local canUse,reason=T:Call(C_SpecializationInfo and C_SpecializationInfo.CanPlayerUseTalentUI)
    if canUse==false then s.error=text(reason) or "Talents have not unlocked yet."; return s end
    if not s.catalog or not group or group>groupCount() then s.error="Talent data is unavailable for this character."; return s end
    local config=configID(group); s.config=config
    local active=configID(s.active)
    if group~=s.active then
        s.switch=type(C_SpecializationInfo and C_SpecializationInfo.SetActiveSpecGroup)=="function"
            and active and T:Call(api.ConfigHasStagedChanges,active)==false
    end
    local info=config and T:Call(api.GetConfigInfo,config)
    if type(info)~="table" or type(info.treeIDs)~="table" or not info.treeIDs[1] then
        s.error=s.switch and "Activate this specialization to start spending points." or "Waiting for your talent tree."
        return s
    end
    local mismatch=false
    local signature={config,s.active}
    local names={}
    for _,tree in ipairs(info.treeIDs) do
        local ids=T:Call(api.GetTreeNodes,tree)
        if type(ids)~="table" or #ids>256 then s.error="The talent tree is still loading."; return s end
        local groups=T:Call(api.GetGroupDisplayInfoByTreeID,tree)
        if type(groups)=="table" then
            for i,g in ipairs(groups) do names[i]=text(g.displayName) end
        end
        for _,id in ipairs(ids) do
            local model=s.catalog.nodes[id]
            local n=T:Call(api.GetNodeInfo,config,id)
            local row=model and type(n)=="table" and readNode(api,config,id,n,model)
            if row then
                local g=model.group
                s.ranks[id]=row.rank; s.nodes[id]=row
                if row.invalid and row.rank>0 then s.invalid=true end
                s.spent[g]=s.spent[g]+row.rank; s.total=s.total+row.rank
                signature[#signature+1]=id.."="..row.rank
            elseif model or type(n)~="table" or (number(n.ranksPurchased) or 0)>0 then mismatch=true end
        end
        local currencies=T:Call(api.GetTreeCurrencyInfo,config,tree,false)
        if type(currencies)=="table" then
            for _,currency in ipairs(currencies) do
                local amount=number(currency.quantity)
                if amount then s.available=(s.available or 0)+amount end
            end
        end
    end
    for id in pairs(s.catalog.nodes) do if not s.nodes[id] then mismatch=true; break end end
    s.names=names
    local staged=T:Call(api.ConfigHasStagedChanges,config)
    s.staged=staged==true
    s.committed=staged==false
    if staged then
        local added,removed,changed=T:Call(api.GetStagedChanges,config)
        for _,ids in pairs({added,removed,changed}) do
            if type(ids)=="table" then
                for _,id in ipairs(ids) do
                    if s.nodes[id] then s.nodes[id].pending=true else mismatch=true end
                end
            end
        end
    end
    s.signature=table.concat(signature,"/").."/"..tostring(staged)
    if mismatch then s.error="Live talents differ from the FS2 catalog. Editing is unavailable."; return s end
    if s.active~=group then
        s.notice=s.switch and "View only. Activate this specialization to edit it." or "Finish changes in the active specialization first."
        return s
    end
    local edit,blocked=T:Call(api.CanEditConfig,config)
    local canEdit=not api.CanEditConfig or edit==true
    s.edit=staged~=nil and canEdit
    s.rollback=s.staged and api.RollbackConfig~=nil
    if not canEdit then s.notice=text(blocked) or "You cannot edit talents right now." end
    if s.staged then
        local change,add,why=T:Call(classes.CanChangeTalents)
        s.apply=not s.invalid and (change==true or add==true) and classes.CommitConfig~=nil
        if not s.apply then s.notice=text(why) or s.notice or "These changes cannot be applied yet." end
    end
    -- Forever has one class tree. Never reset a second, unrelated tree.
    if s.edit and #info.treeIDs==1 and s.total>0 and api.ResetTree and
        (not classes.CanEditTalents or T:Call(classes.CanEditTalents)==true) then s.reset=info.treeIDs[1] end
    return s
end

local function label(f,x,y,w,font,limit,bold)
    local t=H:Label(f,"",x,-y,w)
    if bold then t.fsFace=FS.boldFont end
    t.fsFontLimit=limit; FS:ApplyFont(t,font,""); FS.modules.Bags:StorageText(t)
    return t
end
local function pane(parent,x,w)
    local f=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    f:SetPoint("TOPLEFT",x,-12); f:SetSize(w,448)
    FS.modules.Bags:StorageSkin(f,"section")
    return f
end
local function draggable(button)
    local row=button.row
    if not row or row.rank==0 or InCombatLockdown() or button.spec~=activeGroup() then return false end
    local spell,book=C_Spell or {},_G.C_SpellBook or {}
    return (spell.PickupSpell or _G.PickupSpell) and T:Call(spell.IsSpellPassive or _G.IsPassiveSpell,row.spell)==false
        and T:Call(book.IsSpellKnownOrInSpellBook or book.IsSpellKnown or _G.IsSpellKnown,row.spell)==true
end
local guide=FS.modules.TalentAdvisor
local markNames={next="Next point",matched="Matched",planned="Planned",flexible="Flexible"}
local function markTalent(b,kind,goal)
    local mark=b.planMark
    if not kind then
        if mark and mark.kind then
            mark.kind,mark.goal=nil,nil
            mark.rim:Hide(); mark.tag:Hide(); mark.text:Hide()
        end
        return
    end
    if mark and mark.kind==kind and mark.goal==goal then return end
    if not mark then
        -- One color plate behind the native spell texture. Leave the outer
        -- selection border and the actual rank below the icon untouched.
        mark={}
        mark.rim=b:CreateTexture(nil,"ARTWORK",nil,-1)
        mark.rim:SetSize(38,38); mark.rim:SetPoint("CENTER")
        mark.tag=b:CreateTexture(nil,"ARTWORK",nil,2)
        mark.tag:SetPoint("TOPRIGHT",-3,-3); mark.tag:SetSize(17,13)
        mark.tag:SetColorTexture(.025,.025,.06,.94)
        mark.text=label(b,20,3,17,10,10,true); mark.text:SetHeight(13)
        mark.text:SetJustifyH("CENTER"); mark.text:SetWordWrap(false)
        b.planMark=mark
    end
    local c=guide.highlightColors[kind]
    mark.kind,mark.goal=kind,goal
    mark.rim:SetColorTexture(c[1],c[2],c[3],1)
    mark.text:SetText("P"..goal); mark.text:SetTextColor(unpack(c))
    mark.rim:Show(); mark.tag:Show(); mark.text:Show()
end
local function hover(button)
    local row=button.row
    if not row then return end
    GameTooltip:SetOwner(button,"ANCHOR_RIGHT")
    if GameTooltip.SetSpellByID then GameTooltip:SetSpellByID(row.spell)
    else GameTooltip:AddLine(row.name) end
    GameTooltip:AddLine(("Rank %d / %d"):format(row.rank,button.model.max),.75,.89,1)
    local mark=button.planMark
    if mark and mark.kind then
        GameTooltip:AddLine(("Advisor  ·  %s  ·  Target %d/%d"):format(markNames[mark.kind],mark.goal,button.model.max),
            unpack(guide.highlightColors[mark.kind]))
    end
    if row.pending then GameTooltip:AddLine("Pending change",1,.77,.33) end
    if draggable(button) then GameTooltip:AddLine("Drag to an action bar.",.65,.82,1) end
    GameTooltip:Show()
end
local draw,command
local function createView(view,host)
    local v={view=view,groups={},buttons={},edges={},legend={}}
    v.keyBackground=view.frame:CreateTexture(nil,"ARTWORK")
    v.keyBackground:SetPoint("TOPRIGHT",view.frame,"TOPRIGHT",-263,-40)
    v.keyBackground:SetSize(312,27); v.keyBackground:SetColorTexture(.025,.025,.06,.82)
    v.keyBackground:Hide()
    for i,kind in ipairs({"next","matched","planned","flexible"}) do
        local t=label(view.frame,337+(i-1)*78,40,78,12,12,true)
        t:SetJustifyH("CENTER"); t:SetHeight(27)
        t:SetText(markNames[kind]); t:SetTextColor(unpack(guide.highlightColors[kind]))
        t:SetWordWrap(false); t:Hide(); v.legend[kind]=t
    end
    for i=1,3 do
        local group=pane(host,12+(i-1)*212,204)
        v.groups[i]=group
        group.caption=label(group,10,14,145,14,15,true); group.caption:SetWordWrap(false)
        group.points=label(group,156,12,36,17,18,true); group.points:SetJustifyH("RIGHT")
        group.rule=group:CreateTexture(nil,"ARTWORK"); group.rule:SetSize(182,1); group.rule:SetPoint("TOPLEFT",11,-40)
    end
    local side=pane(host,648,220); v.side=side
    v.points=label(side,10,12,200,16,16,true)
    v.summary=label(side,10,36,200,12,13)
    v.search=T:Edit(side,10,-61,200); T:SearchField(v.search); v.search.fsFontLimit=15; FS:ApplyFont(v.search,13)
    v.placeholder=label(v.search,38,7,150,12,13); v.placeholder:SetText("Search talents")
    v.search:SetScript("OnTextChanged",function(input)
        v.placeholder:SetShown(input:GetText()=="")
        if v.state then draw(v) end
    end)
    v.search:SetScript("OnEscapePressed",function(input) input:SetText(""); input:ClearFocus() end)
    v.search:SetScript("OnEnterPressed",function(input) input:ClearFocus() end)
    v.name=label(side,10,105,200,15,16,true)
    v.track=CreateFrame("Frame",nil,side,"BackdropTemplate"); v.track:SetPoint("TOPLEFT",10,-149); v.track:SetSize(200,88)
    v.scroll=T:ScrollFrame(v.track); v.scroll:SetPoint("TOPLEFT",8,-7); v.scroll:SetSize(171,74)
    v.child=CreateFrame("Frame",nil,v.scroll); v.child:SetSize(171,74); v.scroll:SetScrollChild(v.child)
    v.desc=label(v.child,0,0,171,13,16); v.desc:SetWordWrap(true)
    v.message=label(side,10,245,200,12,12)
    local function action(key,caption,x,y,w)
        local b=H:Button(side,caption,x,-y,w,function() command(v,key) end)
        b.fsLabel.fsFontLimit=14; FS:ApplyFont(b.fsLabel,12)
        v[key]=b
    end
    action("add","Add rank",10,292,96)
    action("refund","Refund",114,292,96)
    action("rollback","Undo all",10,330,96)
    action("reset","Reset tree",114,330,96)
    action("apply","Apply changes",10,368,200)
    action("switch","Activate specialization",10,368,200)
    action("advisor","Talent Advisor",10,406,200)
    return v
end

local function talentButton(v,i,model)
    local group=v.groups[model.group]
    local b=v.buttons[i]
    if not b then
        b=CreateFrame("Button",nil,group,"BackdropTemplate")
        b:SetSize(40,40); FS.modules.Bags:StorageSkin(b,"slot")
        b.icon=b:CreateTexture(nil,"ARTWORK"); b.icon:SetSize(34,34); b.icon:SetPoint("CENTER"); b.icon:SetTexCoord(.07,.93,.07,.93)
        b.rank=label(b,-3,41,46,12,12,true); b.rank:SetJustifyH("CENTER"); FS:ApplyFont(b.rank,12,"OUTLINE")
        b:SetScript("OnEnter",hover); b:SetScript("OnLeave",function() GameTooltip:Hide() end)
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnDragStart",function()
            if draggable(b) then (C_Spell and C_Spell.PickupSpell or _G.PickupSpell)(b.row.spell) end
        end)
        b:SetScript("OnClick",function()
            if InCombatLockdown() or not v.state or not b.model then return end
            if b.row and T:Call(_G.IsModifiedClick,"CHATLINK") then
                local link=text(T:Call(C_Spell and C_Spell.GetSpellLink or _G.GetSpellLink,b.row.spell))
                if link and T:Call(_G.ChatEdit_InsertLink,link) then return end
            end
            v.selected=b.model.id; v.confirm=nil; v.feedback=nil; draw(v)
        end)
        v.buttons[i]=b
    elseif b:GetParent()~=group then b:SetParent(group) end
    b:ClearAllPoints(); b:SetPoint("TOPLEFT",11+model.column*47,-53-model.row*56)
    b.model=model; b:Show()
    return b
end
local function bindTree(v,catalog)
    if v.catalog==catalog then return end
    v.catalog=catalog; v.selected=nil
    local order={}
    for _,model in pairs(catalog and catalog.nodes or {}) do order[#order+1]=model end
    table.sort(order,function(a,b)
        return a.group*100+a.row*10+a.column < b.group*100+b.row*10+b.column
    end)
    local count={}
    for i,model in ipairs(order) do
        talentButton(v,i,model)
        local pre=catalog.nodes[model.pre]
        if pre and pre.group==model.group then
            local g=model.group; count[g]=(count[g] or 0)+1
            v.edges[g]=v.edges[g] or {}
            local line=v.edges[g][count[g]]
            if not line then
                line=v.groups[g]:CreateLine(nil,"ARTWORK"); line:SetThickness(2)
                v.edges[g][count[g]]=line
            end
            line:SetStartPoint("TOPLEFT",v.groups[g],31+pre.column*47,-73-pre.row*56)
            line:SetEndPoint("TOPLEFT",v.groups[g],31+model.column*47,-73-model.row*56)
            line.model=model; line:Show()
        end
    end
    for i=#order+1,#v.buttons do
        local b=v.buttons[i]; markTalent(b); b:Hide(); b.model=nil; b.row=nil
    end
    for g,list in pairs(v.edges) do for i=(count[g] or 0)+1,#list do list[i]:Hide(); list[i].model=nil end end
end

local function describe(v,row,model)
    local s=v.state
    local lines={}
    if row then
        local group=model.group
        lines[1]=("Rank %d / %d"):format(row.rank,model.max)..(row.pending and "   ·   Pending" or "")
        if s.plan then
            local kind=s.marks and s.marks[model.id]
            local status=kind and markNames[kind] or "Advisor"
            lines[#lines+1]=("%s  ·  Target %d/%d"):format(status,s.plan[model.id] or 0,model.max)
        end
        if model.gate>0 then lines[#lines+1]=("Requires %d points in %s."):format(model.gate,s.names[group] or s.catalog.groups[group]) end
        local pre=s.catalog.nodes[model.pre]
        if pre then
            local from=s.nodes[model.pre]
            lines[#lines+1]=("Requires %s %d/%d."):format(from and from.name or pre.name,model.preRank,pre.max)
        end
        local desc=row.description or text(T:Call(C_Spell and C_Spell.GetSpellDescription,row.spell))
        if desc then lines[#lines+1]=""; lines[#lines+1]=desc end
    else lines[1]=s.error or "Select a talent to see its ranks and requirements." end
    v.name:SetText(row and row.name or "Talents"); H:TextHeight(v.name,200,2)
    v.desc:SetText(table.concat(lines,"\n")); v.desc:SetHeight(0)
    local height=v.desc:GetStringHeight()+6
    v.desc:SetHeight(height); v.child:SetHeight(height)
    T:SyncTextScroll(v.scroll,v.last~=v.selected and 0 or nil,v.child)
    v.last=v.selected
end

local function allowed(v,op)
    local s=v.state
    local row=s.nodes[v.selected]
    if v.waiting then return false end
    if op=="switch" then return s.switch end
    if op=="add" then return row and row.buy and s.edit and C_Traits.PurchaseRank end
    if op=="refund" then return row and row.refund and s.edit and C_Traits.RefundRank end
    return s[op]
end

local prompts={rollback="Discard all pending talent changes?",reset="Preview a reset of all three trees?",apply="Apply all marked changes to this specialization?",switch="Switch to this specialization?"}
local captions={rollback="Undo all",reset="Reset tree",apply="Apply changes",switch="Activate specialization"}
local confirms={rollback="Discard",reset="Reset all",apply="Confirm changes",switch="Confirm activation"}
local gold={1,.76,.32}
draw=function(v)
    local s,p=v.state,FS.Themes:Palette()
    local query=lower(v.search:GetText()):match("^%s*(.-)%s*$")
    local filter=query~=""
    local first,match,hits=nil,nil,0
    for i,group in ipairs(v.groups) do
        group.caption:SetText(s.names and s.names[i] or s.catalog and s.catalog.groups[i] or "")
        group.points:SetText(s.signature and tostring(s.spent[i]) or "–")
        group.points:SetTextColor(unpack(p.accent)); group.rule:SetColorTexture(unpack(p.border))
    end
    for _,lines in pairs(v.edges) do
        for _,line in ipairs(lines) do
            local m=line.model
            if m then line:SetColorTexture(unpack((s.ranks[m.pre] or 0)>=m.preRank and p.secondary or p.border)) end
        end
    end
    for _,b in ipairs(v.buttons) do
        local m=b.model
        if m then
            local row=s.nodes[m.id]; b.row=row; b.spec=s.group
            local name=row and row.name or m.name
            local matches=not filter or lower(name):find(query,1,true) or lower(m.name):find(query,1,true)
            if matches and row then
                first=first or m.id; hits=hits+1
                if m.id==v.selected then match=m.id end
            end
            b.icon:SetTexture(row and row.icon or m.icon)
            b.icon:SetDesaturated(not row or (row.rank==0 and not row.buy))
            markTalent(b,s.marks and s.marks[m.id],s.plan and s.plan[m.id])
            b:SetAlpha(matches and 1 or .24)
            b.rank:SetText(row and (row.rank.."/"..m.max) or "–")
            b.rank:SetTextColor(unpack(row and row.pending and gold or row and row.rank==m.max and p.accent or p.secondary))
        end
    end
    v.selected=match or first
    for _,b in ipairs(v.buttons) do
        if b.model then
            local tone=b.model.id==v.selected and p.accent or b.row and b.row.pending and gold or b.row and b.row.rank>0 and p.secondary or p.border
            b:SetBackdropBorderColor(unpack(tone))
        end
    end
    v.placeholder:SetShown(v.search:GetText()=="")
    v.points:SetText(s.available and (s.available.." points left") or "Talent points")
    v.points:SetTextColor(unpack(p.accent))
    v.summary:SetText(filter and (hits.." matches") or s.signature and s.total.." spent" or "Unavailable")
    v.view.badge:SetText(s.staged and "Changes pending" or s.group~=s.active and "Inactive" or "Active")
    v.keyBackground:SetShown(s.marks~=nil)
    if s.marks then v.keyBackground:SetWidth(s.compare and 312 or 156) end
    for kind,t in pairs(v.legend) do
        t:SetShown(s.marks~=nil and (s.compare or kind=="flexible" or kind=="planned"))
    end
    v.view.subtitle:SetWidth(s.marks and 254 or 560)
    v.view.subtitle:SetText(s.planName or "Choose a talent to review its ranks and requirements.")
    describe(v,s.nodes[v.selected],s.catalog and s.catalog.nodes[v.selected])
    v.message:SetText(v.feedback or prompts[v.confirm] or s.error or s.notice or
        (s.staged and "Gold marks show pending changes. Apply or undo them here." or "Add or refund ranks to preview your build."))
    H:TextHeight(v.message,200,3)
    v.message:SetTextColor(unpack((v.confirm or v.feedback or s.staged) and gold or p.secondary))
    for op,caption in pairs(captions) do v[op]:SetText(v.confirm==op and confirms[op] or caption) end
    for _,op in ipairs({"add","refund","reset","rollback","apply","switch"}) do
        v[op]:SetEnabled(not not allowed(v,op))
        if op=="switch" then v[op]:SetShown(s.group~=s.active)
        elseif op=="apply" then v[op]:SetShown(s.group==s.active)
        else v[op]:SetShown(s.group==s.active and not s.error) end
    end
    v.advisor:SetShown(FS:IsModuleEnabled("TalentAdvisor"))
end

local function populate(v,s)
    if not v.state or v.state.signature~=s.signature or v.state.group~=s.group then
        v.confirm=nil; v.feedback=nil; v.waiting=nil
    end
    v.state=s
    local advisor=FS.modules.TalentAdvisor
    if s.catalog and s.signature and not s.error and FS:IsModuleEnabled("TalentAdvisor") then
        local plan=advisor:Selected()
        if plan and plan.class==s.catalog.class and type(plan.name)=="string" then
            s.plan=advisor:ValidatePlan(plan)
            if s.plan then s.planName="Advisor    ·    "..plan.name end
            if s.plan and next(s.plan) and advisor:Data().nativeHighlights then
                -- Drafts and inactive specs still show the target ranks, but
                -- never advertise pending purchases as learned talents.
                s.compare=s.group==s.active and s.committed and not s.invalid
                local nextID=s.compare and advisor:NextPlanPoint(plan,s.ranks,s.plan)
                local optional=type(plan.optional)=="table" and plan.optional
                s.marks={}
                for id,rank in pairs(s.plan) do
                    s.marks[id]=advisor:HighlightKind(id,rank,nextID,s.compare and s.ranks[id],optional)
                end
            end
        end
    end
    bindTree(v,s.catalog)
end

-- Stage all edits with the client. Never apply or discard a draft on close.
-- Re-read the live config for every click, including the confirmation click.
command=function(v,op)
    local view=v.view
    if not view:IsShown() or InCombatLockdown() or not v.state or not P:Enabled("Talents") then return end
    if op=="advisor" then
        if FS:IsModuleEnabled("TalentAdvisor") then FS.modules.TalentAdvisor:ShowWindow() end
        return
    end
    local s=snapshot(view.page)
    local previous=v.state
    populate(v,s)
    v.feedback=nil
    if previous.config~=s.config or previous.group~=s.group or previous.active~=s.active or previous.signature~=s.signature or not allowed(v,op) then
        v.confirm=nil; v.feedback="Talents changed. Review the current tree."; draw(v); return
    end
    if prompts[op] and v.confirm~=op then v.confirm=op; draw(v); return end
    v.confirm=nil
    local ok
    if op=="add" then ok=T:Call(C_Traits.PurchaseRank,s.config,v.selected)
    elseif op=="refund" then ok=T:Call(C_Traits.RefundRank,s.config,v.selected,false)
    elseif op=="rollback" then ok=T:Call(C_Traits.RollbackConfig,s.config)
    elseif op=="reset" then ok=T:Call(C_Traits.ResetTree,s.config,s.reset)
    elseif op=="apply" then
        -- Forever has no saved loadout selector. nil means the active group.
        ok=T:Call(C_ClassTalents.CommitConfig,nil)
    elseif op=="switch" then ok=pcall(C_SpecializationInfo.SetActiveSpecGroup,s.group) end
    if not ok then
        v.feedback="WoW declined this change."; draw(v); return
    end
    if op=="apply" or op=="switch" then
        local token={}
        v.waiting=token; v.feedback="Waiting for WoW to confirm…"
        C_Timer.After(10,function()
            if v.waiting~=token then return end
            v.waiting=nil; v.feedback="No confirmation yet. Check the current tree."
            view:Refresh()
        end)
    end
    view:Render()
end

P:Register("Talents",{
    title="Talents",icon="Talents",pages=pages,
    events={"PLAYER_LEVEL_UP","PLAYER_TALENT_UPDATE","TRAIT_CONFIG_UPDATED","TRAIT_NODE_CHANGED",
        "TRAIT_CONFIG_CREATED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_SPECIALIZATION_CHANGED","TRAIT_CONFIG_COMMIT_FAILED"},
    event=function(view,event)
        if event=="TRAIT_CONFIG_COMMIT_FAILED" and view.talents then
            view.talents.waiting=nil; view.talents.feedback="WoW could not apply the talent changes."
        end
    end,
    custom=function(view,host,page)
        local v=view.talents or createView(view,host)
        view.talents=v; populate(v,snapshot(page)); draw(v)
    end,
    leave=function(view)
        local v=view.talents
        if not v then return end
        v.waiting=nil; v.state=nil; v.feedback=nil; v.confirm=nil; v.last=nil
        v.search:ClearFocus(); v.search:SetText("")
        for _,b in ipairs(v.buttons) do b.row=nil; markTalent(b) end
        v.keyBackground:Hide()
        for _,t in pairs(v.legend) do t:Hide() end
    end
})
