class_name Tuning
extends RefCounted
## Čísla, která se po hraní nejčastěji mění. Energie je od 0.0 do 1.0, šance také, vzdálenosti
## jsou v metrech. O kolik je co dražší v těžší hře, je v content/difficulties/.

# Energie a hlad

## Kolik energie ubere vteřina chůze. Plná vydrží asi 11 minut.
const WALK_ENERGY := 0.00156
## Kolik energie stojí jeden let, ať je jakkoli dlouhý.
const FLIGHT_ENERGY := 0.01
## Kolik energie stojí jeden skok.
const JUMP_ENERGY := 0.0033
## Kolik energie stojí jedno hrábnutí.
const DIG_ENERGY := 0.0067
## Kolik energie stojí strčení do kamene v lehčí hře. Těžší má push_energy v difficulties/hard/.
const PUSH_ENERGY := 0.0133
## Kolik energie stojí jedno mávnutí za letu.
const FLAP_ENERGY := 0.0
## Kolik energie dá obyčejná žížalka.
const WORM_ENERGY := 0.66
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

# Jídlo u kmenů a pod kameny

## Nejméně tolik kmenů nebo pařezů s jídlem má mít každá mapa. Místa sama jsou v content/maps/.
const FOOD_LOGS_MIN := 1
## Za kolik vteřin po snědení je u kmene nová žížalka.
const FOOD_REGROWS_AFTER := 90.0
## Šance, že žížalku u kmene najde první, druhé a třetí hrábnutí.
const DIG_CHANCES: Array[float] = [0.0, 0.5, 1.0]
## Šance, že je žížalka u kmene nebo v trávě duhová.
const RAINBOW_WORM_CHANCE := 0.1
## Šance, že se snědená duhová žížalka pod kamenem ráno zase objeví.
const RAINBOW_RETURNS_CHANCE := 0.4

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
