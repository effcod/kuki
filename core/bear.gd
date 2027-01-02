class_name Bear
extends LedAnimal
## Medvěd, který hlídá les. Spí, občas se zavrtí a otevře oko, a kdo se u toho hýbe, toho honí.
## Z honičky se vrací na své místo a zase usne. Jak je přísný, určuje BearData a DifficultyData.

const BEAR := "res://content/animals/bear/animal.tres"
## Spí hlavou k příchodu, aby na něj bylo od začátku vidět.
const FACING := Vector2.LEFT
## Kruhy, které vleže zabírá: o kolik jsou před středem a za ním.
const LYING_PARTS: Array[float] = [0.7, -0.7]
const STANDING_PARTS: Array[float] = [0.0]
## Křoví, u kterého se před ním dá schovat. Stačí se ho z kterékoli strany dotknout.
const BURROW := &"burrow"
const WOLF := &"wolf"
## Jak velký kruh kolem sebe si drží, když je vzhůru.
const SHUNNED_WITHIN := 1.9
## Když ho drží vlk, kuřátko se kolem něj protáhne i v úzké uličce. Jinak by ho v ní uvěznil.
const HELD_RADIUS := 0.3
const HEARD_TO := 9.0
const ROARS_TO := 30.0
## Než zařve, vyskočí na nohy.
const GETS_UP_FOR := 0.3
const SWIPE_SECONDS := 1.1
## Tlapa míří tam, kde kuřátko bylo při napřáhnutí. Kdo uhne do strany, tomu nic neudělá.
const SWIPE_AIM := 0.5
const STOMPS_EVERY := 0.5
## Jak často smí hledat cestu a jak dlouho se na svém místě otáčí, než si lehne.
const LOOKS_EVERY := 0.3
## Před včelami doběhne k východu a ještě kousek mezi stromy. Déle než FLEES_FOR to netrvá.
const EXIT := &"bear_exit"
const OUT_BEHIND_EXIT := 9.0
const FLEES_FOR := 20.0
const TURNS_FOR := 0.7

var data: BearData
## Co právě dělá: sleeping, stirring, watching, roaring, chasing, swiping, standing, searching,
## returning, held, když ho drží vlk, stung, když utíká před včelami, nebo gone, když je pryč.
var phase: StringName = &"sleeping"
var _rules: DifficultyData
var _map: MapData
var _den: Vector2
var _walk: PathWalk
var _walkable: Walkable
var _random := RandomNumberGenerator.new()
var _since: float = 0.0
## Jak dlouho ještě bude spát, vrtět se, koukat nebo se na svém místě otáčet.
var _until_change: float = 0.0
var _until_look: float = 0.0
var _until_stomp: float = 0.0
## Jak dlouho se kuřátko při otevřeném oku hýbalo.
var _moved_for: float = 0.0
## Oko otevřel tenhle skok. Dokud neskončí, jako další pohyb se nepočítá.
var _is_first_jump: bool = false
## Tlapa už při téhle ráně dopadla.
var _has_swiped: bool = false
## V téhle honičce už kuřátko zasáhl.
var _has_hurt: bool = false
## Jak dlouho honička trvá, i s napřahováním a stáním.
var _chased_for: float = 0.0
## Vzbudila ho píšťalka nebo kláda. Honičku kvůli dálce nevzdá, dokud k němu nedoběhne vlk.
var _is_called: bool = false
var _news: Array[WorldEvent] = []


func _init(chick: Character, map: MapData) -> void:
	_chick = chick
	_rules = chick.rules
	_map = map
	_den = map.places[&"bear"]
	data = load(BEAR) as BearData
	character = Character.new(data, _den)
	_walk = PathWalk.new(character, map, data.radius)
	_walkable = Walkable.new(map, false)
	_random.randomize()
	settle()


## Je zpátky na svém místě a spí. Koho vyhnaly včely, ten už se nevrátí.
func settle() -> void:
	if is_fleeing() or is_gone():
		leave()
		return
	character.position = _den
	character.facing = FACING
	character.walking = false
	_walk.stop()
	_fall_asleep()


## Kuřátko už ho nezajímá. Kdo leží, spí dál, ostatní se vrátí.
func calm_down() -> void:
	if is_fleeing() or is_gone():
		return
	if is_lying():
		_fall_asleep()
	elif phase != &"returning":
		_enter(&"returning")


