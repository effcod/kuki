class_name WolfWalk
extends LedAnimal
## Jak volný vlk chodí: kde u kuřátka stojí, kudy k němu běží, jak mu jde z cesty a kam mu
## odběhne z očí. Co zrovna dělá a kdy se kam vydá, rozhoduje FreeWolf.
## Další zvíře to není. Vede stejného vlka jako FreeWolf a z LedAnimal dědí jen to, jak se začíná
## a pozná činnost, protože při běhu a čekání ji mění.

## Do pěti vteřin musí být u kuřátka, i kdyby před ním hráč utíkal.
const ARRIVES_IN := 3.0
const RUN_SPEED := 6.0
const TOP_SPEED := 11.0
const TROT_SPEED := 3.6
## Jak často smí hledat cestu a za jak dlouho uhne, když kuřátko zakrývá.
const LOOKS_EVERY := 0.4
const PATIENCE := 0.8
## Kde u kuřátka stojí.
const BESIDE: Array[float] = [1.8, 2.2, 2.7]
const TOO_CLOSE := 1.15
## Jak daleko stranou od rampy a dveří čeká a o kolik smí být kuřátko blíž ke kameře.
const DOORWAY := 2.0
const BEHIND := 0.5
const WAYS := 16
## Kudy před kuřátkem neběhá, když nemusí.
const IN_FRONT := Vector2(0, 0.9)
const IN_FRONT_RADIUS := 0.4
## Síť, ve které hledá místo za okrajem obrazovky, a kolik cest nejvýš zkusí.
const GRID := 1.5
const MOST_WAYS := 3
## O kolik dál raději poběží, než aby přiběhl shora nebo zdola.
const ACROSS := 1.2

var _friend: Character
var _level: Level
var _path: PathWalk
var _walkable: Walkable
var _speed: float = RUN_SPEED
var _until_look: float = 0.0
var _hides_for: float = 0.0
## Komu dává píšťalku, tomu smí stát před očima.
var _may_face: bool = false


func _init(wolf: Character, chick: Character, friend: Character) -> void:
	character = wolf
	_chick = chick
	_friend = friend


## Hráč je na jiné mapě. Jak rychle vlk běžel, to platí dál.
func enter(level: Level) -> void:
	_level = level
	_walkable = Walkable.new(level.map, false)
	_path = PathWalk.new(character, level.map, FreeWolf.RADIUS)


## Vlk začal dělat něco jiného.
func start_over(may_face: bool) -> void:
	_until_look = 0.0
	_hides_for = 0.0
	_may_face = may_face


func stop() -> void:
	_path.stop()


func is_going() -> bool:
	return _path.is_going()


## Čas do dalšího hledání cesty běží, i když vlk stojí.
func tick(delta: float) -> void:
	_until_look -= delta


## Jde ke kuřátku. Hráč se hýbe, cestu proto každou chvíli najde znovu.
func follow(delta: float, is_hurrying: bool) -> void:
	if _until_look <= 0.0 and (_chick.walking or not _path.is_going()):
		_look_for_way()
	if is_hurrying:
		run(delta)
	else:
		if _does(&"run") or _does(&"calm"):
			character.brain.stop()
		_path.tick(delta, TROT_SPEED)
	if not character.walking:
		wait()


## Rozběhne se ke kuřátku tak rychle, aby tam bylo včas.
func hurry() -> void:
	_look_for_way()
	_speed = clampf(_path.left() / ARRIVES_IN, RUN_SPEED, TOP_SPEED)


## Vydá se na místo place. Dál ho tam vede run().
func run_to(place: Vector2) -> void:
	_speed = RUN_SPEED
	_go(place)


func run(delta: float) -> void:
	if not _does(&"run"):
		_start(&"run")
	_path.tick(delta, _speed)


func wait() -> void:
	character.look_at(_chick.position)
	if not _does(&"calm"):
		_start(&"calm")


## Vydá se vedle stojícího kuřátka, když ho při radosti nebo s píšťalkou zakrývá. Jen když tam
## bude vidět, jinak by pobíhal pořád. Vrátí, jestli jde.
func make_room() -> bool:
	if _chick.walking or not is_in_way() or _until_look > 0.0:
		return false
	_look_for_way()
	_speed = RUN_SPEED
	if _covers(_path.goal()):
		_path.stop()
	return _path.is_going()


## Zakrývá kuřátko už moc dlouho?
func hides_too_long(delta: float) -> bool:
	_hides_for = _hides_for + delta if is_in_way() else 0.0
	return _hides_for > PATIENCE


## Je moc blízko běžícího medvěda.
func is_in_danger() -> bool:
	return _level.dangers.any(
		func(danger: ObstacleData) -> bool:
			return character.position.distance_to(danger.position) < danger.radius + FreeWolf.RADIUS
	)


## Uskočí, i když zrovna běží jinam. Medvěd ho tak nikdy nesrazí.
func step_aside(delta: float) -> void:
	var free := _walkable.move(character.position, Vector2.ZERO, FreeWolf.RADIUS, _walls(), true)
	character.position = character.position.move_toward(free, TOP_SPEED * delta)


## Jak daleko je od místa, kde se ke kuřátku připojí.
func gap() -> float:
	return character.position.distance_to(meeting_place())


## Stojí na kuřátku nebo ho zakrývá.
func is_in_way() -> bool:
	return _covers(character.position)


## Kde se ke kuřátku připojí. Do domečku se nevejde, počká přede dveřmi.
func meeting_place() -> Vector2:
	return _level.map.door if _level.map.is_on_home(_chick.position) else _chick.position


