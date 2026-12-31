local _,FS=...
local P,T,B=FS.GamePanels,FS.Tools,FS.modules.Bags
local pages={
    {key="clock",title="Clock",icon="Map"},
    {key="watch",title="Stopwatch",icon="Statistics"},
    {key="timer",title="Timer",icon="Cooldowns"},
    {key="alarm",title="Alarm",icon="MinimapButtons"},
}
local symbols={clock="Clock",watch="Activity",timer="Reset",alarm="Bell"}
local function cvar(k)
    local api=_G.C_CVar
    return T:Call(api and api.GetCVar or _G.GetCVar,k)
end
local function wall(localTime)
    local h,m,s
    if localTime then
        local d=T:Call(_G.date,"*t")
        if type(d)=="table" then h,m,s=d.hour,d.min,d.sec end
    else
        h,m=T:Call(_G.GetGameTime)
        local stamp=T:Call(_G.GetServerTime)
        if T:Number(stamp) then s=stamp%60 end
    end
    if T:Number(h) and T:Number(m) then return h*3600+m*60+(T:Number(s) and s or 0) end
end
local function format(seconds,short)
    if not seconds then return "--:--" end
    seconds=math.max(0,math.floor(seconds))
    local hour=math.floor(seconds/3600)
    local suffix=""
    if short then suffix=hour<12 and " AM" or " PM"; hour=(hour+11)%12+1 end
    return string.format("%02d:%02d:%02d",hour,math.floor(seconds/60)%60,seconds%60)..suffix
end
local function text(label,s)
    if label:GetText()~=s then label:SetText(s) end
end
local function elapsed(c) return c.total+(c.started and GetTime()-c.started or 0) end
local function readClient()
    local t=_G.StopwatchTicker
    if t and not (t.IsForbidden and t:IsForbidden()) and T:Number(t.timer) and FS.HUD:Safe(t.reverse) then
        local playing=T:Call(_G.Stopwatch_IsPlaying)==true
        if t.timer>0 or playing then return t.timer,t.reverse,playing end
    end
end
local function duration(c)
    local value=c.duration:GetText()
    local h,m,s=value:match("^(%d%d?):(%d%d):(%d%d)$")
    if not h then h=0; m,s=value:match("^(%d%d?):(%d%d)$") end
    h,m,s=tonumber(h),tonumber(m),tonumber(s)
    if m and m<60 and s<60 then return 3600*h+60*m+s end
end
local function update(c)
    local t=c.tab
    if t=="clock" then text(c.digits,format(wall(c.localTime),c.short))
    elseif t=="watch" then text(c.digits,format(elapsed(c)))
    elseif t=="timer" then text(c.digits,format(c.timer and math.ceil(c.timer.finish-GetTime()) or c.remaining or duration(c) or 0))
    elseif t=="alarm" then text(c.digits,c.alarm and format(c.alarm.time) or "--:--") end
    if t=="watch" then return end
    c.dismiss:SetShown(_G.TimeManager_TurnOffAlarm~=nil and T:Call(_G.TimeManager_IsAlarmFiring)==true)
    local sec,reverse,playing=readClient()
    local active=sec and _G.Stopwatch_Play and _G.Stopwatch_Pause and _G.Stopwatch_IsPlaying
    c.native:SetShown(not not active)
    if active then text(c.native,playing and "Pause WoW" or "Resume WoW") end
    text(c.clientTimer,sec and ((reverse and "WoW timer   " or "WoW stopwatch   ")..format(sec)) or "No active WoW stopwatch")
    text(c.server,"Server   "..format(wall(false),c.short))
    text(c.localClock,"Local   "..format(wall(true),c.short))
end
local function cancel(c,key)
    local task=c[key]
    c[key]=nil
    if task and task.handle and task.handle.Cancel then task.handle:Cancel() end
