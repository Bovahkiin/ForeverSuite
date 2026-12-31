local _,FS=...
local W=FS.WindowManager
local H,T=FS.HUD,FS.Tools
local icons="Interface\\AddOns\\"..FS.name.."\\Assets\\Eclipse\\Icons\\"
local function formatNumber(n)
    local s=tostring(math.floor(n or 0))
    local out=s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,","")
    return out
end
local function formatDuration(seconds)
    if not seconds or seconds<=0 then return nil end
    if seconds<60 then return "< 1m" end
    local mins=math.floor(seconds/60+.5)
    if mins<60 then return mins.."m" end
    local hrs=math.floor(mins/60)
    return string.format("%dh %dm",hrs,mins%60)
end
local standingLabels={"Hated","Hostile","Unfriendly","Neutral","Friendly","Honored","Revered","Exalted"}
local standingColors={
    {0.80,0.16,0.16},{0.80,0.16,0.16},{0.88,0.44,0.14},{0.88,0.78,0.22},
    {0.18,0.78,0.34},{0.18,0.78,0.34},{0.14,0.74,0.68},{0.20,0.76,0.94},
}
local function watchedReputation()
    if C_Reputation and type(C_Reputation.GetWatchedFactionData)=="function" then
        local data=T:Call(C_Reputation.GetWatchedFactionData)
        if type(data)=="table" and T:Text(data.name)~="" then
            local bMin=T:Number(data.currentReactionThreshold) and data.currentReactionThreshold or 0
            local bMax=T:Number(data.nextReactionThreshold) and data.nextReactionThreshold or 0
            local val=T:Number(data.currentStanding) and data.currentStanding or bMin
            if bMax>bMin then
                return {name=data.name,standing=T:Number(data.reaction) and data.reaction or 4,min=bMin,max=bMax,value=val}
            end
        end
    end
    if type(GetWatchedFactionInfo)=="function" then
        local name,standing,bMin,bMax,val=T:Call(GetWatchedFactionInfo)
        if T:Text(name)~="" and T:Number(bMin) and T:Number(bMax) and bMax>bMin then
            return {name=name,standing=T:Number(standing) and standing or 4,min=bMin,max=bMax,value=T:Number(val) and val or bMin}
        end
    end
end
function W:ExperienceMode()
    local xp,max=T:Call(UnitXP,"player"),T:Call(UnitXPMax,"player")
    if T:Number(xp) and T:Number(max) and max>0 then return "xpFill" end
    if watchedReputation() then return "reputation" end
end
local function experiencePulse(parent,layer,duration)
    local texture=parent:CreateTexture(nil,layer)
    local group=texture:CreateAnimationGroup()
    local fade=group:CreateAnimation("Alpha")
    fade:SetFromAlpha(1); fade:SetToAlpha(0); fade:SetDuration(duration)
    group:SetScript("OnFinished",function() texture:Hide() end)
    texture:Hide()
    return texture,group
end

local function rect(f,x,y,w,h)
    local t=f:CreateTexture(nil,"ARTWORK")
    t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y); t:SetSize(w,h)
    return t
end
local function label(f,x,y,w,h,size,align)
    local t=H:Label(f,"",x,-y,w)
    t.fsFace=FS.boldFont; FS:ApplyFont(t,size,"")
    t:SetHeight(h); t:SetWordWrap(false); t:SetJustifyH(align or "LEFT"); t:SetJustifyV("MIDDLE")
    return t