func _covers(place: Vector2) -> bool:
	var away := place - _chick.position
	return away.length() < TOO_CLOSE or (absf(away.x) < 1.2 and away.y > 0.0 and away.y < 2.6)


## Co mu kromě mapy stojí v cestě.
func _walls() -> Array[ObstacleData]:
	return _level.obstacles() + _level.dangers


func _look_for_way() -> void:
	_until_look = LOOKS_EVERY
	_hides_for = 0.0
	_go(beside())


## Stojící kuřátka oběhne, k jdoucím by se cesta měnila pořád.
func _go(place: Vector2) -> void:
	var extra := _walls()
	_path.stop()
	if not _chick.walking:
		var chicks: Array[ObstacleData] = []
		for other: Character in [_chick, _friend]:
			chicks.append(ObstacleData.create(&"chick", other.position, other.data.radius))
		# Radši proběhne za hráčovým kuřátkem než před ním, tam by ho zakryl.
		var front := ObstacleData.create(&"chick", _chick.position + IN_FRONT, IN_FRONT_RADIUS)
		if character.position.distance_to(front.position) > front.radius + FreeWolf.RADIUS:
			chicks.append(front)
		_path.go(place, extra + chicks)
	if not _path.is_going():
		_path.go(place, extra)


## Místo po boku kuřátka, kde nikomu nepřekáží a nezakrývá ho. Kdo je v domečku, na toho čeká
## vedle dveří. K tomu, kdo je ve vodě nebo na leknínu, se dobrodí.
func beside() -> Vector2:
	var center := meeting_place()
	var extra := _walls()
	var costs: Dictionary[Vector2, float] = {}
	var places: Array[Vector2] = []
	for far in BESIDE:
		for i in WAYS:
			var side := Vector2.from_angle(TAU * i / WAYS)
			var place := center + side * far
			costs[place] = _cost(place, side, far)
			places.append(place)
	places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return costs[a] < costs[b])
	# Nejraději na suchu, kde je na něj dost místa, jinak kdekoli, kam se vejde.
	for wades: bool in [false, true]:
		for radius: float in [character.data.radius, FreeWolf.RADIUS]:
			for place in places:
				if _walkable.is_free(place, radius, extra, wades):
					return place
	return _walkable.nearest_free(center, FreeWolf.RADIUS, extra)


func _cost(place: Vector2, side: Vector2, far: float) -> float:
	var cost := far + 0.25 * character.position.distance_to(place)
	var ahead := side.dot(_chick.facing)
	if _level.map.is_on_home(_chick.position):
		# Po rampě a dveřmi kuřátko teprve půjde.
		for step in _level.map.home_route:
			if step.y < place.y + BEHIND:
				cost += 4.0 * maxf(0.0, DOORWAY - absf(place.x - step.x))
		cost += 0.25 * absf(side.y) * far
	elif _chick.walking or _chick.leap.is_airborne():
		# Jdoucímu nesmí stát v cestě, radši jde za ním nebo nad ním.
		var aside := absf(side.cross(_chick.facing)) * far
		cost += 4.0 * maxf(0.0, 1.6 - aside) if ahead > -0.3 else 0.0
		cost += 2.0 * maxf(0.0, side.y) * far
	else:
		# Nad kuřátkem i pod ním by se jejich obrázky překrývaly.
		cost += 4.0 * maxf(0.0, 1.5 - absf(side.x) * far)
		cost += 1.5 * absf(side.y) * far
		if not _may_face:
			cost += 2.0 * maxf(0.0, ahead - 0.3)
	# Kdo teprve přibíhá, zastaví se u kuřátka na té straně, ze které běží.
	var to_friend := _friend.position - _chick.position
	var from_friend := place - _chick.position - to_friend.limit_length(Friend.STARTS)
	cost += 5.0 * maxf(0.0, 1.8 - Vector2(from_friend.x, from_friend.y * 0.6).length())
	if _chick.is_tapped():
		cost += 5.0 * maxf(0.0, 2.5 - place.distance_to(_chick.brain.current.target))
	return cost


## Nejbližší volné místo, které hráč nevidí. Raději po straně obrazovky, tam je vlk vidět nejdéle,
## a na té, kde je domov.
func out_of_sight(from: Vector2) -> Vector2:
	var map := _level.map
	var costs: Dictionary[Vector2, float] = {}
	var places: Array[Vector2] = []
	var half := Vector2i((map.half_size / GRID).floor())
	for x in range(-half.x, half.x + 1):
		for y in range(-half.y, half.y + 1):
			var place := Vector2(x, y) * GRID
			if not Sight.shows(map, _chick.position, place):
				var cost := ACROSS * absf(place.y - from.y) + 0.2 * place.distance_to(map.door)
				costs[place] = from.distance_to(place) + cost
				places.append(place)
	places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return costs[a] < costs[b])
	return _shortest_way(from, places, costs)


## Ze seřazených míst to, kam je to doopravdy nejblíž. Oklika kolem jezera umí být dlouhá.
func _shortest_way(
	from: Vector2, places: Array[Vector2], costs: Dictionary[Vector2, float]
) -> Vector2:
	var extra := _walls()
	var best := _level.map.door
	var lowest := INF
	var tried := 0
	for place in places:
		if tried == MOST_WAYS or costs[place] >= lowest:
			break
		if not _walkable.is_free(place, FreeWolf.RADIUS, extra):
			continue
		tried += 1
		var detour := _path.distance(from, place, extra) - from.distance_to(place)
		if costs[place] + detour < lowest:
			lowest = costs[place] + detour
			best = place
	return best
