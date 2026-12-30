class_name SpiderDen
extends RefCounted
## Pavouk, který už bydlí v pelíšku. Když k němu kuřátko přijde moc blízko, buď ustoupí stranou
## a vrátí se, až kuřátko odejde, nebo na něj rovnou vyrazí a kouše, dokud kuřátko neuteče.
## Co z toho, říká ChickData.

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
## Útočí rychleji, než kuřátko utíká. Kdo je od pelíšku dál než CHASES_TO, toho nechá být,
## na cestu ani k leknínům proto nedosáhne.
const RUSHES := 5.5
const CHASES_TO := 3.7
## Odkud kousne, kdy klapnou kusadla, kam dosáhnou a jak daleko od pelíšku kuřátko dopadne.
## Je to skoro na kraji, aby se odtamtud dalo utéct i s poslední energií.
const BITES_FROM := 1.35
const BITE_SECONDS := 0.4
const SNAPS_AFTER := 0.12
const REACHES := 1.9
const THROWS := 3.4
## Než kousne znovu. Počítá se až od chvíle, kdy se kuřátko může rozběhnout.
const PAUSE := 1.2
## Kdo u něj spal, má ráno chvíli na odchod.
const LETS_GO_FOR := 3.0
const HEARD_TO := 6.0

## Co dělá: sleeping, rising, leaving, waiting a returning, nebo rushing, biting a glaring.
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


func _init(spider: Character, chick: Character, map: MapData, radius: float) -> void:
	_spider = spider
	_chick = chick
	_map = map
	_den = map.places[&"den"]
	_walkable = Walkable.new(map, false)
	obstacle = ObstacleData.create(&"spider", _den, radius)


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
	obstacle.position = _den
	_enter(&"sleeping")


## Zatímco kuřátko spí, dojde do pelíšku.
func go_home(delta: float, others: Array[ObstacleData]) -> void:
	_spider.walking = false
	if phase == &"returning" and _go(_den, delta, others):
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
			_sleep(events)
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
			elif _go(_den, delta, others):
				_enter(&"sleeping")
		&"rushing":
			_rush(delta, others)
		&"biting":
			_bite(events)
		&"glaring":
			_glare(delta)
	obstacle.position = _spider.position
	return events


func _sleep(events: Array[WorldEvent]) -> void:
	if not _does(&"sleep"):
		_start(&"sleep", &"")
	if _is_disturbed():
		_wake(events)


func _is_disturbed() -> bool:
	return _until_wakes <= 0.0 and _den.distance_to(_chick.position) <= WAKES_AT


func _wake(events: Array[WorldEvent]) -> void:
	var is_strict := (_chick.data as ChickData).is_spider_strict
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
		_enter(&"returning")
	elif _gap() <= BITES_FROM:
		_has_snapped = false
		_enter(&"biting")
	else:
		var before := _spider.position
		var step := before.direction_to(_chick.position) * minf(RUSHES * delta, _gap())
		var next := _walkable.move(before, step, obstacle.radius, others)
		_spider.walking = next.distance_to(before) > step.length() * 0.1
		_spider.position = next


func _bite(events: Array[WorldEvent]) -> void:
	if not _has_snapped and _since >= SNAPS_AFTER:
		_has_snapped = true
		if _gap() <= REACHES and not _has_escaped():
			# Kuřátko odletí od pelíšku, ať pavouk stojí kdekoli.
			events.append(WorldEvent.new(&"spider_bit", _den, HEARD_TO))
	if _since >= BITE_SECONDS:
		_pause_left = PAUSE
		_enter(&"glaring")


## Kouká na kuřátko a dá mu chvilku. Kdo se mezitím neklidí, toho kousne znovu.
func _glare(delta: float) -> void:
	_spider.look_at(_chick.position)
	if not _chick.brain.is_holding() and not _chick.leap.is_airborne():
		_pause_left -= delta
	if _has_escaped():
		_enter(&"returning")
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


func _chick_circle() -> ObstacleData:
	return ObstacleData.create(&"chick", _chick.position, _chick.data.radius)


func _enter(next: StringName) -> void:
	phase = next
	_since = 0.0
	_spider.brain.stop()
	_spider.wish = &""
	match next:
		&"sleeping":
			_start(&"sleep", &"")
		&"rising":
			_start(&"stand", &"alert")
		&"waiting":
			_start(&"stand", &"")
		&"rushing":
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
