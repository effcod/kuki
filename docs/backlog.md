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
| Hned po přechodu | Do vteřiny po příchodu na mapu může ťuknutí na stejné místo obrazovky nic neudělat (`Main._last` se nemaže). |
| Kolem tlačítek | Těsně vedle nich jsou místa, kde ťuknutí nic neudělá. |
| Bubnování do hlíny | Kuřátko hrabe za každé ťuknutí znovu. |
| Vzdálený leknín z louky | Kdo z louky ťukne na leknín 17 u druhého břehu, dojde na svůj břeh asi o 4 m níž, než by čekal. |
| Opřený palec | Palec položený na 0,5 až 1,5 vteřiny a zvednutý kuřátko rozejde. Posoudit na telefonu. |

**Rada, bubliny a co je vidět**

| Co | Poznámka |
|---|---|
| Úkryty | Rada do nich ani unavené kuřátko nevede (`NextStep.bed()`) a zdálky nic neukazuje, že se v nich dá spát. |
| Poslední stopy u pavučiny | Asi 3 m od ní leží tak blízko, že ťuknutí na ně kuřátko pohladí a dál nejde. Ťuknutí na pavučinu funguje. |
| Pata stromu s úlem | Když kuřátko stojí těsně před stromem, ťuknutí na zem u jeho paty s ním skoro nehne. |
| Cíl těsně nad kuřátkem | Na 1,6 až 2,5 m ho ukazuje jen jedna stopa a kruh za kuřátkem. |
| Stopy za šera | Leží i přes kmen dubu a přes hlavu druhého kuřátka, které na nich stojí. Do 6,5 vteřiny zmizí. |
| Dva směry | Staré stopy svítí až 6,5 vteřiny vedle kruhu, když hráč ťukne jinam. |
| Nová píšťalka | Pulzuje, dokud ji dítě nezkusí, i když rada vede jinam. Je to nejvýraznější trvalý rušivý prvek. |
| Měsíc | Znamená dvě věci: medvěd spí a kuřátko chce spát. Od 0.3.0 ho má kuřátko jen při zívnutí a když je unavené. |
| Bublina s úlem | Když vlk drží medvěda mimo obraz, visí vedle věcí vlevo a vypadá jako další z nich. |
| Dub s úlem | Za šera je za ním z červeného kuřátka jen slabý obrys a včely za průsvitnou korunou jsou vidět slaběji. |
| Houpání úlu | Houpající se úl zčásti zakrývají bubliny nad ním a nad kuřátkem. |
| Postel za šera a v noci | Kuřátko v ní vypadá průsvitně a vybledlé světlem domečku. Neví se, jestli to zhoršila tmavší noc z 0.3.0. |
| Kouty v medvědím lese | Ve dvou z pěti (H558) zakryje kuřátko úplně křoví, ve třetím skoro celé smrk. Odejít z nich jde. |
| Proužek energie | Po návratu z výběru kuřátka ukazuje chvilku plno. Bylo to už v 0.1.2. |

**Klávesnice a ukládání**

| Co | Poznámka |
|---|---|
| Přejmenování klávesnicí | Kuřátko jde na počítači přejmenovat jen myší (`world/choose.gd`). |
| Listí po vypnutí | Kdo hru vypne po rozhrabání listí v levelu 2, dělá to znovu. Mohl by to být milník. |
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
| Testy podle skutečných hodin | `spec_044_sound_test.gd`, `hive_view_test.gd` a `bear_story_test.gd` můžou spadnout na hodně vytíženém počítači. |
| Dvakrát H49 | V [decisions.md](decisions.md) mají číslo H49 dvě různá rozhodnutí: mapa levelu 2 a znak na šátku Juli. |

## Drobnosti z verze 0.3.0

Nic z toho nebrání hraní ani dohrání. Našly je kontroly 1. 1. 2027.

**Mávnutí a bílá pírka**

