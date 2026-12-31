local P=FS.GamePanels
local view=P.views.Talents
local advisor=FS.modules.TalentAdvisor
local class,active,unlocked="WARRIOR",1,true
UnitClass=function() return class,class end
GetNumSpecGroups=function() return 2 end
local staged,available,spent=false,4,0
local values,committed={},{}
local changes,commits,rollbacks,resets,switches=0,0,0,0,0
local rejected,mismatch=false,false
local function copy(old)
    local t={}
    for id,n in pairs(old) do t[id]=n end
    return t
end
C_SpecializationInfo={
    GetActiveSpecGroup=function() return active end,
    CanPlayerUseTalentUI=function() return unlocked,"Unlock at level 10." end,
    GetCombatConfigIDForSpecGroup=function(group) return 100+group end,
    SetActiveSpecGroup=function(group)
        assert(group~=active and not staged)
        switches=switches+1; active=group
    end
}
C_ClassTalents={
    CanChangeTalents=function() return false,staged end,
    CanEditTalents=function() return true end,
    CommitConfig=function(id)
        assert(not id and staged and not TEST.combat)
        commits=commits+1
        if rejected then return false end
        committed=copy(values); spent=4-available
        staged=false; return true
    end,
}
C_Traits={
    GetConfigInfo=function(id) assert(id==101 or id==102); return {treeIDs={200}} end,
    GetTreeNodes=function(id)
        assert(id==200)
        local list={}
        for node in pairs(advisor:Catalog().nodes) do list[#list+1]=node end
        return list
    end,
    CanEditConfig=function(id) return id==100+active end,
    GetTreeCurrencyInfo=function(_,id,excludeStaged)
        assert(id==200 and excludeStaged==false)
        return {{quantity=available}}
    end,
    GetNodeInfo=function(_,id)
        local model=advisor:Catalog().nodes[id]
        local rank=values[id] or 0
        return {ranksPurchased=rank,maxRanks=model.max,entryIDs={id},
            canPurchaseRank=available>0 and model.gate==0 and rank<model.max,canRefundRank=rank>0}
    end,
    GetEntryInfo=function(_,id) return {definitionID=id} end,
    GetDefinitionInfo=function(id)
        return {spellID=mismatch and -1 or advisor:Catalog().nodes[id].spells[1]}
    end,
    ConfigHasStagedChanges=function() return staged end,
    GetStagedChanges=function()
        local ids={}
        for id,rank in pairs(values) do if rank~=committed[id] then ids[#ids+1]=id end end
        return ids,{},{}
    end,
    PurchaseRank=function(config,id)
        assert(config==100+active and available>0 and not TEST.combat)
        values[id]=(values[id] or 0)+1; available=available-1
        changes=changes+1; staged=true; return true
    end,
    RefundRank=function(config,id)
        assert(config==100+active and values[id]>0 and not TEST.combat)
        values[id]=values[id]-1; available=available+1
        changes=changes+1; staged=true; return true
    end,
    RollbackConfig=function(id)
        assert(id==100+active and staged)
        values=copy(committed); staged=false; available=4-spent
        rollbacks=rollbacks+1; return true
    end,
    ResetTree=function(id,tree)
        assert(id==100+active and tree==200)
        resets=resets+1; values={}; staged=true; available=4; return true
    end,
}
assert(P:Show("Talents"))
local v=view.talents
assert(v.state.available==4 and v.state.total==0 and not v.state.error)
assert(#v.buttons==53 and #v.groups==3 and view.page.key=="1")
local first=v.buttons[1]
-- Selecting a build while the FS2 tree is open must update that tree,
-- without a native PlayerSpellsFrame or any talent writes.
local function checkPlan()
    local builds=advisor:Catalog().builds
    local plan=assert(builds[1])
    local function findButton(id)
        for _,b in ipairs(v.buttons) do if b.model and b.model.id==id then return b end end
        error("Missing talent "..id)
    end
    local function countMarks(kind)
        local count=0
        for _,b in ipairs(v.buttons) do
            local mark=b.planMark
            if mark and mark.kind and (not kind or mark.kind==kind) then
                assert(mark.rim:IsShown() and mark.tag:IsShown() and mark.text:GetText()=="P"..mark.goal)
                assert(mark.goal==v.state.plan[b.model.id])
                count=count+1
            elseif mark and not mark.kind then
                assert(not mark.rim:IsShown() and not mark.tag:IsShown() and not mark.text:IsShown())
            end
        end
        return count
    end
    assert(advisor:Select(plan.id)); Drain()
    local firstID=plan.order[1]
    local button=findButton(firstID)
    local art=button.icon:GetTexture()
    assert(countMarks("next")==1 and button.planMark.kind=="next")
    assert(v.legend.next:IsShown() and countMarks()>1 and v.state.planName:find(plan.name,1,true))
    button:Click()
    assert(v.desc:GetText():find("Next point",1,true) and button.icon:GetTexture()==art)
    local target=v.state.plan[firstID]
    values[firstID]=target; view:Render()
    assert(button.planMark.kind=="matched" and countMarks("next")==1)
    local optional
    for id,kind in pairs(v.state.marks) do if kind=="planned" then optional=id; break end end
    assert(optional)
    advisor.draft=advisor:AsDraft(plan); advisor.draft.optional={[optional]=true}
    advisor:Refresh(); Drain()
    assert(findButton(optional).planMark.kind=="flexible")
    staged=true; view:Render()
    assert(button.row.pending and button.planMark.kind=="planned")
    assert(countMarks("next")==0 and countMarks("matched")==0 and not v.legend.next:IsShown())
    staged=false; view:Select("2")
    assert(countMarks()>0 and countMarks("next")==0 and countMarks("matched")==0)
    view:Select("1"); assert(button.planMark.kind=="matched")
    mismatch=true; view:Render(); assert(countMarks()==0)
    mismatch=false; values={}; view:Render()
    assert(advisor:Select(builds[#builds].id)); Drain()
    assert(v.state.planName:find(builds[#builds].name,1,true))
    assert(countMarks("next")==1 and findButton(builds[#builds].order[1]).planMark.kind=="next")
    advisor:Data().nativeHighlights=false; advisor:SettingsChanged(); Drain()
    assert(countMarks()==0 and v.advisor:IsShown() and not v.legend.planned:IsShown())
    advisor:Data().nativeHighlights=true; advisor:SettingsChanged(); Drain()
    assert(countMarks()>0)
    local total=#TEST.frames
    for i=1,5 do view:Render() end
    assert(total==#TEST.frames)
    view:Close(); assert(countMarks()==0)
    advisor:OpenGameTalents(); assert(countMarks("next")==1)
    FS:SetModuleEnabled("TalentAdvisor",false); Drain()
    assert(countMarks()==0 and not v.advisor:IsShown())
    FS:SetModuleEnabled("TalentAdvisor",true); Drain()
    assert(countMarks("next")==1)
    advisor:Data().selected=""; advisor:Refresh(); Drain()
    assert(countMarks()==0 and changes==0 and commits==0 and rollbacks==0)
end
checkPlan()
print("PASS: plan badges, next rank, optional choices, switching, staged drafts, inactive specs, preference and module state")
-- The original choice from the client wins, then spell information, then
-- the packaged WoW file ID. Reused buttons must never retain another icon.
local secret={}
local oldSecret,oldSpell,oldDefinition=issecretvalue,C_Spell,C_Traits.GetDefinitionInfo
issecretvalue=function(value) return value==secret end
local override,infoIcon,texture=9001,9002,9003
C_Spell={GetSpellInfo=function() return {iconID=infoIcon} end,GetSpellTexture=function() return texture end}
C_Traits.GetDefinitionInfo=function(id)
    local d=oldDefinition(id)
    d.overrideIcon=override
    return d
end
view:Render(); assert(first.icon:GetTexture()==9001)
override=0
view:Render(); assert(first.icon:GetTexture()==9002)
override=secret;infoIcon=secret
view:Render(); assert(first.icon:GetTexture()==9003)
local advisorWindow=advisor:CreateWindow()
advisor:DrawTalents()
local planned=advisorWindow.talentButtons[first.model.id]
assert(planned.icon:GetTexture()==9003)
texture=secret
view:Render(); assert(first.icon:GetTexture()==first.model.icon)
advisor:DrawTalents(); assert(planned.icon:GetTexture()==first.model.icon)
issecretvalue,C_Spell,C_Traits.GetDefinitionInfo=oldSecret,oldSpell,oldDefinition
view:Render()
first:Click(); assert(v.selected==first.model.id and v.add:IsEnabled() and not v.refund:IsEnabled())
v.add:Click()
assert(changes==1 and commits==0 and staged and v.state.total==1 and v.state.available==3)
assert(first.row.pending and v.apply:IsEnabled())
local dragged,passive,known=nil,false,false
C_Spell=C_Spell or {}
C_Spell.PickupSpell=function(id) dragged=id end
C_Spell.IsSpellPassive=function() return passive end
C_SpellBook={IsSpellKnownOrInSpellBook=function() return known end}
first.scripts.OnDragStart(first); assert(not dragged)
known=true; passive=true; first.scripts.OnDragStart(first); assert(not dragged)
passive=false; first.scripts.OnDragStart(first); assert(dragged==first.row.spell)
v.refund:Click(); assert(changes==2 and v.state.total==0)
v.add:Click(); v.apply:Click(); assert(commits==0 and v.confirm=="apply")
-- Closing a window must never discard or apply a draft.
view:Close(); assert(commits==0 and rollbacks==0 and staged and not v.state)
P:Show("Talents"); assert(v.confirm==nil and v.state.staged)
v.apply:Click(); assert(commits==0)
-- The second click must recheck the actual configuration.
values[first.model.id]=2; available=2
v.apply:Click(); assert(commits==0 and not v.confirm)
v.apply:Click(); v.apply:Click(); assert(commits==1 and not staged and not v.apply:IsEnabled())
v.reset:Click(); assert(resets==0); v.reset:Click()
assert(resets==1 and commits==1 and v.state.total==0 and committed[first.model.id]==2)
v.rollback:Click(); assert(rollbacks==0); v.rollback:Click()
assert(rollbacks==1 and not staged and v.state.total==2)
v.add:Click(); view:Select("2"); assert(not v.switch:IsEnabled())
view:Select("1"); rejected=true; v.apply:Click(); v.apply:Click()
assert(commits==2 and staged and not v.waiting and v.message:GetText():find("declined"))
rejected=false; v.rollback:Click(); v.rollback:Click()
view:Select("2")
assert(v.switch:IsShown() and v.switch:IsEnabled() and not v.add:IsShown())
v.switch:Click(); assert(switches==0); v.switch:Click()
assert(switches==1 and active==2 and not v.switch:IsShown() and v.add:IsShown())
local prior=changes
TEST.combat=true; v.add:Click(); assert(changes==prior); TEST.combat=false
mismatch=true; view:Render(); assert(v.state.error and not v.add:IsEnabled())
mismatch=false; unlocked=false; view:Render(); assert(v.state.error=="Unlock at level 10.")
unlocked=true; view:Render()
v.search:SetText("sWeEpInG"); v.search.scripts.OnTextChanged(v.search)
assert(v.name:GetText()=="Sweeping Strikes" and not v.add:IsEnabled())
v.search:SetText("["); v.search.scripts.OnTextChanged(v.search); assert(not v.selected)
v.search:SetText(""); v.search.scripts.OnTextChanged(v.search)
local total=#TEST.frames
for i=1,10 do view:Render() end
assert(total==#TEST.frames)
-- Validate the actual generated layout and schema for all supported classes.
for key in pairs(FS.TalentCatalogLoaders) do
    class=key; values={}
    local plan=assert(advisor:Catalog().builds[1])
    advisor:Data().selected=plan.id
    view:Render()
    assert(not v.state.error,key)
    local goals=assert(advisor:ValidatePlan(plan))
    assert(v.state.marks[plan.order[1]]=="next",key)
    local positions={}
    for _,button in ipairs(v.buttons) do if button.model then
        local node=button.model
        local mark=button.planMark
        assert((mark and mark.goal)==goals[node.id],key)
        if goals[node.id] then assert(mark.rim:IsShown() and mark.text:GetText()=="P"..goals[node.id]) end
        assert(type(node.icon)=="number" and node.icon>0 and button.icon:GetTexture()==node.icon)
        assert(node.row>=0 and node.row<7 and node.column>=0 and node.column<4)
        local spot=node.group*100+node.row*10+node.column
        assert(not positions[spot]); positions[spot]=true
        assert(button:GetParent()==v.groups[node.group] and button.row)
    end end
end
advisor:Data().selected=""
view:Close(); assert(not view:IsShown() and not view.events.events.TRAIT_NODE_CHANGED)
print("PASS: nine class trees, search, live ranks, staged edits, reset, undo, dual spec, stale confirmations, combat and reuse")

-- Undo only the settings in a build. A gear preference or layout edit made
-- after loading a talent-only bundle belongs to the player.
class="WARRIOR"
assert(advisor:Select(advisor:Catalog().builds[1].id))
local gear=FS.modules.GearAdvisor
advisor:Data().includeLayout=false
gear:Data().preset="Strength"
assert(advisor:SaveBundle("No layout"))
gear:Data().preset="Agility"
assert(advisor:UseBundle(advisor.profileSelected,false) and gear:Data().preset=="Strength")
local point={x=75,y=80,scale=1}
FS.db.layout.frames.Player=point
FS:SetModuleEnabled("GearAdvisor",false)
gear:Data().minimum=10
assert(advisor:UndoBundle())
assert(gear:Data().preset=="Agility" and gear:Data().minimum==10 and not FS:IsModuleEnabled("GearAdvisor"))
assert(FS.db.layout.frames.Player==point)
advisor:Data().includeLayout=true
assert(advisor:SaveBundle("With layout"))
FS.db.layout.frames.Player={x=8,y=30,scale=.9}
assert(advisor:UseBundle(advisor.profileSelected,true))
assert(FS.db.layout.frames.Player.x==75 and advisor:UndoBundle() and FS.db.layout.frames.Player.x==8)
print("PASS: talent profile undo restores only applied settings and respects later module and layout edits")
