local _,FS=...
local N,H=FS.modules.Nameplates,FS.HUD
N.colors={Cyan={.12,.72,.86},Gold={.93,.78,.51},Yellow={1,.82,0},Red={.99,.29,.34},Green={.18,.75,.45},Blue={.22,.52,1},Purple={.67,.57,1},Pink={.91,.39,.78},Orange={1,.46,.17},White={.9,.94,1},Gray={.38,.36,.48},None={0,0,0}}
N.colorNames={"Cyan","Gold","Yellow","Red","Green","Blue","Purple","Pink","Orange","White","Gray"}
local accents={"Theme",unpack(N.colorNames)}
N.designDefaults={width=180,height=18,fontSize=13,valueFontSize=10,castHeight=15,auraSize=17,auraCount=4,auraSpacing=3,
    showName=true,showLevel=true,showRank=true,showHealth=true,showThreat=true,showQuest=true,showCast=true,castIcon=false,castTime=false,
    debuffs=true,auraType="Debuffs",onlyMine=false,auraCountdown=true,classColors=true,threatColors=false,
    enemyColor="Red",neutralColor="Yellow",friendlyColor="Green",borderColor="Theme",targetColor="Theme",castColor="Theme",targetHighlight=true,
    targetScale=1.05,otherOpacity=1,outline=true,healthFormat="Value + percent",nameAlign="LEFT",healthAlign="RIGHT",
    positions={name={x=0,y=17},healthText={x=4,y=0},level={x=4,y=-2},threat={x=0,y=32},cast={x=0,y=-4},auras={x=0,y=-45}}}
for key,value in pairs(N.designDefaults) do FS.defaults.nameplates[key]=value end
N.designGroups={
    {name="Bars",options={{key="width",label=FS.L.M_NAMEPLATES_HEALTH_WIDTH,min=80,max=360,step=10},{key="height",label=FS.L.M_NAMEPLATES_HEALTH_HEIGHT,min=8,max=50,step=2},
        {key="scale",label=FS.L.M_NAMEPLATES_OVERALL_SIZE,min=.6,max=1.4,step=.05},{key="targetScale",label=FS.L.M_NAMEPLATES_TARGET_SIZE_MULTIPLIER,min=1,max=1.5,step=.05},
        {key="otherOpacity",label=FS.L.M_NAMEPLATES_OTHER_PLATES_OPACITY,min=.2,max=1,step=.1},{key="showCast",label=FS.L.M_NAMEPLATES_SHOW_CAST_BAR},
        {key="castHeight",label=FS.L.M_NAMEPLATES_CAST_HEIGHT,min=8,max=32,step=2},{key="castIcon",label=FS.L.M_NAMEPLATES_CAST_SPELL_ICON},
        {key="castTime",label=FS.L.M_NAMEPLATES_CAST_TIME_REMAINING},{key="showHealth",label=FS.L.M_NAMEPLATES_SHOW_HEALTH_TEXT}}},
    {name="Text",options={{key="showName",label=FS.L.M_NAMEPLATES_SHOW_NAME},{key="fontSize",label=FS.L.M_NAMEPLATES_NAME_FONT_SIZE,min=8,max=24,step=1},
        {key="valueFontSize",label=FS.L.M_NAMEPLATES_DETAIL_FONT_SIZE,min=8,max=20,step=1},{key="outline",label=FS.L.M_NAMEPLATES_TEXT_OUTLINE},
        {key="showLevel",label=FS.L.M_NAMEPLATES_SHOW_LEVEL},{key="showThreat",label=FS.L.M_NAMEPLATES_SHOW_THREAT_TEXT},
        {key="showQuest",label=FS.L.M_NAMEPLATES_QUEST_TARGET_MARKER,help=FS.L.M_NAMEPLATES_A_GOLD_MARKS_NEEDED_QUEST_ENEMIES},
        {key="showRank",label="Rank icons",help="Shield for elite, star for rare, sparkles for rare elite and crown for boss. The arrow shows your current target."},
        {key="healthFormat",label=FS.L.M_NAMEPLATES_HEALTH_FORMAT,values={"Value + percent","Percent","Value","Current / maximum"}},
        {key="nameAlign",label=FS.L.M_NAMEPLATES_NAME_ALIGNMENT,values={"CENTER","LEFT","RIGHT"}},{key="healthAlign",label=FS.L.M_NAMEPLATES_HEALTH_ALIGNMENT,values={"RIGHT","CENTER","LEFT"}}}},
    {name="Colors",options={{key="classColors",label=FS.L.M_NAMEPLATES_PLAYER_CLASS_COLORS},{key="threatColors",label=FS.L.M_NAMEPLATES_ENEMY_THREAT_COLORS,help=FS.L.M_NAMEPLATES_AGGRO_COLORS_OVERRIDE_HOSTILE_AND_NEUTRAL},
        {key="enemyColor",label=FS.L.M_NAMEPLATES_HOSTILE_COLOR,values=N.colorNames,help=FS.L.M_NAMEPLATES_NPCS_HOSTILE_TO_YOU_USES_YOUR},
        {key="neutralColor",label=FS.L.M_NAMEPLATES_NEUTRAL_NPC_COLOR,values=N.colorNames,help=FS.L.M_NAMEPLATES_NPCS_YOU_CAN_ATTACK_THAT_ARE},
        {key="friendlyColor",label=FS.L.M_NAMEPLATES_FRIENDLY_COLOR,values=N.colorNames},
        {key="borderColor",label=FS.L.M_NAMEPLATES_BORDER_COLOR,values={"Theme","Cyan","Gold","Red","Green","Blue","Purple","Pink","Orange","White","Gray","None"}},
        {key="targetColor",label=FS.L.M_NAMEPLATES_TARGET_OUTLINE_COLOR,values=accents},{key="targetHighlight",label=FS.L.M_NAMEPLATES_HIGHLIGHT_YOUR_TARGET},{key="castColor",label=FS.L.M_NAMEPLATES_CAST_COLOR,values=accents}}},
}
function N:CopyDesign(value)
    if type(value)~="table" then return value end
    local result={}; for key,item in pairs(value) do result[key]=self:CopyDesign(item) end; return result