## Slyší kuřátko nebo kládu. Ta, když praskne, ho vzbudí odkudkoli, a když jen zavrže, zavrtí se.
func hear(what: StringName) -> void:
	match what:
		&"whistled":
			# Kdo po kuřátku nejde, toho hvizd vzbudí jen zblízka. Kdo ho honí, slyší ho všude.
			if is_hunting() or distance() <= Tuning.BEAR_HEARS_WHISTLE_FROM:
				_answer()
		&"peeped":
			# Zblízka kvůli tomu spící otevře oko, stejně jako po skoku.
			var is_asleep := phase in [&"sleeping", &"stirring"]
			if is_asleep and distance() <= Tuning.BEAR_HEARS_PEEP_FROM:
				_open_eye(_chick.leap.is_airborne())
		FallenLog.CREAKED:
			if phase == &"sleeping":
				_until_change = 0.0
		FallenLog.CRACKED:
			_answer()


func _answer() -> void:
	if phase == &"held" or is_fleeing() or is_gone():
		return
	_is_called = true
	# Vlk ho musí stihnout chytit, i když honička už končila.
	_chased_for = 0.0
	if not is_hunting():
		_wake(_news)


## Vlk se mu postavil do cesty. Kuřátku nic neudělá, dokud ho vlk nepustí.
func hold() -> void:
	_is_called = false
	_enter(&"held")
	_start(&"held")


## Vlk ho pustil. Zařve, a kuřátko má proto zase náskok.
func release() -> void:
	_enter(&"roaring")


## Letí na něj včely. Než doletí, kouká na úl, potom uteče z lesa. Spícího pád úlu vyleká.
func flee(bees_in: float) -> void:
	var is_startled := is_lying()
	_enter(&"stung")
	_until_change = bees_in
	if is_startled:
		_start(&"wake", INF, &"alert")
		_news.append(WorldEvent.new(&"bear_startled", character.position, ROARS_TO))


## Není v lese a už se nevrátí.
func leave() -> void:
	character.walking = false
	character.position = _map.places[EXIT] + Vector2(OUT_BEHIND_EXIT, 0)
	_enter(&"gone")


func is_fleeing() -> bool:
	return phase == &"stung"


func is_gone() -> bool:
	return phase == &"gone"


## Leží a kolem se musí po špičkách.
func is_lying() -> bool:
	return phase in [&"sleeping", &"stirring", &"watching"]


## Má otevřené oko a kuřátko je tak blízko, že se nesmí hýbat.
func is_watching_chick() -> bool:
	return phase == &"watching" and _is_chick_near()


## Jde po kuřátku.
func is_hunting() -> bool:
	return phase in [&"roaring", &"chasing", &"swiping", &"standing"]


## Kde je proti kuřátku.
func offset() -> Vector2:
	return character.position - _chick.position


## Co z mapy zabírá. Vleže je dlouhý, jinak se počítá jen trup. Prchající nikoho nezastaví.
func body() -> Array[ObstacleData]:
	var circles: Array[ObstacleData] = []
	if is_fleeing() or is_gone():
		return circles
	var radius := HELD_RADIUS if phase == &"held" else data.radius
	for part in LYING_PARTS if is_lying() else STANDING_PARTS:
		var at := character.position + character.facing * part
		circles.append(ObstacleData.create(&"bear", at, radius))
	return circles


## Kam si k němu druhé kuřátko a vlk netroufnou. Když leží, stačí do něj nevrazit.
func surroundings() -> Array[ObstacleData]:
	if is_lying() or is_gone():
		return body()
	return [ObstacleData.create(&"bear", character.position, SHUNNED_WITHIN)]


## Jakou částí své rychlosti kuřátko jde.
func pace() -> float:
	return data.sneak_pace if is_lying() and distance() <= data.sneak_within else 1.0


## Kuřátko je v křoví nebo na kraji lesa, tam za ním medvěd nejde.
func is_chick_safe() -> bool:
	if _chick.position.distance_to(_map.door) <= data.edge_reach:
		return true
	for obstacle in _map.obstacles:
		if obstacle.kind == BURROW:
			var limit := obstacle.radius + _chick.data.radius + data.burrow_reach
			if _chick.position.distance_to(obstacle.position) <= limit:
				return true
	return false


