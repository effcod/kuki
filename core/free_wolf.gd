class_name FreeWolf
extends RefCounted
## Vysvobozený vlk, kamarád kuřátka. Má radost, dá kuřátku píšťalku a odběhne domů.
## Na zapískání přiběhne na kterékoli mapě, chvíli zůstane poblízku a zase odběhne.
## Vlka v pasti řídí TrappedWolf, tenhle po něm převezme místo. Překážka to není.
## Na louce má domov v pelíšku, viz WolfBed.

const GIFT := &"whistle_given"
## Skutky: FREE je vysvobozený vlk a píšťalka, čeká na něj další příběh. CALLED znamená,
## že hráč píšťalku už zkusil.
const FREE := &"wolf_free"
const CALLED := &"wolf_called"
const HEARD_TO := 14.0
const PRIORITY := 10
## Kudy projde kuřátko, tudy se protáhne i on. Stát ale chce, kde je na něj místo.
const RADIUS := 0.42
## Radost po otevření pasti a po přivítání kuřátek. Když se nepřivítají, déle nečeká.
const JOY_SECONDS := 2.6
const BARKS_AFTER := 0.8
const LONGEST_JOY := 8.0
## Předání píšťalky: nejdřív ji v tlamě ukazuje. Kdy ji pustí, předvádí stejně WolfBody.
const SHOWS_SECONDS := 0.9
## Dosáhne z každého místa BESIDE, jinak by na nejvzdálenějším čekal pořád.
const GIVE_REACH := 2.8
const GIVE_SECONDS := 1.4
const GIVES_AFTER := 0.7
## Do pěti vteřin musí být u kuřátka, i kdyby před ním hráč utíkal.
const ARRIVES_IN := 3.0
const RUN_SPEED := 6.0
const TOP_SPEED := 11.0
const TROT_SPEED := 3.6
const STAYS_SECONDS := 20.0
const CHEER_SECONDS := 1.5
## Kde u kuřátka stojí, odkud se rozejde za ním a odkud už běží.
const BESIDE: Array[float] = [1.8, 2.2, 2.7]
const FOLLOWS_FROM := 3.3
const RUNS_FROM := 5.0
const TOO_CLOSE := 1.15
## Jak daleko stranou od rampy a dveří čeká a o kolik smí být kuřátko blíž ke kameře.
const DOORWAY := 2.0
const BEHIND := 0.5
## Kdo jde proti němu, tomu uhne už odsud.
const MAKES_WAY := 1.7
const WAYS := 16
## Kudy před kuřátkem neběhá, když nemusí.
const IN_FRONT := Vector2(0, 0.9)
const IN_FRONT_RADIUS := 0.4
## Jak často smí hledat cestu a za jak dlouho uhne, když kuřátko zakrývá.
const LOOKS_EVERY := 0.4
const PATIENCE := 0.8
## Odsud už skočí do pelíšku.
const BY_BED := 0.1
## Síť, ve které hledá místo za okrajem obrazovky, a kolik cest nejvýš zkusí.
const GRID := 1.5
const MOST_WAYS := 3
## O kolik dál raději poběží, než aby přiběhl shora nebo zdola.
const ACROSS := 1.2

var character: Character
## Co právě dělá: trapped, rejoicing, giving, coming, staying, holding (drží medvěda),
## hauling (běží odtáhnout kládu), leaving, sleeping (v pelíšku) nebo away (je doma a kuřátko
## na jiné mapě).
var phase: StringName = &"trapped"
## Jak dlouho ještě u kuřátka zůstane.
var stays_left: float = 0.0
var _chick: Character
var _friend: Character
var _level: Level
var _walkable: Walkable
var _walk: PathWalk
## Pelíšek, jen na louce. Jinde je prázdný.
var _bed: WolfBed
## Jak drží medvěda, jen v medvědím lese. Jinde je prázdné.
var _hold: BearHold
var _haul: LogHaul
var _speed: float = RUN_SPEED
var _since: float = 0.0
var _until_look: float = 0.0
var _hides_for: float = 0.0
## Kdy se přestane radovat a půjde dát píšťalku.
var _rejoices_to: float = LONGEST_JOY
var _news: Array[WorldEvent] = []


func _init(chick: Character, friend: Character) -> void:
	_chick = chick
	_friend = friend
	character = Character.new(load(TrappedWolf.WOLF) as CharacterData, Vector2.ZERO)


