class_name Game
extends RefCounted
## Celá hra bez obrazu. Dostává přání hráče a posouvá svět v čase.

signal happened(event: WorldEvent)
## Kuřátko je najednou jinde: přešlo na jinou mapu, nebo se vrátilo po ztrátě všech srdíček.
signal travelled

const SLEEP_SECONDS := 3.5
const DIG_SECONDS := 0.9
const DIG_REACH := 0.55
const WORM_ENERGY := 0.33
const WADE_SPEED := 0.5
const CURRENT_SPEED := 2.4
const DUSK_SPEED := 0.8
const LONGEST_TICK := 0.05
const JUMP_ENERGY := 0.01
const FLIGHT_ENERGY := 0.03
## Pohlazení přidá energii jen několikrát za den, radost má kuřátko pokaždé.
const PET_ENERGY := 0.05
const PETS_A_DAY := 3
const SLEEP_PRIORITY := 100
## Kdo je k místu na spaní blíž, už do něj neskáče.
const IN_BED := 0.1
## Od ztráty posledního srdíčka do návratu. Nejdřív kuřátko dopadne, pak se zatmí.
const DEFEAT_SECONDS := 2.6
const DEFEAT_DARKENS := 0.45
## Jak dlouho platí stisk, který přišel, když kuřátko ještě něco dodělávalo (H271).
const REMEMBERS_PRESS := 1.2
const JUMP := &"jump"

## Kde v nové hře leží kameny. Testy si nastaví vlastní, aby se jim mapa neměnila pod rukama.
static var rocks_dice: Callable = randi

var map: MapData:
	get:
		return level.map
var clock := DayClock.new()
var chick: Character
## Druhé kuřátko. Chodí s hráčem po všech mapách, proto nepatří do levelu.
var friend: Friend
## Vlk, kterého kuřátko vysvobodilo. Přivolá ho píšťalka na kterékoli mapě.
var wolf: FreeWolf
## Mapa, na které kuřátko právě je.
var level: Level
## Louka u domečku, kam se kuřátko vrací spát. Hra ji má otevřenou, i když je kuřátko jinde.
var meadow: MeadowLevel
var worms: Array[int]:
	get:
		return level.worms
var has_eaten: bool = false
var nights_outside: int = 0
## První večer kuřátka. Dokud běží, hráč ho neřídí. Potom je prázdný.
var hatching: Hatching
## Závěr hry. Dokud běží, hráč nic neřídí. Jinak je prázdný.
var finale: Finale
## Hra začíná od začátku, žádná uložená není.
var is_new: bool
## Všechny mapy, na kterých už kuřátko bylo. Drží jen postup, ne obrázky.
var _levels: Dictionary[StringName, Level] = {}
var _home_walk: HomeWalk
var _walkable: Walkable
var _save_file: SaveFile
## Naposledy uložená hra. Mapy si z ní berou svůj postup, až když se otevřou.
var _saved: SaveData
## Poslední místo na suchu. Proud kuřátko vrací tam.
var _dry_place: Vector2
## Břeh, ke kterému kuřátko plave po dozpívané písničce. Lekníny cestou podplave.
var _swims_to: Vector2 = Vector2.INF
## Leknín, na který kuřátko právě skáče. INF znamená obyčejný skok.
var _hop: Vector2 = Vector2.INF
var _sleeps_at_home: bool = false
## Kuřátko se probudilo v domečku nebo v hnízdě a ještě nevyšlo ven. Do té doby se mu spánek
## nenabízí (H136, H262).
var _is_still_home: bool = false
var _sleep_speed: float = 1.0
## Za jak dlouho se kuřátko bez srdíček vrátí. Do té doby ho hráč neřídí a svět čeká.
var _defeat_left: float = 0.0
## Kolikrát dnes ještě pohlazení přidá energii.
var _pets_left: int = PETS_A_DAY
## Co kuřátko z nabídky právě dělá a co hráč zmáčkl mezitím.
var _doing: StringName = &""
var _peeping := Peeping.new()
var _pressed: StringName = &""
var _pressed_left: float = 0.0


