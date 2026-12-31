local B,T=FS.modules.Buffs,FS.Themes
local data=B:Data()
local function same(a,b) return a and b and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local function host()
    local h=CreateFrame("Frame",nil,UIParent)
    local p=CreateFrame("Frame",nil,h)
    h.AuraContainer=p
    p.GetNumChildren=function(self) return #(TEST.childrenByParent[self] or {}) end
    return h
end
local hits,clicks=0,0
local function aura(parent,protect)
    local b=CreateFrame("Button",nil,parent)
    b.IsProtected=function() return protect end
    b:SetSize(36,36); b:SetPoint("TOPLEFT",parent,"TOPLEFT",4,-5)
    b:SetScript("OnEnter",function() hits=hits+1 end)
    b:SetScript("OnClick",function(_,key) if key=="RightButton" then clicks=clicks+1 end end)
    b.Icon=b:CreateTexture(); b.Icon:SetTexture(111111)
    b.Icon:SetTexCoord(.02,.98,.02,.98)
    b.Border=b:CreateTexture(); b.Border:SetAlpha(.7)
    b.Count=b:CreateFontString(); b.Count:SetFont("orig",10,"")
    b.Duration=b:CreateFontString(); b.Duration:SetFont("prev",13,"")
    b.Cooldown=CreateFrame("Cooldown",nil,b); b.Cooldown:SetCooldown(2,20)
    return b
end
BuffFrame=host(); DebuffFrame=host()
local buff=aura(BuffFrame.AuraContainer,true)
local debuff=aura(DebuffFrame.AuraContainer,false)
local foreign=aura(DebuffFrame.AuraContainer,false); foreign.IsForbidden=function() return true end
local classic=CreateFrame("Button","TempEnchant1",UIParent)
TempEnchant1=classic; TempEnchant1Icon=classic:CreateTexture(); TempEnchant1Icon:SetTexture(212121)
local initialCooldown=buff.Cooldown
local function verify()
    local p=T:Palette()
    local s=B.auraSkins[buff]
    assert(s and same(s.rail.color,p.accent))
    assert(s.rim:IsShown() and s.rim.texture:find("Tile-Minimal.png",1,true))
    assert(B.auraSkins[debuff].mark:IsShown() and B.auraSkins[debuff].rail.color[1]==1)
    assert(debuff.Border:GetAlpha()==.7 and buff.Border:GetAlpha()==0)
    assert(same(B.auraSkins[classic].rail.color,p.secondary))
    assert(not B.auraSkins[foreign])
    assert(buff.Count:GetFont()==FS.boldFont and buff.Duration:GetFont()==FS.boldFont)
    assert(buff.Icon.coords[1]==.07 and buff.Icon.texture==111111)
    assert(buff.Cooldown==initialCooldown)
end
B:SettingsChanged(); verify()
local trim=B.auraSkins[buff].rim
buff:GetScript("OnEnter")(buff); buff:Click("RightButton")
assert(hits==1 and clicks==1 and buff.point[4]==4 and buff.point[5]==-5)
local reads=0
C_UnitAuras={GetAuraDataByIndex=function(_,index,filter)
    reads=reads+1
    if index==1 then
        local good=filter=="HELPFUL"
        return {name=good and "Fortitude" or "Poison", applications=good and 1 or 3,icon=good and 111111 or 222222,
                spellId=good and 222 or 333,expirationTime=GetTime()+10}
    end
end}
B:Event("UNIT_AURA","target")
assert(reads==0)
B:Event("UNIT_AURA","player"); Drain()
assert(reads==0)
local previousSpell,previousWeapon=C_Spell,GetInventoryItemTexture
local spellReads=0
C_Spell={GetSpellName=function() return "Arcane Intellect" end,GetSpellTexture=function(id)
    spellReads=spellReads+1
    return ({[9999]=135932,[9998]=135933,[333]=136016})[id]
end}
GetInventoryItemTexture=function(_,slot) return slot==16 and 313131 or 414141 end
data.reminders[9999]=true; B:UpdateReminder()
local r=assert(B.reminder)
assert(r:IsShown() and r.text:GetText()~="" and r:GetHeight()>=54 and r:GetWidth()==260)
assert(same(r.rail.color,T:Palette().secondary))
assert(r.icon.texture==135932 and not r.icon.color)
local before=spellReads
B:UpdateReminder();assert(spellReads==before)
data.reminders[9999]=nil;data.reminders[9998]=true;B:UpdateReminder()
assert(r.icon.texture==135933)
data.reminders[9998]=nil;data.reminders[9999]=true;B:UpdateReminder()
B:ShowWindow()
assert(B.window.cells[1].auraArt.texture==111111 and B.window.cells[2].auraArt.texture==222222)
assert(B.window.cells[3].auraArt.texture==313131 and B.window.cells[4].auraArt.texture==414141)
assert(B.window.cells[5].auraArt.texture==135932 and not B.window.cells[5].auraArt.color)
assert(B.window.cells[2].fsEclipseValue:GetText():find("Debuff"))
assert(B.window.cells[2]:GetText():find("3"))
B.window.search:SetText("Poison"); B:Render()
assert(B.window.cells[1].auraArt.texture==222222 and B.window.visibleRows==1)
local oldDebuff,oldBuff,oldAPI=UnitDebuff,UnitBuff,C_UnitAuras
C_UnitAuras=nil
UnitBuff=function(_,i)
    if i==1 then return "Intellect","Interface\\Icons\\Spell_Holy_MagicalSentry",1,nil,nil,nil,nil,nil,nil,222 end
