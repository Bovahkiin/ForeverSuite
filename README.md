# ForeverSuite

![ForeverSuite — a modular UI for WoW Forever](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/00-cover.png)

**Your everyday interface and tools, together in one Control Center.**

Choose a theme, arrange your interface and pin the tools you use most.
Enable the modules you want and save your setup in a profile.
Made by **DeluxiZ** for **WoW Forever**.

[Download the latest release](https://github.com/Bovahkiin/ForeverSuite/releases/latest) ·
[CurseForge](https://www.curseforge.com/wow/addons/foreversuite-by-deluxiz) ·
[Discord support & community](https://discord.gg/wmBcax2bvJ)

## Install

- **WowUp:** select your WoW Forever installation and search for **ForeverSuite**.
  You can also use **Install from URL** with this repository's address.
- **CurseForge:** download the WoW Forever file from the
  [ForeverSuite project](https://www.curseforge.com/wow/addons/foreversuite-by-deluxiz/files/all).
- **Manual:** download `ForeverSuite-<version>-forever.zip` from
  [GitHub Releases](https://github.com/Bovahkiin/ForeverSuite/releases/latest).
  Extract these three folders side by side into your AddOns folder:

  ```text
  World of Warcraft/_forever_/Interface/AddOns/
  ├── ForeverSuite/
  ├── ForeverSuite_GearData/
  └── ForeverSuite_ProfessionData/
  ```

Enable all three in the game's AddOns list. `ForeverSuite.toc` should sit directly
inside `ForeverSuite/`. Use the attached release ZIP for manual installation.
The two data addons load when their tools need them.

## Make it yours

1. On first login, choose **Start ForeverSuite Tour** or **Skip ForeverSuite Tour**.
   Guided Setup lets you choose your theme, frame layout, play style and Bags and Bank layout.
2. Type **`/fs`** to open the Control Center. **Tools** is your home for pinned shortcuts.
3. Open **Browse all tools** to see what each tool does, open it or change its
   settings. Use **Pin** to keep it on your home screen.
4. Use **Settings** for customization, **Modules** to enable or disable features,
   and **Profiles** to save or switch your setup.

In **Profiles**, export a community preset with optional name, description,
author and version, or paste a shared preset to review its changed settings.
Imported and exported presets are kept in a local library of up to 40 entries.
Select one to preview its metadata and changes, apply selected sections, or
remove it. Applying over a profile keeps a restorable backup. You can also
import a shared preset from Guided Setup before finishing your setup.

**Continue playing** takes you to queued waypoints, your selected talent build
or your shopping goals when available. Hover a pinned tool's Open button for a
short description.

Search tools and settings from the top bar. **Move Frames** lets you reposition
supported elements; native action-bar placement uses the game's Edit Mode.
Right-click the minimap button for quick access to profiles, themes and layouts.

**Bags** offer **Vault**, **Field Kit**, **Quartermaster**, **Ledger** and
**Satchels**. Preview them in Guided Setup or switch from the inventory toolbar.
Satchels is used when you skip setup and have no saved storage layout. At a
banker or guild bank, Blizzard's original bank stays visible while Bags opens
beside it with a **Deposit materials** button.

The round and square minimap use your theme's colors. The XP bar grows brighter
toward the next level, highlights new XP and pulses on level-up. You can choose a
fixed chat border color under **Chat → Border color**.

Nameplates distinguish hostile NPCs (red) from neutral NPCs you can attack
(yellow). Friendly units are green by default. Change these under
**Nameplates → Open nameplate designer → Colors**, and cycle the reaction preview
to compare them. Optional aggro colors and player class colors take precedence.
A gold **!** beside a nameplate marks an enemy needed for a kill objective or
quest item when the game exposes that relationship. Completed objectives are
hidden when progress is available. Toggle **Quest target marker** in the
designer's **Text** tab. This works with the client's quest data; it does not
guess drops from NPC names.

## Loot Feed

See your items, looted money, currencies, reputation gains and profession skill-ups
in a compact feed that follows your ForeverSuite theme. Repeated gains combine;
hover for details and pause fading, click item links, or right-click to dismiss.

- `/fs lootfeed` previews the feed. Drag its header or use **Move Frames** to position it.
- **History** and **Settings** are on the header. You can also use
  `/fs lootfeed history` and `/fs lootfeed settings`, or open it from **Loot tools**.
- Choose categories, item quality, crafted items, size, duration, stacking direction
  and combat display. **Hide matching chat messages** is optional and off by default.
  Unknown messages, other players' loot and entries the feed cannot display stay in chat.
- Show your character's item count and available currency caps, reputation progress
  and skill ranks. Price estimates can use ForeverSuite AH scans, Auctionator,
  TSM market data or vendor value; the source is labeled and no scan starts automatically.
- Optional Masque skins affect item icons. The surrounding feed keeps ForeverSuite's
  styling and works independently alongside ElvUI. No other addon is required.

The feed sleeps when empty and keeps bounded session history. Your existing **Loot**
history and roll controls remain available. The feature concept was inspired by
[RPGLootFeed](https://www.curseforge.com/wow/addons/rpglootfeed), with a separate
ForeverSuite implementation and appearance.

## What's included

Screen tools are available directly where you play. Look for **Character tools**,
**Crafting tools**, **Shopping tools**, **Map tools**, **More tools**, or a small
**...** button. Related tools stay alongside their source window. On narrow
screens they use an attached drawer. Closing the source also closes its tools.

| Screen | Quick access |
| --- | --- |
| Character | Gear Advisor, Gear Planner, Wishlist, Alt Tracker and Character Overview. Middle-click an equipment slot to plan that slot. |
| Bags | Bag tools for checklists, alts and shopping. Plan item beside More item options uses the selected item. |
| Bank | Blizzard's native bank stays visible while Bags opens beside it with **Deposit materials** for trade goods. |
| Professions | Selected-recipe materials, skill-ups, cost estimates, recipe sources, level routes, recommendations and trainer information. |
| Auction House | Shared shopping goals beside the native auction window, plus the existing Scan all button. |
| World map | Routes, saved pins, waypoint queue, gathering runs, rare history and lockouts. |
| Quest tracker | Right-click a quest heading to navigate, add its known destination to the queue, or stop navigation. |
| Guild / Contacts | Private notes, favorites, roster search, recent groups, whispers and invitations. |
| Spellbook | Hover a spell, then open its tools to track its cooldown or add a missing-buff reminder. |
| Chat | Chat tools above the tabs opens chat history and keyword controls. Capture remains optional. |
| XP bar | Click to open your leveling session. |
| Addon tray | Right-click the tray button to manage and rescan icons. |

Native selections are used only when the client exposes them. Otherwise choose
an entry in the tool's list. Regular left/right equipment clicks, dragging and
game talent input keep their original behavior. The new menus are unavailable
in combat; global settings and profiles remain in the Control Center.

The map shortcut bar is centered below the map window, and moves to the bottom
left when the map is maximized. Talent Advisor sits beside ForeverSuite in the
Talents title bar. The arrow beside talent Search opens the game's search
options for passive abilities and rank information.

Control Center and native windows use continuous themed surfaces, accent colors
and subtle ForeverSuite artwork. Professions uses section dividers on one page
background. Guild keeps the client's tab positions, controls and compact roster
text; Member tools sits below the window. Tab changes keep the current position
without waiting for a delayed reposition or opening fade.

| Area | Tools and customization |
| --- | --- |
| Interface | Visual themes, layout presets, fonts, movable frames and a guided first-run setup. |
| Combat UI | Action bars with mouseover and idle opacity, quick keybind mode, unit frames, nameplates, buffs and cooldown tools. |
| Inventory | Bags, item favorites, recorded character stock, junk selling, repairs, shopping lists and mail tools. |
| Maps & quests | Quest tracker, saved pins, waypoint queues, Route Library and gathering-run reports. |
| Equipment & talents | Gear Advisor, Gear Planner, Gear Wishlist, Talent Advisor, durability tracking, Character Overview, Reputation Tracker and Legacy Challenges. |
| Dungeons & raids | Dungeon & Raid Journal, recorded loot, preparation checklists and private run notes. |
| Professions | Recipe browsing, crafting plans, material lists, skill-up suggestions, level routes, trainer references and Train all in trainer windows. |
| Social & profiles | Chat tools, private guild notes, optional group history, profile import/export, backups and settings undo. |

Gear Planner combines the built-in equipment catalog with equipped items,
recorded drops and your wishlist. Its recommendations use your Gear Advisor
weights. Check item requirements and special effects when comparing equipment.

**Talent Advisor** provides 76 guide build variants for all nine classes, based on
[Icy Veins' WoW Forever guides](https://www.icy-veins.com/wow-forever/).
Open **Talent Advisor** directly from the game's **Talents** screen, from All
Tools or with `/fs talents`. Choose a build, compare learned talents, plan legal points or save your own
variation. Share builds through copyable codes and keep an account-wide library
in DataHub. Build profiles combine a plan and gear preferences, with an optional
layout and undo. Plans never spend or reset talents for you.

The normal Talents screen highlights the build you follow: **gold** marks the
next legal point, **blue** planned talents, **green** matched planned ranks and
**purple** flexible choices. **P5**, for example, means five ranks are planned.
Pending changes pause next-point guidance until applied or canceled. Inspecting
another character hides your build highlights. You can disable the highlights
in Talent Advisor settings while keeping the shortcut available.

Gear Advisor's optional talent link uses the selected build's starter role scale.
The displayed PvE stat reference is not a set of simulated weights and may differ
for leveling or PvP. Check stat caps, item effects and your own situation in the
linked guide. See [talent data coverage](https://github.com/Bovahkiin/ForeverSuite/blob/main/Modules/TalentAdvisor/DATA_SOURCES.md).

At a **class, pet or profession trainer**, use **Train all** beside the normal
Train button. Review the coin cost, then confirm. It trains only the approved
available lessons with known coin costs; new unlocks need another approval.
Closing the trainer or entering combat stops training. Toggle the button in
Quality of Life settings.

DataHub keeps account-wide character records separate from UI profiles. Your
name, realm, level, class, faction and last-seen time update automatically.
Open **All Tools → Alt Tracker** to browse these characters. Search by name,
realm, class or faction and sort by name, level or recorded date. Hover a
character for professions and bag totals; use **Show record** for its recorded data.
**Record character** refreshes bags, equipment and professions for the character
you are playing. Snapshots show their recording dates, rather than live views of
logged-out characters. Existing Character stock shortcuts and records still work.
The original legacy saved data is retained; removing an alt asks for confirmation.

At an auctioneer, click **Scan all** in the auction window. The scan saves the
lowest buyout price per item from all returned listings. Hover items anywhere to
see the cached price and how old it is. Repeat scans have a server cooldown;
closing the auction house or entering combat stops the scan. Browsing also
records loaded results when **Record prices from loaded results** is enabled.

If you have **Enchanting**, eligible uncommon and rare equipment can also show
an **approximate disenchant material-value range**. Scan enchanting materials
first: missing material prices are shown as unknown, never zero. This range is
not an average or a guaranteed profit; special items can differ, and prices are
before auction fees. Toggle both price and disenchant tooltips in **Auction House
Settings**. See [auction and disenchant coverage](https://github.com/Bovahkiin/ForeverSuite/blob/main/Modules/AuctionHouse/DATA_SOURCES.md).

Auction prices are stored separately from UI profiles in DataHub, capped at
20,000 distinct items per realm/faction with one scan timestamp per scope. A
scan over the limit is stopped without replacing the previous cache.

Profession routes and trainer references combine bundled data with information
recorded in game. See the [gear catalog coverage](https://github.com/Bovahkiin/ForeverSuite/blob/main/ForeverSuite_GearData/DATA_SOURCES.md)
and [profession data coverage](https://github.com/Bovahkiin/ForeverSuite/blob/main/ForeverSuite_ProfessionData/DATA_SOURCES.md) for details.

## Current previews

These previews use in-game captures of **ForeverSuite 1.0.15**. Appearance and
available entries depend on your theme, character and enabled modules. Loot Feed
shows the sample entries from its built-in demo.

### Control Center

Keep frequently used tools on your home screen, with separate buttons to open
each tool or its settings.

![Control Center with pinned tools and Tools, Settings, Modules and Profiles tabs](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/01-control-center.png)

<details>
<summary>Bags and Bank</summary>

![Satchels organizes items by bag while Vault groups them by category](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/02-bags-and-bank.png)

</details>

<details>
<summary>Talent Advisor</summary>

![Talent trees with highlights for the next point, planned ranks and matched ranks](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/03-talent-advisor.png)

</details>

<details>
<summary>Loot Feed</summary>

![Loot Feed demo with sample item, money, currency, reputation and profession entries](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/04-loot-feed.png)

</details>

<details>
<summary>Map and Quest Tracking</summary>

![World map with ForeverSuite shortcuts and the themed Quest Objectives tracker](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/05-quest-navigation.png)

</details>

<details>
<summary>Themed HUD</summary>

![Themed Dark Fantasy minimap, action bars and experience bar with rested progress](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/06-themed-hud.png)

</details>

## Useful commands

| Command | Action |
| --- | --- |
| `/fs` | Open the Control Center. |
| `/fs setup` | Reopen Guided Setup. |
| `/fs tour` | Start the ForeverSuite Tour. |
| `/fs help` | Open layout recovery. |
| `/fs addons` | Choose supported addon systems. |
| `/fs tools` | Open the tool browser at its last selected tool. |
| `/fs talents` | Open Talent Advisor. |
| `/fs lootfeed` | Preview Loot Feed (`/fs lootfeed history`, `/fs lootfeed settings`). |
| `/fs undo` | Undo the last supported settings change. |
| `/fs status` | Show client and compatibility information. |
| `/fs diag` | Open a copyable diagnostics report window for support. |
| `/fs errors` | Show blocked addon actions recorded during this session. |
| `/fs audit` | Open maintenance and layout diagnostics. |

## Compatibility & local data

ForeverSuite targets **WoW Forever**. Available features depend on the APIs exposed
by that client. Use **`/fs addons`** to choose between supported navigation or
nameplate systems when using other interface addons.

For a seamless world map, ForeverSuite can work with
[OpenMap](https://github.com/openmap-world/openmap). Select OpenMap's seamless view
from its map menu. Saved pins and route stops appear across supported zones.
Waypoint arrows and ant trails provide direct guidance rather than terrain-aware routing.

Chat capture and recent-group history are optional. Guild notes are private addon
notes. Profile exports omit private guild notes and recorded histories. Settings
undo applies to supported preferences; game actions such as sales remain final.

## Support, bug reports & suggestions

Please use the [ForeverSuite Discord](https://discord.gg/wmBcax2bvJ).
Open a support ticket for help or a bug report, or share your ideas in the
suggestions channel.

For a bug report, include:

- Your ForeverSuite version and the output of `/fs status`.
- What happened and the steps needed to reproduce it.
- A screenshot or the complete error message, if available.
- The output of `/fs errors` if the problem involves a blocked addon action.
- Other UI addons you are using and whether the issue also occurs with them disabled.

Remove private information from screenshots and logs before sharing them.

## Project information

- [Changelog](https://github.com/Bovahkiin/ForeverSuite/blob/main/CHANGELOG.md) — changes in each release.
- [Roadmap](https://github.com/Bovahkiin/ForeverSuite/blob/main/ROADMAP.md) — future plans.
- [In-game test checklist](https://github.com/Bovahkiin/ForeverSuite/blob/main/IN_GAME_TEST.md) — checks for testers.
- [GitHub update instructions](https://github.com/Bovahkiin/ForeverSuite/blob/main/GITHUB_UPDATES.md) — publishing information for maintainers.

Created by **DeluxiZ**, with AI-assisted development and Blender-rendered theme
assets. Licensed under the [MIT License](https://github.com/Bovahkiin/ForeverSuite/blob/main/LICENSE). Third-party credits and asset
licenses are listed in [COPYRIGHT.txt](https://github.com/Bovahkiin/ForeverSuite/blob/main/COPYRIGHT.txt).

ForeverSuite is a community project and is not affiliated with Blizzard Entertainment.
