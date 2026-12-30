class_name FallenAcorns
extends Node3D
## Žaludy pod dubem u travnatého domečku. Kde leží, určuje MouseAcorns, tady padají a kutálí se.

const WIDTH := 0.3
## Střed žaludu leží nad zemí. Otáčí se kolem něj.
const UP := 0.13
const FALLS_FROM := 3.2
const FALL_SECONDS := 0.55
const ROLL_SECONDS := 0.7

var _sprites: Array[Sprite3D] = []
var _shown: PackedVector2Array = []


func refresh(places: PackedVector2Array) -> void:
	if _sprites.is_empty():
		_build(places)
	for i in places.size():
		if places[i] == _shown[i]:
			continue
		_sprites[i].visible = places[i].is_finite()
		if places[i].is_finite():
			_move(_sprites[i], _shown[i], places[i])
		_shown[i] = places[i]


func _build(places: PackedVector2Array) -> void:
	for i in places.size():
		var sprite := Picture.stand(self, "scenery/acorn", Vector2.ZERO, WIDTH)
		sprite.centered = true
		sprite.offset = Vector2.ZERO
		sprite.rotation.z = 0.7 - 0.6 * i
		sprite.visible = false
		_sprites.append(sprite)
		_shown.append(Vector2.INF)


func _move(sprite: Sprite3D, from: Vector2, to: Vector2) -> void:
	var end := Vector3(to.x, UP, to.y)
	var tween := sprite.create_tween()
	if not from.is_finite():
		sprite.position = end + Vector3(0, FALLS_FROM, 0)
		tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BOUNCE)
		tween.tween_property(sprite, "position", end, FALL_SECONDS)
		return
	var spin := from.distance_to(to) / UP * (-1.0 if to.x >= from.x else 1.0)
	tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD).set_parallel()
	tween.tween_property(sprite, "position", end, ROLL_SECONDS)
	tween.tween_property(sprite, "rotation:z", sprite.rotation.z + spin, ROLL_SECONDS)
