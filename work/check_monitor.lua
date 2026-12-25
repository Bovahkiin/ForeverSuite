-- TEST: Combat History records current native group totals after combat and compares only matching bosses and difficulties
ResetTest(); local FS=ForeverSuite; local C=FS.modules.Combat
local oldEnum,meter,hub=Enum,C_DamageMeter,ForeverSuiteHub
ForeverSuiteHub={schemaVersion=2,characters={}}
Enum={DamageMeterType={DamageDone=1,HealingDone=2,Deaths=3,Interrupts=4},DamageMeterSessionType={Current=1,Overall=2}}
local calls=0
local values={30000,12000,3,7}
C_DamageMeter={GetCombatSessionFromType=function() error('Expected session ID') end,
    GetCombatSessionFromID=function(id,metric)
        calls=calls+1
        assert(id==123 and not InCombatLockdown())
        if metric==2 then return {combatSources={{totalAmount=3000},{totalAmount=9000}}} end
        return {totalAmount=values[metric],durationSeconds=30}
    end}
C:Reset(); C:Data().session='Overall'; C:Data().selfOnly=true
local function pull(difficulty,success)
    local before=calls
    TEST.combat=true
    C:Event('ENCOUNTER_START',66,'Nightfall',difficulty,10)
    C:Event('PLAYER_REGEN_DISABLED')
    for i=1,10 do C:Event('DAMAGE_METER_COMBAT_SESSION_UPDATED',1,123) end
    TEST.now=TEST.now+28
    assert(calls==before)
    TEST.combat=false
    C:Event('PLAYER_REGEN_ENABLED')
    C:Event('PLAYER_REGEN_ENABLED')
    C:Event('ENCOUNTER_END',66,'Nightfall',difficulty,10,success)
    Drain()
    assert(calls==before+4)
