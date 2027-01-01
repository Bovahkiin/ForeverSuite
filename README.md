# ForeverSuite 2.0

De actieve versie voor WoW Forever is **ForeverSuite 2.0**. Open het Control Center met `/fs` of de minimapknop.

- [GitHub-release](https://github.com/Bovahkiin/ForeverSuite/releases/latest) · [CurseForge](https://www.curseforge.com/wow/addons/foreversuite-by-deluxiz) · [WowUp](https://wowup.io/addons/2797977)
- [Instellingen veilig overzetten](OVERDRACHT.md)
- [Handleiding](work/Overhaul/LEESMIJ.md) · [Leveling, dag- en weekquests en reputaties](work/Overhaul/GUIDE.md) · [Spelvensters](work/Overhaul/Spelvensters.md)
- [Broncode en de drie datapakketten](work/Overhaul/Interface/AddOns)
- [Legacyarchief van 1.0.30](https://github.com/Bovahkiin/ForeverSuite/tree/v1.0.30)

## Bouwen en testen

Gebruik Python 3.12 met de pakketten uit `work/requirements-ci.txt`. Met `work\Test-Addon.cmd --no-pause` bouw en controleer je de vier pakketten in de Lua 5.1-simulator. De uitvoer staat in `work/Overhaul/ForeverSuite-2.0.0-forever.zip`. Deze test wijzigt de spelinstallatie niet.

## GitHub en distributie

De bestaande [releaseworkflow](.github/workflows/release.yml) bouwt en test de vier FS2-pakketten. Gebruik lokaal `python -B work/build_github_release.py` voor dezelfde kandidaat met checksum en release notes. De uitvoer staat onder `dist/fs2-2.0.0/`. De builder accepteert stabiele 2.x-versies. De stabiele CurseForge- en Discord-workflows slaan prereleases over.

Bekijk de [releasechecklist en herstelroute](RELEASE-FS2.md) en het [changelog](CHANGELOG.md). De bestaande [talentupdate](.github/workflows/update-data.yml) gebruikt tijdelijke bronbestanden en bewaakt de identiteit van de 76 oorspronkelijke gidsen.

## Community themes

De [pluginhandleiding](docs/PLUGIN_API.md) beschrijft het aanleveren van een thema. Vertalingen staan onder [Localization](work/Overhaul/Interface/AddOns/ForeverSuite/Localization/Modules.lua).

## Catalogi en afbeeldingen

De maandelijkse workflow controleert alleen [talentgidsen](work/Overhaul/Interface/AddOns/ForeverSuite/Modules/TalentAdvisor/DATA_SOURCES.md). De [questcatalogus](work/Overhaul/Interface/AddOns/ForeverSuite_GuideData/DATA_SOURCES.md), [uitrusting](work/Overhaul/Interface/AddOns/ForeverSuite_GearData/DATA_SOURCES.md) en [beroepen en verzamelroutes](work/Overhaul/Interface/AddOns/ForeverSuite_ProfessionData/DATA_SOURCES.md) worden apart gecontroleerd. Dag- en weekaanbiedingen hangen af van je personage en de spelserver.

De scripts `work/build_gear_catalog.py` en `work/build_profession_catalog.py` verwachten een map met de invoerbestanden uit de bijbehorende bronbeschrijving. Vergelijk de resultaten in `dist/catalogs` met de bestaande catalogi voordat je een wijziging overneemt. Gebruik de versie van de gegevensbron die in het script staat.

De beeldgenerators schrijven hun voorstellen naar `dist/artwork`. Maak eerst de Blender-iconen met `work/render_menu_icons.py` in een aparte uitvoermap. Geef deze map aan `work/build_themed_icons.py`. Draai daarna `work/generate_four_themes.py` om de vier thema's te genereren. Zonder nieuwe renders gebruikt dit script de atlas van FS2. De [mediagids](.github/RELEASE_MEDIA.md) beschrijft de publicatie van beelden.

## Historische versie

Versie 1.0.30 blijft beschikbaar als naslagwerk en bron van assets. Ontwikkeling, tests en nieuwe pakketten horen bij FS2.
