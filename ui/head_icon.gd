class_name HeadIcon
extends Control
## Bublina s ikonou nad hlavou postavy, nebo řada ikon, která ukazuje postup.
## Komu patří bublina s přáním a není vidět, tomu se drží u okraje obrazu a šipka ukazuje k němu.

const RADIUS := 46.0
const TOP := ScreenEdge.BARE
const HIDDEN_ABOVE := 120.0
## Řada je nad místem pro bublinu, vidět tak můžou být obě.
const ROW_UP := 98.0
const ROW_STEP := 44.0
const ROW_SIZE := 21.0
const ROW_HIGH := 44.0
const ROW_PAPER := Color(1.0, 0.97, 0.9, 0.8)
const PALE := Color(1, 1, 1, 0.3)

## Uhnout nahoru nebo dolů je lepší než do strany, bublina pak dál ukazuje, kde postava je.
const SIDEWAYS := 3.0
const DODGE_SPEED := 14.0
## Šipka u bubliny: jak daleko od středu bubliny je její střed, polovina její velikosti a kam celá
## sahá.
const ARROW_AT := 48.0
const ARROW_SIZE := 28.0
const ARROW_REACH := 72.0
## Kdo už někde uhnul, zůstane tam, dokud jiné místo není aspoň o tolik bodů lepší.
const STAYS_FOR := 60.0
## Blíž než takhle už směr k tomu, komu bublina patří, nic neříká: je pod ní.
const TOO_CLOSE := 25.0

var _kind: StringName = &""
var _size: float = 0.0
var _dodge: Vector2 = Vector2.ZERO
var _total: int = 0
var _done: int = 0
## Jak velká je šipka, od 0.0 do 1.0, a kam ukazuje.
var _arrow: float = 0.0
var _way: float = PI / 2.0


## taken jsou místa ukazatelů a tlačítek, těm se bublina vyhne.
func show_at(
	kind: StringName,
	at: Vector2,
	taken: Array[Rect2] = [],
	total: int = 0,
	done: int = 0,
	delta: float = get_process_delta_time()
) -> void:
	if is_pointing() and (kind.is_empty() or not get_viewport_rect().has_point(at)):
		# Zmizí u okraje, kde je. Ten, ke komu ukazovala, je mimo obrazovku, ani jeho radost tam
		# nikdo neuvidí.
		_show(&"", 0, 0, delta)
		return
	# Kousek nad horním okrajem se bublina přitáhne zpátky do obrazu.
	var place := Vector2(at.x, maxf(at.y, TOP)) if at.y > -HIDDEN_ABOVE else at
	_arrow = 0.0
	_way = PI / 2.0
	_move(place, beside(place, taken, get_viewport_rect().size), delta)
	_show(kind, total, done, delta)


## Bublina toho, kdo něco chce. at je místo nad jeho hlavou a body on sám, obojí i mimo obrazovku,
## away je, jak daleko je od viditelného místa. S prázdnou ikonou se zmenší tam, kde zrovna je.
func hold(
	kind: StringName, at: Vector2, body: Vector2, away: float, taken: Array[Rect2], delta: float
) -> void:
	if not kind.is_empty():
		var screen := get_viewport_rect().size
		_arrow = ScreenEdge.arrow(away)
		var place := ScreenEdge.hold(at, away, screen)
		var margin := ScreenEdge.margin(away)
		var reach := lerpf(RADIUS, ARROW_REACH, _arrow)
		var before := place + _dodge if _is_seen() else Vector2.INF
		_move(place, beside(place, taken, screen, reach, margin, before), delta)
		_turn(body - position, delta)
	_show(kind, 0, 0, delta)


## Špička i šipka se natočí tímhle směrem. Bublina, která teprve vzniká, tak už stojí.
func _turn(way: Vector2, delta: float) -> void:
	var wanted := way.angle() if way.length() > TOO_CLOSE else _way
	_way = lerp_angle(_way, wanted, minf(1.0, delta * DODGE_SPEED)) if _is_seen() else wanted


## Drží se u okraje někoho, kdo na obrazovce není?
func is_pointing() -> bool:
	return visible and _arrow > 0.0


func _is_seen() -> bool:
	return visible and _size > 0.05