end
-- Both preview and live use the same geometry. Only the live bar owns animations and input.
local function createCard(parent,live)
    local f=CreateFrame("Frame",live and "ForeverSuiteExperience" or nil,parent,"BackdropTemplate")
    f.fsFontModule="QoL"; f.fsThemeTransparent=true
    H:Skin(f); f:SetSize(600,32); f:EnableMouse(live)
    f.badge=rect(f,3,3,74,26)
    f.rail=rect(f,3,3,2,26)
    f.emblem=rect(f,9,8,16,16); f.emblem:SetDrawLayer("OVERLAY")
    f.level=label(f,26,3,48,26,13,"CENTER")
    f.tile=f:CreateTexture(nil,"ARTWORK"); f.tile:SetSize(60,26); f.tile:SetPoint("RIGHT",f,"RIGHT",-3,0)
    f.percent=label(f,0,0,60,26,15,"CENTER")
    f.percent:ClearAllPoints(); f.percent:SetPoint("CENTER",f.tile)
    f.text=label(f,87,1,250,18,12); f.text:SetTextColor(.96,.96,1)
    f.detail=label(f,0,0,0,18,11,"RIGHT"); f.detail:ClearAllPoints(); f.detail:SetPoint("TOPRIGHT",f,"TOPRIGHT",-73,-1)
    f.moon=f:CreateTexture(nil,"OVERLAY"); f.moon:SetTexture(icons.."Moon.png"); f.moon:SetSize(13,13)
    f.moon:SetPoint("RIGHT",f.detail,"LEFT",-4,0)
    f.bar=CreateFrame("StatusBar",nil,f); f.bar:SetPoint("TOPLEFT",f,"TOPLEFT",87,-20)
    f.bar:SetSize(440,7); f.bar:SetStatusBarTexture(H.eclipseBar); f.bar:EnableMouse(false)
    f.bg=f.bar:CreateTexture(nil,"BACKGROUND"); f.bg:SetAllPoints()
    f.rested=CreateFrame("StatusBar",nil,f.bar)
    f.rested:SetHeight(7); f.rested:SetStatusBarTexture(H.eclipseBar); f.rested:EnableMouse(false)
    f.rested:SetMinMaxValues(0,1); f.rested:SetValue(1)
    local fx=CreateFrame("Frame",nil,f.bar); fx:SetAllPoints(f.bar)
    fx:SetFrameLevel(f.rested:GetFrameLevel()+1); fx:EnableMouse(false)
    f.glow=fx:CreateTexture(nil,"ARTWORK"); f.glow:SetSize(2,9)
    f.marks={}
    for i=1,9 do local mark=fx:CreateTexture(nil,"OVERLAY"); mark:SetSize(1,7); f.marks[i]=mark end
    if live then
        f.gain,f.gainPulse=experiencePulse(fx,"ARTWORK",.56)
        f.levelFlash,f.levelPulse=experiencePulse(fx,"OVERLAY",.95)
        f.levelFlash:SetAllPoints(fx)
    end
    return f
end
local function paint(f,p)
    f.palette=p
    local a,b=p.accent,p.secondary
    f:SetBackdropColor(p.surface[1],p.surface[2],p.surface[3],.97)
    f:SetBackdropBorderColor(unpack(f.hovered and a or p.border))
    f.badge:SetColorTexture(unpack(p.selected)); f.tile:SetColorTexture(unpack(p.card))
    f.rail:SetColorTexture(unpack(a)); FS.Eclipse:TintIcon(f.emblem,a)
    f.level:SetTextColor(unpack(a)); f.percent:SetTextColor(unpack(a))
    f.detail:SetTextColor(unpack(f.repColor or b)); FS.Eclipse:TintIcon(f.moon,b)
    f.bg:SetColorTexture(unpack(p.button)); f.bar:SetStatusBarColor(unpack(a))
    f.rested:SetStatusBarColor(b[1],b[2],b[3],.7)
    f.glow:SetColorTexture(.6+a[1]*.4,.6+a[2]*.4,.6+a[3]*.4,1)
    for _,mark in ipairs(f.marks) do mark:SetColorTexture(p.surface[1],p.surface[2],p.surface[3],.76) end
    if f.gain then
        f.gain:SetColorTexture(1,1,1,.75)
        f.levelFlash:SetColorTexture(b[1],b[2],b[3],.95)
    end
end
function W:PaintExperience()
    if self.experience then paint(self.experience,FS.Themes:Palette()) end
