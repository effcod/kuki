class_name MouseLife
extends RefCounted
## Myška, která už kuřátku dala klíč, žije po svém: pobíhá kolem travnatého domečku, čmuchá,
## sbírá a jí žaludy, hraje si, přes den si zdřímne, ohlédne se po kuřátku a na noc jde spát.
## Kde má být, je dané denní dobou, nic se neukládá.

const SPEED := 1.9
## Každou třetí cestu přeběhne.
const RUNS := 3.0
const RUNS_OFTEN := 0.35
const PRIORITY := 10
const SNIFF := &"sniff"
## Večer jde domů, ráno vstane chvíli po kuřátku. Část dne jako DayClock.time.
const GOES_HOME := DayClock.DUSK
const GETS_UP := 0.02
## Jak dlouho na jednom místě zůstane. Čmuchá střídavě na obě strany.
const STAYS_LEAST := 3.2
const STAYS_MOST := 8.0
const SNIFFS_FOR := 1.6
## Žalud nejdřív očichá a potom ho odnese jinam a tam sní. Víc než jeden neunese.
const ACORN := &"acorn"
const TAKES_FOR := 0.8
const EATS_FOR := 5.6
const PLAYS_FOR := 4.0
const NAPS_FOR := 7.5
## Při hře honí vlastní ocásek, radiány za vteřinu, a nakonec chvíli sedí zamotaná.
const SPINS := 6.5
const DIZZY_FOR := 1.4
## Jak často jde pro žalud, když nějaký leží, a jak často si hraje nebo si zdřímne.
const GATHERS_OFTEN := 0.5
const PLAYS_OFTEN := 0.35
const NAPS_OFTEN := 0.2
## Když ji někdo vyruší nebo se probudí, chvíli jen kouká.
const LOOKS_FOR := 1.5
## Odkud si kuřátka všimne a jak daleko musí odejít, aby se po něm ohlédla znovu.
const NOTICES := 2.6
const FORGETS := 4.0
## Déle k žádnému místu nejde. Kdyby jí tam něco bránilo, zůstane, kde je.
const WALKS_AT_MOST := 8.0

var acorns: MouseAcorns
var _mouse: Character
## Místa kolem domečku, mezi všemi se dá projít rovně. Na prvním spí.
var _spots: PackedVector2Array
var _sidestep: Sidestep
var _goal: Vector2
var _speed: float = SPEED
## Co právě dělá: take, eat, play, nap, nebo nic zvláštního.
var _doing: StringName = &""
## Kolik vteřin ještě postojí a jak dlouho už jde.
var _stays: float = LOOKS_FOR
var _walks: float = 0.0
var _has_noticed: bool = false
## Kuřátko přišlo odjinud a neví se, kde myška mezitím byla.
var _is_lost: bool = false
var _random := RandomNumberGenerator.new()


func _init(mouse: Character, map: MapData, sidestep: Sidestep) -> void:
	_mouse = mouse
	_spots = map.trails[&"mouse"]
	_goal = _spots[0]
	acorns = MouseAcorns.new(map)
	_sidestep = sidestep
	_random.randomize()


func is_asleep() -> bool:
	return _mouse.brain.current != null and _mouse.brain.current.kind == &"sleep"


## Nemá nic na práci. Čmuchá a přechází jen tak, od toho ji klidně někdo vyruší.
func is_idle() -> bool:
	var doing := _mouse.brain.current
	return doing == null or doing.kind == SNIFF


## Kuřátko na mapě není. Až přijde, bude myška tam, kde má podle denní doby být.
func lose() -> void:
	_is_lost = true
	_mouse.brain.stop()


## Je ráno a myška ještě spí u domečku.
func start_day() -> void:
	if not is_asleep() or _mouse.position.distance_to(_spots[0]) > Sidestep.CLOSE_TO_BODY:
		_mouse.position = _spots[0]
		_fall_asleep()


func tick(delta: float, day_time: float, chick: Vector2) -> void:
	var is_bedtime := day_time >= GOES_HOME or day_time < GETS_UP
	if _is_lost:
		_appear(is_bedtime)
	_mouse.walking = false
	if (is_asleep() or _stays > 0.0) and _gives_way(delta):
		return
	if is_asleep():
		if not is_bedtime:
			_stop(LOOKS_FOR)
		return
	_notice(chick)
	if _stays > 0.0 or not _doing.is_empty():
		_stay(delta, chick)
	elif is_bedtime:
		go_to_bed(delta, SPEED)
	else:
		_walks += delta
		if _sidestep.walk(_mouse, _goal, _speed * delta) or _walks > WALKS_AT_MOST:
			_arrive()


