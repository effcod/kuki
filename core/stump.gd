class_name Stump
extends RefCounted
## Dutý pařez, veverčina tajná skrýš. Otevře ho jen ona, srp si pak vytáhne kuřátko.

const REACH := 0.4

var is_open: bool = false
var sickle_taken: bool = false
var _map: MapData


func _init(map: MapData) -> void:
	_map = map


## Co tu může kuřátko udělat: zaťukat, vzít srp, nebo nic.
func offer(at: Vector2, radius: float) -> StringName:
	if sickle_taken or at.distance_to(_map.stump) > _map.stump_radius + radius + REACH:
		return &""
	return &"sickle" if is_open else &"knock"
