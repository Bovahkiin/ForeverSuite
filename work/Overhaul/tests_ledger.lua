-- Offline guild ledger checks. Exercise the real pooled controls with an
-- asynchronous server, two guild tabs and independently changing rank rights.
do
    local G=FS.GuildBank
    local saved={}
    local function stub(t,k,v)
        saved[#saved+1]={t,k,t[k]}
        t[k]=v
    end
    local f=CreateFrame("Frame",nil,UIParent)
    f:SetSize(582,332)
    local view,write,ready=true,false,true
    local failRequest=false
    local lastLog,lastText,queries,writes,reads=nil,nil,0,0,0
    local notes={"Crafting supplies","Raid food"}
    local latest="Banana"
    stub(G,"window",{ledger=f})
    stub(G,"Ready",function() return ready end)
    stub(G,"Permissions",function() return {view=view,deposit=true} end)
    stub(G,"Message",function() end)
    stub(G,"tab",1); stub(G,"mode","log")
    stub(_G,"MAX_GUILDBANK_TABS",8)
    stub(_G,"QueryGuildBankLog",function(tab)
        if failRequest then error("no response") end
        lastLog=tab; queries=queries+1
    end)
    stub(_G,"GetGuildBankTabInfo",function(tab) return ({"Food","Potions"})[tab] end)
    stub(_G,"GetNumGuildBankTransactions",function(tab) assert(tab==1); return 8 end)
    stub(_G,"GetGuildBankTransaction",function(tab,i)
        assert(tab==1 and i>=1 and i<=8)
        reads=reads+1
        if i==8 then return "move","Hunter","|Hitem:6|h["..latest.."]|h",2,1,2,0,0,0,4 end
        return "withdraw","Player"..i,"|Hitem:2|h[Water]|h",1,1,2,0,0,0,5
    end)
    stub(_G,"RecentTimeDate",function(_,_,_,hour) return hour.." h" end)
    stub(_G,"GetNumGuildBankMoneyTransactions",function() return 1 end)
    stub(_G,"GetGuildBankMoneyTransaction",function(i)
        assert(i==1); return "repair","Mage",10023,0,0,0,1
    end)
    stub(_G,"QueryGuildBankText",function(tab)
        if failRequest then error("no response") end
        lastText=tab; queries=queries+1
    end)
    stub(_G,"GetGuildBankText",function(tab) return notes[tab] end)
    stub(_G,"CanEditGuildTabInfo",function(tab) assert(tab==G.tab); return write end)
    stub(_G,"SetGuildBankText",function(tab,value)
        assert(write and tab==G.tab)
        writes=writes+1; notes[tab]=value
    end)
    G:ShowLedger("log",true)
    local h=f.history
    local first=h.rows[1]
    assert(lastLog==1 and queries==1 and reads==6 and #h.rows==6)
    assert(first.title:GetText():find("Banana") and first.subtitle:GetText():find("Food  >  Potions"))
    assert(first.time:GetText()=="4 h" and first.link)
    Click(h.next)
    assert(h.page==2 and h.rows[2].subtitle:GetText():find("Player1") and not h.rows[3]:IsShown())
    h:GetScript("OnMouseWheel")(h,1)
    assert(h.page==1 and h.rows[1]==first and queries==1)
    local function typeIn(edit,value)
        edit:SetText(value)
        edit:GetScript("OnTextChanged")(edit,true)
    end
    typeIn(h.search,"pLaYer1")
    assert(first.subtitle:GetText():find("Player1") and not h.next:IsEnabled())
    typeIn(h.search,"[banana]")
    assert(first.title:GetText():find("Banana"))
    latest="Apple"; G:LedgerEvent("GUILDBANKLOG_UPDATE")
    assert(not first:IsShown() and h.status:GetText()=="No matches" and queries==1)
    G.mode="money"; G:ShowLedger("money",true)
    assert(lastLog==9 and h.search:GetText()=="" and first.title:GetText()=="1g 0s 23c")
    assert(first.subtitle:GetText():find("Repair") and not first.link and first.time:GetText()=="1 h")
    failRequest=true; G:ShowLedger("money",true)
    assert(h.status:GetText()=="History unavailable" and not first:IsShown())
    failRequest=false
    G.mode="info"; G:ShowLedger("info",true)
    local n=f.note
    G:LedgerEvent("GUILDBANK_UPDATE_TEXT",1)
    assert(lastText==1 and n.edit:GetText()==notes[1] and not n.edit:IsEnabled() and not n.save:IsShown())
    write=true; G:ShowLedger("info",false)
    typeIn(n.edit,"Draft")
    failRequest=true; G:ShowLedger("info",true); Click(n.save)
    assert(writes==0 and n.failed and not n.save:IsEnabled() and n.edit:GetText()=="Draft")
    failRequest=false; G:LedgerEvent("GUILDBANK_UPDATE_TEXT",1)
    local before=queries
    G:LedgerEvent("GUILDBANK_TEXT_CHANGED",2)
    assert(queries==before and n.edit:GetText()=="Draft" and n.save:IsEnabled())
    write=false; Click(n.save); assert(writes==0)
    write=true; notes[1]="Other editor"
    Click(n.save); assert(writes==0 and n.conflict)
    G:LedgerEvent("GUILDBANK_TEXT_CHANGED","1")
    G:LedgerEvent("GUILDBANK_UPDATE_TEXT",1)
    assert(n.edit:GetText()=="Draft" and not n.save:IsEnabled())
    Click(n.reset); G:LedgerEvent("GUILDBANK_UPDATE_TEXT",1)
    assert(n.edit:GetText()=="Other editor")
    typeIn(n.edit,"New information")
    Click(n.save); G:LedgerEvent("GUILDBANK_UPDATE_TEXT",1)
    assert(writes==1 and notes[1]=="New information" and not n.save:IsEnabled())
    G.tab=2; G:ShowLedger("info",true); G:LedgerEvent("GUILDBANK_UPDATE_TEXT",1)
    assert(n.waiting and n.edit:GetText()=="Raid food")
    G:LedgerEvent("GUILDBANK_UPDATE_TEXT",2)
    typeIn(n.edit,"Do not send")
    ready=false; Click(n.save); assert(writes==1)
    view=false; ready=true; G:ShowLedger("info",false)
    assert(not f:IsShown() and n.edit:GetText()=="" and not n.original and first.title:GetText()=="")
    G:ShowLedger(nil)
    for i=#saved,1,-1 do local e=saved[i]; e[1][e[2]]=e[3] end
    print("PASS: guild ledger paging, search, permissions, note conflicts and cleanup")
end
