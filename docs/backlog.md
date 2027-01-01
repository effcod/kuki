# Na příště

Nápady a připomínky zadavatele, které ještě nejsou ve hře. Nic z toho se nesmí ztratit.
Hotovou věc odsud smaž a zapiš ji do [decisions.md](decisions.md) nebo do zadání funkce.

## Připomínky, které 0.2.0 nevyřešila

Zadání hudby, znělek a prvního kouzla jsou hotová v [plans/](plans/README.md).

| Co | Poznámka |
|---|---|
| Zvuk šplouchnutí | Pád do vody má zatím zvuk nalité vody. |
| Hudba podle situace | U vrčícího vlka hraje zatím klidná hudba (H32). Honička s medvědem i závěr už svou mají. |
| Kouzlení | Maja (duhové kuřátko) zatím umí jen totéž co Juli. První má být kouzlo na kámen. |

## Drobnosti ze závěrečné kontroly 0.2.0

Nic z toho nebrání dohrání. Našly je kontroly 31. 12. 2026, oprava by před vydáním byla větší riziko než užitek.

**Druhé kuřátko a zvířata**

| Co | Poznámka |
|---|---|
| Přenesení po osvobození vlka | Kdo do půl vteřiny po odemčení pasti ťukne na vlka, uvidí druhé kuřátko přeskočit asi o 10 m během jediného snímku. Je to horší, než popisuje H546, podle něj se to ale neopravuje, nahradí to záchrana z roští (H412). Podezření: `Friend._mind_being_stuck()` nebo `_take_shortcut()` zavolá `arrive()`. |
| Trhnutí na leknínech | Když hráč druhé kuřátko přeskočil, jednou poskočilo asi o 0,3 m stranou. Viděno jednou. |
| Poskakování na suchu | Druhé kuřátko poskakuje asi o 10 cm, když hráč klouže podél překážky. |
| Zákryt u jezera | V levelu 2 druhé kuřátko nad vodou hráče asi na půl vteřiny zakryje. |
| Vlk ve spánku | Když vlk na břehu stojí druhému kuřátku v cestě, třepotá se nad vodou až do rána (2 ze 125 spánků). Nezkoušený návrh: v `Friend._sleep_beside()` volat `_mind_being_stuck()`. |
| Vlk u vchodu do levelu 2 | Přivolaný vlk si tam stoupne před hráče a zakryje ho. Bylo to už v 0.1.2. |
| Pavouk po načtení | Kdo jde spát dřív, než pavouk opraví pavučinu, tomu ji po načtení opravuje znovu. Bylo to už v 0.1.2. |

**Ťuknutí**

| Co | Poznámka |
|---|---|
| Stopa na kameni | Zářící stopa nakreslená přes kámen patří pro ťuknutí kameni, kuřátko do něj strčí. |
| Kuřátko v hnízdě a úkrytu | Kdo ho chce pohladit a mine jeho tělo, asi v 1 z 8 ťuknutí ho uspí. Ráno ho ťuknutí na hnízdo ani úkryt nevyvede ven, musí se ťuknout na zem vedle. |
| Domeček ve dne | Kdo stojí u postele a ťukne na střechu nebo na stěnu, uvidí jen záři. |
| Bublina u okraje | Po ťuknutí se nijak nepohne, je vidět jen to, že kuřátko vyrazilo. |
| Veverka nezazáří | Záře ťuknuté veverky leží na zemi za kmenem a není vidět. |
| Kláda v levelu 4 | Z místa (19; −6) ťuknutí na ni nic neudělá, kuřátko je tam v uzavřené kapse. |
| Pírko na trní | Kdo na něj ťukne zezadu, dostane ho, ale kuřátko zůstane za trním. |
| Hned po přechodu | Do vteřiny po příchodu na mapu může ťuknutí na stejné místo obrazovky nic neudělat (`Main._last` se nemaže). |
| Kolem tlačítek | Těsně vedle nich jsou místa, kde ťuknutí nic neudělá. |
| Bubnování do hlíny | Kuřátko hrabe za každé ťuknutí znovu. |
| Vzdálený leknín z louky | Kdo z louky ťukne na leknín 17 u druhého břehu, dojde na svůj břeh asi o 4 m níž, než by čekal. |
| Opřený palec | Palec položený na 0,5 až 1,5 vteřiny a zvednutý kuřátko rozejde. Posoudit na telefonu. |

**Rada, bubliny a co je vidět**

