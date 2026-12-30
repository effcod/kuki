class_name BearHold
extends RefCounted
## Přetahovaná: vlk se postaví medvědovi do cesty a chvíli ho nepustí. Nikomu se při ní nic nestane.
## Vede vlka, dokud je ve fázi holding, viz FreeWolf. Medvěd při ní stojí ve fázi held.

const PRIORITY := 10
const SPEED := 9.0
## Takhle blízko už medvěd kvůli vlkovi zastaví.
const STOPS_FROM := 5.0
## Jak daleko od sebe stojí a jak daleko od vlka má být kuřátko. Blíž by vlk před medvědem uskočil.
const APART: Array[float] = [3.4, 3.0, 2.6]
const FROM_CHICK := 1.4
const WAYS := 16
const LOOKS_EVERY := 0.3
const GROWLS_EVERY := 3.2
const HEARD_TO := 14.0
## Že vlk medvěda drží, se kuřátko dozví na celé mapě.
const KNOWN_TO := 60.0

## Jak dlouho ho ještě udrží.
var seconds_left: float = 0.0
var _wolf: Character
var _chick: Character
var _level: BearLevel
var _bear: Bear
var _walk: PathWalk
var _walkable: Walkable
var _until_look: float = 0.0
var _until_growl: float = 0.0
## Kuřátko ho zavolalo a ještě ho u sebe nevidělo.
var _is_expected: bool = false


func _init(wolf: Character, chick: Character, level: BearLevel) -> void:
	_wolf = wolf
	_chick = chick
	_level = level
	_bear = level.bear
	_walk = PathWalk.new(wolf, level.map, FreeWolf.RADIUS)
	_walkable = Walkable.new(level.map, false)


## Medvěd jde po kuřátku, nebo už stojí proti vlkovi.
func is_needed() -> bool:
	return _bear.is_hunting() or _has_bear()


## Medvěd je tak blízko, že vlk běží rovnou na něj, ne nejdřív ke kuřátku.
func is_urgent() -> bool:
	return _bear.is_hunting() and _bear.distance() <= _bear.data.gives_up_from


func start(is_expected: bool) -> void:
	_is_expected = is_expected
	seconds_left = FreeWolf.STAYS_SECONDS
	_until_look = 0.0
	_until_growl = 0.0
	_walk.stop()
	_wolf.brain.stop()


## Vrátí, jestli má vlk ještě co držet.
func tick(delta: float, events: Array[WorldEvent]) -> bool:
	if not is_needed():
		_wolf.brain.stop()
		_wolf.wish = &""
		# Medvěda vyhnaly včely, vlk má čas zůstat u kuřátka.
		if _bear.is_fleeing():
			seconds_left = FreeWolf.STAYS_SECONDS
		return false
	if _has_bear():
		seconds_left -= delta
		if seconds_left <= 0.0:
			let_go()
			return false
	else:
		_meet_bear(delta, events)
	if _walk.is_going():
		_do(&"run")
		_walk.tick(delta, SPEED)
	else:
		_wolf.look_at(_bear.character.position)
		_do(&"hold")
	if _has_bear():
		_bear.character.look_at(_wolf.position)
		_growl(delta, events)
	return true


## Pustí medvěda, ten jde zase po kuřátku.
func let_go() -> void:
	_wolf.brain.stop()
	_wolf.wish = &""
	if _has_bear():
		_bear.release()


## Kuřátko ho zavolalo, ale medvěd honičku vzdal dřív, než k němu doběhl.
func is_still_expected() -> bool:
	return _is_expected


func _has_bear() -> bool:
	return _bear.phase == &"held"


## Běží medvědovi do cesty. Jak je dost blízko, medvěd se zastaví.
func _meet_bear(delta: float, events: Array[WorldEvent]) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_walk.go(_place(), _walls(), true)
	var gap := _wolf.position.distance_to(_bear.character.position)
	if gap > STOPS_FROM or _bear.phase == &"roaring":
		return
	_bear.hold()
	_walk.go(_place(), _walls(), true)
	_wolf.wish = &"hive"
	if _is_expected:
		_is_expected = false
		events.append(WorldEvent.new(&"wolf_came", _wolf.position, KNOWN_TO))
	var hive := _level.map.places[&"hive"]
	events.append(WorldEvent.new(&"bear_held", _wolf.position, KNOWN_TO, hive))


func _growl(delta: float, events: Array[WorldEvent]) -> void:
	_until_growl -= delta
	if _until_growl <= 0.0:
		_until_growl = GROWLS_EVERY
		events.append(WorldEvent.new(&"wolf_defended", _wolf.position, HEARD_TO))


## Místo mezi medvědem a kuřátkem. Když tam není volno, tak co nejmíň stranou.
func _place() -> Vector2:
	var bear := _bear.character.position
	var way := bear.direction_to(_chick.position)
	for far in APART:
		for i in WAYS:
			var turn := ceili(i / 2.0) * (1 if i % 2 == 1 else -1)
			var place := bear + way.rotated(TAU * turn / WAYS) * far
			if place.distance_to(_chick.position) >= FROM_CHICK and _faces(place, bear):
				return place
	return _wolf.position


## Vlk se tam vejde a mezi ním a medvědem nic nestojí.
func _faces(place: Vector2, bear: Vector2) -> bool:
	if not _walkable.is_free(place, FreeWolf.RADIUS, _level.trunk.obstacles):
		return false
	for wall: ObstacleData in _level.map.obstacles + _level.trunk.obstacles:
		var nearest := Geometry2D.get_closest_point_to_segment(wall.position, place, bear)
		if nearest.distance_to(wall.position) < wall.radius:
			return false
	return true


func _walls() -> Array[ObstacleData]:
	return _level.obstacles() + _level.dangers


func _do(what: StringName) -> void:
	if _wolf.brain.current == null or _wolf.brain.current.kind != what:
		_wolf.brain.start(Intent.new(what, PRIORITY, INF))
