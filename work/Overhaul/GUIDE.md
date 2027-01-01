# ForeverSuite 2.0 • Gidsen

Open `/fs` en kies **Tool library**. Zoek **Leveling Guide**, **Daily Guide**, **Weekly Guide** of **Reputation Guide**. In **Basic** staan ze onder **All tools** en in **Advanced** onder **World**.

De gids onthoudt per personage het tabblad, de route, je gekozen stap en wat je voor later hebt bewaard. Sluit je het venster met het kruisje of Escape, dan stopt de gids. Laat hem open om bij de volgende login verder te gaan.

## Bediening

| Opdracht | Functie |
|---|---|
| `/fs guide` | Opent de planner met de levelingroute |
| `/fs step` | Toont de actieve stap op een verplaatsbare kaart |
| `/fs daily` | Opent de daglijst |
| `/fs weekly` of `/fs weeklies` | Opent de weeklijst met ophaalplekken |
| `/fs rep` | Toont facties, voorraden en inleverpunten |
| `/fs automation` of `/fs guide auto` | Opent de twaalf instellingen voor deze speler |
| `/fs guide pause` en `/fs guide resume` | Pauzeert of hervat de automatisering van de gids |
| `/fs guide off` | Sluit de gids en stopt navigatie, tracking en groepsupdates van de gids |

**Back** gaat terug in de geschiedenis. Met **Later** stel je een stap uit zonder een quest op te geven. **Review later** haalt één stap terug. **Resume route** haalt alle uitgestelde stappen van het huidige hoofdstuk terug. Bij een handmatige aanname of voltooiing beoordeelt de gids de stap opnieuw. Alleen de spelvlag of een daadwerkelijke inlevering sluit een quest af. **Done** is bedoeld voor routeaanwijzingen die WoW niet automatisch bevestigt.

Klik in de planner op een hoofdstuk om het vast te zetten. **Follow level** hervat de aanbevolen route. Onder **Quest log** kun je ook opdrachten in andere gebieden bekijken. Het muiswiel bladert door hoofdstukken en stappen. Houd de muis op een regel voor de volledige tekst. Je kunt de stapkaart verslepen en in Layout Studio plaatsen. In combat krimpt hij tot een titel en voortgangsregel.

## Automatisering


De vier standaardopties zijn aankomst bij een reispunt herkennen, een ontbrekende voorwaarde zoeken, inleverklare opdrachten meenemen en een zojuist aangenomen gidsquest volgen. De overige acht opties staan bij eerste gebruik uit. Ze werken alleen zolang de gids open is.

- **Choose the quest at the NPC** opent de huidige opdracht als je met de juiste NPC spreekt. **Accept guide quests** en **Turn in free quests** bepalen afzonderlijk wat daarna gebeurt. Voor automatische inlevering moet de quest klaar zijn en moet FS2 kunnen vaststellen dat er geen betaling, in te leveren voorwerpen of beloningskeuze nodig zijn.
- **Include other open steps** verruimt het aannemen en inleveren naar andere open quests uit het getoonde hoofdstuk. Ook dynamische suggesties kunnen hieronder vallen. Deze optie wijzigt de keuze van een quest uit de lijst bij een NPC niet.
- Houd **Shift** ingedrukt tijdens een gesprek om het zelf te voeren. Bij onduidelijke gegevens of een andere actieve aanbieder wacht de gids. Tijdens combat pauzeren de interacties. **Pause all** pauzeert de opties in dit paneel. De gewone voortgangsregistratie gaat door.
- De algemene instellingen voor automatisch aannemen en inleveren van de module **Quests** blijven voor andere situaties gelden. Zet die twee algemene opties uit als je uitsluitend binnen de gids wilt automatiseren. Voor iedere actie waarvoor de gids is ingeschakeld, krijgt de gids voorrang op de algemene schakelaar.
- Met **Watch the active quest** kan FS2 tijdelijk een opdracht op de tracker zetten. **Automatic waypoints** gebruikt de gekozen FS2-navigatie en laat een eigen kaartpin staan. **Resume after dungeons** keert na een gewone dungeon terug naar het hoofdstuk van je huidige level. **Start in step view** hervat de geopende gids bij het inloggen als stapkaart.

