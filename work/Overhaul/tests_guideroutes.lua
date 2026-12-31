local FS=ForeverSuiteBeta
local G=assert(FS.Guide)
local starts={
    {"Alliance","Human","WARRIOR",1429,783,1436},
    {"Alliance","Gnome","MAGE",1426,179,1432},
    {"Alliance","Dwarf","PALADIN",1426,179,1432},
    {"Alliance","NightElf","DRUID",1438,456,1439},
    {"Alliance","Skyborne","PRIEST",2521,92460,1436},
    {"Horde","Orc","WARLOCK",1411,4641,1413},
    {"Horde","Troll","SHAMAN",1411,4641,1413},
    {"Horde","Tauren","HUNTER",1412,747,1413},
    {"Horde","Scourge","ROGUE",1420,363,1421},
    {"Horde","Skyborne","WARRIOR",2521,92460,1413},
}
local function position(s)
    assert(type(s.map)=="number" and s.map>0 and s.map%1==0)
    assert(s.x>0 and s.x<1 and s.y>0 and s.y<1,s.title)
    assert(s.title~="" and s.icon and s.icon~="")
end
local groupMaps={
    ["Hall of Thanes"]=1455,["Ruins of Lordaeron"]=1420,["Excavation Site"]=1437,
    ["City of Dalaran"]=1416,["The Drowned City"]=1434,["Krol'dok Stronghold"]=2548,
    ["Alcaz Prison"]=1445,["Blackmaw Hold"]=1447,["Shaper's Terrace"]=1449,
    ["The Deadmines"]=1436,["Wailing Caverns"]=1413,["Zul'Farrak"]=1446
}
local function validate(row,mode)
    local side,race,class,start,quest,second=unpack(row)
    local ctx={level=1,race=race,class=class,faction=side,mode=mode}
    local chapters=G:Chapters(ctx)
    assert(chapters[1].map==start and chapters[1].steps[1].questID==quest)
    assert(chapters[2].map==second)
    if start==2521 then
        local first=chapters[1]
        local exit=first.steps[#first.steps]
        assert(first.max==12 and exit.key=="depart")
        assert(exit.detail:find(side=="Alliance" and "Stormwind" or "Mulgore",1,true))
    end
    local prev,exploration,training,advice=0,0,false,false
    local ids,quests,instances,maps={},{},{},{}
    for _,c in ipairs(chapters) do
        assert(c.min==prev+1 and c.max>=c.min,c.id)
        assert(c.summary and #c.summary>0 and #c.steps>0 and c.steps[1].min==c.min,c.id)
        assert(c.id~="" and not ids[c.id],c.id)
        ids[c.id],prev,maps[c.map]=true,c.max,true
        position(c)
        local regions,keys,last={[c.map]=true},{},c.min
        for _,id in ipairs(c.maps or {}) do regions[id]=true end
        for _,s in ipairs(c.steps) do
            position(s)
            assert(regions[s.map] and #s.detail>0,s.title)
            assert(s.key~="" and not keys[s.key],s.key)
            assert(s.min>=last and s.min<=c.max,c.id.." / "..s.title)
            keys[s.key],last=true,s.min
            if s.kind=="quest" then
                local id=s.questID
                assert(id and id>0 and id%1==0 and not quests[id],s.title)
                quests[id]=s
            elseif s.kind=="dungeon" then
                assert(mode=="dungeon" and groupMaps[s.title]==s.map,s.title)
                assert(not instances[s.title],s.title)
                instances[s.title]=s
            elseif s.kind=="explore" then
                assert(mode=="explore")
                exploration=exploration+1
            elseif s.kind=="train" then
                assert(s.title:upper():find(class,1,true))
                training=true
            elseif s.key=="prepare" then
                assert(c.map==1434 and s.kind=="tip")
                advice=true
            else
                assert(s.kind=="travel" or s.kind=="tip",s.kind)
            end
        end
    end
    assert(prev==60 and training and advice)
    assert(maps[2482] and maps[2548] and maps[1446] and maps[1449])
    local alliance=side=="Alliance"
    assert(quests[alliance and 92432 or 93680].min==30)
    assert(quests[alliance and 95059 or 95062] and not quests[alliance and 95062 or 95059])
    assert(quests[alliance and 91688 or 95248] and not quests[alliance and 95248 or 91688])
    if start==2521 then
        assert(quests[alliance and 92709 or 92708] and not quests[alliance and 92708 or 92709])
    end
    if mode=="dungeon" then
        for name in pairs(groupMaps) do
            local onlyHorde=name=="Ruins of Lordaeron" or name=="Wailing Caverns"
            local onlyAlliance=name=="Hall of Thanes" or name=="The Deadmines"
            assert((instances[name]~=nil)==(alliance and not onlyHorde or not alliance and not onlyAlliance),name)
        end
        assert(instances["City of Dalaran"].min>=30 and instances["Shaper's Terrace"].min>=58)
    else
        assert(maps[2652] and maps[1444] and quests[alliance and 2821 or 2822])
        assert(mode~="explore" or exploration>=10)
    end
    -- QuestStep mutates its input. Rebuilding for a high-level player must return pristine history.
    chapters[1].steps[1].title="Test mutation"
    ctx.level=60
    local again=G:Chapters(ctx)
    assert(#again==#chapters and again[1].steps[1].title~="Test mutation")
    for i,c in ipairs(again) do assert(c.id==chapters[i].id) end
end
for _,row in ipairs(starts) do
    for _,mode in ipairs({"speed","explore","dungeon"}) do validate(row,mode) end
end
assert(G:Chapters({race="Undead",faction="Horde"})[1].map==1420)
assert(G:Chapters({race="Night Elf",faction="Alliance"})[1].map==1438)
assert(G:Chapters({raceID=95,faction="Alliance"})[1].map==2521)
assert(G:Chapters({race="WindshaperSkyborne",faction="Horde"})[1].map==2521)
assert(G:Chapters({race="Unknown",faction="Horde"})[1].map==1411)
print("Guide routes OK - 30 faction, race and mode combinations from level 1 to 60")
