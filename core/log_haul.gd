class_name LogHaul
extends RefCounted
## Medvěd je pryč, vlk běží ke kládě. Počká u ní, až bude kuřátko blízko, a začne přivítání,
## viz Reunion. Vede vlka, dokud je ve fázi hauling, viz FreeWolf.

## Vlk se zakousl do klády, odtud postavy vede Reunion.
const BEGINS := &"log_gripped"
## Vlk čeká u klády, kuřátko je moc daleko.
const WAITS := &"wolf_waits"
const PRIORITY := 10
const SPEED := Vector2(8.0, 11.0)
const ARRIVES_IN := 3.0
const LONGEST_RUN := 8.0
## Odsud už je ke kládě kousek, třeba od úlu.
const NEAR := 11.5
const CALLS_EVERY := 3.0
## Když kuřátko stojí, rozběhne se samo po IDLE_FOR. Když pořád někde chodí, po WAITS_FOR.
const IDLE_FOR := 4.0
const WAITS_FOR := 25.0
const KNOWN_TO := 60.0

var _wolf: Character
var _chick: Character
var _level: BearLevel
var _walk: PathWalk
var _speed: float
var _ran: float = 0.0
var _is_there: bool = false
var _waited: float = 0.0
var _idle: float = 0.0
var _until_call: float = 0.0


func _init(wolf: Character, chick: Character, level: BearLevel) -> void:
	_wolf = wolf
	_chick = chick
	_level = level
	_walk = PathWalk.new(wolf, level.map, FreeWolf.RADIUS)


func is_needed() -> bool:
	return _level.is_bear_gone() and _level.trunk.is_there()


func start() -> void:
	_wolf.brain.stop()
	_wolf.wish = &""
	_is_there = false
	_ran = 0.0
	_waited = 0.0
	_idle = 0.0
	_until_call = 0.0
	_walk.go(_place(), _level.obstacles(), true)
	_speed = clampf(_walk.left() / ARRIVES_IN, SPEED.x, SPEED.y)


func tick(delta: float, events: Array[WorldEvent]) -> void:
	if not is_needed():
		return
	if not _is_there:
		_run(delta)
		return
	_do(&"calm")
	_wolf.look_at(_chick.position)
	# Skok kuřátko dokončí a spící se nebudí.
	if _chick.leap.is_airborne() or _is_chick_asleep():
		return
	_waited += delta
	_idle = 0.0 if _chick.walking else _idle + delta
	var is_near := _chick.position.distance_to(_place()) <= NEAR
	if is_near or _idle >= IDLE_FOR or _waited >= WAITS_FOR:
		events.append(WorldEvent.new(BEGINS, _wolf.position, KNOWN_TO))
		return
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = CALLS_EVERY
		events.append(WorldEvent.new(WAITS, _wolf.position, KNOWN_TO))


func _run(delta: float) -> void:
	_ran += delta
	_do(&"run")
	_walk.tick(delta, _speed)
	if _ran >= LONGEST_RUN:
		_wolf.position = _place()
	_is_there = not _walk.is_going() or _ran >= LONGEST_RUN


func _place() -> Vector2:
	return _level.map.places[&"log"] + Reunion.GRIPS


func _is_chick_asleep() -> bool:
	return _chick.brain.current != null and _chick.brain.current.kind == &"sleep"


func _do(what: StringName) -> void:
	if _wolf.brain.current == null or _wolf.brain.current.kind != what:
		_wolf.brain.start(Intent.new(what, PRIORITY, INF))
