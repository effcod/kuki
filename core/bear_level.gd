class_name BearLevel
extends Level
## Medvědí les, kde se schovává máma. U cesty spí medvěd a dutý strom zavaluje kláda.

## Skutek: medvěda vyhnaly včely, i když máma ještě venku není. Zapisuje se jen do uložené hry.
const BEAR_GONE := &"bear_gone"
## Jak rychle kuřátko uhne medvědovi, který si jde lehnout na jeho místo.
const PUSH_SPEED := 4.0
## Jak rychle kuřátko doběhne na místo, odkud se do klády tlačí.
const LOG_RUN := 6.0
## Takhle blízko i u spícího medvěda má kuřátko jiné starosti než se protahovat.
const BEAR_WORRIES_AT := 8.0
## Takhle daleko od úkrytu musí medvěd ležet, aby se v něm dalo spát (H536).
const SLEEPS_FROM_BEAR := 8.0
## Co se v příběhu stalo, než se les otevřel.
const DONE_BEFORE: Array[StringName] = [
	&"mouse_free", &"branch_cut", &"wolf_fed", &"trap_open", FreeWolf.FREE, Friend.FREE
]

## Skutek: máma je venku ze stromu. Kdo hru načte potom, najde les bez medvěda a bez klády.
const MOTHER := &"mother_free"
## Odkud je slyšet máma v dutém stromě, za jak dlouho kvokne znovu a kam to doléhá.
const CLUCKS_FROM := 8.0
const CLUCKS_EVERY := 9.0
const CLUCK_HEARD_TO := 12.0

var bear: Bear
## Kláda před dutým stromem.
var trunk: FallenLog
var hive: Hive
var reunion: Reunion
## Medvěd je pryč a vlk čeká u klády, až kuřátko přijde za ním.
var is_wolf_waiting: bool = false
## Když se teď kuřátko opře do klády, vlk zabere s ním. Řekne FreeWolf.
var has_wolf_to_help: bool = false
## Kuřátko si lehlo do úkrytu, protože to hráč chtěl. Kdo usne sám, spí venku (H538).
var sleeps_in_shelter: bool = false
## Úkryty v křoví, místa před dírou.
var _shelters: Array[Vector2] = []
var _is_by_tree: bool = false
var _until_cluck: float = 0.0
## Medvěda už jednou držel vlk, hráč tedy ví, k čemu píšťalka je.
var _was_held: bool = false
var _news: Array[WorldEvent] = []


func _init(map_data: MapData, chick: Character) -> void:
	super(map_data, chick)
	bear = Bear.new(chick, map)
	trunk = FallenLog.new(map.places[&"log"])
	hive = Hive.new(map.places[&"hive"])
	hits = {&"clawed": bear.data.throws}
	restarts_in_the_morning = false
	for place in map.places:
		if place.begins_with(Bear.BURROW):
			_shelters.append(map.places[place])
	reunion = Reunion.new(chick, trunk, map)
	milestones.append_array([&"bear_left", Reunion.DONE])


## Pro prohlížení mapy: kuřátko má za sebou všechno, bez čeho by se sem nedostalo.
## Píšťalku k tomu dá FreeWolf.
static func prepare(chick: Character) -> void:
	for deed in DONE_BEFORE:
		chick.remember(deed)
	FamilyFeather.give(chick)


func start_day(has_slept: bool = true) -> void:
	super(has_slept)
	if has_slept:
		bear.settle()


func tick(delta: float, _day_time: float) -> Array[WorldEvent]:
	if is_leading:
		return reunion.tick(delta, companions, obstacles())
	var events := _news
	_news = []
	events.append_array(bear.tick(delta, _walls()))
	for event in events:
		if event.kind == &"clawed":
			# Vzdálenost se počítá od medvěda, kuřátko má odletět od místa, kde stojí.
			hits[event.kind] = bear.distance() + bear.data.throws
	_chick.pace = bear.pace()
	_lean_on_log(delta, events)
	_shake_hive(delta, events)
	_cluck(delta, events)
	_give_hints()
	return events


## Medvěd si jde lehnout i v noci. Když to nestihne, nejtmavší chvíle ho na místo přenese.
func tick_animals(delta: float) -> void:
	bear.character.brain.tick(delta)
	var doing := _chick.brain.current
	if doing != null and doing.kind == &"sleep":
		bear.walk_home(delta, _walls())
		if doing.seconds_left < Game.SLEEP_SECONDS / 2.0 and not bear.is_lying():
			bear.settle()
	dangers = bear.surroundings()
	_make_room(delta)


