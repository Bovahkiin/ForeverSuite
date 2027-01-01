# 2.0.2 - 2027-01-01

ForeverSuite 2.0.2 for WoW Forever makes it easier to plan upgrades and switch routes without losing your stops.

- Gear Planner shows scan progress and updates rankings as item details arrive. Global Search picks up newly loaded item names while you type.
- Searching, sorting and paging through bags reuse the inventory view. Selling an item still checks current contents, locks and protection rules.
- Quest navigation shares map lookups within each update. Raid frames combine repeated roster updates while keeping health and power changes immediate.
- Before replacing an unsaved waypoint queue, choose **Save & switch**, **Replace** or **Cancel**.
- Profession plans show how many materials count from other characters on your realm and how old the records are. Check the tooltip before transferring items.
- Alt Tracker shows confirmed daily and weekly quest turn-ins for the current reset. Missing records stay marked as unknown.
- Use **Join Discord** at the bottom of the Control Center to copy the community invite.
- The setup, beginner, About and away screens now use the current ForeverSuite logo.

Update all four addon folders together. Open the Control Center with `/fs`. Your profiles and character progress continue to use the same saved data.

# 2.0.1 - 2027-01-01

ForeverSuite 2.0.1 for WoW Forever improves gear planning and brings the gear and profession catalogs up to date.

- Gear Planner now recovers when item details arrive late, including after a level change or after you reopen the planner or re-enable Gear Advisor.
- Find eight more gear items and 32 new item sources. Bosses, vendors and trainers now use English names. Duplicate sources listed under different languages have been combined.
- Find Tannysa in Stormwind for all four Herbalism ranks. Four other trainer locations have been updated.
- Chat filters no longer keep the sender and message text to detect duplicates. Support reports omit free-form details from blocked actions.
- The optional settings transfer tool rejects conflicting keys and invalid values before preparing a file. The English player guides now match the controls in the addon.

Update all four addon folders together. Your profiles and character guide progress use the same storage as 2.0.0. Open the Control Center with `/fs`.

# 2.0.0 - 2026-12-31

ForeverSuite 2.0 for WoW Forever. Install ForeverSuite, ForeverSuite_GearData, ForeverSuite_ProfessionData and ForeverSuite_GuideData together. Open the Control Center with /fs. Back up your settings before upgrading. Version 1.0.30 and 2.0 use the same account storage.

- Browse 75 tools, preview 158 gathering routes and configure modules in the Control Center.
- Imported merchant automation needs explicit approval. Local item safeguards and reserves are preserved.
- Full checklists and oversized imports are rejected before changes. Personal lists that cannot fit during an upgrade are kept for recovery with /fs restore lists.
- Undo preserves unrelated recovered records. Disable All includes modules paused by conflicts.
- Shared module updates and route drawing avoid duplicate work.

# 1.0.30 - 2026-12-25

## Layouts, themes and profiles

- Move multiple frames together in **Layout Studio**, align edges, enter coordinates and undo or redo edits. Set **Smart Visibility** rules per profile with `/fs visibility`.
- Preview colors, opacity, borders, backgrounds and fonts in **Theme Editor** with `/fs theme`.
- Create, compare and restore the five latest profile backups with `/fs backups`. Updates and major settings changes create restore points automatically. Personal lists stay separate.

## Raids, dungeons and performance

- Check readiness with `/fs assistant`, configure threat colors and important casts in **Smart Nameplates**, review **Death Recap** and track dungeon progress per character.
- Unit frames skip redundant health, power and range updates during combat. Nameplates return to the native display when their unit token is restricted. **Dynamic Performance Mode** can reduce background work during raids, combat or sustained low FPS.
- Run `/fs memory` to inspect module data and shared Lua heap changes. Measurements are optional and cannot determine retained memory per module.

## Planning and everyday tools

- Compare gear sets, set stat caps and track sources with **Gear Advisor** and **Smart Farming**. Compare talent builds side by side and inspect gold, equipment, bank stock and lockouts in **Alt Manager**.
- Find duplicates and stack space with **Inventory Intelligence**. Enable **Smart Tooltips** for crafting, wishlist and saved character information. Crafting tooltips reuse prebuilt lines to reduce memory use.
- Use `/fs quick`, `/fs search` and `/fs notifications` to change settings, find tools and review grouped alerts. `/fs afk` opens a quiet clock. The welcome line can show an update from local WowUp data.

## WoW Forever data

- Updated professions to build 1.60.1.71619 with **172 trainers and 2,433 recipes**. Added seven recipes and excluded 31 leveling suggestions with incomplete quantities or no skill-up window.
- Corrected gathering skill recommendations for Rich Thorium and high-level herbs. Rechecked 76 talent builds and 3,543 gear items against their sources.

# 1.0.29 - 2026-12-25

## Layouts and profiles

- Preview solo, party and 10, 20 or 40-player raids in **Layout Studio**. Check overlaps, match frame widths and link HUD frames with a saved gap. Presets adapt to resolution and UI scale.
- Switch profiles automatically by activity. Find community presets in the ForeverSuite Discord **#presets** channel, preview incoming layouts and review guild transfers before applying them.
- Choose health and power text formats. Optional automatic raid sizing waits for combat to end before changing the layout.

## Combat and performance

- Fixed the **Weapon Swing Timer** on WoW Forever. Main hand, off hand and ranged timers now follow actual weapon use. Empty slots, shields and inactive weapons leave no idle bars. Preview samples are available without attacking.
- Pin up to six spells from **Cooldowns** to a strip that disappears when idle. Enable a ready interrupt icon on the current target, optional party dispel markers and ordered filters for readable nameplate effects.
- Review encounters in **Combat History**, compare sessions in **Statistics** and use **Performance Monitoring** to investigate expensive module activity.

- Raid roster updates reuse existing frame positions when the layout size stays the same. Swing timers cache weapon types and skip inactive bars. Changes to spell usability no longer rebuild the cooldown list.

## Talent and gear updates

- Refreshed all 76 **Icy Veins** builds. Protection Warrior leveling now ends with Piercing Howl. The raid allocation also changed. Personal builds from 1.0.28 remain compatible.
- **Gear Planner** now covers 3,543 items (+1,148) and 6,064 source links through WoW Forever build 1.60.1.71619. It keeps six recommendations per slot and builds source labels only when needed. Item stats still come from the game.

## Everyday tools

- Explore the updated **Control Center**, Quick Links, **Gear Advisor** equipment checks and rating comparisons, and **Loot Feed** run summaries.
- Plan quest routes and optionally share objective counts with other opted-in party members outside combat. Check stack vendor prices in Bags and limit buff reminders to groups or raids.
- Plan guild events, attendance and preparation. Community themes, a module translation catalog and the versioned plugin API are also available.

# 1.0.28 - 2026-12-21

- Replaced the 11 legacy visual themes with 4 bespoke transparent-alpha RGBA themes (**Celestial Titan** [default], **Void Forge**, **Emerald Dream**, and **Die-Hard Minimalist**) while keeping **Legacy** as a fallback option, with flush single-border 9-slice framing, centered top crests on major windows, matching round minimap rings with compass markers, repacked menu icon palettes, and automatic migration for saved profiles using retired theme names.
- Unified **Player**, **Target / Enemy**, **Target of Target**, **Focus**, and **Pet** unit frames in one consistent themed bar layout (class-colored health bar, outlined white name top-left, level top-right, total health and health % bottom-left inside the health bar, Mana/Energy/Rage totals centered inside the power bar, the custom `Assets/ZZZicon.png` rested icon while resting, and a crisp crossed-swords **in-combat badge** on the player frame; Pet and Target of Target share a compact symmetrical 0.75× scale).
- Upgraded the **Experience Bar** to a larger themed top-center bar displaying `XP % | accumulated / needed (rested)` directly inside the bar alongside the leading-edge glow, quarter progress ticks, rested overlay, XP gain pulse, level-up flash, **session XP/hr and estimated time-to-level** in the hover tooltip, and automatic **watched Reputation** tracking at max level.
- Overhauled **Layout Preset** and **Setup** previews to closely match the live ForeverSuite HUD, embedded a live **Theme Picker** directly inside the Control Center (`Theme:` button with color swatches and instant apply), added a **Mirror player / target** button to **Move Frames**, improved themed **Chat** panels and enclosing **Action Bar** trays across all 4 themes, and prevented `MinimapButtons` from collecting ForeverSuite buttons.
- Refreshed **Talent Advisor** builds and stat priorities from Icy Veins to **2026-12-20** (catalog `71427-116dcc74`, 76 builds across all 9 classes). Selecting a build now automatically updates **Gear Advisor**, tooltips, and **Gear Planner** with that build's Icy Veins stat priority weights (while preserving Custom scales).
- Expanded **Gathering helper** with an on-demand preset database in `ForeverSuite_ProfessionData` (100+ routes across **Mining**, **Herbalism**, **Skinning**, and **Fishing** for skill tiers 1–300, loaded only when needed), a profession training popup, resource-specific World Map node icons (`Nodes:`), a one-click **Zone route** button that draws a connecting route loop between nodes, and a toggleable **Minimap** overlay (`Minimap: On/Off` on the World Map toolbar and Map settings) showing circle-clipped route lines and gathering node icons on the minimap.
- Added an optional toggleable **Weapon Swing Timer** (`Combat` settings, off by default) displaying themed **Main Hand** and **Ranged** swing bars, movable in Move Frames and using zero idle CPU out of combat.

# 1.0.27 - 2026-12-20

- Unified the Control Center: all module settings, More options panels, Text & Fonts, Other addons, Find a setting, Help with layout, Character Overview, Patch Log, Credits, and inline Profiles Export/Import now open right inside the Control Center instead of spawning extra popup windows, with duplicate and all-caps titles cleaned up across the addon.
- Added inline **Export layout & settings** and **Import layout & settings** in the Control Center **Profiles** tab with a live visual UI layout preview, **Select all** review toggle, and **Type profile name** input; exported strings work directly in Profiles and in Setup's **Import community preset** option.
- Raid frames now use the compact unit frame style with health percentage, compact value, class colors, thin 2px power bar without overlapping power text, and compact tank, healer and DPS role icons.
- Added **Reputation Tracker** to Tools and DataHub: browse live faction standings with All, Watched, Exalted and In progress filters, record snapshots to DataHub, and switch between saved alt snapshots.
- Added **Legacy Challenges** (Achievement Tracker) to Tools and DataHub: browse available client achievements and Forever Legacy Challenges with Legacy, In progress and Completed filters, criteria progress, details view, and saved account summaries.
- Added localisation foundation (`FS:RegisterLocale`, `FS:Tr`, `GetLocale()` detection with automatic `enUS` fallback) and extracted Control Center strings to `Localization/enUS.lua`.
- Performance pass: reused map navigation vectors and cached arrival deltas, skipped redundant quest pin re-clustering when pin coordinates are unchanged, skipped hidden Bags window refreshes on `BAG_UPDATE_DELAYED`, and routed non-mutating UI navigation clicks through lightweight `FS:NavigateAction`.
- Updated stale Quartermaster and Satchels storage descriptions and restored offline regression coverage for all five Bags storage layouts (`Vault`, `Field Kit`, `Quartermaster`, `Ledger`, `Satchels`).

