-- Regression cases for simultaneous HUD updates in combat and during preview.
do
    local F=FS.modules.LootFeed
    local data=F:Data()
    data.quality="Rare+"; data.prices="None"; data.owned=true
    F:SettingsChanged(); F:Preview()
    local sample=F.entries[#F.entries]
    local detail=sample.detail
    F:Event("BAG_UPDATE_DELAYED")
    assert(sample.detail==detail,"live bag updates changed preview text")
    local function pending(id)
        TEST.data[id]={pending=true,quality=4}
        assert(not F:Receive({kind="item",key="item:"..id,id=id,name="Sample",link="item:"..id,quantity=1}))
    end
    pending(901); pending(902)
    assert(#F.pending==2 and F.previewing)
    TEST.data[902].pending=nil
    F:LoadedItem(902,true)
    assert(not F.previewing and #F.entries==1 and F.entries[1].id==902)
    assert(#F.pending==1 and F.pending[1].id==901)
    TEST.data[901].pending=nil
    F:LoadedItem(901,true)
    assert(#F.pending==0 and #F.entries==2 and #F.history==2)
    F:ShowWindow()
    local runs,oldBuild=0,F.Build
    function F:Build() runs=runs+1; return oldBuild(self) end
    local fire=F.events:GetScript("OnEvent")
    for i=1,100 do fire(F.events,"GET_ITEM_INFO_RECEIVED",80000+i,true) end
    F.events.scripts.OnUpdate(F.events,1)
    assert(runs==0,"unrelated item notifications repainted the history")
    fire(F.events,"GET_ITEM_INFO_RECEIVED",902,true)
    assert(runs==1,"a visible item's details need refreshing")
    pending(903); F:Clear(); assert(#F.pending==0)
    F.Build=oldBuild; F.window:Hide()
    print("PASS: delayed items survive Loot Feed preview and unrelated item notifications skip history")
end
do
    local D=FS.modules.Cooldowns
    local d=D:Data()
    d.strip,d.pins,d.spells,d.seeded=true,{116},{[116]="General"},true
    local reads=0
    local spells,known=C_Spell,IsPlayerSpell
    IsPlayerSpell=function() return true end
    C_Spell={GetSpellCooldown=function(id)
        reads=reads+1
        return {startTime=GetTime(),duration=id==116 and 15 or 0,isEnabled=true,isOnGCD=false}
    end}
    D:SettingsChanged(); Drain(); reads=0
    local fire=D.events:GetScript("OnEvent")
    TEST.combat=true
    for _=1,40 do fire(D.events,"SPELL_UPDATE_COOLDOWN"); fire(D.events,"SPELL_UPDATE_CHARGES") end
    Drain()
    assert(reads==2 and D.stripFrame:IsShown() and D.stripFrame.cells[1].id==116)
    TEST.combat=false
    fire(D.events,"SPELL_UPDATE_CHARGES")
    d.strip=false; D:SettingsChanged(); Drain()
    assert(reads==2 and not D.stripFrame:IsShown() and not D.stripFrame:GetScript("OnUpdate"))
    C_Spell,IsPlayerSpell=spells,known
    print("PASS: 80 spell events share one cooldown refresh and queued work respects deactivation")
end
do
    local N,db=FS.modules.Nameplates,FS.db.nameplates
    db.showCast,db.debuffs,db.showQuest=false,false,false
    N:SettingsChanged()
    local rules=FS.Extensions:Data().npcRules
    rules[123]={debuffs=true}; N:RefreshPlates()
    assert(N.events.events.UNIT_AURA and not N.events.events.QUEST_LOG_UPDATE and not N.events.events.UNIT_SPELLCAST_START)
    rules[123]=nil; N:RefreshPlates()
    assert(not N.events.events.UNIT_AURA)
    local plate=CreateFrame("Frame",nil,UIParent)
    plate.UnitFrame=CreateFrame("Button",nil,plate)
    plate.UnitFrame.unit="nameplate1"
    TEST.units.nameplate1=TEST.units.target
    local oldPlates,oldAuras,oldSecrets=C_NamePlate,C_UnitAuras,C_Secrets
    C_NamePlate={GetNamePlates=function() return {plate} end,GetNamePlateForUnit=function()return plate end}
    local checks=0
    C_Secrets={ShouldAurasBeSecret=function() checks=checks+1; return false end}
    N:SettingsChanged()
    checks=0
    for _=1,200 do N:Update(plate,"nameplate1","UNIT_HEALTH") end
    assert(checks==0,"disabled auras still query the secret restriction on every hit")
    db.debuffs=true; db.auraPriority="Off"
    local icon=135846
    C_UnitAuras={GetAuraDataByIndex=function(_,i) if i==1 then return {spellId=116,icon=icon} end end}
    N:SettingsChanged()
    local bar=N.custom[plate].canvas
    local paints=0
    hooksecurefunc(bar.auras[1].icon,"SetTexture",function() paints=paints+1 end)
    for _=1,200 do N:Update(plate,"nameplate1","UNIT_AURA") end
    assert(paints==0 and bar.visibleAuras==1)
    icon=135812; N:Update(plate,"nameplate1","UNIT_AURA")
    assert(paints==1 and bar.auras[1].icon.texture==icon)
    C_Secrets.ShouldAurasBeSecret=function() return true end
    N:Update(plate,"nameplate1","UNIT_HEALTH")
    assert(bar.visibleAuras==0 and not bar.auras[1]:IsShown())
    C_NamePlate,C_UnitAuras,C_Secrets=oldPlates,oldAuras,oldSecrets
    TEST.units.nameplate1=nil
    print("PASS: NPC rule subscriptions, hidden aura checks, stable and changing icons and restricted auras")
end
do
    local U=FS.modules.UnitFrames
    local db=FS.db.unitFrames
    db.showParty=true; db.showRaid=true; db.autoRaidSize=false; db.dispelMarkers=true
    local raid,inRaid,known=true,IsInRaid,IsPlayerSpell
    IsInRaid=function() return raid end
    TEST.units.party1=TEST.units.target
    TEST.units.raid1=TEST.units.target
    local fire=U.events.scripts.OnEvent
    U:SettingsChanged(); fire(U.events,"GROUP_ROSTER_UPDATE")
    local partyCount,raidCount,old=0,0,U.RefreshUnit
    function U:RefreshUnit(unit,...)
        if unit=="party1" then partyCount=partyCount+1 elseif unit=="raid1" then raidCount=raidCount+1 end
        return old(self,unit,...)
    end
    TEST.combat=true
    for _=1,100 do fire(U.events,"UNIT_HEALTH","party1"); fire(U.events,"UNIT_HEALTH","raid1") end
    assert(partyCount==0 and raidCount==100 and U.frames.party1.watched and not U.frames.party1.unitReady)
    raid=false; fire(U.events,"GROUP_ROSTER_UPDATE")
    assert(U.frames.party1.unitReady and not U.frames.raid1.unitReady)
    partyCount,raidCount=0,0
    fire(U.events,"UNIT_POWER_UPDATE","party1"); fire(U.events,"UNIT_POWER_UPDATE","raid1")
    assert(partyCount==1 and raidCount==0)
    TEST.combat=false; U.RefreshUnit=old
    local dispels=U.dispelEvents
    IsPlayerSpell=function(id) return id==527 end
    dispels.RegisterUnitEvent=function() return false end
    dispels.scripts.OnEvent(dispels,"GROUP_ROSTER_UPDATE")
    assert(dispels.events.UNIT_AURA,"client declined filtered event but fallback did not run")
    raid=true; dispels.scripts.OnEvent(dispels,"GROUP_ROSTER_UPDATE")
    assert(not dispels.events.UNIT_AURA)
    IsInRaid,IsPlayerSpell=inRaid,known
    print("PASS: subgroup aliases sleep while hidden and party dispel markers recover from declined unit events")
end
do
    local B=FS.modules.Buffs
    local old,queries=C_UnitAuras,0
    C_UnitAuras={GetAuraDataByIndex=function() queries=queries+1 end}
    B:Data().reminders[9999]=true; B:SettingsChanged(); Drain(); queries=0
    for _=1,20 do B:Event("UNIT_AURA","player") end
    Drain()
    assert(queries==1 and B.reminder:IsShown())
    B:Event("UNIT_AURA","player")
    B:Data().enabled=false; B:SettingsChanged(); Drain()
    assert(queries==1 and not B.reminder:IsShown())
    C_UnitAuras=old
    print("PASS: one pre-pull aura check per burst and no stale reminder after disabling")
end
do
    local A=FS.modules.ActionBars
    local native=CreateFrame("Button","CharacterMicroButton",UIParent)
    native:SetSize(25,40)
    FS.db.extras.nativeWindows=false
    FS:SetModuleEnabled("Character",false)
    FS.db.actionBars.menu=true
    A:SettingsChanged(); Drain()
    local state=assert(A.menuButtons[native])
    assert(state.slot~=nil)
    FS:SetModuleEnabled("Character",true); A:ApplyMenu(); Drain()
    assert(state.slot==nil and not A.pending)
    TEST.combat=true
    native:SetWidth(28); Drain()
    assert(not A.pending and not A.menuWorkPending)
    TEST.combat=false
    print("PASS: released micro buttons cannot trigger post-combat action bar rebuilds")
end
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