end
local function render(f,p,width,cur,total,rested,level,rep)
    local track=width-160
    if f.cardWidth~=width then
        f.cardWidth=width; f:SetWidth(width); f.bar:SetWidth(track)
        for i,mark in ipairs(f.marks) do
            mark:ClearAllPoints(); mark:SetPoint("CENTER",f.bar,"LEFT",math.floor(track*i/10+.5),0)
        end
    end
    local idx=rep and math.max(1,math.min(8,math.floor(rep.standing)))
    local color=idx and standingColors[idx]
    if f.palette~=p or f.repColor~=color then
        f.repColor=color; paint(f,p)
    end
    local mode=rep and "reputation" or "xp"
    if f.mode~=mode then
        f.mode=mode; f.emblem:SetTexture(icons..(rep and "Shield.png" or "Sparkles.png"))
    end
    f.level:SetText(rep and "REP" or (level and ("LV "..level) or "XP"))
    f.percent:SetText(math.floor(cur/total*100).."%")
    local amounts=formatNumber(cur).." / "..formatNumber(total)
    local detail=idx and standingLabels[idx] or (rested>0 and formatNumber(rested).." rested")
    f.text:SetText(rep and rep.name or (amounts.." XP"))
    local reserve=0
    if detail and track>=300 then
        f.detail:SetText(detail)
        local measured=f.detail.GetUnboundedStringWidth and f.detail:GetUnboundedStringWidth() or #detail*8
        local needed=math.ceil(measured)+2
        local space=needed+(rep and 12 or 29)
        local caption=f.text.GetUnboundedStringWidth and f.text:GetUnboundedStringWidth() or 150
        if track-space>=math.min(caption,rep and 150 or track) then
            f.detail:SetWidth(needed); reserve=space
        end
    end
    f.text:SetWidth(track-reserve)
    f.detail:SetShown(reserve>0); f.moon:SetShown(not rep and reserve>0)
    f.bar:SetMinMaxValues(0,total); f.bar:SetValue(cur)
    local edge=cur/total*track
    local bonus=math.min(rested,total-cur)/total*track
    f.rested:SetShown(bonus>=1)
    if bonus>=1 then
        f.rested:ClearAllPoints(); f.rested:SetPoint("LEFT",f.bar,"LEFT",edge,0)
        f.rested:SetWidth(bonus)
    end
    f.glow:ClearAllPoints(); f.glow:SetPoint("RIGHT",f.bar,"LEFT",edge,0); f.glow:SetShown(edge>=2)
    return amounts,idx and standingLabels[idx]
end
function W:DrawExperienceSample(parent,theme)
    if not parent.xpSample then
        parent.xpSample=createCard(parent,false)
        parent.xpSample:SetPoint("CENTER")
    end
    local f=parent.xpSample
    render(f,FS.Themes:Palette(theme),600,24600,39000,8400,34)
    f:SetScale(math.min(parent:GetWidth()/600,parent:GetHeight()/32))
end

local function stopPulses(f)
    f.gainPulse:Stop(); f.gain:Hide(); f.levelPulse:Stop(); f.levelFlash:Hide()
end
function W:TrackExperienceSession(xp,maximum,level)
    local now=T:Call(GetTime) or 0
    local s=self.xpSession
    if not s or now<s.started then
        s={started=now,gained=0}
        self.xpSession=s
    end
    local leveled=level and s.lastLevel and level>s.lastLevel
    local delta=0
    if leveled then
        delta=s.rollover and (s.rollover+math.max(0,xp-s.lastXP)) or (math.max(0,s.lastMax-s.lastXP)+xp)
        s.rollover=nil
    elseif s.lastLevel and s.lastMax and maximum>s.lastMax then
        -- Some clients report the next XP range before the level event.
        s.rollover=math.max(0,s.lastMax-s.lastXP)+xp
    elseif s.lastMax==maximum and xp>s.lastXP then
        delta=xp-s.lastXP
    end
    s.gained=s.gained+delta
    s.lastXP,s.lastMax=xp,maximum
    if level then s.lastLevel=level end
    return s,leveled,delta
