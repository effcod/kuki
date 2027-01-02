class_name WebLevel
extends Level
## Level za vysokou trávou: myška v pavučině, schované hnízdo, pavouk opravář, žabí písnička
## a žížalky v dutém kmeni ucpaném listím.

const MOUSE := "res://content/animals/mouse/animal.tres"
const SPIDER := "res://content/animals/spider/animal.tres"
const FROG := "res://content/animals/frog/animal.tres"
const WEB := &"web"
## Skutek: myška je venku z pavučiny. Platí, i když se počet říznutí v ladění později zvýší.
const MOUSE_FREE := &"mouse_free"
const WEB_CUTS := Tuning.WEB_CUTS
const WEB_REACH := 2.2
## Pavučina drží na třech kruzích vedle sebe.
const WEB_SIDES: Array[float] = [-1.0, 0.0, 1.0]
const WEB_RADIUS := 0.45
const SPIDER_RADIUS := 0.85
const BUSH_RADIUS := 1.0
## Místo na spaní v travnatém domečku. Když s kuřátkem chodí druhé, lehnou si vedle sebe.
const BED := &"bed"
const BESIDE := 0.52
const NEST_REACH := 2.3
## Stěny travnatého domečku, měřeno od místa na spaní: x, y a poloměr. Dovnitř se jde zepředu.
## Boky sahají až k patě stěny na obrázku (NestView), jinak by kuřátko prošlo skrz.
const NEST_WALLS: Array[Vector3] = [
	Vector3(0.0, -1.7, 1.0),
	Vector3(-1.1, -1.5, 0.8),
	Vector3(1.1, -1.5, 0.8),
	Vector3(-1.0, -2.3, 0.7),
	Vector3(1.0, -2.3, 0.7),
	Vector3(-1.6, -0.75, 0.45),
	Vector3(1.6, -0.75, 0.45),
	Vector3(-1.35, -0.15, 0.3),
	Vector3(1.35, -0.15, 0.3)
]
const GIFT_REACH := 2.6
const GIFT_AFTER := 1.5
const SQUEAK_EVERY := 6.0
const HEARD_TO := 11.0
## Myška volá až ke vchodu, dokud k ní kuřátko poprvé nepřijde na doslech. Pak už ho zdaleka neruší.
const CALLS_TO := 30.0
## Když se myška raduje nebo dává klíč za kuřátkem, poodejde takhle stranou, aby byla vidět.
const ASIDE := 1.15
const ASIDE_SPEED := 2.6

var mouse: Character
var spider: Character
var repair: SpiderRepair
## Pavouk po opravě pavučiny, když už bydlí v pelíšku.
var den: SpiderDen
var guide: MouseGuide
## Myška potom, co dala kuřátku klíč.
var life: MouseLife
var leaves: LeafPile
## Poslední říznutí myšku osvobodí.
var web_cuts: int = 0:
	set(value):
		web_cuts = clampi(value, 0, WEB_CUTS)
		if web_cuts == WEB_CUTS:
			_chick.remember(MOUSE_FREE)
## Která strana pavučiny padne první, -1.0 levá a 1.0 pravá. V jedné hře pořád stejná.
var loose_side: float
var nest_shown: bool = false
var key_given: bool = false
var _web: Vector2
var _nest: Vector2
var _bed: Vector2
var _nest_walls: Array[ObstacleData] = []
var _until_squeak: float = 1.5
var _came_near: bool = false
var _until_gift: float = GIFT_AFTER
var _web_wall: Array[ObstacleData] = []
var _bush: ObstacleData
var _sidestep: Sidestep


