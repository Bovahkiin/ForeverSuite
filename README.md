# ForeverSuite 2.0

De actieve versie voor WoW Forever is **ForeverSuite 2.0**. Open het Control Center met `/fs` of de minimapknop.

- [Instellingen veilig overzetten](OVERDRACHT.md)
- [Handleiding en live testen](work/Overhaul/LEESMIJ.md)
- [Broncode en de drie datapakketten](work/Overhaul/Interface/AddOns)
- [Legacyarchief van 1.0.30](https://github.com/Bovahkiin/ForeverSuite/tree/v1.0.30)

## Bouwen en testen

Gebruik Python 3.12 met de pakketten uit `work/requirements-ci.txt`. Met `work\Test-Addon.cmd --no-pause` bouw en controleer je de vier pakketten in de Lua 5.1-simulator. De uitvoer staat in `work/Overhaul/ForeverSuite-2.0.0-forever.zip`. Deze test wijzigt de spelinstallatie niet.

## GitHub en distributie

De bestaande [releaseworkflow](.github/workflows/release.yml) bouwt en test de vier FS2-pakketten. Gebruik lokaal `python -B work/build_github_release.py` voor dezelfde kandidaat met checksum en release notes. De uitvoer staat onder `dist/fs2-2.0.0/`. De builder accepteert stabiele 2.x-versies. De stabiele CurseForge- en Discord-workflows slaan prereleases over.

Bekijk de [releasechecklist en herstelroute](RELEASE-FS2.md) en het [changelog](CHANGELOG.md). De bestaande [talentupdate](.github/workflows/update-data.yml) gebruikt tijdelijke bronbestanden en bewaakt de identiteit van de 76 oorspronkelijke gidsen.

## Historische versie

Versie 1.0.30 blijft beschikbaar als naslagwerk en bron van assets. Ontwikkeling, tests en nieuwe pakketten horen bij FS2.
