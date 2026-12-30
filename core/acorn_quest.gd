class_name AcornQuest
extends RefCounted
## Veverka nosí oříšky do dutiny a padají jí, dokud před dutinou není prkénko z dřívka.

const HEARD_TO := 7.0
const FIRST_DROP := 5.0
const DROP_EVERY := 11.0
const STORE_AFTER := 1.5
## Oříšky se rozkutálí do půlkruhu před stromem, každý jinam než ty předchozí.
const NEAREST_FALL := 1.5
const FARTHEST_FALL := 3.0
const FALL_SIDE := 0.2
const FALL_GAP := 0.3
## Místo pro dřívko zůstane volné.
const GIFT_GAP := 0.8
const FALL_TRIES := 12
const REMEMBERED_FALLS := 6

var solved: bool = false
## Jestli už nějaký oříšek spadl nebo zůstal uvnitř. Neukládá se, veverka si to připomene.
var has_dropped: bool = false
var has_stored: bool = false
var _map: MapData
var _until_carried: float = FIRST_DROP
var _random := RandomNumberGenerator.new()
var _falls: Array[Vector2] = []


func _init(map: MapData) -> void:
	_map = map
	_random.randomize()


## Posune úkol v čase a vrátí, co se během toho stalo.
func tick(delta: float, squirrel: Vector2) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	_until_carried -= delta
	if _until_carried <= 0.0:
		_until_carried = DROP_EVERY
		if solved:
			has_stored = true
			events.append(WorldEvent.new(&"acorn_stored", squirrel, HEARD_TO))
		else:
			has_dropped = true
			events.append(WorldEvent.new(&"acorn_fell", _next_fall(), HEARD_TO))
	return events


## Prkénko je na místě, další oříšek už zůstane uvnitř.
func solve() -> void:
	solved = true
	_until_carried = STORE_AFTER


## Jak daleko už veverka oříšek donesla, 0.0 až 1.0.
func carried() -> float:
	return clampf(1.0 - _until_carried / DROP_EVERY, 0.0, 1.0)


## Z několika náhodných míst vybere to, které je nejdál od posledních oříšků.
func _next_fall() -> Vector2:
	var best := _map.tree + Vector2(0, NEAREST_FALL)
	var most_room := -1.0
	for _i in FALL_TRIES:
		var side := Vector2.from_angle(_random.randf_range(FALL_SIDE, PI - FALL_SIDE))
		var place := _map.tree + side * _random.randf_range(NEAREST_FALL, FARTHEST_FALL)
		var room := FARTHEST_FALL * 2.0
		for fall in _falls:
			room = minf(room, place.distance_to(fall))
		if room > most_room and _is_clear(place):
			most_room = room
			best = place
	_falls.append(best)
	if _falls.size() > REMEMBERED_FALLS:
		_falls.pop_front()
	return best


func _is_clear(place: Vector2) -> bool:
	for obstacle in _map.obstacles:
		if place.distance_to(obstacle.position) < obstacle.radius + FALL_GAP:
			return false
	return place.distance_to(_map.gift) >= GIFT_GAP
