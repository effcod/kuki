class_name DugGround
extends RefCounted
## Všechna hnědá místa na jedné mapě a hledání žížalek v nich. Neukládají se.

## Kuřátko hráblo a nic nenašlo. Target je střed místa. Nález hlásí worm_found
## nebo rainbow_worm_found, target je zase střed místa, viz spot_at().
const DUG := &"grass_dug"
## Dvě místa se nepřekrývají. Kdo stojí takhle blízko, hrabe v tom, které už tu je.
const REACH := Tuning.DUG_RADIUS * 2.0

## Od nejstaršího. Zarostlá místa ze seznamu zmizí.
var spots: Array[DugSpot] = []
## Náhoda od 0.0 do 1.0, podle které kuřátko žížalku najde. Testy si nastaví vlastní.
var luck: Callable


func _init(random: RandomNumberGenerator) -> void:
	luck = random.randf


func tick(delta: float) -> void:
	for spot in spots:
		spot.tick(delta)
	spots = spots.filter(func(spot: DugSpot) -> bool: return spot.overgrown < 1.0)


## Místo se středem přesně v place, jinak null. Podle něj se pozná, že nález byl v trávě a ne
## u kmene nebo pod kamenem.
func spot_at(place: Vector2) -> DugSpot:
	for spot in spots:
		if spot.position == place:
			return spot
	return null


## Nejbližší hnědé místo, na které se z at dosáhne, jinak null.
func near(at: Vector2) -> DugSpot:
	var best: DugSpot = null
	var nearest := REACH
	for spot in spots:
		var gap := at.distance_to(spot.position)
		if gap < nearest:
			nearest = gap
			best = spot
	return best


## Kolik místa v zelené trávě zbývá na mapě level kolem hnědé půdy se středem v at, viz
## MapData.grass_room(). Záporné číslo znamená, že se tu hrabat nedá. Ani na místě, ze kterého už je
## žížalka venku, dokud nezaroste, a u postele, tam se spí.
func room(level: Level, at: Vector2) -> float:
	var left := level.map.grass_room(at)
	for thing in level.obstacles():
		left = minf(left, at.distance_to(thing.position) - thing.radius - Tuning.DUG_RADIUS)
	for place in level.map.places:
		if place in [WebLevel.BED, ForestLevel.BED] or place.begins_with(Bear.BURROW):
			left = minf(left, at.distance_to(level.map.places[place]) - Night.BED_REACH)
	var spot := near(at)
	if spot == null or spot.is_empty:
		for other in spots:
			if other.is_empty:
				left = minf(left, at.distance_to(other.position) - REACH)
	return left


## Kuřátko, které stojí v at, jednou hrábne.
func dig(at: Vector2) -> WorldEvent:
	var spot := near(at)
	if spot == null:
		return _open(at)
	var chance: float = luck.call()
	spot.dig(chance < Tuning.DUG_WORM_CHANCE)
	if not spot.is_empty:
		return WorldEvent.new(DUG, at, 0.0, spot.position)
	var kind := &"rainbow_worm_found" if FoodSpot.is_next_rainbow() else &"worm_found"
	return WorldEvent.new(kind, at, 0.0, spot.position)


## Nejstarší místa začnou zarůstat, když by jich bylo moc. Než zarostou, je jich o něco víc.
## Hrábnutí zarůstající místo zase otevře, přebývat jich proto může víc než jedno.
func _open(at: Vector2) -> WorldEvent:
	var open: Array[DugSpot] = spots.filter(
		func(spot: DugSpot) -> bool: return not spot.is_overgrowing()
	)
	for i in open.size() - Tuning.DUG_SPOTS_MAX + 1:
		open[i].overgrow()
	spots.append(DugSpot.new(at))
	return WorldEvent.new(DUG, at)
