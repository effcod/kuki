class_name Sidestep
extends RefCounted
## Malé zvíře neprochází kuřátky ani vlkem: cestou je obejde a stojícímu se jim uhne.
## Samo nikomu v cestě nestojí, kuřátko proto nemůže v uličce zavřít.

const RADIUS := 0.25
## Jak daleko před sebe se dívá.
const LOOKS := 0.8
## Po jakých úhlech a kolik jich na každou stranu zkouší.
const TURN := 0.3
const TURNS := 6
## Kolik metrů marné snahy vydrží. Pak se kolem protáhne těsně, aby v uličce neuvázlo.
const PATIENCE := 2.5
const SQUEEZES := 0.55
## Jak blízko k cíli stačí dojít. Na místě, kde někdo stojí, stačí doběhnout k němu.
const CLOSE := 0.15
const CLOSE_TO_BODY := 1.2

## Komu se vyhýbá a co mu kromě mapy stojí v cestě. Nastavuje se každý krok.
var bodies: Array[ObstacleData] = []
var others: Array[ObstacleData] = []
var _radius: float
var _walkable: Walkable
## Kterou stranou právě někoho obchází. Drží se jí, jinak by před ním přešlapovalo.
var _side: float = 0.0
var _nearest: float = INF
var _in_vain: float = 0.0


func _init(map: MapData, radius: float) -> void:
	_walkable = Walkable.new(map, false)
	_radius = radius


## Kam dojde z místa from za krok dlouhý length, když chce do to.
func go(from: Vector2, to: Vector2, length: float) -> Vector2:
	var far := from.distance_to(to)
	var way := from.direction_to(to)
	var step := minf(length, far)
	if _is_clear(from, way, minf(LOOKS, far), step):
		_side = 0.0
		_in_vain = 0.0
		return from + way * step
	if _side == 0.0:
		_side = _free_side(from, way)
		_nearest = INF
	_in_vain = 0.0 if far < _nearest and _in_vain < PATIENCE else _in_vain + length
	_nearest = minf(_nearest, far)
	for side: float in [_side, -_side]:
		for i in range(1, TURNS + 1):
			var turned := way.rotated(side * TURN * i)
			if _is_clear(from, turned, LOOKS / 2.0, step):
				_side = side
				return from + turned * step
	return from


## Popojde s postavou k cíli a vrátí, jestli už je tam.
func walk(who: Character, to: Vector2, length: float) -> bool:
	var before := who.position
	who.position = go(before, to, length)
	who.walking = who.position != before
	if who.walking:
		who.facing = before.direction_to(who.position)
	return who.position.distance_to(to) <= (CLOSE_TO_BODY if is_taken(to) else CLOSE)


## Kam uhne, když do něj někdo stojícímu vešel. Nejraději rovnou pryč.
func give_way(from: Vector2, length: float) -> Vector2:
	for body in bodies:
		var missing := body.radius + _radius - from.distance_to(body.position)
		if missing <= 0.0:
			continue
		var away := body.position.direction_to(from) if from != body.position else Vector2.LEFT
		for i in TURNS:
			for side: float in [1.0, -1.0]:
				var turned := away.rotated(side * TURN * i)
				var step := minf(length, missing + 0.02)
				if _is_clear(from, turned, LOOKS / 2.0, step):
					return from + turned * step
	return from


## Je to místo někým obsazené?
func is_taken(place: Vector2) -> bool:
	return bodies.any(
		func(body: ObstacleData) -> bool:
			return place.distance_to(body.position) < body.radius + _radius
	)


## Kdo už někomu stojí v těle nebo v překážce, smí z ní ven.
func _is_clear(from: Vector2, way: Vector2, reach: float, step: float) -> bool:
	var to := from + way * reach
	var share := SQUEEZES if _in_vain >= PATIENCE else 1.0
	for body in bodies:
		var near := Geometry2D.get_closest_point_to_segment(body.position, from, to)
		var allowed := minf((body.radius + _radius) * share, from.distance_to(body.position))
		if near.distance_to(body.position) < allowed - 0.001:
			return false
	if not _walkable.is_free(from, RADIUS, others):
		return true
	for distance: float in [step, reach * 0.6, reach]:
		if not _walkable.is_free(from + way * distance, RADIUS, others):
			return false
	return true


## Strana, na které nejbližší tělo v cestě není.
func _free_side(from: Vector2, way: Vector2) -> float:
	var nearest := INF
	var side := 1.0
	for body in bodies:
		var distance := from.distance_to(body.position)
		if distance < nearest:
			nearest = distance
			side = -1.0 if way.cross(from.direction_to(body.position)) > 0.0 else 1.0
	return side
