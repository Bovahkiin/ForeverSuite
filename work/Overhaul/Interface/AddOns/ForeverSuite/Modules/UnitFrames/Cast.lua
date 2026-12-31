local _, FS = ...
local U, H = FS.modules.UnitFrames, FS.HUD
U.castHeight=20
local function tickCast(bar) U:UpdateCastProgress(bar) end
-- Casts share their owner's card edge. Unit, group and nameplate layout
-- each own the geometry and the nameplate designer owns its fill color.
function U:PaintCastTheme(bar,p)
    bar:SetBackdropColor(unpack(p.card))
    bar:SetBackdropBorderColor(unpack(p.border))
    if not bar.fsIsNameplate then
        local c=bar.fsLocked and p.secondary or p.accent
        bar:SetStatusBarColor(unpack(c))
        if bar.timerChip then
            local surface=p.sidebar
            bar.timerChip:SetColorTexture(surface[1],surface[2],surface[3],.90)
            bar.time:SetTextColor(unpack(c))
        end
    end
end
function U:CreateCast(f)
    local bar=CreateFrame("StatusBar",nil,f,"BackdropTemplate")
    bar.fsThemeTransparent=true
    bar.fsIsNameplate=f.fsSecretAnchor
    H:Skin(bar,f.fsSecretAnchor)
    local main=f.fsEclipseUnit and not f.groupKind
    bar:SetSize(270,main and U.castHeight or 16)
    bar:SetPoint("TOPLEFT",f,"BOTTOMLEFT",0,main and 0 or -4)
    bar:SetStatusBarTexture(H.eclipseBar)
    bar.label=H:Label(bar,"",0,0,main and 190 or 210)
    bar.label:ClearAllPoints(); bar.label:SetPoint("LEFT",bar,"LEFT",main and 25 or 5,0)
    bar.label:SetHeight(main and 18 or 14)
    bar.time=H:Label(bar,"",0,0,main and 42 or 50)
    bar.time:ClearAllPoints(); bar.time:SetPoint("RIGHT",bar,"RIGHT",-5,0); bar.time:SetJustifyH("RIGHT")
    if bar.label.SetMaxLines then bar.label:SetMaxLines(1); bar.time:SetMaxLines(1) end
    if main then
        -- Create these once per owner, before the secure visibility watch.
        bar.spellIcon=bar:CreateTexture(nil,"ARTWORK")
        bar.spellIcon:SetSize(16,16); bar.spellIcon:SetPoint("LEFT",bar,"LEFT",3,0)
        bar.spellIcon:SetTexCoord(.07,.93,.07,.93)
        bar.timerChip=bar:CreateTexture(nil,"ARTWORK",nil,2)
        bar.timerChip:SetSize(50,18); bar.timerChip:SetPoint("RIGHT",bar,"RIGHT",-1,0)
        bar.time.fsFace=FS.boldFont
        FS:ApplyFont(bar.label,12,"OUTLINE"); FS:ApplyFont(bar.time,11,"")
    end
    self:PaintCastTheme(bar,FS.Themes:Palette())
    bar:SetScript("OnUpdate",tickCast)
    bar:EnableMouse(false); bar:Hide(); f.cast=bar
end
local function castDetails(bar,icon,locked,timed)
    if bar.fsIsNameplate then return end
    if bar.fsLocked~=locked then
        bar.fsLocked=locked
        U:PaintCastTheme(bar,FS.Themes:Palette())
    end
    if not bar.spellIcon then return end
    bar.spellIcon:SetTexture(icon or 134400)
    bar.timerChip:SetShown(timed)
