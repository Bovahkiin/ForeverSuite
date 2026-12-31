local _,FS=...
local A,H,T=FS.modules.TalentAdvisor,FS.HUD,FS.Tools
local tabs={'Overview','Builds','Talents','Gear','Profiles','Compare'}
local function safe(s) return T:Text(s) end
-- Opening a form hides the advisor and detaches it from the Control Center.
-- Capture its origin before opening, so both Save and Cancel return there.
function A:AdvisorReturn()
    local inCenter=self.window and self.window.fsEmbeddedInConfig==true
    return function() A:ShowWindow(inCenter) end
end
function A:Form(title,fields,save,label)
    return FS.Extensions:Form(title,fields,save,label,self:AdvisorReturn(),'TalentAdvisor')
end
function A:ShowSource()
    local p=self:Selected(); if not p then return end
    local lines={p.name,FS.L.M_TALENTADVISOR_AUTHOR_2..safe(p.author),FS.L.M_TALENTADVISOR_TALENT_DATA..safe(p.version)}
    if p.origin=='guide' then
        lines[#lines+1]=FS.L.M_TALENTADVISOR_CHECKED..safe(p.checked); lines[#lines+1]=safe(p.orderKind)
        lines[#lines+1]=safe(p.source)
    else lines[#lines+1]=p.reviewedAt and FS.L.M_TALENTADVISOR_REVIEWED_LOCALLY_BY_YOU or FS.L.M_TALENTADVISOR_NOT_REVIEWED_LOCALLY end
    if p.origin~='guide' and (p.source or p.reference) then lines[#lines+1]=FS.L.M_TALENTADVISOR_GUIDE_REFERENCE..(p.source or p.reference) end
    if p.notes and p.notes~='' then lines[#lines+1]=''; lines[#lines+1]=p.notes end
    FS.Extensions:TextDialog(FS.L.M_TALENTADVISOR_BUILD_DETAILS,table.concat(lines,'\n'),true,nil,nil,self:AdvisorReturn(),nil,'TalentAdvisor')
end
function A:SaveForm()
    local p=self:Selected(); if not p then self:NewDraft();p=self:Selected() end
    if not p then return end
    return self:Form(FS.L.M_TALENTADVISOR_SAVE_TALENT_BUILD,{{label=FS.L.M_TALENTADVISOR_BUILD_NAME,value=p.name,limit=64},{label=FS.L.M_TALENTADVISOR_AUTHOR,value=p.origin=='guide' and T:Text(T:Call(UnitName,'player')) or p.author or '',limit=64},{label=FS.L.M_TALENTADVISOR_SHORT_NOTES,value=p.notes or '',limit=600}},
        function(name,author,notes) return A:SavePlan(name,author,notes) end,FS.L.M_TALENTADVISOR_SAVE_BUILD)
end
function A:ImportForm()
    return FS.Extensions:TextDialog(FS.L.M_TALENTADVISOR_IMPORT_TALENT_BUILD_OR_PROFILE,'',false,function(code)
        local value,why=A:DecodeShare(code); return value and code or nil,why or FS.L.M_TALENTADVISOR_VALID_BUILD_IMPORT_KEEPS_IT_IN
    end,function(code) return A:ImportShare(code) end,self:AdvisorReturn(),nil,'TalentAdvisor')
end
function A:ExportForm(profile)
    local code,why
    if profile then
        local p=self:Library().profiles[self.profileSelected]
        if p then code='FSTA1:'..FS.Extensions:Encode(p) else why=FS.L.M_TALENTADVISOR_SELECT_A_BUILD_PROFILE end
    else code,why=self:ExportPlan() end
    if not code then self.message=why;self:Refresh(); return end
    FS.Extensions:TextDialog(FS.L.M_TALENTADVISOR_SHARE_VIA_DISCORD_OR_COPY_TO,code,true,nil,nil,self:AdvisorReturn(),nil,'TalentAdvisor')
end
function A:CreateWindow()
    if self.window then return self.window end
    local f=CreateFrame('Frame','ForeverSuiteTalentAdvisor',UIParent,'BackdropTemplate'); self.window=f
    f.fsFontModule='TalentAdvisor';FS.Eclipse:Surface(f,'window');f:SetSize(980,760);f:SetPoint('CENTER');f:SetFrameStrata('DIALOG');f:SetClampedToScreen(true);f:EnableMouse(true)
    f:SetMovable(true);f:RegisterForDrag('LeftButton')
    f:SetScript('OnDragStart',function() if not f.fsEmbeddedInConfig and not InCombatLockdown() then f:StartMoving() end end)
    f:SetScript('OnDragStop',function() if not f.fsEmbeddedInConfig then f:StopMovingOrSizing() end end)
    f.logo=FS.Eclipse:Icon(f,FS.Eclipse:ModuleIcon('TalentAdvisor'),26);f.logo:SetPoint('TOPLEFT',24,-22)
    f.heading=H:Label(f,FS.L.M_TALENTADVISOR_TALENT_ADVISOR,62,-22,470)
    f.heading.fsFace=FS.boldFont; FS:ApplyFont(f.heading,20)
    f.control=H:Button(f,FS.L.M_TALENTADVISOR_CONTROL_CENTER,712,-20,244,function()
        if f.fsEmbeddedInConfig then FS:ClearEmbedded(true) else FS:ShowConfig() end
    end)
    FS.Eclipse:StyleButton(f.control,"Home")
    f.state=H:Label(f,'',24,-66,932);f.nav={}
    for i,tab in ipairs(tabs) do local name=tab;f.nav[i]=H:Button(f,name,24+(i-1)*157,-106,147,function() A.picking=nil;A.tab=name;A.page=1;A.message=nil;A:Refresh() end) end
    f.note=H:Label(f,'',24,-150,932)
    f.rows={}
    for i=1,6 do
        local b=H:Button(f,'',24,-190-(i-1)*50,932,function()
            local row=f.rows[i].row;if row and row.run then row.run() end
        end)
        b.fsLabel:SetJustifyH('LEFT');H:SetHelp(b,FS.L.M_TALENTADVISOR_CLICK_TO_SELECT);f.rows[i]=b
    end
    f.talentButtons={};f.treeLabels={}
    for g=1,3 do f.treeLabels[g]=H:Label(f,'',24+(g-1)*316,-192,300) end
    f.detail=H:Label(f,'',24,-510,932);f.message=H:Label(f,'',24,-552,932)
    f.actions={}
    for i=1,7 do f.actions[i]=H:Button(f,'',24+(i-1)%3*316,-606-math.floor((i-1)/3)*40,300,function()
        local action=A.actionList and A.actionList[i];if action and action.run then action.run();A:Refresh() end
    end) end
    f.previous=H:Button(f,FS.L.M_TALENTADVISOR_PREVIOUS,24,-714,150,function() A.page=math.max(1,(A.page or 1)-1);A:RenderAdvisor() end)
    f.page=H:Label(f,'',196,-720,460)
    f.next=H:Button(f,FS.L.M_TALENTADVISOR_NEXT,640,-714,150,function() A.page=(A.page or 1)+1;A:RenderAdvisor() end)
    f.close=H:Button(f,FS.L.M_TALENTADVISOR_CLOSE,808,-714,148,function()
        if f.fsEmbeddedInConfig then FS:ClearEmbedded(true) else f:Hide() end
    end)
    f.LayoutText=function() A:LayoutAdvisor() end
    f:HookScript('OnShow',function() A:SyncLifecycle() end);f:HookScript('OnHide',function() A:SyncLifecycle() end)
    UISpecialFrames[#UISpecialFrames+1]=f:GetName();f:Hide();FS.Layout:Register('Tool:TalentAdvisor',f,'Talent Advisor');return f
end
function A:LayoutAdvisor()
    local f=self.window;if not f then return end
    local function at(r,x,y) r:ClearAllPoints();r:SetPoint('TOPLEFT',x,-y) end
    f.control:SetText(f.fsEmbeddedInConfig and FS.Text.back or FS.L.M_TALENTADVISOR_CONTROL_CENTER)
    local header=math.max(44,H:TextHeight(f.heading,470,2)+12,H:FitButton(f.control,2)+8)
    local y=24+header;at(f.state,24,y);y=y+H:TextHeight(f.state,932,2)+14
    local nh=30;for _,b in ipairs(f.nav) do nh=math.max(nh,H:FitButton(b,2)) end
    for i,b in ipairs(f.nav) do at(b,24+(i-1)*157,y);b:SetHeight(nh) end;y=y+nh+14
    at(f.note,24,y);y=y+H:TextHeight(f.note,932,2)+14
    if self.comparing then
        y=self:LayoutComparison(f,y,at)
    elseif self.tab=='Talents' then
        for g,label in ipairs(f.treeLabels) do at(label,24+(g-1)*316,y) end;y=y+38
        for id,b in pairs(f.talentButtons) do
            if b:IsShown() then local n=b.talent;at(b,32+(n.group-1)*316+n.column*72,y+n.row*55) end
        end
        y=y+7*55+10
    else
        for _,b in ipairs(f.rows) do if b:IsShown() then at(b,24,y);y=y+H:FitButton(b,2,38)+8 end end
    end
    at(f.detail,24,y);y=y+H:TextHeight(f.detail,932,3)+12
    at(f.message,24,y);y=y+H:TextHeight(f.message,932,2)+12
    local max=30;local count=0
    for _,b in ipairs(f.actions) do if b:IsShown() then max=math.max(max,H:FitButton(b,2));count=count+1 end end
    for i,b in ipairs(f.actions) do if b:IsShown() then at(b,24+(i-1)%3*316,y+math.floor((i-1)/3)*(max+8));b:SetHeight(max) end end
    y=y+math.ceil(count/3)*(max+8)+14
    for i,b in ipairs({f.previous,f.next,f.close}) do at(b,({24,640,808})[i],y) end
    at(f.page,196,y+6);local fh=30;for _,b in ipairs({f.previous,f.next,f.close}) do fh=math.max(fh,H:FitButton(b,2)) end
    f:SetHeight(y+fh+24)
    if f.fsEmbeddedInConfig then
        if f:IsShown() and FS.window.embeddedPage==f then FS:LayoutConfigText() end
    else
        local saved=FS.db.layout.frames['Tool:TalentAdvisor']
        f:SetScale(math.min(saved and saved.scale or 1,(UIParent:GetWidth()-32)/980,(UIParent:GetHeight()-32)/f:GetHeight()))
    end
end
function A:DrawTalents()
    local f=self.window;local c=self:Catalog();if not c then return end
    local p=self:Selected();local target=p and self:Ranks(p.order) or {};local nextID=self:NextPoint()
    for g,label in ipairs(f.treeLabels) do label:SetText(c.groups[g]);label:Show() end
    for id,n in pairs(c.nodes) do
        local b=f.talentButtons[id]
        if not b then
            b=CreateFrame('Button',nil,f,'BackdropTemplate');H:Skin(b);b:SetSize(48,48);b:RegisterForClicks('LeftButtonUp','RightButtonUp')
            b.icon=b:CreateTexture(nil,'ARTWORK');b.icon:SetPoint('TOPLEFT',3,-3);b.icon:SetPoint('BOTTOMRIGHT',-3,3)
            b.rank=H:Label(b,'',0,-32,48);b.rank:SetJustifyH('CENTER');FS:ApplyFont(b.rank,11,'OUTLINE')
            b.talent=n;b:SetScript('OnClick',function(_,button)
                A:EditTalent(id,button=='RightButton',T:Call(IsShiftKeyDown)==true);A:Refresh()
            end)
            b:SetScript('OnEnter',function()
                local active=A:Selected();local target=active and A:Ranks(active.order) or {}
                GameTooltip:SetOwner(b,'ANCHOR_RIGHT');GameTooltip:AddLine(n.name)
                GameTooltip:AddLine(FS.L.M_TALENTADVISOR_LEARNED_2..(A.currentReady and (A.current[id] or 0) or '?')..FS.L.M_TALENTADVISOR_PLANNED..(target[id] or 0)..FS.L.M_TALENTADVISOR_MAX..n.max,1,1,1,true)
                if n.gate>0 then GameTooltip:AddLine(FS.L.M_TALENTADVISOR_REQUIRES..n.gate..FS.L.M_TALENTADVISOR_POINTS_IN..c.groups[n.group],.8,.8,.8,true) end
                if n.pre~=0 then GameTooltip:AddLine(FS.L.M_TALENTADVISOR_REQUIRES..n.preRank..FS.L.M_TALENTADVISOR_RANKS_IN..c.nodes[n.pre].name,.8,.8,.8,true) end
                if target[id] then GameTooltip:AddLine(A:TalentReason(active,id,target),.5,.85,1,true) end
                local desc=T:Text(T:Call(C_Spell and C_Spell.GetSpellDescription,n.spells[target[id]] or n.spells[1]));if desc~='' then GameTooltip:AddLine(desc,1,1,1,true) end
                GameTooltip:AddLine(FS.L.M_TALENTADVISOR_LEFT_CLICK_PLAN_A_POINT_RIGHT,.5,.85,1,true);GameTooltip:Show()
            end);b:SetScript('OnLeave',function() GameTooltip:Hide() end)
            f.talentButtons[id]=b
        end
        local spell=n.spells[target[id]] or n.spells[1]
        local texture=H:SpellTexture(spell,nil,n.icon)
        if texture~=b.spellTexture then b.icon:SetTexture(texture); b.spellTexture=texture end
        b.rank:SetText((self.currentReady and (self.current[id] or 0) or '?')..' > '..(target[id] or 0))
        b.icon:SetDesaturated(not target[id])
        local palette=FS.Themes:Palette()
        local border=nextID==id and palette.secondary or p and p.optional and p.optional[id] and palette.border or palette.accent
        b:SetBackdropBorderColor(unpack(border))
        b:Show()
    end
end
function A:RenderAdvisor()
    local f=self.window;if not f or not f:IsShown() then return end
    self.tab=self.tab or 'Overview';self.page=self.page or 1
    for i,b in ipairs(f.nav) do FS.Eclipse:Selected(b,tabs[i]==self.tab) end
    local c=self:Catalog();local p=self:Selected();local rows,actions={},{}
    local function add(label,run) rows[#rows+1]={text=label,run=run} end
    local function action(label,run,enabled,switch) actions[#actions+1]={label=label,run=run,enabled=enabled~=false,switch=switch} end
    f.state:SetText((c and c.class or FS.L.M_TALENTADVISOR_UNSUPPORTED_CLASS)..'  |  '..(p and p.name or FS.L.M_TALENTADVISOR_CHOOSE_A_BUILD)..'  |  '..(self.currentReady and ((self.currentSpent or 0)..FS.L.M_TALENTADVISOR_LEARNED..(self.available or 0)..FS.L.M_TALENTADVISOR_UNSPENT_POINTS) or FS.L.M_TALENTADVISOR_LIVE_TALENTS_UNAVAILABLE))
    for _,b in ipairs(f.rows) do b:Hide() end;for _,b in pairs(f.talentButtons) do b:Hide() end;for _,l in ipairs(f.treeLabels) do l:Hide() end
    self.comparing=nil
    if f.columns then
        for _,col in ipairs(f.columns) do col.header:Hide();for _,b in ipairs(col) do b:Hide();b.node=nil end end
    end
    f.detail:SetText('');f.note:SetText('')
    if not c then add(FS.L.M_TALENTADVISOR_THIS_CLASS_IS_NOT_AVAILABLE_IN)
    elseif self.tab=='Compare' then self:ComparePlans(f,c,rows,action)
    elseif self.tab=='Overview' then
        f.note:SetText(FS.L.M_TALENTADVISOR_YOUR_NEXT_POINT_AND_THE_DIFFERENCES)
        local id,reason=self:NextPoint();add(id and (FS.L.M_TALENTADVISOR_NEXT_POINT..c.nodes[id].name..(self.available>0 and FS.L.M_TALENTADVISOR_POINT_AVAILABLE or FS.L.M_TALENTADVISOR_WHEN_YOU_EARN_A_POINT)) or (reason or FS.L.M_TALENTADVISOR_CHOOSE_A_BUILD_AND_READ_YOUR))
        if p then
            local target,why=self:ValidatePlan(p)
            if target then
                if id then
                    f.detail:SetText(self:TalentReason(p,id,target,(self.current[id] or 0)+1))
                    rows[1].run=function() A:ExplainNext(p,id,target) end
                    rows[1].text=rows[1].text..'   |   Why this point?'
                end
                local differences=0;for nid in pairs(c.nodes) do if (self.current[nid] or 0)~=(target[nid] or 0) then differences=differences+1 end end
                add(#p.order..FS.L.M_TALENTADVISOR_PLANNED_POINTS..p.goal..'  |  '..(self.currentReady and differences..FS.L.M_TALENTADVISOR_DIFFERING_TALENTS or FS.L.M_TALENTADVISOR_READ_CURRENT_TALENTS_TO_COMPARE),function() A.tab='Talents';A:Refresh() end)
                add(FS.L.M_TALENTADVISOR_GEAR_SCALE_2..p.scale..FS.L.M_TALENTADVISOR_STARTER_ESTIMATE,function() A.tab='Gear';A:Refresh() end)
                add(FS.L.M_TALENTADVISOR_SOURCE..(p.origin=='guide' and FS.L.M_TALENTADVISOR_ICY_VEINS_2 or p.origin=='community' and 'Community' or FS.L.M_TALENTADVISOR_YOUR_BUILD)..'  |  '..safe(p.author),function() A:ShowSource() end)
            else add(why) end
        end
        action(FS.L.M_TALENTADVISOR_CHOOSE_BUILD,function() A.tab='Builds';A.page=1 end)
        action(FS.L.M_TALENTADVISOR_REFRESH_LIVE_TALENTS,function() A.dirty=true end)
        action(FS.L.M_TALENTADVISOR_OPEN_GAME_TALENTS,function() A:OpenGameTalents() end)
        action(FS.L.M_TALENTADVISOR_SAVE_VARIATION,function() A:SaveForm() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_BUILD_DETAILS,function() A:ShowSource() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_COMPARE_POINT_ORDER,function() A:ShowPointOrder() end,p~=nil)
    elseif self.tab=='Builds' then
        f.note:SetText(self:Data().goal..FS.L.M_TALENTADVISOR_ACTIVITIES..self:Data().library..FS.L.M_TALENTADVISOR_SOURCES_CLICK_A_BUILD_TO_SELECT)
        local entries=self:Builds();table.sort(entries,function(a,b)return a.name<b.name end)
        for _,b in ipairs(entries) do
            local d=self:Data();local activity=d.goal=='All' or b.goal==d.goal or b.goal=='PvE' and (d.goal=='Dungeons' or d.goal=='Raids')
            local library=d.library=='All' or d.library=='Guides' and b.origin=='guide' or d.library=='My builds' and b.origin=='personal' or d.library=='Community' and b.origin=='community'
            if activity and library then local id=b.id
                local status=b.origin=='guide' and FS.L.M_TALENTADVISOR_ICY_VEINS..safe(b.checked) or b.origin=='community' and (b.reviewedAt and FS.L.M_TALENTADVISOR_REVIEWED_BY_YOU or FS.L.M_TALENTADVISOR_NOT_REVIEWED) or 'Personal'
                add(b.name..'  |  '..#b.order..FS.L.M_TALENTADVISOR_POINTS..status,function()
                    -- Select refreshes immediately, including the scroll range.
                    local page=A.page; A.tab='Overview'; A.page=1
                    if not A:Select(id) then A.tab='Builds'; A.page=page; A:RenderAdvisor() end
                end)
            end
        end
        action(FS.L.M_TALENTADVISOR_ACTIVITY_2..self:Data().goal,function() A:Cycle('goal') end)
        action(FS.L.M_TALENTADVISOR_LIBRARY..self:Data().library,function() A:Cycle('library') end)
        action(FS.L.M_TALENTADVISOR_NEW_BUILD,function() A:NewDraft() end)
        action(FS.L.M_TALENTADVISOR_IMPORT_SHARED_BUILD,function() A:ImportForm() end)
        action(FS.L.M_TALENTADVISOR_SHARE_SELECTED_BUILD,function() A:ExportForm() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_MARK_REVIEWED_BY_ME,function() A:ReviewBuild() end,p and p.origin=='community')
        if p and p.id and self:Library().builds[p.id] then action(FS.L.M_TALENTADVISOR_DELETE_SAVED_BUILD,function()
            local id=p.id
            A:Form(FS.L.M_TALENTADVISOR_DELETE..p.name..'?',{},function()
                if not FS.Hub:Writable() then return false,FS.L.M_TALENTADVISOR_CHARACTER_DATA_IS_READ_ONLY end
                A:Library().builds[id]=nil;A:Data().selected='';A.draft=nil;A.gearWeights=nil;return true
            end,FS.L.M_TALENTADVISOR_DELETE_BUILD)
        end) end
    elseif self.tab=='Talents' then
        f.note:SetText(FS.L.M_TALENTADVISOR_LEARNED_PLANNED_LEFT_CLICK_ADDS_RIGHT)
        self:DrawTalents();f.detail:SetText(p and (#p.order..FS.L.M_TALENTADVISOR_51_PLANNED_POINTS..safe(p.orderKind)..FS.L.M_TALENTADVISOR_CHANGES_ARE_A_DRAFT_UNTIL_SAVED) or FS.L.M_TALENTADVISOR_START_A_DRAFT_OR_CHOOSE_A)
        action(FS.L.M_TALENTADVISOR_SAVE_BUILD,function() A:SaveForm() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_POINT_BY_POINT_ROUTE,function() A:ShowPointOrder() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_DISCARD_DRAFT,function() A.draft=nil;A.gearWeights=nil end,self.draft~=nil)
        action(FS.L.M_TALENTADVISOR_ACTIVITY_2..(p and p.goal or 'Leveling'),function() A:CycleDraftGoal() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_STAT_SCALE..(p and p.scale or 'Caster'),function() A:CycleDraftScale() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_OPEN_GAME_TALENTS,function() A:OpenGameTalents() end)
    elseif self.tab=='Gear' then
        f.note:SetText(FS.L.M_TALENTADVISOR_SELECTING_A_BUILD_AUTOMATICALLY_UPDATES_GEAR)
        if p then
            add(FS.L.M_TALENTADVISOR_SELECTED_PLAN..p.name..FS.L.M_TALENTADVISOR_ROLE_SCALE..p.scale)
            if p.priority and #p.priority>0 then add(FS.L.M_TALENTADVISOR_ICY_VEINS_STAT_PRIORITY..table.concat(p.priority,' > ')) end
            local weights=self:GearWeights()
            if type(weights)=='table' then
                local ranked={}
                for stat,val in pairs(weights) do if type(val)=='number' and val>0 then ranked[#ranked+1]={stat=stat,val=val} end end
                table.sort(ranked,function(a,b) if a.val~=b.val then return a.val>b.val end; return a.stat<b.stat end)
                local parts={}
                for i=1,math.min(6,#ranked) do parts[#parts+1]=ranked[i].stat..' '..ranked[i].val end
                if #parts>0 then add(FS.L.M_TALENTADVISOR_ACTIVE_WEIGHTS..table.concat(parts,', ')) end
            end
            local notes=self:GearNotes();for _,line in ipairs(notes) do add(line) end
            local gd=FS.modules.GearAdvisor:Data()
            add(gd.preset=='Custom' and FS.L.M_TALENTADVISOR_YOUR_CUSTOM_STAT_WEIGHTS_ARE_PRESERVED or (gd.preset=='Auto' and gd.talentBuild and FS.L.M_TALENTADVISOR_GEAR_ADVISOR_AND_GEAR_PLANNER_ARE or FS.L.M_TALENTADVISOR_CLICK_LINK_GEAR_ADVISOR_TO_SWITCH))
        else add(FS.L.M_TALENTADVISOR_CHOOSE_A_TALENT_BUILD_BEFORE_LINKING) end
        action(FS.L.M_TALENTADVISOR_LINK_GEAR_ADVISOR,function() local ok,why=A:LinkGear();if not ok then A.message=why end end,p~=nil)
        action(FS.L.M_TALENTADVISOR_OPEN_GEAR_ADVISOR,function() FS.modules.GearAdvisor:ShowWindow() end)
        action(FS.L.M_TALENTADVISOR_OPEN_GEAR_PLANNER,function() FS.modules.Workbench:Choose('Gear Planner') end)
        action(FS.L.M_TALENTADVISOR_BUILD_ABILITIES,function() A:ShowAbilities() end,p~=nil)
        action(FS.L.M_TALENTADVISOR_KEY_BINDINGS,function() FS.modules.Bindings:ShowWindow() end)
        action(FS.L.M_TALENTADVISOR_BUILD_DETAILS,function() A:ShowSource() end,p~=nil)
    elseif self.tab=='Profiles' then
        f.note:SetText(FS.L.M_TALENTADVISOR_A_BUILD_PROFILE_COMBINES_A_TALENT)
        for id,b in pairs(self:Library().profiles) do if type(b)=='table' and b.plan and b.plan.class==c.class then local key=id;add((id==self.profileSelected and '> ' or '')..b.name..(b.layout and FS.L.M_TALENTADVISOR_INCLUDES_LAYOUT or ''),function() A.profileSelected=key; A:RenderAdvisor() end) end end
        table.sort(rows,function(a,b)return a.text<b.text end)
        action(FS.L.M_TALENTADVISOR_SAVE_BUILD_PROFILE,function() A:Form(FS.L.M_TALENTADVISOR_SAVE_BUILD_PROFILE,{{label=FS.L.M_TALENTADVISOR_PROFILE_NAME,value=p and p.name or FS.L.M_TALENTADVISOR_MY_BUILD,limit=64}},function(name) return A:SaveBundle(name) end,FS.L.M_TALENTADVISOR_SAVE_PROFILE) end,p~=nil)
        action(FS.L.M_TALENTADVISOR_PREVIEW_LOAD,function() A:PreviewBundle() end,self.profileSelected~=nil)
        action(FS.L.M_TALENTADVISOR_UNDO_PROFILE_LOAD,function() A:UndoBundle() end,self.bundleUndo~=nil)
        action(FS.L.M_TALENTADVISOR_INCLUDE_LAYOUT:gsub(":%s*$",""),function() A:Data().includeLayout=not A:Data().includeLayout end,true,self:Data().includeLayout==true)
        action(FS.L.M_TALENTADVISOR_SHARE_PROFILE,function() A:ExportForm(true) end,self.profileSelected~=nil)
        action(FS.L.M_TALENTADVISOR_IMPORT_BUILD_PROFILE,function() A:ImportForm() end)
        if self.profileSelected and self:Library().profiles[self.profileSelected] then action(FS.L.M_TALENTADVISOR_DELETE_BUILD_PROFILE,function()
            local id=A.profileSelected
            A:Form(FS.L.M_TALENTADVISOR_DELETE_THIS_BUILD_PROFILE,{},function()
                if not FS.Hub:Writable() then return false,FS.L.M_TALENTADVISOR_CHARACTER_DATA_IS_READ_ONLY end
                A:Library().profiles[id]=nil;if A:Data().activeBundle==id then A:Data().activeBundle='' end;A.profileSelected=nil;A.gearWeights=nil;return true
            end,FS.L.M_TALENTADVISOR_DELETE_PROFILE)
        end) end
    end
    local pages=math.max(1,math.ceil(#rows/6));self.page=math.max(1,math.min(pages,self.page))
    for i,b in ipairs(f.rows) do local row=not self.comparing and rows[(self.page-1)*6+i] or nil;b.row=row
        if row then
            local selected=row.text:sub(1,2)=="> "
            b:SetText(selected and row.text:sub(3) or row.text); b:SetEnabled(row.run~=nil)
            FS.Eclipse:Selected(b,selected)
            b:Show(); H:SetHelp(b,row.text)
        end
    end
    if self.comparing then self:DrawComparison(f,rows) end
    if #rows==0 and self.tab~='Talents' and self.tab~='Compare' then f.detail:SetText(FS.L.M_TALENTADVISOR_NO_ENTRIES_IN_THIS_VIEW_CHANGE) end
    self.actionList=actions
    for i,b in ipairs(f.actions) do
        local item=actions[i]
        b:SetShown(item~=nil)
        if item then b:SetText(item.label); b:SetEnabled(item.enabled); FS.Eclipse:Toggle(b,item.switch) end
    end
    f.message:SetText(self.message or (self.tab~='Compare' and not self.currentReady and self.currentError) or '')
    f.previous:SetEnabled(self.page>1);f.next:SetEnabled(self.page<pages);f.page:SetText(self.tab..'  |  '..self.page..' / '..pages)
    self:LayoutAdvisor()
end
function A:ShowAbilities()
    local p=self:Selected();local c=self:Catalog();if not p or not c then return end
    local lines={p.name,FS.L.M_TALENTADVISOR_ACTIVE_TALENTS_IN_THIS_PLAN_VISIT}
    local names={}
    for id in pairs(self:Ranks(p.order)) do
        local n=c.nodes[id];local spell=n.spells[1]
        if T:Call(C_Spell and C_Spell.IsSpellPassive,spell)==false then
            local known=T:Call(IsPlayerSpell,spell)
            names[#names+1]=n.name..' | '..(known==true and 'Learned' or known==false and FS.L.M_TALENTADVISOR_NOT_LEARNED or FS.L.M_TALENTADVISOR_CHECK_SPELLBOOK)..FS.L.M_TALENTADVISOR_SPELL..spell
        end
    end
    table.sort(names);for _,name in ipairs(names) do lines[#lines+1]=name end
    if #names==0 then lines[#lines+1]=FS.L.M_TALENTADVISOR_ACTIVE_TALENT_SPELL_INFORMATION_IS_NOT end
    FS.Extensions:TextDialog(FS.L.M_TALENTADVISOR_BUILD_ABILITIES,table.concat(lines,'\n'),true,nil,nil,self:AdvisorReturn(),nil,'TalentAdvisor')
end
function A:Cycle(key)
    if not self:Allowed() then return end
    for _,option in ipairs(self.options) do if option.key==key then
        for i,v in ipairs(option.values) do if self:Data()[key]==v then self:Data()[key]=option.values[i%#option.values+1];break end end
    end end;self.page=1
end
function A:CycleDraftGoal()
    if not self:Allowed() then return end
    local p=self:Selected();if not p then return end
    local values={'Leveling','Dungeons','Raids','PvP'};local next=1;for i,v in ipairs(values) do if p.goal==v then next=i%#values+1 end end
    self.draft=self:AsDraft(p);self.draft.goal=values[next];self.gearWeights=nil
end
function A:CycleDraftScale()
    if not self:Allowed() then return end
    local p=self:Selected();if not p then return end
    local values={'Strength','Agility','Caster','Healer','Tank'};local next=1;for i,v in ipairs(values) do if p.scale==v then next=i%#values+1 end end
    self.draft=self:AsDraft(p);self.draft.scale=values[next];self.draft.priority=nil;self.draft.weights=nil;self.gearWeights=nil
end
function A:ShowPointOrder()
    local p=self:Selected();local c=self:Catalog();if not p or not c then return end
    local lines={p.name,safe(p.orderKind),FS.L.M_TALENTADVISOR_LEVEL_ESTIMATES_USE_EARNED_LIVE_POINTS}
    local ranks={};local level=T:Call(UnitLevel,'player') or 1
    local budget=self.currentReady and ((self.currentSpent or 0)+(self.available or 0)) or math.max(0,level-9)
    for i,id in ipairs(p.order) do
        ranks[id]=(ranks[id] or 0)+1;local expected=math.max(5,level+i-budget)
        lines[#lines+1]=string.format(FS.L.M_TALENTADVISOR_02D_LEVEL_D_S_D_D,i,expected,c.nodes[id].name,ranks[id],c.nodes[id].max,p.optional and p.optional[id] and FS.L.M_TALENTADVISOR_FLEXIBLE or '')
    end
    FS.Extensions:TextDialog(FS.L.M_TALENTADVISOR_TALENT_LEVELING_ROUTE,table.concat(lines,'\n'),true,nil,nil,self:AdvisorReturn(),nil,'TalentAdvisor')
end
function A:PreviewBundle()
    local b=self:Library().profiles[self.profileSelected];if not b then return end
    local id=self.profileSelected
    self:Form(FS.L.M_TALENTADVISOR_LOAD..b.name..'? '..#b.plan.order..FS.L.M_TALENTADVISOR_PLANNED_TALENTS..b.gear.preset..FS.L.M_TALENTADVISOR_GEAR_SCALE..(b.layout and FS.L.M_TALENTADVISOR_SAVED_LAYOUT or ''),{},
        function() return A:UseBundle(id,b.layout~=nil) end,FS.L.M_TALENTADVISOR_LOAD_BUILD_PROFILE)
end
function A:OpenGameTalents()
    if not self:Allowed() then return end
    if FS.GamePanels:Show("Talents") then return end
    local load=C_AddOns and C_AddOns.LoadAddOn or LoadAddOn;T:Call(load,'Blizzard_PlayerSpells')
    local frame=PlayerSpellsFrame
    local tab=PlayerSpellsUtil and PlayerSpellsUtil.FrameTabs and PlayerSpellsUtil.FrameTabs.ClassTalents
    if frame and tab and type(frame.TrySetTab)=='function' then
        if not T:Call(frame.TrySetTab,frame,tab) then self.message=FS.L.M_TALENTADVISOR_THE_GAME_TALENTS_TAB_IS_NOT;return end
        FS:CloseOtherWindows(frame)
        if ShowUIPanel then ShowUIPanel(frame) else frame:Show() end
    else self.message=FS.L.M_TALENTADVISOR_OPEN_THE_GAME_TALENTS_WINDOW_USING end
end
function A:ShowWindow(inCenter)
    if not self:Allowed() then return end
    local f=self:CreateWindow()
    if FS:UseToolPage(f,inCenter) then
        if not FS:ShowToolPage(f,self.title) then return end
    else
        FS:CloseOtherWindows(f);f:Show()
    end
    self.dirty=true;self:Refresh()
end

-- Native Talents integration is decorative only. The game owns all talent input.
function A:NativeVisible()
    local f=self.nativeFrame
    return f and not (f.IsForbidden and f:IsForbidden()) and f:IsShown()
end
function A:HideNativeHints()
    for _,hint in pairs(self.nativeHints or {}) do hint:Hide();hint.nodeID=nil end
end
function A:InstallNative()
    if not FS.initialized or not FS:IsModuleEnabled(self.name) then return end
    local root=PlayerSpellsFrame;local f=root and root.TalentsFrame
    if not f or (f.IsForbidden and f:IsForbidden()) then return end
    if self.nativeFrame~=f then
        if self.nativeFrame and self.nativeFrame.fsAdvisorButton then self.nativeFrame.fsAdvisorButton:Hide() end
        self:HideNativeHints();self.nativeFrame=f
    end
    if f.fsAdvisorHooked or InCombatLockdown() then return end
    f.fsAdvisorHooked=true
    local function queue() if FS:IsModuleEnabled(A.name) then A:Event('NATIVE_TALENTS') end end
    f:HookScript('OnShow',queue)
    f:HookScript('OnHide',function()
        if f.fsAdvisorButton then f.fsAdvisorButton:Hide() end
        A:HideNativeHints()
    end)
    for _,method in ipairs({'UpdateAllButtons','InstantiateTalentButton','RefreshConfigID','UpdateInspecting','UpdateTreeCurrencyInfo'}) do
        if type(f[method])=='function' then hooksecurefunc(f,method,queue) end
    end
    if not f.fsAdvisorButton then
        -- The native talent canvas has high-level input layers. Keep this
        -- header control on the window root, above those layers and outside
        -- the talent canvas's hit-test/clipping hierarchy.
        local b=H:Button(root,FS.L.M_TALENTADVISOR_TALENT_ADVISOR,0,0,184,function()
            if not A:Selected() then A.tab='Builds';A.page=1 end
            A:ShowWindow()
        end)
        f.fsAdvisorButton=b;b.fsSuiteStyle=true;b.fsFontModule='TalentAdvisor';b.fsLabel.fsSuiteStyle=true
        b:SetFrameStrata('DIALOG');b:EnableMouse(true);b:RegisterForClicks('LeftButtonUp')
        b:ClearAllPoints()
        b:SetPoint('TOPLEFT',root,'TOPLEFT',184,-4)
        H:FitButton(b,2,28)
        f.fsAdvisorPlan=H:Label(b,'',0,0,270);f.fsAdvisorPlan.fsSuiteStyle=true;f.fsAdvisorPlan.fsFontModule='TalentAdvisor'
        f.fsAdvisorPlan:SetWordWrap(false)
        f.fsAdvisorPlan:ClearAllPoints()
        if f.TabSystem then f.fsAdvisorPlan:SetPoint('LEFT',f.TabSystem,'RIGHT',16,0)
        else f.fsAdvisorPlan:SetPoint('TOPLEFT',f,'TOPLEFT',420,0) end
    end
    self:RefreshNative()
end
function A:NativeHint(node)
    self.nativeHints=self.nativeHints or setmetatable({},{__mode='k'})
    local hint=self.nativeHints[node]
    if hint then return hint end
    if InCombatLockdown() then return end
    hint=CreateFrame('Frame',nil,node);hint.fsSuiteStyle=true;hint.ignoreInLayout=true;hint:EnableMouse(false)
    hint:SetPoint('TOPLEFT',node,'TOPLEFT',-3,3);hint:SetPoint('BOTTOMRIGHT',node,'BOTTOMRIGHT',3,-3)
    hint.edges={}
    for i=1,4 do local edge=hint:CreateTexture(nil,'OVERLAY');edge.fsSuiteStyle=true;hint.edges[i]=edge end
    local top,bottom,left,right=unpack(hint.edges)
    top:SetPoint('TOPLEFT');top:SetPoint('TOPRIGHT');top:SetHeight(3)
    bottom:SetPoint('BOTTOMLEFT');bottom:SetPoint('BOTTOMRIGHT');bottom:SetHeight(3)
    left:SetPoint('TOPLEFT');left:SetPoint('BOTTOMLEFT');left:SetWidth(3)
    right:SetPoint('TOPRIGHT');right:SetPoint('BOTTOMRIGHT');right:SetWidth(3)
    hint.rank=H:Label(hint,'',0,0,30);hint.rank.fsSuiteStyle=true;hint.rank:ClearAllPoints()
    hint.rank:SetPoint('BOTTOMLEFT',hint,'TOPLEFT',0,0);FS:ApplyFont(hint.rank,10,'OUTLINE')
    hint:Hide();self.nativeHints[node]=hint;return hint
end
-- Both talent windows use the same meaning and colors. Without a trusted
-- committed rank, only mark what the player planned, never completion.
A.highlightColors={next={1,.8,.12},matched={.2,.85,.4},flexible={.72,.42,1},planned={.15,.75,1}}
function A:HighlightKind(id,goal,nextID,current,optional)
    if id==nextID then return "next" end
    if current and current>=goal then return "matched" end
    if optional and optional[id] then return "flexible" end
    return "planned"
end
function A:RefreshNative()
    local f=self.nativeFrame;if not f then return end
    self:HideNativeHints()
    local enabled=FS.initialized and FS:IsModuleEnabled(self.name) and self:NativeVisible()
    if not f.fsAdvisorButton then return end
    local b=f.fsAdvisorButton;b:SetShown(enabled);f.fsAdvisorPlan:SetShown(enabled)
    if not enabled then return end
    local level=0
    for _,owner in ipairs({PlayerSpellsFrame,f,f.TabSystem,f.SearchBox}) do
        local value=T:Call(owner.GetFrameLevel,owner);if T:Number(value) then level=math.max(level,value) end
    end
    if not InCombatLockdown() then b:SetFrameLevel(level+30) end
    b:SetEnabled(not InCombatLockdown() and not FS.databaseReadOnly and not FS.modules.Vendor.busy)
    if InCombatLockdown() then return end
    local context=FS.Context and FS.Context.hosts[PlayerSpellsFrame]
    b:ClearAllPoints()
    if context and context.button then b:SetPoint('LEFT',context.button,'RIGHT',8,0)
    else b:SetPoint('TOPLEFT',PlayerSpellsFrame,'TOPLEFT',184,-4) end
    H:FitButton(b,2,28);H:TextHeight(f.fsAdvisorPlan,270,1)
    local p=self:Selected();local c=self:Catalog();local ranks=p and self:ValidatePlan(p)
    local inspect=T:Call(f.IsInspecting,f)==true
    local viewed=T:Call(f.GetConfigID,f)
    local active=self.currentReady and T:Number(viewed) and viewed==self.currentConfig
    local nextID=active and self:NextPoint() or nil
    f.fsAdvisorPlan:SetText(p and (FS.L.M_TALENTADVISOR_FOLLOWING..p.name) or FS.L.M_TALENTADVISOR_CHOOSE_A_BUILD)
    H:SetHelp(f.fsAdvisorPlan,p and p.name or FS.L.M_TALENTADVISOR_OPEN_TALENT_ADVISOR_TO_CHOOSE_A)
    if f.fsAdvisorPlan.fsHelpFrame then f.fsAdvisorPlan.fsHelpFrame.fsSuiteStyle=true end
    H:SetHelp(b,FS.L.M_TALENTADVISOR_CHOOSE_OR_EDIT_YOUR_TALENT_PLAN)
    if inspect then f.fsAdvisorPlan:SetText(FS.L.M_TALENTADVISOR_YOUR_BUILD_IS_HIDDEN_WHILE_INSPECTING);return end
    if not ranks or not c or not self:Data().nativeHighlights then return end
    if self.currentError and (self.currentError:find('catalog',1,true) or self.currentError:find('Update ForeverSuite',1,true)) then
        f.fsAdvisorPlan:SetText(FS.L.M_TALENTADVISOR_UPDATE_TALENT_DATA_BEFORE_FOLLOWING_THIS);return
    end
    if not active then
        f.fsAdvisorPlan:SetText(self.currentReady and viewed~=self.currentConfig and FS.L.M_TALENTADVISOR_PLAN_ONLY_VIEWED_TALENTS_ARE_INACTIVE or FS.L.M_TALENTADVISOR_PLAN_ONLY_LIVE_TALENTS_UNAVAILABLE)
        H:SetHelp(f.fsAdvisorPlan,p.name..'\n'..(self.currentError or FS.L.M_TALENTADVISOR_SELECT_THE_ACTIVE_TALENT_GROUP_TO))
    end
    for id,rank in pairs(ranks) do
        local node=T:Call(f.GetTalentButtonByNodeID,f,id) or type(f.nodeIDToButton)=='table' and f.nodeIDToButton[id]
        if node and node.IsShown and node:IsShown() and not (node.IsForbidden and node:IsForbidden()) then
            local hint=self:NativeHint(node)
            if hint then
                local kind=self:HighlightKind(id,rank,nextID,active and self.current[id],p.optional)
                local color=self.highlightColors[kind]
                local level=T:Call(node.GetFrameLevel,node);if T:Number(level) then hint:SetFrameLevel(level+12) end
                for _,edge in ipairs(hint.edges) do edge:SetColorTexture(color[1],color[2],color[3],1) end
                hint.nodeID=id;hint.kind=kind
                hint.rank:SetText('P'..rank);hint.rank:SetTextColor(color[1],color[2],color[3],1);hint:Show()
            end
        end
    end
end
