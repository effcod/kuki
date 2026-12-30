class_name FallenLog
extends RefCounted
## Kláda, která zavalila dutý strom. Kuřátka s ní nehnou, dokud ji někdo neodtáhne.
## Potom leží vedle vchodu a nepřekáží.

## Skutek: kuřátko už ví, že kládu samo neodvalí.
const TRIED := &"log_tried"
const PARTS: Array[float] = [-1.0, 0.0, 1.0]
const RADIUS := 0.6
const REACH := 0.3
const PUSH_SECONDS := 1.6
## Kde se dá o kládu zepředu opřít: posuny od jejího středu.
const PLACES: Array[Vector2] = [Vector2(-0.7, 1.02), Vector2(0.6, 1.02), Vector2(1.5, 1.0)]
## O kolik ji vlk odtáhne: podél kmene, šikmo dolů ke kameře.
const AWAY := Vector2(-2.6, 1.2)

## Kudy se přes kládu neprojde.
var obstacles: Array[ObstacleData] = []
var _at: Vector2
## Jakou část cesty od vchodu má za sebou.
var _dragged: float = 0.0


func _init(at: Vector2) -> void:
	_at = at
	for part in PARTS:
		obstacles.append(ObstacleData.create(&"log", at + Vector2(part, 0), RADIUS))


## Vchod do stromu je zavalený.
func is_there() -> bool:
	return _dragged < 1.0


## Někdo ji odtáhl a vchod je volný.
func remove() -> void:
	drag(1.0)


## Posune kládu po zemi, share je celkový díl cesty od vchodu.
func drag(share: float) -> void:
	_dragged = share
	for i in PARTS.size():
		obstacles[i].position = _at + Vector2(PARTS[i], 0) + offset()


## Jak daleko je od místa, kde zavalila vchod.
func offset() -> Vector2:
	return AWAY * _dragged


func is_by(chick: Character) -> bool:
	if not is_there():
		return false
	return obstacles.any(
		func(part: ObstacleData) -> bool:
			var limit := part.radius + chick.data.radius + REACH
			return chick.position.distance_to(part.position) <= limit
	)


## Kuřátko se do klády opře. V target je místo vedle něj, kde mu pomáhá druhé, viz Friend.
func push(chick: Character, priority: int) -> Intent:
	chick.look_at(Vector2(clampf(chick.position.x, _at.x - 1.0, _at.x + 1.0), _at.y))
	var intent := Intent.new(&"push", priority, PUSH_SECONDS)
	var nearest := INF
	for place in PLACES:
		var gap := chick.position.distance_to(_at + place)
		if gap >= Friend.CLOSEST and gap < nearest:
			nearest = gap
			intent.target = _at + place
	return intent
