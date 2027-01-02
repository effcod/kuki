# Level 2: Za vysokou trávou

Stav: příběh **zadán zadavatelem** (2026-12-29, H49 až H55). Level je ve hře celý:

| Část | Zadání | Stav |
|---|---|---|
| mapa | [006](specs/006-second-map.md) | ve hře, čeká na vyzkoušení |
| úkoly 1 až 3: myška, hnízdo, pavouk | [007](specs/007-mouse-in-the-web.md), klíč [008](specs/008-key-instead-of-iron.md) | ve hře, klíč vyzkoušený, zbytek i s drsným pavoukem ([030](specs/030-difficulty.md)) na vyzkoušení čeká |
| úkol 4: žížalky pod listím | [018](specs/018-leaves-in-the-log.md) | ve hře, čeká na vyzkoušení |
| úkol 5: žabí písnička | [010](specs/010-frog-song.md) | ve hře, vyzkoušeno, změny H134 a H135 na vyzkoušení čekají |

## O čem je

Kuřátko si proseká cestu z louky a poprvé je daleko od domova. V pavučině najde chycenou myšku, pomůže jí
a získá kamarádku, která mu ukáže schované hnízdo. Pořád je ale samo. Teprve za jezerem, v levelu 3, najde druhé kuřátko.

## Mapa

Měří 48 × 28 m. Popis je v `content/maps/web_meadow/map.tres`.

| Kde | Co tam je |
|---|---|
| vlevo | vchod z louky, vysoká tráva s uličkami, vlevo dole schované hnízdo |
| uprostřed nahoře | pavučina mezi smrkem a břízou, v ní myška; vedle má pelíšek pavouk, který přijde až po jejím vysvobození |
| uprostřed dole | dutý kmen ucpaný listím, pod ním jsou žížalky |
| vpravo | jezero široké asi 8 m se třemi řadami leknínů, po písničce zůstane jedna, v lehčí hře rovná |
| úplně vpravo | druhý břeh, odtud se jde do levelu 3 |
| v každé hře jinde | čtyři kameny k odvalení ([031](specs/031-rainbow-worm.md)) |

## Úkoly

| # | Úkol | Co se stane |
|---|---|---|
| 1 | Myška v pavučině | Myška píská a má nad hlavou „!“. Kuřátko pavučinu dvakrát sekne (H756) a myška je volná. Hned mu dá klíč, kterým v levelu 3 otevře vlkovu past (H785). Srp kuřátku zůstane, bude ho potřebovat v levelu 3 (H72). |
| 2 | Schované hnízdo | Myška běží napřed a chvíli čeká, až ji kuřátko dožene. Jít za ní se nemusí, doběhne i sama (H786). Kdo je na cestě před ní, na toho nečeká (H280). Ukáže mu hnízdo, travnatý domeček. Potom si žije po svém: přechází kolem hnízda, čmuchá a v noci vedle něj spí (H313). |
| 3 | Pavouk opravář | 20 až 60 vteřin po vysvobození se pavouk spustí shora, pavučinu opraví a jde vedle spát. Kdo ho pak vyruší: v lehčí hře ustoupí stranou, v těžší vyrazí, kousne a kus cesty ho honí ([030](specs/030-difficulty.md)). |
| 4 | Něco k snědku | Dutý kmen dole uprostřed je ucpaný listím. Když je myška volná, kuřátko ho vyhrabe a pod ním jsou žížalky (H111, H118). Myška nic nechce, chtěla jen pomoct. |
| 5 | Žabí písnička | Žába zakváká melodii a rozsvítí lekníny. Kuřátko po nich přeskáče ve stejném pořadí: 3, 4 a 5 tónů. Potom zůstane jen jedna řada leknínů. V lehčí hře je rovná a kdo skočí špatně, vyhoupne se zpátky na leknín, ze kterého skočil (H423, [048](specs/048-easier-pads.md)). V těžší hře je klikatá, kdo z ní spadne, doplave na bližší břeh (H301, H302), a leknín, který do písničky nepatří, po špatném skoku potopí nadobro (H300). Dobrý letec jezero přeletí a jde rovnou dál. |

## Srdíčka

O srdíčka tu jde přijít jen v těžší hře, když kuřátko kousne pavouk. Kdo přijde o všechna, začne level znovu u vchodu:
myška je zase v pavučině a klíč má u sebe ([014](specs/014-hearts-and-wolf.md)).

## Jídlo a spánek

| Kdy | Jídlo | Spánek |
|---|---|---|
| než kuřátko pomůže myšce | tráva a pařez tady i doma na louce | jen doma |
| potom | totéž | doma i ve hnízdě, hra se uloží |
| po vyhrabání listí z dutého kmene | navíc žížalky v kmeni | doma i ve hnízdě |

Jídlo v trávě je tu od 0.3.0 ([068](specs/068-dig-in-grass.md), [063](specs/063-logs-and-rainbow-worms.md)). Předtím tu před vyhrabáním listí žádné nebylo
a výprava stála na tom, jestli kuřátko stihne návrat. Pomoc myšce má pořád velkou odměnu: hnízdo.
Kdo v něm chce vstát s plnou energií, musí ten den něco sníst (H41), je jedno kde.
Ve hnízdě si kuřátko lehne dovnitř a druhé, když už s ním chodí, vedle něj (H260, H261).
Zaseknout se nejde: i nejhorší ráno s 30 % energie dá asi 3 minuty chůze (v těžší hře přes 2,5) a domů je to z konce mapy zhruba 25 vteřin.
A když energie dojde, kuřátko chodí dál, jen pomaleji (H621 a [060](specs/060-energy-and-hunger.md)).