# 1.0.26 - 2026-12-20

- Player frame now shows a theme-styled rested icon instead of ZZZ text while resting.
- Party frames now display tank, healer and DPS role icons next to member names when roles are assigned.
- Bags' **Deposit materials** button now also works at a guild bank, moving tradable crafting materials into the active tab while skipping soulbound items, class spell reagents, totems, and quest items, and opens Bags beside the bank or guild bank.
- Compact auction price cache (DataHub v2): auction prices now store a single signed number per item with one scan timestamp per scope, reducing SavedVariables size and memory usage with automatic migration and backup from v1.
- Buttons and module cards in the Control Center and settings windows now respond reliably on the first click, even when the client reports only the mouse press or release, without double-firing toggles or stacking duplicate flashes.
- Hardened combat safety for protected Blizzard frames (key-binding capture release, native mouse suppression hooks, and docked context panels) to prevent `ADDON_ACTION_BLOCKED` taint during combat.
- Removed the bundled Arial Bold font in favour of built-in WoW client fonts and included companion `DATA_SOURCES.md` CC BY 4.0 attribution files in release packages.
- Fixed Auction House replicate scan 0-based indexing, `Deposit materials` skipping class spell reagents and verifying bank state, raid frame power-text overlap, Loot Feed chat filter recovery after combat, Gear Advisor comparison tooltips, duplicate important-cast alerts, and `Compatibility` snooze state after clicking Apply.
- Hardened profile/community-preset import normalization, selective import handling, read-only database reset protection, and startup initialization order (`Hub` before database normalization).
- Reduced idle UI and module polling overhead and converted native window registries to weak-keyed caches.

# 1.0.25 - 2026-12-16

- New Control Center: Tools, Settings, Modules and Profiles are scrolling sections in a sidebar, with shortcuts to Setup, Quick Tour, Layout Presets, Patch Log and Credits.
- Search filters tools and module cards at the same time.
- The Quick Tour now has four steps.
- Layout Presets shows a more detailed preview, has a working Back button, and includes the Edit Mode action bar layout when the game supports it.
- With large text, module cards and the module filter button no longer overlap or cut off their text.
- Fixed an "action blocked" error when applying a profile or nameplate setting. The game now asks you to confirm a reload instead of reloading straight away.
- Bag items you cannot sell as junk show "Protected:" with the reason in their tooltip.
- /fs diag opens a window with the support report, so you can select and copy it.
- Talent Advisor: the talent catalog and guide builds are refreshed to the current WoW Forever version.
- Internal: the removed-features check runs in CI, so references to removed features fail the build.

# 1.0.24 - 2026-12-09

- Move Frames: the damage meter can now be moved.
- Layout Studio: the chat window can be moved, and an "Action bars: Edit Mode" button opens the action bar layout in Edit Mode. The toolbar no longer covers the experience bar.
- Small frames such as the clock keep their move handle above the frame, so the frame stays visible.
- The ForeverSuite map coordinates are removed. Blizzard's own coordinates are used instead.
- Nameplates: the aura icon settings are removed, because the game does not allow addons to read them. The default preset is called Normal.
- Type /fs diag to print a short support report you can paste into Discord.
- Internal: the version is read from the .toc, the retired bank code is removed, and auction price reads use shared helpers.

# 1.0.23 - 2026-12-08

- The cast bar under the target and focus frames is as wide as the frame, and shows the remaining cast time on the right.
- A ZZZ indicator appears on the player frame while you are resting in an inn or city, in the colour of your active theme.
- The addon version is read from the .toc file, so the version shown in game always matches the release.
- Internal: the retired bank window code and its leftover options are removed.

# 1.0.22 - 2026-12-07

- Unit frames: target and focus are compact, with the health percentage large on the right and the absolute value below it. The health bar matches the player frame.
- Party frames show a class icon next to the name, with the name in class colour and the same compact layout as target.
- Player frame: the portrait is removed and the bars use the full width.
- Unit frames no longer show the decorative theme border, the portrait ring or the thick corner pieces. Thin edges stay.
- Health and power text is drawn on the bars: health bottom left under the name, power centred on its bar.
- Bank visits open the Bags window beside the original bank. The original bank stays as Blizzard shows it.
- Deposit materials moves crafting materials from your bags into the open bank in one click. Totems and miscellaneous items stay in your bags.
- Protect gear toggle in the Bags toolbar.
- The tools menu opens upward when its button is in the lower half of the screen, so it stays on screen.
- The ForeverSuite bank window and the "Use ForeverSuite bank" option are retired.

# 1.0.21 - 2026-12-06

- Replaces the old standalone bank view with the ForeverSuite bags window beside the original bank. Bags and Bank can now remain visible together, and the game-owned bank controls stay available.
- Adds a Deposit materials button to Bags while a bank is open. It deposits crafting materials in bounded batches and excludes quest items and totems.
- Adds bank tab purchase guidance to the retained bank controls. The next-tab cost is shown when available, and purchases remain in the Blizzard bank window as required by the client.
- Keeps context menus on screen when their launcher is in the lower half of the window.
- Adds `/fs bankapi` as a read-only bank API and popup diagnostic for supported-client troubleshooting.

# 1.0.20 - 2026-12-06

- Adds a bank-slot purchase control to the replacement bank when the client supports it. The next-slot cost is shown, and purchases still require the game's confirmation dialog.
- Clarifies that only Quartermaster opens Bags and Bank side by side; other layouts switch panes with the header buttons.

# 1.0.19 - 2026-12-05

- Community preset exports include bounded setup metadata. Imports save up to 40 presets in a browsable Profile Center library, reuse section review, preserve private player data and restorable backups, and can be previewed or removed locally.
- Guided Setup previews layout, theme, text, modules, bags and supported navigation/nameplate choices, then applies the staged setup together.

# 1.0.18 - 2026-12-05

- Keeps personal lists with your character instead of each profile: guild favorites, guild notes, wishlists, checklists, routes, the waypoint queue and run history no longer change when you switch profiles.
- Profile exports keep their wishlists, checklists and routes. Private notes, run notes, encounter loot, recent groups and gathering history are still left out.
- Importing a profile merges its personal lists into yours instead of replacing them, and the imported profile itself never stores them.
- Upgrading settings moves personal lists out of every saved profile into one shared copy. The previous per-profile copies are kept, and `/fs restore lists` adds them back if anything is missing.
- Discord release announcements mention everyone only for minor releases such as 1.1.0 by default. Patch releases are announced without the ping.

# 1.0.17 - 2026-12-05

- Reduces the addon download size by about 84 percent: every runtime texture is now a compressed PNG instead of an uncompressed TGA file, with no visual change.
- Speeds up the offline check harness that validates changes before each release.

# 1.0.16 - 2026-11-29

- Fixes the Vault inventory layout so the category sidebar stops above item details and page controls, even with large text or merchant actions visible.
- Adds a refreshed project gallery featuring the Control Center, inventory layouts, Talent Advisor, Loot Feed, quest navigation and the themed HUD.

# 1.0.15 - 2026-11-28

- Adds five layouts for Bags and Bank: Vault groups items by category, Field Kit uses a compact grid, Quartermaster groups key supplies, Ledger shows a list and Satchels displays separate collapsible bags or bank tabs. Preview a layout in Guided Setup or switch from the inventory toolbar. Satchels is the default when no layout is selected.
- Gives Bags and Bank a shared toolbar and theme colors. Use search and filters to find items, then inspect the selected item from the same window.
- Matches shared borders, buttons and accents to the active theme across Control Center, chat, the quest tracker, clock, gear indicator, unit frames and damage meter. Chat defaults to Theme and still offers fixed border colors.
- Applies theme colors to both the round and Dark Fantasy square minimap, including its title, coordinates and native header controls.
- Gives the XP bar a glow that builds toward the next level, a short highlight for XP gains and a pulse on level-up. Rested XP remains visible as a separate tint.
- Moves the ForeverSuite launcher clear of the original vendor and trainer controls. It docks to the side where space allows and above the window when needed.
- Makes pinned tools more compact in Control Center. Hover an Open button for its description, or browse All Tools for the full list.
- Adds Continue playing for queued waypoints, the selected Talent Advisor build and Auction House shopping goals. The shortcuts appear when there is something to open and respect disabled modules.
- Adds performance snapshots on demand. Use `/fs perf Busy city` to capture recent addon CPU time per frame, the session CPU peak, addon memory and FPS where the client exposes them. Use `/fs perf` to review up to six snapshots and the duration of ForeverSuite's initialization callback.
- Skips redundant updates to the clock text and avoids reading menu geometry when there is no native damage meter to avoid.
- Shows one Mail tools menu in the Inbox header strip and keeps the Inbox and Send Mail tab labels within their native buttons.

# 1.0.14 - 2026-11-25

- Adds Loot Feed: compact, themed notifications for your items, looted money, currencies, reputation gains and profession skill-ups. Repeated gains combine briefly; hover for details and pause fading, click an item link, or right-click to dismiss.
- Shows available character item counts, currency totals and caps, reputation progress and skill ranks. Unknown client information is left unknown. Current currency updates refresh context without duplicating the original gain.
- Item values can use cached ForeverSuite unit prices, Auctionator, TSM DBMarket or vendor sell value. Automatic mode labels the provider and falls back when data is unavailable; it never starts a scan. Masque can optionally skin item icons while the surrounding feed keeps ForeverSuite styling. The feed also works independently alongside ElvUI.
- Open a preview with `/fs lootfeed`, settings with `/fs lootfeed settings`, or session history with `/fs lootfeed history`. History and Settings are also in the feed header; Loot tools includes feed shortcuts. Drag the header or use Move Frames to position it.
- Configure categories, quality, crafted items, character counts, values, duration, visible rows, width, text size, direction, hover interaction and combat display. Optional chat filtering hides only recognized messages the feed can display. Other players' loot, unsupported formats, filtered qualities, unresolved item quality and overflow remain in chat. Existing Loot history and roll actions stay independent.
- Feed frames are created on demand and pooled, with at most seven visible rows, forty queued entries, twenty pending item lookups and sixty session-history entries. The feed's animation update stops when empty; session entries are not saved in settings or profiles.
- Moves the native merchant window's ForeverSuite launcher to a separate clamped row below it, outside clipped native content. It follows merchant scaling and hides with the window and its menu.

# 1.0.13 - 2026-11-23

- Fixes the startup and `/reload` Lua error in `IsModuleEnabled` introduced in 1.0.12. Minimap styling now waits until saved settings and addon initialization are ready before handling load events.
- Keeps normal minimap updates after initialization, including when another addon loads or combat ends. Existing settings and profiles are preserved.

# 1.0.12 - 2026-11-23

