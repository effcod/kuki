class_name Pathfinder
extends RefCounted
## Cesta po mapě kolem překážek pro postavu daného poloměru. Do vody a do domečku nevede, přes vodu
## jen po mostech, což jsou kruhy, které nad ní drží.
## Síť se přepočítá, jen když se překážky změnily, ptát se proto jde často.

## Hrubší síť by neprošla škvírami, kterými kuřátko projde.
const CELL := 0.25
## Jak daleko, v buňkách, se hledá volné místo, když postava nebo cíl stojí u překážky.
const NEARBY := 24
## O kolik smí být postava překážce blíž, stejně jako při chůzi.
const TOLERANCE := Walkable.TOLERANCE
## Po jakých kouscích se ověřuje, že cesta po mostech nevede vodou.
const BRIDGE_STEP := 0.1
## Škvírou užší než tohle kuřátko projde, ale mezi políčky sítě v ní žádné být nemusí. V metrech.
const NARROW := CELL * 1.5
## Jak daleko, v buňkách, smí uzavřený kout sahat a jak daleko od škvíry se hledá políčko za ní.
const POCKET := 12
const BEHIND_GAP := 4

var _map: MapData
var _radius: float
var _grid := AStarGrid2D.new()
## Středy překážek a vzdálenost, blíž než která se k nim postava nedostane.
var _limits := PackedVector3Array()
## Voda zvlášť, jen když přes ni vedou mosty. Jinak je mezi ostatními.
var _water := PackedVector3Array()
var _bridges := PackedVector3Array()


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


## Cesta na místo, odkud je to k cíli opravdu nejblíž, i když je hned u cíle volno, kam se dojít
## nedá. Path() by v takovém případě skončila blízko toho volna, ne blízko cíle.
func closest(
	from: Vector2, to: Vector2, extra: Array[ObstacleData], bridges: PackedVector3Array
) -> PackedVector2Array:
	_refresh(extra, bridges)
	var way := _nearest_way(from, to)
	return way if not bridges.is_empty() else _out_of_pocket(from, to, way, {})


func _nearest_way(from: Vector2, to: Vector2) -> PackedVector2Array:
	if _is_clear(from, to):
		return PackedVector2Array([to])
	var first := _free_cell(from)
	var cells := _dry_path(first, _free_cell(to))
	if cells.is_empty():
		return PackedVector2Array([from])
	if _is_free(to) and _is_clear(cells[-1], to):
		cells.append(to)
	else:
		cells = _dry_path(first, _reached_near(first, to, cells[-1]))
	# Nejbližší buňka bývá i za zády. Kdo cestu hledá za chůze znovu, vracel by se k ní.
	while cells.size() > 1 and _is_clear(from, cells[1]):
		cells.remove_at(0)
	return _straightened(from, cells)


## Do kouta za křovím vede i škvíra, kterou se kuřátko protáhne, ale síť o ní neví. Kdo v něm stojí,
## toho cesta vyvede škvírou, za kterou je to k cíli nejblíž, třeba přes další kout. Jinak zůstane
## way. V seen jsou políčka koutů, které už se prošly.
func _out_of_pocket(
	from: Vector2, to: Vector2, way: PackedVector2Array, seen: Dictionary[Vector2i, bool]
) -> PackedVector2Array:
	if way[-1].distance_to(to) <= CELL:
		return way
	var first := _free_cell(from)
	var area := Rect2i(first, Vector2i.ONE).grow(POCKET)
	var pocket: Dictionary[Vector2i, bool] = {}
	_close(first, area, pocket)
	for cell in pocket:
		if not area.grow(-1).has_point(cell):
			return way
	seen.merge(pocket)
	var best := way
	for gap in _gaps_near(from):
		var inner := _cell_by(gap, func(cell: Vector2i) -> bool: return pocket.has(cell))
		var outer := _cell_by(gap, func(cell: Vector2i) -> bool: return not seen.has(cell))
		if inner == Vector2i.MAX or outer == Vector2i.MAX:
			continue
		var there := Vector2(outer) * CELL
		var beyond := _out_of_pocket(there, to, _nearest_way(there, to), seen)
		if beyond[-1].distance_to(to) < best[-1].distance_to(to) - CELL:
			var points := _grid.get_point_path(first, inner)
			points.append_array([gap, there])
			best = _straightened(from, points + beyond)
	return best


## Středy úzkých škvír v okolí: mezi dvěma překážkami a mezi překážkou a okrajem mapy.
func _gaps_near(place: Vector2) -> PackedVector2Array:
	var near := PackedVector3Array()
	for limit in _limits:
		if place.distance_to(Vector2(limit.x, limit.y)) < limit.z + POCKET * CELL:
			near.append(limit)
	var oval := _map.half_size - Vector2(_radius, _radius)
	var gaps := PackedVector2Array()
	for i in near.size():
		var center := Vector2(near[i].x, near[i].y)
		var share := (center / oval).length()
		if share > 0.0:
			_add_gap(gaps, near[i], Vector3(center.x / share, center.y / share, 0.0))
		for j in range(i + 1, near.size()):
			_add_gap(gaps, near[i], near[j])
	return gaps


func _add_gap(gaps: PackedVector2Array, one: Vector3, other: Vector3) -> void:
	var center := Vector2(one.x, one.y)
	var away := Vector2(other.x, other.y) - center
	var width := away.length() - one.z - other.z
	var middle := center + away.normalized() * (one.z + width / 2.0)
	if width >= 0.0 and width < NARROW and _is_free(middle):
		gaps.append(middle)


