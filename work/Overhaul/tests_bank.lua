local B,K=FS.modules.Bags,FS.modules.Bank
MerchantFrame:Hide()
BankFrame=CreateFrame("Frame","BankFrame",UIParent); BankFrame:SetAlpha(.87); BankFrame:EnableMouse(true)
local child=CreateFrame("Button",nil,BankFrame);child:EnableMouse(true)
Enum={BankType={Character=0,Account=1},BagIndex={CharacterBankTab_1=6,CharacterBankTab_2=7,AccountBankTab_1=15}}
C_Bank={FetchPurchasedBankTabData=function(t) if t==0 then return {{ID=1,name="Vault"},{ID=2,name="Crafts"}} end return {{ID=1,name="Shared"}} end}
TEST.bagSizes={[0]=16,[6]=90,[7]=16,[15]=10}
TEST.bags={[0]={},[6]={},[7]={},[15]={}}
TEST.data[101]={quality=3,name="Sword",price=30,classID=2,maxStack=1}
TEST.data[102]={quality=1,name="Ore",price=10,classID=7,maxStack=20}
local sword=AddItem(1,101,1); local ore=AddItem(2,102,7)
TEST.bags[6][1]=sword;TEST.bags[0][1]=nil
K:Event("BANKFRAME_OPENED")
local f=K.window

assert(f:IsShown() and K:IsCustomOpen() and B.window:IsShown() and BankFrame:GetAlpha()==0)
assert(not child:IsMouseEnabled() and not BankFrame:IsMouseEnabled())
assert(f.storageHeader.counter:GetText()=="1 / 106" and #f.tabs==3 and K.pages==2)
assert(f.fsContextLauncher and f.fsContextLauncher:IsShown())
local cell=f.grid[1];assert(cell.row.id==101)
f.next:Click();assert(K.page==2 and f.grid[1]==cell and cell.row.empty)
f.previous:Click();f.empty:Click();assert(K.visible==1 and cell.row.id==101);f.empty:Click()
local function query(q) f.search:SetText(q);f.search:GetScript("OnTextChanged")(f.search) end
query("gear"); assert(K.visible==1 and cell.row.id==101)
query("Swo"); assert(K.visible==1 and cell.row.id==101)
query("No such item");assert(f.noItems:IsShown() and not cell:IsShown())
query(""); f.sort:Click();f.storageMenu.rows[2]:Click()
assert(K.order=="Bag order" and f.grid[1].row.id==101)
f.tabs[3]:Click();assert(K.activeBag==7 and K.visible==16)
assert(B.window.cells[1].row.id==102)
B.window.cells[1]:Click("RightButton");Drain()
assert(TEST.bags[7][1]==ore and not TEST.bags[0][2] and cell.row.id==102)
assert(not B.window.cells[1].row or B.window.cells[1].row.id~=102)
cell:Click("RightButton");Drain()
assert(TEST.bags[0][1]==ore and not TEST.bags[7][1] and cell.row.empty)
f.tabs[2]:Click();assert(cell.row.id==101)
cell:GetScript("OnDragStart")(cell);assert(TEST.cursor==sword)
local emptySlot=f.grid[2];emptySlot:GetScript("OnReceiveDrag")(emptySlot);Drain()
assert(not TEST.cursor and TEST.bags[6][2]==sword and not TEST.bags[6][1])
f.switch:Click();assert(K:Data().account and K.usage.capacity==10 and not K.activeBag)
assert(B:DepositMaterials()==0)
f.switch:Click();assert(not K:Data().account and K.usage.capacity==106)
for _,size in ipairs({{1920,1080},{1280,720},{960,540},{2560,1080}}) do
    UIParent:SetSize(unpack(size));K:Event("UI_SCALE_CHANGED")
    assert(f:GetScale()==B.window:GetScale())
    assert((f:GetWidth()+B.window:GetWidth()+12)*f:GetScale()<=size[1]-31)
end
K:Event("BANK_TABS_CHANGED"); K:Event("BAG_UPDATE_DELAYED"); assert(K.queued)
Drain();assert(not K.queued)
assert(not f.original and not K.back and K:IsCustomOpen() and BankFrame:GetAlpha()==0)
local before=K.usage
TEST.combat=true; K:Event("PLAYERBANKSLOTS_CHANGED");assert(not K:IsCustomOpen() and K.usage==before)
TEST.combat=false; K:Event("PLAYER_REGEN_ENABLED")
assert(K:IsCustomOpen())
K:Event("BANKFRAME_CLOSED")
assert(not f:IsShown() and not B.window:IsShown() and not K.open and BankFrame:GetAlpha()==.87)
assert(child:IsMouseEnabled() and not K.activeBag and not cell.row)
K:Data().customWindow=false; K:Event("BANKFRAME_OPENED")
assert(not f:IsShown() and BankFrame:GetAlpha()==.87 and B.window:IsShown() and not K.back)
K:Data().customWindow=true; K:SettingsChanged()
assert(K:IsCustomOpen())
local closed=0; C_Bank.CloseBankFrame=function()closed=closed+1 end
f:Hide()
assert(closed==1 and not K.open and BankFrame:GetAlpha()==.87 and not B.window:IsShown())
K:Event("BANKFRAME_CLOSED"); assert(closed==1)
K:Event("GUILDBANKFRAME_OPENED")
assert(not K.open and K.guildOpen and not f:IsShown())
K:Event("GUILDBANKFRAME_CLOSED")
local valid=C_Bank.FetchPurchasedBankTabData
C_Bank.FetchPurchasedBankTabData=function()return nil end
K:Event("BANKFRAME_OPENED")
assert(f:IsShown() and K.unavailable and not f.buy and not f.editTab:IsShown() and #K.rows==0)
assert(BankFrame:GetAlpha()==0 and not child:IsMouseEnabled())
C_Bank.FetchPurchasedBankTabData=valid;K:Event("BANK_TABS_CHANGED");Drain()
assert(K:IsCustomOpen() and not K.unavailable and K.usage.capacity==106)
TEST.combat=true;K:Event("BANKFRAME_CLOSED");TEST.combat=false;K:Event("PLAYER_REGEN_ENABLED")
assert(BankFrame:GetAlpha()==.87 and child:IsMouseEnabled() and not B.window:IsShown())
K:Event("BANKFRAME_OPENED");FS:SetModuleEnabled("Bank",false);K:SettingsChanged()
assert(not f:IsShown() and BankFrame:GetAlpha()==.87 and child:IsMouseEnabled())
assert(#(FS.runtimeErrors or {})==0,table.concat(FS.runtimeErrors or {}," | "))
print("PASS: live bank session, bank tabs, category/slot search, paged grid, right-click, drag, account, fallback, 4 screens and native restore")
