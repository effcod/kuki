class_name SpiderDen
extends RefCounted
## Pavouk, který už bydlí v pelíšku. Když k němu kuřátko přijde moc blízko, buď ustoupí stranou
## a vrátí se, až kuřátko odejde, nebo na něj rovnou vyrazí, kouše a kus cesty ho honí.
## Co z toho, říká DifficultyData.

const PRIORITY := 10
const SPEED := 1.6
## Odkud ho kuřátko vzbudí.
const WAKES_AT := 2.6
const GETS_UP_FOR := 0.6
## Jak daleko od pelíšku ustoupí, z kolika směrů vybírá a odkud už mu kuřátko nevadí.
const ASIDE := 2.4
const WAYS := 16
const GONE_AT := 4.0
## Kolem místa, kam ustoupí, musí kuřátko projít ze všech stran. Tolik má navíc k šířce těla.
const SPARE := 0.1
const TOUCH := 0.05
## Útočí rychleji, než kuřátko utíká. Kdo si ho nevšímá a je od pelíšku dál než CHASES_TO,
## tomu nic neudělá, na cestu ani k leknínům proto sám nevyrazí.
const RUSHES := 5.5
const CHASES_TO := 3.7
## Odkud kousne, kdy klapnou kusadla, kam dosáhnou a jak daleko od pelíšku kuřátko dopadne.
## Je to skoro na kraji, aby se odtamtud dalo utéct i s poslední energií.
const BITES_FROM := 1.35
const BITE_SECONDS := 0.4
const SNAPS_AFTER := 0.12
const REACHES := 1.9
const THROWS := 3.4
## Kdo utíká, toho kus cesty honí, ale o něco pomaleji, než kuřátko zrovna běží. Vzdá to po
## několika vteřinách, daleko od pelíšku nebo když mu kuřátko uteče.
const CHASES_AT := 0.85
const CHASES_FOR := 3.5
const CHASES_FROM_DEN := 6.0
const LOSES_AT := 5.0
## O kolik dál ho při honičce odhodí.
const THROWS_ON := 1.5
## Po kolika metrech si pamatuje cestu zpátky. Rovně domů by mohl narazit do stromu.
const CRUMB := 0.4
## Jak dlouho spí a jak dlouho se potom jen tak válí.
const SLEEPS_FOR := Vector2(12.0, 20.0)
const LAZES_FOR := Vector2(7.0, 12.0)
## Než kousne znovu. Počítá se až od chvíle, kdy se kuřátko může rozběhnout.
const PAUSE := 1.2
## Kdo u něj spal, má ráno chvíli na odchod.
const LETS_GO_FOR := 3.0
const HEARD_TO := 6.0

## Co dělá: sleeping, rising, leaving, waiting a returning, nebo rushing, biting, glaring
## a chasing. Kdo jen polehává a nespí, je taky sleeping.
var phase: StringName = &"sleeping"
## Kde teď stojí. Kuřátko skrz něj neprojde.
var obstacle: ObstacleData
var _spider: Character
var _chick: Character
var _den: Vector2
var _map: MapData
var _walkable: Walkable
var _since: float = 0.0
var _until_wakes: float = 0.0
var _spot: Vector2
var _has_snapped: bool = false
var _pause_left: float = 0.0
var _until_turns: float = 0.0
var _way_back: PackedVector2Array = []
var _random := RandomNumberGenerator.new()


func _init(spider: Character, chick: Character, map: MapData, radius: float) -> void:
	_spider = spider
	_chick = chick
	_map = map
	_den = map.places[&"den"]
	_walkable = Walkable.new(map, false)
	_random.randomize()
	obstacle = ObstacleData.create(&"spider", _den, radius)


## Jak daleko od pelíšku kousnuté kuřátko odletí.
func throws() -> float:
	var far := _den.distance_to(_chick.position)
	return THROWS if far <= CHASES_TO else far + THROWS_ON


func is_awake() -> bool:
	return phase != &"sleeping"


## Kuřátko usnulo. Pavouk se vrátí do pelíšku, viz go_home().
func calm_down() -> void:
	_until_wakes = LETS_GO_FOR
	if is_awake():
		_enter(&"returning")


## Kuřátko odešlo z mapy.
func settle() -> void:
	_spider.position = _den
	_way_back.clear()
	obstacle.position = _den
	_enter(&"sleeping")


## Zatímco kuřátko spí, dojde do pelíšku.
func go_home(delta: float, others: Array[ObstacleData]) -> void:
	_spider.walking = false
	if phase == &"returning" and _go_back(delta, others):
		_enter(&"sleeping")
	obstacle.position = _spider.position


