local K,B,G=FS.modules.Bank,FS.modules.Bags,FS.GuildBank
MerchantFrame:Hide()
local native=CreateFrame("Frame","GuildBankFrame",UIParent)
GuildBankFrame=native
native:SetAlpha(.87); native:EnableMouse(true)
local child=CreateFrame("Button",nil,native); child:EnableMouse(true)
TEST.bagSizes={[0]=16}; TEST.bags={[0]={}}
TEST.data[101]={quality=3,name="Sword",price=30,classID=2,maxStack=1}
TEST.data[102]={quality=1,name="Ore",price=10,classID=7,maxStack=20}
local sword=AddItem(1,101,1); local ore=AddItem(2,102,7)
TEST.bags[0][1]=nil
local contents={{[2]=sword},{},{}}
local rights={{true,true,5,4},{false,false,0,0},{true,false,-1,-1}}
local tab,reads,closed,requests,deposits,taken=1,0,0,0,0,0
function GetNumGuildBankTabs() return #rights end
function GetCurrentGuildBankTab() return tab end
function SetCurrentGuildBankTab(n) assert(rights[n][1]); tab=n end
function QueryGuildBankTab(n) assert(n==tab); requests=requests+1 end
function GetGuildBankTabInfo(n) return "Vault "..n,134400,unpack(rights[n]) end
function GetGuildBankItemInfo(n,slot)
    reads=reads+1; assert(n==tab and rights[n][1])
    local r=contents[n][slot]
    if r then return r.iconFileID or 123,r.stackCount,r.isLocked,false,r.quality end
end
function GetGuildBankItemLink(n,slot) return contents[n][slot].hyperlink end
function AutoStoreGuildBankItem(n,slot)
    assert(n==tab and rights[n][1] and contents[n][slot])
    taken=taken+1; TEST.bags[0][2]=contents[n][slot]; contents[n][slot]=nil
end
function PickupGuildBankItem(n,slot)
    assert(n==tab and rights[n][2] and TEST.cursor)
    deposits=deposits+1
    contents[n][slot],TEST.cursor=TEST.cursor,contents[n][slot]
