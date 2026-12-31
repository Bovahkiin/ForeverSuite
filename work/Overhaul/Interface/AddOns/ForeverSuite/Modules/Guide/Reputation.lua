local _,FS=...
local G,T,E=FS.Guide,FS.Tools,FS.Extensions

-- Faction / quest IDs and NPC locations from https://questing.wiki/wow-forever/
-- Trade progression: https://www.zockify.com/forever/reputation/trade-factions/
-- Pick routes by faction token, never by localized NPC or reputation name.
local sides={
    Alliance={
        trade=2586,company="Azeroth Commerce Authority",label=98247,hired=100360,deliver=100362,
        camp={1433,.097,.710,"Marcy Baker at Three Corners in Redridge"},vendor="Dianne Softstep",
        city=72,capital="Stormwind",cloth={7791,7793,7794,7795,7796},
        tailor={1453,.539,.817,"Clavicus Knavingham in Stormwind"},
        commission=5401,officer={1422,.430,.836,"Argent Officer Pureheart at Chillwind Camp"},
    },
    Horde={
        trade=2587,company="Durotar Supply and Logistics",label=98248,hired=100361,deliver=100363,
        camp={1413,.501,.293,"Dokimi near the Crossroads in the Barrens"},vendor="Kurvelk Shadowhoof",
        city=76,capital="Orgrimmar",cloth={7826,7827,7831,7824,7832},
        tailor={1454,.636,.512,"Rashona Straglash in Orgrimmar"},
        commission=5405,officer={1420,.832,.684,"Argent Officer Garush at the Bulwark"},
    },
}
local duke={1423,.814,.598,"Duke Nicholas Zverenhoff at Light's Hope Chapel"}
local grazle={1448,.509,.850,"Grazle"}
local nafien={1448,.648,.081,"Nafien"}
local salfa={1452,.277,.345,"Salfa"}
local textiles={
    {12,2592,"Wool Cloth"},{26,4306,"Silk Cloth"},{40,4338,"Mageweave Cloth"},{50,14047,"Runecloth"},
}

local function standing(id)
    local f=T:Call(C_Reputation and C_Reputation.GetFactionDataByID,id)
    if type(f)~="table" or not T:Number(f.reaction) or not E.standingNames[f.reaction] then return end
    local v,span
    if T:Number(f.currentStanding) and T:Number(f.currentReactionThreshold) and T:Number(f.nextReactionThreshold) then
        v=math.max(0,f.currentStanding-f.currentReactionThreshold)
        span=math.max(0,f.nextReactionThreshold-f.currentReactionThreshold)
    end
    return {name=T:Text(f.name),standing=f.reaction,watched=f.isWatched==true,value=v,max=span}
end
local function progress(f)
    if not f then return "Standing unavailable" end
    local rank=E.standingNames[f.standing] or "Unknown"
    if f.standing==8 then return rank,1 end
    if not f.max or f.max<=0 or not f.value then return rank end
    return rank.."  "..f.value.." / "..f.max,math.min(1,f.value/f.max)
end
local function point(step,target)
    step.map,step.x,step.y=target[1],target[2],target[3]
    return step
end
local function crates(side)
    return point({key="receipts",kind="travel",done=false,title="Return empty Waylaid Crates",progress="Repeatable • Friendly",
        detail="Buy a Forged Delivery Receipt from "..side.vendor..". Use it on an empty crate, then take the container to "..side.camp[4].."."},side.camp)
end
function G:SupplyActivity(ctx)
    local side=sides[ctx.faction]
    if not side then return end
    local f=standing(side.trade)
    if ctx.level>=10 and f and f.standing>=5 and f.standing<8 then return crates(side) end
    if f and f.standing==8 then return end
    return {key="supplies",kind="tip",title="Prepare for crate returns",progress="Reputation • Level 10",
        detail="From level 10, stock a Waylaid Crate and use its Shipping Label. Meet "..side.camp[4]..". Empty crate returns unlock at Friendly."}
end

local function finished(ctx,id)
    if ctx.byID[id] then return false end
    if G.Completed and ctx.checked and ctx.db.turned then return G:Completed(ctx,id) end
    return T:Call(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted,id)==true
