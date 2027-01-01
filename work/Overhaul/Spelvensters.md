# Spelvensters in ForeverSuite 2.0

**27 nieuwe eigen vensters** in de stijl van het Control Center. Dertien kun je zelf openen, veertien verschijnen bij een spelactie. Bij elf andere vensters gebruikt FS2 de bediening van de spelclient. Welke vensters je ziet, hangt af van je WoW-versie, de actieve modules en de rechten van je personage.

## Bediening

- Open **Settings → FS2 game windows** om de vervangende vensters in of uit te schakelen. Met **WoW** rechtsboven gebruik je waar beschikbaar één keer het oorspronkelijke venster. Een volgend bezoek opent weer FS2.
- Met **Tool library** zoek en open je een functie. De ster zet een snelkoppeling op **Overview**. **Modules** regelt de onderliggende functies. **Dashboard** toont je gekozen widgets. Gebruik `/fs dashboard` om dat scherm direct te openen.
- **Performance mode** op Overview schakelt de laatste stand van je profiel in of uit. De eerste keer gebruikt FS2 **Adaptive**. De schakelaar staat standaard uit. Kies **Dynamic Performance** of `/fs dynamic` om de stand of de FPS-drempel te wijzigen.
- Bij combat wijzigt FS2 geen beschermde vensters. Open een gesloten venster na het gevecht opnieuw. Een functie die de client niet aanbiedt kan FS2 niet activeren.

## Direct te openen

| Venster | Commando | Wat je in FS2 kunt doen |
|---|---|---|
| Wereldkaart | `/fs worldmap` | Zoomen, verschuiven, regio's verkennen, questlocaties bekijken en bestemmingen opslaan. Beheert OpenMap de kaart, dan opent de snelkoppeling in het Control Center de kaartinstellingen. Buiten het Control Center krijgt OpenMap voorrang. |
| Questlog | `/fs questlog` | Doelen lezen, volgen, delen, op de kaart tonen en na bevestiging opgeven. |
| Contacten | `/fs contacts` | Vrienden en notities beheren, fluisteren, uitnodigen, negeerlijst en Who bekijken. |
| Chatkanalen | `/fs channels` | Kanalen en leden zoeken, aansluiten, verlaten en een privébericht voorbereiden. Stemkanalen, wachtwoorden en moderatie blijven bij WoW. |
| Prestaties | `/fs achievements` | Criteria, voortgang, voltooide prestaties en beschikbare Legacy-uitdagingen bekijken. |
| Avonturengids | `/fs journal` | Dungeons, raids, bazen en buit doorzoeken. FS2 gebruikt waar nodig de meegeleverde uitrustingscatalogus. |
| Groepszoeker | `/fs groups` | Activiteiten zoeken, rollen kiezen, een groep vermelden en reageren op spelers. |
| Slagvelden | `/fs pvp` | Slagvelden, wachtrijen, deelname en scores bekijken of beheren waar beschikbaar. |
| Kalender | `/fs calendar` | Maanden en evenementen bekijken en op uitnodigingen reageren. Maak nieuwe evenementen via **WoW**. |
| Macro's | `/fs macros` | Account- en personagemacro's zoeken, bewerken en opslaan. **Choose icon** toont WoW-spreuken en voorwerpen. Kies het vraagteken voor een automatisch icoon, bijvoorbeeld met `#showtooltip`. Bij alleen een tekstwijziging blijft de bestaande icoonkeuze behouden. |
| Klok | `/fs clock` | Klik ook op de HUD-klok. Kies lokale of servertijd, stopwatch, timer of een eenmalige wekker. De FS2-timer en wekker lopen door bij een gesloten venster en eindigen bij uitloggen of herladen. De WoW-wekker blijft apart. |
| Addonbeheer | `/fs addonlist` | Afhankelijkheden controleren en wijzigingen voor het huidige personage bevestigen. Clientonderdelen en ForeverSuite zijn alleen-lezen. Herladen is een aparte keuze. |
| Spelmenu | `/fs gamemenu` | Open het Control Center, Layout Studio, instellingen, sneltoetsen, macro's en addonbeheer. **Log out / Exit game** opent eenmalig het WoW-menu. Klik daar op **Log Out** of **Exit Game**. |

