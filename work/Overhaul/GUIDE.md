# ForeverSuite 2.0 • Guides

Type `/fs` and choose **Tool library**. Search for **Leveling Guide**, **Daily Guide**, **Weekly Guide** or **Reputation Guide**. In **Basic** mode, look under **All tools**. In **Advanced** mode, look under **World**.

For each character, the guide remembers your tab, route, selected step and any steps you saved for later. Clicking the X or pressing Escape closes the guide and stops it. Leave it open to pick up where you left off the next time you log in.

## Controls

| Command | What it does |
|---|---|
| `/fs guide` | Opens the planner on the leveling route |
| `/fs step` | Shows the active step on a movable card |
| `/fs daily` | Opens the daily quest list |
| `/fs weekly` or `/fs weeklies` | Opens the weekly quest list with pickup locations |
| `/fs rep` | Shows factions, supplies and turn-in locations |
| `/fs automation` or `/fs guide auto` | Opens the twelve automation settings for this character |
| `/fs guide pause` and `/fs guide resume` | Pause or resume guide automation |
| `/fs guide off` | Closes the guide and stops its navigation, tracking and group updates |

**Back** takes you to the previous step in your history. Use **Later** to defer a step without abandoning the quest. **Review later** brings back one step. **Resume route** brings back all deferred steps in the current chapter. When you manually accept or complete a quest, the guide checks the step again. It marks a quest complete only when WoW flags it as completed or you turn it in. Use **Done** for route instructions that WoW cannot confirm automatically.

Click a chapter in the planner to pin it. **Follow level** returns you to the recommended route. Under **Quest log**, you can also browse quests in other zones. Use the mouse wheel to scroll through chapters and steps. Hover over a row to read the full text. Drag the step card to reposition it or place it in Layout Studio. In combat, the card shrinks to a title and a single line of progress.

## Automation


Four options are on by default. They detect when you reach a travel waypoint, look for a missing prerequisite, include quests ready to turn in and track a guide quest you just accepted. The other eight options are off by default. These options work only while the guide is open.

- **Choose the quest at the NPC** opens the current quest when you talk to the right NPC. **Accept guide quests** and **Turn in free quests** let you control acceptance and turn-in separately. Before turning in a quest automatically, FS2 must confirm that it is ready and requires no payment, item hand-in or reward choice.
- **Include other open steps** extends automatic acceptance and turn-in to other open quests in the chapter on screen. This can include dynamic suggestions. The option does not change which quest the guide selects from an NPC's list.
- Hold **Shift** during a conversation to handle it yourself. The guide waits if the information is unclear or another provider is active. Interactions pause during combat. **Pause all** pauses the options in this panel. Normal progress tracking continues.
- The general auto-accept and auto-turn-in settings in the **Quests** module still apply in other situations. Turn both off if you want automation only within the guide. For each action you enable in the guide, the guide takes priority over the general setting.
- **Watch the active quest** lets FS2 temporarily add a quest to the tracker. **Automatic waypoints** uses your chosen FS2 navigation method and leaves your own map pin in place. **Resume after dungeons** returns you to the chapter for your current level after a normal dungeon. If you leave the guide open, **Start in step view** resumes it as a step card when you log in.

The guide never sells items, pays for flights or training, moves your character or fights for you. When suggesting a route, it checks which flight points you know and whether your hearthstone is available, among other things. Check any suggested connection in the game.

## Routes and coverage


Each route has 14 chapters covering levels 1–60. **Speed** prioritizes useful quests based on your level, progress and distance. **Dungeons** focuses on preparation and meeting points. **Explore** gives you more room to explore. The guide covers ten combinations of starting background and faction, including both Skyborne starts, and offers tips for nine classes. The route includes 70 unique quests with hand-written instructions and draws dynamic suggestions from 4,678 quest records. It adapts to your progress and suggests level ranges. The sequence and all entrances still need to be checked in WoW.