## Náročnost platí pro novou hru, uložená pokračuje se svou.
func _init(
	chick_data: CharacterData, file: SaveFile, difficulty: StringName = DifficultyData.EASY
) -> void:
	_save_file = file
	var found := file.read()
	is_new = found == null
	_saved = found if found else SaveData.new()
	if is_new:
		_saved.rocks_seed = rocks_dice.call()
	_saved.difficulty = difficulty if is_new else (chick_data as ChickData).difficulty_in(_saved)
	chick = Character.new(chick_data, Vector2.ZERO)
	chick.rules = DifficultyData.open(_saved.difficulty)
	chick.hunger.reminds_below = chick.rules.hungry_below
	friend = Friend.new(chick)
	wolf = FreeWolf.new(chick, friend.chick)
	_enter(Levels.FIRST)
	meadow = level as MeadowLevel
	_load()
	_prepare_morning()
	if Finale.is_due(chick):
		_begin_finale()
		finale.start_at_home()


## Pustí úvod: kuřátko se večer vylíhne, usne a hra začne ráno.
func hatch() -> void:
	hatching = Hatching.new(chick, map)
	hatching.happened.connect(func(event: WorldEvent) -> void: happened.emit(event))


func darkness() -> float:
	if finale:
		return finale.darkness()
	return hatching.darkness() if hatching else clock.darkness()


func tick(delta: float, wanted: Vector2 = Vector2.ZERO) -> void:
	if hatching:
		_tick_hatching(delta)
		return
	if finale == null and Finale.is_due(chick) and not is_defeated() and not is_sleeping():
		_begin_finale()
	if finale:
		finale.tick(delta)
		meadow.photo.rest(delta)
		if finale.is_over():
			_end_finale()
		return
	var left := delta
	while left > 0.0:
		_tick_once(minf(left, LONGEST_TICK), wanted.limit_length(1.0))
		left -= LONGEST_TICK


## Co tady kuřátko může udělat. Podle toho se mění tlačítko, prázdné znamená nic zvláštního.
func context() -> StringName:
	if can_sleep_at_home():
		return &"sleep"
	var offered := level.offer()
	if not offered.is_empty():
		return offered
	return &"dig" if _soil_at(_dig_spot()) >= 0 else &""


## Ťuknutí hráče při ději, který se jím ovládá. Vrátí, jestli k nějakému patřilo.
func help() -> bool:
	if hatching:
		hatching.help()
		return true
	if finale:
		return true
	return not is_sleeping() and not is_defeated() and level.help()


## Udělá to, co nabízí místo. Když nenabízí nic, kuřátko zkusí hrabat.
func act() -> void:
	if help() or is_defeated():
		return
	var what := context()
	if chick.brain.is_holding():
		# Omylem nesmí usnout a dvojí ťuknutí nesmí udělat totéž dvakrát.
		if not what in [&"", &"sleep", _doing]:
			_remember_press(what)
		return
	if chick.leap.is_airborne():
		return
	_doing = what
	if what == &"sleep":
		_fall_asleep(true)
		return
	var intent := level.begin(what)
	chick.brain.start(intent if intent else Intent.new(&"dig", Level.ACT_PRIORITY, DIG_SECONDS))


## Vzlétne kuřátko, když teď hráč stiskne skok? U leknínů jen tehdy, když by doletělo na sucho.
func will_fly() -> bool:
	if not chick.leap.can_fly():
		return false
	if not level.song.hop_target(chick.position, chick.facing).is_finite():
		return true
	var far := chick.data.walk_speed * Leap.FLIGHT_SPEED * chick.leap.flight_seconds()
	return map.is_dry(chick.position + chick.facing * far, chick.data.radius)


