class_name Friend
extends RefCounted
## Druhé kuřátko, to nevybrané. Vězí v roští, dokud ho hráč nevysvobodí, a potom chodí s námi.
## Kde hráče vidí, jde rovnou za ním, jinak po jeho stopě. Projde proto všude, kudy prošel on.
## Do rybníka za ním vleze a nad vodou letí jen s ním, nebo když ho dohání. V proudu letí vždycky.
## Nejí, neunaví se, nejde mu ublížit a hráči nic nebere ani nedává (H116).
## Tady je, co zrovna dělá. Kde smí stát, je ve FriendPlace, hráčova stopa ve FriendTrail.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const CHICK := "res://content/chicks/%s/chick.tres"
## Skutek, po kterém se přidá, a místo na mapě, kde do té doby čeká. Odkud se bere, ví FriendRescue.
const FREE := &"friend_free"
const HIDEOUT := &"hideout"
## Skutek: v lehčí hře už z roští jednou vykouklo.
const PEEKED := &"friend_peeked"
const PEEK_SECONDS := 2.4
const JOY_SECONDS := 2.6
const JOY_HOLD := 1.2
const JOY_PRIORITY := 48
const SLEEP_PRIORITY := 100
## Jak daleko od hráče se rozejde za ním, kde se zastaví a kde už by mu bylo moc blízko.
const STARTS := 1.9
const STOPS := 1.5
const CLOSEST := 1.15
## Dál už se drží stopy a nehledá místo vedle. Ještě dál hráče ztratilo a doběhne ho zkratkou.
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
## Jak široko a jak daleko za sebou kuřátko zakrývá zem. Kamera se dívá šikmo.
const HIDES := Vector2(0.9, 2.2)
const BESIDE: Array[float] = [1.3, 1.7, 2.2]
## Kde vedle něj spí.
const IN_BED: Array[float] = [0.9, 1.2, 1.6]

var chick: Character
## Komu se vyhýbá navíc, třeba vlkovi. Hráče nezastaví.
var avoids: Array[ObstacleData] = []
var _player: Character
var _level: Level
var _place: FriendPlace
var _trail: FriendTrail
var _is_out: bool = false
var _has_met: bool = false
## Kam právě skáče z houští a kam uhýbá. INF znamená nikam.
var _leaps_to: Vector2 = Vector2.INF
var _aside: Vector2 = Vector2.INF
var _is_following: bool = false
var _still: float = 0.0
var _near: float = 0.0
var _until_search: float = 0.0
## Stojí tam, kde se stát dá. Na místě se to ověřuje jen občas, překážky se mění málokdy.
var _is_steady: bool = true
var _steady_place: Vector2 = Vector2.INF
var _until_check: float = 0.0
var _stuck: float = 0.0
## Je s hráčem ve vodě po svých, neletí nad ní.
var _wades: bool = false
var _has_detoured: bool = false


func _init(player: Character) -> void:
	_player = player
	var others := CHICKS.filter(func(id: StringName) -> bool: return id != player.data.id)
	chick = Character.new(load(CHICK % others[0]) as CharacterData, Vector2.ZERO)
	_place = FriendPlace.new(chick, player)
	_trail = FriendTrail.new(chick, player, _place)


## Hráč je na jiné mapě. Kde přesně, řekne až arrive().
func enter(level: Level) -> void:
	_level = level
	_place.enter(level)
	_trail.enter(level)
	if not _is_out:
		chick.position = level.map.places.get(HIDEOUT, Vector2.ZERO)


## Hráč se objevil jinde: po přechodu, po návratu nebo po načtení hry. Kuřátko je hned u něj.
func arrive() -> void:
	if not _is_out and not _player.deeds.has(FREE):
		return
	if not _is_out:
		_is_out = true
		_has_met = true
	_place.look_around(avoids)
	chick.leap.land()
	chick.brain.stop()
	_leaps_to = Vector2.INF
	var place := _place.near(_player.position, BESIDE, false)
	chick.position = place if place.is_finite() else _place.closest_to_player()
	chick.facing = _player.facing
	_forget_trail()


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
		if event.kind == &"thicket_rustled" and _may_peek():
			_player.remember(PEEKED)
			chick.facing = Vector2.DOWN
			# Ukazuje, koho se bojí.
			_start(&"peek", JOY_PRIORITY, PEEK_SECONDS, PEEK_SECONDS, &"wolf")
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
		return _come_out() if _player.deeds.has(FREE) else []
	if chick.action() == &"curl" and chick.brain.is_holding():
		# Je u mámy pod křídlem.
		return []
	if _leaps_to.is_finite():
		_leap(delta)
		return []
	_place.look_around(avoids)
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
	_mind_water(delta)
	return _meet() if _can_meet() else []


func _may_peek() -> bool:
	return _player.rules.friend_peeks and not _player.deeds.has(PEEKED)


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
		_place.look_around(avoids)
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
	_is_steady = _place.stands(chick.position)


## Pamatuje si, kudy hráč šel, jak dlouho stojí a jak dlouho je nablízku.
func _watch(delta: float) -> void:
	var is_moving := _player.walking or _player.leap.is_airborne()
	_still = 0.0 if is_moving else _still + delta
	if is_moving:
		_until_search = minf(_until_search, SEARCH_EVERY)
	_near = _near + delta if _gap() <= HURRIES else 0.0
	_until_search -= delta
	_trail.watch()


