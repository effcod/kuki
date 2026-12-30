class_name Friend
extends RefCounted
## Druhé kuřátko, to nevybrané. Schovává se v houští, po otevření pasti vyběhne a chodí s námi.
## Kde hráče vidí, jde rovnou za ním, jinak po jeho stopě. Projde proto všude, kudy prošel on.
## Nad vodou poletuje. Nejí, neunaví se, nejde mu ublížit a hráči nic nebere ani nedává (H116).

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const CHICK := "res://content/chicks/%s/chick.tres"
## Skutek, po kterém se přidá, a místo na mapě, kde do té doby čeká.
const JOINS_AFTER := &"trap_open"
const HIDEOUT := &"hideout"
const PEEK_SECONDS := 2.4
const JOY_SECONDS := 2.6
const JOY_HOLD := 1.2
const JOY_PRIORITY := 48
const SLEEP_PRIORITY := 100
## Jak daleko od hráče se rozejde za ním, kde se zastaví a kde už by mu bylo moc blízko.
const STARTS := 1.9
const STOPS := 1.5
const CLOSEST := 1.15
## Dál se stopy drží, i když vede nad vodou. Ještě dál už hráče ztratilo a doběhne ho zkratkou.
const HURRIES := 2.6
const FARTHEST := 3.0
const LOST := 8.0
## Doběhne nejvýš z takové dálky, aby to stihlo do dvou vteřin. Je to za okrajem obrazovky.
const RUNS_FROM := 9.0
## Rychlost za každý metr, který zbývá, a její meze.
const HASTE := 4.0
const SLOWEST := 0.8
const FASTEST := 9.0
const ASIDE_SPEED := 6.0
const CRUMB := 0.3
const FLUTTER := 0.45
## Jak dlouho hráč stojí, než mu kuřátko uhne z výhledu, a jak často smí hledat místo.
const PATIENCE := 0.6
const SEARCH_EVERY := 0.25
## Když lepší místo není, zkusí to znovu až za chvíli.
const GIVES_UP_FOR := 2.0
const CHECK_EVERY := 0.25
const STUCK_AFTER := 0.4
const WAYS := 16
const BESIDE: Array[float] = [1.3, 1.7, 2.2]
## Jak široko a jak daleko za sebou kuřátko zakrývá zem. Kamera se dívá šikmo.
const HIDES := Vector2(0.9, 2.2)
const IN_BED: Array[float] = [0.9, 1.2, 1.6]

var chick: Character
## Komu se vyhýbá navíc, třeba vlkovi. Hráče nezastaví.
var avoids: Array[ObstacleData] = []
var _player: Character
var _level: Level
var _walkable: Walkable
var _finder: Pathfinder
## Překážky, které dnes na mapě stojí navíc. Mění se, čtou se jednou za krok.
var _extra: Array[ObstacleData] = []
var _is_out: bool = false
var _has_met: bool = false
## Kam právě skáče z houští a kam uhýbá. INF znamená nikam.
var _leaps_to: Vector2 = Vector2.INF
var _aside: Vector2 = Vector2.INF
## Stopa hráče od chvíle, kdy zmizel z dohledu.
var _crumbs := PackedVector2Array()
var _last_crumb: Vector2
var _sees: bool = true
var _is_following: bool = false
var _still: float = 0.0
var _near: float = 0.0
var _until_search: float = 0.0
## Stojí tam, kde se stát dá. Na místě se to ověřuje jen občas, překážky se mění málokdy.
var _is_steady: bool = true
var _steady_place: Vector2 = Vector2.INF
var _until_check: float = 0.0
var _stuck: float = 0.0
var _has_detoured: bool = false


func _init(player: Character) -> void:
	_player = player
	var others := CHICKS.filter(func(id: StringName) -> bool: return id != player.data.id)
	chick = Character.new(load(CHICK % others[0]) as CharacterData, Vector2.ZERO)