## Z místa vyskočí, z rozběhu kousek popoletí. Na leknín doskočí přesně.
func jump() -> void:
	if help() or is_defeated():
		return
	var is_carried_away := map.has_current and is_in_water()
	if chick.brain.is_holding() and not chick.leap.is_airborne() and not is_carried_away:
		_remember_press(JUMP)
	if is_carried_away or chick.brain.is_holding() or not chick.leap.start(will_fly()):
		return
	_hop = level.hop_to
	if not _hop.is_finite() and not chick.leap.flying:
		_hop = level.song.hop_target(chick.position, chick.facing)
	chick.energy.spend(FLIGHT_ENERGY if chick.leap.flying else JUMP_ENERGY)
	_announce(WorldEvent.new(&"took_off" if chick.leap.flying else &"jumped", chick.position))


## Hráč zmáčkl, co se mu nabízí, jen kuřátko ještě něco dodělává. Provede se to hned potom.
func _remember_press(what: StringName) -> void:
	_pressed = what
	_pressed_left = REMEMBERS_PRESS


func _repeat_press(delta: float) -> void:
	_pressed_left -= delta
	if chick.brain.is_holding():
		return
	_doing = &""
	var what := _pressed
	_pressed = &""
	if what.is_empty() or _pressed_left <= 0.0 or level.is_alarmed:
		return
	if what == JUMP:
		jump()
	elif what == context():
		act()


func pet() -> void:
	if hatching:
		hatching.pet()
		return
	if help() or is_defeated():
		return
	if not chick.brain.is_holding() and not chick.leap.is_airborne():
		# Sytému kuřátku není co přidat, takové pohlazení se nepočítá.
		if _pets_left > 0 and chick.energy.value < Energy.FULL:
			_pets_left -= 1
			chick.energy.gain(PET_ENERGY)
		_announce(WorldEvent.new(&"petted", chick.position))


## Zapíská na píšťalku, pokud ji kuřátko má.
func whistle() -> void:
	var can_whistle := (
		hatching == null and finale == null and not is_sleeping() and not is_defeated()
	)
	can_whistle = can_whistle and not level.is_leading
	if can_whistle and chick.things.has(&"whistle"):
		_announce(WorldEvent.new(&"whistled", chick.position))


## Smí teď kuřátko pípnout? Tlačítko je vidět jen tehdy.
func can_peep() -> bool:
	var is_awake := hatching == null and finale == null and not is_sleeping() and not is_defeated()
	return is_awake and not chick.is_tapped() and level.allows_peep


## Pípne. Nic to nestojí, nic nepřeruší a v pravidlech se tím nic nezmění.
func peep() -> void:
	if can_peep() and _peeping.can_start():
		_announce(WorldEvent.new(&"peeped", chick.position))
		_peeping.start(chick.position, _replies())


## Hra se zastavila obrazovkou po konci příběhu na louce. Kdo zrovna šel, zůstane stát.
## S dalším tick() zase každý pokračuje, kam měl namířeno.
func stand_still() -> void:
	for who: Character in [chick, friend.chick, meadow.squirrel, meadow.mother.character]:
		who.walking = false
	wolf.stand_still()


## Kuřátko nic nedělá, nic mu nechybí a nikdo nebezpečný není nablízku.
func is_carefree() -> bool:
	var is_well := chick.icon().is_empty() and chick.energy.value >= Energy.TIRED_BELOW
	var is_light := chick.carrying.is_empty() and not chick.things.has(&"fish")
	return can_peep() and is_well and is_light and not clock.is_dusk() and not level.is_by_danger


## Kdo by teď na pípnutí odpověděl.
func _replies() -> Array[WorldEvent]:
	var those := level.replies
	if friend.is_out() and friend.chick.brain.current == null:
		those.append(WorldEvent.new(&"friend_answered", friend.chick.position, Peeping.LOUD))
	if wolf.phase == &"staying":
		those.append(WorldEvent.new(&"wolf_answered", wolf.character.position, Peeping.LOUD))
	return those


