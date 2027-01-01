class_name FoodSpot
extends RefCounted
## Trs trávy, spadlý kmen nebo pařez, ve kterém žije žížalka, občas duhová. Čas od času vykoukne.
## Kuřátko ji vyhrabe nejvýš na třetí pokus a za chvíli je tam nová.

const RADIUS := 0.45
## Stejně velká překážka na mapě stojí, kuřátko hrabe z jejího okraje.
const LOG_RADIUS := 0.6
const REACH := 0.35
const WIGGLE_EVERY := 5.0
## Šustění je slyšet jen zblízka, trsů je na mapě víc.
const HEARD_TO := 5.0

## Náhoda od 0.0 do 1.0, podle které je nová žížalka duhová. Testy si nastaví vlastní.
static var rainbow_dice: Callable = randf

var position: Vector2
var is_log: bool
var radius: float:
	get:
		return LOG_RADIUS if is_log else RADIUS
var is_rainbow: bool
## Žížalka je snědená a nová ještě nedorostla.
var is_eaten: bool = false
## Kolikrát už kuřátko v trsu hráblo a žížalku zatím nenašlo.
var digs: int = 0
var _until_wiggle: float
var _until_grown: float = 0.0


## starts_at od 0.0 do 1.0 rozhodí první zavrtění, ať se všechny trsy nevrtí najednou.
func _init(at: Vector2, starts_at: float, is_wood: bool = false) -> void:
	position = at
	is_log = is_wood
	is_rainbow = _is_next_rainbow()
	_until_wiggle = WIGGLE_EVERY * starts_at


func is_by(at: Vector2, reach: float) -> bool:
	return not is_eaten and at.distance_to(position) <= radius + reach


func tick(delta: float) -> Array[WorldEvent]:
	if is_eaten:
		_until_grown -= delta
		if _until_grown > 0.0:
			return []
		grow()
	_until_wiggle -= delta
	if _until_wiggle > 0.0:
		return []
	_until_wiggle = WIGGLE_EVERY
	return [WorldEvent.new(&"tuft_wiggled", position, HEARD_TO)]


## Hrábnutí trs rozhrne nebo odloupne kůru. Vrátí, jestli kuřátko žížalku našlo, chance je náhoda
## od 0.0 do 1.0.
func dig(chance: float) -> bool:
	var share := Tuning.DIG_CHANCES[mini(digs, Tuning.DIG_CHANCES.size() - 1)]
	is_eaten = share > 0.0 and chance <= share
	digs += 1
	_until_grown = Tuning.FOOD_REGROWS_AFTER
	return is_eaten


## Hned potom se trs zavrtí, ať je vidět, že je v něm zase co najít. Rozhrabaný zůstane, jak je.
func grow() -> void:
	if is_eaten:
		is_eaten = false
		digs = 0
		is_rainbow = _is_next_rainbow()
		_until_wiggle = 0.0


## Rozhodne se už teď, ne až při nálezu, aby duhová vykukovala dřív, než ji kuřátko vyhrabe.
static func _is_next_rainbow() -> bool:
	var chance: float = rainbow_dice.call()
	return chance < Tuning.RAINBOW_IN_TUFT_CHANCE
