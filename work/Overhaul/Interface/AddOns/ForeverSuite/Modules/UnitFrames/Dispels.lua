local _,FS=...
local U,H,T=FS.modules.UnitFrames,FS.HUD,FS.Tools
FS.defaults.unitFrames.dispelMarkers=false

-- Friendly dispels only. Spell ownership is checked again after training.
local spells={
    Magic={527,988,4987}, Curse={475,2782},
    Disease={528,552,2870,1152,4987}, Poison={526,8946,2893,1152,4987},
}
local marks={Magic={"M",.4,.8,1},Curse={"C",.9,.55,1},Disease={"D",1,.69,.32},Poison={"P",.42,1,.43}}
local known={}
local party={"party1","party2","party3","party4"}
local events=CreateFrame("Frame")
U.dispelEvents=events

local function dispellable(unit)
    if not T:Call(UnitExists,unit) or T:Call(UnitIsConnected,unit)==false or T:Call(UnitIsDeadOrGhost,unit) then return end
    local get=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for i=1,40 do
        local kind
        if get then
            local aura=T:Call(get,unit,i,"HARMFUL")
            if type(aura)~="table" then break end
            kind=T:Text(aura.dispelName)
        else
            local name,_,_,debuff=T:Call(UnitDebuff,unit,i)
            if not name then break end
            kind=T:Text(debuff)
        end
        if U:KnowsDispel(kind) then return marks[kind] end
    end
end
local function refresh(unit)
    local f=U.frames[unit]
    local label=f and f.dispelMarker
    if not label then return end
    local mark=events.watching and dispellable(unit)
    if mark then
        label:SetText(mark[1]); label:SetTextColor(mark[2],mark[3],mark[4],1); label:Show()
    else label:Hide() end
end
function U:KnowsDispel(kind)
    if not spells[kind] then return false end
    if known[kind]==nil then
        known[kind]=false
        for _,id in ipairs(spells[kind]) do
            if T:Call(IsPlayerSpell,id) or T:Call(IsSpellKnown,id) or T:Call(C_SpellBook and C_SpellBook.IsSpellKnown,id) then
                known[kind]=true; break
            end
        end
    end
    return known[kind]
end
function U:InvalidateDispels()
    for kind in pairs(known) do known[kind]=nil end
end
local function sync()
    local watch=events.enabled and not T:Call(IsInRaid)
    if watch then
        U:InvalidateDispels()
        local any=false
        for kind in pairs(spells) do if U:KnowsDispel(kind) then any=true end end
        watch=any
    end
    if events.watching~=watch then
        events.watching=watch
        for _,event in ipairs({"UNIT_AURA","UNIT_CONNECTION","UNIT_FLAGS"}) do
            if watch then
                local ok,result
                if events.RegisterUnitEvent then ok,result=pcall(events.RegisterUnitEvent,events,event,unpack(party)) end
                if not ok or result==false then
                    FS:RegisterClientEvent(events,event)
                end
            else events:UnregisterEvent(event) end
        end
    end
    for _,unit in ipairs(party) do refresh(unit) end
end
events:SetScript("OnEvent",function(_,event,unit)
    if not events.enabled then return end
    if event=="UNIT_AURA" or event=="UNIT_CONNECTION" or event=="UNIT_FLAGS" then
        if H:Safe(unit) and events.watching then refresh(unit) end
    else sync() end
end)
function U:SyncDispels()
    local db=FS.db.unitFrames
    local enabled=self.active and db.showParty and db.dispelMarkers==true
    if not enabled and not events.enabled then return end
    if enabled and not events.enabled then
        for _,unit in ipairs(party) do
            local f=self.frames[unit]
            if not f.dispelMarker then
                local label=H:Label(f.health,"",0,0,18)
                label:SetHeight(f.health:GetHeight())
                label:SetJustifyH("CENTER"); FS:ApplyFont(label,12,"OUTLINE")
                f.dispelMarker=label
            end
        end
    end
    if enabled~=events.enabled then
        events.enabled=enabled
        for _,event in ipairs({"GROUP_ROSTER_UPDATE","SPELLS_CHANGED","PLAYER_ENTERING_WORLD"}) do
            if enabled then FS:RegisterClientEvent(events,event) else events:UnregisterEvent(event) end
        end
    end
    sync()
end
