class_name Game
extends RefCounted
## Celá hra bez obrazu. Dostává přání hráče a posouvá svět v čase.

signal happened(event: WorldEvent)
## Kuřátko je najednou jinde: přešlo na jinou mapu, nebo se vrátilo po ztrátě všech srdíček.
signal travelled

const SLEEP_SECONDS := Night.SLEEP_SECONDS
const DEFEAT_SECONDS := Defeat.SECONDS
const DIG_SECONDS := ChickActions.DIG_SECONDS
const REMEMBERS_PRESS := ChickActions.REMEMBERS_PRESS
const LONGEST_TICK := 0.05
## Od jaké síly platí, že hráč joystickem nebo klávesou opravdu někam jde.
const PUSHED := 0.1

## Kde v nové hře leží kameny. Testy si nastaví vlastní, aby se jim mapa neměnila pod rukama.
static var rocks_dice: Callable = randi
## Kolik broučků hra má. Testy, které je nezkoušejí, mají nula, náhodné jídlo by jim měnilo energii.
static var beetles_on_map: int = Tuning.BEETLES_ON_MAP

var map: MapData:
	get:
		return level.map
var clock := DayClock.new()
var chick: Character
## Druhé kuřátko. Chodí s hráčem po všech mapách, proto nepatří do levelu.
var friend: Friend
## Vlk, kterého kuřátko vysvobodilo. Přivolá ho píšťalka na kterékoli mapě.
var wolf: FreeWolf
## Chodí s kuřátkem po mapách, v jednu chvíli jich tak víc než beetles_on_map není.
var beetles: Array[Beetle] = []
## Mapa, na které kuřátko právě je.
var level: Level
## Louka u domečku, kam se kuřátko vrací spát. Hra ji má otevřenou, i když je kuřátko jinde.
var meadow: MeadowLevel
var worms: Array[int]:
	get:
		return level.worms
var has_eaten: bool:
	get:
		return _night.has_eaten
	set(value):
		_night.has_eaten = value
var nights_outside: int:
	get:
		return _night.nights_outside
	set(value):
		_night.nights_outside = value
## Je šero nebo noc a unavenému kuřátku hrozí, že samo usne.
var is_sleepy: bool:
	get:
		return _night.is_sleepy()
## První večer kuřátka. Dokud běží, hráč ho neřídí. Potom je prázdný.
var hatching: Hatching
## Závěr hry. Dokud běží, hráč nic neřídí. Jinak je prázdný.
var finale: Finale
## Rada, kam dál, když hráč dlouho nepostoupil.
var advice: Advice
## Hra začíná od začátku, žádná uložená není.
var is_new: bool:
	get:
		return _progress.is_new
## Co udělá hlavní tlačítko, prázdné znamená skok. Od context() se liší jen tam, kde má skok
## přednost.
var main_action: StringName:
	get:
		return _actions.main(level)
## Smí teď kuřátko pípnout? Tlačítko je vidět jen tehdy.
var can_peep: bool:
	get:
		var is_story := hatching != null or finale != null
		var is_awake := not is_story and not is_sleeping() and not is_defeated()
		return is_awake and not chick.is_tapped() and level.allows_peep
## Všechno, co se tady dá dělat, i hrabání v trávě a chytání ryb hlavou. Ta mají malé tlačítko nad
## velkým.
var nearby: StringName:
	get:
		var is_busy := hatching or finale or is_defeated()
		if not is_busy and _actions.may_dig_grass(level):
			return ChickActions.GRASS
		if not is_busy and _actions.may_dunk(level):
			return HeadDunk.KIND
		return context()
## Vzlétne kuřátko, když teď hráč stiskne skok?
var will_fly: bool:
	get:
		return _walk.will_fly()
## Jde kuřátko tam, kam hráč ťukl?
var is_going: bool:
	get:
		return _tap_walk.is_going()
## Šlo by, ale medvěd zrovna kouká?
var is_waiting: bool:
	get:
		return _tap_walk.is_waiting
## Věci na mapě, na které jde teď ťuknout.
var tap_things: Array[TapGoal]:
	get:
		return TapThings.find(level, chick, _night)
