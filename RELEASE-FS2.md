# ForeverSuite 2.0 naar GitHub

De [stabiele versie 2.0.0](https://github.com/Bovahkiin/ForeverSuite/releases/tag/v2.0.0) is gepubliceerd voor WoW Forever, interface 16001. Deze checklist gebruikt 2.0.0 als voorbeeld. Kies voor iedere volgende release een nieuw versienummer en pas de opdrachten aan.

## Voor de volgende release

- [ ] Controleer de basiscommit en de volledige diff op de actuele standaardbranch. Bewaar de roadmap, historische tags en releases. De builder leest uitsluitend de vier pakketten onder `work/Overhaul/Interface/AddOns`.
- [ ] Controleer tags, releases en concepten. Gebruik elk versienummer eenmaal. Werk de vier TOC's, de builder en de release notes gezamenlijk bij.
- [ ] Draai vanuit de projectroot met Python 3.12, de dependencies uit `work/requirements-ci.txt` en Lua 5.1 de volgende controles.

```sh
python -B work/build_github_release.py --check
python -B work/check_release_pipeline.py
python -B work/check_removed_features.py --strict
lua5.1 work/validate_talents.lua
luacheck work/Overhaul/Interface/AddOns
python -B work/build_github_release.py
```

De laatste opdracht bouwt, test en kopieert dezelfde ZIP naar `dist/fs2-2.0.0/`. In die map staan ook de SHA-256, release notes en release-info.json. Controleer daar de ZIP met `sha256sum -c ForeverSuite-2.0.0-forever.sha256`. Verwacht alleen ForeverSuite, ForeverSuite_GearData, ForeverSuite_ProfessionData en ForeverSuite_GuideData. De drie datapakketten laden op aanvraag. De licentie en bronvermelding van GuideData horen bij het pakket.

## Live acceptatie

- [ ] Test in een aparte WoW-testomgeving. Controleer login, /fs, reload en de [overdracht](OVERDRACHT.md) met meerdere personages en met beide oude opslagvormen. Controleer dat er maar een versie geladen is.
- [ ] Test import zonder toestemming, met toestemming en na een nieuwe preview. Gebruik uitsluitend waardeloze testvoorwerpen. Controleer keep-lijsten, voorraadreserves, reparatiekosten en restock. Test volle lijsten en Undo.
- [ ] Wissel profielen rond combat, activeer externe bag- en nameplateproviders en controleer Disable All na een reload. Test secure knoppen en controleer /fs errors en taintlogs.
- [ ] Meet FPS en geheugengebruik met dezelfde instellingen solo, in dungeon en raid. Controleer kaarttegels, zoom en pinnen bij meerdere resoluties en UI-schalen.

## Bestaande Actions

- [ ] Laat na toestemming CI op de beoogde commit slagen, inclusief beide testhelften A en B. Controleer of de GitHub-tokenrechten een PR op update/talent-data toestaan. De maandelijkse taak draait op de eerste dag om 06.00 UTC. Een mislukte fetch, ontbrekende gids of oude catalogus stopt de update. Beoordeel wijzigingen in gidsidentiteit handmatig. Gebruik nooit een bestaand nummer voor een afwijkende puntenverdeling.
- [ ] Start uitsluitend na toestemming de bestaande Build ForeverSuite Release op de standaardbranch met publish uit. Controleer het concept, de commit, ZIP, checksum en notes. Verwacht v2.0.0 zonder prereleasevlag. Publiceer een gecontroleerd concept via Releases. Een tweede dispatch met dezelfde tag wordt geweigerd.
- [ ] Controleer na publicatie de werkelijke download en de checksum van de GitHub-build. ZIP-tijdstempels kunnen tussen builds verschillen. Controleer de mapnamen en de laadbare bestanden. Een concept mag geen upload of aankondiging veroorzaken. Controleer dat de eerdere stabiele distributie bereikbaar blijft.
- [ ] Controleer accountgegevens en GuideDB per personage voor en na herladen. Test herstel uit back-up en een geblokkeerde overdracht bij een nieuwere schemaversie.
- [ ] Controleer vóór stable CurseForge-project 1807261, WoW Forever type 88568, CURSEFORGE_WOW_VERSION (standaard 1.60.1), CURSEFORGE_API_TOKEN en DISCORD_RELEASE_WEBHOOK zonder waarden in logs te zetten. Houd de bestaande GitHub-assetnaam ForeverSuite-<versie>-forever.zip aan. Controleer WowUp-herkenning via de bestaande distributie en de lokale WOWUP_DATA-koppeling. Er is geen afzonderlijke WowUp-uploadjob. Het bestaande Discord-beleid kan bij 2.0.0 iedereen vermelden.

## Herstel van historische broncode

Gebruik een aparte, lege doelmap om een eerdere versie te bekijken. De tag [v1.0.30](https://github.com/Bovahkiin/ForeverSuite/tree/v1.0.30) hoort bij commit `8c421dbcd04532ddc16ad309ceadb0d360f35446`. De tag [v2.0.0](https://github.com/Bovahkiin/ForeverSuite/tree/v2.0.0) op `53f8b426a86dab754bbd73d765adb5eef50fc63a` bevat de volledige bron direct voor de opruiming, inclusief de bijgewerkte talentgegevens.

```sh
git clone --branch v1.0.30 --single-branch https://github.com/Bovahkiin/ForeverSuite.git ForeverSuite-restore-1.0.30
git -C ForeverSuite-restore-1.0.30 rev-parse HEAD
```

Gebruik `git revert` op een aparte reviewbranch als de opruimcommit moet worden teruggedraaid. Controleer de wijzigingen, bouw de vier pakketten en vergelijk de uitgepakte bestanden met de huidige release voordat je de wijziging samenvoegt. Laat gebruikersgegevens en de spelinstallatie ongemoeid.
