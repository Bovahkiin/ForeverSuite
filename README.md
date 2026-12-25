# ForeverSuite

![ForeverSuite — a modular UI for WoW Forever](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/00-cover.png)

**Plan your next upgrade, get ready for a raid and check your alts from one Control Center.**

ForeverSuite is a modular interface for **WoW Forever** by **DeluxiZ**.
Type `/fs` to pin tools, choose a theme and save your layout. Enable just
the modules you use. [See the addon in game](#showcase).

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

Use **Quick Links** on the left for **Raid prep**, **Loot session**, **Alt Tracker**,
**Themes** and **Online presets**. On smaller screens, scroll the links separately.

### Dashboard widgets

Open **Control Center → Tools → Edit widgets**. Drag a card onto another
position or use the arrows to move it. **Hide** removes a card from the grid.
Use the **Add** buttons below the grid to bring cards back. Changes save
immediately to the active profile. **Done** returns to the dashboard and
**Reset widgets** restores the three default cards without changing pinned tools.

Character, Quest tracker and Gear check are visible by default. You can also
add Dungeon loot, Combat History, Performance, Statistics, Navigation,
Talent Advisor and Bags. Click a card outside edit mode to open its tool. Clear the search
box to see the dashboard again.

### Community themes

Open **Themes → Community themes** or type `/fs themes`. Search palettes by
name, creator or base artwork. Preview colors without changing the current
profile. **Save to library** keeps a palette for later. **Install palette**
applies it and keeps a backup in Profile Center. Selecting a built-in theme
restores its original colors. Removing a saved palette leaves installed copies
in their profiles.

**Create palette** combines one of the four bundled art sets with an accent,
surface and border. **Share on Discord** prepares a post to copy to
[#presets](https://discord.com/channels/1571494973394649169/1585879031465910394).
Search Discord for `ForeverSuiteTheme` and paste a post into **Import theme**.
The gallery provides local previews and stores up to 40 saved palettes.
Discord submissions are exchanged manually.

### Guild profiles

Open **Profiles → Guild profiles** or type `/fs guildprofiles`. Cycle through
saved profiles and select the sections to share. All start unchecked.
**Copy guild code** lets you share privately outside the game. For a live
transfer, have recipients open Guild profiles, choose **Send to guild** and
type `SEND`. The transfer is guild-wide. Combat or a guild change stops it.

The recipient can review a transfer or paste a code, include only wanted
changes and apply to a new profile name. The new profile becomes active.
Transfers include only supported display preferences, base theme and public
HUD positions. They exclude profile names, private notes, histories, custom
lists, automation rules and key bindings. Close the page to stop listening.

### Quality of life

- **Combat → Show weapon swing timer** follows each active weapon. An
  equipped bow alone does not start a timer. Switching attack types clears
  the previous bars. Layout Studio, setup and import previews use samples.
- **Quests → Share quest progress with my party** requests counts when
  hovering a tracked quest. Both players must opt in. It works outside
  combat in regular parties. Sharing stays local when loading profiles.
- **Gear Advisor → Show rating changes in item tooltips** adds crit, hit
  and haste differences with the player's percentage conversion when
  available. Enable item scores as well.
- **Unit Frames → Party dispel markers** identifies known dispel types.
  M means magic, C curse, D disease and P poison. Casting remains manual.
  These options default to off.

### Combat and layout controls

- **Cooldowns** can show a ready interrupt beside the current target's cast.
  Select a tracked spell and click **HUD** to pin or unpin it. The strip
  shows up to six active cooldowns and disappears when all are ready.
- **Nameplate Designer → Aura filters** sets the order for your own effects,
  important spell IDs and dispels. Add IDs in **Workbench → Important casts**.
  The preview uses examples. The client may restrict live effects.
- **Layout Studio** lets you select a frame and right-click a reference.
  Use **Match width**, **Link below reference** and **Gap**. Save the layout
  to retain links. Click **Raid** repeatedly for 40, 10 and 20 player previews.
- **Unit Frames** includes separate health and power text choices with examples.
  Enable **Fit raid to group size** for automatic 10, 20 or 40 slot sizing
  outside combat.

See [the six interface options](https://github.com/Bovahkiin/ForeverSuite/blob/main/docs/UI_COMPARISON.md) for behavior and limits.

- **Leveling & QoL → Show vendor prices by stack in Bags** adds per-item,
  current-stack and full-stack sell values when hovering a stack.
- **Buffs → Show reminders in** limits missing-buff reminders to parties
  and raids or just raids. The default is Always.

Addon authors can use the [plugin API v1](https://github.com/Bovahkiin/ForeverSuite/blob/main/docs/PLUGIN_API.md) to register
tools, contribute palettes and subscribe to lifecycle events.

### Guild Tools

Open **Tools → Guild Tools**, use the Guild roster button or type `/fs guild`.
Choose **New event** and enter a title, realm date, 24-hour realm time and an
optional meeting point. **Copy announcement** opens just these details for
review. Press Ctrl+C and paste the announcement wherever you want to share it.
ForeverSuite sends no messages or invitations and creates no calendar entries.

- **Sign-ups & attendance → Add / edit members** searches the guild roster.
  Select a player and cycle their response, role and attendance separately.
  Clear all three fields to remove the entry. Role totals count players marked
  **Going**.
- **Review current group** lists connected guild members in your party or
  raid. Confirm the preview to mark those players present. Anyone missing
  stays unchanged. If membership changes, rescan before confirming.
- **Raid preparation** checks your own durability, equipped item level, free
  bag slots and carried supplies. Set goals per event and refresh after
  changing gear or bags. Enter a supply quantity of zero to remove it.

DataHub keeps up to 25 events per guild and realm on this account. Each event
supports 100 participants and 40 supply types. Delete an old event to make
room. Switching profiles keeps your events. Guild members do not automatically
receive your plans, attendance, preparation results or private notes.

### Statistics Dashboard

Open **Tools → Statistics Dashboard** or type `/fs stats`. Pick one of six
metrics to compare characters. Bars show each value relative to the highest
value in the filtered results. Search by character or realm to narrow the
list and totals. Click a character for its daily activity or **Compare days**
for account totals by day. Click a day for all six measurements.

The period button cycles through 7, 30 and 90 days and today. **Custom dates**
accepts inclusive UTC dates in YYYY-MM-DD format within the last 90 days.
The optional **Statistics** widget shows today's quest turn-ins for the current
character and opens the full dashboard.

DataHub keeps daily counts locally for up to 50 characters. Recording starts
with this update. Days without recorded activity are omitted. Online time
includes idle time while the addon is loaded. XP comes from QoL, quest
turn-ins and successful boss encounters from game events, and personal
items and money from the enabled Loot Feed categories. These counters
exclude crafting, vendor sales and estimated item prices. Disabled sources
can leave gaps in the totals. Profile exports and session resets leave the
history untouched. Forgetting an alt in Alt Tracker removes its history too.

### Quest route

Click **Route** in the quest tracker or **Suggest route** in the ForeverSuite
quest log. This optional mode numbers the suggested stops. Hover over a quest
heading to see why it appears there. Click a heading to put that quest first.
Use **Clear priority** in the log to return to the suggested order.

The route uses straight-line distances on the current map. Each step starts
at the previous stop. A nearby quest with matching unfinished objective text
can take priority over a slightly closer one. Terrain and travel time can
change the best route. Unmapped quests follow by reported distance, then by
log order. The tracker reuses the previous plan in combat. Turn the route off
to restore your previous sorting preference.

### Share a preset

In **Profiles**, export a community preset with optional name, description,
author and version, or paste a shared preset to review its changed settings.
Imported and exported presets are kept in a local library of up to 40 entries.
Select one to preview its metadata and changes, apply selected sections, or
remove it. Applying over a profile keeps a restorable backup. You can also
import a shared preset from Guided Setup before finishing your setup.

### Test a layout

Open **Move Frames** and choose **Solo**, **Party (5)** or **Raid (40)**.
Party shows four allies alongside your player frame. Raid draws 40 sample
health bars. Red outlines identify overlapping frames. Drag the toolbar
aside if it covers a frame. **Live** returns to the regular editor.
**Save** keeps your changes and **Cancel** returns to the last save.

### Switch profiles automatically

Open **Profiles → Auto-switch**. Choose a saved profile above the rules,
then click an activity to assign it. Repeat the same choice to clear it.
Switch from **All specializations** to the current specialization or talent
group to set an override. Enable automatic switching when ready.

Rules are optional and specific to your character. They cover solo play,
parties, dungeons, raids and PvP. A specialization rule wins over a general
rule. Leaving a matched activity for an unassigned one restores the previous
profile. A manual selection holds until your activity or specialization changes.
Use **Lock profile** to keep it across changes, or **Resume rules** to end a
manual override. Changes wait until combat, editing or vendor work has finished.

### Combat History

Open **Combat → History** or type `/fs history`. The list shows group DPS,
HPS, interrupts and deaths after combat. Select a boss pull to see its change
from the previous recorded attempt on the same difficulty. **Bosses only**
filters the list. Hover over a fight to see the date and comparison.

**Combat settings → Fights to keep** defaults to 20 per character. Choose
10, 20 or 50, or choose 0 to pause recording. Lowering a nonzero limit
discards older entries. **Clear history** asks for a second click and only
clears this character's saved summaries. They stay in DataHub across profile
changes and are excluded from exports. The live report's metric, session
and character filters do not affect these group totals.

### Performance Monitoring

Open **Browse all tools → Performance** or type `/fs monitor`.
**Capture snapshot** shows FPS, ForeverSuite memory, recent CPU time per frame
and the session CPU peak when available. `/fs perf Raid prep` saves a named
snapshot and `/fs perf` prints the last six snapshots in chat.

Choose **Measure 30 seconds** before a pull. You can close the window and
return later. **Module results** shows start and end snapshots, average and
lowest sampled FPS, and a sortable list of timed module calls. Hover over a
row for average and slowest call times. The latest run stays until reload.

Timing adds overhead and is off by default. It covers selected update methods,
with nested work counted once under the outer call. Heap changes estimate the
net change in shared Lua memory during those calls. Garbage collection can
make them negative. Only addon snapshots show ForeverSuite's memory usage.
Memory scans are skipped in combat. A dash means a reading was unavailable.

### Online presets

Open **Quick Links → Online presets** or **Profiles → Online presets**.
The [ForeverSuite Discord](https://discord.gg/wmBcax2bvJ) hosts presets in
**Community & Support → [#presets](https://discord.com/channels/1571494973394649169/1585879031465910394)**.
Use **Select #presets link** and Ctrl+C to copy the channel address. New
members can use **Select invite** to join the server first.

- **Browse** the channel or search for `ForeverSuitePreset`. Paste a complete
  preset post or its FS1 line into Online presets and click **Preview**.
  For the starter presets, reveal the spoiler and copy the line from the text file.
  Check the name, version and changes. Select the sections you want and
  click **Apply**. Layout replaces supported HUD positions and grid snapping.
  Other window positions stay local.
- **Share** your current theme and HUD layout by entering a public name and
  a version such as `1.0`. Click **Prepare Discord post**, then **Select post**
  and Ctrl+C. Paste in **#presets** and review before sending. Give updates
  their own version. If Discord offers to attach a long post as a text file,
  add `ForeverSuitePreset`, the name and version to the accompanying message.
  Recipients can paste the file contents into Online presets.

Presets adjust to your resolution and UI scale. The addon fits HUD frames
around visible game bars when it can read their positions. Changes made in
combat take effect after combat. Use **Move Frames** to fine-tune your layout.

Only the public name, version, theme, snap setting, reference canvas dimensions
and supported HUD positions and scales are shared. Your profile name, notes, character records and lists
stay local. A regular **Export layout & settings** can include personal lists.
Use **Prepare Discord post** for **#presets**. The addon sends nothing automatically.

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

## Gear Advisor

Open **Gear Advisor → Gear check** or type `/fs gearcheck`. The first rows
flag empty slots, empty sockets and common enchant slots with no detected
permanent enchant. Hover over a row for gem names and enchant details. Check
item eligibility before buying an enchant. The off hand and ranged slots are
optional. Missing item information is flagged separately.

Set rows count equipped pieces and show the next bonus threshold when the
client exposes it in readable tooltip text. Hover for the effects. Upgrade
rows and item tooltips warn when a higher stat score would replace a piece
of a different set. Check the effect before swapping. Use **View** to return
to Upgrades. Set bonuses and procs remain outside the stat score.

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

### Dungeon summaries

Open **Loot Feed → History → Dungeon runs**, choose **Dungeon loot** in
Tools or type `/fs lootfeed runs`. Select a run for quantities, price sources
and estimated values. **Unpriced only** lists missing prices. **Refresh prices**
recalculates the selected run with your current price setting.

**Dungeon summaries** is on by default. It counts enabled item and money
categories from personal loot messages, even when quality or combat display
filters hide them. Crafts and party members' drops are excluded. The summary
appears in your chat after a supported completion event or when you leave
the dungeon. Late drops update the total on exit. Estimates include looted
money and priced items before fees. Unpriced items are counted separately.

The current visit and five recent runs stay available until reload. Leaving
the instance ends a visit. Each visit keeps up to 120 distinct item links.
Additional quantities are counted as unpriced and the list is marked partial.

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
| Guild / Contacts | Event planning, sign-ups, attendance, raid preparation, private notes, favorites, roster search, recent groups, whispers and invitations. |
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
| Social & profiles | Chat tools, Guild Tools, private guild notes, optional group history, profile import/export, backups and settings undo. |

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
character for professions and bag totals. Use **Show record** to see bags,
equipment, professions, faction standings, watched progress and an achievement
summary with points. **Record character** updates readable sections for the
character you are playing. Each section retains its own recording date.
Achievement totals cover the entries scanned by Legacy Challenges.
Existing Character stock shortcuts and records still work.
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

## Showcase

These in-game captures show the Emerald Dream theme. The sidebar in the
captures predates the five new Quick Links. Loot Feed uses its built-in demo.

![Four HUD styles with their minimap frames and navigation arrows](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/06-themed-hud.png)

### Control Center

Keep frequently used tools on your home screen, with separate buttons to open
each tool or its settings.

![Control Center with pinned tools and Tools, Settings, Modules and Profiles tabs](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/01-control-center.png)

<details>
<summary>Guided Setup and module settings</summary>

![Preview a theme and layout before finishing Guided Setup](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/07-setup.png)

![Enable individual modules and open their settings](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/08-module-enable-disable-settings.png)

</details>

<details>
<summary>Vault inventory</summary>

![Vault groups equipment, ammo and crafting materials by category](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/02-bags-and-bank.png)

</details>

<details>
<summary>Talent Advisor and Gear Planner</summary>

![Talent trees with highlights for the next point, planned ranks and matched ranks](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/03-talent-advisor.png)

![Gear Planner recommends equipment by level, slot and build](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/09-gearplanner-bis-for-lvl.png)

</details>

<details>
<summary>Loot Feed</summary>

![Loot Feed demo with sample item, money, currency, reputation and profession entries](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/04-loot-feed.png)

</details>

<details>
<summary>Quest tracking</summary>

![Quest Objectives shows progress, distances and map shortcuts](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/05-quest-navigation.png)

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
| `/fs guild` | Plan guild events, manage attendance and check raid preparation. |
| `/fs guildprofiles` | Share selected profile sections and review incoming guild codes. |
| `/fs themes` | Browse, create, preview and install community palettes. |
| `/fs stats` | Compare characters and daily activity in the Statistics Dashboard. |
| `/fs gearcheck` | Check equipped sets, gems and enchants. |
| `/fs lootfeed` | Preview Loot Feed (`/fs lootfeed history`, `/fs lootfeed settings`). |
| `/fs lootfeed runs` | Review dungeon loot, estimated proceeds and missing prices. |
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
- [Roadmap](https://github.com/Bovahkiin/ForeverSuite/blob/main/ROADMAP.md) — completed development cycle.
- [In-game test checklist](https://github.com/Bovahkiin/ForeverSuite/blob/main/IN_GAME_TEST.md) — checks for testers.
- [GitHub update instructions](https://github.com/Bovahkiin/ForeverSuite/blob/main/GITHUB_UPDATES.md) — publishing information for maintainers.

Created by **DeluxiZ**, with AI-assisted development and Blender-rendered theme
assets. Licensed under the [MIT License](https://github.com/Bovahkiin/ForeverSuite/blob/main/LICENSE). Third-party credits and asset
licenses are listed in [COPYRIGHT.txt](https://github.com/Bovahkiin/ForeverSuite/blob/main/COPYRIGHT.txt).

ForeverSuite is a community project and is not affiliated with Blizzard Entertainment.