## Hráč je na jiné mapě. Kde přesně, řekne až arrive().
func enter(level: Level) -> void:
	_level = level
	_walkable = Walkable.new(level.map)
	_finder = null
	if not _is_out:
		chick.position = level.map.places.get(HIDEOUT, Vector2.ZERO)


## Hráč se objevil jinde: po přechodu, po návratu nebo po načtení hry. Kuřátko je hned u něj.
func arrive() -> void:
	if not _is_out and not _player.deeds.has(JOINS_AFTER):
		return
	if not _is_out:
		_is_out = true
		_has_met = true
	_extra = _level.obstacles() + avoids
	chick.leap.land()
	chick.brain.stop()
	_leaps_to = Vector2.INF
	var place := _place_near(_player.position, BESIDE, false)
	chick.position = place if place.is_finite() else _nearest_place()
	chick.facing = _player.facing
	_forget_trail()


## Kolem hráče není kam si stoupnout. Kde stojí hráč, je místo i pro něj, jen ne u medvěda,
## kterého drží vlk. Od toho si drží odstup.
func _nearest_place() -> Vector2:
	if _stands(_player.position):
		return _player.position
	return _walkable.nearest_free(_player.position, chick.data.radius, _extra)


## Chvíli ho vedl příběh, teď jde zase za hráčem.
func resume() -> void:
	_leaps_to = Vector2.INF
	_forget_trail()


## Je vidět? Dokud se schovává, jen když vykoukne.
func is_shown() -> bool:
	return _is_out or peeking() > 0.0


func is_out() -> bool:
	return _is_out


## Jak moc z houští vykukuje, od 0.0 do 1.0.
func peeking() -> float:
	if _is_out or chick.brain.current == null:
		return 0.0
	var passed := 1.0 - chick.brain.current.seconds_left / PEEK_SECONDS
	return smoothstep(0.0, 0.15, passed) * (1.0 - smoothstep(0.85, 1.0, passed))


## Všímá si toho, co hráč. Bublinu u toho nemá, ta patří hráčovu kuřátku.
func perceive(event: WorldEvent) -> void:
	if not _is_out:
		if event.kind == &"thicket_rustled":
			chick.facing = Vector2.DOWN
			_start(&"peek", JOY_PRIORITY, PEEK_SECONDS, PEEK_SECONDS, &"alert")
		return
	if _leaps_to.is_finite() or not _is_steady:
		return
	var before := chick.brain.current
	chick.perceive(event)
	if chick.brain.current != before:
		chick.brain.current.icon = &""


func tick(delta: float) -> Array[WorldEvent]:
	chick.brain.tick(delta)
	chick.walking = false
	# Kde se plíží hráč, plíží se taky.
	chick.pace = _player.pace
	if not _is_out:
		return _come_out() if _player.deeds.has(JOINS_AFTER) else []
	if chick.action() == &"curl" and chick.brain.is_holding():
		# Je u mámy pod křídlem.
		return []
	if _leaps_to.is_finite():
		_leap(delta)
		return []
	_extra = _level.obstacles() + avoids
	_check_footing(delta)
	_watch(delta)
	if _is_player_asleep():
		_sleep_beside(delta)
	elif _is_asked_to_help():
		_help(delta)
	else:
		if _is_asleep():
			chick.brain.stop()
			_still = 0.0
		if _gap() > STARTS or not chick.brain.is_holding() or not _is_steady:
			_accompany(delta)
	_stay_dry(delta)
	return _meet() if _can_meet() else []


## Vyskočí z houští před něj. Na mapě bez houští je rovnou u hráče.
func _come_out() -> Array[WorldEvent]:
	if not _level.map.places.has(HIDEOUT):
		arrive()
		return []
	_is_out = true
	chick.brain.stop()
	chick.leap.toss()
	_leaps_to = _level.nearest_shore(_level.map.places[&"thicket"])
	return [WorldEvent.new(&"friend_came_out", chick.position, LOST * 2.0, _leaps_to)]