func _init(map_data: MapData, chick: Character, game_number: int = 0) -> void:
	super(map_data, chick)
	loose_side = 1.0 if game_number % 2 == 0 else -1.0
	_web = map.places[WEB]
	_nest = map.places[&"nest"]
	_bed = map.places[BED]
	for wall in NEST_WALLS:
		var at := _bed + Vector2(wall.x, wall.y)
		_nest_walls.append(ObstacleData.create(&"nest", at, wall.z))
	for side in WEB_SIDES:
		_web_wall.append(ObstacleData.create(&"web", _web + Vector2(side, 0), WEB_RADIUS))
	_bush = ObstacleData.create(&"tall_grass", _nest, BUSH_RADIUS)
	mouse = Character.new(load(MOUSE) as CharacterData, _web + Vector2(0, 0.45))
	mouse.wish = &"alert"
	_sidestep = Sidestep.new(map, mouse.data.radius)
	guide = MouseGuide.new(mouse, map.trails[&"to_nest"], _sidestep)
	life = MouseLife.new(mouse, map, _sidestep)
	spider = Character.new(load(SPIDER) as CharacterData, _web)
	repair = SpiderRepair.new(spider, _web + Vector2(0, 0.5), map.places[&"den"])
	den = SpiderDen.new(spider, _chick, map, SPIDER_RADIUS)
	if _chick.rules.is_spider_strict:
		hits = {&"spider_bit": SpiderDen.THROWS}
	milestones.append_array([&"key_given", &"song_done"])
	song.frog = Character.new(load(FROG) as CharacterData, map.places[&"frog"])
	leaves = LeafPile.new(map.places[&"leaves"])
	leaves.is_gone = _chick.deeds.has(&"leaves_cleared")
	is_soil_covered = not leaves.is_gone


func is_mouse_free() -> bool:
	return _chick.deeds.has(MOUSE_FREE)


## Od prostředního říznutí drží už jen půlka. Kdo řeže jednou, žádnou půlku neuvidí.
func is_web_half() -> bool:
	return not is_mouse_free() and web_cuts * 2 >= WEB_CUTS


func start_day(has_slept: bool = true) -> void:
	super(has_slept)
	if key_given and has_slept:
		life.start_day()


func tick(delta: float, day_time: float) -> Array[WorldEvent]:
	var events := song.tick(delta, _chick, map.is_dry(_chick.position, _chick.data.radius))
	if not is_mouse_free():
		_came_near = _came_near or _chick.position.distance_to(mouse.position) <= HEARD_TO
		_squeak(delta, events, HEARD_TO if _came_near else CALLS_TO)
		return events
	events.append_array(leaves.tick(delta))
	life.acorns.tick(delta, _chick, obstacles())
	_look_around_mouse()
	if key_given and not mouse.brain.is_holding():
		life.tick(delta * mouse.tempo, day_time, _chick.position)
	else:
		if mouse.brain.is_holding() or guide.is_there():
			_step_aside(delta)
		if mouse.brain.is_holding() or guide.is_there() or guide.is_waiting():
			mouse.position = _sidestep.give_way(mouse.position, MouseGuide.SPEED * delta)
	if repair.phase != &"asleep":
		events.append_array(repair.tick(delta, _is_in(_web_wall), _is_in([den.obstacle])))
	else:
		events.append_array(den.tick(delta, _around_spider()))
		if not hits.is_empty():
			hits[&"spider_bit"] = den.throws()
	if not key_given and not mouse.brain.is_holding():
		_lead(delta, events)
	return events


func tick_animals(delta: float) -> void:
	mouse.brain.tick(delta)
	spider.brain.tick(delta)
	song.frog.brain.tick(delta)
	var doing := _chick.brain.current
	if doing == null or doing.kind != &"sleep":
		return
	if repair.phase == &"asleep":
		den.go_home(delta, _around_spider())
	if key_given:
		_look_around_mouse()
		# Než se rozední, musí to stihnout, proto běží.
		life.go_to_bed(delta * mouse.tempo, MouseGuide.SPEED)


func offer() -> StringName:
	if _is_by_web() and _has_sickle():
		return &"cut"
	return &"dig" if _can_rake() else super()


