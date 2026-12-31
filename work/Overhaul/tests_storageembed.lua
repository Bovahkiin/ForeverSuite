local B,K,V=FS.modules.Bags,FS.modules.Bank,FS.modules.Vendor
local center=FS.window
local function active(f)
    assert(center:IsShown() and f:IsShown() and center.embeddedPage==f and f.fsEmbeddedInConfig)
    if f.fsToolDock and f.fsToolDock.independent then
        assert(f:GetParent()==UIParent and f.point[2]==UIParent)
        assert(f:GetWidth()*f:GetScale()<=center.bodyScroll:GetWidth())
        assert(f:GetHeight()*f:GetScale()<=center.bodyScroll:GetHeight())
    else assert(f:GetParent()==center.bodyContent) end
end
MerchantFrame:Hide()
TEST.data[101]={quality=1,name="Ore",price=30,classID=7,maxStack=20}
local ore=AddItem(1,101,6)
FS.db.bags.height=780; FS.db.bags.width=1100
FS:OpenModule("Bags")
local f=assert(B.window)
active(f)
local x,y=FS.db.bags.x,FS.db.bags.y
f:GetScript("OnDragStart")(f); f:GetScript("OnDragStop")(f)
assert(not f.resize:IsShown() and FS.db.bags.x==x and FS.db.bags.y==y)
f.more:Click(); assert(not f.size:IsEnabled() and not f.resetPosition:IsEnabled()); f.more:Click()
local cell=f.cells[1]
assert(cell.row.id==101 and cell:GetAttribute("item2")=="0 1")
cell:Click(); f.inspectItem:Click()
assert(f.itemPanel:IsShown() and f.detail:GetText():find("Ore"))
for _,name in ipairs(B.storageLayouts) do B:SetStorageLayout(name); active(f) end
f.storageHeader.close:Click()
assert(not f:IsShown() and center:IsShown() and not center.embeddedPage)
B:ShowWindow()
assert(f:IsShown() and f.resize:IsShown() and not center:IsShown() and not f.fsEmbeddedInConfig)
assert(f.size:IsEnabled() and f.resetPosition:IsEnabled())
f:Hide()
FS:ShowConfig(); FS:OpenModule("Bags")
EnterCombat()
assert(not f:IsShown())
FS:ClearEmbedded(true); FS:OpenModule("Bags")
assert(not f:IsShown() and not center.embeddedPage)
TEST.combat=false
for _,frame in ipairs(TEST.frames) do
    if frame.events.PLAYER_REGEN_ENABLED and frame:GetScript("OnEvent") and not frame:GetName() then
        frame:GetScript("OnEvent")(frame,"PLAYER_REGEN_ENABLED")
    end
end
assert(not f.fsToolDock and not f.fsEmbeddedInConfig)
print("PASS: live secure bag controls, five storage layouts, drag protection, combat and standalone restoration")

FS:OpenModule("Vendor")
active(V.window)
V.window.tabs.Rules:Click(); assert(V.tab=="Rules")
V.window.back:Click(); assert(center:IsShown() and not center.embeddedPage)
MerchantFrame:Show(); V.merchantOpen=true; FS:ShowConfig()
FS:OpenModule("Vendor"); V:ReviewSales(); active(V.saleReview)
V.saleReview.cancel:Click(); active(V.window)
FS:OpenModule("Bags"); V:ReviewSales(); active(V.saleReview)
V.saleReview.cancel:Click(); active(f)
assert(TEST.bags[0][1]==ore and #TEST.actions==0)
V:CloseMerchant(); MerchantFrame:Hide()
FS:OpenModule("Bank")
active(K.settings)
assert(not K.settings.open:IsEnabled() and K.settings.open:GetText():find("banker"))
print("PASS: vendor review returns to the source page without a sale and bank options work away from a banker")

BankFrame=CreateFrame("Frame","BankFrame",UIParent); BankFrame:SetAlpha(.87)
Enum={BankType={Character=0,Account=1},BagIndex={CharacterBankTab_1=6,AccountBankTab_1=15}}
C_Bank={FetchPurchasedBankTabData=function(t) return {{ID=1,name=t==0 and "Vault" or "Shared"}} end}
TEST.bagSizes={[0]=16,[6]=16,[15]=10}; TEST.bags[6]={}; TEST.bags[15]={}
K.open=true
FS:OpenModule("Bank")
active(K.window)
assert(K:IsCustomOpen() and K.usage.capacity==16)
K.window.switch:Click(); active(K.window)
assert(K:Data().account and K.usage.capacity==10)
K:Event("BANKFRAME_CLOSED")
assert(BankFrame:GetAlpha()==.87 and not K.window:IsShown() and not center.embeddedPage and center:IsShown())
K:Event("BANKFRAME_OPENED")
assert(K.window:IsShown() and f:IsShown() and not center:IsShown() and not K.window.fsEmbeddedInConfig)
K:Event("BANKFRAME_CLOSED")
print("PASS: account and character bank pages follow a real session, close cleanly and restore paired bags")

FS:ShowConfig()
GuildBankFrame=CreateFrame("Frame","GuildBankFrame",UIParent); GuildBankFrame:SetAlpha(.7)
function GetNumGuildBankTabs() return 1 end
function GetCurrentGuildBankTab() return 1 end
function SetCurrentGuildBankTab() end
function QueryGuildBankTab() end
function GetGuildBankTabInfo() return "Vault",134400,true,false,0,0 end
function GetGuildBankItemInfo() end
function GetGuildBankItemLink() end
function PickupGuildBankItem() error("Unexpected deposit") end
function AutoStoreGuildBankItem() error("Unexpected withdrawal") end
K.guildOpen=true
FS:OpenModule("Bank")
local guild=FS.GuildBank
active(guild.window)
assert(guild:Ready() and not guild:CanDeposit() and GuildBankFrame:GetAlpha()==0)
guild.window.storageHeader.close:Click()
assert(not K.guildOpen and GuildBankFrame:GetAlpha()==.7 and center:IsShown() and not center.embeddedPage)
print("PASS: guild bank uses its own live page, respects permissions and restores the client on close")
