local _,FS=...
local C,H,E=FS.Compatibility,FS.HUD,FS.Eclipse
local function label(r,id)
    if id=="ForeverSuite" then return "ForeverSuite 2.0" end
    if id=="Blizzard" then return "WoW" end
    return r.other or r.group.other or id
end
local function details(r,choice)
    local g=r.group
    if r.managed and r.reload then return "Finish the pending switch with /reload before changing this feature again.",false,true end
    if not choice then return "Select a provider to review the change. Nothing changes until you apply.",false end
    if g.exclusive then
        local plan,reload,actions=C:ConflictPlan(r,choice)
        local text=choice=="ForeverSuite" and "Use FS2 for this character." or
            "Pause FS2 "..g.title:lower().." for this character while "..choice.." is active."
        if next(plan) then text=text.." "..actions.." for this character." end
        if reload then text=text.." A UI reload is required." end
        return text,next(plan)~=nil,reload
    end
    if r.managed then
        local plan,reason=C:FeaturePlan(r,choice)
        if not plan then return reason,false,false,false end
        return plan.message,#plan.steps>0,plan.reload,plan
    end
    if g.key=="questlog" then return "Use "..label(r,choice).." for the quest log key. Both addons stay enabled." end
    if g.key=="fishing" and choice~=r.active then
        return (choice=="ForeverSuite" and "Turn off" or "Turn on").." Forever Fishing fast loot for ALL characters. This changes its account-wide setting. Ordinary loot is unchanged.",true
    end
    if g.key=="world" then return "Use "..label(r,choice).." for the map key and FS2 shortcuts on this character. Both addons stay enabled." end
    if g.key=="fishing" then return "Keep fishing loot with "..label(r,choice)..". No addon settings will change." end
    return "Use "..label(r,choice).." for this character. Both addons stay enabled. Reopen the window to see the change."