| Co | Poznámka |
|---|---|
| Kraj jezera u leknínů | Kuřátko odtud i s pírkem jen skočí na leknín, `ChickWalk.will_fly()` o mávnutí neví. |
| Nápověda po pádu hry | Že kuřátko už mávlo, se uloží až s dalším uložením. Kdo hru zavře, nebo mu spadne, hned po prvním mávnutí, tomu tlačítko příště napovídá znovu. |

**Jídlo a broučci**

| Co | Poznámka |
|---|---|
| Konec dlouhého kmene | U konců třímetrového kmene je na tlačítku skok místo hrabání. Ťuknutí na kmen funguje. |
| Žížalka s plnou energií | Kuřátko ji sní, i když mu nic nepřidá. Bylo to tak i dřív. |
| Duhová žížalka a ukládání | Ta, která se za svítání bez spánku vrátí pod kámen, se neuloží hned. V kmeni a pařezu se o duhové hází při každém spuštění hry znovu, jde ji tak získat opakovaným spouštěním. |
| Brouček v medvědím lese | Na tmavé trávě byl vidět nejhůř, na cestě dobře. Les je od 0.3.3 ve dne světlejší, posoudit znovu. |
| Podoba broučků | Chroust a tmavý brouk mají stejný tvar, liší se jen barvou. Na tlačítku je pro všechny druhy modrý roháček. |
| Brouček u kamene | Vedle kamene je při honičce na tlačítku strkání kamene, ne brouček. Je to podle zadání, dítě to ale může zmást. |

**Noc, spánek a hlad**

| Co | Poznámka |
|---|---|
| Hlad a noc beze slov | Že je kuřátko hladové a že se večer spát nemusí, se bez čtení pozná jen nepřímo. Měsíc nad hlavou má za šera jen při zívnutí, trvale jen unavené kuřátko. |
| Spánek na leknínu a při honičce | Unavené kuřátko v noci usne, když zůstane stát, i na leknínu (v lehčí hře po písničce) a při honičce s medvědem. Obojí bez újmy. |
| Zívnutí po návratu z menu | Kdo za šera odejde na úvodní obrazovku a vrátí se, tomu kuřátko zívne znovu. |
| Rychlé svítání | Kdo usne už za šera, tomu se rozední asi za 0,4 vteřiny. |
| Denní čas se neukládá | Po každém spuštění hry je ráno téhož dne. Kdo hraje méně než 7 minut, noc nikdy neuvidí. Bylo to tak i dřív. |
| Pípnutí po příchodu domů | Hned po příchodu s druhým kuřátkem odpoví jen vlk, kuřátko se zrovna raduje. Jindy odpovídá. |

**Zvuky, které nikdo neposlouchal**

Hrabání v trávě, odloupnutí kůry, brouček (i když zaleze do trávy), mávnutí, sebrání pírka a zívnutí. Poslechnout je i na telefonu.

**Kód a testy**

| Co | Poznámka |
|---|---|
| Robot a přechod mapy | Když `StoryBot` k přechodu doletí, `go_to()` spotřebuje ve vzduchu všechny pokusy a vzdá se. Hra po dopadu přejde normálně. |
| Komentář u `EMPTY_SPEED` | V `core/tuning.gd` je „kolikrát pomaleji chodí“, číslo je ale násobek rychlosti (0,5 = polovina). |
| Tlačítko na broučka | `spec_067_test.gd` zkouší chycení hlavním tlačítkem jen na louce. |
| Co záznamy nehlídají | V `tests/records/` jsou broučci vypnutí a není v nich duhová žížalka z trávy, kmeny ani spánek u pavouka v těžší hře. Mají jen vlastní testy. |

## Drobnosti z verze 0.3.1

Nic z toho nebrání hraní ani dohrání. Našly je kontroly 1. 1. 2027.

**Hrabání a jídlo**

