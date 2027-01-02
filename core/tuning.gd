class_name Tuning
extends RefCounted
## Čísla, která se po hraní nejčastěji mění. Energie je od 0.0 do 1.0, šance také, vzdálenosti
## jsou v metrech. O kolik je co dražší v těžší hře, je v content/difficulties/.

# Kolikrát a po kolika dnech

## Kolikrát se musí strčit do malého kamene, než se odvalí. 1 až 10.
const SMALL_ROCK_PUSHES := 1
## Kolikrát do středního. 1 až 10.
const MEDIUM_ROCK_PUSHES := 2
## Kolikrát do velkého. 1 až 10.
const BIG_ROCK_PUSHES := 3
## Kámen s menším poloměrem než tohle je malý. Na mapách jsou 0.5 až 0.9.
const SMALL_ROCK_BELOW := 0.6
## Kámen s menším poloměrem než tohle je střední, ostatní jsou velké.
const MEDIUM_ROCK_BELOW := 0.75
## Kolikrát se musí strčit do kamene, pod kterým je dřívko pro veverku. 1 až 10.
const STICK_STONE_PUSHES := 2
## Kolik zobáčků vody naplní veverce korýtko. 1 až 10.
const WATER_CUPS := 1
## Kolikáté ráno po nalití má veverka zase žízeň: nejdřív a nejpozději. 1 až 10, smí být stejná.
const THIRSTY_AFTER_DAYS := Vector2i(2, 3)
## Kolikrát se musí říznout do pavučiny s myškou. 1 až 10.
const WEB_CUTS := 2
## Kolikáté ráno zmizí prázdný důlek po odvaleném kameni. 1 až 10.
## Při 1 se snědená duhová žížalka do důlku už nevrátí, zmizí dřív, než by mohla.
const HOLE_GONE_AFTER_DAYS := 2

# Energie a hlad

## Kolik energie ubere vteřina chůze. Plná vydrží asi 11 minut.
const WALK_ENERGY := 0.00156
## Kolik energie stojí jeden let, ať je jakkoli dlouhý.
const FLIGHT_ENERGY := 0.01
## Kolik energie stojí jeden skok.
const JUMP_ENERGY := 0.0033
## Kolik energie stojí jedno hrábnutí.
const DIG_ENERGY := 0.0067
## Kolik energie stojí jedno potopení hlavy. 0 až 0.05.
const DUNK_ENERGY := 0.0067
## Kolik energie stojí strčení do kamene v lehčí hře. Těžší má push_energy v difficulties/hard/.
const PUSH_ENERGY := 0.0133
## Kolik energie stojí jedno mávnutí za letu.
const FLAP_ENERGY := 0.0
## Kolik energie dá obyčejná žížalka.
const WORM_ENERGY := 0.66
## Kolik energie dá ryba, kterou kuřátko chytí hlavou a sní. 0.1 až 1.
const FISH_ENERGY := 0.66
## Kolikrát pomaleji chodí kuřátko, kterému energie úplně došla. Dokud nějakou má, nezpomaluje.
const EMPTY_SPEED := 0.5
## Pod touhle energií se nad hlavou ukáže žížalka.
const HUNGRY_BELOW := 0.25
## Pod touhle energií žížalka nad hlavou bliká.
const HUNGER_BLINKS_BELOW := 0.1
## Pod touhle energií kuřátko v noci samo usne. Ve dne neusne nikdy.
const FALLS_ASLEEP_BELOW := 0.2

# Den a noc

## Kolik vteřin trvá světlá část dne.
const DAYLIGHT_SECONDS := 420.0
## Kolik vteřin se stmívá.
const DUSK_SECONDS := 60.0
## Kolik vteřin trvá noc.
const NIGHT_SECONDS := 120.0
## Kolik posledních vteřin noci se už rozednívá.
const DAWN_SECONDS := 20.0
## Celý den i s nocí, sečte se sám.
const DAY_SECONDS := DAYLIGHT_SECONDS + DUSK_SECONDS + NIGHT_SECONDS
## Kolik vteřin před tmou kuřátko zívne podruhé. Poprvé zívne na začátku stmívání.
const LAST_YAWN_BEFORE_NIGHT := 20.0
## Jak tmavá je noc: 0.0 jako den, 1.0 úplně černá.
const NIGHT_DARKNESS := 0.6
## Jak tmavá je noc v medvědím lese.
const BEAR_FOREST_DARKNESS := 0.45
## Jak tmavá je noc ve světlejším kruhu kolem kuřátka.
const NIGHT_CIRCLE_DARKNESS := 0.3
## Jak daleko od kuřátka světlejší kruh sahá.
const NIGHT_CIRCLE_RADIUS := 4.0

# Let, mávnutí a bílá pírka

## O kolik metrů dál kuřátko doletí za každé mávnutí.
const FLAP_DISTANCE := 2.0
## Kolikrát níž se létá v noci. Mávnutí pak výšku nepřidá, nese jen dopředu.
const NIGHT_FLIGHT_HEIGHT := 0.5
## Kolik bílých pírek je v celé hře. Každé dá jedno mávnutí.
const WHITE_FEATHERS := 1

