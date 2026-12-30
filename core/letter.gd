class_name Letter
extends RefCounted
## Zelené pírko ve schránce u domečku. Přijde ráno po závěru hry a je pozvánkou na příště.

## Jméno věci i její ikony.
const FEATHER := &"feather_green"
const TAKEN := &"green_feather"
const FOUND := &"green_feather_found"
## Bublina s fotografií zmizela, příběh se uzavře obrazovkou ui/end_screen.gd. Jen jednou.
const ENDED := &"story_ended"
const MAILBOX := &"mailbox"
const REACH := 0.7

var at: Vector2 = Vector2.INF
var _chick: Character
var _near: float = 0.0


func _init(map: MapData, chick: Character) -> void:
	_chick = chick
	for obstacle in map.obstacles:
		if obstacle.kind == MAILBOX:
			at = obstacle.position
			_near = obstacle.radius + chick.data.radius + REACH


## Ve schránce něco je.
func is_waiting() -> bool:
	return _chick.deeds.has(Finale.SEEN) and not _chick.deeds.has(TAKEN)


func can_take() -> bool:
	return is_waiting() and _chick.position.distance_to(at) <= _near


func take() -> WorldEvent:
	_chick.remember(TAKEN)
	_chick.things.append(FEATHER)
	return WorldEvent.new(FOUND, _chick.position, 0.0, at)


## Dokud kuřátko fotografii ukazuje nebo dělá cokoli jiného, počká se.
func tick() -> Array[WorldEvent]:
	if not _chick.deeds.has(TAKEN) or _chick.deeds.has(ENDED):
		return []
	if _chick.brain.current != null or _chick.leap.is_airborne():
		return []
	_chick.remember(ENDED)
	return [WorldEvent.new(ENDED, _chick.position)]