## walls je všechno, co mu kromě mapy stojí v cestě.
func tick(delta: float, walls: Array[ObstacleData]) -> Array[WorldEvent]:
	var events := _news
	_news = []
	_since += delta
	character.walking = false
	match phase:
		&"sleeping", &"stirring":
			_sleep(events)
		&"watching":
			_watch(delta, events)
		&"roaring":
			_roar(events)
		&"chasing":
			_chase(delta, walls, events)
		&"swiping":
			_swipe(delta, walls, events)
		&"standing":
			_stand(delta)
		&"searching":
			if _since >= data.searches_for:
				_enter(&"returning")
		&"returning":
			walk_home(delta, walls)
		&"stung":
			_flee(delta, walls, events)
	return events


## Dojde na své místo, otočí se jako předtím a lehne si.
func walk_home(delta: float, walls: Array[ObstacleData]) -> void:
	if phase != &"returning":
		return
	if character.position.distance_to(_den) < 0.05:
		character.position = _den
		character.facing = FACING
		character.walking = false
		_until_change -= delta
		if _until_change <= 0.0:
			_fall_asleep()
		return
	_walk_to(_den, data.walk_speed, delta, walls)


func _sleep(events: Array[WorldEvent]) -> void:
	if _is_chick_near() and _chick.leap.is_airborne():
		_open_eye(true)
	elif _since < _until_change:
		return
	elif phase == &"sleeping":
		_enter(&"stirring")
		_until_change = data.stirs_for
		_start(&"stir", INF, &"alert")
		events.append(WorldEvent.new(&"bear_stirred", character.position, HEARD_TO))
	else:
		_open_eye(false)


func _open_eye(by_jump: bool) -> void:
	_enter(&"watching")
	_until_change = _random.randf_range(data.watches_for.x, data.watches_for.y)
	_moved_for = 0.0
	_is_first_jump = by_jump
	_start(&"one_eye", INF, &"eye")


func _watch(delta: float, events: Array[WorldEvent]) -> void:
	_is_first_jump = _is_first_jump and _chick.leap.is_airborne()
	var is_jumping := _chick.leap.is_airborne() and not _is_first_jump
	if _is_chick_near() and (_chick.walking or is_jumping):
		_moved_for += delta
	if _moved_for >= _rules.bear_stop_seconds:
		_wake(events)
	elif _since >= _until_change:
		_fall_asleep()


## Běží k východu a za ním rovně dál, dokud není z lesa pryč.
func _flee(delta: float, walls: Array[ObstacleData], events: Array[WorldEvent]) -> void:
	if _since < _until_change:
		character.look_at(_map.places[&"hive"])
		return
	if not _does(&"stung"):
		_start(&"stung")
		events.append(WorldEvent.new(&"bear_stung", character.position, ROARS_TO))
	var exit := _map.places[EXIT]
	if character.position.x < exit.x - 0.1:
		_walk_to(exit, data.flees_speed, delta, walls)
	else:
		character.position.x += data.flees_speed * delta
		character.facing = Vector2.RIGHT
		character.walking = true
	_stomp(delta, events)
	if character.position.x >= exit.x + OUT_BEHIND_EXIT or _since >= FLEES_FOR:
		leave()
		events.append(WorldEvent.new(&"bear_left", _chick.position))


func _wake(events: Array[WorldEvent]) -> void:
	_enter(&"roaring")
	_start(&"wake")
	events.append(WorldEvent.new(&"bear_woke", character.position, ROARS_TO))


func _roar(events: Array[WorldEvent]) -> void:
	character.look_at(_chick.position)
	if _since >= GETS_UP_FOR and not _does(&"roar"):
		_start(&"roar")
		events.append(WorldEvent.new(&"bear_roared", character.position, ROARS_TO))
	if _since >= data.head_start:
		_chased_for = 0.0
		_has_hurt = false
		_enter(&"chasing")


