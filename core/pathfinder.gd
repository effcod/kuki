class_name Pathfinder
extends RefCounted
## Cesta po mapě kolem překážek pro postavu daného poloměru. Do vody a do domečku nevede.
## Síť se přepočítá, jen když se překážky změnily, ptát se proto jde často.

## Hrubší síť by neprošla škvírami, kterými kuřátko projde.
const CELL := 0.25
## Jak daleko, v buňkách, se hledá volné místo, když postava nebo cíl stojí u překážky.
const NEARBY := 24
## O kolik smí být postava překážce blíž, stejně jako při chůzi.
const TOLERANCE := Walkable.TOLERANCE

var _map: MapData
var _radius: float
var _grid := AStarGrid2D.new()
## Středy překážek a vzdálenost, blíž než která se k nim postava nedostane.
var _limits := PackedVector3Array()


func _init(map: MapData, radius: float) -> void:
	_map = map
	_radius = radius
	var half := Vector2i((map.half_size / CELL).ceil())
	_grid.region = Rect2i(-half, half * 2 + Vector2i.ONE)
	_grid.cell_size = Vector2(CELL, CELL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.update()
	_open_oval()


## Místa, přes která se dojde do cíle, poslední je cíl. Když je v překážce, končí cesta vedle ní.
## Když cesta není, vede rovně. S only_near vede na místo, odkud je to k cíli nejblíž.
func path(
	from: Vector2, to: Vector2, extra: Array[ObstacleData] = [], only_near: bool = false
) -> PackedVector2Array:
	_refresh(extra)
	if _is_clear(from, to):
		return PackedVector2Array([to])
	var first := _free_cell(from)
	var last := _free_cell(to)
	var cells := _grid.get_point_path(first, last, only_near)
	if cells.is_empty():
		return PackedVector2Array([to])
	if _is_free(to) and cells[-1] == _grid.get_point_position(last):
		cells.append(to)
	return _straightened(from, cells)


func _refresh(extra: Array[ObstacleData]) -> void:
	var limits := PackedVector3Array()
	for obstacle: ObstacleData in _map.obstacles + extra:
		var at := obstacle.position
		limits.append(Vector3(at.x, at.y, obstacle.radius + _radius - TOLERANCE))
	if limits == _limits:
		return
	_limits = limits
	_open_oval()
	for limit in _limits:
		_block(Vector2(limit.x, limit.y), limit.z)


## Volné jsou jen buňky uvnitř oválného okraje mapy.
func _open_oval() -> void:
	_grid.fill_solid_region(_grid.region)
	var oval := _map.half_size - Vector2(_radius, _radius)
	for y in range(_grid.region.position.y, _grid.region.end.y):
		var share := y * CELL / oval.y
		if absf(share) < 1.0:
			var side := floori(oval.x * sqrt(1.0 - share * share) / CELL)
			_grid.fill_solid_region(Rect2i(-side, y, side * 2 + 1, 1), false)


## Zavře kruh po řádcích, po jednotlivých buňkách by to u velkých tůní trvalo dlouho.
func _block(center: Vector2, limit: float) -> void:
	for y in range(ceili((center.y - limit) / CELL), floori((center.y + limit) / CELL) + 1):
		var down := y * CELL - center.y
		var side := sqrt(maxf(0.0, limit * limit - down * down))
		var from := ceili((center.x - side) / CELL)
		var to := floori((center.x + side) / CELL)
		var row := Rect2i(from, y, to - from + 1, 1).intersection(_grid.region)
		if to >= from and row.has_area():
			_grid.fill_solid_region(row)


func _is_free(place: Vector2) -> bool:
	for limit in _limits:
		if place.distance_to(Vector2(limit.x, limit.y)) < limit.z:
			return false
	return _is_inside(place)


func _is_inside(place: Vector2) -> bool:
	return (place / (_map.half_size - Vector2(_radius, _radius))).length() <= 1.0 + TOLERANCE


## Jestli se dá z místa na místo projít rovně.
func _is_clear(from: Vector2, to: Vector2) -> bool:
	if not _is_inside(to):
		return false
	for limit in _limits:
		var center := Vector2(limit.x, limit.y)
		var nearest := Geometry2D.get_closest_point_to_segment(center, from, to)
		# Kdo se překážky už dotýká, smí jít podél ní nebo od ní.
		if nearest.distance_to(center) < minf(limit.z, from.distance_to(center)) - 0.01:
			return false
	return true


func _free_cell(place: Vector2) -> Vector2i:
	var middle := Vector2i((place / CELL).round())
	var best := middle
	var nearest := INF
	for ring in NEARBY:
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				var cell := middle + Vector2i(x, y)
				if maxi(absi(x), absi(y)) < ring or not _grid.is_in_boundsv(cell):
					continue
				var distance := place.distance_to(Vector2(cell) * CELL)
				if distance < nearest and not _grid.is_point_solid(cell):
					nearest = distance
					best = cell
		if nearest < INF:
			break
	return best.clamp(_grid.region.position, _grid.region.end - Vector2i.ONE)


## Vynechá místa, bez kterých se dá projít taky, aby postava nechodila po schodech sítě.
func _straightened(from: Vector2, points: PackedVector2Array) -> PackedVector2Array:
	var kept := PackedVector2Array()
	var corners := _turns(points)
	var last := from
	for i in corners.size() - 1:
		if not _is_clear(last, corners[i + 1]):
			last = corners[i]
			kept.append(last)
	kept.append(corners[-1])
	return kept


## Jen místa, kde cesta zatáčí, a její konec.
func _turns(points: PackedVector2Array) -> PackedVector2Array:
	var turns := PackedVector2Array()
	for i in points.size() - 1:
		var before := points[maxi(0, i - 1)].direction_to(points[i])
		if not before.is_equal_approx(points[i].direction_to(points[i + 1])):
			turns.append(points[i])
	turns.append(points[-1])
	return turns