## Všechny mapy, na kterých už kuřátko bylo. Drží jen postup, ne obrázky.
var _levels: Dictionary[StringName, Level] = {}
## Den, do kterého už se vrátily snědené žížalky pod kameny.
var _rocks_day: int
## Části hry. Každá zná jen některé z těch nad sebou a o Game neví. Co kam patří, je
## v docs/architecture.md.
var _walk: ChickWalk
var _night: Night
var _actions: ChickActions
var _defeat: Defeat
var _progress: Progress
var _peeping := Peeping.new()
## Za kolik vteřin půjde přeskočit přivítání nebo závěr, který po něm hned začal.
var _until_skip: float = 0.0
## Děj se zrovna dohrává naráz. Obraz ani zvuk se o tom, co se v něm stalo, nedozví.
var _is_silent: bool = false
var _tap_walk: TapWalk


## Náročnost platí pro novou hru, uložená pokračuje se svou.
func _init(
	chick_data: CharacterData, file: SaveFile, difficulty: StringName = DifficultyData.EASY
) -> void:
	chick = Character.new(chick_data, Vector2.ZERO)
	_walk = ChickWalk.new(chick)
	_walk.happened.connect(_announce)
	_night = Night.new(chick, clock, _walk)
	_actions = ChickActions.new(chick, _walk, _night)
	_actions.happened.connect(_announce)
	_tap_walk = TapWalk.new(chick)
	_defeat = Defeat.new(chick, _walk)
	_defeat.happened.connect(_announce)
	advice = Advice.new(chick)
	_progress = Progress.new(file, chick, clock, _night, difficulty)
	if is_new:
		_progress.data.rocks_seed = rocks_dice.call()
	chick.rules = DifficultyData.open(_progress.data.difficulty)
	friend = Friend.new(chick)
	wolf = FreeWolf.new(chick, friend.chick)
	for _i in beetles_on_map:
		beetles.append(Beetle.new(chick))
	_enter(Levels.FIRST)
	meadow = level as MeadowLevel
	_load()
	_rocks_day = clock.day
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
		_until_skip -= delta
		finale.tick(delta)
		meadow.photo.rest(delta)
		if finale.is_over():
			_end_finale()
		return
	var left := delta
	while left > 0.0:
		_tick_once(minf(left, LONGEST_TICK), wanted.limit_length(1.0))
		_tick_beetles(minf(left, LONGEST_TICK))
		left -= LONGEST_TICK
	_tidy_wing()


## Hráč chce děj přeskočit. Chvilku po začátku přivítání a hned po něm stisk neplatí, aby ho
## neudělal omylem a jedním rychlým dvojstiskem nepřišel i o závěr (H760).
func skip() -> void:
	if hatching:
		hatching.skip()
	elif _until_skip > 0.0:
		return
	elif finale:
		finale.skip()
	elif level.is_leading:
		_skip_led()


## Přivítání se naráz a potichu dohraje. Dojde přesně tam, kam by došlo samo, a uloží se (H759).
## Obraz se při tom zatmívá, závěr proto začne rovnou u domečku.
func _skip_led() -> void:
	_is_silent = true
	while level.is_leading:
		tick(LONGEST_TICK)
	_is_silent = false
	if Finale.is_due(chick):
		_begin_finale()
		finale.start_at_home()


## Co tady kuřátko může udělat. Podle toho se mění tlačítko, prázdné znamená nic zvláštního.
func context() -> StringName:
	return _actions.offer(level)


## Ťuknutí hráče při ději, který se jím ovládá. Vrátí, jestli k nějakému patřilo.
func help() -> bool:
	if hatching:
		hatching.help()
		return true
	if finale:
		return true
	return not is_sleeping() and not is_defeated() and level.help()


## Hráč ťukl na zem nebo na věc. Vrátí, jestli se tam kuřátko vydá.
func go(goal: TapGoal) -> bool:
	_night.notice_tap()
	if not _may_use_things() or chick.is_crying() or chick.is_tapped():
		return false
	_actions.forget_press()
	_tap_walk.go(goal)
	return true


## Došlo. Otočí se k cíli a zkusí přesně to, co by tam udělalo tlačítko.
func _arrive() -> void:
	var goal := _tap_walk.goal
	_tap_walk.stop()
	if goal.then != TapGoal.Then.STAY or goal.who:
		chick.look_at(goal.looks_to())
	if goal.then == TapGoal.Then.JUMP:
		# Místo ke skoku může být až na druhém břehu, odtud by skočilo do vody.
		if level.song.reaches(chick.position, goal.looks_to()):
			jump()
	elif goal.what == TapThings.DUG and goal.then == TapGoal.Then.ACT:
		act(ChickActions.GRASS)
	elif goal.then == TapGoal.Then.ACT and not main_action.is_empty():
		act()


