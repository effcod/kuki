class_name StoneQuest
extends RefCounted
## Pod středním kamenem je dřívko. Kuřátko kámen hned neodvalí, každým pokusem ale zesílí.

const NEEDED := Tuning.STICK_STONE_PUSHES
const REACH := 0.3
const ROLL := 1.1

var tries: int = 0:
	set(value):
		tries = clampi(value, 0, NEEDED)
		solved = solved or tries == NEEDED
## Odvalený zůstane odvalený, i když se počet strčení v ladění později zvýší. Ukládá se zvlášť.
var solved: bool = false


func can_push(at: Vector2, radius: float, stone: ObstacleData) -> bool:
	return not solved and at.distance_to(stone.position) <= stone.radius + radius + REACH


func push() -> void:
	tries += 1