end
function CloseGuildBankFrame() closed=closed+1 end
function GetGuildBankMoney() return 50000 end
function GetGuildBankWithdrawMoney() return 0 end
function GetGuildBankText(n) return "Note "..n end
function QueryGuildBankText(n) assert(n==tab) end
function GetNumGuildBankTransactions() return 0 end
function QueryGuildBankLog() end
local used=0
C_Container.UseContainerItem=function() used=used+1 end
K:Event("GUILDBANKFRAME_OPENED")
local f=G.window
assert(f and f:IsShown() and G:Ready() and B:CustomBankHost()==G and B.window:IsShown())
assert(native:GetAlpha()==0 and not child:IsMouseEnabled() and not native:IsMouseEnabled())
assert(requests==1 and G.tab==1 and #f.tabs==3 and #f.grid==98)
assert(f.storageHeader.counter:GetText()=="1 / 98" and f.access:GetText():find("4 stacks left"))
assert(f.grid[2].row.id==101 and f.grid[1].row.empty and not f.tabs[2]:IsEnabled())
local function search(text)
    f.search:SetText(text); f.search:GetScript("OnTextChanged")(f.search)
end
local before=reads
search("#101"); assert(G.visible==1 and not f.grid[1].row and f.grid[2].row.id==101)
search("xyz"); assert(G.visible==0 and not f.grid[2].row)
search("gear"); assert(G.visible==1 and reads==before)
search("")
G:Select(2,"items"); assert(G.tab==1 and tab==1)
f.tabs[3]:Click(); assert(G.tab==3 and tab==3 and requests==2 and f.grid[2].row.empty)
assert(not G:CanDeposit() and not B.window.depositMaterials:IsShown())
local bag=B.window.cells[1]
assert(bag.row.id==102)
bag:Click("RightButton")
assert(used==0 and deposits==0 and not TEST.cursor and TEST.bags[0][2]==ore)
f.tabs[1]:Click()
assert(G.tab==1 and tab==1 and G:CanDeposit() and B.window.depositMaterials:IsShown())
bag:Click("RightButton"); Drain()
assert(deposits==1 and used==0 and not TEST.cursor and not TEST.bags[0][2] and f.grid[1].row.id==102)
rights[1][4]=0
f.grid[1]:Click("RightButton"); assert(taken==0)
rights[1][4]=3
f.grid[1]:Click("RightButton"); Drain(); assert(taken==1 and TEST.bags[0][2]==ore)
local moved=B:DepositMaterials(); Drain()
assert(moved==1 and used==0 and deposits==2 and f.grid[1].row.id==102)
f.modes.log:Click(); assert(G.mode=="log" and f.ledger:IsShown() and not f.grid[1].row and not G:CanDeposit())
K:Event("GUILDBANKLOG_UPDATE")
f.modes.money:Click(); assert(G.mode=="money" and f.ledger.mode=="money")
f.modes.info:Click(); K:Event("GUILDBANK_UPDATE_TEXT",1)
assert(G.mode=="info" and f.ledger.note.edit:GetText()=="Note 1")
rights[1][1]=false; K:Event("GUILD_ROSTER_UPDATE")
assert(tab==3 and G.tab==3 and f.ledger.note.edit:GetText()=="Note 3")
rights[3][1]=false; K:Event("GUILDBANK_UPDATE_TABS")
assert(not G.tab and not f.ledger:IsShown() and f.none:IsShown() and not f.grid[1].row)
rights[1]={true,true,5,0}; K:Event("GUILDBANK_UPDATE_TABS")
assert(tab==1 and G:CanDeposit() and f.access:GetText():find("Deposit only"))
rights[1]={true,true,5,3}
before=reads
for i=1,10 do K:Event("GUILDBANK_ITEM_LOCK_CHANGED") end
assert(reads==before); Drain(); assert(reads==before+98)
for _,size in ipairs({{1920,1080},{1280,720},{960,540},{800,600}}) do
    UIParent:SetSize(unpack(size)); K:Event("DISPLAY_SIZE_CHANGED")
    assert((f:GetWidth()+B.window:GetWidth()+12)*f:GetScale()<=size[1]-31)
    assert(math.max(f:GetHeight(),B.window:GetHeight())*f:GetScale()<=size[2]-31)
end
assert(not f.original and not G.back and not f.buyTab:IsShown() and not f.editTab:IsShown())
K:Data().customGuildWindow=false; K:SettingsChanged()
assert(not f:IsShown() and native:GetAlpha()==.87 and child:IsMouseEnabled())
K:Data().customGuildWindow=true; K:SettingsChanged()
assert(G:Ready() and native:GetAlpha()==0)
K:Event("BANKFRAME_CLOSED"); assert(G:Ready() and B.window:IsShown())
G:QueueRefresh(true)
TEST.combat=true; K:Event("PLAYER_REGEN_DISABLED")
assert(not G:Ready() and not G:CanDeposit())
K:Event("GUILDBANKFRAME_CLOSED"); Drain()
TEST.combat=false; K:Event("PLAYER_REGEN_ENABLED")
assert(not K.guildOpen and not B.window:IsShown() and not f:IsShown() and child:IsMouseEnabled() and native:GetAlpha()==.87)
assert(not G.tab and not f.grid[1].row and not G.queued)
native:Hide()
K:Event("GUILDBANKFRAME_OPENED"); assert(not G:Ready())
native:Show(); Drain(); assert(G:Ready())
f:Hide()
assert(closed==1 and not K.guildOpen and not B.window:IsShown() and native:GetAlpha()==.87)
K:Event("GUILDBANKFRAME_CLOSED"); assert(closed==1)
local saved=GetGuildBankItemInfo
GetGuildBankItemInfo=nil; K:Event("GUILDBANKFRAME_OPENED"); Drain()
assert(not f:IsShown() and native:GetAlpha()==.87)
GetGuildBankItemInfo=saved; K:Event("GUILDBANK_UPDATE_TABS"); assert(G:Ready())
K:Event("GUILDBANKFRAME_CLOSED")
Enum=Enum or {}; Enum.PlayerInteractionType={GuildBanker=10}
assert(G:WatchNative() and G:WatchNative())
K:Event("PLAYER_INTERACTION_MANAGER_FRAME_SHOW",1); assert(not K.guildOpen)
K:Event("PLAYER_INTERACTION_MANAGER_FRAME_SHOW",10)
local session=G.session
K:Event("GUILDBANKFRAME_OPENED"); Drain()
assert(G:Ready() and session==G.session and native:GetAlpha()==0)
FS:CloseOtherWindows(B.window)
assert(G:Ready() and B.window:IsShown())
K:Event("PLAYER_INTERACTION_MANAGER_FRAME_HIDE",10)
assert(not G:Ready() and not f:IsShown() and child:IsMouseEnabled() and native:GetAlpha()==.87)
native:Hide(); native:Show(); Drain()
assert(G:Ready() and child:IsMouseEnabled()==false)
native:Hide(); assert(not f:IsShown() and not K.guildOpen and child:IsMouseEnabled())
native:Show(); Drain(); assert(G:Ready())
FS:SetModuleEnabled("Bank",false); K:SettingsChanged()
assert(not f:IsShown() and child:IsMouseEnabled() and native:GetAlpha()==.87)
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: guild bank integration, 98 fixed slots, filters, permissions, transfers, logs, 4 screens, combat and native fallback")
