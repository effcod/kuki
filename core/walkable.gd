class_name Walkable
extends RefCounted
## Pohyb po mapě: nepustí postavu do překážky a nechá ji svézt se podél.
## Do domečku se dá jen po rampě. Uvnitř neplatí jeho stěny, ale okraj podlahy.

const ROUNDS := 8
const TOLERANCE := 0.002
## Kolik směrů a po jakých krocích se zkouší, kam odhozená postava dopadne.
const THROW_WAYS := 16
const THROW_STEP := 0.1
## O kolik metrů smí dopadnout blíž nebo dál, aby bylo vidět.
const THROW_SPARE := 0.15
## O kolik dál od přechodu dopadne, aby hned nebyla na jiné mapě.
const GATE_GAP := 0.4

var _map: MapData
var _enters_home: bool


func _init(map: MapData, enters_home: bool = true) -> void:
	_map = map
	_enters_home = enters_home


## Kam se postava dostane z místa from, když chce o motion dál. Když wades, voda ji nezastaví.
func move(
	from: Vector2,
	motion: Vector2,
	radius: float,
	extra: Array[ObstacleData] = [],
	wades: bool = false
) -> Vector2:
	var point := from + motion
	var from_home := _is_home(from)
	for _round in ROUNDS:
		if from_home and not is_free(point, radius, extra, wades):
			point = _map.nearest_on_home(point)
		point = _push_out(point, radius, extra, wades)
		if is_free(point, radius, extra, wades):
			return point
	return from


func is_free(
	point: Vector2, radius: float, extra: Array[ObstacleData] = [], wades: bool = false
) -> bool:
	return _fits(point, radius, _map.obstacles + extra, wades)


func _fits(point: Vector2, radius: float, obstacles: Array[ObstacleData], wades: bool) -> bool:
	var at_home := _is_home(point)
	for obstacle in obstacles:
		if (at_home and obstacle.kind == &"house") or (wades and obstacle.kind == MapData.WATER):
			continue
		if point.distance_to(obstacle.position) < obstacle.radius + radius - TOLERANCE:
			return false
	return is_on_map(point, radius)


## Nepřesahuje postava přes okraj mapy?
func is_on_map(point: Vector2, radius: float) -> bool:
	return _border_ratio(point, radius) <= 1.0 + TOLERANCE


## Mezi dvěma místy nic nestojí. S gap musí kolem úsečky zbýt na každé straně ještě tolik metrů.
func is_line_clear(
	from: Vector2, to: Vector2, extra: Array[ObstacleData], gap: float = 0.0
) -> bool:
	for wall: ObstacleData in _map.obstacles + extra:
		var nearest := Geometry2D.get_closest_point_to_segment(wall.position, from, to)
		if nearest.distance_to(wall.position) < wall.radius + gap:
			return false
	return true


## Nejbližší volné místo, třeba břeh pro toho, kdo stojí ve vodě.
func nearest_free(from: Vector2, radius: float, extra: Array[ObstacleData]) -> Vector2:
	for ring in range(1, 40):
		for i in 24:
			var place := from + Vector2.from_angle(TAU * i / 24.0) * ring * 0.2
			if is_free(place, radius, extra):
				return place
	return _map.door


## Kam dopadne postava, kterou něco odhodilo: na volné sucho nejméně distance metrů od místa danger.
## Nejraději rovnou od něj, jinak víc do strany. Letí nad vodou, překážkou ale ne.
## Kde by ho strom nebo zvíře zakrylo, tam dopadne, jen když to jinak nejde. Radši odletí do strany,
## a teprve potom zpátky přes to, co ho odhodilo.
## Když tak daleko nikde místo není, dopadne tam, kde je to nejdál.
func thrown(
	from: Vector2, danger: Vector2, distance: float, radius: float, extra: Array[ObstacleData]
) -> Vector2:
	var farthest := distance * 2.0
	var near: Array[ObstacleData] = []
	var tall: Array[ObstacleData] = []
	# Kdo se překážky dotýká, třeba zvířete, které ho odhodilo, od ní smí.
	var in_way: Array[ObstacleData] = []
	var still: Array[ObstacleData] = []
	for obstacle: ObstacleData in _map.obstacles + extra:
		var gap := from.distance_to(obstacle.position)
		if Cover.is_tall(obstacle) and gap < farthest + Cover.FARTHEST:
			tall.append(obstacle)
		if gap < farthest + obstacle.radius + radius:
			near.append(obstacle)
			if gap >= obstacle.radius + radius or not extra.has(obstacle):
				in_way.append(obstacle)
				if not Cover.is_animal(obstacle):
					still.append(obstacle)
	var away := danger.direction_to(from) if from.distance_to(danger) > 0.01 else Vector2.DOWN
	var best := from
	var close := Vector2.INF
	var hidden := Vector2.INF
	for i in THROW_WAYS:
		if i > THROW_WAYS / 2.0:
			if close.is_finite():
				return close
			# Zpátky letí nad zvířetem, jinak by z kouta za stromem nemohlo.
			in_way = still
		var turn := ceili(i / 2.0) * (1 if i % 2 == 1 else -1)
		var step := away.rotated(TAU * turn / THROW_WAYS) * THROW_STEP
		var place := from + step
		while _fits(place, radius, in_way, true) and place.distance_to(from) < farthest:
			var gap := place.distance_to(danger)
			if gap > distance + THROW_SPARE and hidden.is_finite():
				break
			if gap > minf(best.distance_to(danger), distance - THROW_SPARE):
				if _fits(place, radius, near, false) and not _is_in_gate(place):
					var is_seen := gap <= distance + THROW_SPARE and not Cover.hides(place, tall)
					if gap >= distance and is_seen:
						return place
					if gap >= distance and not hidden.is_finite():
						hidden = place
					if gap >= distance - THROW_SPARE and is_seen and not close.is_finite():
						close = place
					if gap > best.distance_to(danger):
						best = place
			place += step
	if close.is_finite():
		return close
	return hidden if hidden.is_finite() else best


func _is_in_gate(place: Vector2) -> bool:
	return _map.gates.any(
		func(gate: GateData) -> bool: return place.distance_to(gate.place) <= gate.reach + GATE_GAP
	)


func _is_home(point: Vector2) -> bool:
	return _enters_home and _map.is_on_home(point)


func _push_out(start: Vector2, radius: float, extra: Array[ObstacleData], wades: bool) -> Vector2:
	var point := start
	for obstacle: ObstacleData in _map.obstacles + extra:
		if obstacle.kind == &"house" and _is_home(point):
			continue
		if wades and obstacle.kind == MapData.WATER:
			continue
		var limit := obstacle.radius + radius
		if point.distance_to(obstacle.position) < limit:
			var away := obstacle.position.direction_to(point)
			if away == Vector2.ZERO:
				away = Vector2.DOWN
			point = obstacle.position + away * limit
	var ratio := _border_ratio(point, radius)
	if ratio > 1.0:
		point /= ratio
	return point


func _border_ratio(point: Vector2, radius: float) -> float:
	return (point / (_map.half_size - Vector2(radius, radius))).length()