end
function N:NormalizeDesign()
    local db=FS.db.nameplates; FS:ApplyDefaults(db,self.designDefaults)
    -- Adopt theme colors once for the previous build's unmodified color set.
    -- Never replace a custom combination or a later explicit switch back to it.
    if not db.eclipseColors then
        if db.borderColor=="Gray" and db.targetColor=="Gold" and db.castColor=="Purple" then
            db.borderColor,db.targetColor,db.castColor="Theme","Theme","Theme"
        end
        db.eclipseColors=true
    end
    for key,range in pairs({auraSize={12,36},auraSpacing={0,12}}) do
        local v=FS.modules.Vendor:ValidNumber(db[key],range[1],range[2])
        db[key]=math.floor((v or self.designDefaults[key])+.5)
    end
    for _,group in ipairs(self.designGroups) do for _,option in ipairs(group.options) do
        local value=db[option.key]
        if option.min then
            value=FS.modules.Vendor:ValidNumber(value,option.min,option.max)
            db[option.key]=value or FS.defaults.nameplates[option.key]
            if option.step>=1 then db[option.key]=math.floor(db[option.key]+.5) end
        elseif option.values then
            local valid=false; for _,choice in ipairs(option.values) do if value==choice then valid=true; break end end
            if not valid then db[option.key]=FS.defaults.nameplates[option.key] end
        elseif type(value)~="boolean" then db[option.key]=self.designDefaults[option.key] end
    end end
    for key,position in pairs(self.designDefaults.positions) do
        for _,axis in ipairs({"x","y"}) do db.positions[key][axis]=FS.modules.Vendor:ValidNumber(db.positions[key][axis],-300,300) or position[axis] end
    end
    if self.designData~=db then self.designData=db; self.appliedDesign=self:CopyDesign(db); self.appearancePending=false; self.combatDesign=nil end
end
function N:Design()
    if self.appearancePending then
        if not self.combatDesign then self.combatDesign=self:CopyDesign(self.appliedDesign or FS.defaults.nameplates) end
        return self.combatDesign
    end
    return FS.db.nameplates
end
function N:HealthText(current,maximum,db)
    if not H:Safe(current) or not H:Safe(maximum) or type(current)~="number" or type(maximum)~="number" or maximum<=0 then return "" end
    if db.healthFormat=="Value" then return H:Number(current) end
    if db.healthFormat=="Current / maximum" then return H:Number(current).." / "..H:Number(maximum) end
    local percent=math.floor(current/maximum*100+.5).."%"
    if db.healthFormat=="Percent" then return percent end
    return H:Number(current).." | "..percent
