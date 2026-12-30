class_name NameTag
extends Control
## Jmenovka zvířete: jméno a pod ním menším písmem druh česky a anglicky.
## Na pár vteřin se ukáže u něj a vyhne se všemu, co by zakryla.

const SECONDS := 3.5
const FADE_SECONDS := 0.3
const FONT_SIZE := 38
const KIND_SIZE := 26
const HEIGHT := 82.0
## Kde jsou linky písma, měřeno od středu jmenovky.
const NAME_LINE := -4.0
const KIND_LINE := 28.0
const COLOR := Color("fff1d2")
const KIND_COLOR := Color("ffd98a")
## Mezera od bubliny, od nohou a od okraje obrazovky.
const GAP := 8.0
## Jak daleko od nápisu ještě sahá jeho obrys.
const OUTLINE := 8.0

var _text: String = ""
var _kind: String = ""
var _left: float = 0.0
## Jak dlouho je jmenovka vidět na současném místě.
var _age: float = 0.0
## Které z možných míst kolem zvířete teď má. Záporné znamená, že zatím žádné.
var _side: int = -1


func start(text: String, kind: String) -> void:
	_text = text
	_kind = kind
	_left = SECONDS
	_side = -1
	visible = false


## Ještě se neukázala, nikde pro ni nebylo volno.
func is_waiting() -> bool:
	return _left == SECONDS


func is_over() -> bool:
	return _left <= 0.0


## Místo na obrazovce, které nápis zabírá.
func area() -> Rect2:
	return _area_at(position)


## Ukáže jmenovku nad bublinou zvířete, a když tam není volno, vedle ní nebo pod nohama.
## Dokud je všude něco z taken, počká a čas jí neběží.
func show_by(bubble: Rect2, feet: Vector2, taken: Array[Rect2], delta: float) -> void:
	var half := _area_at(Vector2.ZERO).size / 2.0
	var middle := bubble.get_center()
	# Vedle bubliny u horního okraje obrazovky je jmenovka o kousek níž, aby se celá vešla.
	var beside := maxf(middle.y, half.y + GAP + 1.0)
	var places: Array[Vector2] = [
		Vector2(middle.x, bubble.position.y - half.y - GAP),
		Vector2(bubble.end.x + half.x + GAP, beside),
		Vector2(bubble.position.x - half.x - GAP, beside),
		Vector2(feet.x, feet.y + half.y + GAP),
	]
	if _side < 0 or not _is_free(places[_side], taken):
		_age = 0.0
		_side = places.find_custom(_is_free.bind(taken))
	visible = _side >= 0
	if not visible:
		return
	position = places[_side]
	_left -= delta
	_age += delta
	modulate.a = clampf(minf(_age, _left) / FADE_SECONDS, 0.0, 1.0)
	queue_redraw()


func _draw() -> void:
	Lettering.write(self, _text, Vector2(0, NAME_LINE), FONT_SIZE, COLOR)
	Lettering.write(self, _kind, Vector2(0, KIND_LINE), KIND_SIZE, KIND_COLOR)


func _area_at(at: Vector2) -> Rect2:
	var widest := maxf(Lettering.width(_text, FONT_SIZE), Lettering.width(_kind, KIND_SIZE))
	var wide := widest + 2.0 * OUTLINE
	return Rect2(at - Vector2(wide, HEIGHT) / 2.0, Vector2(wide, HEIGHT))


func _is_free(at: Vector2, taken: Array[Rect2]) -> bool:
	var wanted := _area_at(at)
	if not get_viewport_rect().grow(-GAP).encloses(wanted):
		return false
	return not taken.any(func(other: Rect2) -> bool: return other.intersects(wanted))