func _tick_peeping(delta: float) -> void:
	if not can_peep():
		_peeping.hush()
	var those: Array[WorldEvent] = []
	if _peeping.is_waiting():
		those = _replies()
	for event in _peeping.tick(delta, those):
		_announce(event)


## Kuřátko přišlo o všechna srdíčka a ještě se nevrátilo.
func is_defeated() -> bool:
	return _defeat_left > 0.0


## Zatmění po ztrátě všech srdíček, 1.0 je tma. V ní se kuřátko vrátí.
func defeat_shade() -> float:
	if not is_defeated():
		return 0.0
	return smoothstep(DEFEAT_DARKENS, 0.95, 1.0 - _defeat_left / DEFEAT_SECONDS)


func is_sleeping() -> bool:
	return chick.brain.current != null and chick.brain.current.kind == &"sleep"


## Do vody jde jen spadnout z výšky. Kuřátko se v ní brodí, dokud nevyleze.
func is_in_water() -> bool:
	if map.is_dry(chick.position, chick.data.radius):
		return false
	return _swims_to.is_finite() or not level.song.holds(chick.position)


func can_sleep_at_home() -> bool:
	return level.can_sleep() and not is_sleeping() and not _is_still_home


## První ráno se hra uloží, líhnutí se pak už neopakuje.
func _tick_hatching(delta: float) -> void:
	hatching.tick(delta)
	if not hatching.is_over():
		return
	if hatching.was_alone():
		chick.energy.rest(false, 0)
	hatching = null
	_dry_place = chick.position
	_is_still_home = map.is_in_home(chick.position)
	_save()


## Rodina je po přivítání zase spolu. Zatmí se, a co je dál, už řídí děj závěru.
func _begin_finale() -> void:
	chick.leap.land()
	_hop = Vector2.INF
	_home_walk.stop()
	var dark := clock.darkness()
	finale = Finale.new([chick, friend.chick], meadow.mother.character, wolf.character, meadow.map)
	finale.start_from(dark)
	finale.goes_home.connect(_go_home)
	finale.happened.connect(happened.emit)
	finale.happened.connect(meadow.photo.watch)


## Všichni jsou na louce u domečku a vlk leží v pelíšku.
func _go_home() -> void:
	var is_far := level != meadow
	if is_far:
		_enter(Levels.FIRST)
	level.before_sleep()
	wolf.phase = &"away"
	_appear_at(map.door)
	if is_far:
		travelled.emit()


## Ráno po závěru. Hráč může zase všude, hra se uloží a závěr se už neopakuje.
func _end_finale() -> void:
	finale = null
	chick.remember(Finale.SEEN)
	clock.start_next_morning()
	nights_outside = 0
	has_eaten = false
	chick.energy.rest(true, 0)
	_prepare_morning()
	_go_home()
	chick.facing = Vector2.DOWN
	_save()


func _tick_once(delta: float, wanted: Vector2) -> void:
	_tick_peeping(delta)
	if is_defeated():
		_tick_defeat(delta)
		return
	if level.is_leading:
		_tick_led(delta)
		return
	if is_sleeping():
		clock.time = minf(clock.time + delta * _sleep_speed, 0.9999)
	else:
		clock.advance(delta)
		if clock.is_night() or _is_exhausted():
			_fall_asleep(level.can_sleep())
	level.friend_at = friend.chick.position if friend.is_out() else Vector2.INF
	level.avoids = wolf.body()
	level.is_wolf_here = wolf.is_shown()
	var chick_delta := delta * chick.tempo
	_walk(chick_delta, wanted)
	# Rampa ještě není venku, na prahu proto nabídka nebliká.
	var is_inside := map.is_on_home(chick.position) or level.can_sleep()
	_is_still_home = _is_still_home and is_inside
	if chick.leap.tick(chick_delta):
		_hop = Vector2.INF
		for event in level.song.land(chick.position):
			_announce(event)
		_announce(WorldEvent.new(&"splashed" if is_in_water() else &"landed", chick.position))
	if not is_sleeping():
		if chick.hunger.tick(delta, chick.energy.value):
			_announce(WorldEvent.new(&"hungry", chick.position))
		for event in level.tick(delta, clock.time):
			_announce(event)
		_pass_gate()
	level.tick_animals(delta)
	friend.avoids = wolf.body() + level.dangers
	for event in friend.tick(delta) + wolf.tick(delta):
		_announce(event)
	var finished := chick.brain.tick(chick_delta)
	if finished != null:
		_finish(finished.kind)
	_repeat_press(chick_delta)