end
local function schedule(c,key,delay,message,time)
    cancel(c,key)
    local task={finish=GetTime()+delay,time=time,message=message}
    c[key]=task
    local function done()
        if c[key]~=task then return end
        c[key]=nil
        FS:Print(message)
        local kit=_G.SOUNDKIT
        if kit and kit.ALARM_CLOCK_WARNING_3 then T:Call(_G.PlaySound,kit.ALARM_CLOCK_WARNING_3) end
        if c.view:IsShown() and not InCombatLockdown() then
            if c.tab==key then c.feedback=message; c.confirm=nil end
            c.view:Render()
        end
    end
    if _G.C_Timer.NewTimer then task.handle=_G.C_Timer.NewTimer(delay,done)
    else _G.C_Timer.After(delay,done) end
end
local function alarmTime(c)
    local h,m=c.at:GetText():match("^%s*(%d%d?):(%d%d)%s*$")
    h,m=tonumber(h),tonumber(m)
    if h and h<24 and m<60 then return h*3600+m*60 end
end
local function action(c,which)
    if not c.view:IsShown() or InCombatLockdown() then return end
    local t=c.tab
    local confirmed=c.confirm==which
    if c.confirm and not confirmed and (which=="main" or which=="reset") then
        c.confirm=nil; c.view:Render(); return
    end
    c.feedback=nil; c.confirm=nil
    if which=="dismiss" then
        if T:Call(_G.TimeManager_IsAlarmFiring) then T:Call(_G.TimeManager_TurnOffAlarm) end
    elseif which=="client" then
        local sec,reverse,playing=readClient()
        if sec then T:Call(playing and _G.Stopwatch_Pause or _G.Stopwatch_Play) end
    elseif t=="clock" then
        if which=="main" then c.localTime=not c.localTime else c.short=not c.short end
    elseif t=="watch" then
        if which=="main" then
            if c.started then c.total=elapsed(c); c.started=nil else c.started=GetTime() end
        elseif which=="lap" and c.started then
            c.lapCount=c.lapCount+1
            table.insert(c.laps,1,"Lap "..c.lapCount.."      "..format(elapsed(c)))
            c.laps[7]=nil
        elseif which=="reset" then
            if confirmed then c.started=nil; c.total=0; c.laps={}; c.lapCount=0 else c.confirm=which end
        end
    elseif t=="timer" then
        if which=="reset" then
            if confirmed then cancel(c,"timer"); c.remaining=nil else c.confirm=which end
        elseif c.timer then
            c.remaining=math.max(0,c.timer.finish-GetTime()); cancel(c,"timer")
        else
            local seconds=c.remaining or duration(c)
            if seconds and seconds>0 then
                schedule(c,"timer",seconds,"Timer finished."); c.remaining=nil
            else c.feedback="Enter a duration from 00:01 to 99:59:59." end
        end
    elseif t=="alarm" then
        if c.alarm and not confirmed then c.confirm=which
        elseif which=="reset" then cancel(c,"alarm")
        else
            local at=alarmTime(c)
            local now=wall(c.localTime)
            if not now then c.feedback="This time source is unavailable."
            elseif not at then c.feedback="Enter a 24-hour time such as 19:30."
            else
                local delay=(at-now)%86400
                local msg=c.message:GetText():gsub("|","")
                schedule(c,"alarm",delay==0 and 86400 or delay,msg~="" and ("Alarm  ·  "..msg) or "Alarm",at)
                c.alarmLocal=c.localTime
            end
        end
    end
    c.view:Render()
end
local function label(host,title,x,y,w,font)
    local f=P:Label(host,title,x,y,w,font,font+1,true)
    f:SetJustifyH("CENTER")
    return f