func _leap(delta: float) -> void:
	chick.look_at(_leaps_to)
	var share := minf(1.0, delta / maxf(delta, chick.leap.seconds_left()))
	chick.position = chick.position.lerp(_leaps_to, share)
	if chick.leap.tick(delta):
		chick.position = _leaps_to
		_leaps_to = Vector2.INF
		_extra = _level.obstacles() + avoids
		_forget_trail()
		_take_way()


func _can_meet() -> bool:
	if _has_met or _is_player_asleep() or _gap() > HURRIES or not _is_steady:
		return false
	var is_free := not _player.leap.is_airborne() and not _player.brain.is_holding()
	# Chvíli počká, až si stoupne vedle, jinak by se bubliny překrývaly.
	return is_free and (not _is_in_way() or _near > JOY_HOLD)


func _meet() -> Array[WorldEvent]:
	_has_met = true
	_aside = Vector2.INF
	chick.look_at(_player.position)
	_player.look_at(chick.position)
	_start(&"enjoy", JOY_PRIORITY, JOY_SECONDS, JOY_HOLD, &"joy")
	var joy := Intent.new(&"enjoy", JOY_PRIORITY, JOY_SECONDS, JOY_HOLD)
	joy.icon = &"joy"
	_player.brain.start(joy)
	return [WorldEvent.new(&"friend_met", chick.position, LOST)]


func _check_footing(delta: float) -> void:
	_until_check -= delta
	if chick.position == _steady_place and _until_check > 0.0:
		return
	_steady_place = chick.position
	_until_check = CHECK_EVERY
	_is_steady = _stands(chick.position)


## Pamatuje si, kudy hráč šel, jak dlouho stojí a jak dlouho je nablízku.
func _watch(delta: float) -> void:
	var is_moving := _player.walking or _player.leap.is_airborne()
	_still = 0.0 if is_moving else _still + delta
	if is_moving:
		_until_search = minf(_until_search, SEARCH_EVERY)
	_near = _near + delta if _gap() <= HURRIES else 0.0
	_until_search -= delta
	var at := _player.position
	if at.distance_to(_last_crumb) < CRUMB:
		return
	_sees = _is_clear(chick.position, at, false)
	if _sees:
		_crumbs.clear()
	else:
		if _crumbs.is_empty():
			_crumbs.append(_last_crumb)
		_crumbs.append(at)
	_last_crumb = at


func _accompany(delta: float) -> void:
	if _gap() > LOST:
		_take_shortcut()
	if _aside.is_finite():
		_step_aside(delta)
		return
	if _is_in_way() and _until_search <= 0.0:
		_until_search = SEARCH_EVERY
		_aside = _place_near(chick.position, BESIDE, _player.walking)
		var is_better := _aside.is_finite() and not _would_be_in_way(_aside)
		if _blocks_rock(chick.position) and _aside.is_finite():
			is_better = not _blocks_rock(_aside)
		if not _player.walking and not is_better:
			_aside = Vector2.INF
			_until_search = GIVES_UP_FOR
		if _aside.is_finite():
			_step_aside(delta)
			return
	_follow(delta)


func _follow(delta: float) -> void:
	# Kameni uhne o kus dál, než odkud jinak vychází. Hned by se vracelo a pobíhalo sem a tam.
	var starts := HURRIES if _level.rocks.rock_here() >= 0 else STARTS
	if not _is_following and _gap() <= starts and _is_steady:
		return
	var target := Vector2.INF
	var left := 0.0
	if _sees:
		target = _player.position.move_toward(chick.position, STOPS)
		left = _gap() - STOPS
	else:
		var last := _last_stop()
		if last >= 0:
			target = _crumbs[0]
			left = chick.position.distance_to(target) + CRUMB * last
		elif not _crumbs.is_empty() and _is_clear(chick.position, _crumbs[0], false):
			# Po souši se dá zastavit kdekoli, na dalekou stopu čekat nemusí.
			target = _crumbs[0]
			left = _gap() - STOPS
		elif not _crumbs.is_empty() and _gap() > HURRIES and _until_search <= 0.0:
			# Stopa vede místem, kam nesmí, třeba kolem medvěda. Příště půjde jinudy.
			_until_search = SEARCH_EVERY if _take_way() else GIVES_UP_FOR
			return
	_is_following = left > 0.05
	if not _is_following:
		_has_detoured = false
		if not _is_steady:
			_aside = _walkable.nearest_free(chick.position, chick.data.radius, _extra)
		return
	_move(target, clampf(left * HASTE, SLOWEST, FASTEST), delta)
	_mind_being_stuck(delta)


