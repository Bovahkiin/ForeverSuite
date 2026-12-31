-- No real guild or currency is used. Each test runs in a fresh simulator.
local G,K=FS.GuildBank,FS.modules.Bank
MerchantFrame:Hide()
GuildBankFrame=CreateFrame("Frame","GuildBankFrame",UIParent)
GuildBankFrame:SetAlpha(.93); GuildBankFrame:EnableMouse(true)
local leader,editor,account=true,true,"Eclipse"
local balance,cost=1000,2000
local active,bought,edits=1,0,0
local tabs={}
MAX_GUILDBANK_TABS=8; MAX_BUY_GUILDBANK_TABS=6
function GetGuildInfo() return account end
function IsGuildLeader() return leader end
function GetGuildBankMoney() return balance end
function GetGuildBankTabCost() return cost end
function GetNumGuildBankTabs() return #tabs end
function GetCurrentGuildBankTab() return active end
function SetCurrentGuildBankTab(tab) active=tab end
function GetGuildBankTabInfo(i)
    local data=tabs[i]
    if data then return data[1],data[2],not data.locked,true,-1,-1 end
end
function CanEditGuildTabInfo() return true end
function CanEditGuildBankTabInfo() return editor end
function GetGuildBankItemInfo() end
function GetGuildBankItemLink() end
function QueryGuildBankTab() end
function PickupGuildBankItem() error("unexpected pickup") end
function AutoStoreGuildBankItem() error("unexpected withdrawal") end
function BuyGuildBankTab(...)
    assert(select("#",...)==0 and leader and balance>=cost)
    bought=bought+1
end
function SetGuildBankTabInfo(tab,name,icon)
    assert(editor and tab==active and type(icon)=="number")
    edits=edits+1
    tabs[tab]={name,icon}
end
function GetFileIDFromPath(path)
    if path=="Interface\\Icons\\Mark" then return 12345 end
end
local function changed() K:Event("GUILDBANK_UPDATE_TABS") end
local function money() K:Event("GUILDBANK_UPDATE_MONEY") end
K:Event("GUILDBANKFRAME_OPENED")
local f=G.window
assert(G:Ready() and not f.original and not G.back and GuildBankFrame:GetAlpha()==0)
assert(not G.tab and f.buyTab:IsShown() and not f.editTab:IsShown())
f.buyTab:Click()
local d=G.tabDialog
assert(d.action=="buy" and not d.confirm:IsEnabled() and not G.tabIcons)
assert(d.amounts[1]:GetText()=="0g 10s 0c" and d.amounts[2]:GetText()=="0g 20s 0c")
d.confirm:Click(); assert(bought==0)
balance=3000; money()
assert(not d.action and not d.shade:IsShown())
f.buyTab:Click(); assert(d.confirm:IsEnabled() and d.amounts[3]:GetText()=="0g 10s 0c")
d.buy.cancel:Click(); assert(not d.action and bought==0)
f.buyTab:Click(); cost=1800; d.confirm:Click(); assert(not d.action and bought==0)
f.buyTab:Click(); leader=false; d.confirm:Click(); assert(not d.action and bought==0)
changed(); assert(not f.buyTab:IsShown())
leader=true; changed()
f.buyTab:Click(); balance=1800; d.confirm:Click(); assert(not d.action and bought==0)
f.buyTab:Click(); account="Another guild"; d.confirm:Click(); assert(not d.action and bought==0)
account="Eclipse"; f.buyTab:Click()
assert(d.amounts[3]:GetText()=="0g 0s 0c")
d.confirm:Click(); d.confirm:Click(); f.buyTab:Click(); Drain()
assert(bought==1 and G.awaitingPurchase and not f.buyTab:IsEnabled() and not d.action)
-- The first tab is usable only after the server increases the count.
tabs[1]={"Food","Interface\\Icons\\Mark"}; balance=0; changed()
assert(not G.awaitingPurchase and G.tab==1 and f.tabs[1]:IsShown() and f.editTab:IsShown())
assert(not f.original and GuildBankFrame:GetAlpha()==0 and not GuildBankFrame:IsMouseEnabled())
f.editTab:Click()
assert(d.action=="edit" and not d.save:IsEnabled() and d.icon==12345 and d.name:GetText()=="Food")
local function typeName(text)
    d.name:SetText(text); d.name:GetScript("OnTextChanged")(d.name,true)