end
local function build(v,f)
    local c={view=v,total=0,laps={},lapCount=0,localTime=cvar("timeMgrUseLocalTime")=="1",short=cvar("timeMgrUseMilitaryTime")=="0"}
    if not wall(c.localTime) and wall(not c.localTime) then c.localTime=not c.localTime end
    v.clock=c
    local function button(which,x,y,w)
        return P:Button(f,"",x,y,w,function() action(c,which) end)
    end
    c.banner=label(f,"",22,32,458,17)
    c.symbols={}
    for key,id in pairs(symbols) do
        local icon=FS.Eclipse:Icon(f,id,52); icon:SetPoint("TOPLEFT",225,-72); c.symbols[key]=icon
    end
    c.digits=label(f,"",24,145,454,44)
    c.note=label(f,"",28,216,448,14)
    c.note:SetHeight(44); c.note:SetWordWrap(true)
    c.duration=T:Edit(f,108,-278,286); c.duration:SetText("00:05:00")
    c.at=T:Edit(f,108,-278,286); c.at:SetText("19:30")
    c.message=T:Edit(f,108,-318,286); c.message:SetText("Raid reminder"); c.message:SetMaxLetters(80)
    c.presets={}
    for i,n in ipairs({5,10,30}) do
        c.presets[i]=P:Button(f,n.." min",108+(i-1)*98,322,90,function()
            c.duration:SetText(("00:%02d:00"):format(n)); c.feedback=nil; v:Render()
        end)
    end
    c.main=button("main",38,392,205); c.reset=button("reset",259,392,205)
    c.lap=button("lap",108,295,286); c.lap:SetText("Record lap")
    local function invalidate()
        if c.confirm then c.confirm=nil; c.view:Refresh() end
    end
    for _,field in ipairs({c.duration,c.at,c.message}) do
        field:SetScript("OnEnterPressed",function(b) b:ClearFocus() end)
        field:SetScript("OnTextChanged",invalidate)
    end
    local box=CreateFrame("Frame",nil,f,"BackdropTemplate"); box:SetPoint("TOPLEFT",498,-18); box:SetSize(364,436)
    B:StorageSkin(box,"section")
    c.side=label(box,"",10,24,344,17)
    c.server=label(box,"",10,76,344,19)
    c.localClock=label(box,"",10,114,344,19)
    c.nativeAlarm=label(box,"",12,151,340,14); c.nativeAlarm:SetWordWrap(true); c.nativeAlarm:SetHeight(55)
    c.dismiss=button("dismiss",553,229,254); c.dismiss:SetFrameLevel(box:GetFrameLevel()+2)
    c.dismiss:SetText("Dismiss WoW alarm")
    c.clientTimer=label(box,"",12,254,340,15)
    c.native=button("client",553,314,254); c.native:SetFrameLevel(box:GetFrameLevel()+2)
    c.tip=label(box,"",24,344,316,13); c.tip:SetWordWrap(true); c.tip:SetHeight(69)
    c.lapLabels={}
    for i=1,6 do c.lapLabels[i]=label(box,"",18,22+i*44,328,17) end
    c.pulse=CreateFrame("Frame",nil,f)
    c.pulse:SetScript("OnHide",function(b) b:SetScript("OnUpdate",nil) end)
    local elapsedSeconds=0
    c.tick=function(_,dt)
        elapsedSeconds=elapsedSeconds+dt
        if elapsedSeconds>=.25 then elapsedSeconds=0; update(c) end
    end
    return c
