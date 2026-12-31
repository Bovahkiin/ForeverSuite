-- Run after ResetTest(), FS:ShowConfig() in the local WoW simulator.
local N=FS.modules.Nameplates
local db=FS.db.nameplates
local plate=CreateFrame('Frame',nil,UIParent)
plate.UnitFrame=CreateFrame('Button',nil,plate)
plate.UnitFrame.unit='nameplate1'
TEST.units.nameplate1=TEST.units.target
local old={C_NamePlate,UnitIsUnit,UnitClassification,UnitCastingInfo,UnitIsQuestBoss,issecretvalue}
local kind,selected,boss,reads='normal',false,false,0
C_NamePlate={GetNamePlates=function() return {plate} end,GetNamePlateForUnit=function() return plate end}
UnitIsUnit=function(a,b) return a=='nameplate1' and ((b=='target' and selected) or (b=='boss1' and boss)) end
UnitClassification=function() reads=reads+1; return kind end
UnitCastingInfo=function() return 'Frostbolt',nil,135846,1000,6000,nil,nil,false end
UnitIsQuestBoss=function() return true end
TEST.now=1
local function rgb(c,want)
    assert(c and c[1]==want[1] and c[2]==want[2] and c[3]==want[3],'unexpected tint')
end
-- Migrate only the previous defaults. Restoring gold manually remains possible.
db.eclipseColors=nil; db.borderColor='Gray'; db.targetColor='Gold'; db.castColor='Purple'
N:SettingsChanged()
assert(db.borderColor=='Theme' and db.targetColor=='Theme' and db.castColor=='Theme')
local f=N.custom[plate].canvas
assert(not f.rankArt and not f.targetMark:IsShown() and f.fsQuestOffset==2)
kind='elite'; N:Update(plate,'nameplate1','UNIT_CLASSIFICATION_CHANGED')
assert(f.rankArt.texture:find('Shield.png',1,true) and f.fsQuestOffset==23)
local badge,base=f.rankArt,f.rankBase
kind='rare'; N:Update(plate,'nameplate1'); assert(badge.texture:find('Star.png',1,true))
kind='rareelite'; N:Update(plate,'nameplate1'); assert(badge.texture:find('Sparkles.png',1,true))
kind='worldboss'; selected=true; N:Update(plate,'nameplate1')
assert(f.rankArt==badge and f.rankBase==base and badge.texture:find('Crown.png',1,true))
assert(f.targetMark:IsShown() and f.fsQuestOffset==43 and f.quest:IsShown())
local count=reads
TEST.combat=true
for _=1,30 do N:Update(plate,'nameplate1','UNIT_HEALTH') end
selected=false; N:Update(plate,'nameplate1','PLAYER_TARGET_CHANGED')
assert(f.fsQuestOffset==27 and not f.targetMark:IsShown())
selected=true; N:Update(plate,'nameplate1','PLAYER_TARGET_CHANGED')
assert(reads==count and f.targetMark:IsShown())
TEST.combat=false
for _,key in ipairs({'Legacy',unpack(FS.Themes.names)}) do
    assert(FS.Themes:Set(key))
    local p=FS.Themes:Palette()
    rgb(f.targetMark.color,p.accent); rgb(f.rankArt.color,p.secondary)
    rgb({f:GetBackdropBorderColor()},p.accent)
    rgb(f.cast.barColor,p.accent)
    assert(f.rankArt==badge and f.rankBase==base)
end
local spec=FS.Community.catalog[1]
assert(FS.Themes:Set(spec.base,spec))
rgb(f.targetMark.color,FS.Themes.custom.accent)
rgb(f.rankArt.color,FS.Themes.custom.secondary)
db.height=8; db.castIcon=true; N:SettingsChanged()
assert(f.rankBase.h==14 and f.targetMark.h==14 and f.cast.icon:IsShown())
db.height=18; db.castIcon=false; N:SettingsChanged()
assert(f.rankBase.h==23 and f.targetMark.h==16)
db.targetColor='Pink'; db.castColor='Blue'; db.borderColor='None'; N:SettingsChanged()
rgb(f.targetMark.color,N.colors.Pink); rgb(f.cast.barColor,N.colors.Blue)
db.targetHighlight=false; db.showRank=false; N:SettingsChanged()
assert(not f.targetMark:IsShown() and not badge:IsShown() and f.fsQuestOffset==2 and f.fsFlatSkin.a==0)
db.showRank=true; db.targetHighlight=true; kind='elite'; boss=true
TEST.units.boss1=TEST.units.target
N.events:GetScript('OnEvent')(N.events,'INSTANCE_ENCOUNTER_ENGAGE_UNIT'); Drain()
assert(f.fsRank=='worldboss')
TEST.units.boss1=nil; boss=false
N.events:GetScript('OnEvent')(N.events,'INSTANCE_ENCOUNTER_ENGAGE_UNIT'); Drain()
assert(f.fsRank=='elite')
local secret={}; kind=secret
issecretvalue=function(value) return value==secret end
N:Update(plate,'nameplate1')
assert(not badge:IsShown() and not base:IsShown() and not f.fsRank)
-- Restricted GUIDs must not erase public timing, icons or interrupt state.
local casts,channels,oldCast,oldChannel=0,0,UnitCastingInfo,UnitChannelInfo
db.castIcon=true; db.castTime=true; N:SettingsChanged()
UnitCastingInfo=function()
    casts=casts+1
    return 'Frostbolt',nil,135846,1000,6000,nil,secret,true,123
