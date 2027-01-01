# ForeverSuite Guide Data

This optional, editable Lua data file is a modified subset of [NorgannonDB 1.9](https://github.com/zmarotrix/NorgannonDB/tree/d3d144a8b2d32ae7fb6a0390141f35b3aa55d216) for WoW Forever 1.60.1, generated upstream on 2026-11-22. Distributed under GPL-3.0. See LICENSE and COPYRIGHT.txt for upstream credits, including QuestieDB, Shagu and Exehn. Game names belong to their respective owners.

Changes by ForeverSuite for 2.0, December 2026. Removed narrative text, restricted quests, unrelated entities and code. Resolved links to one possible start, finish and objective spawn. Indexed by starting map and preserved Horde overrides. Spawn locations are suggestions. Live objectives take priority. There are no commercial guide routes or instructions from third parties in this pack.

Catalog.lua is the editable source. The keys in quests and horde are quest IDs. Fields separated by | are level, minimum, maximum, race mask, class mask, flags (1 dungeon, 2 log only, 4 daily), start, finish, objective, required all, required any, excludes, requires active, start name, finish name, objective name, title, unavailable once completed and disabled while active. Points contain UI map ID and two coordinates in ten-thousandths. Regions list potential pickup IDs.

The FS2 repository ships the editable [Catalog.lua](Catalog.lua) with 4,678 quests. The upstream revision still matched NorgannonDB on 2027-01-01. The 70 hand-written quest IDs in [Routes.lua](https://github.com/Bovahkiin/ForeverSuite/blob/main/work/Overhaul/Interface/AddOns/ForeverSuite/Modules/Guide/Routes.lua) and their titles were cross-checked against the [Forever quest records](https://github.com/JIVESCORP/eg-link-output-wowf/tree/28553bc23dd0e6e245090a4341e66953b2dea30f/data/wowf).

To review an upstream change, compare the quests, NPCs, objects, items, world and variants tables in the linked NorgannonDB revision. Preserve its license and credits. Review both faction paths and run `work\Test-Addon.cmd --no-pause` from the FS2 repository root. The build reads Catalog.lua directly.