func _finish(what: StringName) -> void:
	match what:
		&"dig":
			_finish_dig()
		&"sleep":
			_wake_up()
		_:
			for event in level.finish(what):
				_announce(event)


## Postavy vede mapa. Kdo co dělá, ví sama, hra jen řekne ostatním, co se stalo.
func _tick_led(delta: float) -> void:
	_pressed = &""
	for event in level.tick(delta, clock.time):
		_announce(event)
	if not level.is_leading:
		friend.resume()


## Kdo dojde na konec mapy, objeví se na sousední a hra se uloží. Ze vzduchu ani ve spánku se
## nepřechází.
func _pass_gate() -> void:
	var gate := level.gate_here()
	if gate == null or chick.leap.is_airborne():
		return
	_enter(gate.leads_to)
	_appear_at(gate.arrives_at)
	_save()
	travelled.emit()


## Srdíčko je pryč a kuřátko odletí na volné místo. S posledním srdíčkem se začne stmívat.
func _hurt(danger: Vector2, distance: float) -> void:
	chick.hearts.lose()
	_pressed = &""
	_home_walk.stop()
	var radius := chick.data.radius
	_hop = _walkable.thrown(chick.position, danger, distance, radius, level.obstacles())
	chick.leap.toss()
	# Hráč mu má vidět do obličeje, ať letí kamkoli.
	chick.facing = Vector2.DOWN
	_announce(WorldEvent.new(&"heart_lost", chick.position))
	if chick.hearts.is_empty():
		_defeat_left = DEFEAT_SECONDS
		chick.brain.start(Intent.new(&"cry", SLEEP_PRIORITY, DEFEAT_SECONDS, DEFEAT_SECONDS))


func _tick_defeat(delta: float) -> void:
	_walk(delta, Vector2.ZERO)
	if chick.leap.tick(delta):
		_hop = Vector2.INF
	level.tick_animals(delta)
	friend.avoids = wolf.body() + level.dangers
	for event in friend.tick(delta) + wolf.tick(delta):
		_announce(event)
	_defeat_left -= delta
	if not is_defeated():
		_come_back()


## Kuřátko má zase všechna srdíčka a začíná level od začátku u jeho vchodu. Hra se uloží, aby ten,
## kdo ji teď vypne, pokračoval stejně jako ten, kdo hraje dál.
func _come_back() -> void:
	chick.brain.stop()
	chick.leap.land()
	_hop = Vector2.INF
	chick.hearts.refill()
	var id: StringName = _levels.find_key(level)
	var is_morning := level.restarts_in_the_morning
	if level.forget():
		# Uložená hra o novém začátku ještě neví, proto se z ní nic nečte.
		_levels[id] = Levels.open(id, chick, _saved.rocks_seed)
		_levels[id].start_day()
	_enter(id)
	if is_morning:
		clock.start_next_morning()
		nights_outside = 0
		has_eaten = false
		chick.energy.rest(true, 0)
		_prepare_morning()
	_appear_at(map.door)
	chick.facing = Vector2.DOWN
	travelled.emit()
	_save()