end
typeName("    "); assert(not d.save:IsEnabled())
typeName("12345678901234567"); assert(not d.save:IsEnabled())
typeName("|cffff0000Invalid"); assert(not d.save:IsEnabled())
typeName('  "Supplies"  '); assert(d.save:IsEnabled())
d.save:Click(); d.save:Click(); Drain()
assert(edits==1 and tabs[1][1]=="Supplies" and tabs[1][2]==12345)
assert(not G.tabIcons.icons and not d.action and f.tabs[1].emblem:GetTexture()==12345)
tabs[2]={"Gems",67890}; changed()
f.tabs[2]:Click("RightButton")
assert(G.tab==2 and d.action=="edit")
local function pick()
    local cell=G.tabIcons.cells[2]
    local id=cell.iconID
    cell:Click()
    assert(id and d.icon==id and d.preview:GetTexture()==id and d.save:IsEnabled())
    return id
end
local icon=pick(); d.save:Click(); Drain()
assert(edits==2 and tabs[2][1]=="Gems" and tabs[2][2]==icon and f.tabs[2].emblem:GetTexture()==icon)
f.editTab:Click(); typeName("Runes"); icon=pick(); d.save:Click(); Drain()
assert(edits==3 and tabs[2][1]=="Runes" and tabs[2][2]==icon)
f.editTab:Click(); typeName("Draft"); tabs[2][1]="Guild edit"; d.save:Click()
assert(edits==3 and not d.action and tabs[2][1]=="Guild edit")
changed(); f.editTab:Click(); typeName("Draft"); active=1; d.save:Click()
assert(edits==3 and not d.action)
changed(); f.editTab:Click(); typeName("Draft"); editor=false; changed()
assert(not d.action and not f.editTab:IsShown() and not G.tabIcons.icons)
f.tabs[1]:Click("RightButton"); assert(not d.action and edits==3)
editor=true; leader=false; changed()
assert(f.editTab:IsShown() and not f.buyTab:IsShown())
f.editTab:Click(); typeName("Draft"); TEST.combat=true; K:Event("PLAYER_REGEN_DISABLED")
assert(not d.action and not G.tabIcons.icons and edits==3)
TEST.combat=false; K:Event("PLAYER_REGEN_ENABLED")
leader=true; balance=90000; changed()
local previousSecret=issecretvalue
issecretvalue=function(value) return value==balance end
money(); assert(not f.buyTab:IsShown())
issecretvalue=previousSecret
cost=nil; changed(); assert(not f.buyTab:IsShown())
cost=2500; changed(); assert(f.buyTab:IsShown())
local oldSet=SetGuildBankTabInfo
SetGuildBankTabInfo=function() error("declined") end
f.editTab:Click(); typeName("Attempt"); d.save:Click()
assert(d.action=="edit" and edits==3)
d.edit.cancel:Click(); assert(not G.tabIcons.icons)
SetGuildBankTabInfo=oldSet
local oldBuy=BuyGuildBankTab
BuyGuildBankTab=function() return false end
f.buyTab:Click(); d.confirm:Click(); Drain()
assert(not G.awaitingPurchase and f.buyTab:IsEnabled() and bought==1)
BuyGuildBankTab=oldBuy
f.buyTab:Click(); tabs[3]={"New",456}; changed()
assert(not d.action and bought==1)
for i=4,6 do tabs[i]={"Tab "..i,100+i} end
changed(); assert(not f.buyTab:IsShown() and f.editTab:IsShown())
tabs[7]={"Extra",100}; tabs[8]={"Last",101}
changed(); assert(#f.tabs==8 and not f.buyTab:IsShown())
f.tabs[8]:Click("RightButton"); typeName("Never saved")
K:Event("GUILDBANKFRAME_CLOSED"); d.save:Click(); Drain()
assert(edits==3 and bought==1 and not G.tabIcons.icons and not d.action)
assert(GuildBankFrame:GetAlpha()==.93 and GuildBankFrame:IsMouseEnabled())
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: guild tab purchase, duplicate protection, roles, first tab, renaming, icons, concurrent edits, combat and purchase limit")
