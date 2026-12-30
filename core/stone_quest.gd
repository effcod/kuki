class_name StoneQuest
extends RefCounted
## Pod středním kamenem je dřívko. Kuřátko kámen hned neodvalí, každým pokusem ale zesílí.

const NEEDED := 8
const REACH := 0.3
const ROLL := 1.1

var tries: int = 0
var solved: bool:
	get:
		return tries >= NEEDED


func can_push(at: Vector2, radius: float, stone: ObstacleData) -> bool:
	return not solved and at.distance_to(stone.position) <= stone.radius + radius + REACH


func push() -> void:
	tries = mini(tries + 1, NEEDED)


## Jak moc se kámen při posledním pokusu pohnul, 0.0 až 1.0.
func progress() -> float:
	return float(tries) / NEEDED
