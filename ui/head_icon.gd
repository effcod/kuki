class_name HeadIcon
extends Control
## Bublina s ikonou nad hlavou postavy, nebo řada ikon, která ukazuje postup.

const RADIUS := 46.0
const TOP := 45.0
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

var _kind: StringName = &""
var _size: float = 0.0
var _dodge: Vector2 = Vector2.ZERO
var _total: int = 0
var _done: int = 0


## taken jsou místa ukazatelů a tlačítek, těm se bublina vyhne.
func show_at(
	kind: StringName,
	at: Vector2,
	taken: Array[Rect2] = [],
	total: int = 0,
	done: int = 0,
	delta: float = get_process_delta_time()
) -> void:
	# Kousek nad horním okrajem se bublina přitáhne zpátky do obrazu.
	var place := Vector2(at.x, maxf(at.y, TOP)) if at.y > -HIDDEN_ABOVE else at
	var dodge := beside(place, taken, get_viewport_rect().size) - place
	var share := minf(1.0, delta * DODGE_SPEED)
	_dodge = _dodge.lerp(dodge, share) if visible and _size > 0.05 else dodge
	position = place + _dodge
	if not kind.is_empty():
		_kind = kind
		_total = total
	_done = done
	var wanted := 0.0 if kind.is_empty() else 1.0
	_size = lerpf(_size, wanted, minf(1.0, delta * 14.0))
	visible = _size > 0.05
	queue_redraw()


## Nejbližší místo na obrazovce, kde bublina nic z taken nezakrývá.
static func beside(at: Vector2, taken: Array[Rect2], screen: Vector2) -> Vector2:
	var walls: Array[Rect2] = []
	for other in taken:
		walls.append(other.grow(RADIUS))
	if not Rect2(Vector2.ZERO, screen).grow(RADIUS).has_point(at) or _is_free(at, walls):
		return at
	var columns: Array[float] = [at.x]
	var rows: Array[float] = [at.y]
	for wall in walls:
		columns.append_array([wall.position.x, wall.end.x])
		rows.append_array([wall.position.y, wall.end.y])
	var inside := Rect2(Vector2.ZERO, screen).grow(-TOP)
	var best := at
	var lowest := INF
	for x in columns:
		for y in rows:
			var place := Vector2(x, y)
			var cost := SIDEWAYS * absf(x - at.x) + absf(y - at.y)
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
	return Rect2(position, Vector2.ZERO).grow(RADIUS)


func _draw() -> void:
	if _total > 0:
		_draw_row()
		return
	var radius := RADIUS * _size
	Icons.draw(self, &"bubble", Vector2.ZERO, radius)
	Icons.draw(self, _kind, Vector2(0, -0.12) * radius, radius * 0.5)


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
