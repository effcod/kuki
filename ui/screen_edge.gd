class_name ScreenEdge
extends RefCounted
## Kde se drží bublina toho, kdo není vidět: je mimo obrazovku, nebo schovaný za ukazateli.
## Přechod z místa nad hlavou je plynulý: záleží jen na tom, jak daleko od nejbližšího viditelného
## místa ten někdo je, nic se nepřepíná.

## Nejmenší vzdálenost středu bubliny od okraje, samotné a se šipkou.
const BARE := 45.0
const WITH_ARROW := 76.0
## Jak daleko od viditelného místa už je šipka celá a odkud bublina leží přesně ve směru k cíli.
const ARROW_FROM := 40.0
const AIMED_FROM := 300.0


## Jak daleko je místo at od nejbližšího, které je vidět. covers jsou ukazatele, které zakrývají
## svět. V pruhu nahoře se bublina nad nikoho nevejde, i ten se proto počítá jako zakrytý.
static func hidden(at: Vector2, screen: Vector2, covers: Array[Rect2] = []) -> float:
	var walls: Array[Rect2] = [_to_edges(Rect2(0, 0, screen.x, BARE), screen)]
	for cover in covers:
		walls.append(_to_edges(cover, screen))
	var nearest := at.clamp(Vector2.ZERO, screen)
	if _is_open(nearest, walls):
		return at.distance_to(nearest)
	var columns: Array[float] = [nearest.x]
	var rows: Array[float] = [nearest.y]
	for wall in walls:
		columns.append_array([wall.position.x, wall.end.x])
		rows.append_array([wall.position.y, wall.end.y])
	var least := INF
	for x in columns:
		for y in rows:
			var place := Vector2(x, y).clamp(Vector2.ZERO, screen)
			if _is_open(place, walls):
				least = minf(least, at.distance_to(place))
	return least


## Kdo je za ukazatelem u samého kraje, nesmí být „vidět“ v mezeře mezi ním a krajem.
static func _to_edges(cover: Rect2, screen: Vector2) -> Rect2:
	var start := cover.position
	var end := cover.end
	for axis: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		if start[axis] <= 0.0:
			start[axis] -= screen[axis]
		if end[axis] >= screen[axis]:
			end[axis] += screen[axis]
	return Rect2(start, end - start)


static func _is_open(at: Vector2, walls: Array[Rect2]) -> bool:
	return not walls.any(func(wall: Rect2) -> bool: return wall.grow(-0.01).has_point(at))


## Jak velká má být šipka k tomu, kdo je takhle daleko od viditelného místa, od 0.0 do 1.0.
static func arrow(away: float) -> float:
	return smoothstep(0.0, ARROW_FROM, away)


static func margin(away: float) -> float:
	return lerpf(BARE, WITH_ARROW, arrow(away))


## Místo pro bublinu, která by jinak byla na místě at. Kdo je těsně za okrajem, má ji naproti sobě,
## kdo daleko, tam, kde okraj protne čára ze středu obrazovky k němu.
static func hold(at: Vector2, away: float, screen: Vector2) -> Vector2:
	var inside := Rect2(Vector2.ZERO, screen).grow(-margin(away))
	var opposite := at.clamp(inside.position, inside.end)
	var middle := inside.get_center()
	var way := at - middle
	var share := 1.0
	for axis: int in [Vector2.AXIS_X, Vector2.AXIS_Y]:
		if absf(way[axis]) > inside.size[axis] / 2.0:
			share = minf(share, inside.size[axis] / 2.0 / absf(way[axis]))
	var aimed := middle + way * share
	return opposite.lerp(aimed, smoothstep(0.0, AIMED_FROM, away))
