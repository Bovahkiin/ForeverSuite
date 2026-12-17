# ForeverSuite 2.0 roadmap

## Recently delivered (1.0.20 to 1.0.25)

- Unit frames: compact target and focus with the percentage large on the bar and the absolute value underneath; the health bar matches the player frame.
- Party frames: compact layout with the class icon next to the name and class-coloured names.
- Player frame: portrait removed and bars at full width; health and power text drawn on their bars.
- Unit frames: decorative theme borders, portrait ring and thick corners hidden; thin edges kept.
- Cast bar matches the target and focus frame width and shows the remaining time.
- ZZZ indicator on the player frame while resting, coloured by the active theme.
- Bags: Deposit materials moves crafting materials into the open bank in one click (totems stay put); Protect gear toggle in the toolbar; tools menu opens upward near the bottom of the screen.
- Bank: the ForeverSuite bank window is retired. Visiting a banker opens the Bags window beside the original bank.
- Bank cleanup: the unused bank window code and its options are removed.
- Control Center: Tools, Settings, Modules and Profiles are scrolling sections in a sidebar, search filters tools and modules together, and the Quick Tour has four steps.
- Layout Presets: a more detailed preview, a working Back button and the Edit Mode action bar layout where the game supports it.
- Move Frames: the damage meter and chat window can be moved.
- Support: `/fs diag` opens a support report you can copy.
- Bags: protected items show why they are kept in their tooltip.
- Talent Advisor: talent catalog and guide builds refreshed.
- Internal: the version is read from the .toc, and CI checks that removed features stay removed.

## Technical follow-ups

- **Compact auction price cache (P1-2).** Store one number per item instead of a table, with one scan timestamp. Saves about 75% of memory and SavedVariables space. Needs a hub migration and the readers in AuctionHouse Init, Scan and Tooltips updated together.
- **Restore Bags layout tests.** Tests for Quartermaster and the storage layouts were removed with the bank window and need rewriting against the Bags code alone.
- **Raid frames in the new style.** Apply the compact look and class colours to the raid grid.
- **Localisation.** About 2,400 English strings sit in the code; extract them before translating.

## My ideas

- Use a theme-styled icon instead of the ZZZ text for the rested indicator.
- Show tank and healer role icons next to party names.
- A guild bank version of Deposit materials, using the same button.

## Highest priority

| Feature | Scope |
| --- | --- |
| Community UI Presets | Local foundation delivered in 1.0.19: bounded preset metadata, secure import/export, section preview, restorable backups and a 40-entry preset library in Profile Center. Online discovery and server-backed marketplace submission remain planned. |
| Setup Wizard | Foundation delivered in 1.0.19: Guided Setup previews layout, theme, text, modules, bags and supported navigation/nameplate choices, then applies the staged setup together. |
| DataHub | Foundation delivered in 1.0.9: a local, versioned account database, one-time Character stock import and automatic character identity updates. Extend its recorded sections as the account tools grow. |
| Alt Tracker | First view delivered in 1.0.11: known characters, levels, professions, gear and bags; search by realm/name/class/faction, sorting and snapshot dates. Extend recorded sections as needed. |
| Discord Feature Voting | Create a dedicated space for feature proposals, votes, and visible status updates. Use voting to inform roadmap decisions. |

## Medium priority

| Feature | Scope |
| --- | --- |
| Achievement Tracker | Track the Forever Legacy Challenges the client makes available, with progress and completion filters. |
| Reputation Tracker | Track standings, rank progress, and watched factions. Show saved snapshots when viewing another character. |
| Statistics Dashboard | Show recorded character and account activity, with date and character filters where data is available. |
| Guild Tools expansion | Build on member favorites and private notes, with easier roster filtering and shared guild tools where appropriate. |

## Long term

| Feature | Scope |
| --- | --- |
| Plugin API | Document versioned extension points for addon developers. |
| Online preset repository | Make shared presets discoverable online, with version information and the same preview and import flow used by the addon. |
| Community themes marketplace | Let creators submit themes that players can browse and preview before installing. |
| Guild profile sharing | Let members share selected profiles with their guild while preserving control over which settings are included. |

## Build order

1. Build on the DataHub and Alt Tracker foundations delivered in 1.0.9 and 1.0.11.
2. Extend the current profile import flow for Community UI Presets and connect it to the Setup Wizard.
3. Set up Discord Feature Voting alongside the addon work so players can weigh in on the next iterations.

Except for the DataHub and first Alt Tracker view noted above, these items remain planned. The earlier delivery overview remains below as a record of shipped work.

---

## Archive

The ForeverSuite 0.8.0 delivery overview and its status notes are kept in
[docs/archive/ROADMAP-0.8.0.md](docs/archive/ROADMAP-0.8.0.md).
