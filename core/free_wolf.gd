class_name FreeWolf
extends LedAnimal
## Vysvobozený vlk, kamarád kuřátka. Má radost, dá kuřátku píšťalku a odběhne domů.
## Na zapískání přiběhne na kterékoli mapě, chvíli zůstane poblízku a zase odběhne.
## Vlka v pasti řídí TrappedWolf, tenhle po něm převezme místo. Překážka to není.
## Tady je, co zrovna dělá. Jak chodí, je ve WolfWalk, jak drží medvěda, v BearHold, jak běží
## ke kládě, v LogHaul a co dělá v pelíšku, ve WolfBed.

const GIFT := &"whistle_given"
## Skutky: FREE je vysvobozený vlk a píšťalka, čeká na něj další příběh. CALLED znamená,
## že hráč píšťalku už zkusil.
const FREE := &"wolf_free"
const CALLED := &"wolf_called"
const HEARD_TO := 14.0
## Kudy projde kuřátko, tudy se protáhne i on. Stát ale chce, kde je na něj místo.
const RADIUS := 0.42
## Radost po otevření pasti a po přivítání kuřátek. Když se nepřivítají, déle nečeká.
const JOY_SECONDS := 2.6
const BARKS_AFTER := 0.8
## Předání píšťalky: nejdřív ji v tlamě ukazuje. Kdy ji pustí, předvádí stejně WolfBody.
const SHOWS_SECONDS := 0.9
## Dosáhne z každého místa WolfWalk.BESIDE, jinak by na nejvzdálenějším čekal pořád.
const GIVE_REACH := 2.8
const GIVE_SECONDS := 1.4
const GIVES_AFTER := 0.7
const STAYS_SECONDS := 20.0
const CHEER_SECONDS := 1.5
## Odkud se za kuřátkem rozejde a odkud už běží.
const FOLLOWS_FROM := 3.3
const RUNS_FROM := 5.0
## Kdo jde proti němu, tomu uhne už odsud.
const MAKES_WAY := 1.7
## Odsud už skočí do pelíšku.
const BY_BED := 0.1

## Co právě dělá: trapped, rejoicing, giving, coming, staying, holding (drží medvěda),
## hauling (běží ke kládě, čeká u ní nebo táhne), leaving, sleeping (v pelíšku) nebo away (je doma
## a kuřátko na jiné mapě).
var phase: StringName = &"trapped"
## Jak dlouho ještě u kuřátka zůstane.
var stays_left: float = 0.0
var _friend: Character
var _level: Level
var _walk: WolfWalk
## Pelíšek, jen na louce. Jinde je prázdný.
var _bed: WolfBed
## Jak drží medvěda, jen v medvědím lese. Jinde je prázdné.
var _hold: BearHold
var _haul: LogHaul
var _since: float = 0.0
## Kdy se přestane radovat a půjde dát píšťalku.
var _rejoices_to: float = Tuning.WOLF_WAITS_FOR_CHICKS
var _news: Array[WorldEvent] = []


func _init(chick: Character, friend: Character) -> void:
	_chick = chick
	_friend = friend
	character = Character.new(load(TrappedWolf.WOLF) as CharacterData, Vector2.ZERO)
	_walk = WolfWalk.new(character, chick, friend)


func is_shown() -> bool:
	return phase != &"trapped" and phase != &"away"


## Kudy se mu má vyhnout druhé kuřátko. Hráče nezastaví a kolem běžícího vlka se neuhýbá.
func body() -> Array[ObstacleData]:
	if not is_shown() or character.walking or phase == &"sleeping":
		return []
	return TrappedWolf.parts(character.position, character.facing)


## Zastaví se uprostřed kroku. Rozběhne se zase sám, viz WolfWalk.run().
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
	_walk.enter(level)
	_bed = (level as MeadowLevel).bed if level is MeadowLevel else null
	_hold = null
	_haul = null
	character.wish = &""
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
			character.position = _walk.beside()
		&"leaving", &"sleeping", &"away":
			_vanish()