func _is_at_bed() -> bool:
	return _chick.position.distance_to(_shelter()) <= WebLevel.NEST_REACH


## Co se dá dělat hned vedle úkrytu, má přednost. Kdo strká do kamene, nechce prospat den.
func _nest_place() -> Vector2:
	var shelter := _shelter()
	var is_far := bear.character.position.distance_to(shelter) >= SLEEPS_FROM_BEAR
	var is_quiet := bear.is_gone() or (bear.is_lying() and is_far)
	return shelter if is_quiet and not is_leading and offer().is_empty() else Vector2.INF


## Nejbližší úkryt.
func _shelter() -> Vector2:
	var best := Vector2.INF
	for place in _shelters:
		if _chick.position.distance_to(place) < _chick.position.distance_to(best):
			best = place
	return best


func before_sleep(at_home: bool) -> void:
	sleeps_in_shelter = at_home
	bear.calm_down()
	hive.forget_jump()
	trunk.let_go()
	hints.clear()


func _is_leading() -> bool:
	return reunion.is_on()


## U spícího medvěda se pípat smí, jen z toho může být zle. Při honičce na to není čas.
func _allows_peep() -> bool:
	return not is_leading and not bear.is_hunting() and bear.phase != &"searching"


## Spící medvěd otevírá oko každou chvíli, kvůli tomu by brouček pořád mizel.
func _allows_beetles() -> bool:
	return not is_leading and (bear.is_lying() or bear.is_gone())


## Kolem medvěda, který se teprve vrací do pelíšku, nikoho nepošle. Kdo je u něj, ať se nehne ani
## ve chvíli, kdy medvěd otevře oko. Zdálky na tom nezáleží.
func _allows_advice() -> bool:
	if bear.is_lying():
		return bear.phase == &"sleeping" or bear.distance() > BEAR_WORRIES_AT
	return bear.is_gone() or bear.phase == &"held"


func _advice_shuns() -> ObstacleData:
	if bear.is_gone() or bear.phase in [&"held", &"sleeping"]:
		return null
	return ObstacleData.create(NextStep.FOE, bear.character.position, BEAR_WORRIES_AT)


func _is_by_danger() -> bool:
	var is_near := not bear.is_lying() or bear.distance() <= BEAR_WORRIES_AT
	return not bear.is_gone() and is_near


func _is_alarmed() -> bool:
	return is_hunted or bear.phase in [&"stirring", &"watching", &"searching"]


func _is_hunted() -> bool:
	return bear.is_hunting()


## Při přivítání tlačítka nic nedělají, ať hráč mačká cokoli.
func help() -> bool:
	return is_leading


func offer() -> StringName:
	return &"push" if trunk.is_by(_chick) and not _is_bear_up() else super()


func begin(what: StringName) -> Intent:
	if what != &"push" or not trunk.is_by(_chick):
		return super(what)
	_news.append(WorldEvent.new(&"log_heaved", _chick.position))
	return trunk.push(has_wolf_to_help, not bear.is_gone(), ACT_PRIORITY)


## Strčení je u konce. Kláda o něm dá vědět a medvěd ji slyší.
func finish(what: StringName) -> Array[WorldEvent]:
	if what != &"push" or not trunk.is_pushed():
		return super(what)
	_chick.remember(FallenLog.TRIED)
	var how := trunk.finish()
	bear.hear(how)
	return [WorldEvent.new(how, _chick.position, Bear.ROARS_TO, trunk.center())]


func perceive(event: WorldEvent) -> void:
	match event.kind:
		&"whistled", &"peeped":
			bear.hear(event.kind)
		&"bear_held":
			_was_held = true
		&"jumped":
			if hive.is_under(_chick):
				hive.jump_at(_chick)
		LogHaul.WAITS:
			is_wolf_waiting = true
		FallenLog.RELEASED:
			is_wolf_waiting = false
			hints.clear()
			reunion.start(is_wolf_here)
		LEFT:
			is_wolf_waiting = false
			has_wolf_to_help = false
			trunk.let_go()
			# Než se kuřátko vrátí, medvěd zase spí.
			bear.settle()
			_chick.wish = _chick.carrying
			_chick.pace = 1.0


## Medvěd zase spí, mámino pírko kuřátku zůstane. Kdo už shodil úl, má to za sebou, i když
## medvěd teprve utíká. Kláda je ale zase na začátku.
func forget() -> bool:
	if trunk.is_there():
		trunk.put_back()
	if is_bear_gone() or bear.is_fleeing():
		return false
	_chick.deeds.erase(FallenLog.TRIED)
	return true