end
N:Update(plate,'nameplate1','UNIT_SPELLCAST_START')
assert(casts==1 and f.cast.icon:IsShown() and f.cast.fsLocked and f.cast.fsEnd==6000 and f.cast.fsCastID==123)
UnitCastingInfo=function() casts=casts+1 end
UnitChannelInfo=function()
    channels=channels+1
    return 'Beam',nil,secret,secret,secret,nil,secret,secret
end
N:Update(plate,'nameplate1','UNIT_SPELLCAST_CHANNEL_START')
assert(casts==2 and channels==1 and not f.cast.icon:IsShown() and not f.cast.fsLocked)
assert(not f.cast.fsEnd and not f.cast.fsCastID and not f.cast.fsCastStart)
local spells,auras,secrets=C_Spell,C_UnitAuras,C_Secrets
local lookups=0
C_Spell={GetSpellTexture=function(id) lookups=lookups+1; return 900000+id end}
UnitChannelInfo=function() return 'Beam',nil,nil,1000,6000,nil,true,123 end
N:Update(plate,'nameplate1','UNIT_SPELLCAST_CHANNEL_START')
assert(f.cast.icon:IsShown() and f.cast.icon.texture==900123)
local rows={{spellId=118,icon=secret},{spellId=116,sourceUnit='player'},{spellId=secret,icon=135812}}
C_Secrets=nil
C_UnitAuras={GetAuraDataByIndex=function(unit,i) return rows[i] end}
local active,priority,limit=db.debuffs,db.auraPriority,db.auraCount
db.debuffs,db.auraPriority,db.auraCount=true,'Off',3
lookups=0
N:RefreshAuras(f,'nameplate1',db,true)
assert(f.visibleAuras==2 and f.auras[1].icon.texture==900116 and f.auras[2].icon.texture==135812 and lookups==1)
db.auraPriority='Mine > Important > Dispel'
N:RefreshAuras(f,'nameplate1',db,true)
assert(f.visibleAuras==1 and f.auras[1].icon.texture==900116 and f.auras[1].rule=='Mine')
rows={{spellId=0,sourceUnit='player'},{spellId=116,icon=135846,sourceUnit='player'}}
db.auraCount=1
N:RefreshAuras(f,'nameplate1',db,true)
assert(f.visibleAuras==1 and f.auras[1].icon.texture==135846 and lookups==2)
db.auraPriority='Off'
rows={{spellId=118,icon=secret},{spellId=116,icon=135846},{spellId=120,icon=135852}}
local lastRead=0
C_UnitAuras.GetAuraDataByIndex=function(_,i) lastRead=i; return rows[i] end
N:RefreshAuras(f,'nameplate1',db,true)
assert(lastRead==2 and f.visibleAuras==1 and f.auras[1].icon.texture==135846)
N:RefreshAuras(f,'nameplate1',db,false)
assert(f.visibleAuras==0 and not f.auras[1]:IsShown())
db.debuffs,db.auraPriority,db.auraCount=active,priority,limit
C_Spell,C_UnitAuras,C_Secrets=spells,auras,secrets
UnitCastingInfo,UnitChannelInfo=oldCast,oldChannel
issecretvalue=old[6]
-- A pooled plate can temporarily lose its native child and be reclaimed at
-- another opacity. Neither the old artwork nor the old opacity may leak.
local native=plate.UnitFrame
plate.UnitFrame=nil; N:Update(plate,'nameplate1','UNIT_HEALTH')
assert(not f:IsShown() and native:GetAlpha()==1)
plate.UnitFrame=native; native:SetAlpha(.7); N:Update(plate,'nameplate1')
assert(f:IsShown() and native:GetAlpha()==0)
local oldForbidden=native.IsForbidden
native.IsForbidden=function() return true end
N:Update(plate,'nameplate1','UNIT_HEALTH'); assert(not f:IsShown())
native.IsForbidden=oldForbidden
N:Update(plate,'nameplate1'); N:Release(N.custom[plate]); assert(native:GetAlpha()==.7)
native:SetAlpha(1); N:Update(plate,'nameplate1')
do
    local function fire(event) N.events:GetScript('OnEvent')(N.events,event,'nameplate1') end
    local originalHealth,originalMax,oldGUID=UnitHealth,UnitHealthMax,UnitGUID
    local current,maximum=70,100
    UnitHealth=function() return current end
    UnitHealthMax=function() return maximum end
    local bars,ranges,texts=0,0,0
    hooksecurefunc(f.health,'SetValue',function() bars=bars+1 end)
    hooksecurefunc(f.health,'SetMinMaxValues',function() ranges=ranges+1 end)
    hooksecurefunc(f.value,'SetText',function() texts=texts+1 end)
    local threshold=db.executeAt
    db.executeAt=50; N:SettingsChanged()
    bars,ranges,texts=0,0,0
    current=50; TEST.combat=true
    for i=1,20 do fire('UNIT_HEALTH'); fire('UNIT_MAXHEALTH') end
    assert(bars==1 and ranges==0 and texts==1 and f.fsExecute)
    maximum=80; fire('UNIT_MAXHEALTH')
    assert(bars==2 and ranges==1 and texts==2 and not f.fsExecute)
    -- A protected value must reach the native bar every time. Returning to
    -- the previous public value must also restore the text and bar.
    issecretvalue=function(value) return value==secret end
    current=secret; fire('UNIT_HEALTH'); fire('UNIT_HEALTH')
    assert(bars==4 and f.value:GetText()=='' and not f.fsHealth)
    current=50; fire('UNIT_HEALTH')
    assert(bars==5 and f.value:GetText()~='' and f.health:GetValue()==50)
    issecretvalue=old[6]; TEST.combat=false
    db.showHealth=false; N:SettingsChanged(); current=40; fire('UNIT_HEALTH')
    assert(texts==5 and f.fsExecute and not f.value:IsShown())
    db.showHealth=true; db.executeAt=threshold; N:SettingsChanged()
    assert(texts==6 and f.value:IsShown() and f.value:GetText()==N:HealthText(40,80,db))
    UnitHealth,UnitHealthMax=originalHealth,originalMax

    local needed,markers=false,0
    UnitGUID=function() return nil end
    UnitIsQuestBoss=function() markers=markers+1; return needed end
    local initialReads,initialBars=reads,bars
    for i=1,10 do fire('QUEST_LOG_UPDATE') end
    Drain()
    assert(markers==1 and not f.quest:IsShown() and reads==initialReads and bars==initialBars)
    -- No GUID is available, so a reused unit token needs a fresh marker.
    needed=true; fire('NAME_PLATE_UNIT_ADDED')
    assert(markers==2 and f.quest:IsShown())
    needed=false; fire('QUEST_LOG_UPDATE'); N:QueuePlateRefresh(); Drain()
    assert(markers==3 and not f.quest:IsShown() and reads==initialReads+2)
    db.showQuest=false; N:SettingsChanged()
    initialBars=bars; fire('QUEST_LOG_UPDATE'); Drain()
    assert(markers==3 and bars==initialBars)
    UnitGUID=oldGUID; db.showQuest=true; N:SettingsChanged()
    print('PASS: nameplate health deduplication, restricted health recovery, cheap quest markers and token reuse')
