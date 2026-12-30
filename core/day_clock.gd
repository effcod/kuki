class_name DayClock
extends RefCounted
## Herní čas. Den začíná ránem (0.0), pak se stmívá a nakonec je noc.

const DUSK := 0.70
const NIGHT := 0.86

var day: int = 1
## Část dne od 0.0 (ráno) do 1.0 (další ráno).
var time: float = 0.0
var day_seconds: float


func _init(seconds: float = 240.0) -> void:
	day_seconds = seconds


func advance(delta: float) -> void:
	time += delta / day_seconds
	while time >= 1.0:
		time -= 1.0
		day += 1


func start_next_morning() -> void:
	day += 1
	time = 0.0


func is_dusk() -> bool:
	return time >= DUSK


func is_night() -> bool:
	return time >= NIGHT


## 0.0 = plné světlo, 1.0 = úplná tma. K ránu se zase rozednívá.
func darkness() -> float:
	return smoothstep(DUSK - 0.08, NIGHT, time) * (1.0 - smoothstep(0.95, 1.0, time))
