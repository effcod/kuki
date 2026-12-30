class_name WaterQuest
extends RefCounted
## První úkol: veverka má žízeň. Kuřátko jí v zobáčku nanosí vodu do korýtka.

const NEEDED := 3
const BOWL_REACH := 1.1
const SHORE_REACH := 0.45

var cups: int = 0
var solved: bool:
	get:
		return cups >= NEEDED

var _map: MapData


func _init(map: MapData) -> void:
	_map = map


## Co může kuřátko na tomhle místě s vodou udělat: nabrat, nalít, nebo nic.
func offer(at: Vector2, radius: float, carrying: bool) -> StringName:
	if solved:
		return &""
	if carrying:
		return &"pour" if at.distance_to(_map.bowl) <= BOWL_REACH else &""
	return &"drink" if _map.water_distance(at) <= radius + SHORE_REACH else &""


func pour() -> void:
	cups = mini(cups + 1, NEEDED)