# Jídlo u kmenů, pod kameny a ve vodě

## Nejméně tolik kmenů nebo pařezů s jídlem má mít každá mapa. Místa sama jsou v content/maps/.
const FOOD_LOGS_MIN := 1
## Za kolik vteřin po snědení je u kmene nová žížalka.
const FOOD_REGROWS_AFTER := 90.0
## Za kolik vteřin žížalka u kmene zase vykoukne, náhodně od do. 5 až 120, smí být stejná.
const FOOD_WORM_PEEKS_EVERY := Vector2(25.0, 50.0)
## Šance, že žížalku u kmene najde první, druhé a třetí hrábnutí.
const DIG_CHANCES: Array[float] = [0.0, 0.5, 1.0]
## Šance, že je žížalka u kmene nebo v trávě duhová.
const RAINBOW_WORM_CHANCE := 0.1
## Šance, že se snědená duhová žížalka pod kamenem ráno zase objeví.
const RAINBOW_RETURNS_CHANCE := 0.4
## Šance, že kuřátko chytí rybu, když na břehu potopí hlavu. 0.1 až 1.
const DUNK_FISH_CHANCE := 0.4

# Hrabání v zelené trávě

## Šance, že žížalku najde druhé a každé další hrábnutí do hnědé půdy. První ji nenajde nikdy.
const DUG_WORM_CHANCE := 0.33
## Jak velké je kulaté místo s hnědou půdou.
const DUG_RADIUS := 0.45
## Za kolik vteřin bez hrabání začne půda zarůstat.
const DUG_OVERGROWS_AFTER := 60.0
## Za kolik vteřin začne zarůstat půda, ze které kuřátko žížalku vytáhlo.
const DUG_OVERGROWS_AFTER_WORM := 5.0
## Kolik hnědých míst smí být na mapě. S dalším začne zarůstat nejstarší.
const DUG_SPOTS_MAX := 8

# Broučci: chafer je hnědý chroust, rose_chafer zelený zlatohlávek, dark tmavý, stag modrý roháček

## Kolik broučků smí být na mapě najednou.
const BEETLES_ON_MAP := 1
## Za kolik vteřin po snědení se objeví nový brouček.
const BEETLE_RETURNS_AFTER := 75.0
## Za kolik vteřin přiběhne jiný, když brouček utekl do trávy.
const BEETLE_RETURNS_AFTER_HIDING := 30.0
## Jak velký je model broučka.
const BEETLE_SCALE := 0.52
## Jak blízko musí kuřátko přijít, aby brouček začal utíkat.
const BEETLE_FLEES_WITHIN: Dictionary[StringName, float] = {
	&"chafer": 2.0,
	&"rose_chafer": 2.3,
	&"dark": 2.8,
	&"stag": 3.2,
}
## Kolik energie dá který brouček.
const BEETLE_ENERGY: Dictionary[StringName, float] = {
	&"chafer": 0.35,
	&"rose_chafer": 0.5,
	&"dark": 0.66,
	&"stag": 0.9,
}
## Jak rychle který brouček utíká. 1.0 je rychlost běžícího kuřátka.
const BEETLE_SPEED: Dictionary[StringName, float] = {
	&"chafer": 0.7,
	&"rose_chafer": 0.85,
	&"dark": 0.95,
	&"stag": 1.0,
}
## Jak ostře kličkuje. 0 běží rovně pryč, 1.57 běhá jen do stran.
const BEETLE_DODGES: Dictionary[StringName, float] = {
	&"chafer": 0.65,
	&"rose_chafer": 0.7,
	&"dark": 0.75,
	&"stag": 0.8,
}
## Jak často stihne uskočit stranou, když je kuřátko těsně za ním. 0 nikdy, 1 pokaždé.
const BEETLE_JUMPS: Dictionary[StringName, float] = {
	&"chafer": 0.0,
	&"rose_chafer": 1.0,
	&"dark": 1.0,
	&"stag": 1.0,
}
## O kolik méně často to stihne po každém dalším uskočení.
const BEETLE_JUMPS_LESS: Dictionary[StringName, float] = {
	&"chafer": 0.0,
	&"rose_chafer": 0.1,
	&"dark": 0.011,
	&"stag": 0.0,
}
## Na kolik vteřin potom vyrazí rychleji než kuřátko. 0 znamená nikdy.
const BEETLE_SPRINTS_FOR: Dictionary[StringName, float] = {
	&"chafer": 0.0,
	&"rose_chafer": 0.0,
	&"dark": 0.0,
	&"stag": 1.3,
}
const BEETLE_SPRINT_SPEED := 1.6
## Jak dlouho je potom unavený (od do) a jak rychle běží. To je chvíle na chycení.
const BEETLE_TIRED_FOR := Vector2(0.1, 0.5)
## O kolik vteřin déle je unavený po každém dalším vyražení.
const BEETLE_TIRES_BY := 0.17
const BEETLE_TIRED_SPEED := 0.6
## Po kolika vteřinách honičky zaleze do trávy. 0 znamená nikdy, toho jde dohonit vždycky.
const BEETLE_HIDES_AFTER: Dictionary[StringName, float] = {
	&"chafer": 0.0,
	&"rose_chafer": 0.0,
	&"dark": 18.0,
	&"stag": 20.0,
}
## Jak často se který brouček objeví. Větší číslo znamená častěji proti ostatním.
const BEETLE_WEIGHTS: Dictionary[StringName, int] = {
	&"chafer": 4,
	&"rose_chafer": 3,
	&"dark": 2,
	&"stag": 1,
}

