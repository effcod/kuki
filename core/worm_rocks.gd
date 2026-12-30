class_name WormRocks
extends RefCounted
## Kameny, pod kterými může být duhová žížalka. Co je s nimi hotové, zůstane ve skutcích kuřátka.
## Kolikrát kuřátko do kamene strčilo, vydrží jen do příštího načtení hry.

## Skutky: kolikátý kámen a na které ze svých míst se odvalil, kolikátá žížalka je snědená
## a pod kolikátým kamenem žádná nebyla.
const ROLLED := "rock_%d_rolled_%d"
const EATEN := "rock_%d_eaten"
const EMPTY := "rock_%d_empty"
const REACH := 0.3
const WORM_REACH := 1.25
## Mezi kuřátkem, dřívkem a místem, kam se kámen skutálí, zůstane aspoň tohle.
const GAP := 0.1
## Tolik smí valící se kámen přes kuřátko přesáhnout. Víc by vypadalo, že ho přejel.
const GRAZES := 0.3

var rocks: Array[RockData] = []
## Kde právě jsou. Pořadí je stejné jako v rocks.
var places: Array[ObstacleData] = []
var tries: Array[int] = []
## Náhoda od 0.0 do 1.0. Testy si nastaví vlastní.
var luck: Callable = randf
var _map: MapData
var _chick: Character
var _needed: int
var _chance: float
var _walkable: Walkable


## Mapa musí být vlastní kopie levelu, viz copy_of(). Kameny z ní zmizí a jsou v places.
func _init(map: MapData, chick: Character) -> void:
	_map = map
	_chick = chick
	_needed = (chick.data as ChickData).rock_pushes
	_chance = (chick.data as ChickData).rock_worm_chance
	_walkable = Walkable.new(map, false)
	for obstacle in map.obstacles:
		if obstacle is RockData:
			rocks.append(obstacle as RockData)
			places.append(obstacle)
			tries.append(0)


## Mapa se načítá jednou pro všechny hry. Než se v ní něco posune, musí mít level svou.
static func copy_of(map: MapData) -> MapData:
	var copy: MapData = map.duplicate()
	copy.obstacles = map.obstacles.duplicate()
	copy.set_path_cache(map.resource_path)
	return copy


## Vrátí kameny tam, kam se podle skutků odvalily. Při načítání je kuřátko ještě nemá.
func restore(deeds: Array[StringName]) -> void:
	for i in rocks.size():
		for way in rocks[i].rolls_to.size():
			if deeds.has(StringName(ROLLED % [i, way])):
				_place(i, rocks[i].rolls_to[way])


func is_rolled(index: int) -> bool:
	return places[index] != rocks[index]


func is_worm_out(index: int) -> bool:
	var deeds := _chick.deeds
	var is_empty := deeds.has(StringName(EMPTY % index))
	return is_rolled(index) and not is_empty and not deeds.has(StringName(EATEN % index))


## Neodvalený kámen, do kterého kuřátko z místa, kde stojí, dosáhne. -1 je žádný.
func rock_here() -> int:
	var best := -1
	var nearest := _chick.data.radius + REACH
	for i in rocks.size():
		var gap := _chick.position.distance_to(rocks[i].position) - rocks[i].radius
		if not is_rolled(i) and gap <= nearest:
			best = i
			nearest = gap
	return best


## Žížalka, na kterou odtud kuřátko dosáhne. -1 je žádná.
func worm_here() -> int:
	for i in rocks.size():
		if is_worm_out(i) and _chick.position.distance_to(rocks[i].worm) <= WORM_REACH:
			return i
	return -1


## Kolik strčení kámen potřebuje a kolik jich už dostal.
func pushes(index: int) -> Vector2i:
	return Vector2i(_needed, tries[index])


## Kámen se zakýve, při posledním strčení se odvalí a rozhodne se, jestli pod ním žížalka je.
## others jsou všichni, komu nesmí překážet.
func push(index: int, others: Array[ObstacleData], stick: Vector2) -> WorldEvent:
	var rock := rocks[index]
	tries[index] = mini(tries[index] + 1, _needed)
	var way := _way_for(rock, others, stick) if tries[index] >= _needed else -1
	if way < 0:
		# Když je všude plno, zkusí to kuřátko za chvíli znovu.
		tries[index] = mini(tries[index], _needed - 1)
		return WorldEvent.new(&"stone_shaken", rock.position)
	_chick.remember(StringName(ROLLED % [index, way]))
	_place(index, rock.rolls_to[way])
	var chance: float = luck.call()
	if chance < _chance:
		return WorldEvent.new(&"rock_rolled", _chick.position, 0.0, rock.position)
	_chick.remember(StringName(EMPTY % index))
	return WorldEvent.new(&"rock_empty", _chick.position, 0.0, rock.position)


func eat(index: int) -> WorldEvent:
	_chick.remember(StringName(EATEN % index))
	_chick.energy.eat_rainbow()
	return WorldEvent.new(&"rainbow_worm_found", _chick.position, 0.0, rocks[index].worm)


func _place(index: int, at: Vector2) -> void:
	var moved := ObstacleData.create(rocks[index].kind, at, rocks[index].radius)
	_map.obstacles[_map.obstacles.find(places[index])] = moved
	places[index] = moved


## Které místo je nejvíc ve směru strčení a volné. -1, když žádné.
func _way_for(rock: RockData, others: Array[ObstacleData], stick: Vector2) -> int:
	var pushed := _chick.position.direction_to(rock.position)
	var best := -1
	var straightest := -INF
	for i in rock.rolls_to.size():
		var to := rock.rolls_to[i]
		var share := pushed.dot(rock.position.direction_to(to))
		if share > straightest and _can_roll(rock, to, others, stick):
			best = i
			straightest = share
	return best


func _can_roll(rock: RockData, to: Vector2, others: Array[ObstacleData], stick: Vector2) -> bool:
	var me := _chick.position
	var limit := rock.radius + _chick.data.radius
	var nearest := Geometry2D.get_closest_point_to_segment(me, rock.position, to)
	if me.distance_to(to) < limit + GAP or me.distance_to(nearest) < limit - GRAZES:
		return false
	if stick.is_finite() and stick.distance_to(to) < limit + GAP:
		return false
	return others.all(
		func(other: ObstacleData) -> bool:
			return other.position.distance_to(to) >= other.radius + rock.radius
	)
