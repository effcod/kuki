class_name BearLevel
extends Level
## Medvědí les, kde se schovává máma. Na kraji je na trní její pírko, u cesty spí medvěd
## a dutý strom zavaluje kláda.

## Skutek a událost: kuřátko má mámino pírko.
const FEATHER := &"feather_found"
## Skutek: medvěda vyhnaly včely, i když máma ještě venku není. Zapisuje se jen do uložené hry.
const BEAR_GONE := &"bear_gone"
const FEATHER_REACH := 1.8
## Jak rychle kuřátko uhne medvědovi, který si jde lehnout na jeho místo.
const PUSH_SPEED := 4.0
## Takhle blízko i u spícího medvěda má kuřátko jiné starosti než se protahovat.
const BEAR_WORRIES_AT := 8.0
## Takhle daleko od úkrytu musí medvěd ležet, aby se v něm dalo spát (H536).
const SLEEPS_FROM_BEAR := 8.0
## Co se v příběhu stalo, než se les otevřel.
const DONE_BEFORE: Array[StringName] = [
	&"mouse_free", &"branch_cut", &"wolf_fed", &"trap_open", FreeWolf.FREE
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
	milestones.append_array([FEATHER, &"bear_left", Reunion.DONE])


## Pro prohlížení mapy: kuřátko má za sebou všechno, bez čeho by se sem nedostalo.
## Píšťalku k tomu dá FreeWolf.
static func prepare(chick: Character) -> void:
	for deed in DONE_BEFORE:
		chick.remember(deed)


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
	_shake_hive(delta, events)
	_cluck(delta, events)
	_give_hints()
	return events + _find_feather()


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
	hints.clear()


func _is_leading() -> bool:
	return reunion.is_on()


## Spícího medvěda pípání nevzbudí, při honičce na něj není čas.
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
	if not trunk.is_by(_chick):
		return super()
	# Kdo už kládu zkusil, má zavolat vlka, další strčení nepomůže. Jinde hlavní tlačítko skáče.
	var wants_wolf := hints.has(&"whistle") and _chick.things.has(&"whistle")
	return ChickActions.WHISTLE if wants_wolf else &"push"


func begin(what: StringName) -> Intent:
	if what != &"push" or not trunk.is_by(_chick):
		return super(what)
	_news.append(WorldEvent.new(&"log_heaved", _chick.position))
	return trunk.push(_chick, ACT_PRIORITY)


## Kláda se jen zakývala.
func finish(what: StringName) -> Array[WorldEvent]:
	if what != &"push" or not trunk.is_by(_chick):
		return super(what)
	_chick.remember(FallenLog.TRIED)
	return [WorldEvent.new(&"log_stuck", _chick.position, Friend.LOST, map.places[&"log"])]


func perceive(event: WorldEvent) -> void:
	match event.kind:
		&"whistled":
			bear.hear_whistle()
		&"bear_held":
			_was_held = true
		&"jumped":
			if hive.is_under(_chick):
				hive.jump_at(_chick)
		LogHaul.WAITS:
			is_wolf_waiting = true
		LogHaul.BEGINS:
			is_wolf_waiting = false
			hints.clear()
			reunion.start()
		LEFT:
			is_wolf_waiting = false
			# Než se kuřátko vrátí, medvěd zase spí.
			bear.settle()
			_chick.wish = _chick.carrying
			_chick.pace = 1.0


## Pírko je zase na trní a medvěd spí. Kdo už shodil úl, má to za sebou, i když medvěd teprve utíká.
func forget() -> bool:
	if is_bear_gone() or bear.is_fleeing():
		return false
	_chick.things.erase(Reunion.FEATHER)
	for deed: StringName in [FEATHER, FallenLog.TRIED]:
		_chick.deeds.erase(deed)
	return true


## Včely ho vyhnaly z lesa. Máma je volná, jakmile se odtáhne kláda, viz FallenLog.remove().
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


func has_feather() -> bool:
	return _chick.deeds.has(FEATHER)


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


## Po třetím výskoku vyletí včely na medvěda. Nikoho jiného si nevšimnou.
func _shake_hive(delta: float, events: Array[WorldEvent]) -> void:
	for event in hive.tick(delta, not bear.is_lying()):
		if event.kind == &"hive_fell":
			event.target = bear.character.position
			bear.flee(hive.bees_need(event.target))
		events.append(event)


## Pod úlem stačí vyskočit, kuřátko odtud nikam neodletí. Jinde bez vlka nic nezmůže.
func _give_hints() -> void:
	hints.clear()
	_chick.wish = _chick.carrying
	hop_to = Vector2.INF
	if hive.is_under(_chick):
		hop_to = hive.place
		_chick.leap.running = 0.0
		if not bear.is_lying():
			hints.append(&"jump")
			return
	if is_wolf_here or not needs_wolf():
		return
	hints.append(&"whistle")
	if not bear.is_gone():
		_chick.wish = &"whistle"


## Kuřátko samo neodvalí kládu ani nezažene medvěda. Platí pro tlačítko i pro radu, hráč to ví,
## když kládu zkusil nebo když mu už vlk medvěda jednou podržel.
func needs_wolf() -> bool:
	if bear.is_gone():
		return trunk.is_there()
	return _was_held or _chick.deeds.has(FallenLog.TRIED)


func _find_feather() -> Array[WorldEvent]:
	var is_busy := _chick.brain.is_holding() or _chick.leap.is_airborne()
	var is_near := _chick.position.distance_to(map.places[&"feather"]) <= FEATHER_REACH
	if is_busy or not is_near or has_feather():
		return []
	_chick.remember(FEATHER)
	_chick.things.append(Reunion.FEATHER)
	# Otočí se k hráči, aby mu bylo vidět do obličeje.
	var ahead := _chick.position + Vector2.DOWN
	return [WorldEvent.new(FEATHER, _chick.position, Friend.LOST, ahead)]


## Kdo stojí medvědovi v cestě, toho medvěd odstrčí.
func _make_room(delta: float) -> void:
	var radius := _chick.data.radius
	for part in bear.body():
		var gap := _chick.position.distance_to(part.position)
		if gap < part.radius + radius - Walkable.TOLERANCE and not _chick.leap.is_airborne():
			var free := _walkable.move(_chick.position, Vector2.ZERO, radius, obstacles())
			_chick.position = _chick.position.move_toward(free, PUSH_SPEED * delta)
			return