func _appear_at(place: Vector2) -> void:
	_pressed = &""
	chick.position = place
	_dry_place = place
	_swims_to = Vector2.INF
	_is_still_home = map.is_in_home(place)
	level.song.hush()
	friend.arrive()
	wolf.arrive()


## Postaví kuřátko se srpem na začátek mapy, nebo k místu z places. Slouží k prohlédnutí levelu.
func visit(id: StringName, place: StringName = &"") -> void:
	_enter(id)
	var is_known := map.places.has(place)
	if not is_known and not place.is_empty():
		push_warning("Místo „%s“ na mapě %s není, kuřátko začne u vchodu." % [place, id])
	_appear_at(level.nearest_shore(map.places[place]) if is_known else map.door)
	if not chick.things.has(&"sickle") and not chick.deeds.has(&"branch_cut"):
		chick.things.append(&"sickle")
		# V pařezu už další není.
		meadow.stump.sickle_taken = true


func _enter(id: StringName) -> void:
	if not _levels.has(id):
		_levels[id] = Levels.open(id, chick, _saved.rocks_seed)
		_levels[id].read(_saved)
		_levels[id].start_day()
	if level:
		level.perceive(WorldEvent.new(Level.LEFT, chick.position))
	level = _levels[id]
	level.companions = [friend.chick, wolf.character]
	# Kde jde o srdíčka přijít, tam jsou odteď vidět (H112).
	if not level.hits.is_empty():
		chick.remember(&"saw_forest")
	_walkable = Walkable.new(map)
	_home_walk = HomeWalk.new(map)
	friend.enter(level)
	wolf.enter(level)


## Nemá už žádnou energii. Co má rozdělané, ještě dokončí, třeba najde žížalku.
func _is_exhausted() -> bool:
	var is_busy := chick.brain.is_holding() or chick.leap.is_airborne()
	return chick.energy.value <= 0.0 and not is_busy


func _walk(delta: float, wanted: Vector2) -> void:
	chick.walking = false
	chick.top_speed = chick.data.walk_speed * chick.energy.speed_factor()
	if clock.is_dusk():
		chick.top_speed *= DUSK_SPEED
	if chick.leap.is_airborne() and _hop.is_finite():
		if not chick.is_crying():
			chick.look_at(_hop)
		var share := minf(1.0, delta / maxf(delta, chick.leap.seconds_left()))
		chick.position = chick.position.lerp(_hop, share)
		return
	# Za letu kuřátko nezastaví, jen zatáčí.
	if chick.leap.flying and wanted.length() < 0.1:
		wanted = chick.facing
	if chick.leap.is_airborne() or chick.brain.is_holding():
		_home_walk.stop()
	else:
		wanted = _home_walk.steer(chick.position, wanted)
	var is_drifting := map.has_current and is_in_water() and not chick.leap.is_airborne()
	# Reakce na událost zastaví kuřátko jen na zemi, skok ani let nepřeruší.
	var is_held := chick.brain.is_holding() and not chick.leap.is_airborne()
	if (wanted.length() < 0.1 and not is_drifting) or is_held:
		chick.leap.running = 0.0
		return
	if is_drifting:
		var out := _swims_to if _swims_to.is_finite() else _way_out()
		if level.song.is_over():
			_swims_to = out
		wanted = chick.position.direction_to(out)
	elif not chick.leap.is_airborne():
		wanted = level.song.steer(chick.position, wanted)
	chick.facing = wanted.normalized()
	var speed := chick.top_speed * chick.pace
	var wades := chick.leap.is_airborne() or is_in_water()
	if wades and not chick.leap.is_airborne():
		speed *= WADE_SPEED
	if is_drifting:
		speed = CURRENT_SPEED
	if chick.leap.flying:
		speed = chick.data.walk_speed * Leap.FLIGHT_SPEED
	var motion := wanted * speed * delta
	var before := chick.position
	chick.position = _step(before, motion, wades)
	chick.walking = chick.position.distance_to(before) > motion.length() * 0.1
	var is_on_land := map.is_dry(chick.position, chick.data.radius)
	if not chick.leap.is_airborne() and is_on_land:
		_dry_place = chick.position
		_swims_to = Vector2.INF
	elif not wades and level.song.is_start(chick.position):
		for event in level.song.land(chick.position):
			_announce(event)
	if not chick.leap.is_airborne():
		var is_running := chick.walking and wanted.length() > 0.8 and is_on_land
		is_running = is_running and not chick.is_sneaking()
		chick.leap.running = chick.leap.running + delta if is_running else 0.0
	if chick.walking:
		var cost := chick.data.energy_per_walking_second * chick.rules.walking_cost
		chick.energy.spend(cost * wanted.length() * delta)