## Vensters die bij een spelactie openen

| Venster | Wat je in FS2 kunt doen |
|---|---|
| Postvak | Lezen, antwoorden, bijlagen ophalen en versturen, retourneren en verwijderen. WoW neemt beschermde stappen voor uitgaande geldpost en rembours over. |
| Handelaar | Prijzen, aantallen en voorraad bekijken, kopen, verkopen, terugkopen en repareren. Afwijkende betaalmiddelen kunnen de WoW-bediening vereisen. |
| Veilinghuis | Zoeken, bieden, uitkopen, een verkoop met borg bekijken, plaatsen en annuleren. Hiervoor moet de client de ondersteunde veilingfuncties aanbieden. |
| Gesprekken | Onderwerpen en beschikbare of lopende quests kiezen. |
| Questdialoog | Doelen lezen, opdrachten aannemen en een beloning kiezen en bevestigen. |
| Buit | Handmatig buit en questvoorwerpen kiezen als het buitvenster verschijnt. |
| Trainer | Beschikbare vaardigheden filteren, kosten beoordelen en leren. |
| Vluchtmeester | Bestemmingen, verbindingen en kosten vergelijken en een vlucht bevestigen. |
| Stalmeester | Huisdieren en stalvakken bekijken, dieren wisselen en een extra vak kopen als de stal dit ondersteunt. |
| Edelstenen | Stenen zoeken, slepen, de wijziging bekijken en terugdraaien of bevestigen. WoW handelt beschermde bindingen af. |
| Inspecteren | De uitrusting van een speler vergelijken met je eigen items en beschikbare voorwerpen passen. |
| Lezen | Pagina's van boeken en brieven lezen. Inhoud met speciale opmaak blijft bij de client. |
| Gildebalie | Prijs en naam controleren, een gildeakte kopen of een ondertekende akte indienen. |
| Gildeakte | Handtekeningen bekijken, een geselecteerde speler om een handtekening vragen of zelf ondertekenen. Bij reputatierisico's of onduidelijke gegevens gebruikt FS2 WoW. |

Postvak, handelaar, veilinghuis en edelstenen delen de beschikbare schermruimte met de FS2-tassen als die tegelijk openstaan. Bij sluiten krijgen de vensters hun eigen positie en schaal terug.

## Wat de spelclient blijft doen

Bij **handel tussen spelers, de Legacy-boom, de paskamer, transmogrificatie, de zwarte markt, het gildetabard, gildehernoeming, voorwerpupgrades, overige voorwerpdiensten, receptinspectie en chatinstellingen** behoudt de client alle knoppen en invoervelden. FS2 voegt waar toegestaan een eigen rand, titelbalk en achtergrond toe. Beschermde vensters worden overgeslagen. De [WoW-code voor spelershandel](https://raw.githubusercontent.com/Gethe/wow-ui-source/forever/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/TradeFrame.lua) schermt bijvoorbeeld het geldveld af.

Systeeminstellingen voor beeld en geluid, support, winkel, account- en beveiligingsschermen en de definitieve bevestigingen van de spelclient blijven bij WoW. De bestaande FS2-vensters voor tassen, banken, personage, spreuken, talenten, beroepen, verzamelingen en gilde staan in de [handleiding](LEESMIJ.md).

## Controle

De tests gebruiken de verpakte addon in een Lua 5.1-simulator. Ze controleren onder meer openen en sluiten, wisselen met de client, bevestigingen, gewijzigde prijzen en doelen, combat en verschillende schermformaten. Bij de simulatie zijn geen echte aankopen, berichten, uitnodigingen of accountwijzigingen uitgevoerd. Rechten, serverreacties en beveiligde acties moeten nog in WoW zelf worden bevestigd.