## Pořadí poslední stopy, u které se dá počkat a není to hráči moc blízko. -1, když žádná není.
func _last_stop() -> int:
	# Ve stopě mohl mezitím někdo zůstat stát, třeba vlk. Taková stopa se přeskočí.
	while not _crumbs.is_empty() and (_is_at(_crumbs[0]) or not _fits(_crumbs[0])):
		_crumbs.remove_at(0)
	for i in range(_crumbs.size() - 1, -1, -1):
		if _crumbs[i].distance_to(_player.position) >= STOPS - CRUMB / 2.0:
			if _gap() > HURRIES or _stands(_crumbs[i]):
				return i
	return -1


## Uhne, dokud má proč. Když mezitím hráč odejde, jde zase za ním.
func _step_aside(delta: float) -> void:
	_move(_aside, ASIDE_SPEED, delta)
	var is_there := chick.position.distance_to(_aside) < 0.1
	var is_left := _player.walking and _gap() > STARTS and not _is_in_way()
	if is_there or is_left or not chick.walking or _aside.distance_to(_player.position) > FARTHEST:
		_aside = Vector2.INF
		_is_following = false


## Překáží: je hráči moc blízko nebo v cestě. Když hráč stojí, i kdyby ho zakrývalo
## nebo stálo na místě, kde chce něco dělat.
func _is_in_way() -> bool:
	return _would_be_in_way(chick.position)


func _would_be_in_way(place: Vector2) -> bool:
	if _hides_target(place) or _blocks_rock(place):
		return true
	var away := place - _player.position
	var ahead := away.normalized().dot(_player.facing)
	if _player.walking:
		return away.length() < CLOSEST or (away.length() < HURRIES and ahead > 0.75)
	return _still > PATIENCE and (away.length() < CLOSEST or absf(away.x) < 1.0 or ahead > 0.75)


## Zakrylo by to, na co se hráč při činnosti ovládané klepnutím musí dívat: splávek nebo prut,
## který k němu míří.
func _hides_target(place: Vector2) -> bool:
	if not _player.is_tapped():
		return false
	var target := _player.brain.current.target
	if (target.x - _player.position.x) * (place.x - _player.position.x) > 0.0:
		return true
	var away := place - target
	return absf(away.x) < HIDES.x and away.y > -CRUMB and away.y < HIDES.y


## Stojí tam, kam se má skutálet kámen, u kterého je hráč. Dokud by neuhnulo, neodvalil by se.
func _blocks_rock(place: Vector2) -> bool:
	return _level.rocks.would_hit(place, chick.data.radius)


## Volné místo kousek od hráče, kam se odněkud dá dojít rovně. Nejlepší je po jeho boku,
## a když kolem něj prochází, tak vedle místa, kde bude za chvíli. To smí i přes vodu.
func _place_near(from: Vector2, distances: Array[float], is_passing: bool) -> Vector2:
	var places: Array[Vector2] = []
	var costs: Dictionary[Vector2, float] = {}
	var center := _player.position
	if is_passing:
		center += _player.facing * STOPS
	for distance in distances:
		for i in WAYS:
			var side := Vector2.from_angle(TAU * i / WAYS)
			var place := center + side * distance
			var nearest := Geometry2D.get_closest_point_to_segment(_player.position, from, place)
			var passes := nearest.distance_to(_player.position) < CLOSEST - 0.2
			var cost := chick.position.distance_to(place) + (2.0 if passes else 0.0)
			if is_passing:
				var from_way := absf(side.cross(_player.facing)) * distance
				cost += 9.0 * maxf(0.0, CLOSEST - from_way)
			else:
				cost = 0.3 * cost + distance + 3.0 * maxf(0.0, 1.0 - absf(side.x) * distance)
				cost += 4.0 * maxf(0.0, side.dot(_player.facing) - 0.3)
			if _hides_target(place) or _blocks_rock(place):
				cost += 9.0
			costs[place] = cost
			places.append(place)
	places.sort_custom(func(a: Vector2, b: Vector2) -> bool: return costs[a] < costs[b])
	for place in places:
		if _stands(place) and _is_clear(from, place, is_passing):
			return place
	return Vector2.INF