## Udělá to, co nabízí místo. Když nenabízí nic, kuřátko hrabe v trávě nebo chytá hlavou ryby.
## S only udělá jedině to, a jen když se to nabízí, třeba hrabání v trávě.
func act(only: StringName = &"") -> void:
	_tap_walk.stop()
	if not only.is_empty() and only != nearby:
		return
	if help() or is_defeated():
		return
	_actions.act(level)


## Z místa vyskočí, z rozběhu kousek popoletí. Na leknín doskočí přesně.
func jump() -> void:
	_tap_walk.stop()
	if not help() and not is_defeated():
		_actions.jump(level)


func _repeat_press(delta: float) -> void:
	var what := _actions.take_press(delta, level)
	if what == ChickActions.JUMP:
		jump()
	elif not what.is_empty() and what == nearby:
		act()


func pet() -> void:
	_tap_walk.stop()
	_night.notice_tap()
	if hatching:
		hatching.pet()
	elif not help() and not is_defeated():
		_actions.pet()


## Zapíská na píšťalku, pokud ji kuřátko má.
func whistle() -> void:
	_tap_walk.stop()
	if _may_use_things() and chick.things.has(ChickActions.WHISTLE):
		_announce(WorldEvent.new(&"whistled", chick.position))


## Vezme věc do křídla, nebo ji schová. Na píšťalku přitom pokaždé zapíská.
func hold(thing: StringName) -> void:
	_tap_walk.stop()
	if not _may_use_things() or not chick.belongings().has(thing):
		return
	chick.hold(thing)
	if thing == ChickActions.WHISTLE:
		whistle()


func _may_use_things() -> bool:
	var is_led := hatching != null or finale != null or level.is_leading
	return not (is_led or is_sleeping() or is_defeated())


## O co kuřátko přišlo, to v křídle nemá, a když postavy vede příběh, věc schová.
func _tidy_wing() -> void:
	if level.is_leading or not chick.belongings().has(chick.in_wing):
		chick.in_wing = &""


## Pípne. Nic to nestojí, nic nepřeruší a v pravidlech se tím nic nezmění.
func peep() -> void:
	_tap_walk.stop()
	if can_peep and _peeping.can_start():
		_announce(WorldEvent.new(&"peeped", chick.position))
		_peeping.start(chick.position, _replies())


## Hra se zastavila obrazovkou po konci příběhu na louce, nebo hráč odešel na úvodní. Kdo zrovna
## šel, zůstane stát. S dalším tick() zase každý pokračuje, kam měl namířeno, jen hráčovo kuřátko
## čeká na něj.
func stand_still() -> void:
	_tap_walk.stop()
	for who: Character in [chick, friend.chick, meadow.squirrel, meadow.mother.character]:
		who.walking = false
	wolf.stand_still()


## Kuřátko nic nedělá, nic mu nechybí a nikdo nebezpečný není nablízku.
func is_carefree() -> bool:
	var is_well := chick.icon().is_empty() and chick.energy.value >= Tuning.HUNGRY_BELOW
	var is_light := chick.carrying.is_empty() and not chick.things.has(&"fish")
	return can_peep and is_well and is_light and not clock.is_dusk() and not level.is_by_danger


## Kdo by teď na pípnutí odpověděl.
func _replies() -> Array[WorldEvent]:
	var those := level.replies
	if friend.is_out() and friend.chick.brain.current == null:
		those.append(WorldEvent.new(&"friend_answered", friend.chick.position, Peeping.LOUD))
	if wolf.phase == &"staying":
		those.append(WorldEvent.new(&"wolf_answered", wolf.character.position, Peeping.LOUD))
	return those


func _tick_peeping(delta: float) -> void:
	if not can_peep:
		_peeping.hush()
	var those: Array[WorldEvent] = []
	if _peeping.is_waiting():
		those = _replies()
	for event in _peeping.tick(delta, those):
		_announce(event)


## Kuřátko přišlo o všechna srdíčka a ještě se nevrátilo.
func is_defeated() -> bool:
	return _defeat.is_on()


## Zatmění po ztrátě všech srdíček, 1.0 je tma.
func defeat_shade() -> float:
	return _defeat.shade()


func is_sleeping() -> bool:
	return _night.is_sleeping()


func is_in_water() -> bool:
	return _walk.is_in_water()