end
function U:UpdateCastProgress(bar)
    if bar.startSeconds then
        local now=GetTime()
        local elapsed=now-bar.startSeconds
        local progress=math.max(0,math.min(1,elapsed/bar.durationSeconds))
        -- This value already advances every rendered frame. Native smoothing
        -- would continually chase it, making the fill lag or jump on refresh.
        local immediate=Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate
        if immediate then bar:SetValue(bar.channel and (1-progress) or progress,immediate)
        else bar:SetValue(bar.channel and (1-progress) or progress) end
        if bar.fsIsNameplate then
            H:Countdown(bar.time,bar.fsShowTime and bar.fsEnd and bar.fsEnd/1000-now,true)
        else
            H:Countdown(bar.time,bar.durationSeconds-elapsed)
        end
        if elapsed>=bar.durationSeconds then bar:Hide() end
    else
        -- Restricted timestamps go directly to the widget, without arithmetic.
        bar:SetValue(GetTime()*1000); H:Countdown(bar.time,nil)
    end
end
function U:ReadCast(unit,bar)
    local name, startTime, endTime, channel, locked, icon, id
    if UnitCastingInfo then
        local text, _, spellIcon, startMS, endMS, _, _, blocked, spellID = UnitCastingInfo(unit)
        name, startTime, endTime, locked, icon, id = text, startMS, endMS, blocked, spellIcon, spellID
    end
    if H:Safe(name) and not name and UnitChannelInfo then
        local text, _, spellIcon, startMS, endMS, _, blocked, spellID = UnitChannelInfo(unit)
        name, startTime, endTime, channel, locked, icon, id = text, startMS, endMS, true, blocked, spellIcon, spellID
    end
    icon=H:Safe(name) and name and H:SpellTexture(id,icon) or nil
    if bar.fsIsNameplate then
        -- Share one read with the immediately following appearance pass. A
        -- restricted cast GUID must not discard an otherwise public icon.
        bar.fsCastUnit=unit
        bar.fsCastIcon=icon
        bar.fsLocked=H:Safe(locked) and locked==true
        bar.fsCastID=FS.Tools:Number(id) and id or nil
        bar.fsCastStart=FS.Tools:Number(startTime) and startTime or nil
        bar.fsEnd=bar.fsCastStart and FS.Tools:Number(endTime) and endTime or nil
    end
    return name,startTime,endTime,channel,locked,icon
end
function U:RefreshCast(unit, frame)
    local f = frame or self.frames[unit]; if not f or not f.cast then return end
    local name,startTime,endTime,channel,locked,icon=self:ReadCast(unit,f.cast)
    f.cast.canInterrupt=H:Safe(locked) and locked==false and H:Safe(startTime) and H:Safe(endTime)
    if f.cast.kick then f.cast.kick:Hide() end
    -- No restricted timing values are used in Lua arithmetic.
    local validStart = not H:Safe(startTime) or type(startTime) == "number"
    local validEnd = not H:Safe(endTime) or type(endTime) == "number"
    if H:Safe(name) and name and validStart and validEnd then
        local bar=f.cast; bar.channelEnd=nil; bar.label:SetText(name)
        if H:Safe(startTime) and H:Safe(endTime) then
            local duration=(endTime-startTime)/1000
            if duration<=0 then bar.startSeconds=nil; bar:Hide(); return end
            local start=startTime/1000
            if bar.startSeconds~=start or bar.durationSeconds~=duration or bar.channel~=(channel==true) then
                bar:SetMinMaxValues(0,1); bar:SetReverseFill(false)
            end
            bar.startSeconds,bar.durationSeconds,bar.channel=start,duration,channel==true
        else
            bar.startSeconds=nil; bar.durationSeconds=nil; bar.channel=nil
            bar:SetMinMaxValues(startTime,endTime); bar:SetReverseFill(channel==true)
        end
        castDetails(bar,icon,H:Safe(locked) and locked==true,bar.startSeconds~=nil)
        bar:Show(); self:UpdateCastProgress(bar)
        if unit=="target" or f.fsSelected then FS.modules.Cooldowns:ShowInterrupt(bar) end
    else f.cast.channelEnd=nil; f.cast.startSeconds=nil; f.cast.durationSeconds=nil; f.cast:Hide() end
end