func _sleep_beside(delta: float) -> void:
	if _is_asleep():
		return
	var seconds_left := _player.brain.current.seconds_left
	var is_in_time := seconds_left > 1.0
	if not _level.beds.is_empty() and is_in_time and _goes_to_bed(_level.beds[1], delta):
		return
	if not _aside.is_finite() or _aside.distance_to(_player.position) > IN_BED[-1] + 0.1:
		_aside = _place_near(chick.position, IN_BED, false)
	if _aside.is_finite() and is_in_time:
		_move(_aside, ASIDE_SPEED * 0.6, delta)
		if chick.walking and chick.position.distance_to(_aside) > 0.1:
			return
	elif _gap() > STARTS and is_in_time:
		_follow(delta)
		return
	_aside = Vector2.INF
	if _is_steady:
		_lie_down()


func _lie_down() -> void:
	var seconds := _player.brain.current.seconds_left + 1.0
	_start(&"sleep", SLEEP_PRIORITY, seconds, seconds)


## Dojde k místu na spaní co nejblíž, skočí do něj a usne. Vrací false, když je moc daleko.
func _goes_to_bed(bed: Vector2, delta: float) -> bool:
	var distance := chick.position.distance_to(bed)
	if distance > HURRIES:
		_move(bed, ASIDE_SPEED * 0.6, delta)
		if chick.walking:
			return true
	if distance > HURRIES * 2.0:
		return false
	if distance < 0.1:
		_lie_down()
		return true
	chick.leap.toss()
	_leaps_to = bed
	return true


## Hráč tlačí něco, na co je potřeba víc sil. Kde má druhé kuřátko stát, je v záměru.
func _is_asked_to_help() -> bool:
	var doing := _player.brain.current
	return doing != null and doing.kind == &"push" and doing.target.is_finite()


## Přiběhne vedle hráče a tlačí, dokud tlačí on.
func _help(delta: float) -> void:
	_aside = Vector2.INF
	var place := _player.brain.current.target
	if chick.position.distance_to(place) > 0.1:
		_move(place, ASIDE_SPEED, delta)
		if chick.walking:
			return
	chick.facing = _player.facing
	if chick.brain.current == null or chick.brain.current.kind != &"push":
		var seconds := _player.brain.current.seconds_left
		_start(&"push", JOY_PRIORITY, seconds, seconds)


func _move(target: Vector2, speed: float, delta: float) -> void:
	var motion := chick.position.direction_to(target)
	motion *= minf(speed * chick.pace * delta, chick.position.distance_to(target))
	var before := chick.position
	chick.position = _walkable.move(before, motion, chick.data.radius, _extra, true)
	if motion.length() > 0.001:
		chick.facing = motion.normalized()
	chick.walking = chick.position.distance_to(before) > motion.length() * 0.1


## Nad vodou se drží ve vzduchu a vzlétne kousek před ní. S letícím hráčem letí taky.
func _stay_dry(delta: float) -> void:
	var height := 0.0
	var is_wet := _is_over_water(chick.position)
	if is_wet or (chick.walking and _is_over_water(chick.position + chick.facing * CRUMB)):
		height = FLUTTER
	if _player.leap.flying and _is_following:
		height = maxf(height, 0.8 * _player.leap.height)
	if height > 0.0:
		chick.leap.hover(height, delta)
	else:
		chick.leap.tick(delta)
	# Překážka mohla vyrůst až teď, třeba odvalený kámen.
	if not chick.walking and not _is_steady:
		var radius := chick.data.radius
		chick.position = _walkable.move(chick.position, Vector2.ZERO, radius, _extra, true)