func is_shown() -> bool:
	return phase != &"trapped" and phase != &"away"


## Kudy se mu má vyhnout druhé kuřátko. Hráče nezastaví a kolem běžícího vlka se neuhýbá.
func body() -> Array[ObstacleData]:
	if not is_shown() or character.walking or phase == &"sleeping":
		return []
	return TrappedWolf.parts(character.position, character.facing)


## Zastaví se uprostřed kroku. Rozběhne se zase sám, viz _run().
func stand_still() -> void:
	character.walking = false
	if _does(&"run"):
		character.brain.stop()


## Jak vysoko nad zemí stojí nebo leží. V pelíšku je pod ním sláma.
func height() -> float:
	return _bed.height(character.position) if _bed else 0.0


## Hráč je na jiné mapě. Kde přesně, řekne až arrive().
func enter(level: Level) -> void:
	_level = level
	_walkable = Walkable.new(level.map, false)
	_walk = PathWalk.new(character, level.map, RADIUS)
	_bed = (level as MeadowLevel).bed if level is MeadowLevel else null
	_hold = null
	_haul = null
	if level is BearLevel:
		_hold = BearHold.new(character, _chick, level as BearLevel)
		_haul = LogHaul.new(character, _chick, level as BearLevel)


## Hráč se objevil jinde: po přechodu, po návratu nebo po načtení hry.
func arrive() -> void:
	_walk.stop()
	if phase == &"holding":
		if _hold:
			_hold.let_go()
		character.wish = &""
		phase = &"staying"
	elif phase == &"hauling":
		phase = &"staying"
	character.leap.land()
	var is_loaded := phase == &"trapped" and _chick.deeds.has(&"trap_open")
	if is_loaded:
		# Hra se načetla po otevření pasti. Co předtím nestihl, to už se stalo.
		_give_whistle()
	if _bed:
		_bed.arrive(_chick)
	match phase:
		&"trapped":
			if is_loaded:
				_vanish()
		&"rejoicing", &"giving":
			# Píšťalku kuřátku donese i na jinou mapu.
			if _chick.deeds.has(FREE):
				_vanish()
			else:
				_run_from_afar(&"giving")
		&"coming":
			_run_from_afar(&"coming")
		&"staying":
			character.brain.stop()
			character.position = _chick.position
			character.position = _place_beside()
		&"leaving", &"sleeping", &"away":
			_vanish()


func perceive(event: WorldEvent) -> void:
	match event.kind:
		&"trap_opened":
			character.position = event.position
			character.facing = TrappedWolf.FACING
			_enter_phase(&"rejoicing")
			_rejoices_to = LONGEST_JOY
			_start(&"cheer", JOY_SECONDS)
		&"friend_met":
			if phase == &"rejoicing":
				_rejoices_to = maxf(_since, JOY_SECONDS) + JOY_SECONDS
				_start(&"cheer", _rejoices_to - _since)
				_bark()
		&"whistled":
			_hear_whistle()


func tick(delta: float) -> Array[WorldEvent]:
	var events := _news
	_news = []
	var before := _since
	_since += delta
	_until_look -= delta
	character.walking = false
	var finished := character.brain.tick(delta)
	if _bed:
		_bed.prepare(_chick)
		if _bed.is_hopping():
			if _bed.tick_hop(character, delta):
				_land()
			return events
	if _hold:
		_mind_bear()
		_mind_log()
	match phase:
		&"rejoicing":
			if before < BARKS_AFTER and _since >= BARKS_AFTER:
				_bark()
			_rejoice(delta)
		&"giving":
			_give(delta, finished, events)
		&"coming":
			_come(delta, events)
		&"staying":
			_stay(delta)
		&"holding":
			_hold_bear(delta, events)
		&"hauling":
			_haul.tick(delta, events)
		&"leaving":
			_leave(delta)
		&"sleeping":
			_bed.rest(character, _chick)
		&"away":
			if _bed and _bed.is_ready:
				_vanish()
	if is_shown() and _is_in_danger():
		_step_aside(delta)
	return events


