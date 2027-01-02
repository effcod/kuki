# 007 Myška v pavučině

Stav: **zadáno zadavatelem** (2026-12-29), čeká na vyzkoušení. Navazuje na [006](006-second-map.md),
příběh celého levelu je v [level-2.md](../level-2.md).

## Jak se to má chovat

| Když | Pak |
|---|---|
| kuřátko přijde do levelu 2 | myška píská z pavučiny, má nad hlavou „!“ a kuřátko se za ní otočí |
| kuřátko se k pavučině blíží, z kterékoli strany | vlákna, myšku ani pavouka nepřekrývají kytky, květy za ní nejsou vidět (H355) |
| kuřátko se srpem stojí u pavučiny, z kterékoli strany | tlačítko nabídne sekání; bez srpu ne |
| kuřátko naposledy sekne (kolikrát a co je vidět mezi tím, říká [076](076-web-in-two-cuts.md)) | myška je volná a srp kuřátku zůstane (viz [008](008-key-instead-of-iron.md)) |
| myška je volná | do 1,5 vteřiny dá kuřátku klíč a hra se uloží; potom běží napřed ke schovanému hnízdu, nikdy ne přes překážku. Jít za ní se nemusí (H785) |
| kuřátko se opozdí nebo odbočí | myška počká tak blízko, aby byla vidět, a zapíská; když kuřátko nejde, po 6 vteřinách doběhne ke hnízdu sama (H786) |
| kuřátko odejde z mapy, usne nebo se hra načte dřív, než myška doběhne | klíč má a hnízdo je odhrnuté, myška žije u něj (H786) |
| kuřátko běží po cestě před myškou | myška nečeká; kdo je u hnízda první, za tím doběhne (H280) |
| kuřátko myšce stojí v cestě | myška ho obejde, a když do ní vejde, uhne (H281, H282) |
| myška doběhne ke hnízdu | tráva se rozhrne a hnízdo je vidět, hned se v něm dá i spát |
| myška už hnízdo odhrnula | žije po svém: chodí a pobíhá mezi pěti místy u domečku, čmuchá, honí si ocásek, občas si zdřímne a ohlédne se po kuřátku, které přijde blíž než 2,6 m (H313, H314, H401) |
| pod dubem leží žalud | myška si pro něj dojde, odnese ho jinam a tam ho v tlapkách sní; koho kuřátko vyruší, ten si ho nechá a sní ho jinde (H401) |
| kuřátko vejde do žaludu | odkopne ho kousek dál, nejdál 2,9 m od dubu; myška si ho i tam najde (H404, H395) |
| začne se stmívat, nebo jde kuřátko spát | myška dojde k domečku a usne vedle něj, ráno chvíli po kuřátku vstane (H315) |
| kuřátko přijde na mapu nebo se hra načte | myška je tam, kde má podle denní doby být; nic navíc se neukládá (H315) |
| hnízdo ještě není ukázané | nejde v něm spát |
| kuřátko jde ve hnízdě spát | skočí dovnitř a lehne si, druhé kuřátko vedle něj; ráno kouká ven (H260 až H262) |
| kuřátko spí ve hnízdě | hra se uloží a příště začne tady; kdo ten den nejedl, má ráno tolik energie, s kolika usnul ([070](070-grass-house-and-morning.md)) |
| myška ještě není volná | pavouk není vidět |
| od vysvobození uplyne 20 až 60 vteřin | pavouk se spustí shora, opraví pavučinu, lehne si vedle a spí |
| kuřátko spadne do jezera | proud ho vrátí na břeh, ze kterého přišlo, po dozpívané písničce doplave na ten bližší ([010](010-frog-song.md)), v lehčí hře na leknín ([048](048-easier-pads.md)); z vody nejde vyskočit |
| kuřátko letí přes jezero | netrénované spadne do vody, dobře trénované přeletí |
| hráč uloží doma nebo ve hnízdě a spustí hru znovu | postup v obou levelech zůstane |

## Co tu ještě není

- Na druhém břehu zatím není přechod, level 3 neexistuje. Klíč proto ještě nejde použít.
- Úkol, po kterém se v levelu 2 objeví jídlo.

## Hotovo je, když

- všechny řádky tabulky mají test a `./verify.sh` je zelený
- zadavatel hru vyzkouší a schválí
