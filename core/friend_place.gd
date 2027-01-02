class_name FriendPlace
extends RefCounted
## Kde druhé kuřátko smí být: kam se vejde, kam dojde rovně, kde hráči překáží a kde je vedle něj
## nejlepší místo. Kdy tam půjde, rozhoduje Friend.

## Kolik směrů kolem hráče zkouší.
const WAYS := 16

## Hráč se brodí nebo letí nad vodou. Za ním se dá zůstat i v ní, jinak se musí na sucho.
var is_player_in_water: bool = false
var _chick: Character
var _player: Character
var _level: Level
var _walkable: Walkable
## Překážky, které dnes na mapě stojí navíc. Mění se, čtou se jednou za krok.
var _extra: Array[ObstacleData] = []


func _init(chick: Character, player: Character) -> void:
	_chick = chick
	_player = player


func enter(level: Level) -> void:
	_level = level
	_walkable = Walkable.new(level.map)


## avoids je všechno, čemu se vyhýbá navíc.
func look_around(avoids: Array[ObstacleData]) -> void:
	_extra = _level.obstacles() + avoids
	# Skok to nemění: kdo skáče mezi lekníny, na toho se čeká, a kdo vyskočí z vody, je v ní dál.
	if not _player.leap.is_airborne():
		is_player_in_water = is_over_water(_player.position)
	elif _player.leap.flying and is_over_water(_player.position):
		is_player_in_water = true


## Kam se dostane, když chce o motion dál. Voda ho nezastaví, přeletí ji.
func step(motion: Vector2) -> Vector2:
	return _walkable.move(_chick.position, motion, _chick.data.radius, _extra, true)


## Cesta kolem překážek, které teď vidí.
func path(finder: Pathfinder, to: Vector2) -> PackedVector2Array:
	return finder.path(_chick.position, to, _extra)


## Volné místo co nejblíž k place.
func free_from(place: Vector2) -> Vector2:
	return _walkable.nearest_free(place, _chick.data.radius, _extra)


## Dá se tam dojít rovně, nebo když over_water, i přeletět vodu.
func is_clear(from: Vector2, to: Vector2, over_water: bool) -> bool:
	var steps := ceili(from.distance_to(to) / Friend.CRUMB)
	for i in range(1, steps + 1):
		var place := from.lerp(to, float(i) / steps)
		if not _walkable.is_free(place, _chick.data.radius, _extra, over_water):
			return false
	return true


## Dá se tu stát: na suchu, v domečku nebo na leknínu.
func stands(place: Vector2) -> bool:
	var is_on_pad := _level.song.holds(place)
	return _walkable.is_free(place, _chick.data.radius, _extra, is_on_pad)


## Vejde se tam, třeba i nad vodou.
func fits(place: Vector2) -> bool:
	return _walkable.is_free(place, _chick.data.radius, _extra, true)


## Smí tu zůstat: stát, nebo být ve vodě či nad ní vedle hráče, který je v ní taky.
func stays(place: Vector2) -> bool:
	return stands(place) or (is_player_in_water and fits(place))


## Smí teď letět přes vodu? Za hráčem, který je v ní, a když už nad ní je, tak až na sucho.
func may_cross_water() -> bool:
	return is_player_in_water or is_over_water(_chick.position)


## Kde dosedne, když už hráč ve vodě není: nejradši vedle něj, jinak na nejbližším suchu.
func landing() -> Vector2:
	var place := near(_chick.position, Friend.BESIDE, false)
	return place if place.is_finite() else free_from(_chick.position)


## Kam přeletí k hráči, který čeká na leknínu a cesta po suchu k němu nevede. INF, když není kam.
func pad_by_player() -> Vector2:
	if not _level.song.holds(_player.position):
		return Vector2.INF
	return near(_chick.position, Friend.BESIDE, false, true)


func is_over_water(place: Vector2) -> bool:
	return not _level.map.is_dry(place, _chick.data.radius) and not _level.song.holds(place)


## Když kolem hráče není kam si stoupnout. Kde stojí hráč, je místo i pro něj, jen ne u medvěda,
## kterého drží vlk. Od toho si drží odstup.
func closest_to_player() -> Vector2:
	if stands(_player.position):
		return _player.position
	return free_from(_player.position)


## Překáželo by tam: hráči v cestě, v činnosti, a když už hráč chvíli stojí, i ve výhledu.
func is_in_way(place: Vector2, is_waiting: bool) -> bool:
	if _hides_target(place) or blocks_rock(place):
		return true
	var away := place - _player.position
	var ahead := away.normalized().dot(_player.facing)
	if _player.walking:
		return away.length() < Friend.CLOSEST or (away.length() < Friend.HURRIES and ahead > 0.75)
	return is_waiting and (away.length() < Friend.CLOSEST or absf(away.x) < 1.0 or ahead > 0.75)


## Zakrylo by to, na co se hráč při činnosti ovládané klepnutím musí dívat: splávek nebo prut,
## který k němu míří.
func _hides_target(place: Vector2) -> bool:
	if not _player.is_tapped():
		return false
	var target := _player.brain.current.target
	if (target.x - _player.position.x) * (place.x - _player.position.x) > 0.0:
		return true
	var away := place - target
	return absf(away.x) < Friend.HIDES.x and away.y > -Friend.CRUMB and away.y < Friend.HIDES.y


## Stojí tam, kam se má skutálet kámen, u kterého je hráč. Dokud by neuhnulo, neodvalil by se.
func blocks_rock(place: Vector2) -> bool:
	return _level.rocks.would_hit(place, _chick.data.radius)


## Volné místo kousek od hráče, kam se odněkud dá dojít rovně. Nejlepší je po jeho boku,
## a když kolem něj prochází, tak vedle místa, kde bude za chvíli. To smí i přes vodu, stejně jako
## když už nad ní je nebo když flies.
func near(from: Vector2, distances: Array[float], is_passing: bool, flies: bool = false) -> Vector2:
	var places: Array[Vector2] = []
	var costs: Dictionary[Vector2, float] = {}
	var center := _player.position
	if is_passing:
		center += _player.facing * Friend.STOPS
	for distance in distances:
		for i in WAYS:
			var side := Vector2.from_angle(TAU * i / WAYS)
			var place := center + side * distance
			var nearest := Geometry2D.get_closest_point_to_segment(_player.position, from, place)
			var passes := nearest.distance_to(_player.position) < Friend.CLOSEST - 0.2
			var cost := _chick.position.distance_to(place) + (2.0 if passes else 0.0)
			if is_passing:
				var from_way := absf(side.cross(_player.facing)) * distance
				cost += 9.0 * maxf(0.0, Friend.CLOSEST - from_way)
			else:
				cost = 0.3 * cost + distance + 3.0 * maxf(0.0, 1.0 - absf(side.x) * distance)
				cost += 4.0 * maxf(0.0, side.dot(_player.facing) - 0.3)
			if _hides_target(place) or blocks_rock(place):
				cost += 9.0
			costs[place] = cost
			places.append(place)
	places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return costs[a] < costs[b])
	var over_water := is_passing or flies or may_cross_water()
	for place in places:
		if stays(place) and is_clear(from, place, over_water):
			return place
	return Vector2.INF
