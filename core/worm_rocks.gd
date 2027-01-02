class_name WormRocks
extends RefCounted
## Kameny, pod kterými může být duhová žížalka. Na louce leží pořád stejně, v dalších levelech je
## každá nová hra rozloží jinak. Co je s nimi hotové, zůstane ve skutcích kuřátka.
## Kolikrát kuřátko do kamene strčilo, vydrží jen do příštího načtení hry.

## Skutky: který kámen a na které ze svých míst se odvalil, která žížalka je snědená
## a pod kterým kamenem žádná nebyla. Jak se který jmenuje, viz _name_of().
const ROLLED := "rock_%s_rolled_%d"
const EATEN := "rock_%s_eaten"
const EMPTY := "rock_%s_empty"
## Kolik rán už prázdný důlek zarůstá, a že zarostl. Zarostlý zůstane, i když se počet rán v ladění
## zvýší. U každého důlku je nejvýš jeden z těchhle skutků, GONE nahradí i EATEN a EMPTY.
const GROWING := "rock_%s_growing_%d"
const GONE := "rock_%s_gone"
const REACH := 0.3
const WORM_REACH := 1.25
## Mezi kuřátkem, dřívkem a místem, kam se kámen skutálí, zůstane aspoň tohle.
const GAP := 0.1
## Tolik smí valící se kámen přes kuřátko přesáhnout. Víc by vypadalo, že ho přejel.
const GRAZES := 0.3
## Tolik místa zůstane mezi dvěma kameny, ať se odvalí kamkoli. Projde jím kuřátko i vlk.
const ROOM := 1.05

## Náhoda od 0.0 do 1.0, podle které se snědená žížalka ráno vrátí. Testy si nastaví vlastní.
static var returns_dice: Callable = randf

var rocks: Array[RockData] = []
## Kde právě jsou. Pořadí je stejné jako v rocks.
var places: Array[ObstacleData] = []
var tries: Array[int] = []
## Náhoda od 0.0 do 1.0. Testy si nastaví vlastní.
var luck: Callable = randf
var _map: MapData
var _chick: Character
var _chance: float
## Jak se kameny jmenují ve skutcích.
var _names: Array[String] = []


## Mapa musí být vlastní kopie levelu, viz copy_of(). Odvalené kameny se v ní posunou.
func _init(map: MapData, chick: Character) -> void:
	_map = map
	_chick = chick
	_chance = chick.rules.rock_worm_chance
	for obstacle in map.obstacles:
		if obstacle is RockData:
			_names.append(_name_of(obstacle as RockData))
			rocks.append(obstacle as RockData)
			places.append(obstacle)
			tries.append(0)


## Mapa se načítá jednou pro všechny hry. Než se v ní něco posune, musí mít level svou.
## Podle čísla hry seed_number na ní leží kameny, se stejným číslem vždycky stejně.
static func copy_of(map: MapData, seed_number: int) -> MapData:
	var copy: MapData = map.duplicate()
	copy.obstacles = map.obstacles.duplicate()
	for rock in _scattered(map, seed_number):
		copy.obstacles.append(rock)
	copy.set_path_cache(map.resource_path)
	return copy


## Je to kámen, který v každé hře leží jinde?
static func is_scattered(map: MapData, thing: ObstacleData) -> bool:
	return thing is RockData and map.rocks.has(thing as RockData)


## Mapa bez těchhle kamenů. Rostliny se podle ní sázejí ve všech hrách stejně.
static func map_without(map: MapData) -> MapData:
	if map.rocks.is_empty():
		return map
	var bare: MapData = map.duplicate()
	bare.obstacles = map.obstacles.filter(
		func(thing: ObstacleData) -> bool: return not is_scattered(map, thing)
	)
	return bare


## Náhodně vybraná místa z mapy, na kterých si kameny navzájem nepřekážejí.
static func _scattered(map: MapData, seed_number: int) -> Array[RockData]:
	var random := RandomNumberGenerator.new()
	random.seed = seed_number + map.resource_path.hash()
	var free := map.rocks.duplicate()
	var lying: Array[RockData] = []
	while lying.size() < map.rocks_lying and not free.is_empty():
		var rock: RockData = free.pop_at(random.randi_range(0, free.size() - 1))
		if lying.all(func(other: RockData) -> bool: return rock.leaves_room_for(other, ROOM)):
			lying.append(rock)
	return lying


## Ráno prázdné důlky zarůstají a pod některé kameny se vrátí snědená žížalka. Stačí k tomu skutky,
## levely s kameny nemusí být otevřené. Kde žádná nebyla, tam ani ráno není.
static func grow_back(chick: Character) -> void:
	for deed: StringName in chick.deeds.duplicate():
		var is_eaten := deed.match(EATEN % "*")
		if not is_eaten and not deed.match(EMPTY % "*"):
			continue
		var rock := deed.trim_prefix("rock_").trim_suffix("_eaten").trim_suffix("_empty")
		var mornings := _mornings(chick.deeds, rock)
		chick.deeds.erase(StringName(GROWING % [rock, mornings]))
		mornings += 1
		if mornings >= Tuning.HOLE_GONE_AFTER_DAYS:
			chick.deeds.erase(deed)
			chick.remember(StringName(GONE % rock))
		elif is_eaten and _returns():
			chick.deeds.erase(deed)
		else:
			chick.remember(StringName(GROWING % [rock, mornings]))


