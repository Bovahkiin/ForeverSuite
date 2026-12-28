local _,FS=...
local N,T=FS.modules.Nameplates,FS.Tools

local defaults={smartThreat="Standard",smartCasts="Standard",executeAt=0,smartFade=false,fadeOpacity=.45}
for key,value in pairs(defaults) do
    N.designDefaults[key]=value
    FS.defaults.nameplates[key]=value
end
N.designGroups[5]={name="Smart",options={
    {key="smartThreat",label="Threat colors",values={"Standard","Auto","Tank","Damage / healer"},
        help="Standard uses the Colors tab. Auto reads your assigned role and falls back to damage / healer. Tank colors show whether you hold the enemy."},
    {key="smartCasts",label="Highlight casts",values={"Standard","Important","Important + interrupts"},
        help="Use Browse all tools > Important casts to select spells. The last option also emphasizes other interruptible casts. Requires the cast bar."},
    {key="executeAt",label="Execute health % (0 disables)",min=0,max=50,step=1,
        help="Show a gold line under living enemies at or below this health percentage. This does not check ability readiness."},
    {key="smartFade",label="Fade low-priority enemies",
        help="With a target selected, keep your target, focus, bosses, threat warnings, highlighted casts and execute targets bright."},
    {key="fadeOpacity",label="Low-priority opacity",min=.2,max=.9,step=.05,
        help="Replaces Other plates opacity for enemies while smart fading is enabled."},
}}

local tankColors={[0]="Red","Red","Orange","Green"}
local damageColors={[1]="Gold",[2]="Orange",[3]="Red"}
local function tankMode(mode)
    return mode=="Tank" or (mode=="Auto" and T:Call(UnitGroupRolesAssigned,"player")=="TANK")
end
function N:PlateColor(f,unit,threat,db)
    if f.fsEnemy and db.smartThreat~="Standard" and FS.Extensions:Data().palette=="Original" then
        local color=(f.fsTank and tankColors or damageColors)[threat]
        if color then return unpack(self.colors[color]) end
    end
    return self:HealthColor(unit,threat,db)
end
function N:SmartAlpha(f,db)
    if not f.fsEnemy or not db.smartFade then return end
    local threat=f.fsThreat
    local warning=threat and (f.fsTank and threat<3 or not f.fsTank and threat>0)
    local bright=not f.fsHasTarget or f.fsSelected or f.fsFocus or f.fsBoss or warning or f.fsExecute or f.fsDanger
    local alpha=bright and 1 or db.fadeOpacity
    if f.fsPriorityAlpha~=alpha then f.fsPriorityAlpha=alpha; f:SetAlpha(alpha) end
end
function N:FocusPriority()
    for _,saved in pairs(self.custom) do
        local f,db=saved.canvas,saved.design
        if db and db.smartFade and f.fsEnemy and f:IsShown() then
            f.fsFocus=T:Call(UnitIsUnit,saved.unit,"focus")==true
            self:SmartAlpha(f,db)
        end
    end
end
function N:PrepareSmart(f,unit,db)
    local active=db.smartFade or db.executeAt>0 or db.smartThreat~="Standard" or db.smartCasts~="Standard"
    f.fsEnemy=active and T:Call(UnitCanAttack,"player",unit)==true
    f.fsTank=f.fsEnemy and (db.smartFade or db.smartThreat~="Standard") and
        tankMode(db.smartThreat=="Standard" and "Auto" or db.smartThreat)
    f.fsFocus,f.fsBoss,f.fsDanger,f.fsPriorityAlpha=nil,nil,nil,nil
    if f.fsEnemy and db.smartFade then
        f.fsFocus=T:Call(UnitIsUnit,unit,"focus")==true
        f.fsBoss=T:Call(UnitClassification,unit)=="worldboss"
    end
end
-- Created lazily only for an enemy that enters execute range.
function N:Execute(f,db,current,maximum)
    local low=f.fsEnemy and db.executeAt>0 and T:Number(current) and T:Number(maximum)
        and current>0 and maximum>0 and current*100<=maximum*db.executeAt
    if low==f.fsExecute then return end
    f.fsExecute=low
    if low and not f.executeLine then
        local line=f.health:CreateTexture(nil,"OVERLAY")
        line:SetColorTexture(1,.79,.16,1)
        line:SetPoint("BOTTOMLEFT",f.health,"BOTTOMLEFT",0,0)
        line:SetPoint("BOTTOMRIGHT",f.health,"BOTTOMRIGHT",0,0)
        line:SetHeight(3)
        f.executeLine=line
    end
    if f.executeLine then f.executeLine:SetShown(low) end
    self:SmartAlpha(f,db)
end
local function expire(bar)
    local f=bar:GetParent()
    if not f.fsDanger or bar:IsShown() then return end
    f.fsDanger=nil
    if f.fsFadeDesign then N:SmartAlpha(f,f.fsFadeDesign) end
end
function N:HighlightCast(f,db,important)
    local bar=f.cast
    local interruptible=bar.canInterrupt
    local extra=db.smartCasts=="Important + interrupts" and interruptible
    f.fsDanger=f.fsEnemy and bar:IsShown() and (important or extra) or false
    f.fsFadeDesign=db.smartFade and db or nil
    if f.fsDanger then
        if db.smartFade and not bar.fsExpiryHook then
            bar.fsExpiryHook=true; bar:HookScript("OnHide",expire)
        end
        if db.smartCasts~="Standard" then
            local color=self.colors[interruptible and "Orange" or "Purple"]
            bar:SetStatusBarColor(unpack(color))
            local label=T:Text(bar.label:GetText()):gsub("^! ","")
            if label~="" then bar.label:SetText((interruptible and "Interrupt  •  " or "!  ")..label) end
        end
    end
    self:SmartAlpha(f,db)
end

function N:PreviewSmart(f,db,hostile)
    local smart=self.editorGroup==5 and hostile
    f.fsEnemy=smart
    f.fsTank=smart and tankMode(db.smartThreat)
    local hp=smart and db.executeAt>0 and db.executeAt*100 or 7200
    f.health:SetValue(hp); f.value:SetText(self:HealthText(hp,10000,db))
    self:Execute(f,db,hp,10000)
    if smart and db.smartThreat~="Standard" and FS.Extensions:Data().palette=="Original" then
        local color=self.colors[f.fsTank and "Green" or "Red"]
        f.health:SetStatusBarColor(unpack(color))
        f.threat:SetTextColor(unpack(color))
    end
    f.cast.canInterrupt=true
    self:HighlightCast(f,db,smart and db.smartCasts~="Standard")
    f:SetAlpha(self.editorGroup==5 and self.editor.previewDisposition==2 and db.smartFade and db.fadeOpacity or 1)
end