end
local function render(v,f,page)
    local c=v.clock or build(v,f)
    local key=page.key
    if c.tab~=key then
        c.confirm=nil; c.feedback=nil; c.tab=key
        c.duration:ClearFocus(); c.at:ClearFocus(); c.message:ClearFocus()
    end
    local p=FS.Themes:Palette()
    local watch=key=="watch"
    local timer=key=="timer"; local alarm=key=="alarm"
    local editing=timer and not c.timer and not c.remaining
    for tab,glyph in pairs(c.symbols) do glyph:SetShown(tab==key) end
    c.banner:SetTextColor(unpack(p.secondary)); c.side:SetTextColor(unpack(p.secondary))
    c.digits:SetTextColor(unpack(p.accent))
    c.duration:SetShown(editing); c.at:SetShown(alarm); c.message:SetShown(alarm)
    for _,b in ipairs(c.presets) do b:SetShown(editing) end
    c.lap:SetShown(watch); c.lap:SetEnabled(c.started~=nil)
    c.main:SetEnabled(key~="clock" or wall(not c.localTime)~=nil)
    c.reset:SetEnabled(true)
    local source=c.localTime and "Local time" or "Server time"
    local note
    c.banner:SetText(page.title)
    if watch then
        c.main:SetText(c.started and "Pause" or c.total>0 and "Resume" or "Start")
        c.reset:SetText("Reset"); c.reset:SetEnabled(c.started~=nil or c.total>0)
        note="The stopwatch keeps running when this window is closed."
    elseif timer then
        c.main:SetText(c.timer and "Pause" or c.remaining and "Resume" or "Start timer")
        c.reset:SetText("Reset"); c.reset:SetEnabled(c.timer~=nil or c.remaining~=nil)
        note=editing and "Duration in hours, minutes and seconds" or c.timer and "Counting down" or "Paused"
    elseif alarm then
        c.main:SetText(c.alarm and "Replace alarm" or "Set alarm")
        c.reset:SetText("Cancel alarm"); c.reset:SetEnabled(c.alarm~=nil)
        if c.alarm then c.banner:SetText(c.alarmLocal and "Alarm · Local time" or "Alarm · Server time") end
        note=source.."   ·   HH:MM and message"
    else
        c.main:SetText(c.localTime and "Use server time" or "Use local time")
        c.reset:SetText(c.short and "Use 24-hour time" or "Use 12-hour time")
        c.banner:SetText(source)
        note="Clock preferences apply to this window and new FS2 alarms."
    end
    if c.confirm then
        c[c.confirm]:SetText("Confirm")
        c[c.confirm=="main" and "reset" or "main"]:SetText("Keep current")
        note="Click Confirm to "..(c.confirm=="main" and "replace this alarm." or alarm and "cancel this alarm." or "reset this "..page.title:lower()..".")
    end
    c.note:SetText(c.feedback or note)
    c.side:SetText(watch and "Recent laps" or "Time Manager")
    for _,b in ipairs({c.server,c.localClock,c.nativeAlarm,c.clientTimer}) do b:SetShown(not watch) end
    c.native:Hide(); c.dismiss:Hide()
    for i,l in ipairs(c.lapLabels) do l:SetShown(watch); l:SetText(c.laps[i] or (i==1 and "No laps yet" or "")) end
    local minutes=tonumber(cvar("timeMgrAlarmTime"))
    local alarmOn=cvar("timeMgrAlarmEnabled")
    local active=alarmOn=="1" and minutes and minutes>=0 and minutes<1440
    c.nativeAlarm:SetText(active and ("WoW alarm   "..format(minutes*60,c.short)..(cvar("timeMgrUseLocalTime")=="1" and " local" or " server").."\n"..T:Text(cvar("timeMgrAlarmMessage"))) or alarmOn=="0" and "WoW alarm off" or "")
    c.tip:SetText(watch and "The six newest laps stay here until you reset this stopwatch." or
        "FS2 timers and one-time alarms last until logout or reload. Your WoW alarm stays separate.")
    update(c); c.pulse:SetScript("OnUpdate",c.tick)
end
P:Register("Clock",{
    title="Clock",icon="Cooldowns",summary="Server and local time, stopwatch, countdowns and alarms.",
    available=function() return not not (_G.GetTime and (_G.GetGameTime or _G.date) and _G.C_Timer and _G.C_Timer.After) end,
    pages=function() return pages end,custom=render,events={"CVAR_UPDATE"},
    event=function(_,_,name) return T:Text(name):lower():find("timemgr",1,true)==1 end,
    leave=function(v)
        local c=v.clock
        if c then
            c.pulse:SetScript("OnUpdate",nil)
            c.tab=nil; c.confirm=nil; c.feedback=nil
            c.duration:ClearFocus(); c.at:ClearFocus(); c.message:ClearFocus()
        end
    end,
})