end
pull(1,0); pull(2,0)
values={33000,12000,1,10}; pull(1,1)
local list=FS.Hub:Characters()[FS.Extensions:CharacterKey()].fights
assert(#list==3 and list[1].dps==1100 and list[1].hps==400 and list[1].result=='Kill' and list[2].result=='Wipe')
assert(list[1].duration==30 and list[1].interrupts==10 and list[1].deaths==1)
SlashCmdList.FOREVERSUITE('history')
local f=C.window; assert(f:IsShown() and f.actionButtons[4]:GetText()=='Live report')
f.cells[1]:Click()
assert(f.status:GetText():find('vs #1',1,true) and f.status:GetText():find('DPS +100',1,true) and f.status:GetText():find('Deaths -2',1,true))
assert(not f.actionButtons[1]:IsShown())
f.actionButtons[6]:Click(); assert(#list==3); f.actionButtons[6]:Click(); assert(#list==0)
f.actionButtons[4]:Click(); assert(not C.historyView and f.actionButtons[1]:IsShown())
f:Hide(); C:Reset(); Enum,C_DamageMeter,ForeverSuiteHub=oldEnum,meter,hub

-- TEST: Legacy fight summaries separate pulls, enforce retention and respect recording, character and hub settings
ResetTest(); local FS=ForeverSuite; local C=FS.modules.Combat
local hub,guid,meter=ForeverSuiteHub,UnitGUID,C_DamageMeter
ForeverSuiteHub={schemaVersion=2,characters={}}
UnitGUID=function() return 'me' end
C_DamageMeter=nil
C:Reset(); C:Data().historyLimit=10
local function fight(amount)
    TEST.combat=true
    C:Event('PLAYER_REGEN_DISABLED')
    C:Record(0,'SWING_DAMAGE',false,'me','Player',0,0,'enemy','Enemy',0,0,amount)
    C:Record(0,'SPELL_HEAL',false,'me','Player',0,0,'me','Player',0,0,17,'Heal',2,100,25)
    TEST.now=TEST.now+5
    TEST.combat=false; C:Event('PLAYER_REGEN_ENABLED'); Drain()
end
for i=1,12 do fight(i*100) end
local list=FS.Hub:Characters()[FS.Extensions:CharacterKey()].fights
assert(#list==10 and list[1].dps==240 and list[10].dps==60 and list[1].hps==15 and list[1].deaths==0)
C:ShowHistory(); assert(#C.rows==10); C.window.actionButtons[5]:Click(); assert(#C.rows==0)
C.window.actionButtons[5]:Click(); assert(#C.rows==10)
local player=TEST.units.player.name; TEST.units.player.name='Alternate'; C:Refresh(); assert(#C.rows==0)
TEST.units.player.name=player; C:Data().historyLimit=0; fight(10)
C:Data().historyLimit=20; C:Data().report=false; fight(20)
C:Data().report=true; FS.Hub.locked=true; fight(30); FS.Hub.locked=nil
assert(#list==10 and list[1].dps==240)
C:SetHistoryView(false); C.window:Hide(); C:Reset()
ForeverSuiteHub,UnitGUID,C_DamageMeter=hub,guid,meter

-- TEST: Combat History handles quick pulls, protected values, delayed native reports and abandoned pending captures
ResetTest(); local FS=ForeverSuite; local C=FS.modules.Combat
local oldEnum,meter,hub,secret,progress=Enum,C_DamageMeter,ForeverSuiteHub,issecretvalue,IsEncounterInProgress
ForeverSuiteHub={schemaVersion=2,characters={}}
local marker={}
issecretvalue=function(v) return v==marker end
Enum={DamageMeterType={DamageDone=1,HealingDone=2},DamageMeterSessionType={Current=1}}
local calls=0
local function read(id,metric)
    calls=calls+1
    assert(not TEST.combat)
    if metric==2 then return {totalAmount=marker,combatSources=marker} end
    return {durationSeconds=10,totalAmount=id*100}
end
C_DamageMeter={GetCombatSessionFromID=read,GetCombatSessionFromType=function(session,metric)
    if calls<6 then calls=calls+1; return nil end
    return read(session,metric)
end}
C:Reset()
for i=1,2 do
    TEST.combat=true; C:Event('PLAYER_REGEN_DISABLED')
    C:Event('DAMAGE_METER_COMBAT_SESSION_UPDATED',1,i)
    TEST.combat=false; C:Event('PLAYER_REGEN_ENABLED')
end
Drain()
local list=FS.Hub:Characters()[FS.Extensions:CharacterKey()].fights
assert(calls==4 and #list==2 and list[1].dps==20 and list[2].dps==10 and list[1].hps==nil)
IsEncounterInProgress=function() return true end
C:Event('ENCOUNTER_START',42,'Example',1,5)
C:Event('PLAYER_REGEN_ENABLED'); Drain()
assert(calls==4)
C:Event('ENCOUNTER_END',42,'Example',1,5,0); Drain()
assert(calls==8 and #list==3 and list[1].result=='Wipe')
C:Event('PLAYER_REGEN_DISABLED'); C:Event('PLAYER_REGEN_ENABLED'); C:Event('DAMAGE_METER_RESET'); Drain()
assert(#list==3 and calls==8)
C:Reset(); Enum,C_DamageMeter,ForeverSuiteHub,issecretvalue,IsEncounterInProgress=oldEnum,meter,hub,secret,progress

-- TEST: Performance measures selected outer callbacks, keeps nil returns, captures FPS and removes instrumentation during combat
ResetTest(); local FS=ForeverSuite; local P,W,M=FS.Performance,FS.modules.Workbench,FS.modules.Map
local clock,heap,fps,mem,refresh=debugprofilestop,gcinfo,GetFramerate,GetAddOnMemoryUsage,UpdateAddOnMemoryUsage
local oldEvent,oldTick=M.Event,M.Tick
local t,kb,reads=0,30,0
debugprofilestop=function() return t end; gcinfo=function() return kb end
GetFramerate=function() return 90 end
GetAddOnMemoryUsage=function() return 2048 end
UpdateAddOnMemoryUsage=function() reads=reads+1 end
local function tick(self) t=t+3; kb=kb+2; return 3,nil,'end',nil end
local function event(self,fail) if fail then error('fixture') end; return self:Tick() end
M.Event=event; M.Tick=tick
SlashCmdList.FOREVERSUITE('monitor')
local f=W.window
assert(W:Data().view=='Performance' and f:IsShown() and not P.run)
f.actionButtons[1]:Click(); assert(P.samples[1].memory==2 and reads==1)
f.actionButtons[2]:Click(); assert(P.run and M.Tick~=tick and reads==2)
TEST.combat=true
local ok,err=pcall(M.Event,M,true)
assert(not ok and err:find('fixture') and not P.run.busy)
local x,y,z=M:Event(); assert(x==3 and y==nil and z=='end' and select('#',M:Tick())==4)
Drain()
assert(not P.run and M.Event==event and M.Tick==tick and reads==2)
local run=P.lastRun; local stat=run.stats.Map
assert(run.last.memory==nil and run.frames==30 and run.min==90 and run.elapsed>=30)
assert(stat.total==6 and stat.delta==4 and stat.calls==3 and stat.max==3)
TEST.combat=false
W.events.scripts.OnEvent(W.events,'PLAYER_REGEN_ENABLED')
assert(f.actionButtons[2]:GetText()=='Measure 30 seconds')
local found=false
for _,row in ipairs(W.rows) do if row.id=='Map' then found=row.text:find('6.00 ms',1,true) end end
assert(found)
P.lastRun=nil; P.modulesView=false; P.samples={}; f:Hide()
M.Event,M.Tick=oldEvent,oldTick
debugprofilestop,gcinfo,GetFramerate,GetAddOnMemoryUsage,UpdateAddOnMemoryUsage=clock,heap,fps,mem,refresh

-- TEST: Performance works without a module timer, cancels cleanly and preserves externally changed methods
ResetTest(); local FS=ForeverSuite; local P,M=FS.Performance,FS.modules.Map
local clock,fps,old=debugprofilestop,GetFramerate,M.Tick
debugprofilestop=nil; GetFramerate=nil
TEST.combat=true; P:StartRun(); assert(not P.run)
TEST.combat=false; P:StartRun(); assert(not P.run.clock and M.Tick==old)
P:StopRun(); assert(not P.run)
local rows,labels,status=P:Report()
assert(status:find('unavailable') and #rows==2)
debugprofilestop=function() return TEST.now end
P:StartRun(); assert(M.Tick~=old)
local replacement=function() end
M.Tick=replacement
P:StopRun(); Drain()
assert(M.Tick==replacement and not P.run and not P.lastRun.hooks)
P.lastRun=nil; P.modulesView=false
debugprofilestop,GetFramerate,M.Tick=clock,fps,old
