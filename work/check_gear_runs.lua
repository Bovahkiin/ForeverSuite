-- TEST: Gear check counts real set thresholds, empty sockets and enchants and warns about losing a set piece
ResetTest(); local FS=ForeverSuite; local G=FS.modules.GearAdvisor
local old={C_Item.GetItemInfo,C_Item.GetItemStats,C_Item.GetItemGem,C_Item.GetItemSetInfo,C_TooltipInfo,GetInventoryItemLink}
local links={[1]='item:101:0:444:0:0:0',[5]='item:102:888:0:0:0:0',[9]='item:103:0:0:0:0:0'}
GetInventoryItemLink=function(_,slot) return links[slot] end
C_Item.GetItemInfo=function(link)
    return 'Piece '..link,link,3,50,1,'Armor','Leather',1,'INVTYPE_CHEST',1,5,4,2,1,1,link~=links[9] and 56 or nil
end
C_Item.GetItemSetInfo=function(id) assert(id==56); return 'Forest' end
C_Item.GetItemGem=function(link,index) if link==links[1] and index==1 then return 'Ruby' end end
C_Item.GetItemStats=function(link) return link==links[1] and {EMPTY_SOCKET_RED=2} or {} end
C_TooltipInfo={GetInventoryItem=function() return {lines={{leftText='(2) Set: Agility'},{leftText='(4) Set: Haste'}}} end}
G:ShowWindow(); G.window.actionButtons[5]:Click(); assert(G:Data().view=='Gear check')
local rows={}; for _,row in ipairs(G.rows) do rows[row.id]=row end
assert(rows[1].text:find('1 empty') and rows[1].detailLine:find('Ruby'))
assert(rows[5].text:find('Enchanted') and rows[9].text:find('Check enchant'))
assert(rows.set56.text:find('2 equipped') and rows.set56.text:find('2 more') and rows.set56.detailLine:find('Agility'))
assert(rows[2].text:find('Empty slot') and not rows[17] and not rows[18])
assert(G:SetWarning({slot=5,upgrade=true}):find('Forest'))
assert(not G:SetWarning({slot=5,setID=56,upgrade=true}))
assert(not G:RefreshOnTick() and not G:RefreshOnEvent('GET_ITEM_INFO_RECEIVED'))
G.window.actionButtons[1]:Click(); assert(G:Data().view=='Upgrades'); G.window:Hide()
C_Item.GetItemInfo,C_Item.GetItemStats,C_Item.GetItemGem,C_Item.GetItemSetInfo,C_TooltipInfo,GetInventoryItemLink=unpack(old,1,6)

