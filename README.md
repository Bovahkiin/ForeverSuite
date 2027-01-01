# ForeverSuite 2.0

![ForeverSuite with the Celestial Titan theme](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.github/social-preview.jpg)

ForeverSuite 2.0 (FS2) brings profiles, interface layouts and gameplay tools together in WoW Forever. Open the Control Center with `/fs` or the minimap button.

- [Latest GitHub release](https://github.com/Bovahkiin/ForeverSuite/releases/latest) · [CurseForge](https://www.curseforge.com/wow/addons/foreversuite-by-deluxiz) · [WowUp](https://wowup.io/addons/2797977)
- [Transfer your settings safely](SETTINGS_TRANSFER.md)
- [Player manual](work/Overhaul/README.md) · [Leveling, daily and weekly quests, and reputation](work/Overhaul/GUIDE.md) · [Game windows](work/Overhaul/GAME_WINDOWS.md)
- [Addon source and all three data packs](work/Overhaul/Interface/AddOns)
- [Version 1.0.30 archive](https://github.com/Bovahkiin/ForeverSuite/tree/v1.0.30)

## In-game screenshots

![Control Center in WoW Forever](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/01-control-center.png)

[Character information](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/02-character.png) · [Talents and Talent Advisor](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/03-talents.png) · [Action bars](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/04-action-bars.png) · [Navigation](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/05-navigation.png) · [Inventory](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/06-inventory.png) · [Tool library](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/07-tool-library.png) · [Modules](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/08-modules.png) · [Themes](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/09-themes.png) · [Theme Editor](https://raw.githubusercontent.com/Bovahkiin/ForeverSuite/main/.previews/10-theme-editor.png)

The navigation preview combines three crops of one screenshot. Names, chat and personal details are hidden.

## Build and test

Use Python 3.12 with the packages in `work/requirements-ci.txt`. From the repository root, run `work\Test-Addon.cmd --no-pause` to build all four packs and test them in the Lua 5.1 simulator. The ZIP is written to `work/Overhaul/ForeverSuite-2.0.2-forever.zip`. The tests leave the game installation untouched.

## GitHub and distribution

The [release workflow](.github/workflows/release.yml) builds and tests the four FS2 packs. Run `python -B work/build_github_release.py` locally to produce the same candidate, checksum and release notes under `dist/fs2-2.0.2/`. The builder accepts stable 2.x versions. The CurseForge and Discord workflows skip prereleases.

See the [release and recovery checklist](RELEASE-FS2.md) and [changelog](CHANGELOG.md). The [talent update workflow](.github/workflows/update-data.yml) stages its inputs in a temporary directory and checks that all 76 original guide IDs still identify the same builds.

## Community themes

The [plugin guide](docs/PLUGIN_API.md) explains how to contribute a theme. Module labels are in [Localization](work/Overhaul/Interface/AddOns/ForeverSuite/Localization/Modules.lua).

## Catalogs and artwork

The monthly workflow checks [talent guides](work/Overhaul/Interface/AddOns/ForeverSuite/Modules/TalentAdvisor/DATA_SOURCES.md) only. The [quest catalog](work/Overhaul/Interface/AddOns/ForeverSuite_GuideData/DATA_SOURCES.md), [gear sources](work/Overhaul/Interface/AddOns/ForeverSuite_GearData/DATA_SOURCES.md) and [professions and gathering routes](work/Overhaul/Interface/AddOns/ForeverSuite_ProfessionData/DATA_SOURCES.md) have separate review processes. Daily and weekly offers depend on your character and realm.

Pass the input directory described in each catalog's source notes to `work/build_gear_catalog.py` or `work/build_profession_catalog.py`. Use the source revision pinned in [catalog_sources.py](work/catalog_sources.py). Compare the output in `dist/catalogs` with the existing catalogs before applying an update.

The artwork generators write drafts to `dist/artwork`. Render the Blender icons to a separate directory with `work/render_menu_icons.py`, then pass that directory to `work/build_themed_icons.py`. Run `work/generate_four_themes.py` to generate the four themes. If you have no new renders, the script uses the FS2 atlas. The [media guide](.github/RELEASE_MEDIA.md) covers publishing images.

## Historical version

Version 1.0.30 remains available for reference and asset recovery. Use FS2 for development, testing and new packages.
