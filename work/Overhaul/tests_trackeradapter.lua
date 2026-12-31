local resolve=FS.Compatibility.featureSwitches
local function check(change,scope,reload,ref,key,off)
    assert(change.scope==scope and change.reload==reload and #change.fields==1)
    local f=change.fields[1]
    assert(f.ref==ref and f.key==key and f.off==off)
end
local function unavailable(fn)
    local change,reason=fn()
    assert(not change and type(reason)=="string" and #reason>0)
end
local tracked={[123]=true}
local profile={trackerEnabled=true,mapIcons=true}
Questie={db={profile=profile,char={TrackedQuests=tracked},GetCurrentProfile=function() return "Raid" end}}
local quest=resolve.tracker.Questie()
check(quest,"profile",true,profile,"trackerEnabled",false)
assert(quest.identity=="Raid" and profile.trackerEnabled and profile.mapIcons and tracked[123])
Questie.db.GetCurrentProfile=nil
unavailable(resolve.tracker.Questie)
Questie.db.keys={profile="Alt"}; Questie.db.profile={trackerEnabled=false}
local alt=resolve.tracker.Questie()
assert(alt.identity=="Alt" and alt.fields[1].ref==Questie.db.profile)
Questie.db.profile.trackerEnabled="bad"
unavailable(resolve.tracker.Questie)
AutoTrackDB={enabled=true,questHUDEnabled=true}
check(resolve.tracker.NQT(),"account",true,AutoTrackDB,"questHUDEnabled",false)
assert(AutoTrackDB.enabled and AutoTrackDB.questHUDEnabled)
AutoTrackDB.questHUDEnabled=nil
unavailable(resolve.tracker.NQT)
print("PASS: Questie profile identity and NQT tracker fields never clear quest tracking data")

local timer={enabled=true}
HunterSuiteDB={profile={shotTimer=timer,alerts={enabled=true}}}
HunterSuite=nil
check(resolve.ranged.HunterSuite(),"account",true,timer,"enabled",false)
local mod={enabled=true,dbKey="shotTimer"}
HunterSuite={isHunter=true,db=HunterSuiteDB.profile,modules={shotTimer=mod},
    SetModuleEnabled=function(_,key,on)
        assert(key=="shotTimer" and timer.enabled==on)
        mod.enabled=on
    end}
local shot=resolve.ranged.HunterSuite()
check(shot,"account",false,timer,"enabled",false)
assert(timer.enabled and mod.enabled)
timer.enabled=false
assert(shot.after(true) and not mod.enabled)
timer.enabled=true
assert(shot.after(false) and mod.enabled and HunterSuiteDB.profile.alerts.enabled)
HunterSuite.modules.shotTimer={}
assert(not shot.after(true))
HunterSuite.db={shotTimer={enabled=true}}
unavailable(resolve.ranged.HunterSuite)
HunterSuiteDB.profile.shotTimer=nil
unavailable(resolve.ranged.HunterSuite)
local bars={xpFill="1",reputation=true,petXp=1}
VitalFrameDB={profiles={Default={bars={enabled=bars}}}}
local mode="xpFill"
FS.WindowManager.ExperienceMode=function() return mode end
local xp=resolve.experience.VitalFrame()
check(xp,"profile",true,bars,"xpFill",0)
mode="reputation"
local rep=resolve.experience.VitalFrame()
check(rep,"profile",true,bars,"reputation",0)
assert(xp.identity~=rep.identity and bars.xpFill=="1" and bars.reputation and bars.petXp==1)
mode="petXp"; unavailable(resolve.experience.VitalFrame)
mode="xpFill"; bars.xpFill="unknown"; unavailable(resolve.experience.VitalFrame)
print("PASS: HunterSuite live timer pause/restore and separate Vital Frame XP and reputation choices")
