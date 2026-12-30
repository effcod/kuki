class_name WorldEvent
extends RefCounted
## Něco se stalo: co, kde a jak daleko je to znát.

var kind: StringName
var position: Vector2
## Do jaké vzdálenosti událost vnímá postava s běžným sluchem.
var loudness: float
## Kam událost upozorňuje. Obvykle místo, kde se stala.
var target: Vector2


func _init(
	event_kind: StringName, at: Vector2, audible_to: float = 0.0, points_to: Vector2 = Vector2.INF
) -> void:
	kind = event_kind
	position = at
	loudness = audible_to
	target = points_to if points_to.is_finite() else at
