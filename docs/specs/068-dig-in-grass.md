# 068 Hrabání kdekoli v trávě

Stav: **zadáno zadavatelem** pro 0.3.1, podrobnosti navrhla AI a čekají na kontrolu (H700 až H707, T122, T123). Nahrazuje trsy ze zadání 062.

Jídlo se nehledá na vyznačených místech. Kuřátko hrabe, kde v trávě zrovna stojí, a dítě pozná, že to chce zkusit víckrát.

| Když | Pak |
|---|---|
| kuřátko je v zelené trávě a místo nenabízí nic jiného | nad velkým tlačítkem je malé s hrabáním; velké dál skáče a létá |
| hráč ho zmáčkne, nebo klávesu E | kuřátko se zastaví a hrábne, i když zrovna běželo |
| hrábne do nedotčené trávy | vznikne hnědá půda; žížalka z prvního hrábnutí nikdy není |
| hrábne do hnědé půdy znovu | žížalku najde se šancí 0,33, pokaždé stejnou |
| najde ji | vytáhne ji a sní, s šancí 0,1 je duhová; místo přestane hrabání nabízet a zaroste |
| na hnědou půdu hráč ťukne | kuřátko k ní dojde a jednou hrábne; ťuknutí na trávu dál jen chodí |
| místo nabízí činnost (kámen, voda, brouček, spaní, kmen) | nabízí ji velké tlačítko a nad ním je malý skok; hrabání není |
| kuřátko stojí na břehu těsně u vody a místo nenabízí nic jiného | na malém tlačítku je ryba, viz [Chytání ryb hlavou](#chytání-ryb-hlavou) |
| kuřátko je na cestě, v domečku, ve vodě, na leknínu nebo u něj, ve vysoké trávě, těsně u překážky nebo u postele | hrabání se nenabízí |
| letí, skáče, honí ho medvěd nebo běží scéna | hrabání se nenabízí |
| má hlad | rada nad hlavou ukáže žížalku a tlačítko hrabání pulzuje; mimo trávu a u jiné činnosti ho rada pošle do nejbližší trávy, kde se hrabat dá |
| malé tlačítko se má změnit | stará ikona nejdřív zmizí a stisk do té doby dělá to staré, nová platí až chvíli po ní |

## Chytání ryb hlavou

Od 0.3.4 (H789 až H791).

| Když | Pak |
|---|---|
| kuřátko stojí na břehu rybníka, tůně nebo jezera a nic jiného se nenabízí | do 0,2 m od vody je na malém tlačítku ryba, i když přišlo z trávy nebo ťuknutím; kde se hrabat nedá, až do 0,35 m; na velkém zůstává skok |
| stojí tam na místě, které už rozhrabalo | nejdřív ho smí dohrabat, pak se nabídne ryba |
| hráč ji zmáčkne, nebo klávesu E | kuřátko se otočí k vodě a na 0,9 s potopí hlavu, kolem jsou kruhy a šplouchne to |
| nic nechytí | zvedne hlavu a oklepe se, může hned znovu |
| chytí rybu a vlk v pasti na té mapě má hlad | nese ji vlkovi ([015](015-rod-and-fish.md)), další se zatím nenabízí |
| chytí ji jinde, nebo když už vlk jedl | ryba mu vyskočí do zobáku, sní ji a přibude energie jako po žížalce |
| má v lese prut, nebo má veverka žízeň | na velkém tlačítku je prut nebo nabírání vody, hlavou se neloví |
| je ve vodě, skáče, nese něco v zobáku, spí, honí ho někdo, nebo kouká na leknín, na který doskočí | ryba se nenabízí |
| ťukne na vodu | nic nového, kuřátko dojde na břeh jako dřív |

## Čísla

| Co | Kolik | Kde |
|---|---|---|
| šance na žížalku, od druhého hrábnutí | 0,33 | `DUG_WORM_CHANCE` |
| duhová žížalka | 0,1 | `RAINBOW_WORM_CHANCE` |
| velikost hnědého místa | poloměr 0,45 m | `DUG_RADIUS` |
| zarůstá bez hrabání, po vytažené žížalce | za 60 s, za 5 s | `DUG_OVERGROWS_AFTER`, `DUG_OVERGROWS_AFTER_WORM` |
| hnědých míst na mapě | 8, s dalším zarůstá nejstarší | `DUG_SPOTS_MAX` |
| šance na rybu, energie z ní, cena potopení | 0,4, 0,66, 0,0067 | `DUNK_FISH_CHANCE`, `FISH_ENERGY`, `DUNK_ENERGY` |
| okraj trávy, aby tlačítko neblikalo | 0,15 m | `GRASS_EDGE` v `core/chick_actions.gd` |
| mezera mezi starou a novou ikonou | 0,35 s | `SWAP_SECONDS` v `ui/controls.gd` |

## Jak to vypadá

| Když | Pak je vidět |
|---|---|
| kuřátko hrábne poprvé | odlétne hlína a pod ním je malé kulaté místo s hnědou půdou, do kterého z kraje přesahuje tráva |
| hrábne znovu | odlétne další hlína, půda je o kousek větší, hlubší a hrudky leží jinak a i kolem ní |
| najde žížalku | žížalka před ním vykoukne z půdy, kuřátko ji celou vytáhne a zmizí mu v zobáčku |
| půda zarůstá | tráva ji od kraje plynule zavře a kytky na ní zase vyrostou |
| je večer nebo noc | půda ztmavne stejně jako tráva kolem |

V půdě nejsou kamínky. Barevně odlišná tráva s jídlem na mapách není, na místech trsů roste obyčejná.

## Co se nedělá

- Pojistka, po kolika hrábnutích žížalka přijde jistě. Hnědá místa se neukládají.
- Trsy s žížalkou nikde nejsou. Kmeny a pařezy ([063](063-logs-and-rainbow-worms.md)) i listí u myšky zůstávají, jak byly.

Zbývá vyzkoušet na telefonu: jestli dítě malé tlačítko najde samo a jestli ho smůla neodradí.