end
-- The wizard and Other addons use the same names, scopes and actual providers.
-- Some native windows host several addons and are a single choice.
local function providers(r)
    local choices={"ForeverSuite"}
    if r.alternative then choices[2]=r.alternative
    else for _,id in ipairs(r.addons) do choices[#choices+1]=id end end
    return choices
end
local function providerButton(b,r,id,marked)
    b.provider=id
    local title=label(r,id)
    if r.managed then
        if id=="ForeverSuite" then title="Use FS2"
        elseif next(r.owned) and #r.loaded<#r.addons then title="Restore "..r.names end
    end
    b:SetEnabled(not (r.managed and r.reload or r.restoreOnly and id=="ForeverSuite"))
    C:StyleProviderChoice(b,title,marked==id and b:IsEnabled())
end
local function currentStatus(r)
    local current=label(r,r.active)
    if r.managed then
        if r.restoreOnly then current="FS2 off. Restore saved settings below."
        elseif r.reload then current="Switch pending"
        elseif #r.loaded>0 then current=(r.paused and "" or "FS2 + ")..table.concat(r.loaded,", ") end
    end
    if r.group.exclusive and #r.loaded>0 then
        current=table.concat(r.loaded,", ")
        if r.configured and not r.blocked then current=current.." + FS2" end
    end
    local status="Active now: "..current
    if r.reload then status=status.."   ·   After /reload: "..label(r,r.nextOwner)
    elseif r.pending then status=status.."   ·   Review needed" end
    return status
end
local function defer(f)
    f.review=nil
    if f.switching then return end
    if not f.automatic then C:QueueConflictScan(); return end
    for _,r in ipairs(f.list) do C.deferredConflicts[r.key]=r.signature end
end
local function close(f,applied)
    f.switching=applied
    if f.fsEmbeddedInConfig then FS:ClearEmbedded(true) else f:Hide() end
    f.switching=nil
end

-- Setup keeps reviews in its draft. No click in this panel writes to another
-- addon. Store the exact reviewed plan, including external profile identity.
local function button(f,title,icon,fn)
    local b=H:Button(f,title,24,-12,240,fn)
    E:StyleButton(b,icon)
    return b
end
local I=FS.Installer
local pageSize=6
local function focus(index)
    local d=I.draft
    d.focus=index
    d.notice=nil
    I:Refresh()
end
local function selectProvider(b)
    local d=I.draft
    local r=d.addons[d.focus]
    local message,confirm,reload,review=details(r,b.provider)
    local item={row=r,id=b.provider,message=message,reload=reload,review=review}
    d.notice=nil
    d.proposal=nil
    if review==false then d.notice=message
    elseif confirm then d.proposal=item
    else d.staged[r.key]=item end
    I:Refresh()
end
local function setupPanel(parent)
    local p=CreateFrame("Frame",nil,parent,"BackdropTemplate")
    p:SetWidth(712); E:Surface(p,"card")
    p.features={}; p.rows={}
    p.title=H:Label(p,"",12,-14,512,"ForeverSuiteFontNormal")
    p.refresh=button(p,"Refresh","Search",function()
        I.draft.notice=nil
        I:ReadAddonChoices(); I:Refresh()
    end)
    for i=1,pageSize do
        p.features[i]=button(p,"","Chevron",function(b) focus(b.index) end)
    end
    p.previous=H:Button(p,"Previous",0,0,116,function() focus(I.draft.focus-pageSize) end)
    p.next=H:Button(p,"Next",0,0,116,function() focus(math.min(#I.draft.addons,I.draft.focus+pageSize)) end)
    p.help=H:Label(p,"",0,0,428)
    p.current=H:Label(p,"",0,0,428)
    p.current:SetTextColor(.76,.69,1)
    p.message=H:Label(p,"",0,0,428)
    p.confirm=button(p,"Confirm choice","Check",function()
        local d=I.draft
        if not d.proposal then return end
        d.staged[d.proposal.row.key]=d.proposal
        d.proposal=nil
        I:Refresh()
    end)
    p.clear=button(p,"Clear choice","Chevron",function()
        local d=I.draft
        if d.proposal then d.proposal=nil else d.staged[d.addons[d.focus].key]=nil end
        d.notice=nil
        I:Refresh()
    end)
    return p
end
local function place(o,x,y,width)
    o:ClearAllPoints(); o:SetPoint("TOPLEFT",x,-y); o:SetWidth(width); o:Show()
end
local function fit(b,x,y,width)
    place(b,x,y,width)
    return H:FitButton(b,4,32)+6
end
function I:DrawAddonChoices(y)
    local f,d=self.window,self.draft
    local p=f.addonPanel or setupPanel(f)
    f.addonPanel=p
    place(p,24,y,712)
    local list=d.addons
    local count=#list
    local r=list[d.focus]
    local page=math.ceil(d.focus/pageSize)
    local pages=math.ceil(count/pageSize)
    local heading=count==0 and "No other overlapping features detected" or "Other addons   ·   "..count..(count==1 and " feature" or " features")
    if pages>1 then heading=heading.."   ·   Page "..page.." / "..pages end
    p.title:SetText(heading)
    local top=math.max(24+H:TextHeight(p.title,512,3),10+fit(p.refresh,550,8,150))
    local left,right=top,top
    p.refresh:SetEnabled(not d.proposal)
    for i,b in ipairs(p.features) do
        local index=(page-1)*pageSize+i
        local item=list[index]
        b:SetShown(item~=nil)
        if item then
            b.index=index
            b:SetText(item.group.title)
            E:StyleButton(b,d.staged[item.key] and "Check" or "Chevron")
            E:Selected(b,index==d.focus)
            b:SetEnabled(not d.proposal)
            left=left+fit(b,12,left,244)
        end
    end
    p.previous:SetShown(pages>1); p.next:SetShown(pages>1)
    if pages>1 then
        p.previous:SetEnabled(not d.proposal and page>1)
        p.next:SetEnabled(not d.proposal and page<pages)
        left=left+math.max(fit(p.previous,12,left,118),fit(p.next,138,left,118))
    end
    for _,b in ipairs(p.rows) do b:Hide() end
    p.confirm:Hide(); p.clear:Hide()
    p.help:Hide(); p.current:Hide(); p.message:Hide()
    if r then
        local function text(t,s,lines)
            place(t,272,right,428)
            t:SetText(s)
            right=right+H:TextHeight(t,428,lines)+10
        end
        local item=d.proposal or d.staged[r.key]
        text(p.help,r.group.help or "Choose one addon for this character. Layouts and profiles are preserved.",7)
        text(p.current,currentStatus(r),6)
        for i,id in ipairs(providers(r)) do
            local b=p.rows[i] or button(p,"","Chevron",selectProvider)
            p.rows[i]=b
            providerButton(b,r,id,item and item.id)
            right=right+fit(b,272,right,428)
        end
        local note=r.reload and r.managed and "Reload the interface before changing this feature again."
            or "No change. Choose a provider here or skip this feature."
        p.message:SetTextColor(unpack(d.proposal and {1,.77,.41} or {.78,.8,.9}))
        text(p.message,item and item.message or note,24)
        if item then
            p.clear:SetText(d.proposal and "Cancel" or "Clear choice")
            local h=fit(p.clear,272,right,182)
            if d.proposal then h=math.max(h,fit(p.confirm,464,right,236)) end
            right=right+h
        end
    end
    p:SetHeight(math.max(left,right)+8)
    return y+p:GetHeight()+10
end

function I:AddonSummary()
    local d=self.draft
    local names={}
    local reload=d.needsReload
    for _,r in ipairs(d.addons or {}) do
        local item=d.staged[r.key]
        if item then
            names[#names+1]=r.group.title.." — "..label(r,item.id)
            reload=reload or item.reload
        end
    end
    if d.nameplatesChosen then
        local _,_,needed=C:ApplyNameplates(d.nameplates,true)
        reload=reload or needed
    end
    local summary=#names>0 and ("Other addons: "..#names.." selected") or ""
    if reload then summary=summary..(#names>0 and "   ·   " or "").."UI reload required" end
    if self.step==6 and #names>0 then
        summary=summary.."\n"..table.concat(names,"   /   ",1,math.min(3,#names))
        if #names>3 then summary=summary.."   +"..(#names-3).." more. Back to review all." end
    end
    return summary
end
local function change(f,delta)
    f.index=(f.index-1+delta)%#f.list+1
    f.selected=nil; f.confirm=nil
    f:Draw()
end
local function apply(f)
    local r=f.list[f.index]
    if not r then return end
    if InCombatLockdown() then f.status:SetText("Leave combat to apply this choice."); return end
    if r.managed and r.reload then close(f,true); FS:RequestReload(); return end
    if not f.selected or f.review==false then return end
    if f.needsConfirm and not f.confirm then
        f.confirm=true; f:Draw()
        return
    end
    local ok,message,reload=C:ApplyConflict(r,f.selected,f.confirm and f.review)
    if not ok then
        f.confirm=nil; f.selected=nil; f:Draw()
        f.status:SetText(message); return
    end
    FS.Extensions.skipUndo=true
    if reload then
        close(f,true)
        FS:RequestReload()
    elseif f.automatic then
        close(f,true)
        C:Scan()
    else
        C:ShowConflicts(false,r.key)
        f.status:SetText("Choice saved. "..(r.group.option and "Reopen the service window to use it." or "You can change it here at any time."))
    end
end
local function draw(f)
    local r=f.list[f.index]
    local width=f.automatic and 664 or 892
    local body=width-48
    local half=(body-14)/2
    f:SetWidth(width)
    local y=18
    local function place(o,x,w)
        o:ClearAllPoints(); o:SetPoint("TOPLEFT",x,-y); o:SetWidth(w); o:Show()
    end
    local function buttons(a,b)
        place(a,24,half); place(b,38+half,half)
        H:FitButton(a,2,36); H:FitButton(b,2,36)
        y=y+math.max(a:GetHeight(),b:GetHeight())+12
    end
    local function text(o,s,lines)
        o:SetText(s); place(o,24,body)
        y=y+H:TextHeight(o,body,lines)+14
    end
    place(f.title,58,body-200)
    place(f.refresh,width-162,138); H:FitButton(f.refresh,2,30)
    y=y+math.max(H:TextHeight(f.title,body-200,2),f.refresh:GetHeight())+16
    f.previous:SetShown(#f.list>1); f.next:SetShown(#f.list>1)
    if #f.list>1 then
        f.previous:SetText("Previous")
        f.next:SetText("Next")
        buttons(f.previous,f.next)
    end
    for _,b in ipairs(f.rows) do b:Hide() end
    f.apply:SetShown(r~=nil)
    f.plates:SetShown(not f.automatic); f.nav:SetShown(not f.automatic)
    if r then
        local group=r.group
        text(f.feature,group.title.."   ·   "..f.index.." / "..#f.list,2)
        text(f.help,group.help or "These addons manage the same part of your interface. You can switch for this character without deleting any layouts or profiles.",5)
        local status=currentStatus(r)
        local choices=providers(r)
        -- Show a valid saved choice without arming Apply or skipping review.
        -- A previous addon combination may no longer be present.
        local saved
        if not r.restoreOnly and not r.reload then
            for _,id in ipairs(choices) do if id==r.saved then saved=id; break end end
        end
        if saved and (saved~=r.active or r.pending or f.selected and f.selected~=saved) then
            status=status.."   ·   Saved choice — "..label(r,saved)
        end
        text(f.current,status,4)
        local marked=f.selected or saved
        for i,id in ipairs(choices) do
            local row=f.rows[i]
            if not row then
                row=button(f,"","Chevron",function(b)
                    f.selected=b.provider; f.confirm=nil; f:Draw()
                end)
                f.rows[i]=row
            end
            providerButton(row,r,id,marked)
            place(row,24,body); H:FitButton(row,2,39)
            y=y+row:GetHeight()+7
        end
        y=y+6
        local message,confirm,reload,review=details(r,f.selected)
        if saved and not f.selected then message="Your saved choice is selected. Click an option to review a change." end
        f.review=review
        if not confirm then f.confirm=nil end
        f.needsConfirm=confirm
        f.apply:SetEnabled(r.managed and r.reload or f.selected~=nil and review~=false)
        f.apply:SetText(r.managed and r.reload and "Reload UI" or f.confirm and (reload and "Confirm and reload UI" or "Confirm change") or
            confirm and "Review change" or reload and "Apply and reload UI" or "Apply choice")
        f.status:SetTextColor(unpack(f.confirm and {1,.77,.41} or {.78,.8,.9}))
        f.status:SetText(message); place(f.status,24,body)
        local height=math.max(H:TextHeight(f.status,body,10),52)
        f.status:SetHeight(height)
        y=y+height+14
        f.later:SetText(f.automatic and "Choose later" or "Back to Control Center")
        buttons(f.apply,f.later)
    else
        f.review=nil
        text(f.feature,"No overlapping features detected",2)
        text(f.help,"FS2 checks known addons when they load. Disabled FS2 features and unrelated addons do not require a choice.",4)
        f.current:Hide(); f.status:Hide()
        f.later:SetText("Back to Control Center")
        place(f.later,24,body); H:FitButton(f.later,2,36); y=y+f.later:GetHeight()+12
    end
    if not f.automatic then buttons(f.nav,f.plates) end
    f:SetHeight(y+10)
    if f.automatic then
        f:SetScale(math.min(1,(UIParent:GetWidth()-24)/width,(UIParent:GetHeight()-24)/f:GetHeight()))
    elseif f:IsShown() and FS.window and FS.window.embeddedPage==f then FS:LayoutConfigText() end
end
local function create()
    local f=CreateFrame("Frame","ForeverSuiteAddonConflicts",UIParent,"BackdropTemplate")
    f:Hide(); f:EnableMouse(true); f:SetClampedToScreen(true); f:SetFrameStrata("DIALOG")
    f.Draw=draw; f.rows={}
    local icon=E:Icon(f,"Layers",22); icon:SetPoint("TOPLEFT",24,-21)
    f.title=H:Label(f,"Addon conflicts",58,-18,420)
    f.feature=H:Label(f,"",24,-80,600)
    f.title.fsFace=FS.boldFont; FS:ApplyFont(f.title,19)
    f.feature.fsFace=FS.boldFont; FS:ApplyFont(f.feature,17)
    f.help=H:Label(f,"",24,-110,600); f.help:SetTextColor(.76,.78,.88)
    f.current=H:Label(f,"",24,-160,600); f.current:SetTextColor(.76,.69,1)
    f.status=H:Label(f,"",24,-300,600)
    f.refresh=button(f,"Refresh","Search",function() C:ShowConflicts(f.automatic,f.list[f.index] and f.list[f.index].key) end)
    f.previous=button(f,"Previous","Layers",function() change(f,-1) end)
    f.next=button(f,"Next","Chevron",function() change(f,1) end)
    f.apply=button(f,"Apply choice","Check",function() apply(f) end)
    f.later=button(f,"Choose later","Home",function() close(f,false) end)
    f.plates=button(f,"Nameplates","Target",function() close(f,true); C:Show("nameplates") end)
    f.nav=button(f,"Waypoints","Compass",function() close(f,true); C:Show("waypoints") end)
    f:SetScript("OnHide",defer)
    UISpecialFrames[#UISpecialFrames+1]=f:GetName()
    return f
end
function C:ShowConflicts(automatic,key,requestedModule)
    if InCombatLockdown() then FS:Print("Leave combat to choose addons."); return end
    self:SyncConflicts()
    if requestedModule then
        local current=self.conflictIndex[key]
        if not current or not FS.modules[requestedModule] or FS.modules[requestedModule].conflictKey~=key then
            FS:Print("The addon list changed. Check the module switch again.")
            return
        end
    end
    local list={}
    for _,r in ipairs(self.conflicts) do
        if not automatic or r.pending and self.deferredConflicts[r.key]~=r.signature then list[#list+1]=r end
    end
    if automatic and #list==0 then
        if self.conflictWindow and self.conflictWindow.automatic then close(self.conflictWindow,true) end
        return
    end
    local f=self.conflictWindow or create()
    self.conflictWindow=f
    f.switching=true
    if f:IsShown() then f:Hide() end
    f.list=list; f.index=1
    for i,r in ipairs(list) do
        if r.key==key then f.index=i; r.requestedModule=requestedModule end
    end
    f.automatic=automatic==true
    f.confirm=nil; f.selected=requestedModule and "ForeverSuite" or nil
    f:Draw()
    if automatic then
        f.fsEmbeddedInConfig=false
        f:SetParent(UIParent); f:ClearAllPoints(); f:SetPoint("CENTER")
        E:Surface(f,"window"); f:Show()
    else FS:ShowEmbedded(f,"settings") end
    f.switching=nil
end
