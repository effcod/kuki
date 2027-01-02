class_name Beetle
extends RefCounted
## Brouček, který ve dne běhá po cestě a před kuřátkem utíká. Kdo ho chytí, sní ho. Je jeden pro
## celou hru: kde je kuřátko, tam se objeví i on. Do uložené hry nepatří.

## Nabídka na hlavním tlačítku.
const OFFER := &"beetle"
const EATEN := &"beetle_eaten"
## Zalezl do trávy a už ho nejde chytit.
const HID := &"beetle_hid"
## Model má druh v assets/animals/ a čísla v Tuning.
const KINDS: Array[StringName] = [&"chafer", &"rose_chafer", &"dark", &"stag"]
const RADIUS := 0.2
## Jak daleko od sebe smí kuřátko a brouček být, aby ho chytilo v běhu a aby šel chytit tlačítkem.
const TOUCHES_WITHIN := 0.75
const CATCH_WITHIN := 1.3
## O kolik dál, než kde si kuřátka všiml, se zase uklidní.
const CALMS_DOWN_BY := 1.5
## Na obrazovku se vejde asi osm metrů na každou stranu. Objeví se na jejím kraji, a když mu
## kuřátko odejde, počká na něj jinde.
const APPEARS_FROM := 7.0
const LEFT_BEHIND_AT := 16.0
## Z kolika nejbližších míst na cestě si vybírá a jak daleko od sebe jsou.
const CHOICES := 12
const SPOT_GAP := 0.5
## Kdo zmizel kvůli ději nebo nenašel místo, zkusí to znovu za tolik vteřin.
const HIDES_FOR := 5.0
## Jakou částí své rychlosti běhá, když ho nikdo nehoní, a jak dlouho občas postojí.
const STROLLS := 0.45
const RESTS_FOR := Vector2(0.4, 1.3)
## O kolik radiánů se na procházce odchýlí ze směru a za jak dlouho změní stranu.
const WIGGLES := 0.3
## Kam skáče, když je kuřátko těsně za ním: nejradši takhle stranou, ale hlavně tam, kde má před
## sebou volno. Z kouta proto proběhne i kolem kuřátka, jen ne přímo proti němu.
const JUMPS_ASIDE := 1.1
const NEEDS_ROOM := 3.0
const ROOM_STEP := 0.5
## Podél kulaté překážky je o půl metru dál volno, ale první krok vede do ní.
const FIRST_STEPS: Array[float] = [0.1, 0.25]
const ROOM_MATTERS := 2.0
## Kraje mapy se bojí už od téhle části cesty k němu, tam by ho kuřátko mělo v koutě.
const NEAR_EDGE := 0.7
const EDGE_MATTERS := 8.0
const PASSES_CHICK := -0.6
const AVOIDS_CHICK := 0.0
const TURNS_AFTER := Vector2(0.35, 0.75)
## Jak daleko od středu cesty smí, aniž by ho to táhlo zpátky, a jak moc ho to potom táhne.
const STRAYS := 1.2
const ESCAPES_TO := 2.2
const PULL := 0.5
## Jak daleko od kraje cesty zaleze do trávy. Když se k ní tolik vteřin nedostane, zaleze, kde je.
const INTO_GRASS := 0.5
const SEEKS_GRASS_FOR := 3.0
## Kolik směrů zkouší a jak daleko v nich musí mít volno.
const WAYS := 24
const LOOKS_AHEAD: Array[float] = [0.9, 0.45, 0.15]
const SEES_WALLS := 3.0
const FROM_GATE := 1.0

var random := RandomNumberGenerator.new()
var kind: StringName = KINDS[0]:
	set(value):
		kind = value
		_chase = BeetleChase.new(value, random)
## Null, když na mapě žádný není.
var character: Character
var _chick: Character
var _level: Level
## Za jak dlouho se objeví další.
var _away: float = 0.0
## Místa na cestě od začátku do konce, i ta, kde být nemůže.
var _spots := PackedVector2Array()
var _walls: Array[ObstacleData] = []
var _chase := BeetleChase.new(KINDS[0], random)
var _is_scared: bool = false
var _goal: Vector2
var _heading := Vector2.RIGHT
var _dodge: float = 1.0
var _until_turn: float = 0.0
var _rest: float = 0.0


