class_name Icons
extends RefCounted
## Ikony hry. Hra se hraje bez čtení, proto místo slov. Vyrábí je tools/make_icons.py.

const FOLDER := "res://assets/ui/%s.svg"

## Obrázek musí zůstat v paměti i po vykreslení, jinak se místo něj ukáže bílý čtverec.
static var _loaded: Dictionary[StringName, Texture2D] = {}


## Nakreslí ikonu se středem v at, size je polovina její šířky. Neznámou vynechá.
static func draw(
	canvas: CanvasItem, kind: StringName, at: Vector2, size: float, tint: Color = Color.WHITE
) -> void:
	if kind.is_empty() or size <= 0.0:
		return
	if not _loaded.has(kind):
		_loaded[kind] = load(FOLDER % kind)
	if _loaded[kind] == null:
		return
	var half := Vector2(size, size)
	canvas.draw_texture_rect(_loaded[kind], Rect2(at - half, half * 2.0), false, tint)
