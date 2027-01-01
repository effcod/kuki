class_name AdviceGlow
extends CanvasLayer
## Záře stop rady nad vrstvou Daylight. Ta za šera a v přítmí obarví všechno stejně, stopy by v ní
## pohasly a na písku splynuly se zemí.

## Přes trávu a zvířata stopa jen prosvítá.
const STRONGEST := 0.75
## Od jakého ztmavení svítí naplno.
const FULL_AT := 0.35

var _shines: Array[Polygon2D] = []


func _ready() -> void:
	layer = 0


## dimmed je, o kolik je okolí tmavší než ve dne, od 0.0 do 1.0.
func light_up(steps: Array[Sprite3D], dimmed: float) -> void:
	var strength := STRONGEST * clampf(dimmed / FULL_AT, 0.0, 1.0)
	visible = strength > 0.0
	if not visible:
		return
	for i in steps.size():
		if i == _shines.size():
			_shines.append(_shine_of(steps[i]))
		_shines[i].visible = steps[i].is_visible_in_tree()
		if _shines[i].visible:
			_shines[i].polygon = _outline(steps[i])
			_shines[i].modulate = Color(steps[i].modulate, steps[i].modulate.a * strength)


func _shine_of(step: Sprite3D) -> Polygon2D:
	var shine := Polygon2D.new()
	var size := step.texture.get_size()
	shine.texture = step.texture
	shine.uv = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	add_child(shine)
	return shine


## Kde na obrazovce jsou rohy stopy, od levého horního.
func _outline(step: Sprite3D) -> PackedVector2Array:
	var camera := get_viewport().get_camera_3d()
	var half := step.texture.get_size() * step.pixel_size / 2.0
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, 1), Vector2.ONE, Vector2(1, -1), -Vector2.ONE]:
		var edge := corner * half
		corners.append(camera.unproject_position(step.to_global(Vector3(edge.x, edge.y, 0.0))))
	return corners
