class_name FeatherRow
extends RefCounted
## Řádka bílých pírek nahoře: kolik jich kuřátko má, tolikrát za letu mávne. Kterým už mávlo, to
## do přistání zešedne. Kreslí ji Hud, kdo žádné nemá, nevidí nic.

const SIZE := 25.0
const STEP := 40.0
## Mezera za tím, co je v řadě před ní, a výška jejího středu.
const GAP := 34.0
const MIDDLE := 43.0
const USED := Color(0.42, 0.45, 0.52, 0.75)
## Jak rychle pírko šedne a rozsvěcí se a o kolik při tom povyroste.
const CHANGES := 5.0
const GROWS := 0.35
## Nové pírko vyroste nad kuřátkem a doletí na svoje místo.
const FLIES_FOR := 1.1
const FLIES_FROM := 0.35
const BIG := 62.0

var _count: int = 0
var _left: int = 0
## Jak moc které pírko svítí, od 0.0 do 1.0.
var _lit: Array[float] = []
var _from: Vector2
## Kolik letu má nové pírko za sebou, 1.0 znamená, že žádné neletí.
var _flown: float = 1.0


func show(count: int, left: int) -> void:
	_count = count
	_left = left


## Kuřátko právě jedno našlo. from je místo na obrazovce.
func arrive(from: Vector2) -> void:
	_from = from
	_flown = 0.0


func tick(delta: float) -> void:
	_flown = minf(1.0, _flown + delta / FLIES_FOR)
	_lit.resize(_count)
	for i in _count:
		_lit[i] = move_toward(_lit[i], 1.0 if _is_lit(i) else 0.0, delta * CHANGES)


## Kolik místa řádka zabere.
func width() -> float:
	return GAP + STEP * (_count - 1) + SIZE if _count > 0 else 0.0


func draw(canvas: CanvasItem, after: float) -> void:
	for i in _lit.size():
		if _flown < 1.0 and i == _count - 1:
			_draw_flying(canvas, _place(i, after))
			continue
		var size := SIZE * (1.0 + GROWS * sin(PI * _lit[i]))
		Icons.draw(
			canvas, &"white_feather", _place(i, after), size, USED.lerp(Color.WHITE, _lit[i])
		)


## Ubývají odzadu.
func _is_lit(index: int) -> bool:
	return index < _left


func _draw_flying(canvas: CanvasItem, to: Vector2) -> void:
	var way := smoothstep(FLIES_FROM, 1.0, _flown)
	var grown := smoothstep(0.0, FLIES_FROM, _flown)
	var at := _from.lerp(to, way) + Vector2(0, -60.0 * sin(PI * way) - 24.0 * grown * (1.0 - way))
	Icons.draw(canvas, &"white_feather", at, lerpf(lerpf(SIZE, BIG, grown), SIZE, way))


func _place(index: int, after: float) -> Vector2:
	return Vector2(after + GAP + STEP * index, MIDDLE)