func _accompany(delta: float) -> void:
	if _gap() > LOST:
		_take_shortcut()
	if _aside.is_finite():
		_step_aside(delta)
		return
	if _is_in_way() and _until_search <= 0.0:
		_until_search = SEARCH_EVERY
		_aside = _place.near(chick.position, BESIDE, _player.walking)
		var is_better := _aside.is_finite() and not _place.is_in_way(_aside, _still > PATIENCE)
		if _place.blocks_rock(chick.position) and _aside.is_finite():
			is_better = not _place.blocks_rock(_aside)
		if not _player.walking and not is_better:
			_aside = Vector2.INF
			_until_search = GIVES_UP_FOR
		if _aside.is_finite():
			_step_aside(delta)
			return
	_follow(delta)


func _follow(delta: float) -> void:
	# Kameni a nad vodou uhne o kus dál, než odkud jinak vychází. Hned by se vracelo a pobíhalo
	# sem a tam.
	var starts := HURRIES if _level.rocks.rock_here() >= 0 or not _is_steady else STARTS
	var may_stay := _is_steady or _place.is_player_in_water
	var may_cross := _place.may_cross_water()
	if not _is_following and _gap() <= starts and may_stay:
		return
	var target := Vector2.INF
	var left := 0.0
	if _trail.sees:
		target = _player.position.move_toward(chick.position, STOPS)
		left = _gap() - STOPS
	else:
		var last := _trail.last_stop()
		var crumbs := _trail.crumbs
		if last >= 0:
			target = crumbs[0]
			left = chick.position.distance_to(target) + CRUMB * last
		elif not crumbs.is_empty() and _place.is_clear(chick.position, crumbs[0], may_cross):
			# Zastavit se dá kdekoli, na dalekou stopu čekat nemusí. Přes vodu, jen když smí nad ni.
			target = crumbs[0]
			left = _gap() - STOPS
		elif may_stay and not crumbs.is_empty() and _gap() > HURRIES and _until_search <= 0.0:
			_aside = _place.pad_by_player()
			if not _aside.is_finite():
				# Stopa vede místem, kam nesmí, třeba kolem medvěda. Příště půjde jinudy.
				_until_search = SEARCH_EVERY if _take_way() else GIVES_UP_FOR
			return
	_is_following = left > 0.05
	if not _is_following:
		_has_detoured = false
		if not may_stay:
			_aside = _place.landing()
		return
	_move(target, clampf(left * HASTE, SLOWEST, FASTEST), delta)
	_mind_being_stuck(delta)


## Uhne, dokud má proč. Když mezitím hráč odejde, jde zase za ním.
func _step_aside(delta: float) -> void:
	_move(_aside, ASIDE_SPEED, delta)
	var is_there := chick.position.distance_to(_aside) < 0.1
	var is_left := _player.walking and _gap() > STARTS and not _is_in_way()
	if is_there or is_left or not chick.walking or _aside.distance_to(_player.position) > FARTHEST:
		_aside = Vector2.INF
		_is_following = false
	if not _is_steady:
		_mind_being_stuck(delta)


## Překáží: je hráči moc blízko nebo v cestě. Když hráč stojí, i kdyby ho zakrývalo
## nebo stálo na místě, kde chce něco dělat.
func _is_in_way() -> bool:
	return _place.is_in_way(chick.position, _still > PATIENCE)


func _sleep_beside(delta: float) -> void:
	if _is_asleep():
		return
	var seconds_left := _player.brain.current.seconds_left
	var is_in_time := seconds_left > 1.0
	if not _level.beds.is_empty() and is_in_time and _goes_to_bed(_level.beds[1], delta):
		return
	if not _aside.is_finite() or _aside.distance_to(_player.position) > IN_BED[-1] + 0.1:
		_aside = _place.near(chick.position, IN_BED, false)
		if not _aside.is_finite() and not _is_steady:
			_aside = _place.landing()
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
	chick.position = _place.step(motion)
	if motion.length() > 0.001:
		chick.facing = motion.normalized()
	chick.walking = chick.position.distance_to(before) > motion.length() * 0.1


## Vedle hráče v rybníku se brodí, jinak se nad vodou drží ve vzduchu a vzlétne kousek před ní.
## S letícím hráčem letí taky.
func _mind_water(delta: float) -> void:
	var height := 0.0
	var is_wet := _place.is_over_water(chick.position)
	_wades = _may_wade(is_wet)
	var is_by_water := chick.walking and _place.is_over_water(chick.position + chick.facing * CRUMB)
	if (is_wet or is_by_water) and not _wades:
		height = FLUTTER
	if _player.leap.flying and _is_following:
		height = maxf(height, 0.8 * _player.leap.height)
	if height > 0.0:
		chick.leap.hover(height, delta)
	else:
		chick.leap.tick(delta)
	# Překážka mohla vyrůst až teď, třeba odvalený kámen.
	if not chick.walking and not _is_steady:
		chick.position = _place.step(Vector2.ZERO)


## Proud by ho odnesl, v jezeře proto jen létá. Kdo už je ve vodě, ten z ní za hráčem vyjde po svých
## a vzlétne, až když mu hráč uteče.
func _may_wade(is_wet: bool) -> bool:
	if _level.map.has_current or _player.leap.flying:
		return false
	if not _place.is_player_in_water and not (is_wet and _wades):
		return false
	return _gap() <= (FARTHEST if _wades else HURRIES)


func _mind_being_stuck(delta: float) -> void:
	_stuck = 0.0 if chick.walking else _stuck + delta
	if _stuck < STUCK_AFTER:
		return
	_stuck = 0.0
	# Hráč je u medvěda, kterého drží vlk. Tam za ním nesmí, počká, až se vrátí.
	if _is_steady and _gap() <= LOST and not _place.fits(_player.position):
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
	_trail.skip_to(RUNS_FROM)


func _take_way() -> bool:
	if not _trail.find_way():
		return false
	_is_following = true
	return true


func _forget_trail() -> void:
	_trail.forget()
	_aside = Vector2.INF
	_is_following = false
	_has_detoured = false
	_stuck = 0.0
	_still = 0.0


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