end
local function showInfo(f)
    GameTooltip:SetOwner(f,"ANCHOR_BOTTOM")
    GameTooltip:AddLine(f.tooltipTitle or "Experience")
    GameTooltip:AddLine(f.tooltip or "",1,1,1)
    if f.tooltipRate then GameTooltip:AddLine(f.tooltipRate,.72,.92,1) end
    GameTooltip:Show()
end
local function hover(f)
    f.hovered=true; f:SetBackdropBorderColor(unpack(f.palette.accent)); showInfo(f)
end
local function leave(f)
    f.hovered=nil; f:SetBackdropBorderColor(unpack(f.palette.border))
    if not GameTooltip.IsOwned or GameTooltip:IsOwned(f) then GameTooltip:Hide() end
end
local nativeNames={"StatusTrackingBarManager","MainMenuExpBar","MainMenuBarMaxLevelBar","ReputationWatchBar"}
local function syncNative(self,enabled)
    if not InCombatLockdown() then
        for _,name in ipairs(nativeNames) do
            local native=_G[name]
            if native and not (native.IsForbidden and native:IsForbidden())
                and (enabled or self.xpNative[native] and self.xpNative[native].hidden) then
                local state=self.xpNative[native]
                if not state then
                    state={alpha=native:GetAlpha()}; self.xpNative[native]=state
                    hooksecurefunc(native,"SetAlpha",function(f)
                        if state.hidden and not state.setting and not (InCombatLockdown() and f.IsProtected and f:IsProtected()) then
                            state.setting=true; f:SetAlpha(0); state.setting=false
                        end
                    end)
                end
                local alpha=native:GetAlpha()
                if T:Number(alpha) then
                    if enabled and not state.hidden then state.alpha=alpha end
                    state.hidden=enabled
                    if enabled or alpha==0 then
                        state.setting=true; native:SetAlpha(enabled and 0 or state.alpha); state.setting=false
                    end
                end
                FS.modules.Character:NativeMouse(native,enabled)
            end
        end
    end
    if not enabled and not InCombatLockdown() then
        for frame,state in pairs(self.native) do if state.points then
            state.placing=true; FS.HUD:RestorePoints(frame,state.points); state.placing=false; state.points=nil
        end end
    end
end
local function updateXP(self,f,width,xp,maximum,levelUp)
    local rested=T:Call(GetXPExhaustion)
    rested=T:Number(rested) and math.max(0,rested) or 0
    local level=T:Call(UnitLevel,"player")
    level=T:Number(level) and level>0 and level or nil
    -- PLAYER_LEVEL_UP can precede both the XP reset and UnitLevel changing.
    if T:Number(levelUp) then self.pendingLevel=levelUp end
    local old=self.xpSession
    if self.pendingLevel then level=math.max(level or 0,self.pendingLevel) end
    if old and old.lastLevel then
        level=math.max(level or 0,old.lastLevel)
        if level>old.lastLevel and not old.rollover and old.lastXP==xp and old.lastMax==maximum then return end
    end
    self.pendingLevel=nil
    local amounts=render(f,FS.Themes:Palette(),width,xp,maximum,rested,level)
    local session,leveled,delta=self:TrackExperienceSession(xp,maximum,level)
    if leveled then
        stopPulses(f); f.levelFlash:Show(); f.levelPulse:Play()
    elseif delta>0 then
        local track=width-160
        f.gain:ClearAllPoints(); f.gain:SetPoint("LEFT",f.bar,"LEFT",(xp-delta)/maximum*track,0)
        f.gain:SetSize(math.max(1,delta/maximum*track),7)
        f.gainPulse:Stop(); f.gain:Show(); f.gainPulse:Play()
    end
    f.tooltipTitle="Experience"
    f.tooltip=amounts.." | "..formatNumber(maximum-xp).." to next level"..(rested>0 and " | Rested: "..formatNumber(rested) or "")
    f.tooltipRate=nil
    if session.gained>0 then
        local elapsed=math.max(1,(T:Call(GetTime) or session.started)-session.started)
        local xph=math.floor(session.gained/elapsed*3600+.5)
        local eta=xph>0 and formatDuration((maximum-xp)/(xph/3600)) or nil
        f.tooltipRate=string.format("Session: +%s XP | %s XP/hr%s",formatNumber(session.gained),formatNumber(xph),eta and (" | Est. to level: "..eta) or "")
    end
