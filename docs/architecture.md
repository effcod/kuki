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
Pavouk, medvěd a oba vlci k tomu dědí z `LedAnimal` začátek činnosti a vzdálenost od kuřátka, nic víc společného nemají.
Honičku má pavouk i medvěd vlastní (T63).

## Složky

| Složka | Co v ní je | Co nesmí |
|---|---|---|
| `core/` | logika: hra, levely, postavy, úkoly, čas, pohyb, ukládání | používat scény, obrázky, zvuk ani vstup; číst smí jen z `content/` |
| `world/` | obraz a zvuk: scény, těla postav, mapa, příběhy levelů, kamera | měnit stav hry, to smí jen `main.gd` |
| `ui/` | ukazatele, ikony, dotyk a klávesnice | znát třídy z `core/` a `world/`; vysílá signály a hodnoty dostává od `main.gd` |
| `content/` | data `.tres`: jedna složka na každé zvíře, kuřátko a mapu | obsahovat kód nebo obrázky |
| `assets/` | modely, obrázky, zvuky a `catalog.json` | mít soubor bez záznamu v katalogu |
| `texts/` | anglické překlady textů (`en.po`), viz [Text](#text) | |
| `tests/` | testy logiky, zadání a průchod hrou | |
| `tools/` | skripty, které vyrábějí `assets/`, a `check_project.py` | být součástí vydané hry |
| `temp/` | pokusy na zahození, mimo git | být použita ve hře |

Hranice mezi složkami hlídá `tools/check_project.py`.

### Hlavní scéna

`world/main.tscn` je jedna scéna, její kód je ve třech souborech, které z sebe dědí (T69):

| Soubor | Co v něm je | Co tam patří dál |
|---|---|---|
| `world/world_view.gd` (`WorldView`) | obraz světa: mapa, příběh, postavy, kamera, světlo, zvuky a stavba mapy | počasí |
| `world/game_view.gd` (`GameView`) | co je nad světem: ukazatele, tlačítka, bubliny, jmenovka, tma při přechodu | nové ukazatele a kdy je které tlačítko vidět |
| `world/main.gd` (`Main`) | spuštění, uložené hry, co hráč udělal, co se stalo | co má nové tlačítko nebo klávesa provést |

Klávesy, dotyk a rozložení tlačítek jsou v `ui/controls.gd`. Věci u kuřátka vlevo ([043](specs/043-things-in-hand.md)) mají místa, klepnutí
i animace v `ui/thing_column.gd`, kreslí je `Hud`. Co z toho je v křídle, ví `Character.in_wing` a předvádí `world/held_thing.gd`.
Čím se chodí, ukazuje do prvního kroku `ui/walk_hint.gd` ([046](specs/046-long-day-and-finger.md)).

## Jak běží jeden snímek

1. Když se staví mapa, `Main._process()` jen postaví další kus a skončí ([přechod](#přechod-mezi-mapami)).
   Jinak zavolá `Game.tick()` s uplynulým časem a směrem od hráče. Delší snímek se dělí na kroky po 0,05 s.
2. `Game._tick_once()` posune denní dobu (`Night`), kuřátko (`ChickWalk`), hlad, úkoly levelu (`Level.tick()`), kmeny s jídlem a hnědou půdu
   na všech navštívených mapách, bílé pírko, přechody mezi mapami, zvířata, broučka, druhé kuřátko a vlka.
3. Dokončený záměr předá levelu (`Level.finish()`, hrabání `ChickActions`), ten vrátí, co se stalo.
4. Každou událost dostane kuřátko, zvířata levelu, druhé kuřátko, vlk a rada (`Advice`). Potom ji `Game` vyšle signálem `happened`.
   `Main` ji předá zvukům, obrazu líhnutí a příběhu levelu (`Story.react()`). Zvuk zazní hned, obraz počká, až bude mapa hotová.
5. `Main` podle stavu hry překreslí svět i ukazatele.

Hlavní tlačítko a mezerník ([042](specs/042-main-button.md)) se ptají `Game.main_action`, prázdné znamená skok.
`main_action` je `Game.context()`, tedy hlavně `Level.offer()`, jen u leknínů a pod úlem má přednost skok. Nové místo přidá svou nabídku
do `Level.offer()`, ovládání se nemění. Stisk založí záměr v `Level.begin()`. Novou nabídku přidej i do `ALL` a `PLACES`
v `tests/offers.gd` a do `_set_up()` ve `spec_042_suite`. Když se na to zapomene, sada nebo boti spadnou, pokud na nabídku narazí (T71).
Klávesa E dělá vždy `context()`, a když ten nic nenabízí, hrabe v trávě, Shift vždy skok.
Malé tlačítko nad velkým má skok, když velké nabízí něco jiného, a hrabání, když je `Game.nearby` `ChickActions.GRASS`. Výměnu ikony pod prstem
hlídá `Controls._tick_small()`: nová ikona přijde, až stará zmizí, a stisk do té doby dělá to staré.

### Ťuknutí na zem

Zadání je [049](specs/049-tap-to-walk.md). Cesta ťuknutí:

1. Prst se položí: `Controls.aimed` → `Main._under()` zjistí, co je pod ním, a zapamatuje si to v `TapAim`.
2. Prst se zvedne: `Controls.tapped` → `Main._on_tapped()` (tma, pohlazení, `Game.help()`) → `Game.go(TapGoal)` → `TapWalk` → `Game._arrive()`

| Soubor | Co ví |
|---|---|
| `ui/controls.gd` | co je ještě ťuknutí a co už joystick (`TAPS`) |
| `world/tap_finder.gd` | na co hráč na obrazovce ukázal |
| `world/tap_mark.gd` | kruh na místě, kam ťukl |
| `core/tap_goal.gd` | cíl a co se udělá po příchodu: nic, hlavní tlačítko, skok, nebo hrábnutí do hnědé půdy |
| `core/tap_things.gd` | na které věci jde ťuknout a odkud se použijí |
| `world/tap_glow.gd` | záře ťuknuté věci |
| `core/tap_walk.gd` | kudy se jde: po suchu, po rampě domečku, po leknínech a kolem nebezpečných |

- Na co prst ukazuje, rozhoduje **jen `Main._under()`**, hned když se prst položí. Než se zvedne, kamera s kuřátkem popojede. Místo na věc nebo na zem
  převádí `TapFinder`, bublinu pod prstem najde `GameView._bubble_at()`. `Main._is_new_target()` se `TapFinder` ptá ještě jednou, s kamerou z předchozího ťuknutí.
- `TapWalk.steer()` vrací jen směr a kuřátko jde stejně jako s joystickem. `ChickWalk.tick()` má navíc `is_led`: takové kuřátko nestáčí
  k rampě ani k leknínům, cestu už má.
- Cestu ruší `_tap_walk.stop()`. **Nové tlačítko nebo činnost v `Game`, která má kuřátko zastavit, ho musí zavolat taky.**
- Kdo je nebezpečný a má se obejít, řekne `NextStep.foes()`, stejně jako pro radu.
- Nový ukazatel na obrazovce patří do `taken()` v `Hud` nebo `Controls`, jinak ťuknutí na něj pošle kuřátko pod něj.

### Ťuknutí na věc

Zadání je [050](specs/050-tap-things.md). `Main._thing_at()` najde věc pod prstem (`TapFinder.thing()`) nebo zvíře, kterému patří bublina, a dál je to stejná cesta jako na zem.

**Nová věc začne na ťuknutí reagovat jedním řádkem v `core/tap_things.gd`,** ve funkci té mapy, na které je. Nikam jinam se nepřidává:

| Co to je | Čím se přidá |
|---|---|
| věc, se kterou se něco dělá | `_use(jméno, místo, velikost, nabídky, poloměr překážky, dosah)` |
| zvíře nebo jiná postava, i chodící | `_animal(jméno, postava, velikost, nabídky, dosah)`; bez nabídek kuřátko jen přijde |
| postel | `_bed(jméno, místo, velikost)`; pohlazení má kuřátko na ní jen na těle (`TapGoal.is_under_chick`), kdy se v ní ťuknutím spí, hlídá `Night.may_tap_to_sleep()` |
| věc, která leží na zemi | `_flat(jméno, místo, poloměr, čím se hledá místo)` |
| místo, kam se jen dojde | `_flat(…).goes_to(místo)` |

- **Nabídky** jsou jména z `Level.offer()`, která k věci patří. Jestli se zrovna nabízejí a odkud, se do `TapThings` nepíše, zkusí si to samo (T92).
  Nová nabídka proto musí být nejdřív v `Level.offer()` a potom ji hlavní tlačítko i ťuknutí umí obojí.
- Velikost je polovina šířky a výška obrázku v metrech. Když obrázek začíná nad zemí nebo přečnívá dopředu, doplní se `lifted`.
- Když se obrázky dvou věcí překrývají, vyhraje pod prstem ta, se kterou jde něco dělat, i když je druhá prstu blíž. Věc bez nabídky před domečkem tak
  pošle kuřátko domů, dej ji proto dál od obrázků použitelných věcí.
- Do `finds` patří lambda, ne holá metoda: `Callable` na metodu `TapThings` v paměti nepodrží. A `TapThings` si věci po `find()` nenechává, jinak by v paměti
  zůstal seznam z každého ťuknutí.
- Další ťuknutí skoro na totéž místo obrazovky řeší `Main._meant_by()`: patří pořád prvnímu cíli, i když kamera mezitím ujela.
- Za věc ani zvíře, jehož obrázek sahá aspoň do výšky `TapThings.HIDES`, se nechodí. Místo se hledá jen před ním a mimo jiné takové obrázky. Nový druh stromu přidej do `TapThings.TREES`.
- Věc přidej jen tehdy, když na mapě opravdu je: řádek patří do podmínky, stejně jako u ostatních.
- Do tabulky `USED` v `tests/spec_050_test.gd` přidej řádek. Zkusí ťuknutí z několika míst.
- Záři (`world/tap_glow.gd`) má každá věc bez práce, bere si jen místo a velikost.

### Přechod mezi mapami

Zadání je [041](specs/041-dark-passage.md). Stejně se staví i první mapa po výběru kuřátka, po návratu a po porážce.

1. `Game` je na nové mapě a uložená, než se cokoli staví. Potom vyšle `travelled`.
2. `WorldView._show_map()` si od `Ahead` řekne o velké soubory a předá `Passage` stavbu jako řadu kusů.
3. `Passage` (`world/passage.gd`) zatmí a kusy volá, až když je tma vidět. Za snímek jich udělá víc, dokud nepřekročí
   svůj čas. Kus, který vrátí `false`, se v dalším snímku zavolá znovu, tak se čeká na soubory.
4. Kusy louky dává `Meadow.build_steps()`. Louka je schovaná a nikdo na ni nesahá, dokud není celá.
5. `Unveiling` ukáže mapu při prvním kreslení po dávkách. Grafická karta si tehdy připravuje obrázky a shadery
   a všechno naráz by obraz na dlouho zastavilo. Co má vlastní shader a objeví se až při hraní, ukáže ve tmě `rehearse()`
   (rada v `AdviceView`, žížalka v `DugView`), jinak obraz zastaví, až se to objeví.
6. Při dlouhé stavbě jdou tmou stopy (`ui/footsteps.gd`). Hýbou se jen mezi kusy, jeden kus proto nesmí trvat dlouho.
   Čekání se měří skutečnými hodinami (`Passage.clock`), z dlouhého snímku totiž Godot předá do `_process()` jen kousek času.
   Čas v jiné aplikaci se do něj nepočítá.

- Dokud se staví, `Game.tick()` se nevolá. Tlačítka jdou přes `Main._unless_dark()`, **nové tlačítko tam patří taky**.
- Nový přechod nahradí ten rozdělaný, rozestavěná louka zmizí s prvním kusem té další.
- Testy mají mapu hned (`Passage.is_instant` nastaví `GameFixture`). Kdo zkouší přechod, dědí z `tests/passage_suite.gd`.

### Z čeho se skládá Game

`Game` je jediný vstup pro `world/` a `ui/`, její části zvenku nikdo nevolá. Drží mapy, postavy a pořadí v kroku hry
a rozhoduje, kdy se co stane. Jak se to stane, vědí části:

| Soubor | Co ví |
|---|---|
| `core/chick_walk.gd` | jak se kuřátko hýbe: chůze, brodění, proud, let, kam doskočí a kam ho něco odhodí |
| `core/night.gd` | spánek a ráno: kdy se nabídne postel, kdy unavené kuřátko usne samo, kdy začal nový den bez spánku, noci venku, jídlo přes den a síla po probuzení |
| `core/chick_actions.gd` | co udělá tlačítko: nabídka, hrabání, skok, pohlazení a zapamatovaný stisk |
| `core/defeat.gd` | ztráta srdíčka, pláč a zatmění po ztrátě posledního |
| `core/progress.gd` | co se přenese do uložené hry a zpátky |
| `core/next_step.gd` | který krok příběhu je na řadě a kde je; čte jen stav hry |
| `core/tap_walk.gd` | kudy a kam kuřátko jde za ťuknutím a kdy už je na místě ([049](specs/049-tap-to-walk.md)) |
| `core/tap_things.gd` | na které věci jde ťuknout a co s nimi kuřátko udělá ([050](specs/050-tap-things.md)) |
| `core/advice_way.gd` | kudy se ke kroku příběhu jde: kolem překážek a nebezpečí a po leknínech |
| `core/advice.gd` | kdy hráči poradit, kam dál ([045](specs/045-advice.md)) |

- Část smí znát jen ty, které v tabulce stojí nad ní, a o `Game` neví. Mapu jí dá `Game`, kuřátko dostane při založení.
- Co se stane uprostřed kroku, ohlásí část signálem `happened`. `Game._announce()` to hned rozešle a teprve potom krok pokračuje.
  Na tom pořadí stojí ukládání i záznamy chování.
- V `Game` zůstává všechno, co mění mapu nebo sahá na víc postav naráz: přechod, návrat po porážce (`_come_back()`), ráno na všech
  mapách (`_prepare_morning()`), líhnutí, závěr a kdy uložit (`_announce()`).
- Nová věc patří do části, které se týká. Když žádné, dostane vlastní soubor a `Game` ji jen posune v kroku.

## Levely

`Level` umí, co platí všude: hrabání v trávě, kmeny s jídlem, kameny k odvalení, zarostlé přechody a lekníny. Level s vlastními úkoly z něj dědí.
Jeho obraz stejně tak dědí ze `Story`.

| Mapa | Logika | Obraz | Co v ní je |
|---|---|---|---|
| `meadow` | `meadow_level.gd` | `meadow_story.gd` | domeček, veverka, voda, oříšky, kámen s dřívkem, pařez se srpem, mámino pírko v trávě na konci, čtyři kameny s duhovými žížalkami |
| `web_meadow` | `web_level.gd` | `web_story.gd` | myška v pavučině, hnízdo, pavouk, listí v kmeni, žába a lekníny |
| `wolf_forest` | `forest_level.gd` | `forest_story.gd` | vlk v pasti, keř, prut a ryba, houští s druhým kuřátkem |
| `bear_forest` | `bear_level.gd` | `bear_story.gd` | medvěd, trní, křoví na schování a na spaní (`burrow_view.gd`), dub s úlem (`hive_view.gd`), zavalený dutý strom (`blocked_tree_view.gd`) a přivítání s mámou (`reunion_view.gd`) |

Co u domečku přibude po závěru hry (máma, nová fotka, pírko ve schránce), ukazuje `world/family_home.gd`.
Obrazovka „Pokračování příště“ po vyzvednutí pírka je `ui/end_screen.gd`. Dokud ji hráč nezavře, hra stojí.

**Co platí na všech mapách**, je u postavy: věci u sebe (`Character.things`), skutky příběhu (`Character.deeds`),
srdíčka (`Character.hearts`). Druhé kuřátko (`core/friend.gd`) a volný vlk (`core/free_wolf.gd`) patří hře, ne levelu.

**Když vede hra:** líhnutí (`Game.hatching`), závěr (`Game.finale`) a přivítání s mámou (`Level.is_leading`) vedou postavy samy
a den stojí. Při líhnutí hráč ťuká a hladí, jinak se jen dívá. Všechno troje jde přeskočit (`Game.skip()`):
přivítání se při tom naráz a potichu dohraje, proto skončí stejně jako bez přeskočení ([077](specs/077-skip-the-reunion.md)).

**Zranění:** level v `hits` řekne, která událost bere srdíčko a jak daleko kuřátko odhodí, zbytek udělá `core/defeat.gd`.
Bez srdíček se hra zatmí a level začne od začátku (`Game._come_back()`): `Level.forget()` vrátí věci a skutky kuřátka,
`Game` pak level otevře nový. Když `forget()` vrátí
`false`, má ho kuřátko za sebou a jen se postaví ke vchodu. Kuřátko při zranění pláče (`Character.is_crying()`).
Srdíčka jsou vidět od první mapy, která má něco v `hits`.

**Paměť:** `Game` drží postup všech navštívených map (`_levels`), to je jen pár čísel. Obraz existuje vždy jeden, při přechodu
se starý uvolní a nový postaví. Jen na chvíli je vedle staré mapy v paměti i to, co se pro novou přečetlo dopředu.
Stejné rostliny, stromy a stíny se kreslí hromadně, větší mapa proto nestojí víc kreslení.
Jiné mapy během té doby stojí, ráno se ale obnoví všechny, i když kuřátko nespalo ([061](specs/061-night-without-sleep.md)). `Level.start_day()`
dostane, jestli spalo: bdělému nesmí zvířata zmizet před očima.

**Rada, kam dál:** `Advice` měří, jak dlouho hráč nepostoupil, a na krok se ptá `NextStep.find()`. Kdy se radit nesmí, řekne level
v `_allows_advice()` (když to přestane platit během rady, rada zmizí), kam stopy zrovna nesmějí, `_advice_shuns()`, komu se má cesta
vyhnout, `NextStep.foes()`. Událost `way_shown` nebo `acorn_led` pak ukáže
`world/advice_view.gd` a pulzující tlačítko určí `Advice.button()`. Za šera stopy rozsvítí `world/advice_glow.gd` nad vrstvou `Daylight`. Do řízení kuřátka rada nezasahuje.

## Přidání nového prvku

### Mapa bez úkolů

Stačí data, žádný kód:

1. Založ `content/maps/<jméno>/map.tres`: velikost, překážky, cesta, voda, aspoň jeden kmen nebo pařez
   s jídlem (`food_logs`), ozdoby, začátek (`door`) a přechody (`gates`). Bílé pírko (`white_feather`) mapa mít nemusí.
2. Na sousední mapě přidej přechod se stejným jménem v `leads_to`.

Meze: přechod vede jen doleva nebo doprava a cesta má končit u něj. Zem unese 16 bodů cesty (i s pokračováním za přechody),
8 míst s kyprou hlínou (`soils`, dnes jen v dutém kmeni levelu 2) a 16 kruhů vody. Nový druh překážky potřebuje obrázek v `Meadow.THINGS` nebo `WIDE_THINGS`.
Voda s `has_current` vrací kuřátko na břeh.

Prohlédnout mapu jde hned: `godot --path . res://world/main.tscn -- --map=<jméno>`,
na určitém místě s `--at=<místo>`, jména jsou v `places` mapy, a těžší s `--difficulty=hard`. Uložená hra se nezmění.

Testy samy projdou všechny složky: přechod musí vést na bezpečné místo, zem se musí vejít do shaderu a každá překážka musí být vidět.
Že je z každého místa blízko k jídlu, hlídá `spec_068_test.gd`, kmeny `spec_063_test.gd`.
Náhodnou chůzi po mapě a dosažitelnost míst přidej podle `walk_wolf_forest_test.gd` a `spec_011_test.gd`.

### Level s úkoly

K mapě navíc:

| Co | Kde | Když se zapomene |
|---|---|---|
| logika: třída z `Level` a řádek v `Levels.open()` | `core/` | **potichu:** mapa se otevře bez úkolů |
| velké obrázky, modely a hudba mapy (od 100 kB) | `Ahead.OF_MAPS` | test ohlásí chybějící obrázek; bez toho se při stavbě na chvíli zastaví obraz |
| obraz: třída ze `Story` a řádek ve `Story.open()` | `world/` | **potichu:** úkoly nejsou vidět |
| každý krok příběhu do `NextStep`, i do `KINDS`, a do `StoryBot` | `core/next_step.gd`, `tests/story_bot.gd` | `advice_story_test.gd` ohlásí krok bez rady |
| místa a trasy úkolů (`places`, `trails`), ne v kódu | `map.tres` | chyba při otevření mapy |
| zvuk události, hlas činnosti | `Sounds.EVENTS`, `Sounds.VOICES` | test ohlásí událost, kterou nic neukáže, nezahraje a nikdo na ni nereaguje |
| smítka při události | `Main._show_event()` | **potichu:** bez efektu |
| póza kuřátka pro novou činnost | `ChickBody._wanted_pose()` | **potichu:** kuřátko stojí |
| věc, kterou má kuřátko u sebe | `Character.things` a ikona stejného jména v `assets/ui/`, v řadě i v křídle se pak ukáže sama; jiný obrázek nebo velikost v křídle do `HeldThing.LOOKS` | **potichu:** bez ikony je v řadě prázdné kolečko |
| ikona nabídky, přání nebo věci | `tools/make_icons.py`, `assets/ui/`, katalog | kontrola ohlásí chybějící ikonu nabídky a přání |
| ukládání, viz [níž](#ukládání) | `SaveData` a `write()` a `read()` levelu, co není na mapě, do `Progress` | **potichu:** postup se po načtení ztratí |

Věci a skutky se ukládají samy. Pole v `SaveData` potřebuje jen to, co se do nich nevejde, třeba počet seknutí.

### Zvíře

1. `content/animals/<jméno>/animal.tres`: vlastnosti, jméno pro jmenovku (`name`) a reakce „událost → záměr, důležitost, ikona“.
2. Obrázek nebo model v `assets/animals/` a záznam v katalogu. Jméno a druh patří i do `texts/en.po` ([Text](#text)).
3. Tělo `world/<jméno>_body.gd`: malované dědí z `Body`, 3D z `ModelBody`, čtyřnohé z `FourLegsBody`.
   Kontrola odmítne zvíře bez těla nebo bez animace pro některou reakci z dat.
4. V levelu postavu založ, posílej jí události v `perceive()` a pusť jí mozek v `tick_animals()`.
   Bez toho potichu nikdy nezareaguje.
5. V příběhu levelu přidej tělo, jeho `refresh()` a bublinu do `bubbles()`. Zvíře, které může něco chtít, ji má z `Bubble.of()`:
   dokud má `wish`, vede k němu mimo obraz šipka ([044](specs/044-who-needs-me.md)). Bublina z `Bubble.new()` šipku nemá.
6. Hlas, kterým volá nebo odpovídá, zapiš i do `Sounds.CALLS`, jinak zní uprostřed a z dálky stejně silně.

### Druh broučka

1. Jméno druhu přidej do `Beetle.KINDS` a do každého slovníku `BEETLE_…` v `core/tuning.gd` jeho číslo (sytost, rychlost, váha, kdy utíká, jak kličkuje, uskakuje a kdy zaleze).
2. Díly těla popiš v `tools/small_animals/beetles.py` a model vyrob přes `tools/build_small_animals.sh beetle_<druh>`.
3. Soubory `assets/animals/beetle_<druh>_model` (`.glb`, `.png`, `_blink.png`) zapiš do katalogu a do `Ahead.FILES`.

Víc nic: chování, tělo i ikona jsou pro všechny druhy společné. Kde brouček být nesmí, říká `Level._allows_beetles()`.
V testech žádný není (`Game.beetles_on_map` nastaví `GameFixture`), kdo ho zkouší, ten si ho zapne.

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
| jak daleko a vysoko nese mávnutí | `Tuning.FLAP_DISTANCE`, `Leap.FLAP_HIGH` |

### Text

Hra se hraje bez čtení, text přidej, jen když to bez něj nejde. Ve hře musí být česky i anglicky ([047](specs/047-two-languages.md)).

1. V kódu ho napiš česky a přelož až tam, kde se kreslí: `Lettering.write(self, tr("Hrát dál"), …)`. Konstanta zůstává česky
   a `tr()` patří k jejímu použití, `tr(TITLE)`. Data v `content/` jsou česky taky.
2. Do `texts/en.po` přidej k textům stejné obrazovky dvojici `msgid` (přesně text z kódu) a `msgstr` (anglicky, krátce a pro dítě).
   Český soubor není, čeština je v kódu.
3. Novou obrazovku s textem přidej do `tools/show_texts.gd`, ať ji zkouška exportu ukáže.
4. Prohlédni si ji v obou jazycích: `godot --language en --path . res://world/main.tscn -- --map=meadow`. Šířku změří `Lettering.width()`.

- Text s číslem: `Lettering.write(…, tr("Den %d") % day, …)`. `Lettering.write_as_is()` je jen pro jméno, které napsal hráč, `tr()` k němu nepatří.
- Nápisy kreslí jen `Lettering`. `Label` a tlačítka Godotu kontrola nepustí, obešly by hlídání a mohly by přeložit i jméno od hráče.
- Hlášení pro vývojáře (`push_error()`, `print()`) se nepřekládají.

Zapomenutý překlad zastaví `./verify.sh` na dvou místech:

| Kdo | Co najde |
|---|---|
| `tools/check_project.py` | text v kódu nebo v datech, který v `en.po` chybí, překlad, který je prázdný, český nebo ho nikdo nepoužívá, a nápis mimo `Lettering` |
| `tools/show_texts.gd` nad vyexportovanou hrou | nepřeložený text, který se v angličtině opravdu nakreslil (hlásí ho `Texts.check()`), i zapomenuté `tr()`, a text z `en.po`, který se neukázal nikde |

Text pozná `check_project.py` podle háčku nebo čárky, velkého písmene na začátku nebo dvou slov. Jediné malé slovo bez háčků
(„konec“) vypadá jako jméno proměnné a najde ho až zkouška exportu.

### Čísla na ladění

Kolikrát co udělat a po kolika dnech, energie, den a noc, mávnutí, jídlo, broučci, mámino pírko, druhé kuřátko v roští, medvěd a kláda mají čísla pohromadě v `core/tuning.gd`, pro obě náročnosti stejná.
Co se v těžší hře liší, je v datech náročnosti (níž). Číslo, které se bude ladit podle dětí, patří do jednoho z těch dvou míst, ne ke kódu.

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

- Ukládá se po líhnutí, při každém příchodu do levelu přechodem, po spánku v domečku, v hnízdě, v úkrytu nebo v roští, po ztrátě všech srdíček,
  po závěru a po milníku příběhu. Milníky jsou události v `Level.milestones`, nový tam stačí připsat (H343, H382, H385, H386).
  Kameny, duhové žížalky pod nimi a bílé pírko v nich jsou na každé mapě, level přidává svoje přes `append_array()`.
  Předání píšťalky ukládá `Game` na každé mapě. Místo ani denní doba se neukládají, po načtení je ráno a kuřátko stojí
  na `Level.start_place()`: u vchodu, v levelu 2 po nalezení hnízda v něm.
- Hnědá půda, kmeny ani brouček se neukládají. Kolik má kuřátko bílých pírek, spočítá `Progress` při načtení ze skutků `white_feather_<mapa>`
  (`WhiteFeather.count()`), jiný skutek tak proto začínat nesmí.
- Co se stihlo mezi uloženími, zůstane jen v paměti (`Main._paused`), dokud se aplikace nezavře.
- Každé kuřátko má svůj soubor (`Main.SAVES`). Obsah popisuje `core/save_data.gd`, z hry ho sbírá a do ní vrací
  `core/progress.gd`, na disk píše `core/save_file.gd`. Kdy se ukládá, rozhoduje `Game`.
- Jména od hráče jsou v `names.json` (`core/names_file.gd`), zapisují se hned a vymazání postupu přežijí. Hra si jméno
  uloží taky.
- Vybraný jazyk je v `language.txt` (`world/language.gd`) a vymazání postupu přežije taky. Dokud si hráč nevybral, soubor není a rozhoduje zařízení.
- Zapisuje se do `.new`, přečte se to zpátky a teprve celé to naráz nahradí starší soubor. Ta předchozí hra zůstává jako `.old`
  a použije se, když poslední nejde přečíst.
- Hru, kterou nejde přečíst (poškozenou nebo z novější verze), první další uložení nepřepíše. Odloží ji vedle jako `.bak`,
  další jako `.bak2`, `.bak3`… Tyhle zálohy hra sama nenačítá ani nemaže.
- Hru, kterou hráč na úvodní obrazovce smazal, odloží jako `.erased` a nechává jen tu poslední (H372). Vrátit ji jde při vypnuté hře:
  přejmenovat `save.json.erased` na `save.json`, u Maji `save_rainbow.json.erased` na `save_rainbow.json`.
- Spuštění na zkoušku (`Main.TRIALS`: `--map`, `--at`, `--finale`, `--difficulty`, `--new-game`, `--smoke-test`) na disk nesahá vůbec.
  Kdo hru při práci spouští bez nich, ať jí dá vlastní `XDG_DATA_HOME`.
- Soubor má číslo verze. Když by nová hra starší soubor nepřečetla správně, zvyš `SaveData.VERSION`. Starší hru i její `.old` pak
  `SaveFile.read()` beze slova smaže a hráč začne od začátku. Do 1.0.0 se nic nepřevádí a na staré hry nejsou testy (H781).
  Nové pole, které může začít výchozí hodnotou, verzi zvedat nemusí.
- Co je hotové (první voda, odvalený kámen s dřívkem, volná myška), má v uložené hře vlastní pole nebo skutek a na počtu nezávisí (T127).
  Počet z `core/tuning.gd` jde proto změnit bez zvednutí verze: hotové zůstane hotové a rozdělanému aspoň jedno chybí (`SaveData._so_far()`).
  U vody se k tomu ukládá den, kdy se korýtko naplnilo, a den, kdy bude zase prázdné.
- Rozehranou hru z kteréhokoli místa příběhu dá testům `tests/story_saves.gd`. Kdo do příběhu přidá skutek, doplní ho i tam.
- Testy píšou do vlastní složky (`Main.folder`), po sobě uklízejí přes `GameFixture.forget_everything()`.

## Katalog

Každý soubor v `assets/` má v `catalog.json` popis, původ, nástroj, licenci, datum a rozměry.
Bez povolené licence kontrola neprojde.

## Kontroly

Jeden příkaz `./verify.sh`, spouští se ručně:

1. styl a formát kódu
2. import projektu bez chyb a varování, typy jsou povinné
3. hranice mezi složkami, katalog, licence, ikony, těla postav, překlady a nastavení vydání (`tools/check_project.py`)
4. všechny testy z `tests/` bez okna, včetně průchodu hrou; neproběhlý nebo přeskočený test je chyba
5. export pro Linux, zkušební spuštění **vyexportované** hry v angličtině s hledáním chyb v jejím výpisu, kontrola překladu všech textů
   (`tools/show_texts.gd`) a balíček s licencemi

Testy běží s `--language cs` a `GameFixture` nastaví jazyk zařízení taky, na jazyku počítače proto nezáleží. Jiný jazyk si test zapne
přes `GameFixture.speak("en")`.

Testy používají gdUnit4 (MIT) z `addons/`, do vydané hry se nepřibaluje.

Sady běží v šesti Godotech zároveň (`GROUPS_AT_ONCE`). Rozdělí se podle délky v `SECONDS_OF`, novou sadu delší než 4 vteřiny tam připiš.
Sadu, která trvá přes 20 vteřin, rozděl do víc souborů a společnou přípravu dej do `<jméno>_suite.gd`.
Na pořadí sad nesmí záležet. `Texture2D.get_image()` vrací v testech obrázek, který si textura drží, ne kopii: kdo do něj kreslí
nebo ho zmenšuje, vezme si `duplicate()`, jinak ho pokazí dalším sadám.

Příkaz se ukončí, až když 4 minuty nic nevypíše. Na hodně vytíženém počítači i zdravé testy mlčí přes 2 minuty, tam dej
`SUITES_LIMIT=900`.

**Celou hru** (docs/specs/040-safety-net.md) hlídají dva druhy sad, každá sada trvá asi 15 až 22 vteřin:

| Sada | Co dělá |
|---|---|
| `playthrough_test.gd` | projde příběh od vajíčka do konce za obě kuřátka a obě náročnosti, jednou i hladový a bez spaní |
| `recording_test.gd` | porovná každý krok hry se záznamem v `tests/records/` |

- Hraje je `tests/story_bot.gd` (co v příběhu dělat) nad `tests/bot_player.gd` (chůze a tlačítka). Stav hry jen čte. Kdo přidá do příběhu
  nový krok, naučí ho i jeho.
- Stejnou náhodu dává `tests/same_dice.gd`. Najde každý `RandomNumberGenerator`, na který se dá dojít z `Game`, ať je v kterékoli třídě.
  Kdo by si ho schoval jinam, tomu záznam nevyjde dvakrát stejně.
- **Změnilo se chování schválně?** `tools/record.sh` řekne první rozdíl, `tools/record.sh --save` vyrobí záznamy znovu
  a `git diff tests/records` ukáže, co všechno se změnilo.
- Co v záznamu vidět není, má malý test v `small_moments_test.gd` nebo `wolf_moments_test.gd`, třeba pořadí v kroku hry nebo kdy pavouk vzdá honičku.
- Obraz tyhle sady nevidí, jdou jen přes `core/`. Scénu zkouší `play_test.gd` a sady s `view` v názvu.
- Skutečnou scénu od začátku do konce hrají `spec_042_play_test.gd` (jen mezerníkem a šipkami) a `spec_042_play_touch_test.gd` (jen prstem na 20 : 9).
  `tests/scene_bot.gd` hraje stejný příběh jako `StoryBot`, jen klávesami a dotyky, a mačká jen to, co je na tlačítku nakreslené.

**Přehrání před vydáním** ([084](specs/084-replay.md)) není součástí `./verify.sh`, pouští ho `tools/replay.sh`. Výsledky dává do `build/replay/`.

| Soubor | Co dělá |
|---|---|
| `tests/replay_walk.gd` | `SceneBot` projde příběh a vyfotí mapy a události ze `STORY` v `playthrough_test.gd`, nová událost se tam přidá jednou pro oba |
| `tests/replay_mischief.gd` | pustí `tests/mischief_bot.gd`, `StoryBot`, který mezi kroky příběhu zlobí a hlídá pravidla |
| `tests/replay_places.gd` | vyfotí místa ze seznamu `PLACES`, v každé verzi stejně |
| `tools/replay_sheets.py` | složí snímky na listy a porovná dvě verze |

Snímky dvou pokusů vyjdou na bod stejně, protože čas posouvá bot a Godot běží s `--fixed-fps`. Kdo přidá do kreslení skutečný čas
nebo náhodu bez pevného semínka, uvidí rozdíl všude.

## Vydání

Vydává GitHub podle `.github/workflows/release.yml`, když v repu přibude značka (T22):

1. Zvedni verzi v `project.godot`, `CREDITS.md` (i značku), `README.md` (pro kterou verzi popis platí, to kontrola nehlídá) a `export_presets.cfg` (`version/name`, a o jedničku `version/code`).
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
  Mávnutí za letu ([064](specs/064-wing-flap.md)) je `Leap.flap()`, pírka se kuřátku přidají v `chick.leap.feathers`.
- **Mámino pírko** ([079](specs/079-family-feather.md)) dává kuřátku `core/family_feather.gd` a ví i to, jak silně cítí rodinu (`pull()`). Vedle kuřátka ho ukazuje
  `world/family_feather_view.gd`, kývání a záři ikony vlevo bere z něj `ui/thing_column.gd`.
- **Bílé pírko** ([071](specs/071-one-white-feather.md)) je zatím jen v levelu 2: kde na mapě leží, ví `MapData.white_feather`, sebere ho `core/white_feather.gd` a zapíše jako skutek.
  Obraz je `world/white_feather_view.gd`, přidává ho každému levelu `Story`, otáčí se a leskne
  v `white_feather.gdshader`. Řádka nahoře je `ui/feather_row.gd`, kreslí ji `Hud`. Dokud kuřátko poprvé nemávne, napovídá tlačítko
  (`Controls.hints_flap`), po posledním mávnutí zešedne (`is_flap_spent`).
- **Tempo:** každá postava má vlastní rychlost času (`Character.tempo`). Zrychlí se pohyb, činnosti i animace,
  ale den, úkoly a ostatní postavy běží dál stejně. Na tom budou stát lektvary.
- **Zapamatovaný stisk:** co hráč zmáčkne, když kuřátko ještě něco dodělává, `Game` provede hned potom (H271, pamatuje si to `core/chick_actions.gd`). Zahodí to, když kuřátko
  přijde o srdíčko, ocitne se jinde, začne přivítání nebo je vzhůru někdo nebezpečný (`Level.is_alarmed`).
- **Energie a hlad:** kolik co stojí a od kdy je hlad, je v `core/tuning.gd` ([060](specs/060-energy-and-hunger.md)), hlad hlídá `core/hunger.gd`. Jeho ikona přebije ostatní, přednost má jen spánek. Při chytání ryby nad kuřátkem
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
- **Hrabání v trávě** ([068](specs/068-dig-in-grass.md)): hnědá místa mapy drží `core/dug_ground.gd` (`Level.dug`), jedno `core/dug_spot.gd`.
  Kde se dá hrabat, počítá `DugGround.room()` z trávy, překážek a postelí, do mapy se nic nezapisuje. Kdy se to nabízí, rozhoduje
  `ChickActions.may_dig_grass()`, ven to dává `Game.nearby`. Hrábnutí vyšle událost `grass_dug`, žížalka `worm_found` nebo `rainbow_worm_found`.
  Náhodu si testy nastaví v `level.dug.luck`, místo v trávě na každé mapě a hnědou půdu s jistou žížalkou dá `FoodFixture`.
  Obraz: `world/dug_view.gd` počítá, jak je které místo otevřené a rozryté (`holes`), a vytahuje žížalku. Půdu kreslí `ground.gdshader`, rostliny
  na ní zmenší `plants.gdshader`, oběma ji předá `Meadow.holes`. Délka pole v shaderech je `DugView.MOST` a poloměr `Tuning.DUG_RADIUS`, mění se spolu.
- **Jídlo v kmenech:** místa jsou v `MapData.food_logs`, stav jednoho v `core/food_spot.gd`, všech na mapě v `core/food_logs.gd` (`Level.food`).
  Tiká je `Game` na všech mapách, kde už kuřátko bylo, protože dorůstají i bez něj. Náhodu si testy nastaví v `level.food.luck`.
  Místo se musí shodovat se středem překážky druhu `log` nebo `stump`; žížalku v něm kreslí `world/log_view.gd`
  ([073](specs/073-hollow-log-and-stump.md)). Její spodek zakrývá okraj díry (`log_rim`, `slit_lip`), který má přes `front_rim.gdshader` hloubku blíž ke kameře.
  Na jedné mapě může být jen jeden kmen druhu `log`, `Meadow` z jeho překážek skládá jeden obrázek.
- **Kameny s duhovou žížalkou:** `core/worm_rocks.gd` počítá strčení, vybere, kam se kámen skutálí (`RockData.rolls_to` z mapy),
  a jednou rozhodne, jestli pod ním žížalka je. Pravděpodobnost určuje náročnost, výsledek ve skutcích. Obraz je `world/rock_view.gd`.
  Kolik strčení kámen chce, říká `WormRocks.needed()` podle poloměru a čísel v `core/tuning.gd`, řadu nad hlavou dává `Level.pushes`.
  Důlek kreslí `world/hollow_view.gd`, jak moc zarostl, říká `WormRocks.hole_left()`. Rána se počítají v `grow_back()` do skutků `rock_…_growing_…`
  a `rock_…_gone`. Obrázky stojí všechny ve stejném sklonu, dvě věci se stejným `z` proto problikávají: po změně místa v mapě
  to najde `rock_planes_test.gd`. Na louce leží kameny pořád stejně (jsou v `obstacles`), jinde je vybere
  `WormRocks.copy_of()` z míst v `MapData.rocks` podle čísla hry `SaveData.rocks_seed`. Každý level má proto vlastní kopii mapy.
  Kámen se ve skutcích jmenuje podle pořadí v tom seznamu, nové místo proto přidej **na konec**. Že nic nezavře a dá se odvalit
  ze všech stran, zkouší `scattered_rocks_test.gd` a `scattered_rocks_push_test.gd`. Na nové mapě bez `rocks` žádné kameny nejsou.
- **Travnatý domeček:** kam si kdo lehne, říká `Level.beds`, `core/night.gd` tam kuřátko pošle skokem. Obraz jsou dva obrázky,
  jeden za kuřátkem a jeden před ním (`world/nest_view.gd`). Oba musí stát na stejném místě, jinak se ze strany rozejdou.
  Vnitřek proto staví `Picture.stand_inside()`: na obrazovce lícuje s předním dílem, ale hloubku má jako zem (`inside.gdshader`, T28).
  Stejně je udělaný vlčí pelíšek a dutina máminého stromu.
  Stěny jsou kruhy `WebLevel.NEST_WALLS` podle obrázku ([070](specs/070-grass-house-and-morning.md)). Vepředu kolem nich vede cesta myšky:
  kdo je zvětší, ať pustí `mouse_guide_test.gd`, mezi stěnou a trávou musí myška obejít stojící kuřátko.
- **Myška a pavouk:** ke hnízdu vede `core/mouse_guide.gd`, kuřátka cestou obchází přes `core/sidestep.gd`.
  Když je hnízdo odhrnuté, žije podle `core/mouse_life.gd` (místa jsou v mapě, trasa `mouse`, na prvním spí). Žaludy, které sbírá,
  má `core/mouse_acorns.gd` a kreslí je `world/fallen_acorns.gd`. Kde pod dubem kvůli nim nic neroste, ví `MouseAcorns.is_among()`. Na rozdíl od oříšků na louce o nich logika ví. Pavučinu opravuje `core/spider_repair.gd`.
  Pavouka v pelíšku, který polehává, ustupuje, nebo kouše a honí, řídí `core/spider_den.gd`.
  Listí v dutém kmeni je `core/leaf_pile.gd`.
- **Lekníny a písničku** řídí `core/frog_song.gd` podle `pads` a `songs` z mapy,
  po písničce zůstane jen jedna řada. Mapa má dvě (`crossing` a `straight_crossing`), která platí, řekne podle náročnosti
  `FrogSong.crossing`, z mapy ji nikdy nečti. Kdo během písničky spadne, toho proud donese na nejbližší
  hotový (`nearest_solid()`). Kde lekníny odpouštějí (`DifficultyData.are_pads_forgiving`, [048](specs/048-easier-pads.md)), vyhoupne se
  zpátky na ten, ze kterého skočil (`ChickWalk._bounce_back()`), a po kraji leknínu se sveze. Skok u leknínů míří na střed
  nejbližšího ve směru pohledu, let z rozběhu má přednost jen tehdy, když by kuřátko doletělo na sucho.
  Na první leknín sloky jde v lehčí hře i dojít. Rozezpívanou nápovědu žába vždy dozpívá, utne ji jen spánek a přechod na jinou mapu.
- **Vlk v pasti** je `core/trapped_wolf.gd`, ukazuje ho `world/trapped_wolf_view.gd`. Po otevření pasti ho nahradí
  volný vlk `core/free_wolf.gd` (obraz `world/free_wolf_view.gd`): dá kuřátku píšťalku a na zapískání přiběhne na kterékoli mapě.
  Co zrovna dělá, rozhoduje `free_wolf.gd`. Každá jeho role má svůj soubor: jak chodí za kuřátkem a z cesty `core/wolf_walk.gd`,
  pelíšek na louce `core/wolf_bed.gd`, držení medvěda `core/bear_hold.gd`, čekání a pomoc u klády `core/log_haul.gd`. Nová role přijde vedle nich
  a ve `FreeWolf` dostane jen svou fázi.
- **Medvěd** je `core/bear.gd`, jeho čísla jsou v `content/animals/bear/animal.tres` (`core/bear_data.gd`), čas na zastavení a rychlost
  honičky určuje náročnost.
  Kdo mu stojí v cestě, říká `Level.avoids`, komu se vyhýbá druhé kuřátko a vlk, `Level.dangers`.
- **Brouček** je `core/beetle.gd`: kde vyleze, jak utíká a kdy ho kuřátko chytí ([067](specs/067-beetle.md)). Patří hře a chodí
  s kuřátkem po mapách. Průběh jedné honičky, tedy uskočení, únavu a kdy smí zalézt, drží `core/beetle_chase.gd`
  ([072](specs/072-smarter-beetles.md)). Trsy, které se za zalezlým zavlní, jsou `world/stirred_grass.gd`. Obraz je `world/beetle_view.gd`, tělo `world/beetle_body.gd`, čísla druhů `core/tuning.gd`.
  V noci, při scénách a při honičce zmizí (`Level.allows_beetles`). [Nový druh](#druh-broučka) je jen model a čísla.
- **Vlk proti medvědovi:** přetahovanou řídí `core/bear_hold.gd`. Úl a včely, které medvěda vyženou, jsou `core/hive.gd`.
- **Kláda a máma:** kláda je `core/fallen_log.gd`, ta počítá strčení a řekne, jak dopadlo. Vlk k ní doběhne a pomáhá
  (`core/log_haul.gd`). Když povolí, přivítání (`core/reunion.gd`) odehraje zbytek krok po kroku, s vlkem i bez něj. Krok nesmí čekat na hráče ani na obraz, přeskočení by se zaseklo.
  Obraz a záběry má `world/reunion_view.gd`, tělo mámy `world/mother_body.gd`.
- **Závěr** je seznam kroků v `core/finale.gd`, ukazuje ho `world/finale_view.gd`. Začne po skutku `mother_free`, skončí ráno u domečku.
  Mámu u domečku potom řídí `core/mother_home.gd`, pírko ve schránce a konec příběhu po něm `core/letter.gd`.
- **Schování do křoví** je jen obraz (`world/hiding.gd`), v `core/` kuřátko stojí vedle. Jestli ho medvěd ztratil, rozhoduje `Bear`.
  Stejně si do něj kuřátka vlezou spát ([052](specs/052-sleep-in-the-burrow.md)), jen je tam pošle `BearLevel.sleeps_in_shelter`, do roští ve vlčím lese
  `ForestLevel.sleeps_in_shelter`. Obraz spaní v křoví mají společný ve `world/bush_bed.gd`.
- **Kde se dá spát**, říká `Level.nest`, INF znamená, že teď nikde. `Night` podle něj nabídne spánek a `Level.is_at_bed` pozná,
  že kuřátko ráno ještě neodešlo. `Level.can_sleep()` je něco jiného: kde se spí jako doma, i když kuřátko usne samo.
  Rada do postele vede jen kuřátko, které je `Game.is_sleepy`. `Level.nest` nečte, `NextStep.bed()` zná jen domeček a hnízdo v levelu 2. Do úkrytu u medvěda ani do roští ve vlčím lese proto nevede.
- **Průchod do medvědího lesa** zavírají stromy z `GateData.trees`, zmizí po skutcích `wolf_free` a `friend_free`. Kdy přesně, říká `FriendRescue.is_way_open()`, po ukázání cesty.
- **Píp** je `core/peeping.gd`: kdo smí odpovědět, říká `Level.replies`, kde se pípat nedá, `Level.allows_peep`. Mozky postav nemění.
- **Zábava stojícího kuřátka** (`world/pastime.gd`), **lucerna** (`world/lantern.gd`) a **motýl** (`world/meadow_butterfly.gd`) jsou jen obraz.
  Kdy se kuřátko smí bavit, říká `Game.is_carefree()`.
- **Chytání ryby** řídí `core/fishing.gd`, splávek a vlasec kreslí `world/fishing_view.gd`. Při něm platí klepnutí kamkoli (`Intent.is_tapped`).
- **Chytání ryb hlavou** je v `core/head_dunk.gd`, obraz ve `world/dunk_view.gd`. Kdo na mapě rybu potřebuje víc než kuřátko, tomu ji nechá `Level.finish()`, v lese `ForestLevel` vlkovi.
- **Druhé kuřátko** vězí v houští, pípání, větve a ukázání cesty řídí `core/friend_rescue.gd` ([080](specs/080-rescue.md)). Přidá se po skutku `friend_free` a pak chodí po stopě hráče (`core/friend.gd`, obraz `world/company.gd`).
  Co zrovna dělá, rozhoduje `friend.gd`. Kde smí stát a kde hráči překáží, ví `core/friend_place.gd`, stopu a cestu k hráči
  má `core/friend_trail.gd`. Ve vodě a nad ní smí zůstat, jen dokud je v ní hráč (`FriendPlace.is_player_in_water`, [051](specs/051-friend-over-water.md)).
  Když ho vede příběh, patří to do souboru příběhu (jako `core/reunion.gd`), nakonec se zavolá `Friend.resume()`.

### Obraz a zvuk

- **Svět je 3D se šikmou kamerou**, na louce stojí 3D modely i ploché obrázky čelem ke kameře (`world/picture.gd`).
- **Pořadí kreslení** rostlin a obrázků stojí na předběžném kreslení hloubky. Godot ho na telefonech sám vypíná, proto je
  v `project.godot` prázdné `driver/depth_prepass/disable_for_vendors` (T26). Chybu z telefonu napodobí na počítači hodnota
  `driver/depth_prepass/enable=false`.
  Tenké a průsvitné věci do hloubky nepíšou, kreslí se proto až po rostlinách (`Meadow.AFTER_PLANTS`), třeba pavučina.
- **Půlka pavučiny:** obrázky celé, poloviční a roztržené mají stejná vlákna a podle `WebLevel.loose_side` se všechny zrcadlí. Strana vychází z `SaveData.rocks_seed`, nic navíc se neukládá.
- **Výhled skrz pavučinu:** kde by za ní byly vidět květy, sází `MeadowPlants` nízkou trávu (`WebStory.is_seen_through()`).
- **Mapu** kreslí `world/meadow.gd` podle jejích dat, všechny čtyři: zem, věci, domeček a co se na nich mění.
  Rostliny a měkké stíny sází `world/meadow_plants.gd`, kde smí něco růst, ví `world/free_grass.gd`.
  Průchody mezi mapami jsou posekané i za okrajem, zarostlé až po posekání. Zlaté světlo při přivítání určuje `Story.sunny()` a kreslí `Daylight`.
- **Stavba po krocích:** `Meadow.build_steps()` vrátí stavbu mapy jako řadu krátkých kroků, `build()` je projde najednou.
  Všechny berou z jedné náhody, volají se proto popořadě. Nová výsadba patří až za ty dnešní, těsně před
  `_make_room_for_things()`: změní pak jen trávu kolem rozházených kamenů, jinak všechno, co se sází po ní (T67).
- **Vzhled země** (voda, odstíny trávy, stíny mraků, okraj cesty) počítá `world/ground.gdshader`, nepravidelnost bere z obrázku `ground/noise.png`.
- **Vržené stíny:** věci a stromy `Picture.cast_from()` a `Picture.casts()`, 3D postavy samy v `world/model_body.gd`, jen když stojí na zemi.
  Je to tentýž obrázek nebo model položený na zem, světla Godotu hra nepoužívá.
- **Vítr a rozhrnutá tráva** jsou ve `world/plants.gdshader`. Kde je kuřátko, říká společná hodnota `walker` (`Picture.part_grass()`).
- **Kytky a trsy navíc** (`_plant_path_hem`, `_plant_strays`, `_plant_feet` v `meadow_plants.gd`) nerostou kolem míst z `places` a věcí,
  které hráč hledá. Kolik volna které místo má, je v `FreeGrass.CLEAR_MORE`, kolem travnatého domečku v `NestView.HEM`. Druhy kytek určuje `strays` v `map.tres`.
- **Malí motýlci a pyl** jsou ve `world/wildlife.gd`, čas jim dává hlavní scéna.
- **Ostré obrázky** rostlin a věcí připravuje `tools/sharpen_pictures.py` z předloh v `tools/pictures/sharp/`.
- **Podrost** (`undergrowth` v `map.tres`): nízké trsy na holých místech, jen na pohled. Chodí se přes ně.
- **Tráva v rozích:** před předním okrajem mapy se sází tak daleko, kam kamera dohlédne (`FollowCamera.reaches()`).
- **Domeček** je obrázek s vnitřkem. Mapa říká, kde je rampa a podlaha, tam stěny neplatí. Do správné výšky
  kuřátko posune `Meadow.stand_at()`.
- **Denní dobu** dělá jedna barevná vrstva nad loukou (`world/daylight.gd`), obrázky samy barvu nemění.
  Světlejší kruh kolem kuřátka a teplý kolem lucerny počítá `world/lamp_light.gdshader`. Jak tmavá je noc na mapě, říká
  `Story.night_darkness()`, čísla jsou v `core/tuning.gd` ([066](specs/066-darkness.md)). Zívání před nocí hlídá `world/night_yawns.gd`.
  Jak dlouho trvá den, šero a noc, je v `core/tuning.gd`, části dne z toho počítá `DayClock`. Co se děje podle denní doby, píše se jako část dne (T79).
- **3D postavy** jsou kuřátka, veverka, vlk, medvěd, máma, myška, pavouk, broučci a žížalka. Model a kostru vyrábějí skripty v `tools/`, pózy a pohyby počítá tělo ve `world/`.
  Obě kuřátka mají stejné tělo a kostru, pohyby jsou proto společné. Myšku, pavouka, broučky a žížalku skládá z oblých dílů
  `tools/small_animals/plan.py` (broučky popisuje `beetles.py`, žížalku `worm.py`), předlohu nemají.
  Osm nohou pavouka ohýbá `world/spider_leg.gd`, šest nohou broučka `world/beetle_body.gd`. Malovaná je už jen žába.
  Žížalka (`world/worm_body.gd`) není `Body`: nikam nechodí a jak moc kouká nebo jak ji kuřátko tahá, jí říká ten, kdo ji postavil
  (`peek()`, `pull_out()`). Co má být v zemi, uřízne `world/worm.gdshader`, drží tak i v díře v kůře. Obyčejná a duhová se liší jen barvami.
- **Zvuky a hudbu** spouští `world/sounds.gd`. Zazní jen to, co kuřátko může slyšet. Smyčky a náladu hudby určuje příběh levelu
  (`Story.loops()`, `Story.mood()`), napínavá hraje jen při honičce s medvědem. Přivítání a závěr mají vlastní. Kameru posune `Story.glance()`.
  Co hraje dlouho a mění za hraní hlasitost, je `LoopPlayer` (`world/loop_player.gd`) a mění se jen jeho `loudness`. Nikdy ne `volume_db`,
  Godot by občas spadl (T86).
- **Kdo co chce** ukazuje `GameView._show_asking()`: bubliny řadí od nejbližší, místo u okraje a šipku počítá `ui/screen_edge.gd`,
  uhýbání ukazatelům a tlačítkům `ui/head_icon.gd`. Kdy se neukazuje nikdo, říká `GameView._may_point()`.
- **Velké soubory** čte `world/ahead.gd` ve vedlejších vláknech. Hlavní soubory louky (`Ahead.FILES`) už dokud hráč vybírá kuřátko,
  ty drží v paměti celou hru. Ostatní (`COMMON`, `OF_MAPS`) při zatmívání a po stavbě je pustí. Nový velký obrázek
  nebo model patří do `OF_MAPS` ke své mapě.
- **Úvodní obrazovka** (`world/choose.gd`) nastaví zvolené kuřátko (`Main.chosen`) a náročnost nové hry
  (`Main.difficulty`). Obě otázky, na náročnost i na začátek znovu, ukazuje `ui/choice_panel.gd`. Nadpis a motýlek jsou `ui/title.gd` a `ui/butterfly.gd`,
  políčko na jméno je `ui/name_field.gd`. Stojí na celé louce prvního levelu (`Meadow`), posunuté o `Choose.SPOT`. Jména a tlačítka se drží
  nohou kuřátka (`_feet_of()`), protože na telefonu a na tabletu je jinak velké.
- **Jmenovku zvířete** ukáže `GameView._show_name()` u každého viditelného těla (`Body`), jehož postava má v datech jméno. Že ho kuřátko poznalo, zapíše `Main`.
  Koho už kuřátko zná, je ve skutcích (`met_<zvíře>`). Volné místo hledá `ui/name_tag.gd`, písmo je v `ui/lettering.gd`.
- **Obrázky, modely a vlastní zvuky** vyrobí znovu `tools/build_assets.sh`, pořadí skriptů je v něm.
  Zvlášť se pouští jen závěr (`make_family_photo.sh`) a zvuky lesa (`make_forest_sounds.py`). Na co se zapomnělo, ohlásí `check_project.py`.
  Obrázky zadavatele připravuje `tools/prepare_pictures.py`, kmen, pařez a kopretinu `tools/make_logs.py`.
