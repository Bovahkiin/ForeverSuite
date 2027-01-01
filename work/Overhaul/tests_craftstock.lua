local P,E=FS.modules.Professions,FS.Extensions
local db,auction=P:Data(),FS.modules.AuctionHouse:Data()
local now=1800000000
local reads=0
time=function() reads=reads+1; return now end
UnitName=function() return "Current" end
GetNormalizedRealmName=function() return "Here" end
local records=FS.Hub:Characters()
local function bags(counts,stamp) return {bags={counts=counts,time=stamp},lastSeen=now} end
records["Current-Here"]=bags({[42]=99},now)
records["Local-Here"]=bags({[42]=4},now-5*86400)
records["Other-There"]=bags({[42]=40},now-180)
records["Broken-Here"]=bags({[42]=-5},now)
local owned=0
C_Item.GetItemCount=function(_,bank) return bank and owned or 0 end
C_Item.GetItemInfo=function(id) return "Reagent "..id,"item:"..id end
local function slot(id,n)
    return {required=true,reagents={{itemID=id}},quantityRequired=n}
end
local root={id=7,name="Recipe",modern=true}
local slots={slot(42,10)}
C_TradeSkillUI={
    GetAllRecipeIDs=function() return {7,8} end,
    GetRecipeInfo=function() return {learned=true,name="Intermediate"} end,
    GetRecipeSchematic=function(id)
        if id==7 then return {reagentSlotSchematics=slots} end
        if id==8 then return {outputItemID=80,quantityMin=1,reagentSlotSchematics={slot(42,5)}} end
    end,
}
local function plan()
    auction.shopping={}
    P:OnSelect(root,1,true)
    P:Build()
    P:AddPlanToShopping()
    return P.rows[1],auction.shopping
end
db.countAltStock=true
auction.countBank=true
local row,shop=plan()
local before=reads
assert(E:ObservedStock(42)==44 and E:ObservedStock(42,true)==4)
assert(reads==before)
assert(row.altCredit==4 and row.text:find("Alts: 4 counted",1,true) and shop[42]==6)
assert(row.detailLine:find("This realm: 4",1,true) and row.detailLine:find("5d ago",1,true))
assert(row.detailLine:find("Other realms: 40",1,true) and row.detailLine:find("3m ago",1,true))
assert(not row.detailLine:find("Local",1,true))
auction.shopping[42]=99
P:AddPlanToShopping()
assert(auction.shopping[42]==99)
db.countAltStock=false
auction.shopping={}
P:Build(); P:AddPlanToShopping()
assert(P.rows[1].altCredit==0 and auction.shopping[42]==10)
db.countAltStock=true
owned=9
row,shop=plan()
assert(row.altCredit==1 and not shop[42])
auction.countBank=false
row,shop=plan()
assert(row.owned==0 and row.altCredit==4 and shop[42]==6)
slots={slot(42,3),slot(42,7)}
row,shop=plan()
assert(row.altCredit==3 and P.rows[2].altCredit==1 and shop[42]==6)
print("PASS: shopping credit matches same-realm stock, age, bank settings and repeated ingredient slots")

auction.countBank=true
owned=5
row,shop=plan()
assert(P.rows[1].owned==5 and P.rows[2].owned==2 and P.rows[2].altCredit==4)
assert(shop[42]==6)
owned=0
db.expandSubrecipes=true
slots={slot(80,2),slot(42,3)}
row,shop=plan()
assert(P.expanded and P.expanded.credits[42]==4 and shop[42]==9 and not shop[80])
assert(P.rows[#P.rows].altCredit==4 and P.status:find("transfer",1,true))
records["Local-Here"]=bags({[42]=10,[80]=1},nil)
row,shop=plan()
assert(not next(shop) and P.expanded.credits[80]==1 and P.expanded.credits[42]==8)
assert(P.rows[#P.rows].detailLine:find("age unknown",1,true))
records["Local-Here"]=nil
P:AddPlanToShopping()
assert(not next(P.expanded.credits) and auction.shopping[42]==13)
records["Local-Here"]=bags({[42]=10,[80]=1},nil)
auction.shopping={}
db.countAltStock=false
P:Build(); P:AddPlanToShopping()
assert(not next(P.expanded.credits) and auction.shopping[42]==13)
db.expandSubrecipes=false
db.countAltStock=true
slots={slot(42,10)}
slots[1].optional=true
slots[1].required=false
row,shop=plan()
assert(row.altCredit==0 and not next(shop))
slots[1].required=true
C_Item.GetItemCount=function() return nil end
GetItemCount=nil
row,shop=plan()
assert(row.altCredit==0 and not next(shop))
print("PASS: optional, unavailable and nested ingredients, unknown alt stock age and inspection before transfers")