## Jde medvěd po kuřátku? Kdo je u něj, běží mu do cesty. Kdo k němu teprve běží, jen když
## medvěd dobíhá dřív.
func _mind_bear() -> void:
	var is_beside := phase == &"staying" and stays_left > 0.0 and _hold.is_needed()
	var is_urgent := phase == &"coming" and _hold.is_urgent()
	if not is_beside and not is_urgent:
		return
	_enter_phase(&"holding")
	_hold.start(is_urgent)


## Medvěd je pryč a vchod do stromu zavalený. Kdo je v lese, běží ke kládě, i když už odcházel.
func _mind_log() -> void:
	if phase in [&"coming", &"staying", &"leaving"] and _haul.is_needed():
		_walk.stop()
		_enter_phase(&"hauling")
		stays_left = STAYS_SECONDS
		_haul.start()
	elif phase == &"hauling" and not _haul.is_needed() and character.brain.current == null:
		# Dokud ho Reunion nechá sedět, kouká se na mámu.
		_enter_phase(&"staying")


func _hold_bear(delta: float, events: Array[WorldEvent]) -> void:
	var is_holding := _hold.tick(delta, events)
	stays_left = _hold.seconds_left
	if is_holding:
		return
	_walk.stop()
	if _hold.is_still_expected():
		_run_here(&"coming")
		return
	_enter_phase(&"staying" if stays_left > 0.0 else &"leaving")
	if phase == &"staying":
		_start(&"cheer", CHEER_SECONDS)


func _rejoice(delta: float) -> void:
	if _walk.is_going() or _should_make_room():
		_run(delta)
		if not _walk.is_going():
			_start(&"cheer", CHEER_SECONDS)
	else:
		character.look_at(_chick.position)
		if character.brain.current == null:
			_start(&"calm", INF)
	if _since >= _rejoices_to:
		_enter_phase(&"giving")


## Přinese píšťalku v tlamě ke kuřátku. Předá mu ji, až když kuřátko nic nedělá a může se dívat.
func _give(delta: float, finished: Intent, events: Array[WorldEvent]) -> void:
	if finished != null and finished.kind == &"give":
		_enter_phase(&"staying")
		stays_left = CHEER_SECONDS
		_start(&"cheer", CHEER_SECONDS)
		return
	if _does(&"give"):
		var is_dropped := character.brain.current.seconds_left <= GIVE_SECONDS - GIVES_AFTER
		if is_dropped and not _chick.deeds.has(FREE):
			character.carrying = &""
			character.wish = &""
			_give_whistle()
			events.append(WorldEvent.new(GIFT, _chick.position, HEARD_TO, character.position))
		return
	character.carrying = &"whistle"
	character.wish = &"whistle"
	if _gap() > GIVE_REACH or _walk.is_going() or _should_make_room():
		_follow(delta, true)
	elif _since < SHOWS_SECONDS or _is_chick_busy():
		_wait()
	else:
		character.look_at(_chick.position)
		_start(&"give", GIVE_SECONDS)


func _give_whistle() -> void:
	_chick.remember(FREE)
	if not _chick.things.has(&"whistle"):
		_chick.things.append(&"whistle")


func _come(delta: float, events: Array[WorldEvent]) -> void:
	_follow(delta, true)
	# Ke stojícímu kuřátku doběhne až na své místo, jdoucí stačí dohnat.
	if _walk.is_going() and not (_chick.walking and _gap() <= BESIDE[1]):
		return
	_walk.stop()
	_enter_phase(&"staying")
	stays_left = STAYS_SECONDS
	character.look_at(_chick.position)
	_start(&"cheer", CHEER_SECONDS)
	events.append(WorldEvent.new(&"wolf_came", character.position, HEARD_TO))


func _stay(delta: float) -> void:
	stays_left -= delta
	var is_moving := _chick.walking or _chick.leap.is_airborne()
	var is_pushed := (is_moving and distance() < MAKES_WAY) or _is_in_danger()
	if _does(&"cheer") and not is_pushed:
		character.look_at(_chick.position)
		return
	if stays_left <= 0.0:
		_walk.stop()
		_enter_phase(&"leaving")
		return
	_hides_for = _hides_for + delta if _is_in_way() else 0.0
	if _walk.is_going() or is_pushed or _gap() > FOLLOWS_FROM or _hides_for > PATIENCE:
		_follow(delta, is_pushed or _gap() > RUNS_FROM)
	else:
		_wait()