## První ráno se hra uloží, líhnutí se pak už neopakuje.
func _tick_hatching(delta: float) -> void:
	hatching.tick(delta)
	if not hatching.is_over():
		return
	if hatching.was_alone():
		chick.energy.value = Energy.AFTER_BAD_NIGHT
	hatching = null
	chick.remember(Progress.NOT_WALKED)
	_walk.put(chick.position)
	_night.is_still_home = map.is_in_home(chick.position)
	_save()


## Rodina je po přivítání zase spolu. Zatmí se, a co je dál, už řídí děj závěru.
func _begin_finale() -> void:
	_tap_walk.stop()
	_walk.stop()
	chick.in_wing = &""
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
	level.before_sleep(true)
	wolf.phase = &"away"
	_appear_at(map.door)
	if is_far:
		travelled.emit()


## Ráno po závěru. Hráč může zase všude, hra se uloží a závěr se už neopakuje.
func _end_finale() -> void:
	finale = null
	chick.remember(Finale.SEEN)
	_night.skip_to_morning()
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
	if _night.tick(delta, level):
		# Kdo nespal, tomu se obnoví, co je na den. Energii doplní jen spánek a jídlo.
		chick.energy.is_rainbow = false
		_prepare_morning(false)
	level.friend_at = friend.chick.position if friend.is_out() else Vector2.INF
	level.avoids = wolf.body()
	level.is_wolf_here = wolf.is_shown()
	var chick_delta := delta * chick.tempo
	# Kdo ve skoku zmáčkl činnost, dopadne tam, kde ji viděl, a neodletí od ní (H438).
	var steers := Vector2.ZERO if _actions.is_landing_to_act() else wanted
	if wanted.length() >= PUSHED or is_sleeping():
		_tap_walk.stop()
	var is_led := is_going
	if is_led:
		steers = _tap_walk.steer(chick_delta)
	_walk.tick(chick_delta, steers, is_led)
	if chick.walking and chick.deeds.has(Progress.NOT_WALKED):
		_progress.save_first_step()
	_night.watch_leaving(level)
	if _walk.tick_leap(chick_delta):
		for event in level.song.land(chick.position):
			_announce(event)
		_announce(WorldEvent.new(&"splashed" if is_in_water() else &"landed", chick.position))
	if not is_sleeping():
		if chick.hunger.tick(delta, chick.energy.value):
			_announce(WorldEvent.new(&"hungry", chick.position))
		for event in WhiteFeather.take(map, chick) + level.tick(delta, clock.time):
			_announce(event)
		_tick_food(delta)
		_pass_gate()
	_tick_others(delta)
	var finished := chick.brain.tick(chick_delta)
	if finished != null:
		_finish(finished.kind)
	# Rada kuřátko otáčí, hlína před zobákem se proto čte až po ní.
	_tick_advice(delta)
	_actions.watch_soil(level)
	_repeat_press(chick_delta)
	if _tap_walk.has_arrived():
		_arrive()


## Spícímu se neradí a ráno se čeká znovu.
func _tick_advice(delta: float) -> void:
	if is_sleeping():
		advice.forget()
		return
	var is_bedtime := is_sleepy and not _night.is_still_home
	var offered := func() -> StringName: return nearby
	for event in advice.tick(delta, level, is_bedtime, offered):
		_announce(event)


## Jídlo dorůstá všude, ale slyšet a vidět je jen to, které je na mapě s kuřátkem.
func _tick_food(delta: float) -> void:
	for visited: Level in _levels.values():
		visited.dug.tick(delta)
		for event in visited.food.tick(delta):
			if visited == level:
				_announce(event)


func _tick_others(delta: float) -> void:
	level.tick_animals(delta)
	friend.avoids = wolf.body() + level.dangers
	for event in friend.tick(delta) + wolf.tick(delta):
		_announce(event)


## Broučci jsou venku jen ve dne a když se zrovna nic neděje.
func _tick_beetles(delta: float) -> void:
	var is_calm := level.allows_beetles and not is_sleeping() and not is_defeated()
	level.beetles.clear()
	for beetle in beetles:
		var who := beetle.character
		for event in beetle.tick(delta, is_calm and not clock.is_dusk(), _actions.grabbed):
			has_eaten = has_eaten or event.kind == Beetle.EATEN
			if is_going and _tap_walk.goal.who == who:
				_tap_walk.stop()
			_announce(event)
		if beetle.is_out():
			level.beetles.append(beetle.character)
	_actions.grabbed = null


func _finish(what: StringName) -> void:
	if what == &"sleep":
		_wake_up()
		return
	for event in _actions.finish(what, level):
		_announce(event)


func _wake_up() -> void:
	var was_at_home := _night.wake_up(level)
	_prepare_morning()
	if was_at_home:
		_save()


