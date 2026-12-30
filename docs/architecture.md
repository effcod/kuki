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

`Level` umí, co platí všude: žížalky, zarostlé přechody a lekníny. Level s vlastními úkoly z něj dědí.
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
na určitém místě s `--at=<místo>`, jména jsou v `places` mapy. Uložená hra se nezmění.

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
| vlastnosti, reakce a náročnost | `content/chicks/<jméno>/chick.tres` (`core/chick_data.gd`): všechno, čím je hra za jedno kuřátko lehčí než za druhé, je jen tady |
| model a barvy | `assets/chicks/<jméno>_model.glb`, `_model.png`, `_model_blink.png` |
| vajíčko a fotografie s ním | `assets/chicks/egg_<jméno>.png`, `assets/scenery/photo_<jméno>.png`, vyrábějí je `make_egg.py` a `make_house.py` |
| úvodní obrazovka | `Choose.PLACES`, `NAMES` (původní jména), `COLORS` a klávesy v `Choose._input()`, ty počítají se dvěma |
| uložená hra | `Main.SAVES` |
| druhé kuřátko | `Friend.CHICKS`; hra počítá s jedním nevybraným, u tří by musela vybrat |
| pírka při zranění | `Feathers.COLORS` |

## Ukládání

**Ukládání na disk je vypnuté** přepínačem `Main.SAVES_TO_DISK` (T19), každé spuštění začíná znovu.
Rozehraná hra každého kuřátka jen čeká v paměti (`Main._paused`), dokud se aplikace nezavře. Dál platí pro zapnuté ukládání:

- Ukládá se po líhnutí, po spánku v domečku nebo v hnízdě, po ztrátě všech srdíček v levelu 2 a 3, po závěru a po milníku příběhu.
  Milníky jsou události v `Level.milestones`: otevření pasti, mámino pírko na trní, přivítání s mámou, pírko ze schránky a konec příběhu po něm. Předání píšťalky ukládá `Game` na každé mapě.
- Jméno od hráče drží `Main` v paměti pro obě kuřátka. Hra ho dostane při otevření (`Character.nickname`)
  a uloží ho s ostatním postupem, úvodní obrazovka si ho pak ze souboru přečte.
- Každé kuřátko má svůj soubor (`Main.SAVES`). Obsah popisuje `core/save_data.gd`, čte a zapisuje `core/save_file.gd`.
- Zapisuje se nejdřív do `.new`, přerušený zápis tak starší hru nezničí.
- Hru, kterou nejde přečíst (poškozenou nebo z novější verze), první další uložení nepřepíše. Odloží ji vedle jako `.bak`,
  další jako `.bak2`, `.bak3`… Hra zálohy sama nenačítá ani nemaže.
- Soubor má číslo verze. Při změně obsahu zvyš `SaveData.VERSION`, nauč `from_dictionary()` číst i starší a přidej starší soubor do testů.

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
- **Veverčiny pochůzky:** co má na práci (pití, dřívko, pařez, ukázat cestu), vybírá `core/squirrel_errands.gd`.
  Cestu dolů a zpět řídí `core/squirrel_trip.gd`. Dokud je pryč, oříšky nepadají. Přerušenou cestu ráno zopakuje.
- **Dřívko a pařez** mají stav v `core/stick.gd` a `core/stump.gd`, vzhled v `world/story_props.gd`. Do zobáčku se vejde jen jedna věc.
- **Spadlé oříšky** jsou jen obraz, i když do nich jde kopnout: `world/acorns.gd`. Úkol v `core/acorn_quest.gd` o nich neví.
- **Kameny s duhovou žížalkou:** `core/worm_rocks.gd` počítá strčení, vybere, kam se kámen skutálí (`RockData.rolls_to` z mapy),
  a jednou rozhodne, jestli pod ním žížalka je. Pravděpodobnost je v `chick.tres`, výsledek ve skutcích. Obraz je `world/rock_view.gd`.
  Řadu zbývajících strčení nad hlavou dává `MeadowLevel.pushes()`.
- **Travnatý domeček:** kam si kdo lehne, říká `Level.beds`, `Game` tam kuřátko pošle skokem. Obraz jsou dva obrázky,
  jeden za kuřátkem a jeden před ním (`world/nest_view.gd`).
