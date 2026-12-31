local _,FS=...
local A,T=FS.modules.TalentAdvisor,FS.Tools
local function text(s,limit,empty)
    return type(s)=='string' and #s<=limit and (empty or #s>0) and not s:find('[|%c]')
end
local function bounded(t,limit)
    if type(t)~='table' then return false end
    local count=0; for _ in pairs(t) do count=count+1; if count>limit then return false end end; return true
end
function A:CleanPlan(p)
    local valid,why=self:ValidatePlan(p); if not valid then return nil,why end
    if not text(p.name,64) or not text(p.author or '',64,true) or not text(p.notes or '',600,true) then return nil,FS.L.M_TALENTADVISOR_INVALID_BUILD_NAME_AUTHOR_OR_NOTES end
    local allowedGoal={Leveling=true,Dungeons=true,Raids=true,PvP=true,PvE=true}
    if not allowedGoal[p.goal] or not FS.modules.GearAdvisor.presets[p.scale] then return nil,FS.L.M_TALENTADVISOR_CHOOSE_A_SUPPORTED_ACTIVITY_AND_STAT end
    if not bounded(p.optional or {},64) then return nil,FS.L.M_TALENTADVISOR_TOO_MANY_FLEXIBLE_TALENTS end
    local out={name=p.name,author=p.author or '',notes=p.notes or '',class=p.class,version=self:Catalog().version,goal=p.goal,scale=p.scale,
        order=self.Copy(p.order),optional={}}
    local reference=p.source or p.reference
    if reference then
        if not text(reference,240) or not reference:match('^https://www%.icy%-veins%.com/wow%-forever/[%w%-%/]+$') then return nil,FS.L.M_TALENTADVISOR_INVALID_GUIDE_REFERENCE end
        out.reference=reference
    end
    if p.priority then
        if type(p.priority)~='table' or #p.priority>20 then return nil,FS.L.M_TALENTADVISOR_INVALID_STAT_PRIORITIES end
        out.priority={};local count=0
        for index,label in pairs(p.priority) do
            count=count+1;if not T:Number(index) or index%1~=0 or index<1 or index>#p.priority or not text(label,50) then return nil,FS.L.M_TALENTADVISOR_INVALID_STAT_PRIORITIES end
            out.priority[index]=label
        end
        if count~=#p.priority then return nil,FS.L.M_TALENTADVISOR_INCOMPLETE_STAT_PRIORITIES end
    end
    for id,on in pairs(p.optional or {}) do
        if not T:Number(id) or not valid[id] or on~=true then return nil,FS.L.M_TALENTADVISOR_FLEXIBLE_CHOICES_MUST_BE_TALENTS_IN end
        out.optional[id]=true
    end
    if p.weights then
        if not bounded(p.weights,30) then return nil,FS.L.M_TALENTADVISOR_INVALID_STAT_WEIGHTS end
        local known={}; for _,s in ipairs(FS.modules.GearAdvisor.stats) do known[s[1]]=true end
        out.weights={}; for key,value in pairs(p.weights) do
            if not known[key] or not T:Number(value) or math.abs(value)>1000 then return nil,FS.L.M_TALENTADVISOR_INVALID_STAT_WEIGHT end
            out.weights[key]=value
        end
    end
    return out
end
function A:ExportPlan()
    local p,why=self:CleanPlan(self:Selected()); if not p then return nil,why end
    return 'FSTA1:'..FS.Extensions:Encode({kind='build',plan=p})