func _mind_being_stuck(delta: float) -> void:
	_stuck = 0.0 if chick.walking else _stuck + delta
	if _stuck < STUCK_AFTER:
		return
	_stuck = 0.0
	# Hráč je u medvěda, kterého drží vlk. Tam za ním nesmí, počká, až se vrátí.
	if _is_steady and _gap() <= LOST and not _fits(_player.position):
		return
	if _has_detoured or not _take_way():
		arrive()
	_has_detoured = true


## Hráč je pryč z obrazovky. Přiběhne k němu, a kam se dojít nedá, tam se u něj objeví.
func _take_shortcut() -> void:
	_aside = Vector2.INF
	if not _take_way():
		arrive()
		return
	var left := RUNS_FROM
	for i in range(_crumbs.size() - 1, 0, -1):
		var part := _crumbs[i].distance_to(_crumbs[i - 1])
		if part >= left:
			chick.position = _crumbs[i].move_toward(_crumbs[i - 1], left)
			_crumbs = _crumbs.slice(i)
			return
		left -= part


## Najde k hráči cestu kolem překážek. Vrátí, jestli nějaká je.
func _take_way() -> bool:
	if _finder == null:
		_finder = Pathfinder.new(_level.map, chick.data.radius)
	var way := _finder.path(chick.position, _player.position, _extra)
	if way[-1].distance_to(_player.position) > CRUMB or not _stands(_player.position):
		return false
	if way.size() == 1 and not _is_clear(chick.position, way[0], false):
		return false
	# Drobky jsou hustě, aby se podle nich dalo zastavit i počítat, kolik zbývá.
	_crumbs.clear()
	var from := chick.position
	for corner in way:
		while from.distance_to(corner) > CRUMB:
			from = from.move_toward(corner, CRUMB)
			_crumbs.append(from)
		from = corner
		_crumbs.append(corner)
	_last_crumb = _player.position
	_sees = false
	_is_following = true
	return true


func _forget_trail() -> void:
	_crumbs.clear()
	_aside = Vector2.INF
	_last_crumb = _player.position
	_sees = _is_clear(chick.position, _last_crumb, false)
	if not _sees:
		_crumbs.append(_last_crumb)
	_is_following = false
	_has_detoured = false
	_stuck = 0.0
	_still = 0.0


func _is_clear(from: Vector2, to: Vector2, over_water: bool) -> bool:
	var steps := ceili(from.distance_to(to) / CRUMB)
	for i in range(1, steps + 1):
		var place := from.lerp(to, float(i) / steps)
		if not _walkable.is_free(place, chick.data.radius, _extra, over_water):
			return false
	return true


## Dá se tu stát: na suchu, v domečku nebo na leknínu.
func _stands(place: Vector2) -> bool:
	var is_on_pad := _level.song.holds(place)
	return _walkable.is_free(place, chick.data.radius, _extra, is_on_pad)


func _is_at(place: Vector2) -> bool:
	return chick.position.distance_to(place) < 0.15


func _fits(place: Vector2) -> bool:
	return _walkable.is_free(place, chick.data.radius, _extra, true)


func _is_over_water(place: Vector2) -> bool:
	return not _level.map.is_dry(place, chick.data.radius) and not _level.song.holds(place)


func _gap() -> float:
	return chick.position.distance_to(_player.position)


func _is_player_asleep() -> bool:
	return _player.brain.current != null and _player.brain.current.kind == &"sleep"


func _is_asleep() -> bool:
	return chick.brain.current != null and chick.brain.current.kind == &"sleep"


func _start(
	what: StringName, priority: int, seconds: float, hold: float, icon: StringName = &""
) -> void:
	var intent := Intent.new(what, priority, seconds, hold)
	intent.icon = icon
	chick.brain.start(intent)