## Dojde na své místo a usne. Když na něm někdo je, lehne si vedle.
func go_to_bed(delta: float, speed: float) -> void:
	_mouse.walking = false
	if is_asleep() or _mouse.brain.is_holding():
		return
	_mouse.brain.stop()
	if _sidestep.walk(_mouse, _spots[0], speed * delta):
		_fall_asleep()


func _appear(is_bedtime: bool) -> void:
	_is_lost = false
	_has_noticed = false
	if is_bedtime:
		start_day()
		return
	_mouse.position = _spots[_random.randi_range(1, _spots.size() - 1)]
	_stop(_random.randf_range(STAYS_LEAST, STAYS_MOST))


## Uhne tomu, kdo do ní vešel, i ze spaní.
func _gives_way(delta: float) -> bool:
	var before := _mouse.position
	_mouse.position = _sidestep.give_way(before, MouseGuide.SPEED * delta)
	if _mouse.position == before:
		return false
	_stop(LOOKS_FOR)
	_mouse.walking = true
	return true


func _notice(chick: Vector2) -> void:
	var gap := _mouse.position.distance_to(chick)
	if gap > FORGETS:
		_has_noticed = false
	elif gap <= NOTICES and not _has_noticed:
		_has_noticed = true
		_stop(maxf(_stays, LOOKS_FOR))


func _stay(delta: float, chick: Vector2) -> void:
	_stays -= delta
	if not _doing.is_empty():
		if _doing == &"play" and _stays > DIZZY_FOR:
			_mouse.facing = _mouse.facing.rotated(-SPINS * delta)
		if _mouse.brain.current == null:
			_finish()
	elif _has_noticed:
		_mouse.look_at(chick)
	elif _mouse.brain.current == null and _stays > SNIFFS_FOR:
		_mouse.facing = Vector2.LEFT if _mouse.facing.x > 0.0 else Vector2.RIGHT
		_mouse.brain.start(Intent.new(SNIFF, PRIORITY, SNIFFS_FOR, 0.0))


## Došla na místo. Žalud, který nese, tam sní, jinak podle toho, co tam je a na co má chuť.
func _arrive() -> void:
	var chance := _random.randf()
	if _mouse.carrying == ACORN:
		_do(&"eat", &"eat", EATS_FOR)
	elif acorns.nearest(_mouse.position).distance_to(_mouse.position) <= Sidestep.CLOSE:
		_do(&"take", SNIFF, TAKES_FOR)
	elif chance < PLAYS_OFTEN:
		_do(&"play", &"play", PLAYS_FOR)
	elif chance < PLAYS_OFTEN + NAPS_OFTEN:
		_do(&"nap", &"nap", NAPS_FOR)
	else:
		_stop(_random.randf_range(STAYS_LEAST, STAYS_MOST))


func _do(what: StringName, intent: StringName, seconds: float) -> void:
	_stop(seconds)
	_doing = what
	_mouse.brain.start(Intent.new(intent, PRIORITY, seconds, 0.0))


## Dodělala, co dělala. Kdo ji vyruší, ten jí žalud nechá a sní ho jinde.
func _finish() -> void:
	if _doing == &"eat":
		_mouse.carrying = &""
	elif _doing == &"take" and acorns.take(acorns.nearest(_mouse.position)):
		_mouse.carrying = ACORN
	_stop(0.0)


## Zastaví se na tolik vteřin a potom půjde jinam, než kde je: pro žalud, nebo na jedno z míst.
func _stop(seconds: float) -> void:
	_mouse.brain.stop()
	_doing = &""
	_stays = seconds
	_walks = 0.0
	_speed = RUNS if _random.randf() < RUNS_OFTEN else SPEED
	var acorn := acorns.nearest(_mouse.position)
	if _mouse.carrying != ACORN and acorn.is_finite() and _random.randf() < GATHERS_OFTEN:
		_goal = acorn
		return
	var others: Array[Vector2] = []
	others.assign(_spots)
	others.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return _mouse.position.distance_to(a) < _mouse.position.distance_to(b)
	)
	_goal = others[_random.randi_range(1, others.size() - 1)]


func _fall_asleep() -> void:
	_mouse.brain.stop()
	_mouse.carrying = &""
	_doing = &""
	_mouse.brain.start(Intent.new(&"sleep", PRIORITY, INF, 0.0))
