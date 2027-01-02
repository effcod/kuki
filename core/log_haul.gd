class_name LogHaul
extends RefCounted
## Vlk u klády. Když je medvěd pryč, doběhne k ní a čeká, jak dlouho bude potřeba. Sám nezačne,
## zabere, až se do klády opře kuřátko, a to i tehdy, když je medvěd ještě v lese.
## Vede vlka, dokud je ve fázi hauling, viz FreeWolf.

## Vlk čeká u klády, kuřátko je jinde.
const WAITS := &"wolf_waits"
const PRIORITY := 10
const SPEED := Vector2(8.0, 11.0)
const ARRIVES_IN := 3.0
const LONGEST_RUN := 8.0
## Když kuřátko strká, musí to stihnout, než se kláda hne. Odkud to ještě jde.
const HURRIES_IN := 0.6
const FASTEST := 18.0
const HELPS_FROM := 11.0
## Za jak dlouho na kuřátko zavolá znovu. Pokaždé počká dvakrát déle, aby neštěkal pořád.
const CALLS_EVERY := 3.0
const LONGEST_SILENCE := 30.0
const KNOWN_TO := 60.0

var _wolf: Character
var _chick: Character
var _level: BearLevel
var _walk: PathWalk
var _speed: float
var _ran: float = 0.0
var _is_there: bool = false
var _until_call: float = 0.0
var _silence: float = CALLS_EVERY


func _init(wolf: Character, chick: Character, level: BearLevel) -> void:
	_wolf = wolf
	_chick = chick
	_level = level
	_walk = PathWalk.new(wolf, level.map, FreeWolf.RADIUS)


## Má vlk co dělat u klády?
func is_needed() -> bool:
	return _is_asked() or (_level.is_bear_gone() and _level.trunk.is_there())


## Kdyby se teď kuřátko opřelo do klády, stihne vlk zabrat s ním?
func is_close() -> bool:
	return _wolf.position.distance_to(_place()) <= HELPS_FROM


func start() -> void:
	_wolf.brain.stop()
	_wolf.wish = &""
	_is_there = false
	_ran = 0.0
	_until_call = 0.0
	_silence = CALLS_EVERY
	_walk.go(_place(), _level.obstacles(), true)
	_speed = clampf(_walk.left() / ARRIVES_IN, SPEED.x, SPEED.y)


func tick(delta: float, events: Array[WorldEvent]) -> void:
	if not is_needed():
		# Medvěda jde zase držet. Při přivítání ho už vede Reunion.
		if not _level.is_leading:
			_wolf.brain.stop()
		return
	if not _is_there:
		_run(delta)
		return
	if _is_asked():
		_wolf.position = _place()
		_wolf.look_at(_level.trunk.center())
		_do(&"pull")
		return
	_do(&"calm")
	_wolf.look_at(_chick.position)
	_until_call -= delta
	if _until_call <= 0.0:
		_until_call = _silence
		_silence = minf(_silence * 2.0, LONGEST_SILENCE)
		events.append(WorldEvent.new(WAITS, _wolf.position, KNOWN_TO))


func _run(delta: float) -> void:
	_ran += delta
	_do(&"run")
	if _is_asked():
		_speed = clampf(_walk.left() / HURRIES_IN, _speed, FASTEST)
	_walk.tick(delta, _speed)
	if _ran >= LONGEST_RUN:
		_wolf.position = _place()
	_is_there = not _walk.is_going() or _ran >= LONGEST_RUN


func _is_asked() -> bool:
	return _level.trunk.is_wolf_asked


func _place() -> Vector2:
	return _level.trunk.center() + Reunion.GRIPS


func _do(what: StringName) -> void:
	if _wolf.brain.current == null or _wolf.brain.current.kind != what:
		_wolf.brain.start(Intent.new(what, PRIORITY, INF))