func _chase(delta: float, walls: Array[ObstacleData], events: Array[WorldEvent]) -> void:
	_chased_for += delta
	if _gives_up():
		_enter(&"searching")
		events.append(
			WorldEvent.new(&"bear_gave_up", character.position, ROARS_TO, _chick.position)
		)
		return
	var is_near := distance() <= data.swipes_from
	if is_near and is_chick_safe():
		# Zavolaný medvěd před křovím jen stojí a kouká, dovnitř se netlačí.
		character.brain.stop()
		character.look_at(_chick.position)
		return
	if is_near and _sees_chick(walls):
		_enter(&"swiping")
		_has_swiped = false
		character.look_at(_chick.position)
		_start(&"swipe", SWIPE_SECONDS)
		events.append(WorldEvent.new(&"bear_swung", character.position, HEARD_TO))
		return
	_walk_to(_chick.position, _rules.bear_run_share * _chick.top_speed, delta, walls)
	if not character.walking:
		# Mezi stromy, kam se nevejde, za kuřátkem jen kouká.
		character.brain.stop()
		character.look_at(_chick.position)
		return
	if not _does(&"run"):
		_start(&"run")
	_stomp(delta, events)


func _stomp(delta: float, events: Array[WorldEvent]) -> void:
	_until_stomp -= delta
	if _until_stomp <= 0.0:
		_until_stomp = STOMPS_EVERY
		events.append(WorldEvent.new(&"bear_stomped", character.position, HEARD_TO))


func _swipe(delta: float, walls: Array[ObstacleData], events: Array[WorldEvent]) -> void:
	_chased_for += delta
	if not _has_swiped and _since >= data.swipes_after:
		_has_swiped = true
		if _hits(walls):
			_has_hurt = true
			_enter(&"standing", false)
			events.append(WorldEvent.new(&"clawed", character.position, HEARD_TO))
			return
	if _since >= SWIPE_SECONDS:
		_enter(&"chasing")


func _stand(delta: float) -> void:
	_chased_for += delta
	if _since >= data.stands_for:
		_enter(&"chasing")


## Poslední srdíčko nevezme hned po předchozím. Kuřátko tak nikdy neskončí zahnané v koutě,
## ze kterého po ráně nestihlo utéct.
func _gives_up() -> bool:
	if _has_hurt and _chick.hearts.value == 1:
		return true
	var is_lost := is_chick_safe() or distance() >= data.gives_up_from
	return _chased_for >= data.chase_seconds or (is_lost and not _is_called)


func _hits(walls: Array[ObstacleData]) -> bool:
	var ahead := character.position.direction_to(_chick.position).dot(character.facing)
	var is_near := distance() <= data.swipe_reach and ahead >= SWIPE_AIM
	return is_near and _sees_chick(walls) and not is_chick_safe()


## Mezi ním a kuřátkem nic nestojí. Přes křoví ani přes kládu tlapou nedosáhne.
func _sees_chick(walls: Array[ObstacleData]) -> bool:
	return _walkable.is_line_clear(character.position, _chick.position, walls)


func _is_chick_near() -> bool:
	return distance() <= data.sneak_within


func _fall_asleep() -> void:
	_is_called = false
	_enter(&"sleeping")
	_until_change = _random.randf_range(data.sleeps_for.x, data.sleeps_for.y)
	_start(&"sleep", INF, &"sleep")


## Co dělal, na to zapomene. Jen po zásahu ještě dokončí ránu.
func _enter(next: StringName, stops: bool = true) -> void:
	phase = next
	_since = 0.0
	_until_look = 0.0
	_until_change = TURNS_FOR
	# Kdo kuřátko ztratil, jde zase spát. Podle měsíčku hráč pozná, že je klid.
	character.wish = &"sleep" if next in [&"searching", &"returning"] else &""
	if stops:
		character.brain.stop()


## Popojde k místu to. Cestu si každou chvíli najde znovu.
func _walk_to(to: Vector2, speed: float, delta: float, walls: Array[ObstacleData]) -> void:
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = LOOKS_EVERY
		_go(to, walls)
	_walk.tick(delta, speed)


## Vydá se co nejblíž k místu to. Když mu cestu zahradil vlk, jde tudy taky, vlk mu uhne sám.
func _go(to: Vector2, walls: Array[ObstacleData]) -> void:
	_walk.go(to, walls, true)
	if _walk.goal().distance_to(to) > data.swipes_from:
		var still := walls.filter(func(wall: ObstacleData) -> bool: return wall.kind != WOLF)
		_walk.go(to, still, true)