## Na louce běží do pelíšku, jinde za okraj obrazovky. Když se tam mezitím hráč dívá, běží dál.
func _leave(delta: float) -> void:
	if not _walk.is_going() and _bed and _bed.is_ready:
		var edge := _edge_of_bed(character.position)
		if character.position.distance_to(edge) < BY_BED:
			_bed.hop_in(character)
			return
		if edge.is_finite():
			_speed = RUN_SPEED
			_go(edge)
	elif not _walk.is_going():
		if not Sight.shows(_level.map, _chick.position, character.position):
			_vanish()
			return
		_go(_out_of_sight(character.position))
		_speed = RUN_SPEED
	_run(delta)


## Je doma. Na louce leží v pelíšku, jinde není vidět.
func _vanish() -> void:
	character.brain.stop()
	var is_here := _bed != null and _bed.is_ready
	_enter_phase(&"sleeping" if is_here else &"away")
	if is_here:
		_bed.lie_down(character, _chick)


## Přeskočil okraj pelíšku. Koho mezitím kuřátko zavolalo, ten hned skočí zase ven.
func _land() -> void:
	if phase == &"leaving":
		_vanish()
	elif _bed.holds(character.position):
		_get_up()
	else:
		_run_here(phase)


func _get_up() -> void:
	_bed.hop_out(character, _edge_of_bed(_meeting_place()))


func _edge_of_bed(toward: Vector2) -> Vector2:
	return _bed.edge(toward, RADIUS, _level.obstacles(), [_chick, _friend])


func _hear_whistle() -> void:
	_chick.remember(CALLED)
	match phase:
		&"away", &"sleeping":
			_run_from_afar(&"coming")
		&"leaving":
			if _bed and _bed.is_hopping():
				_enter_phase(&"coming")
			else:
				_run_here(&"coming")
		&"staying":
			_walk.stop()
			_start(&"cheer", CHEER_SECONDS)
			_bark()
		&"holding", &"hauling":
			_bark()


## Vyběhne z pelíšku, nebo zpoza okraje obrazovky, když je odtud pelíšek daleko.
func _run_from_afar(next: StringName) -> void:
	if _bed and _bed.is_start(_chick):
		_bed.lie_down(character, _chick)
		_enter_phase(next)
		_get_up()
		return
	character.position = _out_of_sight(_meeting_place())
	_run_here(next)


func _run_here(next: StringName) -> void:
	character.brain.stop()
	_enter_phase(next)
	_look_for_way()
	_speed = clampf(_walk.left() / ARRIVES_IN, RUN_SPEED, TOP_SPEED)


func _enter_phase(next: StringName) -> void:
	phase = next
	_since = 0.0
	_until_look = 0.0
	_hides_for = 0.0


## Jde ke kuřátku. Hráč se hýbe, cestu proto každou chvíli najde znovu.
func _follow(delta: float, is_hurrying: bool) -> void:
	if _until_look <= 0.0 and (_chick.walking or not _walk.is_going()):
		_look_for_way()
	if is_hurrying:
		_run(delta)
	else:
		if _does(&"run") or _does(&"calm"):
			character.brain.stop()
		_walk.tick(delta, TROT_SPEED)
	if not character.walking:
		_wait()


func _look_for_way() -> void:
	_until_look = LOOKS_EVERY
	_hides_for = 0.0
	_go(_place_beside())


## Stojící kuřátka oběhne, k jdoucím by se cesta měnila pořád.
func _go(place: Vector2) -> void:
	var extra := _level.obstacles() + _level.dangers
	_walk.stop()
	if not _chick.walking:
		var chicks: Array[ObstacleData] = []
		for other: Character in [_chick, _friend]:
			chicks.append(ObstacleData.create(&"chick", other.position, other.data.radius))
		# Radši proběhne za hráčovým kuřátkem než před ním, tam by ho zakryl.
		var front := ObstacleData.create(&"chick", _chick.position + IN_FRONT, IN_FRONT_RADIUS)
		if character.position.distance_to(front.position) > front.radius + RADIUS:
			chicks.append(front)
		_walk.go(place, extra + chicks)
	if not _walk.is_going():
		_walk.go(place, extra)


func _run(delta: float) -> void:
	if not _does(&"run"):
		_start(&"run", INF)
	_walk.tick(delta, _speed)