- Fixes overlapping artwork on the chat social button, including when native Quick Join animations change icon alpha. The themed icon leaves room for the native counters; notifications, click actions and tooltips remain intact, and disabling button styling restores the native layers.
- Tracking, Calendar and Addon Compartment share a compact minimap control bar, themed symbols and Dark Fantasy styling. The bar stays near the title when space permits, moves beside it near the screen edge, and uses a lower fallback on narrow layouts. Native menus, calendar notifications and the addon count remain functional; disabling Map restores native geometry and artwork.
- Fixes Guild opening errors caused by treating native HTML information panels as plain text. Rich-text fonts and links remain client-owned across opening, deferred placement and discovery refreshes.
- Adds screen-specific tool menus to Character, crafting, Auction House, map, mailbox, guild, friends, spellbook, loot and supported game windows. Existing standalone tools and Control Center shortcuts remain available.
- Related tools stay attached to their source screen, using compact five-row lists and a drawer on narrow layouts. Refreshes keep the group together; closing a source screen closes its attached tools. Forms return to their original context.
- Character tools group Gear Advisor, Gear Planner, Wishlist, Alt Tracker and Character Overview. Middle-click an equipment slot to filter Gear Planner by that slot; normal equipment input is preserved.
- Bags and bank offer selected-item planning for checklists, shared AH shopping goals, gear goals and junk-sale protection. Bank selection never falls back to a stale bag selection.
- Crafting tools use the native selected recipe when exposed by the client, with materials, recorded alt stock, skill-ups, costs, recipe sources, level routes and trainer information.
- Map tools group pins, routes, queued stops, gathering runs and rare history. The map Routes button keeps its map open. Right-click quest headings for navigation, queue and stop actions.
- Guild and Contacts expose notes, favorites, roster search, recent groups, whispers and invitations. Supported native guild selection focuses the corresponding private-note record.
- Spellbook tools track the last hovered spell without typing its ID. A labeled Chat tools menu above the tabs exposes history and keywords; the XP bar opens its leveling report. Edit Mode exposes quick binding, mouseover and idle opacity.
- Guild keeps native tab spacing, compact text and input handlers. Tab changes preserve the window position synchronously; opening does not wait for a deferred fade. Hidden pages are styled when shown, and one tree traversal replaces the former duplicate passes. Member tools uses its own row below the window.
- Bag tools and Plan item replace ambiguous ellipsis buttons. Meter reports use a separate lower corner instead of overlapping the native header. Talent Advisor sits beside ForeverSuite in the title bar, and talent Search options have a visible arrow and explanation.
- The map shortcut bar is centered below the windowed map and moves to the bottom left on the maximized map. Switching modes and resizing update the position without moving the map or its coordinates.
- Control Center and native windows use continuous themed surfaces, subtle artwork and clearer accents. Fixes black inset rectangles from mismatched nine-slice opacity and the black header caused by multiplying dark gradient colors. Native buttons and dropdowns share the button skin and show one caret.
- Tool cards retain their colored rails, primary actions, layout and scrolling. Professions uses one page background, subtle section dividers and a ForeverSuite watermark instead of five large nested boxes.
- Right-click the addon tray button to manage or rescan icons. The minimap menu now includes Notifications.
- Panels are created lazily and discovery is event driven, with no new background update loop. Unsupported selections fall back to existing tool lists.
- Fixes the self-anchor error when directly dragging Workbench and other shared tool windows. Separate Layout Studio mover handles still follow their target normally.

# 1.0.11 - 2026-11-22

- Adds Alt Tracker to All Tools, replacing the Character stock view while preserving saved shortcuts. Lists every known character, including characters with identity data only, with level, class, realm, last-seen time and recorded gear, professions and bags.
- Search alts by name, realm, class or faction and sort by name, level or last recorded snapshot. Record the current character without enabling Bags. Removing a record now asks for confirmation and rechecks whether the record changed.
- Adds Scan all directly to the native auction window. Uses the client's whole-house replication request, processes listings in small batches and caches minimum buyout prices per item. The server limits repeat scans; ForeverSuite waits 15 minutes between requests per realm/faction.
- Item tooltips show cached AH prices outside the auction house, with observation age and a clear distinction between unit prices and lowest-listing observations. Prices are historical observations, not guaranteed sale values.
- Enchanters can enable an approximate disenchant material-value range for supported uncommon and rare equipment. Uses cached unit prices for every required material; missing prices remain unknown. Special items, random yields, market changes and fees can change the result. This is not a simulated average or an automatic sell/disenchant recommendation.
- Auction prices now live in the account-wide DataHub, separate from UI profile exports. Existing profile observations migrate on use. The cache keeps at most 20,000 item prices per realm/faction; full scans above that limit stop without saving a partial cache. Closing the AH, entering combat, changing settings or disabling the module cancels the scan and preserves previous prices.
- Adds a gold quest marker beside nameplate health bars for needed kill objectives and quest-item droppers exposed by the client. Uses your own quest tooltip objectives where available, hides completed objectives, refreshes on quest-log changes and clears recycled plates. Toggle in Nameplates designer > Text. Unknown quest relationships are not guessed from NPC names.
- New scan work runs only on request and in bounded batches. Quest tooltip checks are cached per visible unit and quest revision; neither feature adds a continuous background loop.

# 1.0.10 - 2026-11-22

- Adds Talent Advisor with 73 attributed guide build variants for all nine WoW Forever classes, checked against the current talent catalog. Open it from All Tools or with `/fs talents`.
- Compare committed talents with a selected plan, see the next legal point, inspect the three talent trees and follow a point-by-point plan. Edit and save variations, mark flexible choices, and inspect active talent abilities.
- Adds a Talent Advisor button beside the primary/secondary tabs in the game Talents screen. The selected plan highlights native talents: gold for the next legal point, blue for planned ranks, green for matched ranks and purple for flexible choices. Planned-rank badges leave the game's talent buttons and learned-rank text intact. Pending changes pause next-point guidance; inspecting another character hides the highlights.
- Keeps the Talent Advisor shortcut above the native talent canvas input layers, with explicit mouse input and visibility tied to the Talents tab.
- Link Gear Advisor's Auto mode to the selected build's starter role scale. Custom and manually selected scales remain available. PvE stat references are informational; scores do not simulate builds, stat caps or special effects.
- Save personal builds and import or share community builds through bounded data-only codes. Builds and combined build/gear profiles live in the account-wide DataHub library, separate from UI profile exports.
- Build profiles can optionally include frame positions, show a confirmation before loading and retain one undo point. Loading a plan never spends or resets learned talents.
- Adds a themed Train all button beside Train in class, pet and profession trainer windows. Review the total coin cost before purchasing available lessons. No Control Center visit is needed.
- Bulk training excludes unknown costs, talent-point costs and profession-slot costs, and stops when the trainer closes, combat starts, prices change or a request cannot be confirmed.
- Talent Advisor expands only the current class's catalog, refreshes on relevant events and caches unchanged gear scales. Neither new feature runs an ongoing background update loop.
- Nameplates distinguish hostile NPCs from neutral NPCs you can attack. Neutral NPCs use yellow by default; existing hostile and friendly colors are preserved. Adjust all three in the designer's Colors tab and cycle reaction previews. Optional aggro and player class colors retain precedence.

# 1.0.9 - 2026-11-22

- Adds DataHub, a separate account-wide character database. Existing Character stock records are imported once, while the original stock database is kept intact.
- Records your character's name, realm, level, class, faction and last-seen time at login, level-up and logout. Bags, equipment and professions retain their own recorded snapshots and update times.
- Character stock and profession material checks now read from DataHub. Automatic identity records do not create a misleading recorded-stock reminder.
- Adds versioned migrations for settings, profiles and separate saved-data stores, with rollback and backups for upgrades.
- Protects newer or failed saved-data formats from writes, blocks unsafe profile loads and prevents deletion of read-only character records.
- Uses each module's settings key consistently when enabling, disabling, searching or resetting modules, and normalizes each module once during database loading.

# 1.0.8 - 2026-11-19

- Minimap frames now follow all eleven ForeverSuite themes, with individual Blender-rendered borders and matching header accents.
- Adds an optional Dark Fantasy minimap style with a square map, iron-and-bronze frame and dark red accents. Choose it in Map settings. Switching back restores the original map mask and launcher shape.
- Fixes terrain disappearing after switching back from Dark Fantasy on WoW Forever. Restores the client's round mask atlas and reapplies square mode after native rotation updates, without repeatedly resetting an unchanged mask.
- Improves Guild & Communities with consistent panels, simpler member rows, themed navigation icons and fewer decorative layers. Class colors, chat content and native actions are preserved.
- Prepares supported native windows before revealing them and closes the previous window immediately, preventing the original Guild window from flashing behind another screen.
- Refreshes the README, banner and actual in-game previews. Support, bug reports and suggestions now point to Discord.

# 1.0.7 - 2026-11-18

- Reworks first-run Guided Setup into four steps for theme, layout, play style and review. See the update notes once after installing a new version.
- New players can start the ForeverSuite Tour or go directly to Guided Setup.
- The redesigned Control Center has dedicated Tools, Settings, Modules and Profiles tabs. All Tools explains each shortcut and lets you pin it directly to your home screen. Pins are saved with your profile.
- Tool windows now use compact layouts, labeled fields, short summaries and useful empty states. Selection-only actions are disabled until an entry is selected. Additional explanations are available in tooltips.
- Tools such as Rare sightings, Run Notes and the route tools open their own relevant preferences from All Tools.
- Fixes Gear Planner failing to open when an equipped item also appears in the gear catalog. Equipped items now collect and deduplicate their quest, vendor and boss sources correctly.
- Switching tools no longer refreshes the previous tool while clearing its fields. Periodic tool refreshes pause while typing, keeping route names and other focused inputs stable.
- Fixes tool windows such as Gear Planner stopping during layout when attaching help to text. Text help uses a reusable hover frame compatible with the game client.
- Defers native window styling until first use, skips hidden frame trees during background discovery, updates font discovery on events and reuses unchanged theme assets and quest tracker layouts.
- Adds **What's Included?**, a **Modules** dashboard and **Character Overview** to Control Center. Search settings as you type, read contextual help, or reset settings one module at a time.
- Right-click the ForeverSuite minimap button to open Config, Profiles, Themes, Layouts, Modules or Reload UI.
- Adds **Minimal**, **Advanced**, **PvP**, **Questing** and **Immersive** layout presets. Standard is the existing Balanced layout.
- Action Bars gains mouseover mode, 100%, 50% and 10% idle opacity, and click-to-bind shortcuts. The bars stay visible in combat.

# 1.0.6 - 2026-11-17

- New Blender-rendered interface icons for all eleven themes, including clearer main-menu icons and a tooltip that opens above the bar.
- Addon Buttons discovers more launchers, including LibDBIcon and LibDataBroker buttons, AddOns-menu entries and compatible custom minimap buttons.
- Character Info aligns its secondary tabs, displays accurate skill progress and keeps long Skills and PvP details readable and scrollable.
- World map controls fit the visible map beside the quest log and sit above the coordinates.
- Profession recipe lists retain clear category bars, flat recipe rows and skill-up markers.
- The WoW Forever main menu keeps Legacy and removes Housing, Adventure Guide and the duplicate Achievements shortcut.

# 1.0.4 - 2026-11-15

- Use English search keywords throughout the Control Center, including `text size`, `restore waypoint`, `feed pet`, and `move bags`.
- Translate the GitHub release workflow, maintainer guide, and in-game test instructions into English.

# 1.0.3 - 2026-11-15

