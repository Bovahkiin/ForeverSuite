# ForeverSuite 2.0 roadmap

## Technical follow-ups

- **Restore Bags layout tests.** Tests for Quartermaster and the storage layouts were removed with the bank window and need rewriting against the Bags code alone.
- **Raid frames in the new style.** Apply the compact look to the raid grid.
- **Localisation.** About 2,400 English strings sit in the code; extract them before translating.

## Highest priority

| Feature | Scope |
| --- | --- |
| DataHub expansion | Extend recorded account sections as new account tools grow. |
| Alt Tracker expansion | Extend recorded character views as DataHub sections grow. |
| Community UI Presets (online) | Online discovery and server-backed submission for shared presets. |

## Medium priority

| Feature | Scope |
| --- | --- |
| Achievement Tracker | Track the Forever Legacy Challenges the client makes available, with progress and completion filters. |
| Reputation Tracker | Track standings, rank progress, and watched factions. Show saved snapshots when viewing another character. |
| Statistics Dashboard | Show recorded character and account activity, with date and character filters where data is available. |
| Guild Tools expansion | Build on member favorites and private notes with shared guild tools where appropriate. |

## Long term

| Feature | Scope |
| --- | --- |
| Plugin API | Document versioned extension points for addon developers. |
| Online preset repository | Make shared presets discoverable online, with version information and the same preview and import flow used by the addon. |
| Community themes marketplace | Let creators submit themes that players can browse and preview before installing. |
| Guild profile sharing | Let members share selected profiles with their guild while preserving control over which settings are included. |

## Build order

1. Complete the remaining technical follow-ups (Bags layout tests, compact raid frames, and string extraction for localisation).
2. Extend DataHub and Alt Tracker with Achievement Tracker, Reputation Tracker, and Statistics Dashboard views.
3. Build online sharing and extensibility (Plugin API, online preset/theme repositories, and guild profile sharing).

---

## Archive

The ForeverSuite 0.8.0 delivery overview and its status notes are kept in
[docs/archive/ROADMAP-0.8.0.md](docs/archive/ROADMAP-0.8.0.md).