func _init(chick: Character) -> void:
	_chick = chick
	random.randomize()


## Kuřátko přešlo na jinou mapu. Kdo ještě není snědený, objeví se tam taky.
func enter(level: Level) -> void:
	_level = level
	character = null
	_spots.clear()
	var path := level.map.path
	for i in path.size() - 1:
		var parts := ceili(path[i].distance_to(path[i + 1]) / SPOT_GAP)
		for part in parts:
			_spots.append(path[i].lerp(path[i + 1], float(part) / parts))


func is_out() -> bool:
	return character != null


## Jak vysoko je, když zrovna uskakuje, od 0.0 do 1.0.
func jump_height() -> float:
	return _chase.height()


func distance() -> float:
	return character.position.distance_to(_chick.position) if is_out() else INF


## Smí teď venku být (may_be_out)? V noci, při dějích a při honičce zmizí. Koho chytá hráč
## tlačítkem, toho předá ChickActions jako grabbed.
func tick(delta: float, may_be_out: bool, grabbed: Character = null) -> Array[WorldEvent]:
	_away -= delta
	if not may_be_out:
		character = null
		_away = maxf(_away, HIDES_FOR)
	elif not is_out():
		if _away <= 0.0:
			_appear()
	elif character == grabbed or _is_touched():
		return [_get_eaten()]
	elif distance() > LEFT_BEHIND_AT:
		character = null
	elif _is_hidden():
		return [_hide()]
	else:
		_live(delta)
	return []


## Kdo zrovna uskakuje, je ve vzduchu a proběhnout se přes něj nedá. Tlačítkem chytit jde.
func _is_touched() -> bool:
	if _chase.is_jumping():
		return false
	var is_running := _chick.walking and not _chick.leap.is_airborne()
	return is_running and not _chick.brain.is_holding() and distance() <= TOUCHES_WITHIN


func _get_eaten() -> WorldEvent:
	var at := character.position
	character = null
	_away = Tuning.BEETLE_RETURNS_AFTER
	_chick.energy.gain(Tuning.BEETLE_ENERGY[kind])
	return WorldEvent.new(EATEN, _chick.position, 0.0, at)


func _is_hidden() -> bool:
	# Honička ví jen o minulém kroku, kuřátko ale mohlo doběhnout v tomhle.
	if not _chase.may_hide() or distance() <= CATCH_WITHIN:
		return false
	return (
		_grass_around(character.position) >= INTO_GRASS
		or _chase.lasts > Tuning.BEETLE_HIDES_AFTER[kind] + SEEKS_GRASS_FOR
	)


func _hide() -> WorldEvent:
	var at := character.position
	character = null
	_away = Tuning.BEETLE_RETURNS_AFTER_HIDING
	return WorldEvent.new(HID, at)


# --- kde se objeví


## Na cestě kousek od kuřátka a jen tam, kam se k němu dá dojít, ne za jezerem, za kládou nebo
## za spícím medvědem.
func _appear() -> void:
	# Druh napřed: podle něj se pozná, jak daleko se drží od nebezpečných míst.
	kind = _pick_kind()
	_look_at_walls(Vector2.INF)
	var barriers := _level.obstacles() + _dangers()
	var places: Array[Vector2] = []
	var from := _nearest_spot(_chick.position)
	for side: int in [-1, 1]:
		var i := from
		while i >= 0 and i < _spots.size() and not _is_blocked(_spots[i], barriers):
			var gap := _spots[i].distance_to(_chick.position)
			if gap >= APPEARS_FROM and gap < LEFT_BEHIND_AT and _is_free(_spots[i]):
				places.append(_spots[i])
			i += side
	if places.is_empty():
		_away = HIDES_FOR
		return
	places.sort_custom(
		func(a: Vector2, b: Vector2) -> bool:
			return a.distance_squared_to(_chick.position) < b.distance_squared_to(_chick.position)
	)
	var at := places[random.randi_range(0, mini(CHOICES, places.size()) - 1)]
	var data := CharacterData.new()
	data.id = OFFER
	data.radius = RADIUS
	character = Character.new(data, at)
	_is_scared = false
	_rest = 0.0
	_until_turn = 0.0
	_goal = at


