# ForeverSuite 2.0 roadmap

## Technical follow-ups

- **Localisation.** Core localisation helpers (`FS:RegisterLocale`, `FS:Tr`, `GetLocale()` fallback) and Control Center strings are extracted; extract the remaining module strings before translating.

## Highest priority

| Feature | Scope |
| --- | --- |
| DataHub expansion | Extend recorded account sections as new account tools grow. |
| Alt Tracker expansion | Extend recorded character views as DataHub sections grow. |
| Community UI Presets (online) | Online discovery and server-backed submission for shared presets. |

## Medium priority

| Feature | Scope |
| --- | --- |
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

1. Finish extracting remaining module strings for localisation.
2. Extend DataHub and Alt Tracker with the Statistics Dashboard and guild tools expansion.
3. Build online sharing and extensibility (Plugin API, online preset/theme repositories, and guild profile sharing).

---

## Archive

The ForeverSuite 0.8.0 delivery overview and its status notes are kept in
[docs/archive/ROADMAP-0.8.0.md](docs/archive/ROADMAP-0.8.0.md).
