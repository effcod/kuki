class_name Leap
extends RefCounted
## Skok a let jedné postavy. Čím víc se trénují, tím jsou delší a stačí kratší rozběh.
## Mávnutí let prodlouží (docs/specs/064-wing-flap.md), má jich tolik, kolik má bílých pírek.

const GRAVITY := 9.0
const JUMP_LOW := 0.35
const JUMP_HIGH := 1.1
const RUN_UP_LONG := 1.0
const RUN_UP_SHORT := 0.35
const FLIGHT_LOW := 0.5
const FLIGHT_HIGH := 1.5
const FLIGHT_SHORT := 0.8
const FLIGHT_LONG := 2.2
const FLIGHT_SPEED := 1.7
const TOSS_HIGH := 0.9
const HOVER_SPEED := 3.0
const JUMP_LESSON := 0.03
const FLIGHT_LESSON := 0.05
## O kolik mávnutí zvedne postavu ve dne nad to, kam by vystoupala bez něj.
const FLAP_HIGH := 0.35
## Jakou část Tuning.FLAP_DISTANCE přidá mávnutí hned po vzletu. Na konci letu přidá celou.
const EARLY_FLAP := 0.7
## Po vzletu a po mávnutí se chvíli mávnout nedá, dvojí stisk by jinak spálil dvě.
const FLAP_PAUSE := 0.2

## Trénink od 0.0 do 1.0, ukládá se.
var jump_skill: float = 0.0
var flight_skill: float = 0.0
## Kolik má bílých pírek, tedy kolik mávnutí v jednom letu. Přidávají se tady, i v testech.
var feathers: int = 0
## Výška nad zemí v metrech.
var height: float = 0.0
var flying: bool = false
## Jak dlouho už postava běží bez zastavení.
var running: float = 0.0

var _rise: float = 0.0
var _pull: float = GRAVITY
var _flaps_done: int = 0
var _since_flap: float = 0.0
## Jak dlouho měl let trvat při vzletu nebo při posledním mávnutí.
var _lasts: float = 0.0


func is_airborne() -> bool:
	return height > 0.0 or _rise > 0.0


func run_up() -> float:
	return lerpf(RUN_UP_LONG, RUN_UP_SHORT, flight_skill)


func can_fly() -> bool:
	return running >= run_up()


## Jak dlouho let při dnešním tréninku potrvá.
func flight_seconds() -> float:
	return lerpf(FLIGHT_SHORT, FLIGHT_LONG, flight_skill)


## Za jak dlouho postava dopadne.
func seconds_left() -> float:
	return (_rise + sqrt(_rise * _rise + 2.0 * _pull * height)) / _pull


## Kolik mávnutí ještě v tomhle letu zbývá. Po dopadu zase všechna.
func flaps_left() -> int:
	return maxi(0, feathers - _flaps_done)


## Z rozběhu vzlétne, jinak vyskočí. V noci letí stejně daleko, jen níž. Vrátí, jestli se odrazila.
func start(may_fly: bool = true, is_night: bool = false) -> bool:
	if is_airborne():
		return false
	flying = may_fly and can_fly()
	var top := lerpf(JUMP_LOW, JUMP_HIGH, jump_skill)
	_pull = GRAVITY
	if flying:
		top = lerpf(FLIGHT_LOW, FLIGHT_HIGH, flight_skill)
		if is_night:
			top *= Tuning.NIGHT_FLIGHT_HEIGHT
		var seconds := flight_seconds()
		_pull = 8.0 * top / (seconds * seconds)
		_lasts = seconds
		flight_skill = minf(1.0, flight_skill + FLIGHT_LESSON)
	else:
		jump_skill = minf(1.0, jump_skill + JUMP_LESSON)
	_rise = sqrt(2.0 * _pull * top)
	return true


## Mávne za letu křídly: let se prodlouží a ve dne postava i vystoupá, v noci už výš nevyletí.
## Hned po vzletu ji vynese výš, na konci letu donese dál. speed je rychlost letu v metrech za
## vteřinu. Vrátí, jestli mávla.
func flap(speed: float, is_night: bool = false) -> bool:
	if not flying or flaps_left() <= 0 or _since_flap < FLAP_PAUSE:
		return false
	var left := seconds_left()
	var gain := Tuning.FLAP_DISTANCE * lerpf(1.0, EARLY_FLAP, clampf(left / _lasts, 0.0, 1.0))
	_lasts = left + gain / speed
	var climb := _rise * _rise / (2.0 * _pull) if _rise > 0.0 else 0.0
	if not is_night:
		climb += FLAP_HIGH
	# Nový oblouk ze stejného místa, který vystoupá o climb a dopadne přesně za _lasts.
	var fall := sqrt(climb) + sqrt(height + climb)
	_pull = 2.0 * fall * fall / (_lasts * _lasts)
	_rise = sqrt(2.0 * _pull * climb)
	_flaps_done += 1
	_since_flap = 0.0
	return true


## Někdo postavu odhodil. Do tréninku skoku se to nepočítá.
func toss() -> void:
	land()
	_pull = GRAVITY
	_rise = sqrt(2.0 * GRAVITY * TOSS_HIGH)


## Drží se třepotáním ve výšce top. Kdo přestane, padá.
func hover(top: float, delta: float) -> void:
	height = move_toward(height, top, HOVER_SPEED * delta)
	flying = true
	_pull = GRAVITY
	_rise = 0.0


## Vrátí true ve chvíli, kdy postava dopadne.
func tick(delta: float) -> bool:
	if not is_airborne():
		return false
	_since_flap += delta
	height += _rise * delta - 0.5 * _pull * delta * delta
	_rise -= _pull * delta
	if height > 0.0:
		return false
	land()
	return true


func land() -> void:
	height = 0.0
	_rise = 0.0
	flying = false
	running = 0.0
	_flaps_done = 0
	_since_flap = 0.0
