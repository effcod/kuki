# Architektura

Základ je **schválený nahrubo** (2026-12-29). Text popisuje dnešní kód, při změně stavby ho uprav ve stejném kroku.

## Hlavní myšlenka

Logika hry nic neví o obrazu. Dá se spustit bez okna a odehrát celý herní den během testu.

```
hráč → ui/controls.gd ─signály→ world/main.gd ─act(), jump(), pet(), whistle(), tick()→ core/game.gd
                                      ↑                                                     │
        obraz, ikony, zvuky ←─────────┴────────── signál happened(WorldEvent) ←─────────────┘
```

- **Událost** (`WorldEvent`): co se stalo, kde, jak daleko je to slyšet a kam upozorňuje.
- **Smysly** (`Senses`): rozhodnou podle vzdálenosti, jestli ji postava slyší. Jiný smysl než sluch není.
- **Mozek** (`Brain`): najde v datech postavy reakci s nejvyšší důležitostí a udělá z ní záměr.
  Nahradí jím ten současný, pokud není důležitější.
- **Záměr** (`Intent`): co postava dělá, jak dlouho a jakou má ikonu. Akce hráče jsou také záměry, jen je místo dat zakládá level.
- **Tělo** (`Body`): předvede, co postava dělá (`Character.action()`). Jen ono zná model a animace.

Postavu tvoří `Character` a její vlastnosti a reakce jsou v `content/`. Mozek mají všechny postavy stejný.
Co zvíře dělá samo od sebe (veverčiny pochůzky, vedení myškou, vlk v pasti), je kód v `core/`, ne data.

## Složky

| Složka | Co v ní je | Co nesmí |
|---|---|---|
| `core/` | logika: hra, levely, postavy, úkoly, čas, pohyb, ukládání | používat scény, obrázky, zvuk ani vstup; číst smí jen z `content/` |
| `world/` | obraz a zvuk: scény, těla postav, mapa, příběhy levelů, kamera | měnit stav hry, to smí jen `main.gd` |
| `ui/` | ukazatele, ikony, dotyk a klávesnice | znát třídy z `core/` a `world/`; vysílá signály a hodnoty dostává od `main.gd` |
| `content/` | data `.tres`: jedna složka na každé zvíře, kuřátko a mapu | obsahovat kód nebo obrázky |
| `assets/` | modely, obrázky, zvuky a `catalog.json` | mít soubor bez záznamu v katalogu |
| `tests/` | testy logiky, zadání a průchod hrou | |
| `tools/` | skripty, které vyrábějí `assets/`, a `check_project.py` | být součástí vydané hry |
| `temp/` | pokusy na zahození, mimo git | být použita ve hře |

Hranice mezi složkami hlídá `tools/check_project.py`.

## Jak běží jeden snímek

1. `Main._process()` zavolá `Game.tick()` s uplynulým časem a směrem od hráče. Delší snímek se dělí na kroky po 0,05 s.
2. `Game` posune denní dobu, kuřátko, hlad, úkoly levelu (`Level.tick()`), přechody mezi mapami, zvířata a druhé kuřátko.
3. Dokončený záměr předá levelu (`Level.finish()`), ten vrátí, co se stalo.
4. Každou událost dostane kuřátko, zvířata levelu a druhé kuřátko. Potom ji `Game` vyšle signálem `happened`.
   `Main` ji předá zvukům, obrazu líhnutí a příběhu levelu (`Story.react()`).
5. `Main` podle stavu hry překreslí svět i ukazatele.

Tlačítko činnosti se ptá `Game.context()`, tedy hlavně `Level.offer()`. Nové místo přidá svou nabídku tam,
ovládání se nemění. Stisk založí záměr v `Level.begin()`.

## Levely

`Level` umí, co platí všude: žížalky, kameny k odvalení, zarostlé přechody a lekníny. Level s vlastními úkoly z něj dědí.
Jeho obraz stejně tak dědí ze `Story`.

