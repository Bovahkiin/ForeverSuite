# ForeverSuite 2.0 Beta naar GitHub

Doel is de bestaande repository [Bovahkiin/ForeverSuite](https://github.com/Bovahkiin/ForeverSuite). De huidige kandidaat is `2.0.0-beta.1` voor WoW Forever, interface 16001. Publicatie is een aparte beslissing.

## Vóór de eerste push

- [ ] Controleer de migratiecommit met `git diff --stat HEAD^ HEAD`. Controleer dat de werkmap schoon is en dat de basis overeenkomt met de actuele standaardbranch.
- [ ] Laat de bestaande roadmap ongewijzigd. Laat de historische tags, releases en lokale map Legacy intact. De oudere bron kan voor de eerste FS2-test nog in Git bestaan. De FS2-builder gebruikt uitsluitend `work/Overhaul/Interface/AddOns`.
- [ ] Controleer in GitHub Releases ook concepten. Gebruik de eerste beta alleen als de tag vrij is. Bij een eerdere publieke test met dezelfde versie kies je de volgende vrije bèta, werk je alle vier TOC's, build.py, versieafhankelijke tests, LEESMIJ en changelog bij en bouw je opnieuw.
- [ ] Draai vanuit de projectroot met Python 3.12, de dependencies uit `work/requirements-ci.txt` en Lua 5.1 de volgende controles.

```sh
python -B work/build_github_release.py --check
python -B work/check_release_pipeline.py
python -B work/check_removed_features.py --strict
lua5.1 work/validate_talents.lua
luacheck work/Overhaul/Interface/AddOns
python -B work/build_github_release.py
```

De laatste opdracht bouwt, test en kopieert dezelfde ZIP naar `dist/fs2-2.0.0-beta.1/`. In die map staan ook de SHA-256, release notes en release-info.json. Controleer daar de ZIP met `sha256sum -c ForeverSuite-2.0.0-beta.1-forever.sha256`. Verwacht alleen ForeverSuiteBeta, ForeverSuiteBeta_GearData, ForeverSuiteBeta_ProfessionData en ForeverSuiteBeta_GuideData. De drie datapakketten laden op aanvraag. De licentie en bronvermelding van GuideData horen bij het pakket.

## Live acceptatie

- [ ] Test in een aparte WoW-testomgeving. Controleer login, /fsbeta, /fs, reload, aparte instellingen en de blokkade wanneer de oorspronkelijke addon actief is.
- [ ] Test import zonder toestemming, met toestemming en na een nieuwe preview. Gebruik uitsluitend waardeloze testvoorwerpen. Controleer keep-lijsten, voorraadreserves, reparatiekosten en restock. Test volle lijsten en Undo.
- [ ] Wissel profielen rond combat, activeer externe bag- en nameplateproviders en controleer Disable All na een reload. Test secure knoppen en controleer /fsbeta errors en taintlogs.
- [ ] Meet FPS en geheugengebruik met dezelfde instellingen solo, in dungeon en raid. Controleer kaarttegels, zoom en pinnen bij meerdere resoluties en UI-schalen.

## Bestaande Actions

- [ ] Laat na toestemming CI op de beoogde commit slagen, inclusief beide testhelften A en B. Controleer of de GitHub-tokenrechten een PR op update/talent-data toestaan. De maandelijkse taak draait op de eerste dag om 06.00 UTC. Een mislukte fetch, ontbrekende gids of oude catalogus stopt de update. Beoordeel wijzigingen in gidsidentiteit handmatig. Gebruik nooit een bestaand nummer voor een afwijkende puntenverdeling.
- [ ] Start uitsluitend na toestemming de bestaande Build ForeverSuite Release op de standaardbranch met publish uit. Controleer het concept, de commit, ZIP, checksum en notes. De beta krijgt prerelease en wordt geen latest. Publiceer een gecontroleerd concept via Releases. Een tweede dispatch met dezelfde tag wordt geweigerd.
- [ ] Controleer na publicatie de werkelijke download en de checksum van de GitHub-build. ZIP-tijdstempels kunnen tussen builds verschillen. Controleer de mapnamen en de laadbare bestanden. Een beta mag geen stabiele CurseForge-upload of Discord-aankondiging veroorzaken. Controleer dat de eerdere stabiele distributie bereikbaar blijft.
- [ ] Voor stable is expliciete versie- en migratiekeuze nodig. Advies is 2.0.0 na live acceptatie. De huidige builder weigert stable. Bereid eerst de definitieve map ForeverSuite en de drie bijbehorende companionmappen, instellingenmigratie, stabiele slashregistratie en tests van het werkelijk te publiceren pakket voor. Hef daarna alleen de beta-beperkingen van builder en releasejob op. Behoud de controle op bestaande tags, draft en prerelease.
- [ ] Controleer vóór stable CurseForge-project 1807261, WoW Forever type 88568, CURSEFORGE_WOW_VERSION (standaard 1.60.1), CURSEFORGE_API_TOKEN en DISCORD_RELEASE_WEBHOOK zonder waarden in logs te zetten. Houd de bestaande GitHub-assetnaam ForeverSuite-<versie>-forever.zip aan. Controleer WowUp-herkenning via de bestaande distributie en de lokale WOWUP_DATA-koppeling. Er is geen afzonderlijke WowUp-uploadjob. Het bestaande Discord-beleid kan bij 2.0.0 iedereen vermelden.

## Opruimen na bewezen stabiele overstap

1. Wacht tot de stabiele GitHub-download, checksum, installatie, bestaande distributiekanalen, profielmigratie en hersteltest zijn bevestigd. Een gepubliceerde beta is onvoldoende.
2. Verifieer de tag [v1.0.30](https://github.com/Bovahkiin/ForeverSuite/tree/v1.0.30) op commit `8c421dbcd04532ddc16ad309ceadb0d360f35446`. Herstel ter controle in een aparte, lege map met `git clone --branch v1.0.30 --single-branch https://github.com/Bovahkiin/ForeverSuite.git ForeverSuite-restore-1.0.30`. Vergelijk met de lokale archiefinventaris en releasechecksums. Bewaar unieke lokale bestanden als ze niet via de tag of release kunnen worden hersteld.
3. Controleer wat nog bestaat van de oude root-TOC, Core, UI, Modules, Assets, twee oude datapakketten, previews en oude work-tools. Ruim uitsluitend de vervangen 1.x-paden op in een afzonderlijk beoordeelde wijziging. Behoud alle actieve FS2-assets, talent-ID-verwijzingen, licenties, credits, workflows en tests. Het pakket heeft geen runtimeafhankelijkheid van Legacy.
4. Herhaal de schone build en in-game rooktest. Verwijder de lokale Legacy/1.0.30-map en archieven pas na een gecontroleerde herstelroute en bevestiging van de definitieve verwijdering. Werk verwijzingen naar lokale archieven dan bij. Laat historische tags, online releases en SavedVariables ongemoeid.