func _wait() -> void:
	character.look_at(_chick.position)
	if not _does(&"calm"):
		_start(&"calm", INF)


## Kde se ke kuřátku připojí. Do domečku se nevejde, počká přede dveřmi.
func _meeting_place() -> Vector2:
	return _level.map.door if _level.map.is_on_home(_chick.position) else _chick.position


func distance() -> float:
	return character.position.distance_to(_chick.position)


func _gap() -> float:
	return character.position.distance_to(_meeting_place())


## Místo po boku kuřátka, kde nikomu nepřekáží a nezakrývá ho. Kdo je v domečku, na toho čeká
## vedle dveří. K tomu, kdo je ve vodě nebo na leknínu, se dobrodí.
func _place_beside() -> Vector2:
	var center := _meeting_place()
	var extra := _level.obstacles() + _level.dangers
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
		for radius: float in [character.data.radius, RADIUS]:
			for place in places:
				if _walkable.is_free(place, radius, extra, wades):
					return place
	return _walkable.nearest_free(center, RADIUS, extra)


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
		# Komu dává píšťalku, tomu smí stát před očima.
		if not phase in [&"rejoicing", &"giving"]:
			cost += 2.0 * maxf(0.0, ahead - 0.3)
	# Kdo teprve přibíhá, zastaví se u kuřátka na té straně, ze které běží.
	var to_friend := _friend.position - _chick.position
	var from_friend := place - _chick.position - to_friend.limit_length(Friend.STARTS)
	cost += 5.0 * maxf(0.0, 1.8 - Vector2(from_friend.x, from_friend.y * 0.6).length())
	if _chick.is_tapped():
		cost += 5.0 * maxf(0.0, 2.5 - place.distance_to(_chick.brain.current.target))
	return cost


## Je moc blízko běžícího medvěda.
func _is_in_danger() -> bool:
	return _level.dangers.any(
		func(danger: ObstacleData) -> bool:
			return character.position.distance_to(danger.position) < danger.radius + RADIUS
	)


## Uskočí, i když zrovna běží jinam. Medvěd ho tak nikdy nesrazí.
func _step_aside(delta: float) -> void:
	var walls := _level.obstacles() + _level.dangers
	var free := _walkable.move(character.position, Vector2.ZERO, RADIUS, walls, true)
	character.position = character.position.move_toward(free, TOP_SPEED * delta)


## Stojí na kuřátku nebo ho zakrývá.
func _is_in_way() -> bool:
	return _covers(character.position)


func _covers(place: Vector2) -> bool:
	var away := place - _chick.position
	return away.length() < TOO_CLOSE or (absf(away.x) < 1.2 and away.y > 0.0 and away.y < 2.6)


## Vydá se vedle stojícího kuřátka, když ho při radosti nebo s píšťalkou zakrývá. Jen když tam
## bude vidět, jinak by pobíhal pořád.
func _should_make_room() -> bool:
	if _chick.walking or not _is_in_way() or _until_look > 0.0:
		return false
	_look_for_way()
	_speed = RUN_SPEED
	if _covers(_walk.goal()):
		_walk.stop()
	return _walk.is_going()


## Nejbližší volné místo, které hráč nevidí. Raději po straně obrazovky, tam je vlk vidět nejdéle,
## a na té, kde je domov.
func _out_of_sight(from: Vector2) -> Vector2:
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
	var extra := _level.obstacles() + _level.dangers
	var best := _level.map.door
	var lowest := INF
	var tried := 0
	for place in places:
		if tried == MOST_WAYS or costs[place] >= lowest:
			break
		if not _walkable.is_free(place, RADIUS, extra):
			continue
		tried += 1
		var detour := _walk.distance(from, place, extra) - from.distance_to(place)
		if costs[place] + detour < lowest:
			lowest = costs[place] + detour
			best = place
	return best


func _bark() -> void:
	_news.append(WorldEvent.new(&"wolf_cheered", character.position, HEARD_TO))


## Něco dělá, spí nebo je ve vzduchu.
func _is_chick_busy() -> bool:
	return _chick.brain.is_holding() or _chick.leap.is_airborne()


func _does(what: StringName) -> bool:
	return character.brain.current != null and character.brain.current.kind == what


func _start(what: StringName, seconds: float) -> void:
	character.brain.start(Intent.new(what, PRIORITY, seconds))
