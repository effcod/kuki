class_name FoodSpot
extends RefCounted
## Spadlý kmen nebo pařez, ve kterém žije žížalka, občas duhová. Čas od času vykoukne.
## Kuřátko ji vyhrabe nejvýš na třetí pokus a za chvíli je tam nová.

## Stejně velká překážka na mapě stojí, kuřátko hrabe z jejího okraje.
const RADIUS := 0.6
const REACH := 0.35
## Poprvé po otevření mapy vykoukne nejpozději za tolik vteřin, ať se ví, že tu něco je.
const FIRST_WIGGLE_BY := 5.0
## Šustění je slyšet jen zblízka.
const HEARD_TO := 5.0

## Náhoda od 0.0 do 1.0, podle které je nová žížalka duhová. Testy si nastaví vlastní.
static var rainbow_dice: Callable = randf

var position: Vector2
var is_rainbow: bool
## Žížalka je snědená a nová ještě nedorostla.
var is_eaten: bool = false
## Kolikrát už tu kuřátko hráblo a žížalku zatím nenašlo.
var digs: int = 0
## Vlastní náhoda podle místa: každý kmen má jinou a ostatní náhodu ve hře neposouvá.
var _dice := RandomNumberGenerator.new()
var _until_wiggle: float
var _until_grown: float = 0.0


## starts_at od 0.0 do 1.0 říká, jak brzy žížalka poprvé vykoukne.
func _init(at: Vector2, starts_at: float) -> void:
	position = at
	is_rainbow = is_next_rainbow()
	_dice.seed = hash(at)
	_until_wiggle = FIRST_WIGGLE_BY * starts_at


func is_by(at: Vector2, reach: float) -> bool:
	return not is_eaten and at.distance_to(position) <= RADIUS + reach


func tick(delta: float) -> Array[WorldEvent]:
	if is_eaten:
		_until_grown -= delta
		if _until_grown > 0.0:
			return []
		grow()
	_until_wiggle -= delta
	if _until_wiggle > 0.0:
		return []
	var every := Tuning.FOOD_WORM_PEEKS_EVERY
	_until_wiggle = _dice.randf_range(every.x, every.y)
	return [WorldEvent.new(&"bark_rustled", position, HEARD_TO)]


## Hrábnutí odloupne kůru. Vrátí, jestli kuřátko žížalku našlo, chance je náhoda
## od 0.0 do 1.0.
func dig(chance: float) -> bool:
	var share := Tuning.DIG_CHANCES[mini(digs, Tuning.DIG_CHANCES.size() - 1)]
	is_eaten = share > 0.0 and chance <= share
	digs += 1
	_until_grown = Tuning.FOOD_REGROWS_AFTER
	return is_eaten


## Hned potom žížalka vykoukne, ať je vidět, že je tu zase co najít. Oloupaná kůra zůstane, jak je.
func grow() -> void:
	if is_eaten:
		is_eaten = false
		digs = 0
		is_rainbow = is_next_rainbow()
		_until_wiggle = 0.0


## Rozhodne se už teď, ne až při nálezu, aby duhová vykukovala dřív, než ji kuřátko vyhrabe.
static func is_next_rainbow() -> bool:
	var chance: float = rainbow_dice.call()
	return chance < Tuning.RAINBOW_WORM_CHANCE