end
N:ShowWindow()
local editor=N.editor
assert(editor.preview.fsBadgeRank=='elite')
for i=1,3 do Click(editor.rankPreview) end
assert(editor.preview.fsBadgeRank=='worldboss')
Click(editor.targetPreview)
assert(not editor.preview.targetMark:IsShown() and db.targetHighlight)
N:EditorGroup(4); assert(not editor.rankPreview:IsShown() and not editor.targetPreview:IsShown())
local filter,mine=db.auraType,db.onlyMine
C_Spell={GetSpellTexture=function(id) return 900000+id end}
db.debuffs,db.auraPriority,db.auraType,db.onlyMine=true,'Off','Buffs',false
N:UpdatePreview()
assert(editor.preview.cast.icon.texture==900116 and editor.preview.auras[1].icon.texture==901459)
db.auraType='Debuffs'; N:UpdatePreview()
assert(editor.preview.auras[1].icon.texture==900118)
db.debuffs,db.auraPriority,db.auraType,db.onlyMine=active,priority,filter,mine
C_Spell=spells
N:EditorGroup(2); assert(editor.rankPreview:IsShown() and editor.targetPreview:IsShown())
editor:Hide(); N:Release(N.custom[plate])
assert(not f:IsShown() and plate.UnitFrame:GetAlpha()==1)
TEST.units.nameplate1=nil
C_NamePlate,UnitIsUnit,UnitClassification,UnitCastingInfo,UnitIsQuestBoss,issecretvalue=unpack(old,1,6)
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: reusable rank badges, boss tokens, secret values, theme migration, target states, casts and designer")