| Mapa | Logika | Obraz | Co v ní je |
|---|---|---|---|
| `meadow` | `meadow_level.gd` | `meadow_story.gd` | domeček, veverka, voda, oříšky, kámen s dřívkem, pařez se srpem, čtyři kameny s duhovými žížalkami |
| `web_meadow` | `web_level.gd` | `web_story.gd` | myška v pavučině, hnízdo, pavouk, listí v kmeni, žába a lekníny |
| `wolf_forest` | `forest_level.gd` | `forest_story.gd` | vlk v pasti, keř, prut a ryba, houští s druhým kuřátkem |
| `bear_forest` | `bear_level.gd` | `bear_story.gd` | medvěd, trní s pírkem, křoví na schování (`burrow_view.gd`), dub s úlem (`hive_view.gd`), zavalený dutý strom (`blocked_tree_view.gd`) a přivítání s mámou (`reunion_view.gd`) |

Co u domečku přibude po závěru hry (máma, nová fotka, pírko ve schránce), ukazuje `world/family_home.gd`.
Obrazovka „Pokračování příště“ po vyzvednutí pírka je `ui/end_screen.gd`. Dokud ji hráč nezavře, hra stojí.

**Co platí na všech mapách**, je u postavy: věci u sebe (`Character.things`), skutky příběhu (`Character.deeds`),
srdíčka (`Character.hearts`). Druhé kuřátko (`core/friend.gd`) a volný vlk (`core/free_wolf.gd`) patří hře, ne levelu.

**Když vede hra:** líhnutí (`Game.hatching`), závěr (`Game.finale`) a přivítání s mámou (`Level.is_leading`) vedou postavy samy
a den stojí. Při líhnutí hráč ťuká a hladí, jinak se jen dívá. Úvod a závěr jde přeskočit, přivítání ne.

**Zranění:** level v `hits` řekne, která událost bere srdíčko a jak daleko kuřátko odhodí. Bez srdíček se hra zatmí
a level začne od začátku: `Level.forget()` vrátí věci a skutky kuřátka, `Game` pak level otevře nový. Když `forget()` vrátí
`false`, má ho kuřátko za sebou a jen se postaví ke vchodu. Kuřátko při zranění pláče (`Character.is_crying()`).
Srdíčka jsou vidět od první mapy, která má něco v `hits`.

**Paměť:** `Game` drží postup všech navštívených map, to je jen pár čísel. Obraz existuje vždy jeden, při přechodu
se starý uvolní a nový postaví. Stejné rostliny, stromy a stíny se kreslí hromadně, větší mapa proto nestojí víc kreslení.
Jiné mapy během té doby stojí, ráno se ale obnoví všechny.

## Přidání nového prvku

### Mapa bez úkolů

Stačí data, žádný kód:

1. Založ `content/maps/<jméno>/map.tres`: velikost, překážky, cesta, voda, žížalky, ozdoby, začátek (`door`) a přechody (`gates`).
2. Na sousední mapě přidej přechod se stejným jménem v `leads_to`.

Meze: přechod vede jen doleva nebo doprava a cesta má končit u něj. Zem unese 16 bodů cesty (i s pokračováním za přechody),
8 záhonů a 16 kruhů vody. Nový druh překážky potřebuje obrázek v `Meadow.THINGS` nebo `WIDE_THINGS`.
Voda s `has_current` vrací kuřátko na břeh.

Prohlédnout mapu jde hned: `godot --path . res://world/main.tscn -- --map=<jméno>`,
na určitém místě s `--at=<místo>`, jména jsou v `places` mapy, a těžší s `--difficulty=hard`. Uložená hra se nezmění.

Testy samy projdou všechny složky: přechod musí vést na bezpečné místo, zem se musí vejít do shaderu a každá překážka musí být vidět.
Náhodnou chůzi po mapě a dosažitelnost míst přidej podle `walk_wolf_forest_test.gd` a `spec_011_test.gd`.

### Level s úkoly

K mapě navíc:

