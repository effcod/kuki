class_name ChickData
extends CharacterData
## Náročnost hry podle toho, za které kuřátko se hraje. Čísla jsou v content/chicks/.
## Výchozí hodnoty jsou ty lehčí, Majiny. Druhé kuřátko, které chodí s námi, nic z toho neřídí.

## Ikona plného srdíčka.
@export var heart: StringName = &"heart_rainbow"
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