| Co | Poznámka |
|---|---|
| Kuřátko zakrývá hlínu | Když stojí přímo v hnědé půdě, je z ní vidět jen malá část, a když hrabe zády nebo za vysokou trávou, schová se i žížalka. |
| Žížalka bez pojistky | Šance je při každém hrábnutí třetinová a horní mez není. Při zkoušce bylo nejvíc 9 hrábnutí. Hladové dítě to může vzdát. Otázka pro zadavatele, námět: žížalka nejpozději po 5. nebo 6. hrábnutí. |
| Ťuknutí na hlínu pod kuřátkem | Když kuřátko stojí v hlíně a dítě ťukne přímo na ně, je to pohlazení. Stačí ťuknout vedle nebo na malé tlačítko. |
| Hrabání u cesty | Těsně u kraje cesty se malé tlačítko neukáže, i když rada ukazuje sem. Dítě musí dojít až do kruhu rady. |
| Rada o jídle přijde pozdě | Až pod 10 % energie a asi po 28 vteřinách stání. Bylo to tak i dřív. |
| Ťuknutí na kraj trávy | Ťuknutí na hnědou půdu na samém kraji trávy někdy nehrábne (7 ze 480 pokusů). |
| Políčko bez rady | Na pavučinové louce je v rozehraném příběhu jedno místo, ze kterého rada k jídlu nevede. Ve vlčím lese se to u (−4,5; 5,3) stalo jednou, hra tam pak radí příběh. |
| Vzbuzený pavouk za překážkou | V těžší hře na pavučinové louce: kdo stojí blízko pelíšku za překážkou, k tomu pavouk nedojde a nevzdá to. Dokud tam kuřátko stojí, nejde hrabat a nepřijde rada. Podle kódu stačí odejít. Pavouk se tak choval i dřív, nové je jen blokované hrabání. |
| Důlek pod kamenem | Žížalka u kamene vykukuje na okraji důlku a spodek má místy rovně uříznutý v trávě. Pomohla by hrstka hlíny. |

**Broučci**

| Co | Poznámka |
|---|---|
| Nový brouček nepřijde | Kdo po zalezení broučka stojí blízko medvěda nebo vlka, dalšího nedostane, dokud neodejde. |
| Vlčí les je těžký | Pro neobratné dítě jsou tam tmavý brouk a roháček skoro nechytitelní (hraní prstem: chytí 30 % a 5 %). Otázka pro zadavatele: ulehčit aspoň tmavého? Návrh: `BEETLE_JUMPS_LESS[dark]` z 0,011 na 0,05. |

**Pírko a domeček**

| Co | Poznámka |
|---|---|
| Pírko u tlačítka skoku | Od leknínů je pírko nejdřív vidět těsně nad tlačítkem skoku. |
| Pírko přes žábu | Na displeji 20 : 9 letí pírko při sebrání přes žábu a srdíčka jsou přes ni hůř vidět. |
| Kytky v díře | Ve vlčím lese rostou uprostřed díry u cesty žluté kytky. |
| Pomalé mačkání u hnízda | Kdo u odhrnutého hnízda mačká velké tlačítko jednou za 2 až 3 vteřiny, prospí den. Na tlačítku přitom už svítí měsíc. |
| Vypnutí těsně po činu | Kdo hru zavře hned po přestřižení pavučiny nebo odhrabání listí, udělá ten krok znovu. Bylo to tak i dřív. |

**Kód a testy**

| Co | Poznámka |
|---|---|
| Zadní stěna domečku | Místo `BEHIND` (0; −4,2) ve `spec_070_test.gd` leží ve vysoké trávě, zadní stěna se tak nezkouší. Hra je v pořádku, volno je na (±2,7; −3,6). |
| Komentář u `_is_hopping()` | V `core/chick_actions.gd` nad ní zůstal komentář o chycení broučka, který patří k `_beetle_here()`. |

## Drobnosti z verze 0.3.2

Nic z toho nebrání hraní ani dohrání. Našly je závěrečné kontroly a autoři 2. 1. 2027.

