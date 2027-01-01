class_name LedAnimal
extends RefCounted
## Zvíře, které nevede jen mozek z dat, ale vlastní kód: pavouk, medvěd a oba vlci. Společné mají
## jen to, jak se u nich začíná činnost a jak se pozná. Kdy a kudy jdou, má každý svoje.

const PRIORITY := 10

var character: Character
var _chick: Character


## Jak daleko je od kuřátka.
func distance() -> float:
	return character.position.distance_to(_chick.position)


func _does(what: StringName) -> bool:
	return character.brain.current != null and character.brain.current.kind == what


func _start(what: StringName, seconds: float = INF, icon: StringName = &"") -> void:
	var intent := Intent.new(what, PRIORITY, seconds)
	intent.icon = icon
	character.brain.start(intent)