De gids verkoopt niets, koopt geen vliegroute of training en loopt of vecht niet voor je. Bij reisadvies controleert hij onder andere bekende vliegpunten en de beschikbaarheid van je hearthstone. Een voorgestelde overstap moet je in de game controleren.

## Route en dekking


De 14 hoofdstukken per route beslaan level 1–60. **Speed** geeft voorrang aan bruikbare opdrachten op basis van level, voortgang en afstand. **Dungeons** zet voorbereiding en verzamelpunten voorop. **Explore** geeft extra ruimte aan verkenning. Er zijn tien combinaties van startachtergrond en factie, inclusief beide Skyborne-starts, met aanwijzingen voor negen klassen. De route bevat 70 unieke handmatig beschreven quests, aangevuld met dynamische suggesties uit 4.678 questrecords. Het is een adaptieve route met aanbevolen levelbereiken. De volgorde en alle ingangen moeten nog in WoW worden doorgelopen.

De losse **Guide Data**-addon laadt bij het openen van de gids. Hij bevat 3.842 mogelijke ophaalpunten op 51 kaarten. De catalogus is een selectie uit [NorgannonDB voor Forever](https://github.com/zmarotrix/NorgannonDB/tree/d3d144a8b2d32ae7fb6a0390141f35b3aa55d216), gebaseerd op de bronversie van 22 november 2026. Zie de [gegevensverantwoording](Interface/AddOns/ForeverSuite_GuideData/DATA_SOURCES.md) voor de licentie en herkomst. Spelgegevens hebben voorrang op bekende voorbeeldlocaties. Zonder dit pakket blijven het questlog en de geschreven route bruikbaar. De planner toont waar beschikbaar de echte zonekaart. Bij ontbrekend kaartmateriaal toont hij een genummerd schema.

**Group sync** staat standaard uit. In een gewone party wisselen deelnemende FS2-spelers na een aanmelding maximaal tien actieve quest-ID’s en voortgangspercentages uit. Het doel van de leider kan de aanbevolen stap beïnvloeden. Gedeelde gegevens wijzigen je eigen quests niet. Raids en automatische instancegroepen zijn uitgesloten.

## Activiteiten

Open de Daily Guide met `/fs daily` en kies **Daily quests**. **Pickups only** toont de nog niet aangenomen dagopdrachten die WoW voor je personage meldt. **Refresh offers** controleert de kaarten opnieuw. De gids begint in je eigen gebied en verdeelt de overige gebieden over meerdere updates. Het zoeken pauzeert tijdens combat en stopt zodra je de gids sluit of van tabblad wisselt.

Bij een opdracht staat waar je deze kunt ophalen. **Pin** zet de bestemming in de FS2-navigatie als een locatie bekend is. Een tilde (~) geeft een benadering aan, bijvoorbeeld je positie tijdens het gesprek. Het voorbeeld gebruikt fictieve opdrachten in de simulator.

De gids combineert de [dagelijkse kaartmarkeringen](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestInfoSharedDocumentation.lua), [beschikbare questreeksen](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLineInfoDocumentation.lua) en [NPC-aanbiedingen](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/GossipInfoDocumentation.lua). Ook als de gids dicht is, kan FS2 een aangeboden daily onthouden. Als WoW een opdracht alleen bij de NPC bekendmaakt, kan deze voor het eerste bezoek ontbreken. Na de reset staan eerder gevonden locaties zonder nieuw aanbod apart onder **Known pickups**. Deze locaties vervallen na 30 dagen. De gids accepteert een onbevestigde opdracht nooit automatisch.

[Blizzard heeft de Craftsman’s Writs op 8 december eenmalig gemaakt](https://us.forums.blizzard.com/en/wow/t/wow-forever-hotfixes-december-18-2026/2403040/1). Die staan daarom niet bij de dailies.

### Weekquests ophalen

Gebruik `/fs weekly` of kies **Daily & Weekly → Weekly activities**. **Pickups only** toont uitsluitend bevestigde aanbiedingen die je nog kunt ophalen. Selecteer een regel en kies **Pin** om de ophaalplek te markeren. **Refresh offers** controleert de kaart opnieuw. De actuele rotatie kan verschillen.

- **Pick up** betekent dat WoW een startpunt of een aanbieding bij een NPC heeft gemeld. De [kaartgegevens](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestInfoSharedDocumentation.lua#L27-L44) vermelden de wekelijkse frequentie niet altijd. FS2 herkent bekende opdrachten en leert nieuwe weekquests uit gesprekken en het questlog.
- **Check** geeft een plek aan waar je het aanbod kunt navragen. Een opdracht die alleen bij de NPC verschijnt, kan vóór het eerste gesprek ontbreken. **Known weeklies** verschijnt voor eerder gevonden ophaalplekken zonder actuele bevestiging. Deze tellen niet mee bij het aantal beschikbare opdrachten en worden nooit automatisch aangenomen.
- Voor [In Demand](https://foreverstacks.com/blog/weekly-quests-wow-forever/) kun je op level 60 bij Pix Xizzix in Booty Bay kijken, op 28.5, 75.9. FS2 toont maximaal één van de vier varianten als ophaalbaar. Als de kaarten elkaar tegenspreken, geeft de NPC uitsluitsel.
- Voor [Field of Honor](https://questing.wiki/wow-forever/quests/96912/) kun je bij Wizzik Dustfizz in Gadgetzan kijken, op 51.9, 27.2. Je kunt gemiste stappen inhalen. FS2 onthoudt afgeronde stappen ook na de weekreset. Voor [stap 9](https://everlookdb.com/quest/96920/field-of-honor-week-9) en [stap 10](https://everlookdb.com/quest/96921/field-of-honor-week-10) gebruikt FS2 de starter die WoW meldt.

De dag- en weeklijst delen één kaartcontrole en hebben elk een eigen filter en reset. Aangenomen weekquests tonen de voortgang en het inleverpunt zodra dat beschikbaar is.

De Reputation Guide bevat per factie vier uitgewerkte routes. Alliance krijgt Azeroth Commerce Authority en Stormwind. Horde krijgt Durotar Supply and Logistics en Orgrimmar. Beide krijgen Timbermaw Hold en Argent Dawn. Overige zichtbare reputaties worden als standen getoond. Voor inlevertaken telt de gids voorwerpen in je tassen.

## Teststatus en bronnen

De [questcatalogus](Interface/AddOns/ForeverSuite_GuideData/DATA_SOURCES.md) bevat de vaste gegevens voor de levelinggids. FS2 volgt het actuele aanbod voor je personage via de kaart, het questlog en NPC’s. De [talentgidsen](Interface/AddOns/ForeverSuite/Modules/TalentAdvisor/DATA_SOURCES.md) hebben een eigen updateproces.

De controles omvatten 1.800 combinaties van level, startachtergrond en speelstijl, de volledige gefilterde catalogus, voorwaardeketens, een volle log, Shift, kosten, beloningen, conflicten, groepsupdates, combat, herladen en de twee resets. Een praktijktest met echte NPC’s, kaarttegels, groepsleden en reisroutes blijft nodig.

De interacties zijn geïnspireerd op [RestedXP](https://community.restedxp.com/custom-guides/) en [Zygor](https://zygorguides.com/support/manual/sis). De routes zijn voor FS2 geschreven. Voor de implementatie zijn de [Forever-clientfuncties](https://github.com/Gethe/wow-ui-source/tree/1.60.1/Interface/AddOns/Blizzard_APIDocumentationGenerated), [NPC-selectie](https://github.com/Gethe/wow-ui-source/blob/1.60.1/Interface/AddOns/Blizzard_UIPanels_Game/Shared/GossipFrameShared.lua), [dungeoninformatie](https://worldofwarcraft.blizzard.com/en-us/news/24301455/), [Forever Quest Log](https://foreverquestlog.com/zones/mount-hyjal/), [weekactiviteiten](https://rankedboost.com/world-of-warcraft/forever/weekly-quests/) en [handelsfacties](https://www.zockify.com/forever/reputation/trade-factions/) geraadpleegd.