| Co | Kde | Když se zapomene |
|---|---|---|
| logika: třída z `Level` a řádek v `Levels.open()` | `core/` | **potichu:** mapa se otevře bez úkolů |
| obraz: třída ze `Story` a řádek ve `Story.open()` | `world/` | **potichu:** úkoly nejsou vidět |
| místa a trasy úkolů (`places`, `trails`), ne v kódu | `map.tres` | chyba při otevření mapy |
| zvuk události, hlas činnosti | `Sounds.EVENTS`, `Sounds.VOICES` | test ohlásí událost, kterou nic neukáže, nezahraje a nikdo na ni nereaguje |
| smítka při události | `Main._on_happened()` | **potichu:** bez efektu |
| póza kuřátka pro novou činnost | `ChickBody._wanted_pose()` | **potichu:** kuřátko stojí |
| ikona nabídky, přání nebo věci | `tools/make_icons.py`, `assets/ui/`, katalog | kontrola ohlásí chybějící ikonu nabídky a přání |
| ukládání, viz [níž](#ukládání) | `SaveData` a `write()` a `read()` levelu | **potichu:** postup se po načtení ztratí |

Věci a skutky se ukládají samy. Pole v `SaveData` potřebuje jen to, co se do nich nevejde, třeba počet seknutí.

### Zvíře

1. `content/animals/<jméno>/animal.tres`: vlastnosti, jméno pro jmenovku (`name`) a reakce „událost → záměr, důležitost, ikona“.
2. Obrázek nebo model v `assets/animals/` a záznam v katalogu.
3. Tělo `world/<jméno>_body.gd`: malované dědí z `Body`, 3D z `ModelBody`, čtyřnohé z `FourLegsBody`.
   Kontrola odmítne zvíře bez těla nebo bez animace pro některou reakci z dat.
4. V levelu postavu založ, posílej jí události v `perceive()` a pusť jí mozek v `tick_animals()`.
   Bez toho potichu nikdy nezareaguje.
5. V příběhu levelu přidej tělo, jeho `refresh()` a bublinu do `bubbles()`.

### Kuřátko

| Co | Kde |
|---|---|
| vlastnosti a reakce | `content/chicks/<jméno>/chick.tres` (`core/chick_data.gd`), náročnost v nich není |
| model a barvy | `assets/chicks/<jméno>_model.glb`, `_model.png`, `_model_blink.png` |
| vajíčko a fotografie s ním | `assets/chicks/egg_<jméno>.png`, `assets/scenery/photo_<jméno>.png`, vyrábějí je `make_egg.py` a `make_house.py` |
| úvodní obrazovka | `Choose.PLACES`, `NAMES` (původní jména), `COLORS` a klávesy v `Choose._input()`, ty počítají se dvěma |
| uložená hra | `Main.SAVES` |
| druhé kuřátko | `Friend.CHICKS`; hra počítá s jedním nevybraným, u tří by musela vybrat |
| pírka při zranění | `Feathers.COLORS` |

### Náročnost

Hráč ji vybírá na začátku hry a uloží se s ní. Jsou dvě, `DifficultyData.EASY` a `HARD`, a jejich čísla jsou
v `content/difficulties/<jméno>/difficulty.tres` (`core/difficulty_data.gd`). Kód v `core/` se na ně ptá kuřátka:

```gdscript
chick.energy.spend(chick.rules.push_energy)
```

- `Game` ji nastaví (`Character.rules`), než otevře první mapu, takže platí už v `_init()` levelu. Během hry se nemění.
- Nové pravidlo je nové pole v `DifficultyData` s hodnotou pro lehčí hru a jeho těžší číslo v `hard/difficulty.tres`.
  Na jméno náročnosti (`rules.id`) se kód neptá, jen úvodní obrazovka ho používá jako ikonu.
- Podle `chick.data.id` se náročnost poznat nedá. Platí jen pro hráčovo kuřátko, `rules` ostatních postav nic neznamenají.

## Ukládání

- Ukládá se po líhnutí, při každém příchodu do levelu přechodem, po spánku v domečku nebo v hnízdě, po ztrátě všech srdíček,
  po závěru a po milníku příběhu. Milníky jsou události v `Level.milestones`, nový tam stačí připsat (H343, H382, H385, H386).
  Kameny a duhové žížalky v nich jsou na každé mapě, level přidává svoje přes `append_array()`.
  Předání píšťalky ukládá `Game` na každé mapě. Místo ani denní doba se neukládají, po načtení je ráno a kuřátko stojí u vchodu.
- Co se stihlo mezi uloženími, zůstane jen v paměti (`Main._paused`), dokud se aplikace nezavře.
- Každé kuřátko má svůj soubor (`Main.SAVES`). Obsah popisuje `core/save_data.gd`, čte a zapisuje `core/save_file.gd`.
- Jména od hráče jsou v `names.json` (`core/names_file.gd`), zapisují se hned a vymazání postupu přežijí. Hra si jméno
  uloží taky, do verze 10 bylo jen tam.
- Zapisuje se do `.new`, přečte se to zpátky a teprve celé to naráz nahradí starší soubor. Ta předchozí hra zůstává jako `.old`
  a použije se, když poslední nejde přečíst.
- Hru, kterou nejde přečíst (poškozenou nebo z novější verze), první další uložení nepřepíše. Odloží ji vedle jako `.bak`,
  další jako `.bak2`, `.bak3`… Tyhle zálohy hra sama nenačítá ani nemaže.
- Hru, kterou hráč na úvodní obrazovce smazal, odloží jako `.erased` a nechává jen tu poslední (H372). Vrátit ji jde při vypnuté hře:
  přejmenovat `save.json.erased` na `save.json`, u Maji `save_rainbow.json.erased` na `save_rainbow.json`.
- Spuštění na zkoušku (`Main.TRIALS`: `--map`, `--at`, `--finale`, `--difficulty`, `--new-game`, `--smoke-test`) na disk nesahá vůbec.
  Kdo hru při práci spouští bez nich, ať jí dá vlastní `XDG_DATA_HOME`.
- Soubor má číslo verze. Při změně obsahu zvyš `SaveData.VERSION`, nauč `from_dictionary()` číst i starší a přidej starší soubor do testů.
- Testy píšou do vlastní složky (`Main.folder`), po sobě uklízejí přes `GameFixture.forget_everything()`.

## Katalog

Každý soubor v `assets/` má v `catalog.json` popis, původ, nástroj, licenci, datum a rozměry.
Bez povolené licence kontrola neprojde.

## Kontroly

Jeden příkaz `./verify.sh`, spouští se ručně:

1. styl a formát kódu
2. import projektu bez chyb a varování, typy jsou povinné
3. hranice mezi složkami, katalog, licence, ikony, těla postav a nastavení vydání (`tools/check_project.py`)
4. všechny testy z `tests/` bez okna, včetně průchodu hrou; neproběhlý nebo přeskočený test je chyba
5. export pro Linux, zkušební spuštění **vyexportované** hry s hledáním chyb v jejím výpisu a balíček s licencemi

Testy používají gdUnit4 (MIT) z `addons/`, do vydané hry se nepřibaluje.

## Vydání

Vydává GitHub podle `.github/workflows/release.yml`, když v repu přibude značka (T22):

1. Zvedni verzi v `project.godot`, `CREDITS.md` (i značku) a `export_presets.cfg` (`version/name`, a o jedničku `version/code`).
2. Uprav `.github/release-notes.md`, je to popis vydání pro hráče.
3. Změny slouč do `master` a pusť workflow „Vydání“ ručně. Je to zkouška nanečisto: všechno sestaví, ale nic nevydá.
4. Založ a odešli značku, třeba `git tag v0.1.0 && git push origin v0.1.0`. Musí odpovídat verzi, jinak se nevydá nic.

APK staví a kontroluje `tools/export_android.sh`: název balíčku, verzi, podpis, nulová oprávnění a texty licencí uvnitř.
Podpisový klíč dostane jen proměnnými prostředí, do repa ani do `export_presets.cfg` nepatří.

## Jak jsou řešené jednotlivé části

### Pohyb a tempo

- **Pohyb a překážky** počítá logika (`core/walkable.gd`), ne fyzika Godotu. Překážky jsou kruhy, větší tvary se z nich skládají.
  Proto jde bez okna ověřit, že kuřátko nikde neprojde a nezasekne se. Cestu kolem nich hledá `core/pathfinder.gd`.
- **Skok a let** počítá `core/leap.gd` i s tréninkem. Překážky platí i ve vzduchu. Událost skok ani let nepřeruší.
- **Tempo:** každá postava má vlastní rychlost času (`Character.tempo`). Zrychlí se pohyb, činnosti i animace,
  ale den, úkoly a ostatní postavy běží dál stejně. Na tom budou stát lektvary.
- **Zapamatovaný stisk:** co hráč zmáčkne, když kuřátko ještě něco dodělává, `Game` provede hned potom (H271). Zahodí to, když kuřátko
  přijde o srdíčko, ocitne se jinde, začne přivítání nebo je vzhůru někdo nebezpečný (`Level.is_alarmed`).
- **Hlad** hlídá `core/hunger.gd` podle energie. Jeho ikona přebije ostatní, přednost má jen spánek. Při chytání ryby nad kuřátkem
  žádná ikona není, jen řada rybek z `world/fishing_view.gd`.
- **Voda** zastaví chůzi, ale ne let. Kdo do ní spadne, brodí se ven, hloubku počítá `MapData.water_depth()`.
- **Cesta domů:** `core/home_walk.gd` vede kuřátko po bodech `home_route` z mapy. Hráč jen ukáže směr.

### Úkoly a postavy

- **Líhnutí:** děj prvního večera je seznam kroků v `core/hatching.gd`, `Game` ho pustí místo dne. Vajíčko, čepičku,
  slzy a záběry kamery ukazuje `world/hatching_view.gd`, tvar skořápky staví `world/egg_body.gd`.
  Fotografii s vajíčkem věší přes tu namalovanou `Meadow.hang_photo()`, ráno zmizí.
- **Stará fotografie:** kdo na ní svítí, ví `core/old_photo.gd` podle skutků, stín a světlo kreslí `world/old_photo_view.gd`
  a `photo_light.gdshader` podle masky `scenery/photo_lights.png`. V závěru ji rozsvěcují události `face_lit_*`.
  Máma stojí na fotografii za kuřátky, vyskakuje proto z vlastního celého obrázku `scenery/photo_mother.png` a kuřátka před ní
  drží maska `scenery/photo_in_front.png`. Mámu i její bříško na zdi skládá `make_house.py`, masky dělá `make_finale.py`:
  kdo změní jedno, pustí i druhé.
- **Veverčiny pochůzky:** co má na práci (pití, dřívko, pařez, ukázat cestu), vybírá `core/squirrel_errands.gd`.
  Cestu dolů a zpět řídí `core/squirrel_trip.gd`. Dokud je pryč, oříšky nepadají. Přerušenou cestu ráno zopakuje.
- **Dřívko a pařez** mají stav v `core/stick.gd` a `core/stump.gd`, vzhled v `world/story_props.gd`. Do zobáčku se vejde jen jedna věc.
- **Spadlé oříšky** jsou jen obraz, i když do nich jde kopnout: `world/acorns.gd`. Úkol v `core/acorn_quest.gd` o nich neví.
- **Kameny s duhovou žížalkou:** `core/worm_rocks.gd` počítá strčení, vybere, kam se kámen skutálí (`RockData.rolls_to` z mapy),
  a jednou rozhodne, jestli pod ním žížalka je. Pravděpodobnost určuje náročnost, výsledek ve skutcích. Obraz je `world/rock_view.gd`.
  Řadu zbývajících strčení nad hlavou dává `Level.pushes`. Na louce leží kameny pořád stejně (jsou v `obstacles`), jinde je vybere
  `WormRocks.copy_of()` z míst v `MapData.rocks` podle čísla hry `SaveData.rocks_seed`. Každý level má proto vlastní kopii mapy.
  Kámen se ve skutcích jmenuje podle pořadí v tom seznamu, nové místo proto přidej **na konec**. Že nic nezavře a dá se odvalit
  ze všech stran, zkouší `scattered_rocks_test.gd`. Na nové mapě bez `rocks` žádné kameny nejsou.
- **Travnatý domeček:** kam si kdo lehne, říká `Level.beds`, `Game` tam kuřátko pošle skokem. Obraz jsou dva obrázky,
  jeden za kuřátkem a jeden před ním (`world/nest_view.gd`). Oba musí stát na stejném místě, jinak se ze strany rozejdou.
  Vnitřek proto staví `Picture.stand_inside()`: na obrazovce lícuje s předním dílem, ale hloubku má jako zem (`inside.gdshader`, T28).
  Stejně je udělaný vlčí pelíšek a dutina máminého stromu.
- **Myška a pavouk:** ke hnízdu vede `core/mouse_guide.gd`, kuřátka cestou obchází přes `core/sidestep.gd`.
  Po předání klíče žije podle `core/mouse_life.gd` (místa jsou v mapě, trasa `mouse`, na prvním spí). Žaludy, které sbírá,
  má `core/mouse_acorns.gd` a kreslí je `world/fallen_acorns.gd`. Kde pod dubem kvůli nim nic neroste, ví `MouseAcorns.is_among()`. Na rozdíl od oříšků na louce o nich logika ví. Pavučinu opravuje `core/spider_repair.gd`.
  Pavouka v pelíšku, který polehává, ustupuje, nebo kouše a honí, řídí `core/spider_den.gd`.
  Listí v dutém kmeni je `core/leaf_pile.gd`.
- **Lekníny a písničku** řídí `core/frog_song.gd` podle `pads` a `songs` z mapy,
  po písničce zůstanou jen lekníny z `crossing`. Kdo během ní spadne, toho proud donese na nejbližší
  hotový (`nearest_solid()`). Skok u leknínů míří na střed
  nejbližšího ve směru pohledu, let z rozběhu má přednost jen tehdy, když by kuřátko doletělo na sucho.
  Na první leknín sloky jde v lehčí hře i dojít. Rozezpívanou nápovědu žába vždy dozpívá, utne ji jen spánek a přechod na jinou mapu.
- **Vlk v pasti** je `core/trapped_wolf.gd`, ukazuje ho `world/trapped_wolf_view.gd`. Po otevření pasti ho nahradí
  volný vlk `core/free_wolf.gd` (obraz `world/free_wolf_view.gd`): dá kuřátku píšťalku a na zapískání přiběhne na kterékoli mapě.
  Pelíšek na louce je `core/wolf_bed.gd`.
- **Medvěd** je `core/bear.gd`, jeho čísla jsou v `content/animals/bear/animal.tres` (`core/bear_data.gd`), čas na zastavení a rychlost
  honičky určuje náročnost.
  Kdo mu stojí v cestě, říká `Level.avoids`, komu se vyhýbá druhé kuřátko a vlk, `Level.dangers`.
- **Vlk proti medvědovi:** přetahovanou řídí `core/bear_hold.gd`. Úl a včely, které medvěda vyženou, jsou `core/hive.gd`.
- **Kláda a máma:** kláda je `core/fallen_log.gd`. Když je medvěd pryč, vlk k ní doběhne (`core/log_haul.gd`) a přivítání
  (`core/reunion.gd`) odehraje zbytek krok po kroku. Obraz a záběry má `world/reunion_view.gd`, tělo mámy `world/mother_body.gd`.
- **Závěr** je seznam kroků v `core/finale.gd`, ukazuje ho `world/finale_view.gd`. Začne po skutku `mother_free`, skončí ráno u domečku.
  Mámu u domečku potom řídí `core/mother_home.gd`, pírko ve schránce a konec příběhu po něm `core/letter.gd`.
- **Schování do křoví** je jen obraz (`world/hiding.gd`), v `core/` kuřátko stojí vedle. Jestli ho medvěd ztratil, rozhoduje `Bear`.
- **Průchod do medvědího lesa** zavírají stromy z `GateData.trees`, zmizí po skutku `wolf_free`.
- **Píp** je `core/peeping.gd`: kdo smí odpovědět, říká `Level.replies`, kde se pípat nedá, `Level.allows_peep`. Mozky postav nemění.
- **Zábava stojícího kuřátka** (`world/pastime.gd`), **lucerna** (`world/lantern.gd`) a **motýl** (`world/meadow_butterfly.gd`) jsou jen obraz.
  Kdy se kuřátko smí bavit, říká `Game.is_carefree()`.
- **Chytání ryby** řídí `core/fishing.gd`, splávek a vlasec kreslí `world/fishing_view.gd`. Při něm platí klepnutí kamkoli (`Intent.is_tapped`).
- **Druhé kuřátko** vykukuje z houští. Přidá se po skutku `trap_open` a pak chodí po stopě hráče (`core/friend.gd`, obraz `world/company.gd`).

### Obraz a zvuk

- **Svět je 3D se šikmou kamerou**, na louce stojí 3D modely i ploché obrázky čelem ke kameře (`world/picture.gd`).
- **Pořadí kreslení** rostlin a obrázků stojí na předběžném kreslení hloubky. Godot ho na telefonech sám vypíná, proto je
  v `project.godot` prázdné `driver/depth_prepass/disable_for_vendors` (T26). Chybu z telefonu napodobí na počítači hodnota
  `driver/depth_prepass/enable=false`.
  Tenké a průsvitné věci do hloubky nepíšou, kreslí se proto až po rostlinách (`Meadow.AFTER_PLANTS`), třeba pavučina.
- **Výhled skrz pavučinu:** kde by za ní byly vidět květy, sází `Meadow` nízkou trávu (`WebStory.is_seen_through()`).
- **Mapu** kreslí `world/meadow.gd` podle jejích dat, všechny čtyři. Průchody mezi mapami jsou posekané i za okrajem,
  zarostlé až po posekání. Přítmí lesa určuje `MapData.gloom`, po záchraně mámy se rozjasní (`Story.sunny()`).
- **Vzhled země** (voda, odstíny trávy, stíny mraků, okraj cesty) počítá `world/ground.gdshader`, nepravidelnost bere z obrázku `ground/noise.png`.
- **Vržené stíny:** věci a stromy `Picture.cast_from()` a `Picture.casts()`, 3D postavy samy v `world/model_body.gd`, jen když stojí na zemi.
  Je to tentýž obrázek nebo model položený na zem, světla Godotu hra nepoužívá.
- **Vítr a rozhrnutá tráva** jsou ve `world/plants.gdshader`. Kde je kuřátko, říká společná hodnota `walker` (`Picture.part_grass()`).
- **Kytky a trsy navíc** (`_plant_path_hem`, `_plant_strays`, `_plant_feet` v `meadow.gd`) nerostou kolem míst z `places` a věcí,
  které hráč hledá. Kolik volna které místo má, je v `Meadow.CLEAR_MORE`, kolem travnatého domečku v `NestView.HEM`. Druhy kytek určuje `strays` v `map.tres`.
- **Malí motýlci a pyl** jsou ve `world/wildlife.gd`, čas jim dává hlavní scéna.
- **Ostré obrázky** rostlin a věcí připravuje `tools/sharpen_pictures.py` z předloh v `tools/pictures/sharp/`.
- **Podrost** (`undergrowth` v `map.tres`): nízké trsy na holých místech, jen na pohled. Chodí se přes ně.
- **Tráva v rozích:** před předním okrajem mapy se sází tak daleko, kam kamera dohlédne (`FollowCamera.reaches()`).
- **Domeček** je obrázek s vnitřkem. Mapa říká, kde je rampa a podlaha, tam stěny neplatí. Do správné výšky
  kuřátko posune `Meadow.stand_at()`.
- **Denní dobu** dělá jedna barevná vrstva nad loukou (`world/daylight.gd`), obrázky samy barvu nemění.
- **3D postavy** jsou kuřátka, veverka, vlk, medvěd, máma, myška a pavouk. Model a kostru vyrábějí skripty v `tools/`, pózy a pohyby počítá tělo ve `world/`.
  Obě kuřátka mají stejné tělo a kostru, pohyby jsou proto společné. Myšku a pavouka skládá z oblých dílů `tools/small_animals/plan.py`, předlohu nemají.
  Osm nohou pavouka ohýbá `world/spider_leg.gd`. Malovaná je už jen žába.
- **Zvuky a hudbu** spouští `world/sounds.gd`. Zazní jen to, co kuřátko může slyšet. Smyčky a náladu hudby určuje příběh levelu
  (`Story.loops()`, `Story.mood()`), napínavá hraje jen při honičce s medvědem. Přivítání a závěr mají vlastní. Kameru posune `Story.glance()`.
- **Velké soubory první mapy** čte `world/ahead.gd` ve vedlejších vláknech, dokud hráč vybírá kuřátko, a drží je v paměti
  celou hru. Když louka dostane další velký obrázek nebo model, patří do `Ahead.FILES`.
- **Úvodní obrazovka** (`world/choose.gd`) nastaví zvolené kuřátko (`Main.chosen`) a náročnost nové hry
  (`Main.difficulty`). Obě otázky, na náročnost i na začátek znovu, ukazuje `ui/choice_panel.gd`. Nadpis a motýlek jsou `ui/title.gd` a `ui/butterfly.gd`,
  políčko na jméno je `ui/name_field.gd`. Stojí na celé louce prvního levelu (`Meadow`), posunuté o `Choose.SPOT`. Jména a tlačítka se drží
  nohou kuřátka (`_feet_of()`), protože na telefonu a na tabletu je jinak velké.
- **Jmenovku zvířete** ukáže `Main._show_name()` u každého viditelného těla (`Body`), jehož postava má v datech jméno.
  Koho už kuřátko zná, je ve skutcích (`met_<zvíře>`). Volné místo hledá `ui/name_tag.gd`, písmo je v `ui/lettering.gd`.
- **Obrázky, modely a vlastní zvuky** vyrobí znovu `tools/build_assets.sh`, pořadí skriptů je v něm.
  Obrázky zadavatele připravuje `tools/prepare_pictures.py`.
