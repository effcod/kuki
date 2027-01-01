class_name AdviceWay
extends RefCounted
## Kudy se ke kroku příběhu opravdu jde: z domečku po rampě, po suchu kolem překážek a těch, kdo by
## kuřátku ublížili, a přes vodu z leknínu na leknín.

## Kolik místa nechá mezi sebou a tím, komu se vyhýbá, kdo už u něj stojí.
const SPARE := 0.1
## Cesta ke kameni nebo ke kládě končí kousek v nich. Kdo se zastaví o něco dřív, na ně už dosáhne.
const INTO := 0.25
const FEELS := 0.05

## Založení trvá pár milisekund, proto až když je potřeba.
var _finder: Pathfinder
var _map: MapData


## Celá cesta, od místa, kde kuřátko stojí, až k cíli.
func find(chick: Character, to: Vector2, level: Level) -> PackedVector2Array:
	var map := level.map
	var from := chick.position
	var found := PackedVector2Array([from])
	var is_in_home := map.is_in_home(to)
	if map.is_on_home(from):
		if is_in_home:
			return PackedVector2Array([from, to])
		found.append_array(_down_the_ramp(from, map))
		from = map.door
	var pads := _over_pads(from, to, level)
	var goal := map.door if is_in_home else to
	if pads.is_empty():
		found.append_array(_path(from, goal, chick, level))
	elif not _is_on(pads[0], from):
		# Na břeh k prvnímu leknínu, z něj už dál po nich.
		found.append_array(_path(from, pads[0], chick, level))
	for pad in pads:
		if found[-1] != pad and not _is_on(pad, from):
			found.append(pad)
	if is_in_home:
		found.append_array(map.home_route)
	return found


## Ven z domečku vede jen rampa.
func _down_the_ramp(from: Vector2, map: MapData) -> PackedVector2Array:
	var route := map.home_route.duplicate()
	route.reverse()
	var nearest := 0
	for i in route.size():
		if from.distance_to(route[i]) < from.distance_to(route[nearest]):
			nearest = i
	return PackedVector2Array(route.slice(nearest))


## Lekníny od toho, který je ke kuřátku nejblíž, až k cíli. Jde se jen po těch, co drží nad vodou.
## Prázdné, když cíl na leknínu není.
func _over_pads(from: Vector2, to: Vector2, level: Level) -> PackedVector2Array:
	var pads: Array[Vector2] = []
	for i in level.map.pads.size():
		var pad := Vector2(level.map.pads[i].x, level.map.pads[i].y)
		if pad.distance_to(to) < SPARE:
			pads.push_front(pad)
		elif level.song.is_solid(i):
			pads.append(pad)
	if pads.is_empty() or pads[0].distance_to(to) >= SPARE:
		return PackedVector2Array()
	# Od cíle zpátky. U každého leknínu zůstane, na který se z něj skočí dál.
	var next: Dictionary[Vector2, Vector2] = {pads[0]: pads[0]}
	var reached: Array[Vector2] = [pads[0]]
	var best := pads[0]
	for here in reached:
		if here.distance_to(from) < best.distance_to(from):
			best = here
		for pad in pads:
			if not next.has(pad) and pad.distance_to(here) <= FrogSong.LONGEST_HOP:
				next[pad] = here
				reached.append(pad)
	var row := PackedVector2Array([best])
	while row[-1] != pads[0]:
		row.append(next[row[-1]])
	return row


func _is_on(pad: Vector2, place: Vector2) -> bool:
	return pad.distance_to(place) <= MapData.PAD_RADIUS


func _path(from: Vector2, to: Vector2, chick: Character, level: Level) -> PackedVector2Array:
	if _map != level.map:
		_map = level.map
		_finder = Pathfinder.new(_map, chick.data.radius)
	var walls := level.obstacles()
	for foe in NextStep.foes(level, chick):
		# Kdo už u něj stojí, jde aspoň od něj, ne přes něj.
		var gap := minf(from.distance_to(foe.position), to.distance_to(foe.position))
		foe.radius = minf(foe.radius, gap - chick.data.radius - SPARE)
		if foe.radius > 0.0:
			walls.append(foe)
	var found := _finder.path(from, to, walls)
	if not found[-1].is_equal_approx(to):
		found.append(_up_to(found[-1], to, chick, walls))
	return found


## Od posledního volného místa rovně k věci, u které se něco dělá, až se jí kuřátko dotkne.
func _up_to(from: Vector2, to: Vector2, chick: Character, walls: Array[ObstacleData]) -> Vector2:
	var walkable := Walkable.new(_map)
	var at := from
	while at.distance_to(to) > FEELS:
		var next := at.move_toward(to, FEELS)
		if not walkable.is_free(next, chick.data.radius, walls):
			break
		at = next
	return at.move_toward(to, INTO)