| Co | Poznámka |
|---|---|
| Dřívko za kamenem | Když kuřátko odvalí kámen s dřívkem od domečku doprava, zůstane dřívko asi ze dvou třetin za ním. Bublina ho ukáže a vzít jde. Bylo to tak i dřív. Pomohlo by kámen odvalit o kus dál. |
| Rychlé řezání pavučiny | Kdo řízne podruhé hned, po 0,7 s, půlku pavučiny skoro neuvidí. |
| Konec pavučiny | Po posledním říznutí se roztržená pavučina ukáže i na straně, která už byla prázdná. |
| Kuřátko před pařezem | Když dojde páčkou přesně před pařez, zakryje štěrbinu i žížalku. Po ťuknutí na pařez se postaví bokem a vidět jsou. |
| Kuřátko před korýtkem | Těsně před korýtkem zakrývá část korýtka a někdy i čumák pijící veverky. Po ťuknutí na korýtko je pití vidět. |
| Tlapka veverky | Na levém místě u korýtka je vzdálenější tlapka zblízka kousek nad okrajem. |
| Kámen u rybníka | Při jednom náhodném rozložení (číslo 30310) bot u rybníka stál tam, kde tlačítko nabízí prut, a kámen neodvalil. Kontrola kódu našla u každého zkoušeného kamene místo, odkud strčit jde, tohle rozložení ale zvlášť nezkoušela. |
| Návrat duhové žížalky | S `HOLE_GONE_AFTER_DAYS` na 1 se snědená do důlku nevrátí nikdy, důlek zmizí dřív. S dnešní dvojkou se vrátit může. |
| Rychlost na telefonu | Neměřil se snímek po přeskočení přivítání, které se v něm dohraje celé naráz, ani vstup na mapu s větším obrázkem kmene. |

## Drobnosti z verze 0.3.3

Nic z toho nebrání hraní ani dohrání. Zapsali je autoři a kontrola 2. 1. 2027.

| Co | Poznámka |
|---|---|
| Zvuky, které nikdo neposlouchal | Písnička po nálezu pírka, pípání z roští, prasknutí větve, šustění smrků, leknutí medvěda a zavrzání, prasknutí a povolení klády. Poslechnout je i na telefonu. |
| Stisk po nálezu pírka | Kdo do 2,5 s po nálezu pírka zmáčkne tlačítko jen jednou, tomu stisk propadne, i když na tlačítku svítí srp (`act()` v `core/chick_actions.gd`). Další stisk projde. Totéž se ze stejné příčiny stane u jednoho stisku hned po zavrzání klády (zkoušeno 0,1 a 0,35 s po něm), po 1,4 s už projde. |
| Ťukání na kládu | Kuřátko před každým strčením odběhne od konce klády dopředu a zase zpátky, i když už u ní stojí. Trvá to asi o 1 s déle (`core/tap_things.gd`). |
| Ťuknutí na úl | Kuřátko pod něj jen dojde a nevyskočí, i když je teď úl hlavní cesta, jak medvěda vyhnat (`core/tap_things.gd`). |
| Od úlu ke kládě ťukáním | Kládu odtud zakrývá dub a ťuknutí patří jemu. Musí se ťuknout na bublinu s kládou, nebo dub obejít. |
| Ikona otazníku | `assets/ui/question.svg` je psaná ručně. Ostatní ikony vyrábí `tools/make_icons.py`, patří tam taky. |
| Smrky by se mohly znovu zavřít | Jen podezření z kódu: kdyby přivítání s druhým kuřátkem skončilo až po otevření cesty náhradním čekáním 10 s, smrky by se na chvíli zavřely (`_plan_way()` v `core/friend_rescue.gd`). Ve hře přišlo vždy do 1 s. |
| Víc než tři větve v roští | Jen podezření z kódu: obrázky větví jsou tři. S `Tuning.FRIEND_BRANCHES` nad 3 by první odtažené nebylo vidět odlétat. |