## Kam se kuřátko dostane z vody. Dokud písnička trvá, na druhý břeh ho proud nepustí.
func _way_out() -> Vector2:
	if map.has_current and not level.song.is_over():
		return level.song.nearest_solid(chick.position, _dry_place)
	return level.nearest_shore(chick.position)


## Krok po zemi nebo po leknínech. Z leknínu se nedá spadnout chůzí, jen skokem.
func _step(from: Vector2, motion: Vector2, wades: bool) -> Vector2:
	var radius := chick.data.radius
	if wades or not (level.song.can_step(from) or level.song.can_step(from + motion)):
		return _walkable.move(from, motion, radius, level.obstacles(), wades)
	for part: Vector2 in [motion, Vector2(motion.x, 0.0), Vector2(0.0, motion.y)]:
		var place := _walkable.move(from, part, radius, level.obstacles(), true)
		if map.is_dry(place, radius) or level.song.can_step(place):
			return place
	return from


func _finish_dig() -> void:
	chick.energy.spend(chick.data.energy_per_dig)
	# Mapa může mít k hrabání něco vlastního, třeba listí v dutém kmeni.
	var raked := level.finish(&"dig")
	# Snědená duhová žížalka se s ohlášením hned ukládá, hra o jídle proto musí vědět dřív.
	has_eaten = has_eaten or chick.energy.is_rainbow
	for event in raked:
		_announce(event)
	if not raked.is_empty():
		return
	var spot := _dig_spot()
	var soil := _soil_at(spot)
	if soil < 0 or worms[soil] == 0:
		_announce(WorldEvent.new(&"nothing_found", chick.position, 0.0, spot))
		return
	worms[soil] -= 1
	has_eaten = true
	chick.energy.gain(WORM_ENERGY)
	_announce(WorldEvent.new(&"worm_found", chick.position, 0.0, spot))


## Hrabe před sebe. Když stojí na kypré půdě zády k ní, hrabe pod sebou.
func _dig_spot() -> Vector2:
	var ahead := chick.position + chick.facing * DIG_REACH
	var is_behind := _soil_at(ahead) < 0 and _soil_at(chick.position) >= 0
	return chick.position if is_behind else ahead


## Pořadí kypré půdy, ve které se na daném místě dá hrabat, jinak -1.
func _soil_at(spot: Vector2) -> int:
	if level.is_soil_covered or map.ground_at(spot) != MapData.SOIL:
		return -1
	return map.soil_at(spot)


func _fall_asleep(at_home: bool) -> void:
	chick.leap.land()
	_hop = Vector2.INF
	_home_walk.stop()
	if is_in_water():
		chick.position = _way_out()
		_swims_to = Vector2.INF
	level.song.hush()
	level.before_sleep()
	if not level.beds.is_empty() and chick.position.distance_to(level.beds[0]) > IN_BED:
		_hop = level.beds[0]
		chick.leap.toss()
	_sleeps_at_home = at_home
	_sleep_speed = (1.0 - clock.time) / SLEEP_SECONDS
	var intent := Intent.new(&"sleep", SLEEP_PRIORITY, SLEEP_SECONDS)
	intent.icon = &"sleep"
	chick.brain.start(intent)