| Co | Poznámka |
|---|---|
| Úkryty | Rada za šera do nich nevede (`NextStep.bed()`) a zdálky nic neukazuje, že se v nich dá spát. |
| Kláda | Stojí-li kuřátko správně a pulzuje píšťalka, svítí vedle ještě jedna stopa: krok `call` v `NextStep` nemá činnost. |
| Poslední stopy u pavučiny | Asi 3 m od ní leží tak blízko, že ťuknutí na ně kuřátko pohladí a dál nejde. Ťuknutí na pavučinu funguje. |
| Pata stromu s úlem | Když kuřátko stojí těsně před stromem, ťuknutí na zem u jeho paty s ním skoro nehne. |
| Cíl těsně nad kuřátkem | Na 1,6 až 2,5 m ho ukazuje jen jedna stopa a kruh za kuřátkem. |
| Stopy za šera | Leží i přes kmen dubu a přes hlavu druhého kuřátka, které na nich stojí. Do 6,5 vteřiny zmizí. |
| Dva směry | Staré stopy svítí až 6,5 vteřiny vedle kruhu, když hráč ťukne jinam. |
| Nová píšťalka | Pulzuje, dokud ji dítě nezkusí, i když rada vede jinam. Je to nejvýraznější trvalý rušivý prvek. |
| Měsíc | Za šera znamená dvě věci: medvěd spí a kuřátko chce spát. |
| Bublina s úlem | Když vlk drží medvěda mimo obraz, visí vedle věcí vlevo a vypadá jako další z nich. |
| Dub s úlem | Za šera je za ním z červeného kuřátka jen slabý obrys a včely za průsvitnou korunou jsou vidět slaběji. |
| Houpání úlu | Houpající se úl zčásti zakrývají bubliny nad ním a nad kuřátkem. |
| Postel za šera | Kuřátko v ní od denní doby 0,74 vypadá průsvitně. |
| Kouty v medvědím lese | Ve dvou z pěti (H558) zakryje kuřátko úplně křoví, ve třetím skoro celé smrk. Odejít z nich jde. |
| Proužek energie | Po návratu z výběru kuřátka ukazuje chvilku plno. Bylo to už v 0.1.2. |

**Klávesnice a ukládání**

| Co | Poznámka |
|---|---|
| Přejmenování klávesnicí | Kuřátko jde na počítači přejmenovat jen myší (`world/choose.gd`). |
| Listí a kláda po vypnutí | Kdo hru vypne po rozhrabání listí v levelu 2 nebo po pokusu o kládu v levelu 4, dělá to znovu. Rozhrabané listí by mohlo být milník. |
| Okraj posledního leknínu v těžší hře | V levelu 2 na (18,8; 0,6) nejde kuřátko doprava ani dolů, jen doleva a nahoru. V lehčí hře je to opravené ([048](specs/048-easier-pads.md)), v těžší se lekníny měnit nesmějí (H423). |
| „Hrát dál“ a Zpět naráz | V jednom snímku na konci příběhu odvede tlačítko Zpět na telefonu do výběru. Nic se neztratí. |
| Předchozí hra, kterou nejde přečíst | Když je poslední hra poškozená a předchozí (`.old`) z novější verze, `.old` se neodloží a druhé uložení ji přepíše (`SaveFile._keep_last()`). |

**Neověřená podezření**

Viděl je jen robot při náhodném hraní, příčinu nikdo nedokázal.

| Co | Poznámka |
|---|---|
| Bublina bez důvodu a ztmavená obrazovka | Bublina ve čtyřech bězích, tma při hraní v jednom. Asi jen dobíhaly z předchozí chvíle, po zpřísnění kontroly se neopakovaly. |
| Stopy z koutu | Rada, druhé kuřátko a vlk hledají cestu přes `Pathfinder.path()`, která uzavřený kout nepozná. Stopy odtud můžou vést přes křoví. |
| „Resources still in use“ | Vypíše se někdy při ukončení. Není jasné, jestli to dělá hra, nebo robot. |

**Kód a testy**

| Co | Poznámka |
|---|---|
| Dvě hledání cesty | `core/advice_way.gd` a `core/tap_walk.gd` mají stejně napsané zmenšování kruhů kolem nebezpečných a nejbližší bod `home_route`, břeh hledá `NextStep._shore()` i `TapThings._go_ashore()`. |
| Hledání z koutu | Ťuknutí z koutu (−16,1; −7,65) v medvědím lese stojí jednou 34 až 46 ms. `TapWalk._path()` tam hledá cestu dvakrát, stačila by jedna síť, a `Pathfinder._close()` může skončit hned, jak narazí na kraj čtverce. |
| Ťukací robot | `TapBot._leave_home()` si vybírá i místa mimo obrazovku, má ťukat podle `home_route`. |
| Kód jen pro testy | `Hud._gift_place()`, `MotherBody.chick_place()`, `FourLegsBody.top_of_head()`, `WolfBody.GIVES_AT`, `ThingColumn.vanishing()` a `Game.DEFEAT_SECONDS`. |
| Nepoužitý zvuk | `assets/sounds/wolf/howl.wav` (202 kB) hra nikde nepřehraje. |
| Výroba starých her | `tools/make_old_saves.sh` posílá Godot do `tee` bez `pipefail`, vypršení času tak nepozná. |
| Testy podle skutečných hodin | `spec_044_sound_test.gd`, `hive_view_test.gd` a `bear_story_test.gd` můžou spadnout na hodně vytíženém počítači. |
| Dvakrát H49 | V [decisions.md](decisions.md) mají číslo H49 dvě různá rozhodnutí: mapa levelu 2 a znak na šátku Juli. |