## Nejbližší z hledaných políček, ze kterého je to ke škvíře rovně.
func _cell_by(gap: Vector2, is_wanted: Callable) -> Vector2i:
	var middle := Vector2i((gap / CELL).round())
	var best := Vector2i.MAX
	var nearest := INF
	for x in range(-BEHIND_GAP, BEHIND_GAP + 1):
		for y in range(-BEHIND_GAP, BEHIND_GAP + 1):
			var cell := middle + Vector2i(x, y)
			var distance := gap.distance_to(Vector2(cell) * CELL)
			if distance >= nearest or not is_wanted.call(cell):
				continue
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			if _is_clear(gap, Vector2(cell) * CELL):
				nearest = distance
				best = cell
	return best


## Sousední buňky na břehu a na mostě jsou volné obě, i když je mezi nimi kousek vody. Takovou
## z vody zavře a hledá znovu, zavřená pak zůstane, dokud se překážky nezmění.
func _dry_path(first: Vector2i, last: Vector2i) -> PackedVector2Array:
	var cells := _grid.get_point_path(first, last, true)
	var wet := _wet_cell(cells)
	while wet >= 0:
		_grid.set_point_solid(Vector2i((cells[wet] / CELL).round()))
		cells = _grid.get_point_path(first, last, true)
		wet = _wet_cell(cells)
	return cells


## První buňka na mostě, na kterou nebo ze které by se šlo vodou, -1, když se jde suchou nohou.
func _wet_cell(cells: PackedVector2Array) -> int:
	if _water.is_empty():
		return -1
	for i in range(1, cells.size()):
		if not _is_dry(cells[i - 1], cells[i]):
			return i if _is_in(_water, cells[i]) else i - 1
	return -1


## Buňka nejblíž cíli, do které se dá dojít. Aspoň tak blízko jako known se to určitě dá.
func _reached_near(first: Vector2i, to: Vector2, known: Vector2) -> Vector2i:
	var reach := to.distance_to(known)
	var free := PackedVector3Array()
	var area := Rect2i(Rect2(to / CELL, Vector2.ZERO).grow(reach / CELL + 1.0))
	area = area.intersection(_grid.region)
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			var gap := to.distance_to(Vector2(x, y) * CELL)
			if gap < reach and not _grid.is_point_solid(Vector2i(x, y)):
				free.append(Vector3(gap, x, y))
	free.sort()
	var closed: Dictionary[Vector2i, bool] = {}
	for spot in free:
		var cell := Vector2i(int(spot.y), int(spot.z))
		if closed.has(cell):
			continue
		# Odtud, ne sem: uzavřený kout je malý a hledání v něm hned skončí.
		if not _grid.get_id_path(cell, first).is_empty():
			return cell
		_close(cell, area, closed)
	return Vector2i((known / CELL).round())


## Přidá k uzavřeným buňkám všechny, do kterých se z téhle dojde.
func _close(from: Vector2i, area: Rect2i, closed: Dictionary[Vector2i, bool]) -> void:
	var queue: Array[Vector2i] = [from]
	closed[from] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + side
			if area.has_point(next) and not closed.has(next) and not _grid.is_point_solid(next):
				closed[next] = true
				queue.append(next)


func _refresh(
	extra: Array[ObstacleData], bridges: PackedVector3Array = PackedVector3Array()
) -> void:
	var limits := PackedVector3Array()
	var water := PackedVector3Array()
	for obstacle: ObstacleData in _map.obstacles + extra:
		var at := obstacle.position
		var limit := Vector3(at.x, at.y, obstacle.radius + _radius - TOLERANCE)
		if obstacle.kind == MapData.WATER and not bridges.is_empty():
			water.append(limit)
		else:
			limits.append(limit)
	if limits == _limits and water == _water and bridges == _bridges:
		return
	_limits = limits
	_water = water
	_bridges = bridges.duplicate()
	_open_oval()
	for limit in _limits + _water:
		_block(Vector2(limit.x, limit.y), limit.z)
	for bridge in _bridges:
		_open_bridge(Vector2(bridge.x, bridge.y), bridge.z)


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


func _open_bridge(center: Vector2, size: float) -> void:
	var from := Vector2i(((center - Vector2(size, size)) / CELL).ceil())
	var to := Vector2i(((center + Vector2(size, size)) / CELL).floor())
	for x in range(from.x, to.x + 1):
		for y in range(from.y, to.y + 1):
			var cell := Vector2i(x, y)
			if _grid.is_in_boundsv(cell) and _is_free(Vector2(cell) * CELL):
				_grid.set_point_solid(cell, false)


func _is_free(place: Vector2) -> bool:
	if _is_in(_limits, place) or (_is_in(_water, place) and not _is_in(_bridges, place)):
		return false
	return _is_inside(place)


func _is_in(circles: PackedVector3Array, place: Vector2) -> bool:
	for circle in circles:
		if place.distance_to(Vector2(circle.x, circle.y)) < circle.z:
			return true
	return false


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
	return _water.is_empty() or _is_dry(from, to)


func _is_dry(from: Vector2, to: Vector2) -> bool:
	var steps := ceili(from.distance_to(to) / BRIDGE_STEP)
	for i in range(1, steps + 1):
		if not _is_free(from.lerp(to, float(i) / steps)):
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