end
local function quest(ctx,c,id,title,detail,start,finish)
    local row=ctx.byID[id]
    local complete=finished(ctx,id)
    local q=G.QuestInfo and G:QuestInfo(id)
    local s={key="quest"..id,kind="quest",questID=id,title=row and row.title or q and q.title or title,
        detail=detail,done=complete,progress=complete and "Turned in" or nil}
    if row then
        c.active=true
        G:QuestStep(ctx,id,s)
        if not s.map and (row.complete or finish) then point(s,finish or start) end
    elseif not complete then
        if start then point(s,start) end
    end
    c.steps[#c.steps+1]=s
    return s
end

-- Bags only: a banked stack or a complete objective is not a turn-in.
local function count(step,item,need)
    if step.done or step.row and step.row.complete then return end
    local n=T:Call(C_Item and C_Item.GetItemCount or GetItemCount,item,false,false)
    if T:Number(n) and n>=0 then
        step.progress=n.." / "..need.." carried"
        step.ratio=math.min(1,n/need)
    end
end
local function donation(c,key,title,detail,target,item,need)
    local s=point({key=key,kind="travel",done=false,title=title,detail=detail,progress="Repeatable"},target)
    count(s,item,need)
    c.steps[#c.steps+1]=s
end

local function trade(ctx,c,side)
    local a=quest(ctx,c,side.label,"Shipping Label","Fill a Waylaid Crate with one listed bundle. Use its label and visit "..side.camp[4]..".",side.camp)
    if a.done or ctx.byID[side.hired] then
        local b=quest(ctx,c,side.hired,"You're Hired!","Stock three more crates and return them to "..side.camp[4]..".",side.camp)
        if b.done or ctx.byID[side.deliver] then
            quest(ctx,c,side.deliver,"Special Deliveries","Complete three different Craftsman's Writs. Each order pays only once per character.",side.camp)
        end
    end
    if c.rank and c.rank>=5 then c.steps[#c.steps+1]=crates(side) end
end
local function capital(ctx,c,side)
    local clear=true
    for i,cloth in ipairs(textiles) do
        if ctx.level<cloth[1] then
            c.steps[#c.steps+1]={key="next",kind="tip",title="Next donation • "..cloth[3],progress="Level "..cloth[1],
                detail="Keep 60 "..cloth[3].." for "..side.tailor[4].."."}
            return
        end
        local id=side.cloth[i]
        if i==4 and not clear and not ctx.byID[id] then return end
        local s=quest(ctx,c,id,"Donate "..cloth[3],"Take 60 "..cloth[3].." to "..side.tailor[4]..".",side.tailor)
        count(s,cloth[2],60)
        if not s.done then clear=false end
    end
    if clear or ctx.byID[side.cloth[5]] then
        donation(c,"cloth","Additional Runecloth","Bring another 20 Runecloth to "..side.tailor[4].." for each repeat.",side.tailor,14047,20)
    end
end
local function timber(ctx,c)
    local a=quest(ctx,c,8460,"Timbermaw Ally","Find Grazle near Emerald Sanctuary. Clear Deadwood camps to the southwest.",grazle)
    if a.done or ctx.byID[8462] then
        quest(ctx,c,8462,"Speak to Nafien","Follow the road north through Felwood to the entrance of Timbermaw Hold.",grazle,nafien)
    end
    local b=quest(ctx,c,8461,"Deadwood of the North","Meet Nafien at the northern tunnel and clear Felpaw Village to the west.",nafien)
    if b.done or ctx.byID[8465] then
        quest(ctx,c,8465,"Speak to Salfa","Cross the tunnel into Winterspring and find Salfa outside.",nafien,salfa)
    end
    local d=quest(ctx,c,8464,"Winterfall Activity","Check with Salfa at the Winterspring exit before hunting Winterfall furbolgs.",salfa)
    if a.done or b.done then
        local target=b.done and nafien or grazle
        donation(c,"feathers","Deadwood Headdress Feathers","Turn in five feathers at a time to "..target[4]..". Save some for the stretch after Revered.",target,21377,5)
    end
    if d.done and ctx.level>=50 then
        donation(c,"beads","Winterfall Spirit Beads","Return to Salfa for every five beads collected in Winterspring.",salfa,21383,5)
    end
end
local function argent(ctx,c,side)
    local eastern=not side or ctx.byID[5503] or finished(ctx,5503)
    local id,npc=eastern and 5503 or side.commission,eastern and duke or side.officer
    local commission=quest(ctx,c,id,"Argent Dawn Commission","Speak with "..npc[4]..". Equip the commission before fighting undead.",npc)
    if not commission.done then return end
    c.steps[#c.steps+1]={key="undead",kind="dungeon",title="Scholomance & Stratholme",
        detail="Equip the Argent Dawn Commission. Collect Scourgestones from undead in the Plaguelands or bring a party into either dungeon."}
    donation(c,"minion","Minion's Scourgestones","Exchange 20 stones with "..npc[4]..".",npc,12840,20)
    donation(c,"invader","Invader's Scourgestones","Exchange 10 stones with "..npc[4]..".",npc,12841,10)
    donation(c,"corruptor","Corruptor's Scourgestone","Return a single boss stone to "..npc[4]..".",npc,12843,1)
end

function G:ReputationChapters(ctx)
    local side=sides[ctx.faction]
    local chapters,known={},{}
    local observed=E:ObservedReputations()
    local others={id="standings",title="Your standings",subtitle="Reputation panel",icon="Medal",steps={},
        summary="Visible factions without a dedicated route. Track a reputation in WoW to move it to the top."}
    local function route(id,title,level,summary,build)
        local f=standing(id)
        if not f then
            for _,r in ipairs(observed and observed.items or {}) do if r.id==id then f=r; break end end
        end
        local label,ratio=progress(f)
        local c={id="rep"..id,title=f and f.name~="" and f.name or title,subtitle=label,summary=summary,
            rank=f and f.standing,icon="Medal",steps={},level=level,watched=f and f.watched}
        known[id]=true
        if ctx.level>=level then
            build(ctx,c,side)
        else
            c.steps[1]={key="preview",kind="tip",title="Route opens at level "..level,
                detail=summary,progress="Level "..ctx.level.." / "..level,ratio=ctx.level/level}
        end
        if f then
            for _,s in ipairs(c.steps) do
                if f.standing==8 then s.done=true end
                if not s.progress then s.progress,s.ratio=label,ratio end
            end
        end
        chapters[#chapters+1]=c
    end
    if side then
        route(side.trade,side.company,10,"Stock Waylaid Crates for "..side.camp[4]..". At Friendly, empty crates become another source of reputation.",trade)
        route(side.city,side.capital,12,"Save 60 each of Wool, Silk and Mageweave. These donations unlock Runecloth at level 50.",capital)
    end
    route(576,"Timbermaw Hold",45,"Start in southern Felwood and follow the road north. Keep Deadwood feathers and Winterfall beads for later turn-ins.",timber)
    route(529,"Argent Dawn",50,"Get a commission before farming Scourgestones. Combine Plaguelands travel with Scholomance or Stratholme.",argent)
    local function order(c)
        if c.rank==8 then return 100 end
        if ctx.level<c.level then return c.level end
        if c.watched then return 0 end
        if c.active then return 1 end
        if ctx.mode=="dungeon" and c.id=="rep529" then return 2 end
        return 3
    end
    table.sort(chapters,function(a,b)
        local x,y=order(a),order(b)
        if x~=y then return x<y end
        return a.level<b.level
    end)
    for _,r in ipairs(observed and observed.items or {}) do
        if not known[r.id] then
            local label,ratio=progress(r)
            others.steps[#others.steps+1]={key="faction"..(r.id or r.name),title=r.name,kind="tip",
                detail=(r.watched and "Watched • " or "")..label,progress=label,ratio=ratio,done=r.standing==8}
        end
    end
    if #others.steps>0 then chapters[#chapters+1]=others end
    return chapters
end