func _pick_kind() -> StringName:
	var weights := PackedFloat32Array()
	for one in KINDS:
		weights.append(Tuning.BEETLE_WEIGHTS[one])
	return KINDS[random.rand_weighted(weights)]


func _nearest_spot(place: Vector2) -> int:
	var best := 0
	for i in _spots.size():
		if _spots[i].distance_squared_to(place) < _spots[best].distance_squared_to(place):
			best = i
	return best


## Přes tohle místo na cestě kuřátko neprojde.
func _is_blocked(spot: Vector2, barriers: Array[ObstacleData]) -> bool:
	return (
		not _level.map.is_dry(spot, RADIUS)
		or barriers.any(
			func(wall: ObstacleData) -> bool: return wall.position.distance_to(spot) < wall.radius
		)
	)


## Kde by kuřátku při honění někdo ublížil. U medvěda se chodí po špičkách, tam se honit nedá.
func _dangers() -> Array[ObstacleData]:
	var those := NextStep.foes(_level, _chick)
	if _level is BearLevel:
		for foe in those:
			foe.radius = (_level as BearLevel).bear.data.sneak_within
	return those


# --- jak běhá


func _live(delta: float) -> void:
	character.walking = false
	var was_scared := _is_scared
	var sees := Tuning.BEETLE_FLEES_WITHIN[kind]
	_is_scared = distance() <= sees + (CALMS_DOWN_BY if was_scared else 0.0)
	var jumps := _chase.tick(delta, _is_scared, distance())
	if _is_scared:
		if jumps:
			_turn()
			_until_turn = BeetleChase.JUMPS_FOR
		elif not was_scared:
			_until_turn = 0.0
		_run(delta, _chase.speed())
		return
	_rest -= delta
	if _rest > 0.0:
		return
	if was_scared or character.position.distance_to(_goal) < SPOT_GAP:
		_pick_goal()
	_run(delta, Tuning.BEETLE_SPEED[kind] * STROLLS)


## Popojde k některému z míst poblíž a občas si předtím odpočine.
func _pick_goal() -> void:
	var near := _nearest_spot(character.position)
	var step := random.randi_range(3, CHOICES) * (1 if random.randf() < 0.5 else -1)
	_goal = _spots[clampi(near + step, 0, _spots.size() - 1)]
	_until_turn = 0.0
	if random.randf() < 0.4:
		_rest = random.randf_range(RESTS_FOR.x, RESTS_FOR.y)


func _run(delta: float, share: float) -> void:
	var step := _chick.top_speed * _chick.pace * share * delta
	_until_turn -= delta
	if _until_turn <= 0.0 or not _is_free(character.position + _heading * step):
		_turn()
	var to := character.position + _heading * step
	if _is_free(to):
		character.position = to
		character.facing = _heading
		character.walking = step > 0.0


## Vybere směr, ve kterém má volno: od kuřátka nebo k cíli, trochu stranou a ne daleko od cesty.
func _turn() -> void:
	_until_turn = random.randf_range(TURNS_AFTER.x, TURNS_AFTER.y)
	_dodge = -_dodge
	var at := character.position
	_look_at_walls(at)
	if _is_scared and Tuning.BEETLE_JUMPS[kind] > 0.0 and _escape():
		return
	var wanted := at.direction_to(_goal).rotated(_dodge * WIGGLES)
	if _is_scared:
		wanted = _chick.position.direction_to(at).rotated(_dodge * Tuning.BEETLE_DODGES[kind])
	for ahead in LOOKS_AHEAD:
		var best := -INF
		for i in WAYS:
			var way := Vector2.from_angle(TAU * i / WAYS)
			if not (_is_free(at + way * ahead) and _is_free(at + way * ahead / 2.0)):
				continue
			var score := way.dot(wanted) - PULL * _strays(at + way * ahead * 2.0)
			if score > best:
				best = score
				_heading = way
		if best > -INF:
			return
	# Nikam to nejde, třeba si cíl vybral za stromem. Příště zkusí jiný.
	_goal = at


