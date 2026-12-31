local P=FS.GamePanels
local v=P.views.Clock
local saved={GetGameTime,GetServerTime,date,GetCVar,SetCVar,C_Timer.NewTimer,StopwatchTicker,Stopwatch_IsPlaying,
    Stopwatch_Pause,Stopwatch_Play,Stopwatch_Clear,FS.Print}
local jobs,notices={},{}
local playing,writes=true,0
local oldFiring,oldDismiss=TimeManager_IsAlarmFiring,TimeManager_TurnOffAlarm
local firing=true
TimeManager_IsAlarmFiring=function() return firing end
TimeManager_TurnOffAlarm=function() firing=false end
local values={timeMgrAlarmEnabled="1",timeMgrAlarmTime="1210",timeMgrAlarmMessage="Guild meeting",timeMgrUseLocalTime="0",timeMgrUseMilitaryTime="1"}
GetGameTime=function() return 23,59 end
GetServerTime=function() return 45 end
date=function() return {hour=11,min=30,sec=0} end
GetCVar=function(name) return values[name] end
SetCVar=function() writes=writes+1 end
StopwatchTicker={timer=23,reverse=true}
Stopwatch_IsPlaying=function() return playing end
Stopwatch_Pause=function() playing=false end
Stopwatch_Play=function() playing=true end
Stopwatch_Clear=function() error("Opening FS2 must never clear the native stopwatch") end
FS.Print=function(_,message) notices[#notices+1]=message end
C_Timer.NewTimer=function(delay,callback)
    local j={delay=delay,done=callback,Cancel=function(self) self.cancelled=true end}
    jobs[#jobs+1]=j; return j
end
FS.Style:Clock(11,30,true)
FS.Style.clock.open:Click()
assert(P.active==v and v:IsShown())
local c=v.clock
assert(c.digits:GetText()=="23:59:45" and c.nativeAlarm:GetText():find("20:10"))
assert(playing and StopwatchTicker.timer==23 and c.native:IsShown())
assert(firing and c.dismiss:IsShown()); Click(c.dismiss); assert(not firing and not c.dismiss:IsShown())
Click(c.native); assert(not playing); Click(c.native); assert(playing)
Click(c.main); assert(c.digits:GetText()=="11:30:00")
Click(c.reset); assert(c.digits:GetText()=="11:30:00 AM")
Click(c.main); assert(c.digits:GetText()=="11:59:45 PM")
v:Select("watch")
Click(c.main); TEST.now=TEST.now+7
Click(c.lap); assert(c.lapLabels[1]:GetText():find("00:00:07"))
v:Close(); assert(not c.pulse:GetScript("OnUpdate") and playing)
TEST.now=TEST.now+10
P:Show("Clock","watch")
assert(c.digits:GetText()=="00:00:17")
Click(c.main); assert(not c.started and c.total==17)
Click(c.reset); assert(c.total==17)
Click(c.main); assert(not c.confirm and c.total==17 and not c.started)
Click(c.reset); assert(c.total==17)
Click(c.reset); assert(c.total==0 and #c.laps==0)
v:Select("timer")
c.duration:SetText("00:00:00"); Click(c.main); assert(not c.timer and #jobs==0)
c.duration:SetText("01:00"); Click(c.main)
assert(jobs[1].delay==60 and c.timer and not c.duration:IsShown())
TEST.now=TEST.now+12; Click(c.main)
assert(jobs[1].cancelled and math.abs(c.remaining-48)<.00001)
Click(c.main); assert(math.abs(jobs[2].delay-48)<.00001)
jobs[1].done(); assert(#notices==0 and c.timer)
v:Select("alarm")
c.at:SetText("24:15"); Click(c.main); assert(not c.alarm and #jobs==2)
c.at:SetText("00:00"); c.message:SetText("Next group"); Click(c.main)
assert(jobs[3].delay==15 and c.alarm and c.timer)
c.at:SetText("00:05"); Click(c.main); assert(not jobs[3].cancelled)
Click(c.main); assert(jobs[3].cancelled and jobs[4].delay==315)
v:Close()
assert(not c.pulse:GetScript("OnUpdate") and #notices==0)
jobs[2].done(); jobs[3].done(); jobs[4].done()
assert(#notices==2 and notices[2]:find("Next group") and not c.alarm and not c.timer)
assert(playing and StopwatchTicker.timer==23 and writes==0 and values.timeMgrAlarmMessage=="Guild meeting")
TimeManager_IsAlarmFiring,TimeManager_TurnOffAlarm=oldFiring,oldDismiss
GetGameTime,GetServerTime,date,GetCVar,SetCVar,C_Timer.NewTimer,StopwatchTicker,Stopwatch_IsPlaying,
    Stopwatch_Pause,Stopwatch_Play,Stopwatch_Clear,FS.Print=unpack(saved,1,12)
print("PASS: server and local time, native timer preservation, laps, countdown pause, midnight alarm and closed-window expiry")
