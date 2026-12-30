class_name MouseAcorns
extends RefCounted
## Žaludy, které padají z dubu u travnatého domečku. Myška si pro ně chodí a kuřátko do nich
## může kopnout. Neukládají se.

const MOST := 3
const FALLS_AFTER := 18.0
## Jak daleko od dubu leží, když spadnou, a kam nejdál se dají odkopnout. Dál už by na žalud
## mohl dopadnout odvalený kámen, viz WormRocks.
const FALLS_TO := Vector2(1.15, 1.9)
const ROLLS_TO := 2.9
const TOUCH := 0.5
const ROLL := 1.4
const ROOM := 0.3
const STEP := 0.1
## Odkud a kam od dubu, směrem k hráči, nic neroste, aby žaludy byly vidět.
const SEEN_AT := Vector2(0.95, 2.6)
## O kolik se zkouší uhnout, když je cesta zavřená.
const TURNS: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2]

## Kde který leží. Místo, na kterém žádný není, je INF.
var places: PackedVector2Array = []
var _walkable: Walkable
var _oak := Vector2.INF
var _until_falls: float = FALLS_AFTER
var _random := RandomNumberGenerator.new()


func _init(map: MapData) -> void:
	_walkable = Walkable.new(map, false)
	_oak = oak_of(map)
	_random.randomize()
	places.resize(MOST)
	places.fill(Vector2.INF)


## Dub nejblíž k místu, kde myška spí. INF na mapě bez myšky.
static func oak_of(map: MapData) -> Vector2:
	var best := Vector2.INF
	if not map.trails.has(&"mouse"):
		return best
	var home := map.trails[&"mouse"][0]
	for obstacle in map.obstacles:
		var is_nearer := obstacle.position.distance_to(home) < best.distance_to(home)
		if obstacle.kind == &"oak" and is_nearer:
			best = obstacle.position
	return best


## Zakryla by rostlina na místě place žaludy pod dubem oak?
static func is_among(oak: Vector2, place: Vector2) -> bool:
	var away := oak.distance_to(place)
	return place.y > oak.y and away > SEEN_AT.x and away < SEEN_AT.y


func tick(delta: float, chick: Character, walls: Array[ObstacleData]) -> void:
	_until_falls -= delta
	if _until_falls <= 0.0:
		_until_falls = FALLS_AFTER
		_fall(walls)
	if not chick.walking or chick.leap.is_airborne():
		return
	for i in places.size():
		if places[i].distance_to(chick.position) < TOUCH:
			_roll(i, chick.position.direction_to(places[i]) + chick.facing, walls)


## Žalud nejblíž k místu from, INF, když žádný neleží.
func nearest(from: Vector2) -> Vector2:
	var best := Vector2.INF
	for place in places:
		if place.is_finite() and from.distance_to(place) < from.distance_to(best):
			best = place
	return best


func take(place: Vector2) -> bool:
	var found := places.find(place)
	if found < 0 or not place.is_finite():
		return false
	places[found] = Vector2.INF
	return true


## Spadne jeden, pokud jich pod dubem neleží dost. Padá dopředu, za kmenem by nebyl vidět.
func _fall(walls: Array[ObstacleData]) -> void:
	var empty := places.find(Vector2.INF)
	if empty < 0 or not _oak.is_finite():
		return
	var way := Vector2.from_angle(_random.randf_range(0.3, PI - 0.3))
	var place := _oak + way * _random.randf_range(FALLS_TO.x, FALLS_TO.y)
	if _walkable.is_free(place, ROOM, walls):
		places[empty] = place


func _roll(which: int, way: Vector2, walls: Array[ObstacleData]) -> void:
	var from := places[which]
	for turn in TURNS:
		var step := way.normalized().rotated(turn) * STEP
		var place := from
		for _i in roundi(ROLL / STEP):
			var next := place + step
			if next.distance_to(_oak) > ROLLS_TO or not _walkable.is_free(next, ROOM, walls):
				break
			place = next
		if place.distance_to(from) > places[which].distance_to(from):
			places[which] = place
		if places[which].distance_to(from) > ROLL / 2.0:
			return