func _escape() -> bool:
	var at := character.position
	var away := _chick.position.direction_to(at)
	var is_jumping := _chase.is_jumping()
	var aside := Tuning.BEETLE_DODGES[kind]
	if is_jumping:
		aside = JUMPS_ASIDE
	elif _chase.is_sprinting():
		aside = WIGGLES
	var wanted := away.rotated(_dodge * aside)
	var least := PASSES_CHICK if is_jumping else AVOIDS_CHICK
	var best := -INF
	for i in WAYS:
		var way := Vector2.from_angle(TAU * i / WAYS)
		var room := _room(at, way)
		if room == 0.0 or way.dot(away) < least:
			continue
		var there := at + way * 2.0
		var score := way.dot(wanted) + ROOM_MATTERS * room - PULL * _strays(there)
		score -= EDGE_MATTERS * maxf(0.0, _to_edge(there) - NEAR_EDGE)
		if score > best:
			best = score
			_heading = way
	return best > -INF


## Uprostřed mapy 0.0, na jejím kraji 1.0.
func _to_edge(place: Vector2) -> float:
	return (place / _level.map.half_size).length()


## Jak daleko se tím směrem dá běžet, 1.0 znamená dost.
func _room(from: Vector2, way: Vector2) -> float:
	for step in FIRST_STEPS:
		if not _is_free(from + way * step):
			return 0.0
	var gone := 0.0
	while gone < NEEDS_ROOM and _is_free(from + way * (gone + ROOM_STEP)):
		gone += ROOM_STEP
	return gone / NEEDS_ROOM


## Jak moc ho to odtud táhne jinam: k cestě, a kdo chce zalézt, naopak do trávy.
func _strays(place: Vector2) -> float:
	var is_escaping := _is_scared and Tuning.BEETLE_JUMPS[kind] > 0.0
	var too_far := maxf(0.0, _from_path(place) - (ESCAPES_TO if is_escaping else STRAYS))
	if is_escaping:
		# Uskakuje všude, kde má volno, a bez silnějšího tahu by skončil daleko v louce.
		too_far *= maxf(1.0, too_far)
	if _is_scared and _chase.wants_to_hide():
		return too_far + 4.0 * maxf(0.0, INTO_GRASS - _grass_around(place))
	return too_far


## Jak daleko je odtud kraj cesty, na ní samé míň než nula.
func _grass_around(place: Vector2) -> float:
	return _from_path(place) - _level.map.path_half_width


func _from_path(place: Vector2) -> float:
	var nearest := INF
	var path := _level.map.path
	for i in path.size() - 1:
		var there := Geometry2D.get_closest_point_to_segment(place, path[i], path[i + 1])
		nearest = minf(nearest, there.distance_to(place))
	return nearest


## Zapamatuje si, co kolem něj stojí, na každý krok zvlášť by to bylo drahé. S INF všechno.
## Nechodí ani tam, kde by kuřátko při honění přešlo na jinou mapu nebo mu někdo ublížil.
func _look_at_walls(from: Vector2) -> void:
	var all := _level.map.obstacles + _level.obstacles() + _level.avoids
	all.append_array(_dangers())
	for gate in _level.map.gates:
		for at in gate.circles(_level.map.half_size.x):
			all.append(ObstacleData.create(&"gate", at, GateData.COVER + FROM_GATE))
	_walls.clear()
	for wall in all:
		var gap := wall.position.distance_to(from) - wall.radius - _keeps_from_walls()
		# Kdo si stoupl přímo na něj, tomu uteče.
		if not from.is_finite() or (gap > 0.0 and gap < SEES_WALLS):
			_walls.append(wall)


## Kdo umí uskočit, neběhá ani do škvír, kam za ním kuřátko nemůže. Nešel by tam chytit.
func _keeps_from_walls() -> float:
	return _chick.data.radius if Tuning.BEETLE_JUMPS[kind] > 0.0 else RADIUS


func _is_free(place: Vector2) -> bool:
	var radius := _keeps_from_walls()
	for wall in _walls:
		if place.distance_to(wall.position) < wall.radius + radius:
			return false
	var edge := _level.map.half_size - Vector2(radius, radius)
	return (place / edge).length() <= 1.0 and not _level.map.is_on_home(place)