- Adds **Skill-ups**, **Market**, and **Recipe book** to Professions. Compare learned recipes by their current skill-up color and use recorded Auction House unit prices for cost and margin estimates before fees.
- Adds **Level routes** for all 12 professions. Choose a skill range up to 300, find rank unlocks, and send the minimum direct reagents for crafting steps to the shopping list.
- The optional, on-demand Profession Data addon includes 2,457 recipes and observations from 90 trainers. Route steps with an estimated unlock requirement are marked **Check source**.
- For manual installation, extract all three addon folders side by side in your WoW Forever AddOns folder.

# 1.0.2 - 2026-11-14

- Adds **Azeroth Heritage**, a theme with dark slate panels, brass trim, burgundy buttons and a gold-and-blue waypoint arrow. Preview it in Guided Setup or under **Control Center → Theme**. [Theme artwork](https://github.com/Bovahkiin/ForeverSuite/blob/v1.0.2/.previews/03-azeroth-heritage.png)
- Adds **Gear Planner** under **Gear Advisor**. Compare gear by slot using your stat weights, search by item or source, and track a find in Gear Wishlist.
- Includes a WoW Forever catalog of 2,395 items for levels 1–60, covering quest rewards, vendors and recorded dungeon boss drops. The catalog loads when you open Gear Planner.
- For a manual installation, extract both `ForeverSuite` and `ForeverSuite_GearData` into your WoW Forever AddOns folder.

# 1.0.1 - 2026-11-14

- Adds optional integration with [OpenMap for WoW Forever](https://github.com/openmap-world/openmap). Install and enable OpenMap separately to use its seamless zoom and pan with the normal world map key.
- ForeverSuite saved pins and numbered route stops appear across supported zones. Toggle both layers in the OpenMap menu and use **My zone** to recenter on your character.
- OpenMap manages the map window's position and size while it is enabled. The regular world map is available when playing with ForeverSuite alone.

# 1.0.0 - 2026-11-12

- Preview, align and save frames in Layout Studio. Compare profiles, import selected settings and restore a backup from Profile Center.
- Find favorite settings and diagnostics faster. Use context presets to switch between your own layouts and alert preferences.
- Plan crafting quantities and intermediate recipes, check recorded stock across characters, and search the Auction House for missing supplies. Gray junk can sell quietly at a merchant with the existing item protections.
- Import and share routes, compare gathering runs, and browse eight profession area guides with sources. For navigation, load a saved route with waypoint coordinates.
- Browse client-reported dungeons and raids, open preparation checklists and private boss notes, and see wishlist status on observed boss drops. Loot coverage depends on what the client reports.
- Reduce background refreshes and temporary allocations, and bound the Auction House price history to the newest 2,000 observations per realm and faction.

# 0.9.12 - 2026-11-11

- Close the Control Center and other suite windows before showing module settings.
- Attach settings click handlers only to buttons so text fields can load correctly.

# 0.9.11 - 2026-11-11

- Give Quick Tour targets a thicker gold outline and place each tip beside the control it explains.

# 0.9.10 - 2026-11-11

- Apply ForeverSuite styling and placement before revealing Character Info,
  Spellbook and Talents when opening them outside combat.

# 0.9.9 - 2026-11-11

- Keep the Quick Tour text and buttons above the Control Center cards.
- Keep the tour highlight transparent and close it with the Control Center.
- Use English search examples in the README and the search help.

# 0.9.8 - 2026-11-11

- Start with recommended settings or pick your own layout, theme and text.
  The four-step setup uses one neutral preview with player, target, pet, chat
  and quest frames. Balanced is the existing Layout 1 preset.
- Module cards explain what each module does. Opening a card shows a separate
  basic settings screen with saved state and a direct Control Center return.
  More options opens the full settings on its own screen.
- A three-tip quick tour introduces settings, frame placement and profiles.
  Skip or dismiss it, or open it again from Control Center.
- Select a Move Frames handle to center it, place it below the player, or
  restore that frame. Saving confirms the active profile in chat.
- Help with layout brings saved frames on screen, previews Balanced and
  offers undo. Other addons explains waypoint and nameplate choices.
- Search for settings and common tasks in English or Dutch, including lost
  arrows, pet feeding, larger text and moving bags.

# 0.9.7 - 2026-11-09

- Give Control Center a scrollable middle area with fixed header, profiles and
  bottom actions. Add themed scrolling controls and mouse-wheel support.
- Fit the visible window to the viewport even with saved mover scale and large
  typography, without rewriting saved position/scale or shrinking chosen text.
- Reflow general action rows without overlap; reset scroll on search/page changes
  and clamp it after font, viewport and content changes.
- Render theme artwork on native-anchored flat decorations using fixed corner
  geometry. Keep restricted frame dimensions out of addon calculations.
- Apply guided setup themes through the shared theme setter, save the active
  profile immediately and display the selected theme in Control Center.

# 0.9.6 - 2026-11-08

- Keep native-anchored flat skins out of theme dimension calculations, so
  applying a setup theme cannot read restricted frame geometry.
- Add a fifth guided setup step: Layout 1, Compact, Classic and Keep current.
  Recommend Layout 1 only for new setups without saved mover placements.
- Add a neutral schematic preview with generic labels. No user screenshot,
  chat text, names, guild details or copied personal settings are distributed.
- Fit addon positions/scales to the current viewport; keep bars separated on
  smaller UI viewports and preserve custom placements when Keep current is used.
- Optionally create a separate named character game layout via copied public
  layout data and C_EditMode APIs. Never modify native action-button anchors,
  runtime systemInfo, flags, methods or secure action mappings directly.
- Preserve personal game layouts, check available slots/readiness and roll back
  on activation failure. Block layout commits in combat or vendor actions.
- Store the addon layout in the current profile and back up prior placements.
  Include the 0.9.5 fix for blank Welcome/text previews with disabled modules.

# 0.9.5 - 2026-11-08

- Keep Welcome and text/size preview examples visible independently of live
  module enabled flags. Disabling modules no longer empties the preset preview.
- Only the module-choice page filters examples by staged module choices.
  Explain the empty preview when all module choices are off.
- Preserve draft selections while moving between steps. All ten style images,
  bar-size previews and text presets remain available with live modules off;
  previewing never enables those modules or writes the staged preset.

# 0.9.4 - 2026-11-08

- Add Save and Save & close to Move Frames. Store the current layout in the
  active profile, with a visible confirmation and a new Cancel checkpoint.
- Fit the five mover controls to larger fonts and scale the toolbar to the
  available viewport width.
- Add Disable all modules to Control Center, including every module page.
  Preserve customization and profiles; Undo last setting restores prior choices.
  Block bulk disabling and explicit layout saves during combat/vendor actions.
- Update module captions directly before applying a module's state. Keep the
  visible label synchronized even if native button text is cached, module
  refresh fails, or another screen changes its enabled flag.

# 0.9.3 - 2026-11-08

- Defer the startup window until login handlers finish. Fall back to world
  entry or an addon loaded after login, and retry after combat if necessary.
- Do not infer completed setup from a nonempty or partial settings table.
  Only an explicitly saved completed/dismissed choice suppresses onboarding.
- Show setup before patch notes and handle startup once per session. Repeated
  world entries do not restart an active draft or reopen dismissed windows.
- Preserve manual setup and Patch Log navigation during delayed startup.
  Existing layouts, module settings, completed setup and dismissal persist.

# 0.9.2 - 2026-11-08

- Add a Pet sidebar tab to the custom Character window while an active pet is
  available, matching the Forever client's native sidebar structure.
- Show the pet model, level, health, power, armor, damage and attack speed.
  Add an experience bar and hunter happiness indicator with feeding guidance;
  show loyalty, available training points and diet when the client supplies them.
- Keep player and pet rotation independent. Update pet data without repeatedly
  resetting the model; handle pet dismissal during combat without changing
  protected equipment controls, and return to player stats after combat.
- Improve four-tab spacing and row pagination for larger fonts. Add full-text
  tooltips to character detail rows so long values remain readable.

# 0.9.1 - 2026-11-08

- Keep the addon-button tray next to its toggle, with above/below and left/right
  placement based on screen position. Drag the toggle directly or use Move
  Frames; its position is saved in the current profile without self-anchoring.
- Find nested minimap launchers and LibDBIcon-registered buttons with custom
  names. Native controls, map pins and protected buttons remain excluded.
- Detect active MinimapButtonButton/MBB collectors. Offer an explicit choice:
  use ForeverSuite and disable the other collector for this character + reload,
  or keep the other collector and turn off ForeverSuite's collection module.
- Add green up arrows, a gray dash and red down arrows for higher, equal and
  lower Gear Advisor scores in comparisons and item tooltips. Equal equipped
  items are shown correctly. Existing minimum-upgrade filters remain available.

# 0.9.0 - 2026-11-08

- Add a themed Mail module with searchable inbox, readable letters, expiry
  display and selected/all collection of attachments and money. Collection
  waits for server updates, skips COD/GM mail, and stops on full bags or errors.
- Add an Addon Buttons module: one minimap tray, adjustable icon size/spacing
  and columns, per-button exclusions, original click/tooltip behavior and
  restoration when disabled. Protected native controls remain unchanged.
- Add Gear Advisor with automatic class starter guides, simple build-role
  choices, bag comparisons, tooltip scores and optional custom stat weights.
  Advice works without editing weights. Estimates do not simulate procs,
  set bonuses or special Forever effects; verify equip requirements yourself.
- All three modules have their own dashboard cards, themed settings, profile
  support and shared typography. Existing combat fixes are retained.

# 0.8.13 - 2026-11-08

- Stop repeated nameplate aura errors when the client restricts aura access.
  Restricted aura icons are cleared and return when their data is available.
- Ignore target-of-target unit events that the nameplate lookup does not support.
- Render native-anchored decorative borders without calculating secret sizes.
- Fix module settings layout errors when opening configuration panels.

# 0.8.12 - 2026-11-08

- Fix Feed Pet: left-clicking a bag item with an active item-targeting spell
  now targets that exact stack instead of opening Item Options. WoW validates
  food suitability and reports invalid targets. Ordinary item clicks are unchanged.
- Revalidate item identity/locks and preserve vendor, cursor and combat guards;
  never fall through to equipping, selling or picking up an invalid spell target.
- Add the real hunter-pet happiness indicator: green Happy, yellow Content,
  red Unhappy, with feeding advice, readable damage modifier and food types in
  the tooltip. Hide unavailable/restricted data and non-hunter pet happiness.
- Retain the smaller pet frame (75% of the player's scale) beneath the player
  by default, while preserving custom pet placement and size.
- Add an optional direct-publish checkbox to the GitHub release button. The
  default remains a draft; direct publishing only occurs after all checks pass.

# 0.8.11 - 2026-11-08

- Make the default pet frame 75% of the player's frame size and align it
  below the player's frame, leaving room for the player cast bar.
- Follow the player's moved/resized frame while the pet uses default placement.
- Preserve explicit Move Frames pet positions and sizes and legacy custom
  coordinates. Independent pet movement continues to work.
- Keep protected placement changes outside combat. Add three regressions for
  following the player, persisted custom placement and combat deferral.

# 0.8.10 - 2026-11-08

- Add a movable, optional pet unit frame with name, portrait, level, health,
  power and casting information. Secure unit watches handle pet visibility.
- Show player, target and focus levels beside the name and reserve text space.
- Commit text choices directly to the active saved profile, remember the font
  editor scope and reapply typography after startup profile selection.
- Match bag-button borders and tray to the selected action-bar style/theme using
  independent artwork, retaining native bag icons, clicks and counts.
- Add per-character Addon systems choices for supported navigation and nameplate
  providers. Recognized navigation adapters: RestedXP, Zygor and TomTom. Guide
  addons stay active while only their arrows are switched. Nameplate selection
  enables/disables supported addons for this character and explicitly reloads UI.
- Keep those choices separate from UI profile imports/undo. Unsupported arrow APIs
  are reported without saving a choice; failed changes roll back prior flags.
- Restore wardrobe category atlas icons, skin collection side tabs and leave the
  mount-name hit area unframed. Preserve the mount model's original position.
- Share the native profession progress mask so the cyan fill follows skill ratio
  and the game's animation rather than always appearing full.
- Manual Sell item now sells eligible unmarked items without marking them junk.
  Retain Never Sell, quest, valuable-item and saved-quantity protections. Prevent
  stale selections from falling through to another junk item; show blocked
  reasons inside Item Options, including after stack splitting.

# 0.8.9 - 2026-11-08

- Move action-button borders, empty-slot artwork and native action-bar trays
  under UIParent, outside native bar/button child and region lists.
- Follow native visibility, opacity, strata and position with a read-only
  decoration driver. Change only suite-owned art frames during combat.
- Avoid Backdrop data on these decorations; skip theme corner calculations
  when the client returns secret dimensions.
- Remove temporary action-bar diagnostics. The captured audit showed no direct
  field taint among the inspected native fields; the log still blocked at wipe
  inside UpdateShownButtons. Independent art avoids the native layout subtree.
- Add three regressions for hierarchy isolation, secret dimensions and combat
  visibility/opacity. Retain all styles and inventory equipment fixes.
- 266 offline scenarios pass. Actual combat taint behavior remains subject to
  in-game verification; the original taint origin is not conclusively established.

# 0.8.8 - 2026-11-08

- Remove automatic decorative hover/leave/post-click hook registration from
  native action buttons and other protected controls. Their native hover path
  can call UpdateAction and UpdateShownButtons during combat.
- Keep action bar skins and themes; retain feedback on suite-owned buttons.
- Add regressions checking original native script identity, decorative border
  availability and exclusion of other protected controls from input hooks.
- This removes an addon interaction at the reported call path; the original
  taint source is not proven by the blocked-action stack alone. In-game
  combat hover validation remains required after a full UI reload.

# 0.8.7 - 2026-11-08

- Route bag equipment right-clicks and Use item clicks through the exact native
  container slot instead of the general secure item action.
- Keep bind-on-equip confirmation owned by the client; never auto-accept binding.
- Preserve secure consumable use and merchant selling, GUID validation, locked
  item checks, cursor/targeting checks and combat guards.
- Add three regression groups covering exact-copy equipment use, simulated
  binding accept/cancel, and invalid/stale/blocked item actions.

# 0.8.6 - 2026-11-08

- Search module names, feature descriptions, setting labels and useful aliases
  directly in the Control Center. Searches are literal and support multiple words.
- Filter all/enabled/disabled modules, show result counts, disable unavailable
  page buttons and explain empty results. Clear returns to the previous full-list page.
- Enter opens a unique result; Escape clears filters. Search state is kept only
  for the current UI session and does not change profile data or undo history.
- Add subtle per-module hover accents, clearer state label colors, muted disabled
  icons, toggle tooltips and a theme-matched close button. Adapt controls to typography.
- Name release archives with the -forever suffix required by WowUp's GitHub provider.
- Record author confirmation that 0.8.5 reload/combat/logout cases now work.

# 0.8.5 - 2026-11-08

- Keep saved coordinates unchanged when temporarily constraining visuals during
  startup. The client initially reports a smaller viewport before UI scaling settles.
- Reapply the saved layout on display-size and UI-scale changes; persist bounds
  only for explicit dragging/resizing, not during restoration.
- Add a regression with clock, XP bar, waypoint and quest tracker restored from
  a 1365x768 startup viewport into a 2133x1200 UI viewport.

# 0.8.4 - 2026-11-08

- Keep live edits when a character's assigned profile is already active on reload;
  snapshot the active profile on PLAYER_LOGOUT before SavedVariables are written.
- Reapply custom frame positions after entering the world.
- Defer menu geometry/artwork, bag dividers, layout hooks and window coordination
  outside native update stacks; coalesce window updates to the latest opened frame.
- Stop redundant native microbutton visibility/enabled writes and guard direct
  action-bar styling entry points during combat.
- Record the most recent local blocked-action stack for /fs errors. These changes
  require live logout/quit and combat testing; offline checks cannot reproduce taint.

# 0.8.3 - 2026-11-08

- Finish world-map chrome: breadcrumb back, modern overlay dropdowns, filter reset,
  quest settings, scrollbars and ornamental separators use addon styling.
- Preserve map tiles, pins and native control handlers; restore original art
  when native-window styling or the Map module is disabled.

# 0.8.2 - 2026-11-08

- Center the Move Frames grid and snapping on the same screen origin.
- Reuse grid lines and update their symmetric positions when the viewport changes.
- Convert saved positions when scaling so resizing retains the physical center;
  clamp moved/resized frames to the viewport outside combat.

# 0.8.1 - 2026-11-08

- Move the addon menu below an overlapping visible damage meter outside combat;
  retain separate placements and allow manual dragging in Move Frames.
- Center coordinate text with symmetric margins under the minimap.
- Keep opaque theme panels off player and target portrait borders.
- Use the selected theme's button borders and accent colors for chat controls.

# 0.8.0 - 2026-11-08

- Implement all 20 roadmap additions with a shared More tools window, direct
  category menu, structured forms and existing-module integration.
- Add bounded non-executable profile imports, preview/apply, five backups,
  character assignment, settings search/favorites and ten-step settings undo.
- Add staged readable/compact presets, accessible palettes, muted/channel
  alerts, NPC/cast rules, literal keyword filtering, opt-in chat copying,
  guild notes/stars, recent groups, checklists and guarded manual buyback.
- Add loot/XP session statistics and saved waypoint queues advancing on arrival.
- Add reversible native popup styling, API capabilities, modern/legacy chat
  filters, pooled modals, data bounds and inactive event/update lifecycle.
- Reuse inventory plans and cell cooldowns; reduce redundant nameplate anchors,
  waypoint font/layout writes and unrelated unit-frame rebuilds. Read-only
  /fs audit supports live diagnosis without correcting secure geometry.
- Keep the previous 200 checks; 42 new regression groups pass (242 total).
  Live combat/flicker verification, actual rendering and secure actions remain
  open, as recorded in DELIVERY_STATUS.md.

# v0.7.39 — 2026-11-07

- Add all ten Blender concepts as first-run appearance choices, each with its own
  staged design preview. Keep four setup steps and fit the full window to screen.
- Add a reusable appearance picker in the Control Center, preserving setup flags,
  module choices and gameplay geometry. Cancel keeps the active profile unchanged.
- Ship 40 uncompressed RGBA textures: panels, buttons, waypoint arrows and design
  previews. Use fixed-corner nine-slices, excluded from native layout measurement.
- Store appearance per profile. Preserve Legacy for upgrades; restore original
  artwork when using a legacy profile. Light-theme text restores on style changes.
- Add staging, cancellation, secure-button preservation, profile, combat, slice,
  text-contrast and waypoint tests. 63 Lua files / 200 offline scenarios pass.
  Actual game rendering, combat behavior and secure actions remain unverified.

# v0.7.38 â€” 2026-11-07

- Prepare the live release for Interface 16001 and the _forever_ install folder.
  The interface number remains unchanged; no new API incompatibility was reported.
- Check client event validity and catch rejected event registration per event.
  Preserve registration of supported events throughout the suite.
- Add /fs status for client version/build/interface, unavailable events and loaded
  Baganator/Chattynator/Platynator ownership overlap. Do not alter other addons.
- Add client detection, rejected-event recovery and overlap diagnostic tests.
  62 loaded Lua files and 192 offline scenarios pass. Live play remains untested.

# v0.7.37

- Exclude addon decoration from native ResizeLayout child/region measurements.
  Outward trays and empty-slot borders previously participated in those bounds
  and could recursively expand the native layout during client refreshes.
- Apply ignoreInLayout to native window chrome, chat controls, menu/bag borders,
  nameplate canvases and feedback textures. Native controls remain measurable.
- Add a regression using native child/region filtering that reproduces recursive
  growth before exclusion and verifies stable dimensions across 20 cycles.
  189 offline scenarios pass. Live combat overlap and flicker remain unverified.

# v0.7.36

- Remove writes to native action-bar positioning flags and Edit Mode systemInfo,
  native manager calls, anchor hooks and corrective position queues. Stop moving
  or scaling native bars, including through Move Frames and old saved positions.
  Game action bar layout now owns protected geometry; all four skins remain.
  Old positions remain stored but inactive. Setup size choices are preview-only.
- Limit native discovery to affected windows/chat/meters. Combat completion
  applies only deferred settings instead of rebuilding every module and unit
  watch; action bar skins are not rebuilt after unchanged combat cycles.
- Record the last ten blocked/forbidden addon actions this session. /fs errors
  prints the addon and failed function for diagnosing any remaining warning.
- Replace obsolete custom-native-anchor checks with write-rejecting native data,
  unchanged client geometry and scoped-refresh checks. 187 offline scenarios pass.
  A reload is required; live combat, rendering and taint still need verification.

# v0.7.35

- Replace basic colored rectangles with six dedicated action bar textures.
  Minimal uses cyan rims; Floating clipped corners; Compact dock a metal tray,
  gold end caps and cyan button rails; Gold & cyan layered octagonal gold bevels
  and mounted cyan gems. Empty slots use a subtle brushed background.
- Share artwork and icon inset rendering between the installer and actual bars.
  Icons leave space for decorative rims. Restore original icon points/crop on
  disable; retain native secure button geometry, scripts and action behavior.
- Add artwork parity, restoration, unchanged-anchor and combat checks, plus
  RGBA/TGA dimension/alpha/color validation. 185 offline scenario groups pass.
  Client rendering and overlay layering still need live verification.

# v0.7.34

- Add Minimal, Floating, Compact dock and Gold & cyan action bar styles, with
  independent decorative trays/tiles and profile persistence.
- Add first-use guided setup: welcome, style, bar size and six module toggles.
  The welcome page displays ForeverSuite, version, creator DeluxiZ and Patch Log.
  Patch Log returns to the same draft. Illustrative previews update on selection;
  only Apply & finish commits changes. Saved bar positions are retained.
- Add Guided setup to the Control Center, Action Bars settings and /fs setup.
  Existing installations retain preferences and skip automatic setup. Setup
  completion/dismissal is independent of profiles. Combat/vendor work blocks
  applying, and every step reflows and scales within the viewport.
- Add offline checks for styles/actions/profiles, migration, staged changes,
  welcome/Patch Log navigation, viewport bounds and startup precedence.
  Actual rendering and secure hardware actions still require client testing.

# v0.7.33

- Restore empty action-slot borders using noninteractive frames parented to
  each bar, independently of hidden native buttons. Slots follow existing
  native button anchors; no protected button is forced to show. Disable and
  bar visibility correctly hide these added visual borders.
- Position hooks compare desired anchors/scales before scheduling work.
  Actual drift coalesces into bar-only geometry repair instead of rebuilding
  every action bar, menu and bag control through SettingsChanged.
- Apply saved placement directly, without first jumping to default positions.
  Set native scale before the final anchor. Unchanged native runtime anchors
  avoid repeated writes and frame-manager detachment.
- 179 offline scenarios pass, including repeated target-style position writes,
  saved-placement stability and empty secure-button visibility in combat.
  Live target-switch flicker and visual rendering still require client testing.

# v0.7.32

- Fix the remaining combat bar-overlap path: native Edit Mode still resets
  bars to its old layout anchor when skipAutomaticPositioning is set. Managed
  bars now receive custom runtime position state/anchors outside combat, and
  leave the native frame manager. Saved Move Frames placements synchronize too.
  Native methods remain intact; original runtime layout data restore on disable.
- Native layout updates reapply addon placement. Frame registration follows
  replacement native frame objects instead of holding obsolete references.
- Stop full UI restyling every second while idle. Poll for newly created or
  shown native windows/rows instead; clock updates continue. Module toggles
  update styling immediately outside combat.
- 177 offline scenarios pass, including the native old-layout reset path and
  idle/discovery/combat polling. Actual client combat/taint and visual flicker
  still require in-game verification.

# v0.7.31

- Every module settings panel fits a centered screen viewport independently of
  dashboard position and inherited scale. Paging, advanced edits and large
  typography remain contained. Explicit header/help references prevent mixed
  descriptions, including Vendor Junk selling.
- Managed action bars opt out of native automatic positioning before combat;
  original flags restore on disable. Native secure methods, visibility,
  bindings and paging remain untouched. Bar refreshes only reapply bar layouts.
- Repeated styling no longer rebuilds unchanged HUD backdrops/fonts or saved
  layout anchors. Settings reflow when their content or viewport changes.
- Unit cast bars update normalized progress each frame with immediate fill,
  preserve unchanged ranges across unit updates and expire at their end time.
  Native player cast bar aliases are suppressed/restored with Unit Frames.
- 175 offline scenarios pass. Combat positioning, flicker and cast smoothness
  still require verification in the actual WoW Forever client.

# v0.7.30

- All Control Center settings use their module card color, opaque panel and
  consistent Back/title/description/two-column form. Existing help, edits,
  advanced controls and actions remain available; typography reflows the form.
- Inventory widens category/count space, wraps labels, uses a two-row toolbar
  at large sizes and reserves item/footer space without changing saved size.
- Character tabs use concise captions, wider panels at large sizes and fewer
  stats per page; title/level and footer spacing follow text height.
- Native map breadcrumb text fits fixed controls; detected search/count fields
  are separated, retaining native actions and restoring geometry on disable.
- Additional settings: Cooldowns group/order/charges/learned filters; Buffs
  aura/enchant/duration visibility and reminder size/combat visibility; Combat
  metric/session/rates/self-only/row limit; Auction House shopping/stock/date/
  sorting filters; Professions counts/order/missing materials; QoL summaries.
- 171 offline scenario groups pass, including saved settings/Profiles, real
  option effects, all settings colors, large layouts and restoration. Actual
  client rendering, specialized native variants and secure clicks need live QA.

# v0.7.29

- Control Center cards, Profiles, navigation and footer adapt to actual font sizes.
  Redundant card hints are hidden; full card descriptions remain in hover tips.
- Generic settings and tool windows, typography editor and About windows reflow
  text/controls and fit the screen. Saved tool/Control Center scale is preserved.
- Quest tracker grows with typography: multiline titles/objectives, wider Log,
  Map and distance columns, measured card heights and separate footer.
- 165 offline scenario groups pass, covering all modules, font inheritance,
  maximum size, repeated application, resets, Profiles and combat deferral.
  Live client rendering and secure interactions still require in-game checks.

# v0.7.28

- Restrict generated world-map close glyphs to the primary close control; keep
  helper controls native and give the quest panel toggle a directional glyph.
- Contain achievement title/points/shield in its header and suppress remaining
  category backgrounds and summary-bar decorative edges with native restoration.
- Paginate generic settings above twelve options so Map's nineteen options stay
  within the panel, clear of hint/open/footer controls; use an opaque panel fill.
- 162 offline scenario groups pass; actual screenshot layouts need live checks.

# v0.7.27

- Animated minimap ant trail follows the active quest or manual waypoint.
- Five Map options: enable, color, dot size, spacing and opacity, saved in Profiles.
- Projection respects view radius, minimap dimensions and rotation, with
  bounded dot pooling and rim clipping; dots never capture mouse input.
- Clears on arrival, stop, disable, hidden minimap or unavailable direction.
  Direct guidance uses known destination coordinates, without terrain routing.
- 159 offline scenario groups pass; live rendering remains unverified.

# v0.7.26

- Animate waypoint direction every frame instead of stepping ten times a second.
- Smooth the shortest angular turn with frame-rate-independent interpolation;
  live facing remains responsive while position/status refresh at 20 Hz.
- Clear stale direction on arrival, hidden HUD or unavailable data, and reset
  smoothly when changing quests/maps. Existing compact style/options remain.
- 59 Lua files and 157 offline scenario groups pass; game rendering remains unverified.

# v0.7.25

- Waypoint HUD now shows only arrow, quest title and distance on a transparent
  frame, removing the large panel, border, quest icon and instruction row.
- Original code-drawn spearhead combines the selected arrow color with gold
  edges and a dark shadow; Chevron retains the matching compact head.
- Arrival and missing-location messages share the distance row. Height follows
  the selected font size; existing movement, scaling, navigation and clicks remain.
- 59 Lua files and 156 offline scenario groups pass. Live visuals need a game check.

# v0.7.24

- Add Text & Fonts to the Control Center with a scoped preview and six controls: font family, size multiplier, fixed size, weight, outline and shadow. All modules inherit global settings and can have independent overrides, including Chat, Nameplates, waypoint/Map and Profiles.
- Include native font families and the bundled Arial Bold face. Bold selects the actual bold face instead of pretending every font has one; Default preserves existing suite choices. Keep original size roles unless fixed size is selected.
- Track base sizes to prevent repeated growth, discover module-owned frames and style newly created text. Preserve native restoration and original shadow offsets when a skin is disabled. Skip forbidden frames; defer combat changes and include typography in profile save/load/reset.
- Passed 59 Lua loads and 156 offline scenario groups. Font rendering and large-text layout still require live verification.

# v0.7.23

- Add automatic quest waypoint selection on acceptance, objective/turn-in location refresh, clicked quest focus and configurable next-quest selection after turn-in/removal. Retry delayed quest data; display missing-location status without invented coordinates.
- Add a suite waypoint panel with code-drawn arrow/chevron, distance/title/status, six colors, text/scale/arrival controls, combat visibility and optional native map waypoint. Add 13 waypoint options to Map settings; preserve manual saved-pin priority and explicit stop behavior.
- Add Move Frames positioning/resizing and Profiles persistence. Defer native map writes during combat, retain externally replaced pins and clear only owned native markers. Calculate same-world direction across maps when available; otherwise display the destination zone. No terrain routing or automatic quest completion is added.
- Passed 58 Lua loads and 150 offline scenario groups. Game rendering and live quest-location availability still require verification.

# v0.7.22

- Add a native ForeverSuite Nameplate Designer with an interactive sample, six draggable components, validated position fields and 34 options across Bars, Text, Colors and Auras. Retain real unit targeting and V off/on recovery.
- Add ForeverSuite, Compact, Large and Minimal presets, automatic settings persistence and Save current profile. Profiles include designs and component positions; presets retain enemy/friendly visibility. Defer appearance changes during combat and stop active dragging.
- Fix profession rank Frames whose native fill was stripped as background art. Add a cyan visual following the real fill rectangle and a framed full-width trough, preserving native progress/text updates.
- Separate profession Search, Filter and reset bounds; show a filter caret and reset glyph. Restore captured dimensions/anchors when Professions is disabled.
- Style and seat known overview/skill sidebar tabs inside the window, preserving native icons, selection and tooltips. Add profession scrollbar track/thumb/arrows without replacing scroll handlers. Include legacy CraftFrame in native window handling.
- Add a source-workspace one-click offline test launcher and explain what offline checks can verify versus in-game rendering.
- Passed 57 Lua loads and 144 offline scenario groups. Live visual verification remains required.

# v0.7.21

- Style the chat Contacts/count, Channels and Menu buttons with dark panels, configured borders/opacity and suite icons. Draw custom speaker/speech-bubble glyphs and preserve native actions, tooltips, counts, notifications and disabled states. Add an independent Style chat buttons option.
- Replace the generic Chat overview with direct settings navigation. Start typing in chat activates native input and preserves existing drafts. Keep the expanded Chat/Loot settings above the footer.
- Expand Loot to 14 settings for loot-window styling, history recording/limits/source/display/quality/time/order, active-roll display/sorting/countdowns/quantities and optional helper opening outside combat. Add two-click history clearing; keep display filtering separate from pickup.
- Retain manual Need/Greed/Pass, expiry and eligibility checks, binding confirmations and Shift/combat pauses for Fast loot. Rejected roll calls retain their active selection.
- Passed 55 Lua loads and 134 offline scenario groups. Live appearance and game interaction still need verification.

# v0.7.20

- Move Profiles into a fixed bar above all module pages and settings. Save or update the current profile, select a saved profile and load directly; remove its module card and enable toggle.
- Keep existing profile snapshots, shared patch-log preferences and combat/vendor guards. Shift cards and settings to leave clear space below the profile bar.
- Style chat scrollbar tracks, thumbs, arrows and return-to-bottom controls using chat colors/opacity. Extend the background around their native bounds without moving text or changing scroll handlers. Restore original art on disable.
- Make the Chat timestamps checkbox explicitly turn timestamps off while enabled; restore the prior game preference when the whole Chat module is disabled.
- Passed 55 Lua loads and 130 offline scenario groups. The new profile workflow and both modern/classic scrollbar paths pass; live visual confirmation remains required.

# v0.7.19

- Split Chat, Social and Guild into separately enabled modules with independent cards, styles and settings.
- Add 12 Chat options, 8 Social options and 9 Guild options. Friend/member display options affect their searchable suite tools; native game actions remain intact.
- Move chat styling/timestamps to Chat and Guild & Communities styling to Guild. Restore native chat properties on disable and defer changes during combat.
- Migrate legacy Social timestamps, guild online filtering and enable states only when the new module data is absent. Add validated preset settings with automatic persistence.
- Passed 55 Lua loads and 128 offline scenario groups covering independence, migration, chat restoration/deferred changes, filtering/sorting/details and whisper preparation.

# v0.7.18

- Give all 20 Control Center cards a distinct accent color, including modules on pages 2 and 3. Titles, rails, borders, hover and click effects use the module's color.
- Remove the redundant Settings buttons. Clicking the module card opens settings; enable/disable toggles remain and are aligned at the right edge.
- Update Control Center guidance and the current-version patch log. All 125 existing offline scenario groups pass with settings navigation through the cards.

# v0.7.17

- Add a shared native-window skin for Contacts, Professions Book/crafting, Spellbook, Achievements, Map & Quest Log, Guild & Communities and Appearances.
- Replace decorative art with dark panels, cyan borders, gold accents, shared fonts and suite menu icons. Native controls receive hover/click feedback and readable navigation glyphs.
- Preserve native callbacks, enabled states, spell/item icons, skill progress, map canvas/pins and model content. Restore captured art/fonts when the associated module is disabled; skip forbidden and widget subtrees and defer combat changes.
- Register loaded top-level windows with Move Frames and include Professions Book and Communities in window coordination. Nested wardrobe tabs keep their containing journal open.
- Passed 53 Lua loads and 125 offline scenario groups. Live visual and hardware-action validation remains required.

# v0.7.16

- Use local `date("*t")` for the clock instead of server `GetGameTime()`. The clock continues updating during combat.
- Recognize coordinate-only FontStrings under the minimap, in addition to Ellesmere's exported label. Suppress re-enabling through SetAlpha and restore captured alpha when suite coordinates or Map are disabled. Preserve other labels and third-party settings/files.
- Passed 52 Lua loads and 119 offline scenario groups, including differing local/server times, duplicate detection and visibility restoration. Live confirmation remains required.

# v0.7.15

- Centered the zone title with a bundled bold Arial font.
- Hide EllesmereUIMinimap's exported coordinate label only while the suite Map coordinates are enabled. Restore its original alpha when the module or coordinate option is disabled; no third-party files/settings are modified.
- Passed 52 Lua loads and 118 offline scenario groups. Live visual confirmation remains required.

# v0.7.14

- Centered the minimap zone title and gave it heavier lettering.

# v0.7.13

- Replaced the minimap-header time with a standalone 72x28 clock at bottom center, using a readable 16-point outlined font, dark background, cyan border and gold accent.
- Zone text uses the header width. Clock has its own Move Frames handle and shares Map enable/disable behavior.
- Passed 52 Lua loads and 117 offline scenario groups. Live visual confirmation remains required.

# v0.7.12

- Registered the native MinimapCluster (Minimap fallback) in Move Frames with its standard visible resize grip. Cluster children move/scale together.
- Reapply saved minimap scale when the client resets it. The default suite coordinate panel follows minimap scale; independently saved coordinate placement remains unchanged.
- Passed 52 Lua loads and 116 offline scenario groups, including resize, native scale reset, Cancel and combat stop. Live visual confirmation remains required.
- The extra coordinate line in the screenshot is not generated by the suite's single coordinate panel; its source is not established.

# v0.7.11

- Handle native damage-meter Header as a texture rather than a frame. Replace its gold artwork with a dark suite header and add compact metric/settings/minimize controls with custom glyphs.
- Remove padded button plates from meter rows and resize areas. Keep native click, dropdown, minimize, row drill-down and resize behavior.
- Chat tabs and input plates now fit their owners; native tab and edit-field textures are hidden and restored on module disable.
- Passed 52 Lua loads and 115 offline scenario groups. Live visual and click testing remains required.

# v0.7.10

- Replaced the misaligned legacy minimap border texture with a transparent suite ring anchored to both edges of Minimap. Hide and restore modern compass/header components and native clock to prevent duplicate art and text.
- Main Menu width follows the number of visible buttons, removing the unused background extension.
- Bag background no longer spans over the separately parented Gear button. Restore explicit readable Gear caption colors.
- Hide/restore native chat-tab textures and apply matching damage-meter button backplates while preserving handlers and values.
- Passed 52 Lua loads and 113 offline scenario groups. Live visual confirmation remains required.

# v0.7.9

- Added shared dark panels, turquoise accents and small gold details to action bars, the Main Menu, chat and the native damage meter. Native clicks, cooldowns, bindings, meter data and class colors remain intact.
- Unit frames have gold portrait rims, subtle bar sheen, outlined names/health values and readable power values.
- XP defaults below the main action bar and follows its placement/scale. Text appears on hover; a purple rested segment stops at the next level. Saved XP placement takes precedence.
- Minimap receives a matching border and a compact zone/time header while coordinates and quest pins remain available.
- Quest cards have a lighter background, gold header accent and completion checkmarks. Bag icons stay original; the default bag and gear controls share a panel. Independently moved gear remains separate.
- Native art and fonts are restored when the associated module is disabled. Styling updates defer during combat.
- Passed 52 Lua loads and 112 offline scenario groups. Live visual and combat checks remain required.

# v0.7.8

- Fixed frames jumping during grip resizing: capture the center once when resizing starts and reuse it for every scale update. Drag-start no longer resets an already active resize.
- Includes the Skills/PvP layout and progress-bar improvements from v0.7.7.
- Passed 51 Lua loads and 108 offline scenario groups, including a changing handle-center regression during resizing. Live confirmation remains required.

# v0.7.7

- Skills and PvP use the 732x416 viewport at native scale instead of shrinking a taller canvas. List and detail columns have their own suite frames.
- Skill/PvP status bars use the suite texture and turquoise color while retaining live values and actions. Original bar styling is restored when Character Info is disabled.
- Passed 51 Lua loads and 108 offline scenario groups. These layouts still require visual in-game confirmation.

# v0.7.6

- Added a visible corner resize grip to every Move Frames handle, including Main Menu. Drag outward to enlarge and inward to shrink; the frame updates immediately and the handle displays its scale percentage.
- Resizing preserves placement and saves scale, with 60%-140% bounds. Cancel restores the prior layout; entering combat stops resizing.
- Passed 51 Lua loads and 107 offline scenario groups.

# v0.7.5

- Corrected the previous Character-page layout fix: native left and right pane anchors now map to separate hosts instead of collapsing onto the same full-width page.
- Preserved the fixed-width detail column for Reputation, Skills and PvP. Font sizes fit native row heights instead of being enlarged by scale compensation.
- Apply the same font and skin to newly created scrolling rows, including Statistics.
- Passed 51 Lua loads and 106 offline scenario groups. Live visual confirmation remains required.

# v0.7.4

- Fixed Character Info secondary-page anchors that placed details in the header and controls over the bottom tabs. Pages now fit a clipped content panel while retaining their native actions and readable text.
- Character Info and backpack remain open together for dragging gear onto equipment slots.
- Passed 51 Lua loads and 105 offline scenario groups. Visual layout and actual equipment swaps still require in-game testing.

# v0.7.3

- Allow Character Info and backpack to coexist in both opening orders for bag-to-equipment dragging. Closing one leaves the other open; other dialogs keep their normal exclusive behavior.
- Verified bag pickup reaches the native Character gear-slot drop handler and stays blocked in combat. Passed 51 Lua loads and 104 offline scenario groups; live gear swaps still require in-game testing.

# v0.7.2

- Replaced the plain quest tracker with fantasy-icon quest cards, objective progress, completion colors, distance sorting, focus, collapse, map actions and paging for every quest.
- Added custom minimap/world-map markers from client quest POIs/next waypoints. Pins support minimap radius, map dimensions, rotation, rim placement, grouped overlaps and quest cycling; unavailable locations are not fabricated.
- Prevented native windows and suite dialogs overlapping when switching. Moved the spellbook below the main menu and replaced native XP strips with a custom movable XP bar below the action bar. Native bars/input restore on disable after combat.
- Fixed V off/on nameplate recovery with CVar-change refresh and pooled plate OnShow recovery. Normal target/threat refreshes no longer reapply visibility CVars.
- Passed all 51 Lua file loads and 103 offline scenario groups. The new visuals, protected actions and real Forever POI availability require in-game testing.

# v0.7.1

- Redesigned inventory around a category sidebar, grouped item rows, header search and fixed money/free-space footer in the ForeverSuite skin.
- Added OneBag, MultiBag and Recent Items views. A hideable recent quick-view row duplicates visuals without doubling counts or vendor sale plans; recent items expire after ten minutes in the current session.
- Added up to 12 saved custom categories, immediate assignment for a selected item, validation and sidebar scrolling.
- Added a live resize grip with responsive columns and saved dimensions. Window position, scale, Favorites, secure right-click item use and junk review remain available.
- Passed Lua 5.1 loading of all 48 addon files and 97 offline scenario groups. Live game layout and protected actions still need client testing.

# v0.7.0

- Audited the original roadmap; FEATURE_AUDIT.md records implementation scope and live-client limitations.
- Added named profiles with isolated settings/layout snapshots, automatic save on switching, shared patch-log preferences, and combat/vendor-action guards.
- Added secure focus, party and raid frames, group visibility, grouped movement and native frame suppression/restoration. Added nameplate target outlines and readable threat labels.
- Added a key-binding editor for main/extra/stance/pet actions, modifier capture, Escape cancellation and immediate saving to the active game binding set.
- Added a custom categorized bank with search, paging, character/account tab enumeration and revalidated click/drag transfers. Bank and inventory remain side by side; sale plans still read carried items only.
- Gear displays item levels and mean occupied equipment-slot level, excluding cosmetic shirt/tabard slots.
- Added Map coordinates/pins/exploration/lockouts, Quests objectives/tracker/optional dialogue, Loot history/fast loot/roll choices, Buffs/reminders/enchants, and own-spell Cooldowns with interrupt/defensive categories.
- Added Combat reports backed by Forever's Damage Meter API. Readable reports wait until combat ends; native reset requires two clicks. Kept a guarded readable-log fallback for clients that expose it.
- Added Professions recipe/material overview, Auction House loaded-result observations and shopping list, Social friend/guild tools and timestamps, and Leveling/QoL progress/invite/dismount tools.
- Expanded Control Center to 20 module cards over three pages. New tools share opaque suite windows, search, paging, selection feedback, return navigation, movement and the existing font.
- /fs is the sole slash entry and always opens the Control Center. Reset refuses combat and active vendor transactions. Native UI restoration waits until combat ends when needed.
- Updated the current-version-only startup patch log, addon author and compact description.
- Validation: 47 Lua files compile/load in TOC order; 92 offline scenario groups pass. New real-client functionality and visual placement still require in-game testing.

# v0.6.10

- Disabled mouse input on hidden native Character panels and their descendants, preventing old equipment slots from showing tooltips. Native attempts to re-enable hidden hit areas are suppressed; original mouse states restore on disable or when mounting another page.
- Empty gear slots use their corresponding client equipment-slot textures, desaturated. Removed truncated empty-slot labels. Equipped slots display full-color item icons; clearing a slot restores its grey placeholder.
- Current patch log updated. 32 Lua files compile/load; 68 offline scenario groups pass.

# v0.6.9

- Rebuilt the Character page as an opaque ForeverSuite interface: 20 custom equipment slots, player model, own stats panel and illustrated controls for Character Stats, Equipment Manager and Titles.
- Slots support tooltips, modified item clicks, left-click/drag pickup and placement, secure right-click use, stack counts and cooldowns. Equipment movement is blocked in combat.
- Equipment Manager lists sets, equips through a secure button, creates named sets from current gear without silently overwriting an existing name, and confirms deletion. Titles lists known titles and supports removing a title.
- Fixed the actual native navigation mismatch: Camelot tabs use a custom OnMouseUp handler. Our six own buttons now call the same public page entry point directly. Other native page data is mounted in the custom shell, retaining functionality and suite skins.
- Hides the original Character panels instead of leaving the stock stats, slots and sidebar under a partial skin. Disabling restores original native panels and size.
- Patch Log and Credits are opaque and replace the Control Center while open; closing their button returns to it. Main suite windows close other suite windows; junk review returns to the previous inventory/vendor screen.
- The current-version patch log is updated. Offline tests cover 32 Lua files and 67 scenario groups. Real client equipment actions and complete visual layout still need in-game verification.

# v0.6.8

- Replaced Character tab click proxies with the actual native tabs. Original page handlers and disabled states are retained.
- Six footer tabs retain their custom placement when native tab layout updates. Disabling restores original parents, positions, sizes and mouse state.
- Styled native Character controls, suppressed stock state textures and removed additional background/border artwork. Equipment icons, model and page content remain intact.
- Current-version startup patch log updated.
- 30 Lua files compile/load; 65 offline scenario groups pass. Native page clicks and full visual layout require in-game testing.

# v0.6.7

- Compact startup patch log shows only the current version's changes, with no history or paging controls.
- Don't show again saves a startup preference; manually opening Patch Log always works. Uncheck it to enable startup display again.
- Added Control Center footer buttons in order: Reset settings, Patch Log, Move Frames, Credits, Reload UI.
- Credits: Created by DeluxiZ. Made with help from AI.
- 30 Lua files compile/load; 64 offline scenario groups pass.

# v0.6.6

- Forever uses separate Spellbook and Talent buttons. Suppressed the unused combined PlayerSpells button to remove the duplicate route.
- Retained one Spellbook button and the separate Talent button, including its native disabled/grey state.
- 29 Lua files load and 63 offline scenario groups pass.

# v0.6.5

- Native menu buttons now live in the suite menu container, avoiding the stock micro-menu layout fighting their placement.
- Fixed uniform 36px button size, 41px spacing and scale; client layout/size changes are corrected immediately outside combat and deferred safely during combat.
- Native button texture alpha remains suppressed through hover, pressed and animation state changes. Suite icons and click effects remain visible.
- Native click handlers stay intact. Disabling restores each button's parent, position, size, scale and texture alpha.
- 29 Lua files compile/load and 62 offline scenario groups pass. Visual hover and menu behavior require a game test.

# v0.6.4

- Removed nameplates and their preview from Move Frames, including the settings button. Legacy saved offsets are discarded.
- Nameplates stay centered on each native unit plate; independent size setting from 60% to 140%.
- Separate enemy, friendly-player and friendly-NPC toggles. Default: enemies only. Client visibility settings defer during combat and restore when the module is disabled.
- 29 Lua files load; 61 offline scenario groups pass.

# v0.6.3

- Main menu icons now skin the actual native hardware-click buttons directly. Removed secure scripted-click forwarding, which can be rejected by the client for restricted native buttons.
- Retained native click handlers, disabled states, tooltips and the suite icon/click-effect styling. Disabling restores original button sizes, points, artwork and mouse state.
- Every subsequent addition or fix increments the addon version in Core/Init.lua and ForeverSuite.toc and gets a changelog entry.
- Includes the recent icon-free nameplates, bold grid centerlines, live frame dragging, and Gear placement beside the fully skinned bag bar.
- 29 Lua files compile/load; 60 offline scenario groups pass. Native menu clicks still need an in-game check after copying the update.

# v0.6.2

- Removed the decorative nameplate icon and expanded the health bar into its space, including the Move Frames preview.

- Character Info: six illustrated tabs, dark panels and a shared clean font. Native equipment, models and page actions remain available.
- Shared Arial Narrow font across suite windows, HUD labels and native action labels.
- Rich fantasy icon atlas with gold click flashes. Secure main-menu proxies keep native buttons in their original containers.
- Bag bar sits bottom-right with suite borders and original bag icons. Native action slot artwork and main bar decoration are hidden when enabled.
- Move Frames in the Control Center: grid snapping, draggable handles, mouse-wheel sizing, saved positions, Cancel and Reset. Moving stops in combat.
- Custom nameplates replace native visuals with suite health bars, icons, cast/channel bars and debuffs. Player bars use class colors; hostile NPC bars are red. Native target clicks remain available.
- Nameplate preview in Move Frames controls the shared offset and scale. Pooled native frames restore when removed or disabled; forbidden client frames are skipped.
- Lua 5.1 syntax/startup: 29 files; 58 offline scenario groups pass. Live protected actions and visual placement still require in-game testing.

# Changelog

## 0.6.1 - 2026-10-04

- Add compact secure player/target frames with mirrored portraits, health/power and cast/channel bars.
- Use class colors for players, red for hostile creatures, amber for neutral and green for friendly creatures.
- Add a dark/cyan skin and central layout for native action bars, retaining native actions and paging.
- Move the main menu to the top-left with 16 original cyan/gold icon assets, hover/press feedback and notification indicators.
- Add native nameplate skins with the same health colors; forbidden plates are skipped.
- Add three Settings cards, size controls and movement handles; protected changes defer until combat ends.
- Preserve SavedVariables and allow module disable to restore native visuals.
- All 26 Lua files compile; 55 offline scenario groups pass. Real-client checks remain required.

## 0.6.0 - 2026-10-04

- Add Gear & Durability with an equipment overview, low durability warnings and module settings.
- Repairs use Vendor funds, limits and confirmation without leaving the Gear overview.
- Add item cooldowns and NEW loot markers to Bags; hovering acknowledges new items.
- Manual Sell junk actions open a paginated review with quantities and expected proceeds.
- Changed sale plans require confirmation again; newly arrived junk is excluded from a confirmed batch.
- Preserve automatic selling when explicitly enabled in Vendor settings.
- All 20 Lua files compile and 47 offline scenario groups pass.

## 0.5.5 - 2026-10-04

- Group advanced Bags controls under Junk highlights and Bag opening and display.
- Place highlight color beside brightness below the highlight toggles.
- Place merchant opening alongside native replacement and empty-space options.
- Preserve values and saving behavior; all 41 offline scenarios pass.

## 0.5.4 - 2026-10-04

- Add Ammo detection for projectile-class arrows and bullets.
- Map all 21 client item classes to suitable automatic categories.
- Retain numeric subclass IDs to classify miscellaneous reagents, pets, mounts, holiday items and mount equipment.
- Add category filters and manual assignments for the new groups.
- Expand category heading pool and use a compact two-column filter menu.
- Preserve Favorites, quest/sale priority and all transaction protections.
- Pass 41 offline scenario groups, including all classes and layout boundaries.

## 0.5.3 - 2026-10-04

- Add a fixed Favorites category above all other inventory categories.
- Tag Hearthstone (6948) as a favorite by default.
- Add Add to Favorites/Remove favorite item actions and a Favorite tooltip line.
- Save item-ID favorites, including explicit removal of the default favorite.
- Keep favorite grouping independent of sale protections and junk rules.
- Pass 40 offline scenario groups.

## 0.5.2 - 2026-10-04

- Use SecureActionButtonTemplate for right-click item use and the Use item button.
- Remove direct insecure bag-item use calls that can block Hearthstone casting.
- Revalidate exact bag/slot identity before clicks; suppress secure item actions at merchants, for stale/locked items and while the cursor or transactions are busy.
- Preserve template click handling and keep merchant sales on the quantity-aware Vendor route.
- Hide inventory securely during combat and defer protected inventory updates until combat ends.
- Show Always Keep once in the item tooltip.
- Pass 39 offline scenario groups, including secure click attributes and combat guards.

## 0.5.1 - 2026-10-04

- Replace the large inventory dashboard with a compact bottom-right bag in ForeverSuite style.
- Use 38px square items, 12 columns, collapsible categories and content-driven height.
- Move selected-item actions into a separate popup; keep settings in the Control Center.
- Add saved inventory size choices (70/85/100/115 percent), dragging and Reset position.
- Suppress native carried frames synchronously to avoid a visible deferred hide cycle.
- Honor the outermost bag API intent, including OpenBackpack calling ToggleBackpack.
- Use container bag IDs rather than frame IDs and support individual OpenBag/CloseBag.
- Check immediate suppression, repeated native re-show, compact geometry and persisted preferences.

## 0.5.0 - 2026-10-04

- Connect normal backpack/bag controls to the skinned, automatically categorized Bags window outside combat.
- Keep native bags available during combat, when Bags is disabled, or when replacement is turned off.
- Simplify Bags with a category filter, hidden empty spaces, selection-based actions and More options.
- Show sell, repair and shopping actions only at a merchant; hide unnecessary pagination.
- Make Control Center cards and Settings buttons open the correct module settings, including disabled modules.
- Separate basic Bags/Vendor preferences and move detailed controls into Advanced settings.
- Add Back to Control Center navigation and a dark/gold Vendor skin.
- Preserve item rules and protection checks; migrate old empty-slot display preferences once.
- Verify 18 Lua files and 37 offline scenario groups, including native bag redirection.

## 0.4.0 - 2026-10-04

- Make /fs the central Control Center with settings inside one window.
- Add distinct Bags/Vendor module cards, themed icons, hover and click effects.
- Add persistent module enable/disable controls, preserving item rules.
- Add Open buttons and a direct Reload UI button at the bottom.
- Keep legacy commands as optional macro shortcuts; simplify welcome/help text.

## 0.3.1 - 2026-10-04

- Make Sort Bags restore visibly grouped categories independently of native sorting.
- Automatically group inventory under named sections; allow saved item-ID categories.
- Add a flat dark/cyan bag skin and screen-size scaling.
- Add bag settings for shared Vendor rules, glow, automation and budgets.
- Add sell, repair confirmation, restock, buyback and visit history inside Bags.
- Open Bags at merchants by default with a configurable preference.
- Add a custom logo to the addon list, minimap and suite windows.
- Shorten addon-list notes to one plain English sentence.

## 0.3.0 - 2026-10-04

- Add /fs bags, core settings shortcut and right-click minimap access.
- Add combined carried-bag grid, pagination, literal search and category filters.
- Add visual ordering and client bag sorting, free capacity and empty-slot placement.
- Share Vendor junk glow, Always Keep and stock reserves with bag item controls.
- Add absent-item Stock overview, editable keep quantities and restock targets.
- Add eligible sale preview away from merchants and safe selected partial-stack sales.
- Revalidate moved items and block item actions in combat or during Vendor operations.
- Upgrade settings to schema 3 while preserving existing Vendor rules.

## 0.2.0 - 2026-10-04

- Add Vendor & Junk Rules through /fs vendor and core settings.
- Add manual, automatic gray-junk and custom-rule sale modes.
- Add explicit item-ID junk rules, Always Keep and carried-stock reserves.
- Add per-item stock targets, gold-only restocking and per-visit budgets.
- Add personal/guild repair choices, repair limits and quote confirmation.
- Add live merchant buyback and confirmed visit reports/history.
- Add configurable pulsing junk borders to Overview and Blizzard bag icons.
- Distinguish partial-stack eligibility with amber and a quantity label.
- Add integration APIs for future module protections and third-party bag buttons.
- Preserve existing core settings and force English for legacy language preferences.

## 0.1.0

- Add core, SavedVariables, slash commands, settings window and minimap button.
- Use English-only UI.