## others jsou všichni a všechno, co kromě kuřátka a mapy stojí v cestě.
func tick(delta: float, others: Array[ObstacleData]) -> Array[WorldEvent]:
	var events: Array[WorldEvent] = []
	_since += delta
	_until_wakes -= delta
	_spider.walking = false
	match phase:
		&"sleeping":
			_sleep(delta, events)
		&"rising":
			_rise(others)
		&"leaving":
			if _go(_spot, delta, others):
				_enter(&"waiting")
			elif not _spider.walking:
				_enter(&"rising")
		&"waiting":
			_spider.look_at(_chick.position)
			if _is_chick_gone():
				_enter(&"returning")
		&"returning":
			if _is_disturbed():
				_wake(events)
			elif _go_back(delta, others):
				_enter(&"sleeping")
		&"rushing":
			_rush(delta, others)
		&"chasing":
			_chase(delta, others)
		&"biting":
			_bite(events)
		&"glaring":
			_glare(delta)
	obstacle.position = _spider.position
	return events


## Chvíli spí a chvíli se jen válí. Nic jiného se tím nemění, vzbudí ho pořád totéž.
func _sleep(delta: float, events: Array[WorldEvent]) -> void:
	_until_turns -= delta
	if _until_turns <= 0.0 or _spider.brain.current == null:
		var is_lazy := _does(&"sleep")
		var lasts := LAZES_FOR if is_lazy else SLEEPS_FOR
		_until_turns = _random.randf_range(lasts.x, lasts.y)
		_spider.brain.stop()
		_start(&"laze" if is_lazy else &"sleep", &"")
	if _is_disturbed():
		_wake(events)


func _is_disturbed() -> bool:
	return _until_wakes <= 0.0 and _den.distance_to(_chick.position) <= WAKES_AT


func _wake(events: Array[WorldEvent]) -> void:
	var is_strict := _chick.rules.is_spider_strict
	_enter(&"rushing" if is_strict else &"rising")
	var what := &"spider_rushed" if is_strict else &"spider_woke"
	events.append(WorldEvent.new(what, _spider.position, HEARD_TO))


## Vstane a rozhlédne se, kam ustoupit. Když není kam, čeká na místě.
func _rise(others: Array[ObstacleData]) -> void:
	_spider.look_at(_chick.position)
	if _since < GETS_UP_FOR:
		return
	if _is_chick_gone():
		_enter(&"returning")
		return
	_spot = _find_spot(others)
	if _spot.is_finite():
		_enter(&"leaving")


## Vyrazí po kuřátku. Do vody ani za překážku nevleze.
func _rush(delta: float, others: Array[ObstacleData]) -> void:
	_spider.look_at(_chick.position)
	if _has_escaped():
		_enter(&"chasing")
	elif _gap() <= BITES_FROM:
		_has_snapped = false
		_enter(&"biting")
	else:
		_run(RUSHES * delta, others)


## Běží za kuřátkem, které uteklo od pelíšku. Kdo se zastaví, toho dohoní.
func _chase(delta: float, others: Array[ObstacleData]) -> void:
	_spider.look_at(_chick.position)
	var is_far := _spider.position.distance_to(_den) >= CHASES_FROM_DEN or _gap() >= LOSES_AT
	if _since >= CHASES_FOR or is_far:
		_enter(&"returning")
	elif _gap() <= BITES_FROM:
		_has_snapped = false
		_enter(&"biting")
	else:
		_run(CHASES_AT * _chick.top_speed * delta, others)


func _run(length: float, others: Array[ObstacleData]) -> void:
	var before := _spider.position
	var step := before.direction_to(_chick.position) * minf(length, _gap())
	var next := _walkable.move(before, step, obstacle.radius, others)
	_spider.walking = next.distance_to(before) > step.length() * 0.1
	_spider.position = next
	var last := _den if _way_back.is_empty() else _way_back[-1]
	if last.distance_to(next) >= CRUMB:
		_way_back.append(next)


func _bite(events: Array[WorldEvent]) -> void:
	if not _has_snapped and _since >= SNAPS_AFTER:
		_has_snapped = true
		if _gap() <= REACHES:
			# Kuřátko odletí od pelíšku, ať pavouk stojí kdekoli.
			events.append(WorldEvent.new(&"spider_bit", _den, HEARD_TO))
	if _since >= BITE_SECONDS:
		_pause_left = PAUSE
		_enter(&"glaring")


