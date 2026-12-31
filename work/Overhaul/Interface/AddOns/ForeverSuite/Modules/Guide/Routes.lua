local _,FS=...
local G=FS.Guide

-- Forever, levels 1-60. These bands are our suggested itinerary, not entry requirements.
-- World facts: https://worldofwarcraft.blizzard.com/en-us/news/24301455/
-- Quest IDs / pickup pins: ForeverSuite_GuideData (see DATA_SOURCES.md)
-- and https://foreverquestlog.com/quests/<ID>/ for alternate starters.
-- Zone IDs: https://github.com/Questie/Questie/blob/master/docs/forever-development.md
-- Construct only the selected branch. The engine is free to annotate its copy of each step.
local function chapter(list,id,lo,hi,title,summary,map,x,y,instance)
    local c={id=id,min=lo,max=hi,title=title,summary=summary,map=map,x=x/100,y=y/100,
             icon=instance and "Users" or "Compass",steps={}}
    list[#list+1]=c
    return c
end

local function step(c,key,kind,level,title,detail,x,y,map,questID)
    map=map or c.map
    if map~=c.map then
        local maps=c.maps or {c.map}
        c.maps=maps
        local found=false
        for i=1,#maps do
            if maps[i]==map then found=true; break end
        end
        if not found then maps[#maps+1]=map end
    end
    local icon=kind=="quest" and "Scroll" or kind=="train" and "Book" or kind=="dungeon" and "Users"
            or kind=="explore" and "Map" or kind=="tip" and "Star" or "Compass"
    c.steps[#c.steps+1]={key=key,kind=kind,min=level,title=title,detail=detail,icon=icon,questID=questID,
                        map=map,x=x and x/100 or c.x,y=y and y/100 or c.y}
end

local function pickup(c,id,level,title,detail,x,y,map)
    step(c,"q"..id,"quest",level,title,detail,x,y,map,id)
end

local function lesson(class)
    if class=="HUNTER" then return "Hunter training", "At level 10, ask your trainer about taming. Leave a bag slot for pet food and check your ammunition."
    elseif class=="DRUID" then return "Druid training", "Ask about Bear Form at level 10. Set up your bear abilities before offering to tank."
    elseif class=="WARLOCK" then return "Warlock training", "Ask about your Voidwalker at level 10. Leave room for soul shards and put pet commands on your bar."
    elseif class=="SHAMAN" then return "Shaman training", "Check your totem quests with a shaman trainer. Keep the required totems in your bags."
    elseif class=="PALADIN" then return "Paladin training", "Check for your resurrection quest at level 12. Tell the party if you still need to learn it."
    elseif class=="ROGUE" then return "Rogue training", "Check Dual Wield at level 10. Practice with an off-hand weapon before the next cave."
    elseif class=="PRIEST" then return "Priest training", "Check your healing and shield ranks. Bind a small heal and a larger one for the next group."
    elseif class=="MAGE" then return "Mage training", "Check your conjured water and frost spells. Put Frost Nova where you can reach it while moving."
    elseif class=="WARRIOR" then return "Warrior training", "Look for your Defensive Stance quest at level 10. Keep a one-handed weapon and shield for tanking."
    end
    return "Class training", "Ask a guard for your trainer. Check available spells and class quests before leaving the area."
end

local function opening(list,alliance,race,explore)
    local c
    if race:find("skyborne",1,true) then
        c=chapter(list,alliance and "zephras-order" or "zephras-wind",1,12,"Zephras Isle",
            "Follow the island story to your faction's skycutter.",2521,42.8,23.4)
        pickup(c,92460,1,"Coming of Age","Find Ailee Farheart and meet Rorian nearby.")
        pickup(c,92461,1,"Harmony in Balance","Talk to Rorian before heading out of the settlement.",42,23.5)
        pickup(c,92462,1,"Infestation Investigation","Visit Elatrell Featherlight and check the nearby infestation.",43.4,24.8)
        step(c,"silverstream","travel",5,"Meet Sania Silverstream","Follow the island chain south. Check Sania's camp for more work before crossing the island.",44.8,45.4)
        pickup(c,92529,7,"Falaath Village","Ask Sania about Falaath Village. Follow the road southeast to Missionary Jasaan.",44.9,45.5)
        pickup(c,alliance and 92701 or 92579,9,"To Valanaar","Return to Constable Aonda. Take the report to Valennia Stormfist in the southeast.",45.7,45.5)
        if alliance then
            pickup(c,92699,9,"The Supreme Magister","Ask Valennia where to meet Elaadrin Evengale near the eastern ship.",66.1,76.6)
        else
            pickup(c,92700,9,"The Grand Skyseer","Ask Valennia where to meet Ayessa Dawnsinger near the western ship.",66.1,76.6)
        end
        if explore then
            step(c,"lookout","explore",9,"Scout the southern shore","Follow the road south and locate the two skycutters. Finish your island quests before boarding.",62,81.7)
        end
        if alliance then
            pickup(c,92709,12,"A Grand Adventure","Report to Elaadrin Evengale when ready to leave the isle.",66.6,79.9)
            step(c,"depart","travel",12,"Fly with the High Order","Take the eastern skycutter to Dalaran. Use the one-way portal to Stormwind, then take the road through Goldshire.",65.8,83.8)
        else
            pickup(c,92708,12,"A Grand Adventure","Report to Ayessa Dawnsinger when ready to leave the isle.",59.2,79.8)
            step(c,"depart","travel",12,"Fly with the Windshapers","Board the western skycutter for Mulgore. Follow the road east from Bloodhoof Village into the Barrens.",57.7,81)
        end
    elseif alliance and (race=="dwarf" or race=="gnome") then
        c=chapter(list,"dun-morogh",1,9,"Dun Morogh","Clear Coldridge Valley and follow the pass north to Kharanos.",1426,29.9,71.2)
        pickup(c,179,1,"Dwarven Outfitters","Start with Sten Stoutarm. Hunt wolves close to the camp and bring back the meat.")
        pickup(c,182,4,"The Troll Cave","Check Grelin Whitebeard's tasks before entering the cave. Clear the entrance in small pulls.",25.1,75.7)
        step(c,"kharanos","travel",6,"Kharanos","Use Coldridge Pass. Visit the inn and collect jobs on both sides of the road.",46.7,52.3)
        if explore then
            step(c,"depot","explore",7,"Steelgrill's Depot","Walk northeast from Kharanos to the workshops. Pick up errands before returning to the road.",50.1,49.4)
        end
        step(c,"pass","travel",9,race=="gnome" and "Leave the workshops" or "Leave the foothills",
            "Head east past the quarry. Use South Gate Pass to reach the guards in the Valley of Kings.",85.4,51.2)
    elseif alliance and race=="nightelf" then
        c=chapter(list,"teldrassil",1,9,"Teldrassil","Start in Shadowglen and leave for Darkshore via Darnassus.",1438,58.7,44.3)
        pickup(c,456,1,"The Balance of Nature","Meet Conservator Ilthalaine. Hunt the animals just outside Shadowglen.")
        pickup(c,457,1,"The Balance of Nature","Return to Ilthalaine for the second hunt. Check the new targets before leaving.")
        step(c,"dolanaar","travel",5,"Dolanaar","Follow the road southwest. Bind at the inn and collect local errands before going to the lake.",56,60)
        if explore then
            step(c,"lake","explore",7,"Lake Al'Ameth","Circle the north bank and follow the path back towards Dolanaar.",52.5,65)
        end
        step(c,"darnassus","travel",9,"Reach the coast","Follow the road west into Darnassus. Take the portal to Rut'theran Village and sail for Auberdine.",36.5,54.7)
    elseif alliance then
        c=chapter(list,"elwynn",1,9,"Elwynn Forest","Begin at Northshire Abbey and use Goldshire as a base for both mines.",1429,48.2,42.9)
        pickup(c,783,1,"A Threat Within","Speak with Deputy Willem and go into the abbey to find Marshal McBride.")
        pickup(c,7,1,"Kobold Camp Cleanup","Check with Marshal McBride. Clear the kobolds north of the abbey and report back.",48.9,41.6)
        pickup(c,60,6,"Kobold Candles","Visit William Pestle in Goldshire. Collect candles while scouting Fargodeep Mine to the south.",43.3,65.7)
        if explore then
            step(c,"eastvale","explore",8,"Eastvale Logging Camp","Take the east road to the logging camp, then visit Jasperlode Mine on the way back.",81.5,66)
        end
        step(c,"bridge","travel",9,"Cross into Westfall","Follow the western road from Goldshire past Westbrook Garrison and over the bridge.",22.3,77.7)
    elseif race=="tauren" then
        c=chapter(list,"mulgore",1,9,"Mulgore","Work north from Camp Narache through Bloodhoof Village.",1412,44.5,77.5)
        pickup(c,747,1,"The Hunt Begins","Get the first hunt from Grull Hawkwind. Gather the plainstrider parts close to camp.")
        pickup(c,750,2,"The Hunt Continues","Return to Grull Hawkwind and check the next hunt before moving off the mesa.")
        step(c,"bloodhoof","travel",5,"Bloodhoof Village","Descend the mesa to the north. Take the village hunts together and work around Stonebull Lake.",47.5,60.3)
        if explore then
            step(c,"bluff","explore",8,"Thunder Bluff","Ride the lift and find the wind rider on the central tower. Check your trainer before heading east.",38,34)
        end
        step(c,"east","travel",9,"Leave Mulgore","Follow the road east through the gates. Turn north at Camp Taurajo for the Crossroads.",68.8,60.2)
    elseif race=="scourge" or race=="undead" then
        c=chapter(list,"tirisfal",1,9,"Tirisfal Glades","Leave Deathknell for Brill, then follow the road west to Silverpine.",1420,30.2,71.7)
        pickup(c,363,1,"Rude Awakening","Find Undertaker Mordo outside the crypt and report to Shadow Priest Sarvis.")
        pickup(c,364,1,"The Mindless Ones","Pick up the first hunt inside the chapel. Stay near Deathknell until the local jobs are complete.",30.8,66.2)
        pickup(c,492,6,"A New Plague","See Apothecary Johaan in Brill. Collect the first samples from nearby darkhounds.",59.5,52.4)
        if explore then
            step(c,"zeppelin","explore",8,"Find the zeppelin tower","Check the destinations south of Brill so you can reach Kalimdor later.",61.8,59.1)
        end
        step(c,"silverpine","travel",9,"Turn west from Brill","Follow the road west from Brill, then turn southwest into Silverpine Forest.",40,68)
    else
        c=chapter(list,"durotar",1,9,"Durotar","Start in the Valley of Trials and take the coast road to Razor Hill.",1411,43.3,68.5)
        pickup(c,4641,1,"Your Place In The World","Speak with Kaltunk, then head west to Gornek.")
        pickup(c,788,1,"Cutting Teeth","Pick up Gornek's boar hunt. Return to the valley before leaving through the pass.",42.1,68.3)
        pickup(c,823,5,"Report to Orgnil",race=="troll" and "Visit Master Gadrin in Sen'jin Village. Finish your village errands before carrying the report north." or "Turn southeast for Sen'jin Village. Take Master Gadrin's report north to Razor Hill.",56,74.7)
        if explore then
            step(c,"isles","explore",6,"Echo Isles","Check the village's island tasks, then swim east in short stretches. Return to Sen'jin before moving on.",62,81)
        end
        step(c,"razor","travel",8,"Razor Hill","Meet Orgnil Soulscar and pick up the local jobs. Take the west road over the river to the Barrens.",52,43.5)
    end
    return c.max+1
end

local function early(list,alliance,race,class,lo,group,explore)
    local c
    local elf=alliance and race=="nightelf"
    local dwarf=alliance and (race=="dwarf" or race=="gnome")
    local undead=not alliance and (race=="scourge" or race=="undead")
    local title,detail=lesson(class)
    if elf then
        c=chapter(list,"darkshore",lo,17,"Darkshore","Use Auberdine as a base for short trips along the beach.",1439,37,44.1)
        step(c,"training","train",lo,title,detail)
        pickup(c,983,lo,"Buzzbox 827","Ask Wizbang Cranktoggle for the first collection. Watch the waterline for threshers.")
        if explore then
            step(c,"ruins","explore",13,"Bashal'Aran","Start on the western edge of the ruins. Check the enclosed grove for a quest giver.",44.2,36.3)
        end
        step(c,"south","travel",15,"Grove of the Ancients","Pick up southern errands in Auberdine, then follow the long road south towards Ashenvale.",43.5,76.4)
    elseif dwarf then
        c=chapter(list,"loch-modan",lo,17,"Loch Modan","Clear the Valley of Kings and move up the west shore of the Loch.",1432,22.1,73.1)
        step(c,"training","train",lo,title,detail)
        pickup(c,224,lo,"In Defense of the King's Lands","Check Mountaineer Cobbleflint's orders before fighting the troggs in the hills.")
        step(c,"inn","travel",12,"Thelsamar","Find the flight point and inn. Carry the town's hunting tasks north to the guard tower.",33.9,50.9)
        if explore then
            step(c,"dam","explore",14,"Stonewrought Dam","Follow the west bank north. Check the dam for errands before going to the east bank.",48,12)
        end
        step(c,"lodge","travel",16,"Farstrider Lodge","Reach the lodge from the south end of the lake. Take the hunting tasks before returning west.",83.5,65.6)
    elseif alliance then
        c=chapter(list,"westfall",lo,17,"Westfall","Start at Saldean's Farm, then open the Sentinel Hill flight path.",1436,56,31.2)
        step(c,"training","train",lo,title,detail)
        pickup(c,109,lo,"Report to Gryan Stoutmantle","Speak to Farmer Saldean and take his message south to Sentinel Hill.")
        pickup(c,9,lo,"The Killing Fields","Check the farm's harvest watcher task before heading south. Keep clear of the higher-level fields.")
        step(c,"hill","travel",lo,"Sentinel Hill","Learn the flight path and take the militia jobs. Work the northern camps first.",56.5,52.6)
        if explore then
            step(c,"lighthouse","explore",16,"Westfall Lighthouse","Approach the lighthouse from the western beach. Check the captain's tasks before heading inland.",30,86)
        end
    elseif undead then
        c=chapter(list,"silverpine",lo,17,"Silverpine Forest","Base at the Sepulcher and combine trips back to the Undercity.",1421,42.8,40.9)
        step(c,"training","train",lo,title,detail)
        pickup(c,447,lo,"A Recipe For Death","Find Apothecary Renferrel and gather his ingredients. Plan the delivery with your next city visit.")
        if explore then
            step(c,"isle","explore",13,"Fenris shore","Scout the island from the western shore. Check the road for the Son of Arugal before crossing.",58,37)
        end
        step(c,"south","travel",15,"The southern road","Finish the Sepulcher's tasks along the road towards Pyrewood. Stay outside the elite village when solo.",46,67)
    else
        c=chapter(list,"crossroads",lo,17,"The Barrens","Collect the Crossroads hunts together, then head east to Ratchet.",1413,52.2,31)
        step(c,"training","train",lo,title,detail)
        pickup(c,844,lo,"Plainstrider Menace","Take Sergra Darkthorn's hunt. Look for plainstriders on the flats around town.")
        pickup(c,870,lo,"The Forgotten Pools","Talk to Tonga Runetotem. Check the water at the oasis northwest of the Crossroads.",52.3,31.9)
        if explore then
            step(c,"grove","explore",14,"The Forgotten Pools","Approach from the east and swim down to the bubbling fissure. Watch for centaur patrols.",45,22.5)
        end
        step(c,"ratchet","travel",15,"Ratchet","Open the flight path and check jobs on the docks. Head down the south coast for pirates.",63.1,37.2)
    end

    if group and alliance then
        step(c,"thanes","dungeon",16,"Hall of Thanes",
            elf and "Sail to Menethil and travel with a group through Dun Algaz. Reach Ironforge via Loch Modan and meet in the city."
            or "Reach Ironforge via Dun Morogh or the Deeprun Tram from Stormwind. Meet inside the city before entering.",32.2,44.5,1455)
    elseif group then
        step(c,"lordaeron","dungeon",16,"Ruins of Lordaeron",
            undead and "Follow the Silverpine road north to Tirisfal. Meet the party at the ruins above the Undercity."
            or "Use the zeppelin outside Orgrimmar for Tirisfal. Meet at the ruins above the Undercity. Keep your hearth in the Barrens.",63.4,67.4,1420)
    end

    if group and alliance then
        c=chapter(list,"deadmines",18,23,"Westfall","Gather militia errands and meet at Moonbrook for the Deadmines.",1436,42.5,71.7,true)
        step(c,"gather","travel",18,"Sentinel Hill","Fly south from Stormwind and check Gryan's Defias chain. Share any available dungeon jobs.",56.5,52.6)
        step(c,"mine","dungeon",19,"The Deadmines","Meet at the large building in Moonbrook. Follow the mine tunnels together to the instance portal.")
        pickup(c,127,21,"Selling Fish","Return through Elwynn to Lakeshire. Work the lake with Dockmaster Baren's request between runs.",22.6,47.4,1433)
    elseif group then
        c=chapter(list,"wailing",18,23,"The Barrens","Prepare at the Crossroads and Ratchet before entering the caverns.",1413,46,36.4,true)
        pickup(c,899,18,"Consumed by Hatred","Pick up Mankrik's job at the Crossroads. Fight quillboar south of town while waiting for the group.",52,31.6)
        step(c,"caverns","dungeon",19,"Wailing Caverns","Check Ratchet and the cave above the entrance for jobs. Regroup in front of the stone skull and enter together.")
        step(c,"south","travel",22,"Camp Taurajo","Take the south road past the oasis. Learn the flight point and check the hunters' tasks.",44.5,59.1)
    elseif elf then
        c=chapter(list,"astranaar",18,23,"Ashenvale","Use Astranaar to work the western half of the forest.",1440,34.4,48)
        step(c,"town","travel",18,"Astranaar","Follow the road south from Darkshore. Set your hearth and collect the town jobs before heading west.")
        if explore then
            step(c,"strand","explore",20,"The Zoram Strand","Take the northwestern road to the beach. Scout the ruins and avoid the Horde outpost to the south.",14.5,23)
        end
        step(c,"lake","travel",22,"Iris Lake","Check Astranaar for lake errands, then follow the path to the northeast shore.",48,39)
    elseif alliance then
        c=chapter(list,"redridge",18,23,"Redridge Mountains","Start at Lakeshire and work the roads and shore before the keep.",1433,22.6,47.4)
        pickup(c,127,18,"Selling Fish","Find Dockmaster Baren on the waterfront. Collect spotted sunfish in Lake Everstill.")
        if explore then
            step(c,"mill","explore",20,"Alther's Mill","Take the northern road east and check the old mill. Avoid the elite orcs farther east.",52,45)
        end
        step(c,"three","travel",22,"Three Corners","Return to town to hand in your work. Take the west road to Three Corners, then the southern fork towards Darkshire.",16,64)
    elseif undead then
        c=chapter(list,"tarren-mill",18,23,"Hillsbrad Foothills","Move east out of Silverpine to Tarren Mill.",1424,61.6,20.9)
        step(c,"mill","travel",18,"Tarren Mill","Open the flight path and check the apothecary and town hall. Start with wildlife jobs along the river.")
        if explore then
            step(c,"river","explore",20,"Eastern riverbank","Follow the river south past the bridge. Stay on the east bank to avoid Southshore guards.",65,48)
        end
        step(c,"farm","travel",22,"Hillsbrad Fields","Take the first farm orders from town. Approach the fields from the northeast to avoid the town guards.",36,39)
    else
        c=chapter(list,"stonetalon",18,23,"Stonetalon Mountains","Work west from the Barrens to the Venture Co. camps.",1442,71.5,95)
        pickup(c,1062,18,"Goblin Invaders","Check Seereth Stonebreak's orders on the Barrens side of the pass before heading northwest.",35.3,27.9,1413)
        if explore then
            step(c,"crag","explore",19,"Malaka'jin","Take the southern fork in the pass to the troll settlement. Check for local hunting jobs.",72,94)
        end
        step(c,"retreat","travel",21,"Sun Rock Retreat","Take the western road beyond Windshear Crag. Learn the flight point before returning to the logging camps.",45.1,59.8)
    end
end

local function campTip(class)
    if class=="HUNTER" then return "Check your pet's happiness and ammunition at camp. Turn off Growl when another player tanks."
    elseif class=="DRUID" then return "Use Aquatic Form to scout the west coast between hunts. Return to the group before pulling on land."
    elseif class=="WARLOCK" then return "Save shards for a summon and a Soulstone. Offer Unending Breath before the group dives off the coast."
    elseif class=="SHAMAN" then return "Check your supply of Fish Scales for Water Breathing before any long swim off the west coast."
    elseif class=="PALADIN" then return "Keep a healing spell and Cleanse or Purify in reach. Clear poison before moving to the next raptor pack."
    elseif class=="ROGUE" then return "Refresh your poisons before each hunting circuit. Use Sap on a humanoid guard before attacking its partner."
    elseif class=="PRIEST" then return "Use a wand to finish lone beasts while mana recovers. Save Psychic Scream for places clear of other packs."
    elseif class=="MAGE" then return "Conjure water before leaving camp and keep Polymorph ready for a second beast joining the fight."
    elseif class=="WARRIOR" then return "Check your Berserker Stance quest before leaving Stranglethorn. If sent to Fray Island, take the boat from Booty Bay to Ratchet."
    end
end

local function middle(list,alliance,class,group,explore)
    local c
    if group then
        c=chapter(list,"excavation",24,29,"Wetlands","Prepare for Excavation Site, then take the road north into Arathi.",1437,47.7,56.2,true)
        if alliance then
            step(c,"harbor","travel",24,"Menethil Harbor","Take the road through Dun Algaz or sail from Kalimdor. Check town and the inland excavation for tasks.",9.5,59.6)
        else
            step(c,"hammerfall","travel",24,"Rally at Hammerfall","Reach Arathi from Hillsbrad. Ride south as a group over Thandol Span. Keep away from Menethil.",74,33,1417)
        end
        step(c,"dig","dungeon",26,"Excavation Site","Meet above the dig site before going down. Check that everyone is on the same side of the ridge.")
        step(c,"span","travel",29,"Thandol Span","Leave the Wetlands by the north road and cross Arathi west towards Hillsbrad.",51,11)
    elseif alliance then
        c=chapter(list,"duskwood",24,29,"Duskwood","Work out from Darkshire, then move west towards Raven Hill.",1431,73.5,46.8)
        pickup(c,56,24,"The Night Watch","Take Commander Althea Ebonlocke's orders. Start with the eastern undead and report back.")
        if explore then
            step(c,"orchard","explore",26,"The Rotting Orchard","Take the south road and survey the orchard for worgen. Stay clear of Stitches on the main road.",64,71)
        end
        step(c,"raven","travel",28,"Raven Hill","Follow the main road west and take the cemetery errands together. Leave the underground elites for a group.",18.5,56)
    else
        c=chapter(list,"splintertree",24,29,"Ashenvale","Set up at Splintertree Post and sweep the forest south of the road.",1440,73.2,61.6)
        step(c,"post","travel",24,"Splintertree Post","Enter from the Barrens via the Mor'shan Rampart. Collect the local hunts and unlock the flight path.")
        pickup(c,6544,25,"Torek's Assault","Find Torek southwest of the post. Start the assault when your companions are close enough for credit.",68.3,75.3)
        if explore then
            step(c,"shore","explore",27,"Zoram'gar Outpost","Travel around Astranaar to the northwest beach. Learn the flight path by the shore.",12.2,33.8)
        end
        step(c,"return","travel",29,"Return to Orgrimmar","Fly back to Orgrimmar and take the zeppelin outside the gate to Tirisfal for Hillsbrad.",73.2,61.6)
    end

    c=chapter(list,alliance and "southshore" or "dalaran-north",30,33,
        group and "Alterac Mountains" or "Hillsbrad Foothills",
        "Pick up the Dalaran quests in Hillsbrad before approaching the city.",
        group and 1416 or 1424,group and 8.5 or (alliance and 48.3 or 61.6),group and 59.3 or (alliance and 60 or 20.9),group)
    if alliance then
        pickup(c,92432,30,"An Alarming Request","Find Emissary Jacques in Southshore. Bring the request to the image of Archmage Modera outside Dalaran.",48.3,60,1424)
        step(c,"image","travel",30,"Meet Modera","Follow the road north along Lordamere Lake. Complete the follow-up tasks offered outside the city.",14.3,59.6,1416)
    else
        pickup(c,93680,30,"Key to the City","Speak to Magus Wordeen Voidglare in Tarren Mill. Start the sewer key chain before heading west.",61.6,20.9,1424)
        pickup(c,544,30,"Prison Break In","Collect the second assignment from the magus and take both tasks to the Dalaran camps.",61.6,20.9,1424)
        step(c,"west","travel",30,"Lordamere Lake","Head west from Tarren Mill. Keep to the lake side of the foothills and check the next objective before entering the sewers.",14.3,59.6,1416)
    end
    if group then
        step(c,"city","dungeon",32,"City of Dalaran",alliance
            and "Meet outside the sewers with a keyholder. Without a key, enter the city and look for the internal route."
            or "Confirm someone has the Dalaran Sewer Key. Meet outside the sewers and avoid the hostile city guards.")
    else
        step(c,"foothills","travel",31,"Alterac foothills","Take the local wildlife and syndicate errands from your Hillsbrad base. Work around the ruins in the foothills.",38,69,1416)
        if explore then
            step(c,"dalaran","explore",32,"Scout the sewers","Look for the entrance from the lake shore. Save the instance itself for a party.",8.5,59.3,1416)
        end
    end

    c=chapter(list,"stranglethorn",34,35,"Stranglethorn Vale",
        group and "Work the northern hunts, then rally off the west coast." or "Gather the northern hunts together and finish one round at a time.",1434,35.7,10.8,group)
    step(c,"camp","travel",34,"Nesingwary's Expedition",
        alliance and "Follow the road south from Duskwood, then head west to the hunters' camp. Introduce yourself before taking the hunts."
        or "Take the zeppelin to Grom'gol, then head north along the river to the hunters' camp. Introduce yourself before taking the hunts.")
    pickup(c,190,34,"Panther Mastery","Ask Sir S. J. Erlgadin about the first panther hunt. Combine it with other nearby targets.",35.5,10.6)
    pickup(c,194,34,"Raptor Mastery","Collect Hemet Nesingwary's orders before heading west for raptors.")
    local advice=campTip(class)
    if advice then step(c,"prepare","tip",34,"Prepare at camp",advice) end
    if group then
        step(c,"drowned","dungeon",35,"The Drowned City","Regroup on the surface west of Grom'gol. Refill breath and dive together to the underwater portal.",21.4,27.9)
    elseif explore then
        step(c,"arena","explore",35,"Gurubashi Arena","Follow the road south for a view of the arena. Stay out of the pit to avoid free-for-all combat.",30.5,47.5)
    end

    c=chapter(list,alliance and "farholde" or "rogmar",36,40,"Riverglades",
        "Check the port, then work out of your faction's settlement.",2548,77.1,52.9)
    step(c,"port","travel",36,"Powderfuse Port","Sail from Steamwheedle Port in Tanaris for the crate delivery. Coming by road from Redridge or the Badlands? Go straight to your base.")
    pickup(c,alliance and 95059 or 95062,36,"Frazzlespark's Crate","Ask Friz Frazzlespark about the crate. Take the delivery with you when you leave the port.")
    if alliance then
        step(c,"keep","travel",37,"Farholde Keep","Make your way southwest to Farholde Keep. Check the inn and gather the local patrol orders.",59.5,80.4)
        pickup(c,94999,38,"Eyes for the Watchman","Check with the Holmsby family west of the keep. Take the care package to Southern Watch.",43.3,82.7)
    else
        step(c,"camp","travel",37,"Rog'mar","Travel northwest from the port to Rog'mar and collect the camp's orders before riding out.",59.1,45.5)
        pickup(c,93787,37,"Food for the Taking","Find Krom'rosh and collect six feed satchels in Meadowsbrook.",59.4,45.6)
        pickup(c,94480,38,"A Gift From Our Enemies","Check back with Krom'rosh and take the supplies to Gorg.",59.4,45.6)
    end
    if explore then
        step(c,"ridge","explore",40,"Look over Sunnyglade","Scout the high ground near the stronghold with a friend. Stop outside the dungeon entrance.",37.5,37.3)
    end
end

local function southern(list,alliance,group,explore)
    local c
    if group then
        c=chapter(list,"kroldok",41,43,"Riverglades","Finish the local chains and climb the ridge above Sunnyglade.",2548,37.5,37.3,true)
        step(c,"base","travel",41,"Prepare for the ridge","Repair, empty your bags and check the settlement for stronghold errands before riding out.",
            alliance and 59.5 or 59.1,alliance and 80.4 or 45.5)
        step(c,"stronghold","dungeon",41,"Krol'dok Stronghold","Rally on high ground near Sunnyglade. Make sure the party has reached the ridge before pulling.")
    else
        c=chapter(list,"shendralas",41,43,"Shen'dralas","Reach the new valley through southern Desolace.",2652,44.2,72.3)
        step(c,"pass","travel",41,"Valley of Bones","Take the south road in Desolace. Look for the passage at the back of the Valley of Bones.",63.4,89.4,1443)
        step(c,"overlook","travel",41,"Evenshade's Overlook","Find Mordent Evenshade. If you found a Tattered Journal, check it for a quest first.",35.2,46.6)
        pickup(c,93394,42,"Meeting the Magister","Check with Mordent before going south to the magister. Follow up with Vindael at the camp.",35.2,46.6)
        pickup(c,93450,42,"Phantasmal Problems","Collect Vindael's assignment before entering the ruins.",42,79)
        if explore then
            step(c,"inn","explore",42,"Find the local inn","Visit the inn north of the historian and decide whether to bind here for the next circuit.")
        end
        pickup(c,99257,43,"A Heart of Crystal","Find Historian Biraxas east of Vindael. Check his crystal errand alongside the other camp tasks.",46,78.2)
    end

    c=chapter(list,"tanaris",44,47,"Tanaris","Combine the Wastewander tasks east of Gadgetzan.",1446,52.5,28.5,group)
    pickup(c,1690,44,"Wastewander Justice","Collect Chief Engineer Bilgewhizzle's orders. Check the names of the bandits you need before heading east.")
    pickup(c,1707,44,"Water Pouch Bounty","Take Spigot Operator Luglunket's bounty as well. Keep the water pouches from your bandit kills.",52.5,28.4)
    if explore then
        step(c,"port","explore",45,"Steamwheedle Port","Continue east to the docks. Collect the pirate errands before riding south along the coast.",67,23)
    end
    if group then
        step(c,"zf","dungeon",46,"Zul'Farrak","Collect the Gadgetzan dungeon tasks first. Ride northwest together to the stone gateway.",38.8,20.1)
    else
        step(c,"cove","travel",46,"Lost Rigger Cove","Pick up the port's pirate tasks. Take the short tunnel on the east coast to reach the pirate camps.",68.5,41.5)
    end

    if group then
        c=chapter(list,"alcaz",48,50,"Dustwallow Marsh","Use the mainland to prepare for the island crossing.",1445,75.3,14.1,true)
        step(c,"shore","travel",48,alliance and "Theramore Isle" or "Brackenwall Village",
            alliance and "Repair at Theramore and follow the coast north. Meet the party on the mainland before swimming to Alcaz."
            or "Repair in Brackenwall and travel east to the coast. Avoid Theramore and cross to Alcaz with the party.",
            alliance and 66.2 or 36.5,alliance and 45.2 or 31.7)
        step(c,"prison","dungeon",49,"Alcaz Prison","From the island dock climb to the prison on the north side. Find the stairs down into the cellar.")
    else
        c=chapter(list,alliance and "feathermoon" or "mojache",48,50,"Feralas",
            "Take the road west from Thousand Needles. Work from your faction's base towards the yeti cave.",
            1444,alliance and 30.6 or 74.4,alliance and 42.7 or 42.9)
        if alliance then
            step(c,"ferry","travel",48,"Feathermoon Stronghold","Follow the road west to the coast. Take the ferry to the island and open the flight path.")
            pickup(c,2821,48,"The Mark of Quality","Ask Pratt McGrubben about the hides. Pick up any High Wilderness jobs before returning to the mainland.")
        else
            step(c,"village","travel",48,"Camp Mojache","Collect the camp's hunts and learn the flight path before travelling west.")
            pickup(c,2822,48,"The Mark of Quality","Speak to Jangdor Swiftstrider before leaving camp for the yeti caves.")
        end
        step(c,"hides","travel",48,"Feral Scar Vale","Look for yetis along the slope and inside the caves. Collect the thick hides and return to your base.",55.9,58.8)
        if explore then
            step(c,"hatchery","explore",49,"Find the lost robot","If you found the OOX-22/FE locator, check the cave for the damaged robot. Clear the exit before starting an escort.",53.4,55.7)
        end
    end

    c=chapter(list,"ungoro",51,54,"Un'Goro Crater","Pick up the tar errand in Gadgetzan before descending into the crater.",1449,44,7.1)
    pickup(c,4504,51,"Super Sticky","Check with Tran'rek in Gadgetzan. Collect tar near the north side of the crater for your return trip.",51.6,26.8,1446)
    pickup(c,4290,51,"The Fare of Lar'korwi","Find Torwa Pathfinder at the foot of the ramp from Tanaris. Search the eastern marsh for the carcass.",71.6,76)
    pickup(c,3881,51,"Expedition Salvation","Visit Williden Marshal in the northern refuge. Collect other supply jobs before leaving the camp.")
    pickup(c,4492,52,"Lost!","Ask Spraggle Frock about Ringo. Save the canteen for the escort from Fire Plume Ridge.",43.6,8.5)
    if explore then
        step(c,"ridge","explore",53,"Fire Plume Ridge","Circle the volcano and check the cave on the east side for Ringo. Clear your path out first.",51.9,49.8)
    end
end

local function summit(list,alliance,group,explore)
    local c
    if group then
        c=chapter(list,"blackmaw",55,56,"Azshara","Enter Azshara from Ashenvale and arrange a northern rendezvous.",1447,38.6,33.2,true)
        step(c,"entry","travel",55,"Cross into Azshara","Follow the road east from Ashenvale. Collect any local jobs before turning north along the ridge.",12.5,77.4)
        step(c,"hold","dungeon",55,"Blackmaw Hold","Approach the northern hold together. Regroup on the upper path before entering.")
    else
        c=chapter(list,"felwood",55,56,"Felwood","Open the Timbermaw route from Ashenvale to Winterspring.",1448,50.9,85)
        pickup(c,8460,55,"Timbermaw Ally","Speak to Grazle near southern Felwood. Hunt the hostile Deadwood furbolgs to improve your standing.")
        pickup(c,8462,55,"Speak to Nafien","Return to Grazle. Carry the introduction north when you have finished the southern jobs.")
        if explore then
            step(c,"sanctuary","explore",55,"Emerald Sanctuary","Check the Cenarion camp on the east side of the road before heading towards the northern woods.",51,81)
        end
        step(c,"tunnel","travel",56,"Timbermaw Hold","Speak to Nafien outside the tunnel. If the guards are hostile, improve your standing with Deadwood kills before taking the east passage.",65,8)
    end

    if group then
        c=chapter(list,"terrace",57,58,"Un'Goro Crater","Finish crater jobs and meet above Marshal's Refuge.",1449,48.1,6.1,true)
        step(c,"camp","travel",57,"Marshal's Refuge","Fly back to the northern camp and check for remaining jobs. Wait until the group is ready for the climb.",44,7.1)
        step(c,"terrace","dungeon",58,"Shaper's Terrace","Take the temple steps above the refuge. Rally at the top before entering the instance.")
    else
        c=chapter(list,"winterspring",57,58,"Winterspring","Start at the tunnel and open the Everlook flight point.",1452,27.7,34.5)
        pickup(c,8464,57,"Winterfall Activity","Check Salfa's orders just outside the east tunnel. Look for the listed Winterfall furbolgs on the way to town.")
        step(c,"everlook","travel",57,"Everlook","Follow the road east. Learn the flight path, repair and take the local hunting jobs together.",61,38)
        if explore then
            step(c,"lake","explore",58,"Lake Kel'Theril","Travel west from Everlook to the frozen lake. Check the ruins for local quests before returning to town.",53,42)
        end
    end

    c=chapter(list,"hyjal",59,60,"Mount Hyjal","Approach the mountain from Winterspring and open the summit flight point.",2482,55.1,82.5)
    step(c,"gorge","travel",59,"Darkwhisper Gorge",
        group and "Return to Winterspring via Everlook or the Timbermaw tunnel from Felwood. Follow the road south and cross the gorge together."
        or "Head south from Everlook. Watch the elite patrols in the gorge and find a group if the route is unsafe.",51,83.5,1452)
    step(c,"foothills","travel",59,"Tainted Foothills","Follow the tunnel into Hyjal. Learn the flight path in the foothills and check the camp just south of it.")
    pickup(c,91754,59,"Rub Some Dirt In It","Visit Hyacinth and take the camp's healing tasks together before heading west.",54.1,84.4)
    pickup(c,alliance and 91881 or 94782,59,"The Western Post","Check the Curious Crow on the westbound road for directions to your faction's post.",48.3,85.7)
    local x,y=alliance and 15.7 or 13.8,alliance and 54.7 or 54.8
    pickup(c,alliance and 92449 or 95026,59,"Blight No More",alliance
        and "Check Sefira Everbright's orders. Take the nearby soldier hunt before leaving the post."
        or "Ask Zet'gan for the soldier hunt. Check the road south of the post for targets.",x,y)
    pickup(c,alliance and 92591 or 92592,59,"Final Death","Check for a second assignment at the post. Finish both local jobs before crossing the mountain.",x,y)
    pickup(c,alliance and 91688 or 95248,59,"To the Summit of Eternity","Return to the western post. Take the report east to Thisalee Crow at the summit.",x,y)
    if explore then
        step(c,"summit","explore",59,"Summit of Eternity","Explore the path up the mountain and look for the flight master near the summit.",68.6,44.1)
    end
    step(c,"finish","tip",60,"Level 60","Unlock the summit flight path and turn in your last assignments. Check available dungeon quests and daily activities before leaving.",68.6,44.1)
end

function G:Chapters(ctx)
    local list={}
    local race=(ctx.race or ctx.raceName or ""):lower():gsub("%s+","")
    if ctx.raceID==95 or ctx.raceID==96 then race="skyborne" end
    local alliance=ctx.faction~="Horde"
    local group,explore=ctx.mode=="dungeon",ctx.mode=="explore"
    local lo=opening(list,alliance,race,explore)
    early(list,alliance,race,ctx.class,lo,group,explore)
    middle(list,alliance,ctx.class,group,explore)
    southern(list,alliance,group,explore)
    summit(list,alliance,group,explore)
    return list
end