## Postavy vede mapa. Kdo co dělá, ví sama, hra jen řekne ostatním, co se stalo.
func _tick_led(delta: float) -> void:
	_tap_walk.stop()
	_actions.forget_press()
	_until_skip -= delta
	for event in level.tick(delta, clock.time):
		_announce(event)
	if not level.is_leading:
		friend.resume()
		_until_skip = Tuning.SKIPS_AFTER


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


func _hurt(danger: Vector2, distance: float) -> void:
	_tap_walk.stop()
	_actions.forget_press()
	_defeat.hurt(danger, distance)


func _tick_defeat(delta: float) -> void:
	_walk.tick(delta, Vector2.ZERO)
	_walk.tick_leap(delta)
	_tick_others(delta)
	if _defeat.tick(delta):
		_come_back()


## Kuřátko má zase všechna srdíčka a začíná level od začátku u jeho vchodu. Hra se uloží, aby ten,
## kdo ji teď vypne, pokračoval stejně jako ten, kdo hraje dál.
func _come_back() -> void:
	_defeat.recover()
	var id: StringName = _levels.find_key(level)
	var is_morning := level.restarts_in_the_morning
	if level.forget():
		# Uložená hra o novém začátku ještě neví, proto se z ní nic nečte.
		_levels[id] = Levels.open(id, chick, _progress.data.rocks_seed)
		_levels[id].day = clock.day
		_levels[id].start_day()
	_enter(id)
	if is_morning:
		_night.skip_to_morning()
		_prepare_morning()
	_appear_at(map.door)
	chick.facing = Vector2.DOWN
	travelled.emit()
	_save()


func _appear_at(place: Vector2) -> void:
	_tap_walk.stop()
	_actions.forget_press()
	_walk.put(place)
	# I hnízdo v levelu 2: načtená hra v něm začíná a první stisk by prospal den (H136, H262).
	_night.is_still_home = level.can_sleep()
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
		_levels[id] = Levels.open(id, chick, _progress.data.rocks_seed)
		_levels[id].day = clock.day
		_levels[id].read(_progress.data)
		_levels[id].start_day()
	if level:
		level.perceive(WorldEvent.new(Level.LEFT, chick.position))
	level = _levels[id]
	advice.step = null
	level.companions = [friend.chick, wolf.character]
	for beetle in beetles:
		beetle.enter(level)
	# Kde jde o srdíčka přijít, tam jsou odteď vidět (H112).
	if not level.hits.is_empty():
		chick.remember(&"saw_forest")
	_walk.enter(level)
	_tap_walk.enter(level)
	friend.enter(level)
	wolf.enter(level)


func _prepare_morning(has_slept: bool = true) -> void:
	# Načtená hra nebo začátek levelu nový den nejsou, házelo by se pokaždé znovu.
	if clock.day != _rocks_day:
		_rocks_day = clock.day
		WormRocks.grow_back(chick)
	_actions.start_day()
	for visited: Level in _levels.values():
		visited.day = clock.day
		visited.start_day(has_slept)


func _announce(event: WorldEvent) -> void:
	var is_hit := level.hits.has(event.kind) and not is_sleeping() and not is_defeated()
	# Zásah přeruší, co kuřátko dělalo, jinak by to dokončilo za letu.
	if is_hit:
		chick.brain.stop()
	chick.perceive(event)
	level.perceive(event)
	friend.perceive(event)
	wolf.perceive(event)
	advice.perceive(event)
	if event.kind == FallenLog.RELEASED:
		_until_skip = Tuning.SKIPS_AFTER
	if not _is_silent:
		happened.emit(event)
	if is_hit:
		_hurt(event.position, level.hits[event.kind])
	# Píšťalku dá vlk kuřátku třeba i na jiné mapě, než kde byl v pasti.
	if level.milestones.has(event.kind) or event.kind == FreeWolf.GIFT:
		_save()
	elif event.kind == &"whistled":
		_progress.save_first_whistle()


func _save() -> void:
	_progress.save(_levels, level)


func _load() -> void:
	_progress.restore()
	# Dřívko mimo mapu nebo ve vodě by nešlo zvednout. Vrátí se pod kámen.
	var stick := meadow.stick
	if not stick.is_given and not Walkable.new(map).is_free(stick.position, 0.0):
		stick.position = map.stone
	if _progress.data.map != Levels.FIRST:
		_enter(_progress.data.map)
	_appear_at(level.start_place())