func begin(what: StringName) -> Intent:
	if what == &"dig" and _can_rake():
		_chick.look_at(leaves.position)
	if what != &"cut" or not _is_by_web():
		return super(what)
	_chick.look_at(_web)
	return Intent.new(&"cut", ACT_PRIORITY, CUT_SECONDS)


func finish(what: StringName) -> Array[WorldEvent]:
	if what == &"dig" and _can_rake():
		return _rake()
	if what != &"cut" or not _is_by_web():
		return super(what)
	web_cuts += 1
	if not is_mouse_free():
		return [WorldEvent.new(&"web_cut", _chick.position, 0.0, _web)]
	mouse.wish = &""
	var events: Array[WorldEvent] = [WorldEvent.new(&"mouse_freed", _web, HEARD_TO)]
	events.append_array(_break_sickle())
	return events


func obstacles() -> Array[ObstacleData]:
	var others := _things()
	if repair.phase == &"asleep":
		others.append(den.obstacle)
	return others


## Myška volná a v klidu, i když čmuchá nebo si po předání klíče někam jde. Žába až po písničce.
## Pavouk si pípání nevšímá.
func _replies() -> Array[WorldEvent]:
	var those: Array[WorldEvent] = []
	var has_to_lead := not key_given and mouse.walking
	if is_mouse_free() and not has_to_lead and life.is_idle():
		those.append(WorldEvent.new(&"mouse_answered", mouse.position, Peeping.LOUD))
	if song.is_over() and song.frog.brain.current == null:
		those.append(WorldEvent.new(&"frog_answered", song.frog.position, Peeping.LOUD))
	return those


func perceive(event: WorldEvent) -> void:
	mouse.perceive(event)
	song.frog.perceive(event)
	if event.kind == LEFT and repair.phase == &"asleep":
		den.settle()
	if event.kind == LEFT and key_given:
		life.lose()


func _is_alarmed() -> bool:
	return repair.phase == &"asleep" and den.is_awake()


## V lehčí hře pavouk neublíží a u toho, kdo stojí, stojí taky. Rada by jinak nepřišla nikdy.
func _allows_advice() -> bool:
	return super() or not _chick.rules.is_spider_strict


func can_sleep() -> bool:
	return nest_shown and _chick.position.distance_to(_bed) <= NEST_REACH


func _nest_place() -> Vector2:
	return _bed if nest_shown else Vector2.INF


## Do travnatého domečku si kuřátka vlezou, ať jdou spát kdekoli kolem něj.
func before_sleep(_at_home: bool) -> void:
	den.calm_down()
	beds.clear()
	if can_sleep():
		var aside := Vector2(BESIDE, 0)
		beds.append(_bed - aside if _chick.deeds.has(Friend.JOINS_AFTER) else _bed)
		beds.append(_bed + aside)


func start_place() -> Vector2:
	return _bed if nest_shown else super()


## Myška je zase v pavučině, klíč má u sebe a lekníny se potopí. Kdo klíčem už otevřel past,
## tomu to v příběhu zůstane.
func forget() -> bool:
	if _chick.deeds.has(&"trap_open"):
		return false
	_chick.things.erase(&"key")
	for deed: StringName in [MOUSE_FREE, &"leaves_cleared"]:
		_chick.deeds.erase(deed)
	_return_sickle()
	return true


func write(data: SaveData) -> void:
	data.web_cuts = web_cuts
	data.nest_shown = nest_shown
	data.key_given = key_given
	data.frog_verses = song.verses
	data.spider_home = repair.phase == &"asleep"


func read(data: SaveData) -> void:
	web_cuts = data.web_cuts
	nest_shown = data.nest_shown
	key_given = data.key_given
	is_story_by_bed = nest_shown and not key_given
	song.verses = mini(data.frog_verses, map.songs.size())
	if data.spider_home:
		repair.settle()
	if is_mouse_free():
		mouse.wish = &""
	if key_given:
		life.lose()