end
local ranks={elite="Shield",rare="Star",rareelite="Sparkles",worldboss="Crown"}
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local bossTokens={"boss1","boss2","boss3","boss4","boss5","boss6","boss7","boss8"}
function N:PlateRank(unit)
    local kind=FS.Tools:Call(UnitClassification,unit)
    if kind=="worldboss" then return kind end
    -- Some encounter units report "elite". Only compare live boss tokens;
    -- health and threat events never have to resolve them.
    if not self.bossUnits then
        self.bossUnits={}
        for _,token in ipairs(bossTokens) do
            if FS.Tools:Call(UnitExists,token) then self.bossUnits[#self.bossUnits+1]=token end
        end
    end
    for _,token in ipairs(self.bossUnits) do
        if FS.Tools:Call(UnitIsUnit,unit,token) then return "worldboss" end
    end
    return ranks[kind] and kind or nil
end
local function rankBadge(f,rank,offset,p,height)
    if not rank then
        if f.rankArt then f.rankArt:Hide(); f.rankBase:Hide() end
        return offset
    end
    -- Only a canvas that has hosted a special NPC ever needs these textures.
    if not f.rankArt then
        f.rankBase=f:CreateTexture(nil,"ARTWORK")
        f.rankArt=f:CreateTexture(nil,"OVERLAY")
        f.rankArt:SetPoint("CENTER",f.rankBase)
    end
    -- Leave a pixel above the cast icon even with the shortest health bar.
    local size=math.min(rank=="worldboss" and 23 or 19,height+6)
    local ink=(rank=="rare" or rank=="rareelite") and p.accent or p.secondary
    local fill=rank=="worldboss" and p.selected or p.sidebar
    if f.fsBadgeRank~=rank or f.fsBadgeHeight~=height then
        f.rankArt:SetTexture(icons..ranks[rank]..".png")
        f.rankBase:SetSize(size,size); f.rankArt:SetSize(size-2,size-2)
    end
    f.rankBase:ClearAllPoints(); f.rankBase:SetPoint("RIGHT",f,"LEFT",-offset,0)
    f.rankBase:SetColorTexture(fill[1],fill[2],fill[3],.96)
    f.rankArt:SetVertexColor(ink[1],ink[2],ink[3],1)
    f.rankBase:Show(); f.rankArt:Show()
    return offset+size+2
end
-- Selection, rank and quest occupy separate slots left of the bar. The level
-- and all draggable text anchors on the right stay exactly where the user put them.
function N:PaintChrome(f,db,selected,p)
    local rank=db.showRank and f.fsRank or nil
    local highlight=selected and db.targetHighlight or false
    local edge=highlight and (self.colors[db.targetColor] or p.accent) or (self.colors[db.borderColor] or p.border)
    if f.fsPlatePalette==p and f.fsMarkColor==edge and f.fsMarkShown==highlight and f.fsBadgeRank==rank and f.fsBadgeHeight==db.height then return end
    local fill=highlight and p.selected or p.surface
    local name=rank=="worldboss" and p.secondary or rank and p.accent
    f:SetBackdropColor(fill[1],fill[2],fill[3],.98)
    f:SetBackdropBorderColor(edge[1],edge[2],edge[3],not highlight and db.borderColor=="None" and 0 or 1)
    if name then f.name:SetTextColor(unpack(name)) else f.name:SetTextColor(.95,.95,1,1) end
    f.level:SetTextColor(unpack(p.secondary))
    local pointer=math.min(16,db.height+6)
    if highlight then
        f.targetMark:SetSize(pointer,pointer)
        f.targetMark:SetVertexColor(edge[1],edge[2],edge[3],1)
    end
    f.targetMark:SetShown(highlight)
    local offset=rankBadge(f,rank,highlight and pointer+2 or 2,p,db.height)
    if offset~=f.fsQuestOffset then
        f.quest:ClearAllPoints(); f.quest:SetPoint("RIGHT",f,"LEFT",-offset,0)
        f.fsQuestOffset=offset
    end
    f.fsPlatePalette,f.fsMarkColor,f.fsMarkShown,f.fsBadgeRank,f.fsBadgeHeight=p,edge,highlight,rank,db.height
end
local function paintAura(cell,p)
    cell:SetBackdropColor(unpack(p.card))
    cell:SetBackdropBorderColor(unpack(p.border))
end
function N:RefreshHUDTheme(p)
    for plate,saved in pairs(self.custom) do
        local f,db=saved.canvas,saved.design
        if not (plate.IsForbidden and plate:IsForbidden()) then
            if db then self:PaintChrome(f,db,f.fsSelected,p) end
            if f.auras then for _,cell in ipairs(f.auras) do paintAura(cell,p) end end
            local bar=f.cast
            FS.modules.UnitFrames:PaintCastTheme(bar,p)
            if db and bar:IsShown() and not f.fsImportantCastKey and not (f.fsDanger and db.smartCasts~="Standard") then
                bar:SetStatusBarColor(unpack(self.colors[bar.fsLocked and "Gray" or db.castColor] or p.accent))
            end
        end
    end
    if self.editor then
        for _,cell in ipairs(self.editor.preview.auras) do paintAura(cell,p) end
        self:UpdatePreview()
    end
end
function N:CreateExtras(f)
    f.targetMark=f:CreateTexture(nil,"OVERLAY")
    f.targetMark:SetTexture(H.eclipseArt.."Pointer.png")
    f.targetMark:SetPoint("RIGHT",f,"LEFT",-1,0); f.targetMark:SetSize(16,16); f.targetMark:Hide()
    FS.Themes.borders[f]=nil -- PaintChrome owns this edge, including the "None" option.
    if f.name.SetMaxLines then f.name:SetMaxLines(1) end
    f.quest=H:Label(f,"!",0,0,13); f.quest:ClearAllPoints(); f.quest:SetPoint("RIGHT",f,"LEFT",-2,0)
    f.quest:SetTextColor(1,.82,0); f.quest:SetJustifyH("CENTER"); f.quest:Hide()
    f.auraAnchor=CreateFrame("Frame",nil,f); f.auraAnchor:EnableMouse(false)
    f.cast.icon=f.cast:CreateTexture(nil,"ARTWORK"); f.cast.icon:Hide()
    f.cast.fsIsNameplate=true
    if not f.cast.time then f.cast.time=H:Label(f.cast,"",0,0,48) end
    f.cast.time:SetWidth(48); f.cast.time:SetJustifyH("RIGHT")
end
function N:PartPoint(region,owner,key,relative,db)
    local p=db.positions[key]; region:ClearAllPoints(); region:SetPoint("TOPLEFT",owner,relative or "TOPLEFT",p.x,p.y)
end
local canvasKeys={"width","height","scale","fontSize","valueFontSize","outline","showName","showLevel","showHealth","showThreat","nameAlign","healthAlign","castHeight","castTime","auraCount","auraSize","auraSpacing","auraCountdown"}
local canvasParts={"name","healthText","level","threat","cast","auras"}
function N:StyleCanvas(f,db)
    local previous=f.fsStyleValues or {}
    local changed=false
    for i,key in ipairs(canvasKeys) do
        local value=db[key]
        if previous[i]~=value then previous[i]=value; changed=true end
    end
    for i,key in ipairs(canvasParts) do
        local position=db.positions[key]
        local index=#canvasKeys+2*i-1
        if previous[index]~=position.x or previous[index+1]~=position.y then
            previous[index],previous[index+1]=position.x,position.y
            changed=true
        end
    end
    if not changed then return end
    f.fsStyleValues=previous
    FS:ApplyFont(f.quest,math.max(16,db.valueFontSize+5),"OUTLINE")
    f:SetSize(db.width,db.height); f:SetScale(db.scale)
    f.health:ClearAllPoints(); f.health:SetPoint("TOPLEFT",2,-2); f.health:SetSize(db.width-4,db.height-4)
    f.name:SetSize(db.width,db.fontSize+4); self:PartPoint(f.name,f,"name",nil,db); FS:ApplyFont(f.name,db.fontSize,db.outline and "OUTLINE" or ""); f.name:SetJustifyH(db.nameAlign); f.name:SetShown(db.showName)
    f.value:SetSize(db.width-12,db.valueFontSize+4); self:PartPoint(f.value,f.health,"healthText",nil,db); f.value:SetJustifyH(db.healthAlign); f.value:SetShown(db.showHealth)
    f.level:SetSize(38,db.valueFontSize+4); self:PartPoint(f.level,f,"level","TOPRIGHT",db); f.level:SetShown(db.showLevel)
    f.threat:SetSize(db.width,db.valueFontSize+4); self:PartPoint(f.threat,f,"threat",nil,db); f.threat:SetShown(db.showThreat)
    for _,label in ipairs({f.value,f.level,f.threat,f.cast.label,f.cast.time}) do FS:ApplyFont(label,db.valueFontSize,db.outline and "OUTLINE" or "") end
    self:PartPoint(f.cast,f,"cast","BOTTOMLEFT",db); f.cast:SetSize(db.width,db.castHeight)
    f.cast.label:SetWidth(db.width-(db.castTime and 58 or 10)); f.cast.label:SetHeight(db.castHeight-2)
    f.cast.time:ClearAllPoints(); f.cast.time:SetPoint("RIGHT",-4,0); f.cast.time:SetHeight(db.castHeight); f.cast.time:SetShown(db.castTime)
    f.cast.icon:SetSize(db.castHeight,db.castHeight); f.cast.icon:ClearAllPoints(); f.cast.icon:SetPoint("RIGHT",f.cast,"LEFT",-3,0)
    self:PartPoint(f.auraAnchor,f,"auras",nil,db); f.auraAnchor:SetSize(db.auraCount*(db.auraSize+db.auraSpacing)-db.auraSpacing,db.auraSize)
    self:StyleAuras(f,db)
end
function N:StyleAura(f,db,i,cell)
    paintAura(cell,FS.Themes:Palette())
    cell:ClearAllPoints(); cell:SetPoint("TOPLEFT",f.auraAnchor,"TOPLEFT",(i-1)*(db.auraSize+db.auraSpacing),0); cell:SetSize(db.auraSize,db.auraSize)
    if cell.cooldown.SetHideCountdownNumbers then cell.cooldown:SetHideCountdownNumbers(not db.auraCountdown) end
end
function N:StyleAuras(f,db)
    if not f.auras then return end
    for i,cell in ipairs(f.auras) do self:StyleAura(f,db,i,cell) end
end
function N:HealthColor(unit,threat,db)
    local enemy=UnitCanAttack("player",unit)
    if db.threatColors and H:Safe(enemy) and enemy and type(threat)=="number" and threat>0 then
        return unpack(self.colors[threat==3 and "Red" or threat==2 and "Orange" or "Gold"])
    end
    local player=UnitIsPlayer(unit)
    if db.classColors and H:Safe(player) and player then return H:Color(unit) end
    if H:Safe(player) and not player then
        local reaction=FS.Tools:Call(UnitReaction,unit,"player")
        if FS.Tools:Number(reaction) then
            if reaction==4 then return unpack(self.colors[db.neutralColor or "Yellow"]) end
            if reaction>=1 and reaction<=3 then return unpack(self.colors[db.enemyColor]) end
        end
    end
    return unpack(self.colors[H:Safe(enemy) and enemy and db.enemyColor or db.friendlyColor])
end
function N:Paint(f,unit,selected,threat,db,hasTarget)
    f.health:SetStatusBarColor(self:PlateColor(f,unit,threat,db))
    self:PaintChrome(f,db,selected,FS.Themes:Palette())
    f:SetScale(db.scale*(selected and db.targetScale or 1))
    if f.fsEnemy and db.smartFade then self:SmartAlpha(f,db)
    else f:SetAlpha((selected or not hasTarget) and 1 or db.otherOpacity) end
end
function N:CastAppearance(f,unit,db)
    local bar=f.cast; bar.fsShowTime=db.castTime; bar.icon:Hide()
    if not db.showCast then bar:Hide() end
    if not bar:IsShown() then bar.fsCastUnit=nil; bar.fsEnd=nil; H:Countdown(bar.time,nil); return end
    if bar.fsCastUnit~=unit then FS.modules.UnitFrames:ReadCast(unit,bar) end
    bar.fsCastUnit=nil
    local color=self.colors[bar.fsLocked and "Gray" or db.castColor] or FS.Themes:Palette().accent
    bar:SetStatusBarColor(unpack(color))
    if bar.fsCastIcon and db.castIcon then bar.icon:SetTexture(bar.fsCastIcon); bar.icon:Show() end
    H:Countdown(bar.time,bar.fsShowTime and bar.fsEnd and bar.fsEnd/1000-GetTime(),true)
    return bar.fsCastID,bar.fsCastStart
end
function N:ApplyPreset(name)
    if InCombatLockdown() then FS:Print(FS.L.M_NAMEPLATES_LEAVE_COMBAT_TO_CHANGE_THE_NAMEPLATE); return end
    local db=FS.db.nameplates
    for key,value in pairs(self.designDefaults) do db[key]=self:CopyDesign(value) end
    db.scale=1
    if name=="Compact" then db.width=150; db.height=16; db.fontSize=11; db.valueFontSize=9; db.castHeight=12; db.auraSize=14; db.healthFormat="Percent"
    elseif name=="Large" then db.width=240; db.height=30; db.fontSize=16; db.valueFontSize=13; db.castHeight=22; db.auraSize=24; db.auraSpacing=4; db.positions.auras.y=-62
    elseif name=="Minimal" then db.height=12; db.fontSize=12; db.showLevel=false; db.showHealth=false; db.showThreat=false; db.debuffs=false; db.castHeight=12 end
    self:SettingsChanged()
end
