class_name Tufts
extends RefCounted
## Všechny trsy, kmeny a pařezy se žížalkou na jedné mapě: u kterého kuřátko stojí a jestli v něm
## žížalku vyhrabe.

var spots: Array[FoodSpot] = []
## Náhoda od 0.0 do 1.0, podle které kuřátko žížalku najde. Testy si nastaví vlastní.
var luck: Callable
var _chick: Character
## U kterého trsu se hrabání už nabízí. Zmizí až o ChickActions.DIG_STAYS dál.
var _near: FoodSpot


func _init(map: MapData, chick: Character, random: RandomNumberGenerator) -> void:
	_chick = chick
	luck = random.randf
	# Každý se zavrtí jindy, ať se nehýbe celá louka najednou.
	for place in map.tufts:
		spots.append(FoodSpot.new(place, float(spots.size()) / map.tufts.size()))
	for i in map.food_logs.size():
		spots.append(FoodSpot.new(map.food_logs[i], (i + 0.5) / map.food_logs.size(), true))


func grow() -> void:
	for spot in spots:
		spot.grow()


func tick(delta: float) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	for spot in spots:
		events.append_array(spot.tick(delta))
	_near = here()
	return events


## Je na tomhle místě trs, kmen nebo pařez?
func is_at(place: Vector2) -> bool:
	return spots.any(func(spot: FoodSpot) -> bool: return spot.position == place)


## Nejbližší trs se žížalkou, do kterého odtud kuřátko dosáhne, jinak null.
func here() -> FoodSpot:
	var best: FoodSpot = null
	var at := _chick.position
	for spot in spots:
		var reach := FoodSpot.REACH + _chick.data.radius
		reach += ChickActions.DIG_STAYS if spot == _near else 0.0
		if not spot.is_by(at, reach):
			continue
		if best == null or at.distance_to(spot.position) < at.distance_to(best.position):
			best = spot
	return best


func dig() -> WorldEvent:
	var spot := here()
	var chance: float = luck.call()
	var kind := &"bark_peeled" if spot.is_log else &"tuft_raked"
	if spot.dig(chance):
		kind = &"rainbow_worm_found" if spot.is_rainbow else &"worm_found"
		if spot.is_rainbow:
			_chick.energy.eat_rainbow()
	return WorldEvent.new(kind, _chick.position, 0.0, spot.position)