## Překážky kromě pavouka.
func _things() -> Array[ObstacleData]:
	var others := super.obstacles() + _nest_walls
	if not is_mouse_free() or repair.mended() >= 1.0:
		others.append_array(_web_wall)
	if not nest_shown:
		others.append(_bush)
	if not leaves.is_gone:
		others.append(leaves.obstacle)
	return others


## Komu a čemu se pavouk vyhne: věcem, vlkovi a druhému kuřátku.
func _around_spider() -> Array[ObstacleData]:
	var others := _things() + avoids
	if friend_at.is_finite():
		others.append(ObstacleData.create(&"chick", friend_at, _chick.data.radius))
	return others


## Komu se myška vyhne: vlkovi a oběma kuřátkům. A co jí stojí v cestě.
func _look_around_mouse() -> void:
	var bodies := avoids.duplicate()
	bodies.append(ObstacleData.create(&"chick", _chick.position, _chick.data.radius))
	if friend_at.is_finite():
		bodies.append(ObstacleData.create(&"chick", friend_at, _chick.data.radius))
	_sidestep.bodies = bodies
	_sidestep.others = obstacles()


## Stojí kuřátko tam, kde má něco přibýt? Druhé kuřátko uhne samo, na to se nečeká.
func _is_in(places: Array[ObstacleData]) -> bool:
	return places.any(
		func(place: ObstacleData) -> bool:
			return _chick.position.distance_to(place.position) < place.radius + _chick.data.radius
	)


func _is_by_web() -> bool:
	return not is_mouse_free() and _chick.position.distance_to(_web) <= WEB_REACH


## Jídlo je v levelu 2 až potom, co kuřátko pomůže myšce (H53).
func _can_rake() -> bool:
	return is_mouse_free() and leaves.is_by(_chick.position, _chick.data.radius)


func _rake() -> Array[WorldEvent]:
	var events := leaves.rake(_chick.position)
	if leaves.is_gone:
		is_soil_covered = false
		_chick.remember(&"leaves_cleared")
	return events


## Kuřátko stojí před myškou a zakrývá ji. Doleva je volno u pavučiny i u hnízda.
func _step_aside(delta: float) -> void:
	var away := _chick.position - mouse.position
	if absf(away.x) < ASIDE and away.y > -Friend.CRUMB and away.y < Friend.HIDES.y:
		var to := Vector2(_chick.position.x - ASIDE, mouse.position.y)
		mouse.position = _sidestep.go(mouse.position, to, ASIDE_SPEED * delta)


func _squeak(delta: float, events: Array[WorldEvent], heard_to: float) -> void:
	_until_squeak -= delta
	if _until_squeak <= 0.0:
		_until_squeak = SQUEAK_EVERY
		events.append(WorldEvent.new(&"mouse_squeaks", mouse.position, heard_to))


## Dovede kuřátko ke hnízdu, rozhrne trávu, vytáhne z něj schovaný klíč a dá mu ho.
func _lead(delta: float, events: Array[WorldEvent]) -> void:
	guide.tick(delta * mouse.tempo, _chick.position)
	mouse.wish = &"alert" if guide.is_waiting() else &""
	if guide.is_waiting():
		_squeak(delta, events, HEARD_TO)
	if not guide.is_there():
		return
	mouse.look_at(_chick.position)
	if not nest_shown:
		nest_shown = true
		is_story_by_bed = true
		mouse.carrying = &"key"
		events.append(WorldEvent.new(&"nest_shown", mouse.position, HEARD_TO, _nest))
	mouse.wish = &"key"
	if _chick.position.distance_to(mouse.position) > GIFT_REACH:
		return
	_until_gift -= delta
	if _until_gift <= 0.0:
		key_given = true
		is_story_by_bed = false
		mouse.carrying = &""
		mouse.wish = &""
		_chick.things.append(&"key")
		events.append(WorldEvent.new(&"key_given", mouse.position, HEARD_TO))