func _wake_up() -> void:
	clock.start_next_morning()
	nights_outside = 0 if _sleeps_at_home else nights_outside + 1
	chick.energy.rest(has_eaten, nights_outside)
	has_eaten = false
	_is_still_home = level.can_sleep()
	if not level.beds.is_empty():
		# Ven se z hnízda jde dopředu, kuřátko tam ráno rovnou kouká.
		chick.facing = Vector2.DOWN
	_prepare_morning()
	if _sleeps_at_home:
		_save()


func _prepare_morning() -> void:
	_pets_left = PETS_A_DAY
	for visited: Level in _levels.values():
		visited.start_day()


func _announce(event: WorldEvent) -> void:
	var is_hit := level.hits.has(event.kind) and not is_sleeping() and not is_defeated()
	# Zásah přeruší, co kuřátko dělalo, jinak by to dokončilo za letu.
	if is_hit:
		chick.brain.stop()
	chick.perceive(event)
	level.perceive(event)
	friend.perceive(event)
	wolf.perceive(event)
	happened.emit(event)
	if is_hit:
		_hurt(event.position, level.hits[event.kind])
	# Píšťalku dá vlk kuřátku třeba i na jiné mapě, než kde byl v pasti.
	if level.milestones.has(event.kind) or event.kind == FreeWolf.GIFT:
		_save()
	elif event.kind == &"whistled" and not _saved.deeds.has(FreeWolf.CALLED):
		_save_first_whistle()


## Že hráč píšťalku už zkusil, se připíše k naposledy uložené hře, jinak by po načtení tlačítko zase
## pulzovalo. Nic dalšího se neuloží, to jde jen doma a s milníkem (H23).
func _save_first_whistle() -> void:
	_saved.deeds.append(FreeWolf.CALLED)
	_write()


func _save() -> void:
	_saved.day = clock.day
	_saved.energy = chick.energy.value
	_saved.has_eaten = has_eaten
	_saved.nights_outside = nights_outside
	_saved.is_rainbow = chick.energy.is_rainbow
	_saved.map = _levels.find_key(level)
	_saved.things = chick.things.duplicate()
	_saved.deeds = chick.deeds.duplicate()
	_saved.hearts = chick.hearts.value
	_saved.most_hearts = chick.hearts.most
	_saved.chick_name = chick.nickname
	_saved.jump_skill = chick.leap.jump_skill
	_saved.flight_skill = chick.leap.flight_skill
	for visited: Level in _levels.values():
		visited.write(_saved)
	_write()


func _write() -> void:
	if not _save_file.write(_saved):
		push_error("Hru se nepodařilo uložit.")


func _load() -> void:
	clock.day = _saved.day
	chick.energy.value = _saved.energy
	has_eaten = _saved.has_eaten
	nights_outside = _saved.nights_outside
	chick.energy.is_rainbow = _saved.is_rainbow
	chick.things = _saved.things.duplicate()
	chick.deeds = _saved.deeds.duplicate()
	if chick.deeds.has(BearLevel.MOTHER):
		# Hra uložená dřív, než ho kuřátko mámě začalo dávat, ho ještě má.
		Reunion.give_feather(chick)
	chick.hearts.most = _saved.most_hearts
	chick.hearts.value = _saved.hearts
	chick.nickname = _saved.chick_name
	chick.leap.jump_skill = _saved.jump_skill
	chick.leap.flight_skill = _saved.flight_skill
	# Dřívko mimo mapu nebo ve vodě by nešlo zvednout. Vrátí se pod kámen.
	var stick := meadow.stick
	if not stick.is_given and not _walkable.is_free(stick.position, 0.0):
		stick.position = map.stone
	if _saved.map != Levels.FIRST:
		_enter(_saved.map)
	_appear_at(level.start_place())