The separate **Guide Data** addon loads when you open the guide. It contains 3,842 possible pickup locations across 51 maps. The catalog draws on the November 22, 2026 snapshot of [NorgannonDB for Forever](https://github.com/zmarotrix/NorgannonDB/tree/d3d144a8b2d32ae7fb6a0390141f35b3aa55d216). See the [data sources](Interface/AddOns/ForeverSuite_GuideData/DATA_SOURCES.md) for credits and licensing. Live game data takes priority over reference locations. The quest log and written route still work without this package. The planner shows the actual zone map when available and a numbered diagram when map artwork is missing.

**Group sync** is off by default. In a regular party, FS2 players who opt in share up to ten active quest IDs and their progress percentages. The leader's objective can influence the recommended step. Shared data never changes your own quests. Group sync excludes raids and automatically formed instance groups.

## Activities

Open the Daily Guide with `/fs daily` and choose **Daily quests**. **Pickups only** shows daily quests that WoW reports for your character and that you have yet to accept. **Refresh offers** checks the maps again. The guide starts in your current zone and checks the remaining zones over several updates. The search pauses during combat and stops when you close the guide or switch tabs.

Each quest shows where to pick it up. If the location is known, **Pin** sets it as your destination in FS2 navigation. A tilde (~) marks an approximate location, such as your position during a conversation. The simulator example uses fictional quests.

The guide combines [daily map markers](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestInfoSharedDocumentation.lua), [available quest lines](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLineInfoDocumentation.lua) and [NPC offers](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/GossipInfoDocumentation.lua). FS2 can remember a daily quest offer even when the guide is closed. If WoW reveals a quest only at the NPC, the quest may be missing until your first visit. After the reset, previously discovered locations with no new offer appear separately under **Known pickups**. These locations expire after 30 days. The guide never automatically accepts an unconfirmed quest.

[Blizzard made Craftsman's Writs one-time quests on December 8](https://us.forums.blizzard.com/en/wow/t/wow-forever-hotfixes-december-18-2026/2403040/1). They no longer appear in the daily list.

### Picking up weekly quests

Use `/fs weekly` or choose **Daily & Weekly → Weekly activities**. **Pickups only** shows only confirmed offers you can still accept. Select a row and choose **Pin** to mark the pickup location. **Refresh offers** checks the map again. The current rotation may vary.

- **Pick up** means WoW has reported a starting location or an offer from an NPC. The [map data](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestInfoSharedDocumentation.lua#L27-L44) does not always identify weekly quests. FS2 recognizes known quests and learns about new weeklies from conversations and the quest log.
- **Check** marks a place where you can ask about a quest. A quest offered only by an NPC may be missing until your first conversation. **Known weeklies** lists previously discovered pickup locations without current confirmation. These entries do not count toward the number of available quests, and the guide never accepts them automatically.
- For [In Demand](https://foreverstacks.com/blog/weekly-quests-wow-forever/), check with Pix Xizzix in Booty Bay at level 60. The coordinates are 28.5, 75.9. FS2 shows at most one of the four variants as available for pickup. If the maps disagree, check with the NPC.
- For [Field of Honor](https://questing.wiki/wow-forever/quests/96912/), check with Wizzik Dustfizz in Gadgetzan at 51.9, 27.2. You can catch up on missed steps. FS2 remembers completed steps even after the weekly reset. For [step 9](https://everlookdb.com/quest/96920/field-of-honor-week-9) and [step 10](https://everlookdb.com/quest/96921/field-of-honor-week-10), FS2 uses the quest giver reported by WoW.

The daily and weekly lists share a single map scan. Each has its own filter and reset. Once you accept a weekly quest, the guide shows your progress and the turn-in location as soon as it becomes available.

The Reputation Guide includes four detailed routes for each side. Alliance players get the Azeroth Commerce Authority and Stormwind. Horde players get Durotar Supply and Logistics and Orgrimmar. Both sides get Timbermaw Hold and the Argent Dawn. The guide shows your current standing with other visible factions. For turn-ins, it counts the items in your bags.

## Testing and sources

The [quest catalog](Interface/AddOns/ForeverSuite_GuideData/DATA_SOURCES.md) supplies the fixed data for the leveling guide. FS2 checks the map, quest log and NPCs for quests currently available to your character. The [talent guides](Interface/AddOns/ForeverSuite/Modules/TalentAdvisor/DATA_SOURCES.md) have their own update process.

Tests cover 1,800 combinations of level, starting background and playstyle, the entire filtered catalog, chains of prerequisites, a full quest log, Shift, costs, rewards, conflicts, group updates, combat, reloads and both resets. Testing in WoW with real NPCs, map tiles, party members and travel routes is still needed.

[RestedXP](https://community.restedxp.com/custom-guides/) and [Zygor](https://zygorguides.com/support/manual/sis) inspired the guide's interactions. The routes were written for FS2. Implementation references include the [Forever client APIs](https://github.com/Gethe/wow-ui-source/tree/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated), [NPC selection](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_UIPanels_Game/Shared/GossipFrameShared.lua), [dungeon information](https://worldofwarcraft.blizzard.com/en-us/news/24301455/), [Forever Quest Log](https://foreverquestlog.com/zones/mount-hyjal/), [weekly activities](https://rankedboost.com/world-of-warcraft/forever/weekly-quests/) and [trade factions](https://www.zockify.com/forever/reputation/trade-factions/).
