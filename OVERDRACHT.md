# Instellingen voor ForeverSuite 2.0

Sluit WoW volledig en bewaar een aparte kopie van je hele WTF-map en de bestaande addonmappen. Deel deze bestanden nooit. Vervang de vier addonmappen door schone exemplaren uit de gecontroleerde ZIP. Verplaats oudere testaddons buiten AddOns. Laad nooit twee versies tegelijk.

## Gewone upgrade vanaf 1.0.30

Laat de bestanden ForeverSuite.lua staan. De addon gebruikt ForeverSuiteDB, ForeverSuiteStock en ForeverSuiteHub op accountniveau en ForeverSuiteGuideDB per personage. Je hoeft geen script te starten. Controleer na aanmelden de profielen, beschermde items, voorraad, gidsvoortgang en eigen lijsten. Bij een volle lijst blijft uitgestelde inhoud in de profielback-up beschikbaar. Maak eerst ruimte en gebruik daarna `/fs restore lists`.

## Alleen voor gebruikers van een afzonderlijke testinstallatie

WoW leest de opgeslagen bestanden op addonnaam. De volgende optionele stappen werken met kopieën en Python 3.12. Voer ze uit voor de eerste start, alleen met je eigen vertrouwde bestanden.

1. Maak buiten WoW en Git een lege privemap per account en per combinatie van realm en personage. Kopieer uit de bijbehorende SavedVariables-map **ForeverSuite.lua** als **current.lua** en **ForeverSuiteBeta.lua** als **test.lua**. Ontbreekt het eerste bestand werkelijk, laat het weg. Ontbreekt het tweede, sla deze map over. Meng geen accounts of personages.
2. Start vanuit de bronmap een controle. De eerste opdracht schrijft niets. Kies per genoemd conflict precies eenmaal `--keep` voor bestaande gegevens of `--take` voor testgegevens. Kies bij twijfel behoud. Elke keuze geldt voor de hele gegevensgroep, inclusief alle profielen bij DB. Er is geen samenvoeging binnen groepen. Ontbrekende groepen worden uit de andere kopie aangevuld. Controleer automatische verkoop en andere automatisering voordat je een handelaar bezoekt.
3. Voeg alleen bij akkoord `--prepare` toe. Voorbeeld bij precies twee conflicten DB en Hub, en los daarvan een conflict voor GuideDB.

```powershell
python work/migrate_settings.py account D:\FS-private\account --wow-closed
python work/migrate_settings.py account D:\FS-private\account --wow-closed --prepare --keep DB --take Hub
python work/migrate_settings.py character D:\FS-private\realm-character --wow-closed
python work/migrate_settings.py character D:\FS-private\realm-character --wow-closed --prepare --keep GuideDB
```

Stock is een afzonderlijke accountgroep. Zonder conflicten gebruik je alleen `--prepare` naast de controleopties. Stop bij fouten of onbekende schema's. Verander nooit een schemanummer om verder te gaan.

4. Controleer in review de back-ups van de invoer, het voorstel ForeverSuite.lua en checksums.json. Vergelijk de hashes met `Get-FileHash -Algorithm SHA256` voor elke kopie. Herhaal dezelfde opdracht voor verificatie. Een gewijzigd voorstel vereist een nieuwe privemap.
5. Pas na controle en met WoW nog gesloten mag je zelf uitsluitend het voorstel naar de bijbehorende SavedVariables-map als ForeverSuite.lua kopiëren. Dit vervangt het actuele bestand. Controleer dat de originelen sinds de back-up niet gewijzigd zijn. Bewaar beide oorspronkelijke bestanden apart. Controleer de gegevens in WoW per personage, ook na herladen en opnieuw aanmelden. Bij afwijkingen sluit je WoW en herstel je de bij elkaar horende addonmappen en WTF-back-up.