- **Myška a pavouk:** ke hnízdu vede `core/mouse_guide.gd`, kuřátka cestou obchází přes `core/sidestep.gd`.
  Po předání klíče žije podle `core/mouse_life.gd` (místa jsou v mapě, trasa `mouse`, na prvním spí). Pavučinu opravuje `core/spider_repair.gd`.
  Pavouka v pelíšku, který ustupuje nebo kouše, řídí `core/spider_den.gd`.
  Listí v dutém kmeni je `core/leaf_pile.gd`.
- **Lekníny a písničku** řídí `core/frog_song.gd` podle `pads` a `songs` z mapy,
  po písničce zůstanou jen lekníny z `crossing`. Kdo během ní spadne, toho proud donese na nejbližší
  hotový (`nearest_solid()`). Skok u leknínů míří na střed
  nejbližšího ve směru pohledu, let z rozběhu má přednost jen tehdy, když by kuřátko doletělo na sucho.
  Na první leknín sloky jde některým kuřátkem i dojít. Rozezpívanou nápovědu žába vždy dozpívá, utne ji jen spánek a přechod na jinou mapu.
- **Vlk v pasti** je `core/trapped_wolf.gd`, ukazuje ho `world/trapped_wolf_view.gd`. Po otevření pasti ho nahradí
  volný vlk `core/free_wolf.gd` (obraz `world/free_wolf_view.gd`): dá kuřátku píšťalku a na zapískání přiběhne na kterékoli mapě.
  Pelíšek na louce je `core/wolf_bed.gd`.
- **Medvěd** je `core/bear.gd`, jeho čísla jsou v `content/animals/bear/animal.tres` (`core/bear_data.gd`), čas na zastavení a rychlost
  honičky v `chick.tres`.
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
- **Mapu** kreslí `world/meadow.gd` podle jejích dat, všechny čtyři. Průchody mezi mapami jsou posekané i za okrajem,
  zarostlé až po posekání. Přítmí lesa určuje `MapData.gloom`, po záchraně mámy se rozjasní (`Story.sunny()`).
- **Podrost** (`undergrowth` v `map.tres`): nízké trsy na holých místech, jen na pohled. Chodí se přes ně.
- **Tráva v rozích:** před předním okrajem mapy se sází tak daleko, kam kamera dohlédne (`FollowCamera.reaches()`).
- **Domeček** je obrázek s vnitřkem. Mapa říká, kde je rampa a podlaha, tam stěny neplatí. Do správné výšky
  kuřátko posune `Meadow.stand_at()`.
- **Denní dobu** dělá jedna barevná vrstva nad loukou (`world/daylight.gd`), obrázky samy barvu nemění.
- **3D postavy** jsou kuřátka, veverka, vlk, medvěd a máma. Model a kostru vyrábějí skripty v `tools/`, pózy a pohyby počítá tělo ve `world/`.
  Obě kuřátka mají stejné tělo a kostru, pohyby jsou proto společné. Myška, pavouk a žába jsou malované.
- **Zvuky a hudbu** spouští `world/sounds.gd`. Zazní jen to, co kuřátko může slyšet. Smyčky a náladu hudby určuje příběh levelu
  (`Story.loops()`, `Story.mood()`), napínavá hraje jen při honičce s medvědem. Přivítání a závěr mají vlastní. Kameru posune `Story.glance()`.
- **Velké soubory první mapy** čte `world/ahead.gd` ve vedlejších vláknech, dokud hráč vybírá kuřátko, a drží je v paměti
  celou hru. Když louka dostane další velký obrázek nebo model, patří do `Ahead.FILES`.
- **Úvodní obrazovka** (`world/choose.gd`) nastaví zvolené kuřátko (`Main.chosen`). Nadpis a motýlek jsou `ui/title.gd` a `ui/butterfly.gd`,
  políčko na jméno je `ui/name_field.gd`.
- **Jmenovku zvířete** ukáže `Main._show_name()` u každého viditelného těla (`Body`), jehož postava má v datech jméno.
  Koho už kuřátko zná, je ve skutcích (`met_<zvíře>`). Volné místo hledá `ui/name_tag.gd`, písmo je v `ui/lettering.gd`.
- **Obrázky, modely a vlastní zvuky** vyrobí znovu `tools/build_assets.sh`, pořadí skriptů je v něm.
  Obrázky zadavatele připravuje `tools/prepare_pictures.py`.