end
UnitDebuff=function(_,i)
    if i==1 then return "Poison",nil,2,nil,nil,nil,nil,nil,nil,333 end
end
B.window.search:SetText(""); B:Refresh()
assert(B.window.cells[1].auraArt.texture=="Interface\\Icons\\Spell_Holy_MagicalSentry")
assert(B.window.cells[2].auraArt.texture==136016)
UnitDebuff=nil; B:Refresh()
assert(B.window.cells[2].auraArt.texture==313131)
C_UnitAuras,UnitDebuff,UnitBuff=oldAPI,oldDebuff,oldBuff
B.window:Hide()
for _,theme in ipairs({"Legacy",unpack(T.names)}) do
    assert(T:Set(theme))
    B:RefreshHUDTheme(T:Palette()); verify()
    assert(same(r.rail.color,T:Palette().secondary) and B.auraSkins[buff].rim==trim)
    assert(not r.icon.color and r.icon.texture==135932)
end
local spec=FS.Community.catalog[1]
assert(T:Set(spec.base,spec))
B:RefreshHUDTheme(T:Palette()); verify()
TEST.combat=true
local late=aura(DebuffFrame.AuraContainer,false)
local protected=aura(BuffFrame.AuraContainer,true)
reads=0
for i=1,20 do B:Event("UNIT_AURA","player") end
assert(B.auraQueued and B.reminderQueued and reads==0)
Drain()
assert(reads==2 and not B.reminderQueued and r:IsShown())
assert(B.auraSkins[late].mark and not B.auraSkins[protected])
TEST.combat=false
B:Event("PLAYER_REGEN_ENABLED"); Drain(); assert(B.auraSkins[protected])
data.styleAuras=false; B:SettingsChanged()
assert(not trim:IsShown() and buff.Icon.coords[1]==.02 and buff.Border:GetAlpha()==.7)
assert(buff.Count:GetFont()=="orig" and buff.Duration:GetFont()=="prev")
data.styleAuras=true; B:SettingsChanged()
assert(B.auraSkins[buff].rim==trim and trim:IsShown())
local reuse=aura(BuffFrame.AuraContainer,false)
reuse.TempEnchantBorder=reuse:CreateTexture()
reuse.TempEnchantBorder:SetAlpha(.6)
function reuse:UpdateAuraType(kind) self.auraType=kind end
DeadlyDebuffFrame={Debuff=aura(UIParent,false)}
B:RefreshHUDTheme(T:Palette())
local pooled=B.auraSkins[reuse]
assert(pooled and pooled.kind=="HELPFUL" and B.auraSkins[DeadlyDebuffFrame.Debuff].kind=="HARMFUL")
reuse:UpdateAuraType("TempEnchant"); Drain()
assert(B.auraSkins[reuse]==pooled and pooled.kind=="ENCHANT" and reuse.TempEnchantBorder:GetAlpha()==0)
reuse:UpdateAuraType("Buff"); Drain()
assert(pooled.kind=="HELPFUL" and reuse.TempEnchantBorder:GetAlpha()==.6)
local oldSecret=issecretvalue
local restricted={}
issecretvalue=function(v) return v==restricted end
local oldAuras,oldSecrets=C_UnitAuras,C_Secrets
C_UnitAuras={GetAuraDataByIndex=function(_,i)
    if i==1 then return {name="Unknown",spellId=333,icon=restricted} end
end}
before=spellReads
local restrictedRows={}
B:ScanAuras(restrictedRows)
assert(#restrictedRows==2 and spellReads==before)
B:ShowWindow()
assert(B.window.cells[1].auraArt.texture==134400)
B.window:Hide()
C_UnitAuras={GetAuraDataByIndex=function(_,i)
    if i==1 then return {name=restricted,spellId=9999} end
end}
B:UpdateReminder(); assert(not r:IsShown())
C_UnitAuras.GetAuraDataByIndex=function(_,i)
    if i==1 then return {name="Unknown",spellId=restricted} end
end
B:UpdateReminder(); assert(not r:IsShown())
C_UnitAuras=oldAuras
C_Secrets={ShouldAurasBeSecret=function() return true end}
reads=0; B:UpdateReminder(); assert(reads==0 and not r:IsShown())
C_Secrets=oldSecrets; B:UpdateReminder(); assert(r:IsShown())
local hidden=aura(BuffFrame.AuraContainer,false)
hidden.Icon.GetTexCoord=function() return restricted,1,0,1 end
hidden.Count.GetFont=function() return restricted,12,"" end
hidden.Border.GetAlpha=function() return restricted end
hidden.Count.SetFont=function() error("Restricted count should not change") end
hidden.Icon.SetTexCoord=function() error("Restricted crop should not change") end
hidden.Border.SetAlpha=function() error("Restricted edge should not change") end
B:RefreshHUDTheme(T:Palette())
assert(B.auraSkins[hidden].rim:IsShown())
data.enabled=false; B:SettingsChanged()
issecretvalue=oldSecret
C_Spell,GetInventoryItemTexture=previousSpell,previousWeapon
assert(not trim:IsShown() and not r:IsShown() and buff.Cooldown==initialCooldown)
print("PASS: native buff, debuff and enchant skins, protected dispatch, restoration, reminders and overview")
