local _, FS = ...
local U, H = FS.modules.UnitFrames, FS.HUD
local function tickCast(bar) U:UpdateCastProgress(bar) end
function U:CreateCast(f)
    local bar = CreateFrame("StatusBar", nil, f, "BackdropTemplate"); H:Skin(bar,f.fsSecretAnchor)
    -- Compact frames (target, focus) get a cast bar as wide as the frame, with the remaining time on the right.
    local width = f.compact and 226 or 270
    bar:SetSize(width, 18); bar:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -4)
    bar:SetStatusBarTexture(H.texture); bar:SetStatusBarColor(0.12, 0.72, 0.86)
    bar.label = H:Label(bar, "", 5, -3, width - 60); bar.label:SetHeight(14)
    bar.time = H:Label(bar, "", 0, -3, 50); bar.time:ClearAllPoints(); bar.time:SetPoint("RIGHT", bar, "RIGHT", -5, 0); bar.time:SetJustifyH("RIGHT")
    bar:SetScript("OnUpdate",tickCast)
    bar:EnableMouse(false); bar:Hide(); f.cast = bar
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
function U:RefreshCast(unit, frame)
    local f = frame or self.frames[unit]; if not f or not f.cast then return end
    local name, startTime, endTime, channel, locked
    if UnitCastingInfo then
        local text, _, _, startMS, endMS, _, _, blocked = UnitCastingInfo(unit)
        name, startTime, endTime, locked = text, startMS, endMS, blocked
    end
    if H:Safe(name) and not name and UnitChannelInfo then
        local text, _, _, startMS, endMS, _, blocked = UnitChannelInfo(unit)
        name, startTime, endTime, channel, locked = text, startMS, endMS, true, blocked
    end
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
        bar:Show(); self:UpdateCastProgress(bar)
        if unit=="target" or f.fsSelected then FS.modules.Cooldowns:ShowInterrupt(bar) end
    else f.cast.channelEnd=nil; f.cast.startSeconds=nil; f.cast.durationSeconds=nil; f.cast:Hide() end
end