end
local xpEvents={"PLAYER_XP_UPDATE","PLAYER_LEVEL_UP","UPDATE_EXHAUSTION","UPDATE_FACTION","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}
function W:UpdateExperience(levelUp,event)
    if not FS.db then return end
    local enabled=FS:IsModuleEnabled("ActionBars") and not FS.Compatibility.featureOff.experience
    if self.watchExperience~=enabled then
        self.watchExperience=enabled
        for _,key in ipairs(xpEvents) do FS:SetClientEventEnabled(self.events,key,enabled) end
    end
    if not event or event=="ADDON_LOADED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then
        syncNative(self,enabled)
    end
    if not enabled then
        local f=self.experience
        if f then
            FS.Visibility:SetShown("ExperienceBar",f,false)
            if f.mode then f.mode=nil; f.tooltipRate=nil; stopPulses(f) end
        end
        return
    end
    if not self.experience then
        local f=createCard(UIParent,true); self.experience=f
        f:SetClampedToScreen(true); f:SetPoint("TOP",UIParent,"TOP",0,-10)
        paint(f,FS.Themes:Palette())
        f:SetScript("OnEnter",hover); f:SetScript("OnLeave",leave)
        f:SetScript("OnHide",function(frame) if frame.hovered then leave(frame) end end)
        FS.Layout:Register("ExperienceBar",f,"Experience")
    end
    local f=self.experience
    local xp,maximum=T:Call(UnitXP,"player"),T:Call(UnitXPMax,"player")
    local valid=T:Number(xp) and T:Number(maximum) and maximum>0
    local rep=enabled and not valid and watchedReputation() or nil
    local showBar=enabled and (valid or rep~=nil)
    FS.Visibility:SetShown("ExperienceBar",f,showBar)
    if not showBar then
        f.mode=nil; f.tooltipRate=nil; stopPulses(f)
        return
    end
    local screen=UIParent:GetWidth()
    local width=T:Number(screen) and screen>0 and math.max(254,math.min(600,screen-56)) or 600
    if not event and not InCombatLockdown() and not FS.db.layout.frames.ExperienceBar then
        f:ClearAllPoints(); f:SetPoint("TOP",UIParent,"TOP",0,-10); f:SetScale(1)
    end
    if valid then
        updateXP(self,f,width,math.max(0,math.min(xp,maximum)),maximum,levelUp)
    else
        local span=rep.max-rep.min
        local cur=math.max(0,math.min(span,rep.value-rep.min))
        stopPulses(f)
        local amounts,standing=render(f,FS.Themes:Palette(),width,cur,span,0,nil,rep)
        f.tooltipTitle="Reputation: "..rep.name
        f.tooltip=standing.." | "..amounts.." ("..f.percent:GetText()..") | "..formatNumber(span-cur).." remaining"
        f.tooltipRate=nil
    end
    if f.hovered and (not GameTooltip.IsOwned or GameTooltip:IsOwned(f)) then showInfo(f) end
end
W.events=CreateFrame("Frame")
for _,event in ipairs({"ADDON_LOADED","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"}) do FS:RegisterClientEvent(W.events,event) end
W.events:SetScript("OnEvent",function(_,event,arg)
    if not FS.initialized then return end
    if event=="ADDON_LOADED" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then W:Install() end
    if not W.watchExperience then return end
    if event=="UPDATE_FACTION" and W.experience and W.experience.mode=="xp" then return end
    if (event=="PLAYER_LEVEL_UP" or event=="UPDATE_FACTION") and FS.Compatibility:Loaded("VitalFrame") then
        FS.Compatibility:QueueConflictScan()
    end
    W:UpdateExperience(event=="PLAYER_LEVEL_UP" and arg or nil,event)
end)
