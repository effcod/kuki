class_name Leap
extends RefCounted
## Skok a let jedné postavy. Čím víc se trénují, tím jsou delší a stačí kratší rozběh.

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

## Trénink od 0.0 do 1.0, ukládá se.
var jump_skill: float = 0.0
var flight_skill: float = 0.0
## Výška nad zemí v metrech.
var height: float = 0.0
var flying: bool = false
## Jak dlouho už postava běží bez zastavení.
var running: float = 0.0

var _rise: float = 0.0
var _pull: float = GRAVITY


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


## Z rozběhu vzlétne, jinak vyskočí. Vrátí, jestli se odrazila.
func start(may_fly: bool = true) -> bool:
	if is_airborne():
		return false
	flying = may_fly and can_fly()
	var top := lerpf(JUMP_LOW, JUMP_HIGH, jump_skill)
	_pull = GRAVITY
	if flying:
		top = lerpf(FLIGHT_LOW, FLIGHT_HIGH, flight_skill)
		var seconds := flight_seconds()
		_pull = 8.0 * top / (seconds * seconds)
		flight_skill = minf(1.0, flight_skill + FLIGHT_LESSON)
	else:
		jump_skill = minf(1.0, jump_skill + JUMP_LESSON)
	_rise = sqrt(2.0 * _pull * top)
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
