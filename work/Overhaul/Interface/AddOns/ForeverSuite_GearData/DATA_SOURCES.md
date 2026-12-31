# ForeverSuite Gear Catalog

Data from Efficient Games (https://efficient.games), licensed under CC BY 4.0.
[Original dataset and license](https://github.com/JIVESCORP/eg-link-output-wowf/blob/c98f75e483a30efe6d0e7aa324687a384dd337cb/LICENSE)

ForeverSuite adapts the original data into equipment-to-source links. It selects
recorded boss rolls, guaranteed and selectable quest rewards, and observed vendor
entries. It filters the links to weapon and armor slots and combines them with
item requirements available from the client tables. Game names belong to their
respective rights holders. The catalog includes no quest descriptions, prices,
drop percentages or player records.

Checked on **2026-12-29** against twelve live WoW Forever builds from
`1.60.1.70862` through `1.60.1.71619`. The catalog covers 3,569 unique items
and 6,115 item-source links, including 745 items recorded from bosses in
29 instances. The 26 newly observed items have slot data but no matching
ItemSparse entry. Class and level restrictions for these items require a
live check. Availability can vary by patch, faction, quest progress, vendor
stock and difficulty. The
planner checks the required level reported by your game and scores only items
for which the game supplies readable stats. Check armor and weapon proficiency
and other requirements in the item tooltip. [Snapshot](https://github.com/JIVESCORP/eg-link-output-wowf/tree/c98f75e483a30efe6d0e7aa324687a384dd337cb/data/wowf)

## Rebuilding the catalog

1. Save the build `1.60.1.71619` exports as `Item.csv`, `ItemSparse.csv` and
   `Map.csv` in a local input directory. [Item CSV](https://wago.tools/db2/Item/csv?build=1.60.1.71619)
   [ItemSparse CSV](https://wago.tools/db2/ItemSparse/csv?build=1.60.1.71619)
   [Map CSV](https://wago.tools/db2/Map/csv?build=1.60.1.71619)
2. From the pinned snapshot linked above, save `encounters.json`, `loot.json`,
   `quests.enUS.json` and `vendors.json` for each build in the generator's
   `BUILDS` list. Prefix each
   filename with the build and a hyphen, as in `1.60.1.71619-loot.json`.
3. Use a copy of the gear generator with the snapshot revision above and
   the matching build list. Generate the catalog in a separate directory
   and compare the item and source IDs before updating the addon pack.