## Bublina má být na místě place, ale kvůli ukazatelům a tlačítkům uhne na místo free.
func _move(place: Vector2, free: Vector2, delta: float) -> void:
	var dodge := free - place
	_dodge = _dodge.lerp(dodge, minf(1.0, delta * DODGE_SPEED)) if _is_seen() else dodge
	position = place + _dodge


func _show(kind: StringName, total: int, done: int, delta: float) -> void:
	if not kind.is_empty():
		_kind = kind
		_total = total
	_done = done
	var wanted := 0.0 if kind.is_empty() else 1.0
	_size = lerpf(_size, wanted, minf(1.0, delta * 14.0))
	visible = _size > 0.05
	queue_redraw()


## Nejbližší místo na obrazovce, kde bublina nic z taken nezakrývá. reach je, kam bublina sahá,
## margin nejmenší vzdálenost od okraje a before místo, kde byla dosud, aby mezi dvěma stejně
## dobrými neskákala.
static func beside(
	at: Vector2,
	taken: Array[Rect2],
	screen: Vector2,
	reach: float = RADIUS,
	margin: float = TOP,
	before: Vector2 = Vector2.INF
) -> Vector2:
	var walls: Array[Rect2] = []
	for other in taken:
		walls.append(other.grow(reach))
	if not Rect2(Vector2.ZERO, screen).grow(RADIUS).has_point(at) or _is_free(at, walls):
		return at
	var columns: Array[float] = [at.x]
	var rows: Array[float] = [at.y]
	for wall in walls:
		columns.append_array([wall.position.x, wall.end.x])
		rows.append_array([wall.position.y, wall.end.y])
	# Bod přesně na dolním ani pravém kraji Rect2 za svůj nepovažuje, proto ten kousek navíc.
	var inside := Rect2(Vector2.ZERO, screen).grow(0.5 - margin)
	var best := at
	var lowest := INF
	for x in columns:
		for y in rows:
			var place := Vector2(x, y)
			var cost := SIDEWAYS * absf(x - at.x) + absf(y - at.y)
			if before.is_finite():
				cost += minf(STAYS_FOR, place.distance_to(before))
			var is_seen := inside.has_point(Vector2(inside.position.x if x == at.x else x, y))
			if cost < lowest and is_seen and _is_free(place, walls):
				lowest = cost
				best = place
	return best


static func _is_free(at: Vector2, walls: Array[Rect2]) -> bool:
	return not walls.any(func(wall: Rect2) -> bool: return wall.grow(-0.5).has_point(at))


## Kde na obrazovce je, nebo kde za chvíli být může.
func area() -> Rect2:
	if _total > 0:
		var row := row_area()
		return Rect2(position + row.position, row.size)
	return Rect2(position, Vector2.ZERO).grow(lerpf(RADIUS, ARROW_REACH, _arrow))


func _draw() -> void:
	if _total > 0:
		_draw_row()
		return
	var radius := RADIUS * _size
	# Bublina má dole špičku. Natočí se tak, aby špička i šipka mířily k tomu, komu patří.
	var turn := _way - PI / 2.0
	draw_set_transform(Vector2.ZERO, turn)
	Icons.draw(self, &"bubble", Vector2.ZERO, radius)
	draw_set_transform(Vector2.from_angle(_way) * ARROW_AT * _size, _way)
	Icons.draw(self, &"arrow", Vector2.ZERO, ARROW_SIZE * _arrow * _size)
	draw_set_transform(Vector2.ZERO)
	var middle := Vector2(0, -0.12).rotated(turn) * radius
	Icons.draw(self, _kind, middle, radius * 0.5)


## Kde řada je, měřeno od místa pro bublinu.
func row_area() -> Rect2:
	var shown := Vector2(ROW_STEP * _total + 12.0, ROW_HIGH) * _size
	return Rect2(Vector2(0, -ROW_UP) - shown / 2.0, shown)


func _draw_row() -> void:
	var paper := StyleBoxFlat.new()
	paper.bg_color = ROW_PAPER
	paper.set_corner_radius_all(int(ROW_HIGH * _size / 2.0))
	draw_style_box(paper, row_area())
	for i in _total:
		var at := Vector2((i - (_total - 1) / 2.0) * ROW_STEP * _size, -ROW_UP)
		Icons.draw(self, _kind, at, ROW_SIZE * _size, Color.WHITE if i < _done else PALE)
