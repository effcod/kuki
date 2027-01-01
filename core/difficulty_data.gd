class_name DifficultyData
extends Resource
## Jak těžká hra je. Vybírá se na začátku hry pro kterékoli kuřátko a uloží se s ní, viz
## Character.rules. Čísla jsou v content/difficulties/, výchozí hodnoty jsou ty lehčí.
## Druhé kuřátko, které chodí s námi, nic z toho neřídí.

const FILE := "res://content/difficulties/%s/difficulty.tres"
const EASY := &"easy"
const HARD := &"hard"
const ALL: Array[StringName] = [EASY, HARD]

@export var id: StringName = EASY
## Kolikrát víc než obvykle unaví chůze.
@export var walking_cost: float = 1.0
## Pod jakou energií se poprvé připomene hlad. Blikání a pískání mají všechna kuřátka stejně.
@export var hungry_below: float = 0.5
## Na první leknín sloky stačí dojít. Jinak se na něj musí skočit.
@export var walks_on_first_pad: bool = true
## Kolik energie stojí jedno strčení do kamene a jestli je nad hlavou vidět, kolik jich zbývá.
@export var push_energy: float = 0.04
@export var shows_pushes: bool = true
## Kolik strčení potřebuje kámen, pod kterým je duhová žížalka.
@export var rock_pushes: int = 5
## S jakou pravděpodobností pod ním ta žížalka opravdu je, u každého kamene zvlášť.
@export var rock_worm_chance: float = 0.75
## Žába úplně první leknín prozradí hned a každý další po tolika chybách v jedné sloce.
@export var is_first_pad_shown: bool = true
@export var pad_help_after: int = 2
## Leknín, který do písničky nepatří, se po špatném skoku potopí nadobro. Jinak se zase vynoří.
@export var is_wrong_pad_lost: bool = false
## Špatný skok vrátí kuřátko na leknín, ze kterého skočilo, a kus sloky, který už zazpívalo, mu
## zůstane. Na kraji leknínu se sveze k cestě dál. Jinak ho nese proud a sloka začne znovu.
@export var are_pads_forgiving: bool = true
## Po písničce zůstane rovná řada leknínů, jinak klikatá.
@export var is_crossing_straight: bool = true
## Kolikrát dál než obvykle vlk v pasti vrčí, kouše, dosáhne a odhodí. Poměr mezi tím se nemění.
@export var wolf_range: float = 1.0
## Nakrmený vlk v pasti ukazuje kromě klíče i myšku, která ho dá.
@export var wolf_shows_mouse: bool = true
## Kolik vteřin je na klepnutí u ryby: ze začátku, po dvou zmeškaných záběrech a po čtyřech.
@export var fish_windows: Array[float] = [0.9, 1.3, 1.8]
## Kolik vteřin je na zastavení, když medvěd otevře oko.
@export var bear_stop_seconds: float = 0.5
## Jak rychle medvěd běží proti kuřátku, které se neplíží. Unavené honí pomaleji.
@export var bear_run_share: float = 0.8
## Pavouk v pelíšku nejdřív varuje a potom kousne. Jinak kuřátku sám ustoupí.
@export var is_spider_strict: bool = false
## Kolik vteřin bez jediného kroku příběhu se čeká na radu, kam dál, viz Advice. Nejmíň 30, nejvýš
## tolik, aby přišla do 35 vteřin.
@export var advice_after: float = 30.0


## Neznámé jméno, třeba z poškozené uložené hry, je lehčí hra.
static func open(name: StringName) -> DifficultyData:
	return load(FILE % (name if ALL.has(name) else EASY)) as DifficultyData