func perceive(event: WorldEvent) -> void:
	match event.kind:
		&"trap_opened":
			character.position = event.position
			character.facing = TrappedWolf.FACING
			_enter_phase(&"rejoicing")
			_rejoices_to = Tuning.WOLF_WAITS_FOR_CHICKS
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
	_walk.tick(delta)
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
		var may_help := phase in [&"coming", &"staying", &"leaving", &"hauling"]
		(_level as BearLevel).has_wolf_to_help = may_help and _haul.is_close()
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
	if _hold and phase in [&"coming", &"staying", &"leaving"]:
		# Dokud je medvěd v lese, ukazuje na úl, i když medvěd hvizd neslyšel a spí.
		var shows_hive := phase != &"leaving" and _hold.is_hive_there()
		character.wish = &"hive" if shows_hive else &""
	if is_shown() and _walk.is_in_danger():
		_walk.step_aside(delta)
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


## Medvěd je pryč a vchod do stromu zavalený, nebo se do klády opřelo kuřátko. Kdo je v lese, běží
## ke kládě, i když už odcházel.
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
	if _walk.is_going() or _walk.make_room():
		_walk.run(delta)
		if not _walk.is_going():
			_start(&"cheer", CHEER_SECONDS)
	else:
		character.look_at(_chick.position)
		if character.brain.current == null:
			_start(&"calm")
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
	if _walk.gap() > GIVE_REACH or _walk.is_going() or _walk.make_room():
		_walk.follow(delta, true)
	elif _since < SHOWS_SECONDS or _is_chick_busy():
		_walk.wait()
	else:
		character.look_at(_chick.position)
		_start(&"give", GIVE_SECONDS)


func _give_whistle() -> void:
	_chick.remember(FREE)
	if not _chick.things.has(&"whistle"):
		_chick.things.append(&"whistle")


func _come(delta: float, events: Array[WorldEvent]) -> void:
	_walk.follow(delta, true)
	# Ke stojícímu kuřátku doběhne až na své místo, jdoucí stačí dohnat.
	if _walk.is_going() and not (_chick.walking and _walk.gap() <= WolfWalk.BESIDE[1]):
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
	var is_pushed := (is_moving and distance() < MAKES_WAY) or _walk.is_in_danger()
	if _does(&"cheer") and not is_pushed:
		character.look_at(_chick.position)
		return
	if stays_left <= 0.0:
		_walk.stop()
		_enter_phase(&"leaving")
		return
	var is_hiding := _walk.hides_too_long(delta)
	if _walk.is_going() or is_pushed or _walk.gap() > FOLLOWS_FROM or is_hiding:
		_walk.follow(delta, is_pushed or _walk.gap() > RUNS_FROM)
	else:
		_walk.wait()


## Na louce běží do pelíšku, jinde za okraj obrazovky. Když se tam mezitím hráč dívá, běží dál.
func _leave(delta: float) -> void:
	if not _walk.is_going() and _bed and _bed.is_ready:
		var edge := _edge_of_bed(character.position)
		if character.position.distance_to(edge) < BY_BED:
			_bed.hop_in(character)
			return
		if edge.is_finite():
			_walk.run_to(edge)
	elif not _walk.is_going():
		if not Sight.shows(_level.map, _chick.position, character.position):
			_vanish()
			return
		_walk.run_to(_walk.out_of_sight(character.position))
	_walk.run(delta)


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
	_bed.hop_out(character, _edge_of_bed(_walk.meeting_place()))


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
	character.position = _walk.out_of_sight(_walk.meeting_place())
	_run_here(next)


func _run_here(next: StringName) -> void:
	character.brain.stop()
	_enter_phase(next)
	_walk.hurry()


func _enter_phase(next: StringName) -> void:
	phase = next
	_since = 0.0
	_walk.start_over(next in [&"rejoicing", &"giving"])


func _bark() -> void:
	_news.append(WorldEvent.new(&"wolf_cheered", character.position, HEARD_TO))


## Něco dělá, spí nebo je ve vzduchu.
func _is_chick_busy() -> bool:
	return _chick.brain.is_holding() or _chick.leap.is_airborne()
