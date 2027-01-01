class_name SquirrelErrands
extends RefCounted
## Co má veverka na práci: napít se, dojít si pro dřívko, otevřít pařez a ukázat cestu dál.

const HEARD_TO := 9.0
const PRIORITY := 50
const DRINK_SECONDS := 3.0
const FETCH_SECONDS := 0.9
const KNOCK_SECONDS := 1.5
const SHOW_AFTER := 3.2
## Počká, až bude kuřátko nablízku, aby to hráč viděl. S pitím ale jen do poledne.
const SEEN_FROM := 8.0
const NOON := 0.45
const SIDES: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT]
## K pařezu běží zleva, zprava by musela skrz něj.
const STUMP_SIDES: Array[Vector2] = [Vector2(-0.8, 0.6), Vector2(-0.8, -0.6)]

var trip: SquirrelTrip
var is_thirsty: bool = false
var _squirrel: Character
var _map: MapData
var _water: WaterQuest
var _quest: AcornQuest
var _stick: Stick
var _stump: Stump
var _until_show: float = SHOW_AFTER


func _init(
	squirrel: Character,
	map: MapData,
	water: WaterQuest,
	quest: AcornQuest,
	stick: Stick,
	stump: Stump
) -> void:
	trip = SquirrelTrip.new(squirrel)
	_squirrel = squirrel
	_map = map
	_water = water
	_quest = quest
	_stick = stick
	_stump = stump


## Dřívko ji napadne, až když jí spadne první oříšek.
func wants_stick() -> bool:
	return _water.solved and _quest.has_dropped and not _quest.solved and not _stick.is_given


## Ráno je na stromě. Co nestihla, udělá znovu, a jednou za den ukáže cestu dál. Komu svítá
## před očima, tomu nezmizí, cestu dokončí.
func start_day(has_slept: bool = true) -> void:
	if has_slept:
		trip.go_home()
		_squirrel.carrying = &""
	is_thirsty = _water.solved
	_until_show = SHOW_AFTER
	_squirrel.wish = _wish()


func tick(delta: float, chick: Vector2, day_time: float) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	if not trip.is_away() and _squirrel.brain.current == null:
		_choose(chick, day_time)
	if trip.is_away():
		_travel(delta * _squirrel.tempo, events)
	else:
		if _water.solved:
			events.append_array(_quest.tick(delta, _squirrel.position))
		_show_way(delta, chick, events)
	_squirrel.wish = _wish()
	return events


func _wish() -> StringName:
	if not _water.solved:
		return &"thirsty"
	return &"stick" if wants_stick() else &""


func _choose(chick: Vector2, day_time: float) -> void:
	if _stick.is_given and not _quest.solved and _sees(chick, _stick.position):
		trip.start(&"fetch", _stick.position, FETCH_SECONDS, SIDES, chick, false)
	elif _quest.has_stored and not _stump.is_open and _sees(chick, _map.stump):
		trip.start(&"knock", _map.stump, KNOCK_SECONDS, STUMP_SIDES, chick, true)
	elif is_thirsty and (day_time >= NOON or _sees(chick, _map.bowl)):
		is_thirsty = false
		trip.start(&"drink", _map.bowl, DRINK_SECONDS, SIDES, chick, false)


func _travel(delta: float, events: Array[WorldEvent]) -> void:
	var kind := trip.kind
	match trip.tick(delta):
		&"arrived":
			var seconds: float = {
				&"drink": DRINK_SECONDS, &"fetch": FETCH_SECONDS, &"knock": KNOCK_SECONDS
			}[kind]
			_squirrel.brain.start(Intent.new(kind, PRIORITY, seconds))
			if kind == &"drink":
				events.append(WorldEvent.new(&"squirrel_drinks", _map.bowl, HEARD_TO))
			elif kind == &"knock":
				events.append(WorldEvent.new(&"stump_knocked", _map.stump, HEARD_TO))
		&"finished":
			if kind == &"fetch":
				_squirrel.carrying = &"stick"
			elif kind == &"knock":
				_stump.is_open = true
				events.append(WorldEvent.new(&"stump_opened", _map.stump, HEARD_TO))
		&"home":
			if kind == &"fetch":
				_squirrel.carrying = &""
				_quest.solve()
				events.append(WorldEvent.new(&"board_placed", _squirrel.position, HEARD_TO))


func _show_way(delta: float, chick: Vector2, events: Array[WorldEvent]) -> void:
	var is_ready := _stump.sickle_taken and _quest.solved and _sees(chick, _map.tree)
	if _until_show <= 0.0 or not is_ready:
		return
	_until_show -= delta
	if _until_show <= 0.0:
		events.append(WorldEvent.new(&"place_shown", _squirrel.position, HEARD_TO, _map.exit))


func _sees(chick: Vector2, place: Vector2) -> bool:
	return chick.distance_to(place) <= SEEN_FROM