static func _returns() -> bool:
	var chance: float = returns_dice.call()
	return chance < Tuning.RAINBOW_RETURNS_CHANCE


## Kolik rán už důlek po kameni rock zarůstá.
static func _mornings(deeds: Array[StringName], rock: String) -> int:
	var growing := (GROWING % [rock, 0]).trim_suffix("0")
	for deed in deeds:
		if deed.begins_with(growing):
			return deed.trim_prefix(growing).to_int()
	return 0


## Kolikrát se do kamene musí strčit. Záleží na jeho velikosti.
static func needed(rock: RockData) -> int:
	if rock.radius < Tuning.SMALL_ROCK_BELOW:
		return Tuning.SMALL_ROCK_PUSHES
	if rock.radius < Tuning.MEDIUM_ROCK_BELOW:
		return Tuning.MEDIUM_ROCK_PUSHES
	return Tuning.BIG_ROCK_PUSHES


## Vrátí kameny tam, kam se podle skutků odvalily.
func restore(deeds: Array[StringName]) -> void:
	for i in rocks.size():
		for way in rocks[i].rolls_to.size():
			if deeds.has(StringName(ROLLED % [_names[i], way])):
				_place(i, rocks[i].rolls_to[way])


func is_rolled(index: int) -> bool:
	return places[index] != rocks[index]


func is_worm_out(index: int) -> bool:
	if not is_rolled(index):
		return false
	return [EATEN, EMPTY, GONE].all(
		func(deed: String) -> bool: return not _chick.deeds.has(StringName(deed % _names[index]))
	)


## Kolik z důlku po kameni zbývá: 1.0 je celý, 0.0 žádný není.
func hole_left(index: int) -> float:
	if not is_rolled(index) or _chick.deeds.has(StringName(GONE % _names[index])):
		return 0.0
	var grown := float(_mornings(_chick.deeds, _names[index])) / Tuning.HOLE_GONE_AFTER_DAYS
	return maxf(0.0, 1.0 - grown)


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


## Kámen, u kterého kuřátko stojí, by se tudy mohl skutálet na něčí hlavu.
func would_hit(place: Vector2, radius: float) -> bool:
	var index := rock_here()
	if index < 0:
		return false
	var limit := rocks[index].radius + radius
	for to in rocks[index].rolls_to:
		if place.distance_to(to) < limit + GAP:
			return true
	return false


## Žížalka, na kterou odtud kuřátko dosáhne. -1 je žádná.
func worm_here() -> int:
	for i in rocks.size():
		if is_worm_out(i) and _chick.position.distance_to(rocks[i].worm) <= WORM_REACH:
			return i
	return -1


## Kolik strčení kámen potřebuje a kolik jich už dostal.
func pushes(index: int) -> Vector2i:
	return Vector2i(needed(rocks[index]), tries[index])


## Kámen se zakýve, při posledním strčení se odvalí a rozhodne se, jestli pod ním žížalka je.
## others jsou všichni, komu nesmí překážet.
func push(index: int, others: Array[ObstacleData], stick: Vector2) -> WorldEvent:
	var rock := rocks[index]
	var most := needed(rock)
	tries[index] = mini(tries[index] + 1, most)
	var way := _way_for(rock, others, stick) if tries[index] >= most else -1
	if way < 0:
		# Když je všude plno, zkusí to kuřátko za chvíli znovu.
		tries[index] = mini(tries[index], most - 1)
		return WorldEvent.new(&"stone_shaken", rock.position)
	_chick.remember(StringName(ROLLED % [_names[index], way]))
	_place(index, rock.rolls_to[way])
	var chance: float = luck.call()
	if chance < _chance:
		return WorldEvent.new(&"rock_rolled", _chick.position, 0.0, rock.position)
	_chick.remember(StringName(EMPTY % _names[index]))
	return WorldEvent.new(&"rock_empty", _chick.position, 0.0, rock.position)


func eat(index: int) -> WorldEvent:
	_chick.remember(StringName(EATEN % _names[index]))
	_chick.energy.eat_rainbow()
	return WorldEvent.new(&"rainbow_worm_found", _chick.position, 0.0, rocks[index].worm)


## Na louce je to pořadí na mapě, jinde jméno mapy a pořadí mezi všemi místy, kde kámen být může.
func _name_of(rock: RockData) -> String:
	var at := _map.rocks.find(rock)
	return str(rocks.size()) if at < 0 else "%s_%d" % [_map.id(), at]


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
