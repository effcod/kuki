class_name PathWalk
extends RefCounted
## Vede postavu po mapě k cíli kolem překážek. Kudy se jde, počítá Pathfinder, jak rychle, řekne
## ten, kdo ji řídí. Brodí se, jen když to po suchu nejde.

const NEAR := 0.05
const STEP := 0.3
## O kolik smí cestou o překážku zavadit. Pathfinder ji taky obchází jen přibližně.
const GRAZES := 0.06

var _who: Character
var _map: MapData
var _radius: float
var _walkable: Walkable
## Hledání po suchu a vodou. Založení trvá pár milisekund, proto až když je potřeba.
var _finders: Dictionary[bool, Pathfinder] = {}
var _way := PackedVector2Array()


func _init(who: Character, map: MapData, radius: float) -> void:
	_who = who
	_map = map
	_radius = radius
	_walkable = Walkable.new(map, false)


## Vydá se na místo to. Kam cesta nevede, tam nejde. S only_near stačí dojít co nejblíž k němu.
func go(to: Vector2, extra: Array[ObstacleData], only_near: bool = false) -> void:
	_way = _find(_who.position, to, extra, only_near)


func stop() -> void:
	_way.clear()


func is_going() -> bool:
	return not _way.is_empty()


## Kde cesta končí.
func goal() -> Vector2:
	return _way[-1] if is_going() else _who.position


## Kolik metrů ještě zbývá.
func left() -> float:
	return _length(_who.position, _way)


## Jak daleko je to z místa na místo pěšky, INF, když tam cesta není.
func distance(from: Vector2, to: Vector2, extra: Array[ObstacleData]) -> float:
	var way := _find(from, to, extra)
	return INF if way.is_empty() else _length(from, way)


## Popojde po cestě. Kdo dojde na konec, zastaví se.
func tick(delta: float, speed: float) -> void:
	var step := speed * delta
	while step > 0.0 and is_going():
		var gap := _who.position.distance_to(_way[0])
		if gap > 0.01:
			_who.facing = _who.position.direction_to(_way[0])
			_who.walking = true
		_who.position = _who.position.move_toward(_way[0], step)
		step -= gap
		if step >= 0.0:
			_way.remove_at(0)


func _find(
	from: Vector2, to: Vector2, extra: Array[ObstacleData], only_near: bool = false
) -> PackedVector2Array:
	for wades: bool in [false, true]:
		if not _finders.has(wades):
			_finders[wades] = Pathfinder.new(_without_water() if wades else _map, _radius)
		var way := _finders[wades].path(from, to, extra, only_near)
		var last := way[way.size() - 2] if way.size() > 1 else from
		if only_near and way[-1].distance_to(to) > NEAR:
			return way
		if way[-1].distance_to(to) > NEAR:
			last = way[-1]
			way.append(to)
		# Když cesta není, Pathfinder ukáže rovně nebo skončí vedle cíle. K tomu ve vodě se dobrodí.
		if _is_clear(last, to, extra):
			return way
	return PackedVector2Array()


func _without_water() -> MapData:
	var dry: MapData = _map.duplicate()
	dry.obstacles = _map.obstacles.filter(
		func(obstacle: ObstacleData) -> bool: return obstacle.kind != MapData.WATER
	)
	return dry


## Dá se dojít rovně, třeba i vodou.
func _is_clear(from: Vector2, to: Vector2, extra: Array[ObstacleData]) -> bool:
	var steps := maxi(1, ceili(from.distance_to(to) / STEP))
	for i in range(1, steps + 1):
		if not _walkable.is_free(from.lerp(to, float(i) / steps), _radius - GRAZES, extra, true):
			return false
	return true


static func _length(from: Vector2, way: PackedVector2Array) -> float:
	var sum := 0.0
	for place in way:
		sum += from.distance_to(place)
		from = place
	return sum