## Kouká na kuřátko a dá mu chvilku. Kdo se mezitím neklidí, toho kousne znovu, a kdo utíká,
## toho honí. Kousnutý při honičce už má pokoj.
func _glare(delta: float) -> void:
	_spider.look_at(_chick.position)
	if not _chick.brain.is_holding() and not _chick.leap.is_airborne():
		_pause_left -= delta
	if _has_escaped():
		var is_home := _den.distance_to(_spider.position) <= CHASES_TO - BITES_FROM
		_enter(&"chasing" if is_home else &"returning")
	elif _pause_left <= 0.0:
		_enter(&"rushing")


func _gap() -> float:
	return _spider.position.distance_to(_chick.position)


func _has_escaped() -> bool:
	return _den.distance_to(_chick.position) > CHASES_TO


func _is_chick_gone() -> bool:
	return _den.distance_to(_chick.position) >= GONE_AT


## Volné místo kousek od pelíšku, co nejdál od kuřátka. INF, když žádné není.
func _find_spot(others: Array[ObstacleData]) -> Vector2:
	var best := Vector2.INF
	var farthest := 0.0
	var room := obstacle.radius + 2.0 * _chick.data.radius + SPARE
	for i in WAYS:
		var place := _den + Vector2.from_angle(TAU * i / WAYS) * ASIDE
		var distance := place.distance_to(_chick.position)
		if distance <= farthest or not _walkable.is_free(place, room, others):
			continue
		if _is_way_clear(place, others):
			farthest = distance
			best = place
	return best


func _is_way_clear(to: Vector2, others: Array[ObstacleData]) -> bool:
	var from := _spider.position
	for other: ObstacleData in _map.obstacles + others + [_chick_circle()]:
		var nearest := Geometry2D.get_closest_point_to_segment(other.position, from, to)
		if nearest.distance_to(other.position) < obstacle.radius + other.radius - TOUCH:
			return false
	return true


## Popojde k cíli, dokud by do někoho nevrazil. Vrátí, jestli už je tam.
func _go(to: Vector2, delta: float, others: Array[ObstacleData]) -> bool:
	_spider.look_at(to)
	var next := _spider.position.move_toward(to, SPEED * delta)
	for other: ObstacleData in others + [_chick_circle()]:
		var gap := next.distance_to(other.position)
		var is_closer := gap < _spider.position.distance_to(other.position)
		if is_closer and gap < obstacle.radius + other.radius:
			return false
	_spider.walking = true
	_spider.position = next
	return next.distance_to(to) < 0.01


## Vrací se do pelíšku stejnou cestou, kterou přiběhl.
func _go_back(delta: float, others: Array[ObstacleData]) -> bool:
	if _way_back.is_empty():
		return _go(_den, delta, others)
	# Klouže kolem překážek jako cestou tam. Přímé kroky by se o ně zasekly.
	var walls := others.duplicate()
	walls.append(_chick_circle())
	var to := _way_back[-1]
	var before := _spider.position
	var step := (to - before).limit_length(SPEED * delta)
	_spider.look_at(to)
	_spider.position = _walkable.move(before, step, obstacle.radius, walls)
	if _spider.position.distance_to(before) < step.length() * 0.1:
		# Překážka je přesně naproti, svézt se podél ní jde až o kousek vedle.
		_spider.position = _walkable.move(before, step.orthogonal(), obstacle.radius, walls)
	_spider.walking = _spider.position.distance_to(before) > step.length() * 0.1
	# Kde mezitím někdo stojí nebo leží odvalený kámen, tam se nečeká a jde se dál.
	var is_taken := not _walkable.is_free(to, obstacle.radius, walls)
	if is_taken or _spider.position.distance_to(to) < CRUMB / 2.0:
		_way_back.remove_at(_way_back.size() - 1)
	return false


func _chick_circle() -> ObstacleData:
	return ObstacleData.create(&"chick", _chick.position, _chick.data.radius)


func _enter(next: StringName) -> void:
	phase = next
	_since = 0.0
	_spider.brain.stop()
	_spider.wish = &""
	match next:
		&"sleeping":
			_until_turns = _random.randf_range(SLEEPS_FOR.x, SLEEPS_FOR.y)
			_start(&"sleep", &"")
		&"rising":
			_start(&"stand", &"alert")
		&"waiting":
			_start(&"stand", &"")
		&"rushing", &"chasing":
			_start(&"rush", &"alert")
		&"biting":
			_start(&"bite", &"alert")
		&"glaring":
			_start(&"glare", &"alert")


func _does(what: StringName) -> bool:
	return _spider.brain.current != null and _spider.brain.current.kind == what


func _start(what: StringName, icon: StringName) -> void:
	var intent := Intent.new(what, PRIORITY, INF)
	intent.icon = icon
	_spider.brain.start(intent)
