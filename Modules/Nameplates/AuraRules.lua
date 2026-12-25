local _,FS=...
local N,T,H=FS.modules.Nameplates,FS.Tools,FS.HUD
local defaults=N.designDefaults
defaults.auraPriority="Off"; defaults.auraStrict=false
FS.defaults.nameplates.auraPriority="Off"; FS.defaults.nameplates.auraStrict=false
local orders={"Off","Important > Mine > Dispel","Important > Dispel > Mine","Mine > Important > Dispel",
    "Mine > Dispel > Important","Dispel > Mine > Important","Dispel > Important > Mine"}
local ranks={}
for i=2,#orders do
    local rank,n={},0
    for key in orders[i]:gmatch("%a+") do n=n+1; rank[key]=n end
    ranks[orders[i]]=rank
end
N.designGroups[4]={name=FS:Tr("NP_AURAS"),options={
    {key="debuffs",label=FS:Tr("NP_ENABLE")},{key="auraType",label=FS:Tr("NP_TYPE"),values={"Buffs","Debuffs"}},
    {key="auraPriority",label=FS:Tr("NP_ORDER"),values=orders,help=FS:Tr("NP_ORDER_HELP")},
    {key="auraStrict",label=FS:Tr("NP_STRICT"),help=FS:Tr("NP_ORDER_HELP")},
    {key="auraCount",label=FS:Tr("NP_LIMIT"),min=1,max=8,step=1},
    {key="onlyMine",label=FS:Tr("NP_MINE")},
}}
function N:ReadAura(read,unit,i,filter)
    if C_Secrets and C_Secrets.ShouldUnitAuraIndexBeSecret and
        T:Call(C_Secrets.ShouldUnitAuraIndexBeSecret,unit,i,filter)~=false then return false end
    return T:Call(read,unit,i,filter)
end

-- Rank a single effect once, even when it satisfies several rules.
local function priority(order,important,mine,dispel)
    local n,reason=4,"Other"
    if important then n,reason=order.Important,"Important" end
    if mine and order.Mine<n then n,reason=order.Mine,"Mine" end
    if dispel and order.Dispel<n then n,reason=order.Dispel,"Dispel" end
    return n,reason
end
-- Reuse the eight ranking slots across plates. Release aura references
-- immediately after painting, including when a plate is recycled.
local scratch,pool={},{}
function N:ReleaseAuraRanks()
    for i=#scratch,1,-1 do
        local item=scratch[i]
        item.aura=nil; pool[i]=item; scratch[i]=nil
    end
end
local function insert(list,rank,reason,aura,limit)
    local pos=#list+1
    while pos>1 and list[pos-1].rank>rank do pos=pos-1 end
    if pos>limit then return end
    local item
    if #list==limit then item=table.remove(list)
    elseif list==scratch then item=pool[#list+1]; pool[#list+1]=nil end
    item=item or {}
    item.rank,item.reason,item.aura=rank,reason,aura
    table.insert(list,pos,item)
end
function N:PrioritizeAuras(read,unit,filter,db)
    local order=ranks[db.auraPriority]
    if not order then return end
    self:ReleaseAuraRanks()
    local list=scratch
    local important=FS.db.extras.importantSpells
    local friendly=db.auraType=="Debuffs" and T:Call(UnitCanAssist,"player",unit)==true
    for i=1,40 do
        local a=self:ReadAura(read,unit,i,filter)
        if a==nil then break end
        local id=type(a)=="table" and a.spellId
        if T:Number(id) and H:Safe(a.icon) and a.icon then
            local source=T:Text(a.sourceUnit)
            local mine=db.onlyMine or source=="player" or source=="pet" or
                (H:Safe(a.isFromPlayerOrPlayerPet) and a.isFromPlayerOrPlayerPet==true)
            local dispel=(friendly and FS.modules.UnitFrames:KnowsDispel(T:Text(a.dispelName))) or
                (db.auraType=="Buffs" and H:Safe(a.isStealable) and a.isStealable==true)
            local rank,reason=priority(order,important[id],mine,dispel)
            if rank<4 or not db.auraStrict then
                insert(list,rank,reason,a,db.auraCount)
                if #list==db.auraCount and list[#list].rank==1 then break end
            end
        end
    end
    return list
end
local examples={
    {false,false,false,135991},{true,true,false,135846},{false,true,false,136208},{false,false,true,136066},
}
function N:AuraPreview(editor,db)
    local order=ranks[db.auraPriority]
    if not editor.ruleHelp then editor.ruleHelp=H:Label(editor,FS:Tr("NP_ACCESS"),16,-528,920) end
    editor.ruleHelp:SetShown(self.editorGroup==4)
    local list,labels={},{}
    if db.debuffs then
        for _,ex in ipairs(examples) do
            local rank,reason=4,"Other"
            if order then rank,reason=priority(order,ex[1],ex[2],ex[3]) end
            if (not db.onlyMine or ex[2]) and (not order or not db.auraStrict or rank<4) then
                insert(list,rank,reason,ex,db.auraCount)
            end
        end
    end
    for i,cell in ipairs(editor.preview.auras) do
        local item=list[i]
        cell:SetShown(item~=nil)
        if item then
            cell.icon:SetTexture(item.aura[4]); labels[i]=item.reason
            cell.cooldown:SetShown(db.auraCountdown)
            if db.auraCountdown then cell.cooldown:SetCooldown(GetTime(),20) end
        end
    end
    if not editor.ruleSample then editor.ruleSample=H:Label(editor.stage,"",226,-229,460) end
    editor.ruleSample:SetShown(self.editorGroup==4 and order~=nil)
    editor.ruleSample:SetText(#labels>0 and FS:Tr("NP_SAMPLE",table.concat(labels," / ")) or FS:Tr("NP_NO_MATCH"))
end
