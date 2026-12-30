class_name Senses
extends RefCounted
## Rozhodne, jestli postava událost vnímá.

## 1.0 je běžný sluch, 2.0 slyší dvakrát tak daleko.
var hearing: float


func _init(hearing_factor: float = 1.0) -> void:
	hearing = hearing_factor


func perceives(event: WorldEvent, own_position: Vector2) -> bool:
	return own_position.distance_to(event.position) <= event.loudness * hearing + 0.001