end
function A:DecodeShare(code)
    if type(code)~='string' or #code>60000 or code:sub(1,6)~='FSTA1:' then return nil,FS.L.M_TALENTADVISOR_PASTE_A_FOREVERSUITE_TALENT_ADVISOR_SHARE end
    local decoded,why=FS.Extensions:Decode(code:sub(7))
    if type(decoded)~='table' or (decoded.kind~='build' and decoded.kind~='profile') then return nil,why or FS.L.M_TALENTADVISOR_NOT_A_TALENT_ADVISOR_BUILD_OR end
    local p,message=self:CleanPlan(decoded.plan); if not p then return nil,message end
    local out={kind=decoded.kind,plan=p}
    if decoded.kind=='profile' then
        if decoded.name and not text(decoded.name,64) then return nil,FS.L.M_TALENTADVISOR_INVALID_BUILD_PROFILE_NAME end
        out.name=decoded.name or p.name
        local gear=decoded.gear
        if type(gear)~='table' then return nil,FS.L.M_TALENTADVISOR_MISSING_GEAR_PREFERENCES end
        local G=FS.modules.GearAdvisor
        local validPreset={Auto=true,Custom=true}; for key in pairs(G.presets) do validPreset[key]=true end
        local roles={['Class default']=true,['Physical damage']=true,['Spell damage']=true,Healer=true,Tank=true}
        if not validPreset[gear.preset] or not roles[gear.role] or type(gear.talentBuild)~='boolean' then return nil,FS.L.M_TALENTADVISOR_INVALID_GEAR_PREFERENCES end
        local clean,err=self:CleanPlan(setmetatable({weights=gear.weights or {}},{__index=p}))
        if not clean then return nil,err end
        out.gear={preset=gear.preset,role=gear.role,talentBuild=gear.talentBuild,weights=clean.weights or {}}
        if decoded.layout then
            if not bounded(decoded.layout,100) then return nil,FS.L.M_TALENTADVISOR_TOO_MANY_LAYOUT_POSITIONS end
            out.layout={}
            out.viewport=FS.Layout:Viewport(decoded.viewport)
            for id,position in pairs(decoded.layout) do
                if not text(id,100) or type(position)~='table' or not T:Number(position.x) or not T:Number(position.y)
                    or math.abs(position.x)>10000 or math.abs(position.y)>10000 or not T:Number(position.scale) or position.scale<.4 or position.scale>2 then return nil,FS.L.M_TALENTADVISOR_INVALID_LAYOUT_POSITION end
                out.layout[id]={x=position.x,y=position.y,scale=position.scale}
            end
        end
    end
    return out
end
function A:ImportShare(code)
    if not self:Allowed() or not FS.Hub:Writable() then return false,FS.L.M_TALENTADVISOR_BUILD_STORAGE_IS_UNAVAILABLE_OR_READ end
    local data,why=self:DecodeShare(code); if not data then return false,why end
    local lib=self:Library(); local store=data.kind=='profile' and lib.profiles or lib.builds
    local p=data.plan; local id='community:'..p.class..':'..(data.kind=='profile' and data.name or p.name)
    local count=0; for _ in pairs(store) do count=count+1 end
    if store[id] then return false,FS.L.M_TALENTADVISOR_A_BUILD_WITH_THIS_NAME_ALREADY end
    if count>=40 then return false,FS.L.M_TALENTADVISOR_KEEP_UP_TO_40_ENTRIES_IN end
    p.id=id; p.origin='community'; p.received=time and time() or 0
    if data.kind=='profile' then data.id=id; store[id]=data; self.profileSelected=id
    else store[id]=p; self:Data().selected=id; self:Data().activeBundle=''; self.draft=nil end
    self.gearWeights=nil; return true
end
function A:ReviewBuild()
    local p=self:Selected()
    if not p or p.origin~='community' or not self:Allowed() or not FS.Hub:Writable() then return false end
    if not self:ValidatePlan(p) then return false end
    p.reviewedAt=time and time() or 0; self.message=FS.L.M_TALENTADVISOR_MARKED_REVIEWED_BY_YOU_THIS_IS; return true
