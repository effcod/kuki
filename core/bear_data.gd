class_name BearData
extends CharacterData
## Čísla, která určují, jak těžké je projít kolem medvěda. Hodnoty jsou v content/animals/bear/.
## Kolik času je na zastavení a jak rychle medvěd běží, záleží na náročnosti, viz DifficultyData.
## Vzdálenosti jsou v metrech od středu medvěda, časy ve vteřinách, dvojice je nejméně a nejvíc.

## Odkud se kuřátko plíží a jakou část rychlosti přitom má.
@export var sneak_within: float
@export var sneak_pace: float
## Jak dlouho spí, než se zavrtí, za jak dlouho pak otevře oko a kdy se zase uklidní.
@export var sleeps_for: Vector2
@export var stirs_for: float
@export var watches_for: Vector2
## Náskok kuřátka: medvěd vstane, zařve a teprve potom vyběhne.
@export var head_start: float
## Kdy honičku vzdá: jak dlouho trvá a jak je kuřátko daleko.
@export var chase_seconds: float
@export var gives_up_from: float
## Kolik může kuřátku ke křoví chybět, aby v něm bylo schované, a jak daleko sahá kraj lesa.
@export var burrow_reach: float
@export var edge_reach: float
## Odkud se napřáhne, za jak dlouho sekne, kam dosáhne a jak daleko kuřátko odletí.
@export var swipes_from: float
@export var swipes_after: float
@export var swipe_reach: float
@export var throws: float
## Jak dlouho po zásahu stojí a jak dlouho kouká po kuřátku, které se mu ztratilo.
@export var stands_for: float
@export var searches_for: float
## Jak rychle utíká před včelami.
@export var flees_speed: float
