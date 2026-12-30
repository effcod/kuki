class_name Stick
extends RefCounted
## Dřívko, které zastaví padající oříšky. Leží pod středním kamenem, kuřátko ho nosí v zobáčku.

const REACH := 0.55

var position: Vector2
## Kámen je pryč, dá se vzít.
var is_free: bool = false
## Leží u stromu a čeká na veverku, kuřátko už ho nebere.
var is_given: bool = false


func _init(at: Vector2) -> void:
	position = at


func can_take(at: Vector2, radius: float) -> bool:
	return is_free and not is_given and at.distance_to(position) <= radius + REACH


func give(place: Vector2) -> void:
	is_given = true
	position = place