# Přechody a myška

## Jak široký je konec cesty, kterým se přechází na další mapu: kolik metrů nahoru od středu cesty.
## 0.8 až 1.5, nakreslená cesta sahá 1.0 nahoru.
const GATE_UP := 1.2
## Kolik metrů dolů od středu cesty. 0.8 až 2.6, nakreslená cesta sahá 2.2 dolů.
const GATE_DOWN := 2.4
## Kolik vteřin myška cestou ke hnízdu čeká na kuřátko, které s ní nejde. Pak doběhne sama.
## 0 až 60, 0 znamená, že nečeká nikdy.
const MOUSE_WAITS := 6.0

# Rodina a medvěd

## Po kolikátém seknutí do trávy na konci louky se najde mámino pírko. 1 až 3, třetí trávu otevírá.
const FAMILY_FEATHER_AT_CUT := 2
## Z jaké dálky se pírko začne chvět a svítit, když je poblíž někdo z rodiny. 5 až 20.
const FAMILY_FEATHER_FROM := 12.0
## Kolik větví drží druhé kuřátko v roští. 1 až 6.
const FRIEND_BRANCHES := 3
## Po kolika vteřinách druhé kuřátko v roští znovu pípne, když je past otevřená. 3 až 20.
const FRIEND_PEEPS_EVERY := 6.0
## Odkud je jeho pípání slyšet. 5 až 30.
const FRIEND_PEEPS_HEARD_TO := 14.0
## Odkud už je slyšet hlasitěji, aby hráč poznal, že je blízko. Méně než číslo nad tím.
const FRIEND_PEEPS_LOUDER_FROM := 5.0
## Kolik vteřin má hlavní kuřátko po prvním pípnutí nad hlavou otazník. 1 až 5.
const FRIEND_PUZZLES_FOR := 2.5
## Kolik vteřin vlk s píšťalkou nejvýš čeká, až se kuřátka přivítají. 3 až 15.
const WOLF_WAITS_FOR_CHICKS := 8.0
## Kolik vteřin se kamera dívá na smrky, které se rozestupují k medvědovi. 1 až 4.
const BEAR_WAY_SHOWN_FOR := 2.6
## Z jaké dálky vzbudí spícího medvěda hvizd. 0 až 60, 60 je celá mapa.
## K přední straně a pravému konci klády je od medvěda 12.2 až 15.5 a k úlu 14.2, odtud spí dál.
## Levý konec klády je jen 11.4 daleko, tam ho hvizd vzbudí.
const BEAR_HEARS_WHISTLE_FROM := 12.0
## Z jaké dálky spící medvěd po pípnutí otevře oko. 0 až 15, 0 znamená nikdy.
const BEAR_HEARS_PEEP_FROM := 7.0
## Kolik výskoků shodí úl. 1 až 10.
const HIVE_JUMPS := 3
## Kolikrát musí kuřátka sama strčit do klády, než povolí. 1 až 10.
const LOG_PUSHES := 6
## Kolikrát, když jim pomáhá vlk. 1 až 10, nejvýš tolik co bez něj.
const LOG_PUSHES_WITH_WOLF := 1
## Při kolikátém strčení kláda zavrže a medvěd se zavrtí. Méně než číslo pod tím, 0 znamená nikdy.
const LOG_CREAKS_AT := 2
## Od kolikátého strčení kláda praská a budí medvěda. S vlkem praskne hned. 1 až 10.
const LOG_CRACKS_FROM := 3
## Za kolik vteřin les zezlátne, když vyběhne máma. 0.3 až 1.
const GOLDEN_LIGHT_RISES := 0.8
## Kolik vteřin zlaté světlo drží. 1 až 10.
const GOLDEN_LIGHT_HOLDS := 4.0
## Kolik vteřin potom odeznívá. 1 až 10.
const GOLDEN_LIGHT_FADES := 3.0

# Přeskočení přivítání a závěru

## Kolik vteřin od začátku přivítání a od začátku závěru po něm tlačítko přeskočení ještě
## nereaguje. 0.5 až 3. S nulou by rychlý dvojstisk přeskočil obojí.
const SKIPS_AFTER := 1.0