-- TEST: Gear check avoids guessing on protected and partial data and coalesces delayed item loads
ResetTest(); local FS=ForeverSuite; local G=FS.modules.GearAdvisor
local old={C_Item.GetItemInfo,C_Item.GetItemStats,GetInventoryItemLink,issecretvalue}
local marker={}; issecretvalue=function(x) return x==marker end
local loaded=false
GetInventoryItemLink=function(_,slot) if slot==1 then return marker elseif slot==5 then return 'item:500' end end
C_Item.GetItemInfo=function(link) if loaded then return 'Test',link,2,1,1,'Armor','Leather',1,'INVTYPE_CHEST' end end
C_Item.GetItemStats=function() return {EMPTY_SOCKET_BLUE=1} end
SlashCmdList.FOREVERSUITE('gearcheck')
assert(G.rows[1].text:find('unavailable') and G.checkPending[500])
loaded=true
local before=#TEST.timers
for i=1,20 do G:Event('GET_ITEM_INFO_RECEIVED',500,true) end
assert(#TEST.timers==before+1); Drain()
local target; for _,row in ipairs(G.rows) do if row.id==5 then target=row end end
assert(target and target.text:find('Enchant unknown') and target.text:find('sockets manually'))
TEST.combat=true; G:Build(); assert(#G.rows==0)
TEST.combat=false; G:Event('PLAYER_REGEN_ENABLED'); assert(#G.rows>0)
G.window:Hide(); G:Data().view='Upgrades'
C_Item.GetItemInfo,C_Item.GetItemStats,GetInventoryItemLink,issecretvalue=unpack(old,1,4)

-- TEST: Dungeon runs count personal variants before visual filtering and include late chest loot without duplicate charges
local FS,F=LootFeedFixture()
local instance,printBefore=GetInstanceInfo,FS.Print
local kind='party'; local lines={}
GetInstanceInfo=function() return 'Caverns',kind,1,nil,nil,nil,nil,33 end
FS.Print=function(_,text) lines[#lines+1]=text end
F.runs={}; F:Data().prices='Vendor'; F:Data().quality='Epic+'; F:Data().showInCombat=false
F:Event('PLAYER_ENTERING_WORLD'); local run=F.run
F:Event('ZONE_CHANGED_NEW_AREA'); assert(F.run==run)
TEST.combat=true
F:Event('CHAT_MSG_LOOT',FeedItem(31,2)); F:Event('CHAT_MSG_LOOT',FeedItem(31,3))
F:Event('CHAT_MSG_LOOT','You create: |Hitem:31|h[Made]|hx9.')
F:Event('CHAT_MSG_LOOT','Friend receives loot: |Hitem:31|h[Gift]|hx9.')
F:Event('CHAT_MSG_MONEY','You loot 2 Gold, 1 Silver.')
F:Event('LFG_COMPLETION_REWARD'); F:Event('CHALLENGE_MODE_COMPLETED'); Drain()
assert(#lines==0 and run.quantity==5 and run.count==1 and run.cash==20100 and #F.history==0)
TEST.combat=false; F:Event('PLAYER_REGEN_ENABLED'); assert(#lines==1 and run.estimate==75)
F:Event('CHAT_MSG_LOOT','You receive loot: |Hitem:31:7|h[Variant]|hx2.')
F:Event('CHAT_MSG_LOOT','You receive loot: |Hitem:33|h[Uncached]|hx3.')
kind='none'; F:Event('PLAYER_ENTERING_WORLD'); F:Event('ZONE_CHANGED_NEW_AREA')
assert(#lines==2 and #F.runs==1 and not F.run and run.count==3 and run.estimate==105 and run.missing==3)
SlashCmdList.FOREVERSUITE('lootfeed runs'); local f=F.window
assert(f:IsShown() and #F.rows==1); f.cells[1]:Click(); assert(F.runDetail==run and #F.rows==4)
f.actionButtons[5]:Click(); assert(#F.rows==2 and F.rows[2].text:find('No price'))
TEST.data[33]={price=100}; f.actionButtons[6]:Click()
assert(run.missing==0 and run.estimate==405 and F.rows[2].text:find('All recorded'))
f.actionButtons[4]:Click(); assert(not F.runDetail and F.runsView)
f.actionButtons[4]:Click(); assert(not F.runsView)
F.runs={}; f:Hide(); GetInstanceInfo,FS.Print=instance,printBefore

-- TEST: Dungeon records stay bounded, ignore raids and stop when disabled, even with no prices
local FS,F=LootFeedFixture()
local old=GetInstanceInfo; local kind='raid'; local map=1
GetInstanceInfo=function() return 'Dungeon',kind,1,nil,nil,nil,nil,map end
F:Event('PLAYER_ENTERING_WORLD'); assert(not F.run)
F.runs={}; kind='party'; F:Data().prices='None'; F:Event('PLAYER_ENTERING_WORLD')
for i=1,125 do F:Event('CHAT_MSG_LOOT',FeedItem(i,2)) end
map=2; F:Event('PLAYER_ENTERING_WORLD')
assert(F.runs[1].count==120 and F.runs[1].overflow==10 and F.runs[1].missing==250 and F.runs[1].estimate==0)
for i=3,10 do
    F:Event('CHAT_MSG_LOOT',FeedItem(i,3))
    map=i; F:Event('PLAYER_ENTERING_WORLD')
end
assert(#F.runs==5 and F.runs[1].map==9 and F.runs[5].map==5)
F:Data().dungeonRuns=false; F:SettingsChanged(); assert(not F.run)
F:Event('PLAYER_ENTERING_WORLD'); assert(not F.run)
F.runs={}; GetInstanceInfo=old; F:StopCapture()