## Drobnosti z verze 0.3.4

Nic z toho nebrání hraní ani dohrání. Našly je závěrečná kontrola a autoři 2. 1. 2027.

| Co | Poznámka |
|---|---|
| Druhé kuřátko u kraje rybníka | Když hráč stojí ve vodě těsně u kraje, druhé může zůstat na břehu 1,9 m od něj (1 z 18 vstupů). |
| Žížalky u kmenů naráz | Jen podezření, neověřeno: na třech mapách vykoukly ve stejných časech. |
| Srp po krmení bez prutu | Kdo vlka nakrmí rybou chycenou hlavou a prut nepoužil, tomu srp zůstane napořád, i v levelu 4. |
| Hlavičky v noci | Uprostřed noci kryje hlavičky ve všech postelích tmavý závěs s měsícem (`ui/hud.gd`). V roští a v úkrytech by mohly být vidět celou noc. |
| Zvuky rybaření hlavou | Potopení hlavy a snědená ryba mají dosavadní nahrávky, ve hře je nikdo neposlouchal. |
| Cesty z počítače ve veřejném repu | Jsou v [prompts/level-4.md](prompts/level-4.md), nahradit obecnými, nebo soubor smazat. |

## Do verze 1.0

| Co | Poznámka |
|---|---|
| Ostatní ve 3D | Ve 3D jsou kuřátka, veverka, vlk, medvěd, máma, myška, pavouk, broučci a žížalka. Malované zůstávají žába, stromy a domeček (T14). |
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
| Plynulost na telefonu | Oprava trávy (T26) kreslí rostliny dvakrát. Na telefonu zkusit louku a jezero, hlavně na starším. Kdyby se hra cukala, změřit, a teprve potom zjednodušovat. Nový vzhled krajiny (H360) přidal práci grafice a na telefonu měřený není (T37). Na notebooku nejvíc ušetří vypnuté vyhlazování hran (MSAA, asi polovinu práce karty), potom kreslení světa na 75 % rozlišení (asi čtvrtinu) a půlka trávy. Dál jde ubrat druhá vrstva vlnek na vodě a stíny mraků v `ground.gdshader`, potom stíny stromů, kytky navíc (`Meadow.STRAYS`, `HEM_TUFTS`) a pyl. Z 0.3.0 změřit noc na louce u lucerny, šero na všech mapách a medvědí les s broučkem i při honičce, z 0.3.3 zlaté světlo při přivítání: asi 8 vteřin přes celou obrazovku dvě průhledné vrstvy. |
| Zkouška na telefonu s dítětem | Verzi 0.1.2 děti na telefonu hrály a jejich připomínky vyřešila 0.2.0 (H543 až H548). Nové ovládání ťuknutím, velikost tlačítek a stopy na telefonu ještě nikdo nezkoušel, ani mávnutí, honění broučka a tmavší noc z 0.3.0, ani hrabání malým tlačítkem z 0.3.1, ani větve v roští a strkání do klády z 0.3.3. Co u dětí sledovat, je v [roadmap.md](roadmap.md#030-sytá-louka-a-první-mávnutí). |

## Další verze

Co je hlavní v dalších verzích, je v [roadmap.md](roadmap.md), zásobník námětů v [ideas.md](ideas.md). Tady je jen to, co tam není.

| Co | Poznámka |
|---|---|
| Záchod a strach | Pro verzi 2.0 (H14, H15, H110). Nový směr navrhuje nedělat (H612). |
| Domeček pro celou rodinu | Musí se do něj vejít slepička (máma), kohout (táta) a 5 kuřátek. Sourozenci se stěhují domů od 0.5.0 ([roadmap.md](roadmap.md)). Podle toho udělat velikost a vnitřek 3D domečku. |
| Lektvary | Na sílu, rychlost a podobně. Rychlé kuřátko se opravdu pohybuje rychleji. Každá postava proto má vlastní tempo času, viz [architecture.md](architecture.md). |
