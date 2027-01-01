# ForeverSuite Profession Data

Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.
ForeverSuite adapts their observed trainer services into recipe and profession
rank references. A trainer's actual availability can depend on faction, quests,
specialization or the current build.
[Original trainer datasets](https://github.com/JIVESCORP/eg-link-output-wowf/tree/28553bc23dd0e6e245090a4341e66953b2dea30f/data/wowf)
[License](https://github.com/JIVESCORP/eg-link-output-wowf/blob/28553bc23dd0e6e245090a4341e66953b2dea30f/LICENSE)

Recipe names, skill-up thresholds, ingredients and rank spells use the
WoW Forever client tables for build `1.60.1.71619`. Game names belong to their
respective rights holders. When observed trainer requirements are missing,
routes use the client acquisition flag where available. For other recipes,
the estimated unlock uses the client minimum or 25 points below the yellow
threshold, whichever is higher. The planner labels those steps **Check source**.
The shopping list is a lower bound based on direct reagents and successful
skill-ups, and uses the currently stored alt stock only when enabled.

Gathering zones and rank steps marked **Guide reference** use factual references
from the WoW-Professions Forever guides. High-skill routes can change as live
locations are verified. [Profession guides](https://www.wow-professions.com/forever)
[Mining](https://www.wow-professions.com/forever/mining-leveling-guide)
[Herbalism](https://www.wow-professions.com/forever/herbalism-leveling-guide)
[Skinning](https://www.wow-professions.com/forever/skinning-leveling-guide)
[Fishing](https://www.wow-professions.com/forever/fishing-leveling-guide)

## Validation on 2027-01-01

The 1.60.1.71619 catalog covers 12 professions, 2,433 recipes and 175 trainers.
The 2026-12-31 snapshot adds Tannysa in Stormwind for all four Herbalism
ranks and updates four trainer locations. Recipe data is unchanged.
Trainer names use English creature records matched by NPC ID. This keeps
the trainer location independent of the language of the reporting client.
The [Skinning guide](https://www.wow-professions.com/forever/skinning-leveling-guide)
places the switch from Feralas to eastern Un'Goro at 250. The full mixed
dinosaur loop remains a separate route for skill 280 and above.
Thirty Tailoring recipes have a
nonzero reagent ID with no positive quantity in SpellReagents. They are
excluded from shopping calculations until the quantities can be verified.
Rugged Leather (22331) reaches its gray threshold at the observed trainer
requirement of 225, so it no longer qualifies as a skill-up step.

## Gathering catalog v3

The 158 suggested routes cover 42 maps with 890 stops. Map IDs and zone names
were checked against [UiMap](https://wago.tools/db2/UiMap/csv?build=1.60.1.71619).
Mining and Herbalism have 44 routes each, Skinning has 36 and Fishing has 34.
Ratchet and the three Barrens oases now have separate paths. Existing personal
copies of the older combined route remain available.

The new paths use approximate search areas. Actual spawns, terrain, water
access and travel between stops still need in-game checks. Skill bands are
recommendations. A mixed route may include higher-skill resources.

Zone and resource references include the Forever guides linked above, the
[mining](https://wowfedb.com/guide/mining/) and
[herbalism](https://wowfedb.com/guide/herbalism/) tables,
[Icy Veins](https://www.icy-veins.com/wow-forever/mining-leveling-guide/),
[NorgannonDB](https://github.com/zmarotrix/NorgannonDB/tree/d3d144a8b2d32ae7fb6a0390141f35b3aa55d216),
[Forever NPC maps](https://www.x1x.tw/wow/en/npc/6505/),
[Forever Fishing](https://foreverfishing.co/fishing/the-barrens/) and the
[Deviate Fish school map](https://wowforever.gg/en/atlas/knowledge/objects/school-of-deviate-fish-o180658/).

## Regenerate

Save the `SkillLine`, `SkillLineAbility`, `SpellName`, `SpellReagents`, and
`SpellEffect` CSV exports for the declared build in a local input directory.
[WoW Forever client table exports](https://wago.tools/db2/SkillLineAbility/csv?build=1.60.1.71619)

Use English client exports. From the pinned Efficient Games commit, save
`creature_details.enUS.json` for every build in `work/catalog_sources.py`,
prefixing each file with the build as in `1.60.1.71619-creature_details.enUS.json`.
Save `data/index.json` as
`trainer-index.json`. Save each listed `wowf` trainer export with a build
prefix such as `1.60.1.71619-trainers.json`. From the FS2 repository
root, run `python work/build_profession_catalog.py <input-directory>`. Compare
`dist/catalogs/ForeverSuite_ProfessionData/Catalog.lua` with the catalog in
`work/Overhaul/Interface/AddOns/ForeverSuite_ProfessionData/`. Check recipe
and trainer IDs before replacing the packaged data.
