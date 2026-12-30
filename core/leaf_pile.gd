class_name LeafPile
extends RefCounted
## Listí, které ucpává dutý kmen. Kuřátko ho vyhrabe a pod ním je kyprá hlína se žížalkami.

const RAKES_NEEDED := 3
const RADIUS := 0.6
const REACH := 0.6
const RUSTLE_EVERY := 5.0
const HEARD_TO := 9.0
## Za jak dlouho po odletu listí vykoukne první žížalka.
const PEEK_AFTER := 0.7

var position: Vector2
## Dokud listí leží, nejde jím projít.
var obstacle: ObstacleData
var is_gone: bool = false
var _rakes: int = 0
var _until_rustle: float = 1.5
var _until_peek: float = 0.0


func _init(at: Vector2) -> void:
	position = at
	obstacle = ObstacleData.create(&"leaves", at, RADIUS)


func is_by(at: Vector2, radius: float) -> bool:
	return not is_gone and at.distance_to(position) <= RADIUS + radius + REACH


## Kolik listí ještě zbývá, 1.0 až 0.0.
func left() -> float:
	return 0.0 if is_gone else 1.0 - float(_rakes) / RAKES_NEEDED


## Něco se v listí hýbe. Když je pryč, první žížalka vykoukne.
func tick(delta: float) -> Array[WorldEvent]:
	if is_gone:
		var is_waiting := _until_peek > 0.0
		_until_peek -= delta
		if is_waiting and _until_peek <= 0.0:
			return [WorldEvent.new(&"worm_peeked", position)]
		return []
	_until_rustle -= delta
	if _until_rustle > 0.0:
		return []
	_until_rustle = RUSTLE_EVERY
	return [WorldEvent.new(&"leaves_rustled", position, HEARD_TO)]


func rake(from: Vector2) -> Array[WorldEvent]:
	_rakes += 1
	_until_rustle = RUSTLE_EVERY
	var events: Array[WorldEvent] = [WorldEvent.new(&"leaves_raked", from, 0.0, position)]
	if _rakes >= RAKES_NEEDED:
		is_gone = true
		_until_peek = PEEK_AFTER
		events.append(WorldEvent.new(&"leaves_cleared", from, 0.0, position))
	return events