## Včely ho vyhnaly z lesa. Máma je volná, jakmile se odtáhne kláda, viz FallenLog.
func is_bear_gone() -> bool:
	return bear.is_gone()


func write(data: SaveData) -> void:
	super(data)
	if is_bear_gone() and not data.deeds.has(BEAR_GONE):
		data.deeds.append(BEAR_GONE)


func read(data: SaveData) -> void:
	super(data)
	if is_mother_free():
		trunk.remove()
	if is_mother_free() or data.deeds.has(BEAR_GONE):
		hive.drop()
		bear.leave()


func is_mother_free() -> bool:
	return _chick.deeds.has(MOTHER)


func obstacles() -> Array[ObstacleData]:
	return super() + bear.body() + trunk.obstacles


## Co stojí v cestě medvědovi.
func _walls() -> Array[ObstacleData]:
	return super.obstacles() + trunk.obstacles + avoids


## Z dutého stromu se ozve máma. Napoprvé se po ní kuřátka rozhlédnou.
func _cluck(delta: float, events: Array[WorldEvent]) -> void:
	var tree := map.places[&"tree"]
	var was_near := _is_by_tree
	_is_by_tree = _chick.position.distance_to(tree) <= CLUCKS_FROM
	_until_cluck -= delta
	if not _is_by_tree or not trunk.is_there():
		return
	if not bear.is_lying() and not bear.is_gone():
		return
	if was_near and _until_cluck > 0.0:
		return
	_until_cluck = CLUCKS_EVERY
	var kind := &"mother_called" if was_near else &"mother_heard"
	events.append(WorldEvent.new(kind, tree, CLUCK_HEARD_TO))


## Po posledním výskoku vyletí včely na medvěda, i na spícího. Nikoho jiného si nevšimnou.
func _shake_hive(delta: float, events: Array[WorldEvent]) -> void:
	for event in hive.tick(delta):
		if event.kind == &"hive_fell":
			event.target = bear.character.position
			bear.flee(hive.bees_need(event.target))
		events.append(event)


## Kuřátko doběhne k pravému konci klády, opře se a jede s ní. Druhé má místo vedle něj.
func _lean_on_log(delta: float, events: Array[WorldEvent]) -> void:
	if not trunk.is_pushed():
		return
	var doing := _chick.brain.current
	if doing == null or doing.kind != &"push":
		trunk.let_go()
		return
	if trunk.slide(doing.seconds_left):
		events.append(WorldEvent.new(&"log_slid", _chick.position, 0.0, trunk.center()))
	doing.target = trunk.center() + FallenLog.HELPS_FROM
	var way := trunk.way_to_push(_chick.position) - _chick.position
	_chick.facing = FallenLog.AWAY.normalized()
	if way.length() > 0.1:
		_chick.facing = way.normalized()
	_chick.position = _walkable.move(
		_chick.position, way.limit_length(LOG_RUN * delta), _chick.data.radius, obstacles()
	)


## Honí, řve nebo hledá. Do klády se při tom nestrká.
func _is_bear_up() -> bool:
	return bear.is_hunting() or bear.phase == &"searching"


## Pod úlem stačí vyskočit, kuřátko odtud nikam neodletí. Píšťalka pomůže tomu, po kom jde medvěd,
## a tomu, kdo strká do klády. Jinde vede rada k úlu a pulzující píšťalka by mátla.
func _give_hints() -> void:
	hints.clear()
	_chick.wish = _chick.carrying
	hop_to = Vector2.INF
	if hive.is_under(_chick):
		hop_to = hive.place
		_chick.leap.running = 0.0
		hints.append(&"jump")
		return
	var is_by_log := trunk.is_by(_chick)
	if is_by_log and _is_bear_up():
		_chick.wish = &"alert"
	if is_wolf_here or not (trunk.has_cracked or _was_held):
		return
	if is_by_log or bear.is_hunting():
		hints.append(&"whistle")


## Hráč kládu zkusil nebo mu vlk medvěda jednou podržel. Dokud je medvěd v lese, čeká ho úl.
func knows_log() -> bool:
	return _was_held or _chick.deeds.has(FallenLog.TRIED)


## Kdo stojí medvědovi v cestě, toho medvěd odstrčí.
func _make_room(delta: float) -> void:
	var radius := _chick.data.radius
	for part in bear.body():
		var gap := _chick.position.distance_to(part.position)
		if gap < part.radius + radius - Walkable.TOLERANCE and not _chick.leap.is_airborne():
			var free := _walkable.move(_chick.position, Vector2.ZERO, radius, obstacles())
			_chick.position = _chick.position.move_toward(free, PUSH_SPEED * delta)
			return
