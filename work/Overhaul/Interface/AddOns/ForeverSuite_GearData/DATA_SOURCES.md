# ForeverSuite Gear Catalog

Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.
[Original dataset and license](https://github.com/JIVESCORP/eg-link-output-wowf/blob/28553bc23dd0e6e245090a4341e66953b2dea30f/LICENSE)

ForeverSuite adapts the original data into equipment-to-source links. It selects
recorded boss rolls, guaranteed and selectable quest rewards, and observed vendor
entries. It filters the links to weapon and armor slots and combines them with
item requirements available from the client tables. Game names belong to their
respective rights holders. The catalog includes no quest descriptions, prices,
drop percentages or player records.

Checked on **2027-01-01** using the 2026-12-31 snapshot of twelve WoW Forever builds from
`1.60.1.70862` through `1.60.1.71619`. The catalog covers 3,577 unique items
and 6,052 distinct item-source links, including 753 items recorded from bosses in
29 instances. The snapshot adds 8 boss drops and 24 vendor links. All 8 newly
listed items have slot data but no matching ItemSparse entry. Check their class
and level requirements in game. Availability can vary by patch, faction,
quest progress, vendor stock and difficulty. The planner checks the required
level reported by your game and scores only items with readable stats. Check armor and weapon proficiency
and other requirements in the item tooltip. [Snapshot](https://github.com/JIVESCORP/eg-link-output-wowf/tree/28553bc23dd0e6e245090a4341e66953b2dea30f/data/wowf)

English names come from the WoW Forever DungeonEncounter table and
Efficient Games' enUS creature details. The latest client observations had
95 duplicate item links under different display names. Each item now lists
each source once, keyed by source type and ID. Three Darnassus vendors
(4172, 4175 and 4234) were verified against
[NorgannonDB 1.9](https://github.com/zmarotrix/NorgannonDB/tree/d3d144a8b2d32ae7fb6a0390141f35b3aa55d216).

## Rebuilding the catalog

1. Save the build `1.60.1.71619` exports as `Item.csv`, `ItemSparse.csv`, `DungeonEncounter.csv` and
   `Map.csv` in a local input directory. [Item CSV](https://wago.tools/db2/Item/csv?build=1.60.1.71619)
   [ItemSparse CSV](https://wago.tools/db2/ItemSparse/csv?build=1.60.1.71619)
   [Map CSV](https://wago.tools/db2/Map/csv?build=1.60.1.71619)
   [DungeonEncounter CSV](https://wago.tools/db2/DungeonEncounter/csv?build=1.60.1.71619)
   Use the English client exports.
2. From the pinned snapshot linked above, save `creature_details.enUS.json`,
   `encounters.json`, `loot.json`,
   `quests.enUS.json` and `vendors.json` for each build in the shared
   `BUILDS` list in `work/catalog_sources.py`. Prefix each
   filename with the build and a hyphen, as in `1.60.1.71619-loot.json`.
3. From the FS2 repository root, run `python work/build_gear_catalog.py <input-directory>`.
   Compare `dist/catalogs/ForeverSuite_GearData/Catalog.lua` with the catalog in
   `work/Overhaul/Interface/AddOns/ForeverSuite_GearData/`. Check item IDs and
   resolved sources before replacing the packaged data.