## Do verze 1.0

| Co | Poznámka |
|---|---|
| Ostatní ve 3D | Ve 3D jsou kuřátka, veverka, vlk, medvěd, máma, myška a pavouk. Malované zůstávají žába, stromy a domeček (T14). |
| Cíp křídla | Při mávání vyjede kuřátkům z pravého křídla tenký cíp, chyba je ve společném těle. |
| Velikost pavouka | Je asi třikrát širší než kuřátko. Teď se nemění, příště posoudit. |
| Vyzkoušet levely 3 a 4 | Oba jsou ve hře celé a čekají na zadavatele, stav částí je v [level-3.md](level-3.md) a [level-4.md](level-4.md). |
| Hodiny v domečku | Ukazují čas ve hře: ráno 8:00, poledne 12:00, každou hodinu až do 20:00, kdy jde kuřátko spát. |
| Hlasy při líhnutí | Pípání a pláč v úvodu jsou dočasné, nahrají se doma (T13). |
| Hlas veverky | Volání veverky (`animals/squirrel.wav`) vyrobil skript a nikdo ho neposlouchal. Poslechnout, i to, jestli je na telefonu poznat strana (H461, H463, H464), a případně nahradit nahrávkou. |

## Před vydáním na Google Play

Celý postup a seznam úkolů je v [release-google-play.md](release-google-play.md).

| Co | Poznámka |
|---|---|
| Projít licence | Rozhodnout, jestli grafika, zvuky a příběh zůstanou pod GPL jako kód (T18), nebo dostanou přísnější licenci. Změna platí jen pro nové verze, už zveřejněné zůstanou pod GPL. |
| Uvést cizí autory ve hře | Hra pro Linux má texty licencí a [autory](../CREDITS.md) v balíčku vedle sebe. V APK jsou uvnitř, hráč se k nim ale nedostane, zatím na ně odkazuje jen popis vydání. Závěrečné titulky autory jmenují, licence v nich nejsou. Zbývá obrazovka s autory a licencemi přímo ve hře. |
| Odchod z hry při načítání mapy | Kdo na Androidu přepnul do jiné aplikace zrovna ve chvíli, kdy se stavěla mapa, a hned se vrátil, uviděl černou obrazovku. Spravil ji další odchod a návrat, hra běžela dál. Zjištěno jen v emulátoru, kde stavba mapy trvala přes 10 s v jednom kuse. Od 0.2.0 se staví po krátkých kusech a hra mezi nimi na odchod i návrat odpoví (T70). V emulátoru ani na telefonu to po změně nikdo nezkoušel: ověřit a řádek smazat, nebo opravit. |
| Plynulost na telefonu | Oprava trávy (T26) kreslí rostliny dvakrát. Na telefonu zkusit louku a jezero, hlavně na starším. Kdyby se hra cukala, změřit, a teprve potom zjednodušovat. Nový vzhled krajiny (H360) přidal práci grafice a na telefonu měřený není (T37). Na notebooku nejvíc ušetří vypnuté vyhlazování hran (MSAA, asi polovinu práce karty), potom kreslení světa na 75 % rozlišení (asi čtvrtinu) a půlka trávy. Dál jde ubrat druhá vrstva vlnek na vodě a stíny mraků v `ground.gdshader`, potom stíny stromů, kytky navíc (`Meadow.STRAYS`, `HEM_TUFTS`) a pyl. |
| Zkouška na telefonu s dítětem | Verzi 0.1.2 děti na telefonu hrály a jejich připomínky vyřešila 0.2.0 (H543 až H548). Nové ovládání ťuknutím, velikost tlačítek a stopy na telefonu ještě nikdo nezkoušel. |

## Další verze

Co je hlavní v 0.3.0 a dál, je v [roadmap.md](roadmap.md), zásobník námětů v [ideas.md](ideas.md). Tady je jen to, co tam není.

| Co | Poznámka |
|---|---|
| Záchod a strach | Pro verzi 2.0 (H14, H15, H110). Nový směr navrhuje nedělat (H612). |
| Domeček pro celou rodinu | Musí se do něj vejít slepička (máma), kohout (táta) a 5 kuřátek. Sourozenci se stěhují domů od 0.5.0 ([roadmap.md](roadmap.md)). Podle toho udělat velikost a vnitřek 3D domečku. |
| Lektvary | Na sílu, rychlost a podobně. Rychlé kuřátko se opravdu pohybuje rychleji. Každá postava proto má vlastní tempo času, viz [architecture.md](architecture.md). |