end
function A:SaveBundle(name)
    if not self:Allowed() or not FS.Hub:Writable() then return false,FS.L.M_TALENTADVISOR_BUILD_STORAGE_IS_UNAVAILABLE_OR_READ end
    local plan,why=self:CleanPlan(self:Selected()); if not plan then return false,why end
    if not text(name,64) then return false,FS.L.M_TALENTADVISOR_USE_A_PROFILE_NAME_UP_TO end
    local lib=self:Library().profiles; local id='profile:'..plan.class..':'..name
    local count=0; for _ in pairs(lib) do count=count+1 end; if not lib[id] and count>=40 then return false,FS.L.M_TALENTADVISOR_KEEP_UP_TO_40_BUILD_PROFILES end
    local G=FS.modules.GearAdvisor:Data()
    local bundle={kind='profile',id=id,name=name,plan=plan,gear={preset=G.preset,role=G.role,weights=self.Copy(G.weights),talentBuild=G.talentBuild==true}}
    if self:Data().includeLayout then
        bundle.layout=self.Copy(FS.db.layout.frames)
        bundle.viewport=FS.Layout:ExportViewport(FS.db.layout)
    end
    local clean,err=self:DecodeShare('FSTA1:'..FS.Extensions:Encode(bundle)); if not clean then return false,err end
    clean.id=id; clean.name=name; lib[id]=clean; self.profileSelected=id; return true
end
function A:UseBundle(id,useLayout)
    if not self:Allowed() or FS.Layout.active or not FS.Hub:Writable() then return false,FS.L.M_TALENTADVISOR_FINISH_MOVE_FRAMES_OR_THE_CURRENT end
    local bundle=self:Library().profiles[id]
    if not bundle then return false,FS.L.M_TALENTADVISOR_SELECT_A_BUILD_PROFILE end
    local b,why=self:DecodeShare('FSTA1:'..FS.Extensions:Encode(bundle)); if not b then return false,why end
    -- Keep one local undo point before replacing build, gear or layout preferences.
    local g=FS.modules.GearAdvisor:Data()
    local undo={selected=self:Data().selected,activeBundle=self:Data().activeBundle,draft=self.draft,gear={}}
    for key in pairs(b.gear) do undo.gear[key]=self.Copy(g[key]) end
    if useLayout and b.layout then
        undo.layout=self.Copy(FS.db.layout.frames)
        undo.links=self.Copy(FS.db.layout.links)
        undo.viewport=FS.db.layout.viewport
    end
    self.bundleUndo=undo
    self:Data().activeBundle=id;self:Data().selected='';self.draft=nil;self.gearWeights=nil
    for key,value in pairs(b.gear) do g[key]=self.Copy(value) end
    FS.modules.GearAdvisor:SettingsChanged()
    if useLayout and b.layout then
        local old=FS.db.layout.frames; FS.db.layout.frames=self.Copy(b.layout); FS.db.layout.viewport=b.viewport; FS.Layout:Normalize()
        for key in pairs(old) do if not FS.db.layout.frames[key] then FS.Layout:RestoreTarget(key) end end
        FS.Layout:ApplyAll()
    end
    self.message=FS.L.M_TALENTADVISOR_BUILD_PLAN_AND_GEAR_PREFERENCES_LOADED; return true
end
function A:UndoBundle()
    if not self.bundleUndo or not self:Allowed() or FS.Layout.active then return false end
    local b=self.bundleUndo; self.bundleUndo=nil; self:Data().selected=b.selected; self:Data().activeBundle=b.activeBundle or '';self.draft=b.draft
    local g=FS.modules.GearAdvisor:Data()
    for key,value in pairs(b.gear) do g[key]=value end
    if b.layout then
        local old=FS.db.layout.frames
        FS.db.layout.frames,FS.db.layout.links,FS.db.layout.viewport=b.layout,b.links,b.viewport
        for key in pairs(old) do if not FS.db.layout.frames[key] then FS.Layout:RestoreTarget(key) end end
        FS.Layout:ApplyAll()
    end
    self.gearWeights=nil; FS.modules.GearAdvisor:SettingsChanged(); self.message=FS.L.M_TALENTADVISOR_BUILD_PROFILE_CHANGES_UNDONE; return true
end
