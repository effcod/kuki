extends GdUnitTestSuite
## Pavouk v pelíšku ze zadání docs/specs/030-difficulty.md: Maje ustoupí, na Juli rovnou vyrazí.

const TICK := GameFixture.TICK
const JULI := &"red"
const MAJA := &"rainbow"
const CHICKS: Array[StringName] = [JULI, MAJA]
const DEN := Vector2(8, -5)
const AWAY := Vector2(-2.0, 0.3)
const SPIDER_RADIUS := 0.85
const SAFE := 3.7

var _game: Game
var _level: WebLevel
var _spider: Character
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	GameFixture.forget_save()
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_level.web_cuts = 3
	_level.key_given = true
	_level.nest_shown = true
	_spider = _level.spider
	_level.repair.settle()
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_put(AWAY)


func _put(at: Vector2) -> void:
	_game.chick.brain.stop()
	_game.chick.position = at
	_game.tick(TICK)


## Čeká nejvýš deset vteřin, ať test bez kousnutí zčervená a nezasekne se.
func _wait_for_the_bite() -> void:
	for _i in roundi(10.0 / TICK):
		if _seen.has(&"spider_bit"):
			return
		_game.tick(TICK)
	fail("Pavouk nekousl.")


func _around(distance: float, ways: int = 16) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for i in ways:
		var place := DEN + Vector2.from_angle(TAU * i / ways) * distance
		if Walkable.new(_game.map).is_free(place, 0.4, _level.obstacles()):
			places.append(place)
	return places


## Pavouk stojí na volném suchu a nikoho se nedotýká.
func _check_spider(message: String) -> void:
	var walls := _level._things() + _game.wolf.body()
	var at := _spider.position
	var is_free := Walkable.new(_game.map).is_free(at, SPIDER_RADIUS, walls)
	assert_bool(is_free).override_failure_message(message + ": %s" % at).is_true()
	for chick: Character in [_game.chick, _game.friend.chick]:
		if chick == _game.chick or _game.friend.is_out():
			var gap := at.distance_to(chick.position)
			assert_float(gap).override_failure_message(message).is_greater(SPIDER_RADIUS + 0.35)


## Měsíček nad ním by vypadal jako výzva ke spaní (H249).
func _check_sleeping_without_a_bubble() -> void:
	assert_str(String(_level.den.phase)).is_equal("sleeping")
	assert_array([&"sleep", &"laze"]).contains([_spider.action()])
	assert_str(String(_spider.icon())).is_empty()


func test_sleeping_spider_minds_nobody_farther_than_two_and_half_meters() -> void:
	for id in CHICKS:
		_open(id)
		_put(DEN + Vector2(0, 2.65))
		GameFixture.run(_game, 5.0)
		_check_sleeping_without_a_bubble()
		assert_array(_seen).not_contains([&"spider_woke", &"spider_rushed", &"spider_bit"])
		_put(DEN + Vector2(0, 2.55))
		assert_bool(_seen.has(&"spider_rushed")).is_equal(id == JULI)
		assert_bool(_seen.has(&"spider_woke")).is_equal(id == MAJA)


## Ze všech stran: pavouk vstane, ustoupí stranou a po odchodu kuřátka se vrátí spát.
func test_spider_steps_aside_for_maja_and_comes_back() -> void:
	_open(MAJA)
	var places := _around(2.5)
	assert_int(places.size()).is_greater(10)
	for place in places:
		_open(MAJA)
		_put(place)
		var before := _spider.position.distance_to(place)
		for _i in 120:
			_game.tick(TICK)
			_check_spider("Kuřátko na %s" % place)
		assert_str(String(_level.den.phase)).is_equal("waiting")
		assert_float(_spider.position.distance_to(DEN)).is_equal_approx(2.4, 0.02)
		assert_float(_spider.position.distance_to(place)).is_greater(before + 0.2)
		assert_int(_seen.count(&"spider_woke")).is_equal(1)
		_put(DEN + Vector2(-4.2, 0.5))
		for _i in 90:
			_game.tick(TICK)
			_check_spider("Cestou zpátky")
		_check_sleeping_without_a_bubble()
		assert_vector(_spider.position).is_equal(DEN)
		assert_array(_seen).not_contains([&"spider_rushed", &"spider_bit", &"heart_lost"])


## Kdekoli kuřátko je, když pavouk odešel, dojde odtamtud pryč. I kolem něj se dá projít.
func test_spider_never_closes_maja_in() -> void:
	_open(MAJA)
	for place in _around(1.4, 8):
		_open(MAJA)
		_put(place)
		GameFixture.run(_game, 3.0)
		var walls := _level.obstacles()
		var cells := GameFixture.reachable(_game, place, walls)
		assert_bool(cells.has(Vector2i((AWAY / GameFixture.CELL).round()))).is_true()
		for i in 16:
			var beside := _spider.position + Vector2.from_angle(TAU * i / 16.0) * 1.3
			assert_bool(Walkable.new(_game.map).is_free(beside, 0.4, walls)).is_true()


## Hráč za pavoukem pořád chodí, s druhým kuřátkem a vlkem u sebe.
func test_following_the_spider_with_company_breaks_nothing() -> void:
	_open(MAJA)
	BearLevel.prepare(_game.chick)
	GameFixture.run(_game, 0.5)
	_game.chick.things.append(&"whistle")
	_put(DEN + Vector2(-3.0, 1.0))
	_game.friend.arrive()
	_game.whistle()
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var phases: Array[StringName] = []
	var wanted := Vector2.ZERO
	for i in 6000:
		if i % 20 == 0:
			var goal := _spider.position if random.randf() < 0.6 else DEN
			goal += Vector2.from_angle(random.randf() * TAU) * random.randf() * 7.0
			wanted = _game.chick.position.direction_to(goal)
			_game.chick.energy.value = 1.0
		_game.tick(TICK, wanted)
		if not phases.has(_level.den.phase):
			phases.append(_level.den.phase)
		var at := _spider.position
		var is_free := Walkable.new(_game.map).is_free(at, SPIDER_RADIUS, _level._things())
		assert_bool(is_free).override_failure_message("Pavouk na %s" % at).is_true()
		if not _game.chick.leap.is_airborne():
			assert_float(at.distance_to(_game.chick.position)).is_greater(SPIDER_RADIUS + 0.35)
	assert_int(phases.size()).is_equal(5)


## Pavouk jde stranou i zpátky tak, že počká na druhé kuřátko, které mu stojí v cestě.
func test_spider_waits_for_the_other_chick() -> void:
	_open(MAJA)
	_game.chick.remember(&"trap_open")
	_put(DEN + Vector2(-2.0, 0.0))
	GameFixture.run(_game, 3.0)
	assert_str(String(_level.den.phase)).is_equal("waiting")
	_put(DEN + Vector2(-4.5, 0.0))
	_game.friend.arrive()
	for _i in 90:
		_game.friend.chick.position = DEN
		_game.tick(TICK)
		assert_float(_spider.position.distance_to(DEN)).is_greater(SPIDER_RADIUS + 0.35)
	_game.friend.arrive()
	GameFixture.run(_game, 3.0)
	assert_vector(_spider.position).is_equal(DEN)


## Pryč od pavouka tam, kde je volno. Do vody ani do stromu nikdo neutíká.
func _way_out() -> Vector2:
	var at := _game.chick.position
	var walkable := Walkable.new(_game.map)
	var best := Vector2.ZERO
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		var is_free := walkable.is_free(at + way, 0.4, _level.obstacles())
		if is_free and way.dot(DEN.direction_to(at)) > best.dot(DEN.direction_to(at)):
			best = way
	return best


## Žádné varování: vyrazí hned a do půl vteřiny kousne.
func test_spider_rushes_at_juli_and_takes_a_heart() -> void:
	for place: Vector2 in [DEN + Vector2(-2.55, 0), DEN + Vector2(0, 1.4)]:
		_open(JULI)
		_game.chick.energy.value = 0.6
		_put(place)
		assert_array(_seen).contains([&"spider_rushed"])
		assert_str(String(_spider.icon())).is_equal("alert")
		GameFixture.run(_game, 0.5)
		assert_int(_seen.count(&"spider_bit")).is_equal(1)
		assert_int(_seen.count(&"heart_lost")).is_equal(1)
		assert_int(_game.chick.hearts.value).is_equal(2)
		assert_float(_game.chick.energy.value).is_equal_approx(0.6, 0.0001)
		assert_bool(_game.chick.leap.is_airborne()).is_true()
		assert_bool(_game.chick.is_crying()).is_true()


## Kdo jde pořád k němu nebo zůstane stát, přijde i o další srdíčka. Mezi kousnutími má přes vteřinu
## na nohou. Kdo dopadne na druhou stranu pelíšku, má o chvilku víc, pavouk ho musí oběhnout.
func test_juli_who_stays_is_bitten_again_and_again() -> void:
	for walks: bool in [false, true]:
		for place in _around(2.0, 8):
			_open(JULI)
			_put(place)
			_wait_for_the_bite()
			for left: int in [1, 0]:
				_seen.clear()
				var total := 0.0
				var on_feet := 0.0
				while not _seen.has(&"spider_bit") and total < 10.0:
					var chick := _game.chick
					var is_held := chick.brain.is_holding() or chick.leap.is_airborne()
					total += TICK
					on_feet += 0.0 if is_held else TICK
					var way := chick.position.direction_to(DEN) if walks else Vector2.ZERO
					_game.tick(TICK, way)
				assert_float(on_feet).is_between(1.0, 2.3)
				assert_float(total).is_less(3.5)
				assert_int(_game.chick.hearts.value).is_equal(left)
			assert_bool(_game.is_defeated()).is_true()


## Kdo se do 0,7 vteřiny po pláči rozběhne pryč, toho podruhé nekousne. Ze všech stran, unavenou
## Juli i za šera. Pavouk ji kus cesty honí a pak se vrátí spát.
func test_juli_can_always_run_away_after_a_bite() -> void:
	_open(JULI)
	for distance: float in [1.4, 2.0, 2.55]:
		for place in _around(distance):
			_open(JULI)
			_game.clock.time = 0.75
			_put(place)
			_wait_for_the_bite()
			var on_feet := 0.0
			for _i in roundi(12.0 / TICK):
				var chick := _game.chick
				chick.energy.value = 0.03
				if not chick.brain.is_holding() and not chick.leap.is_airborne():
					on_feet += TICK
				var way := _way_out() if on_feet > 0.7 else Vector2.ZERO
				_game.tick(TICK, way)
			var message := "Z %s" % place
			var bites := _seen.count(&"spider_bit")
			assert_int(bites).override_failure_message(message).is_equal(1)
			assert_vector(_spider.position).is_equal_approx(DEN, Vector2(0.01, 0.01))
			_check_sleeping_without_a_bubble()


## U pelíšku je rychlejší než kuřátko. Při honičce doběhne nejdál 6 m od něj a nikam nevleze.
func test_spider_is_fast_but_never_goes_far_from_its_den() -> void:
	assert_float(SpiderDen.RUSHES).is_greater(1.5 * _speed_of(JULI))
	var random := RandomNumberGenerator.new()
	random.seed = 5
	_open(JULI)
	var fastest := 0.0
	var wanted := Vector2.ZERO
	for i in 6000:
		if i % 20 == 0:
			var goal := DEN + Vector2.from_angle(random.randf() * TAU) * random.randf() * 6.0
			wanted = _game.chick.position.direction_to(goal)
			_game.chick.energy.value = 1.0
			_game.chick.hearts.refill()
		var before := _spider.position
		_game.tick(TICK, wanted)
		fastest = maxf(fastest, _spider.position.distance_to(before) / TICK)
		assert_float(_spider.position.distance_to(DEN)).is_less(6.2)
		var walls := _level._things()
		var is_free := Walkable.new(_game.map).is_free(_spider.position, SPIDER_RADIUS, walls)
		assert_bool(is_free).override_failure_message("Pavouk na %s" % _spider.position).is_true()
		if not _game.chick.leap.is_airborne():
			var gap := _spider.position.distance_to(_game.chick.position)
			assert_float(gap).is_greater(SPIDER_RADIUS + 0.3)
	assert_float(fastest).is_greater(5.0)
	assert_int(_seen.count(&"spider_bit")).is_greater(5)


func _speed_of(id: StringName) -> float:
	return (load("res://content/chicks/%s/chick.tres" % id) as ChickData).walk_speed


## Kdo jde dál než 2,6 m kolem, toho si nevšimne, i když by na něj dosáhl.
func test_passing_by_is_safe() -> void:
	_open(JULI)
	for i in 64:
		var place := DEN + Vector2.from_angle(TAU * i / 64.0) * 2.7
		if Walkable.new(_game.map).is_free(place, 0.4, _level.obstacles()):
			_put(place)
	assert_array(_seen).not_contains([&"spider_rushed", &"spider_bit"])


## Druhé kuřátko neodstrčí a nepoleze skrz něj.
func test_rushing_spider_goes_around_nobody() -> void:
	_open(JULI)
	_game.chick.remember(&"trap_open")
	_put(DEN + Vector2(-4.0, 0))
	_game.friend.arrive()
	_game.chick.position = DEN + Vector2(-2.55, 0)
	for _i in 60:
		_game.friend.chick.position = DEN + Vector2(-1.3, 0)
		_game.tick(TICK)
		var gap := _spider.position.distance_to(_game.friend.chick.position)
		assert_float(gap).is_greater(SPIDER_RADIUS + 0.35)


## Kdo přijde o poslední srdíčko, začne level znovu a pavouk v pelíšku zase spí nebo tam ještě není.
func test_third_bite_starts_the_level_again() -> void:
	_open(JULI)
	_game.chick.remember(&"mouse_free")
	_put(DEN + Vector2(0, 2.0))
	for _i in roundi(12.0 / TICK):
		_game.tick(TICK)
	var level := _game.level as WebLevel
	assert_object(level).is_not_same(_level)
	assert_int(level.web_cuts).is_equal(0)
	assert_vector(_game.chick.position).is_equal(_game.map.door)
	assert_int(_game.chick.hearts.value).is_equal(3)


## Ze všech stran dopadne na volné sucho, ze kterého se dá odejít.
func test_bitten_juli_lands_on_a_free_dry_place() -> void:
	_open(JULI)
	for place in _around(1.9, 12):
		_open(JULI)
		_put(place)
		_wait_for_the_bite()
		GameFixture.run(_game, 1.3)
		var at := _game.chick.position
		assert_bool(Walkable.new(_game.map).is_free(at, 0.4, _level.obstacles())).is_true()
		assert_float(at.distance_to(DEN)).is_between(3.4, SAFE)


func test_spider_who_mends_the_web_bites_nobody() -> void:
	_open(JULI)
	_level.repair = SpiderRepair.new(_spider, _game.map.places[&"web"], DEN)
	_level.repair._left = 0.0
	while _level.repair.phase != &"asleep":
		_game.chick.position = _spider.position + Vector2(0, 1.8)
		_game.tick(TICK)
	assert_array(_seen).not_contains([&"spider_rushed", &"spider_bit"])


## Kdo u pavouka usne, toho nekousne. Dojde si lehnout a ráno dá kuřátku tři vteřiny na odchod.
func test_sleeping_juli_is_safe_and_has_time_to_leave_in_the_morning() -> void:
	_open(JULI)
	_put(DEN + Vector2(-2.55, 0))
	_wait_for_the_bite()
	GameFixture.run(_game, 1.6)
	_game.chick.brain.stop()
	_game.clock.time = DayClock.NIGHT
	_game.tick(TICK)
	assert_bool(_game.is_sleeping()).is_true()
	_seen.clear()
	_game.chick.position = DEN + Vector2(-2.0, 0)
	while _game.is_sleeping():
		_game.tick(TICK)
	assert_vector(_spider.position).is_equal_approx(DEN, Vector2(0.01, 0.01))
	GameFixture.run(_game, 2.8)
	assert_array(_seen).not_contains([&"spider_rushed", &"spider_bit"])
	GameFixture.run(_game, 1.0)
	assert_array(_seen).contains([&"spider_bit"])


## Kolem pelíšku nevede nic, co hráč udělat musí. Ani cesta, ani myška, ani lekníny.
func test_nothing_the_player_must_do_is_near_the_den() -> void:
	_open(JULI)
	var map := _game.map
	var must: Array[Vector2] = []
	for i in map.path.size() - 1:
		for step in 11:
			must.append(map.path[i].lerp(map.path[i + 1], step / 10.0))
	for i in map.trails[&"to_nest"].size() - 1:
		for step in 11:
			var trail := map.trails[&"to_nest"]
			must.append(trail[i].lerp(trail[i + 1], step / 10.0))
	for pad in map.pads:
		must.append(Vector2(pad.x, pad.y))
	for gate in map.gates:
		must.append(gate.place)
	for place: StringName in [&"nest", &"bed", &"leaves", &"web"]:
		must.append(map.places[place])
	for place in must:
		assert_float(place.distance_to(DEN)).override_failure_message("%s" % place).is_greater(SAFE)


## Náročnost určuje vybrané kuřátko. Druhé u pavouka nic nespustí.
func test_the_other_chick_does_not_wake_the_spider() -> void:
	for id in CHICKS:
		_open(id)
		_game.chick.remember(&"trap_open")
		_put(DEN + Vector2(-4.0, 0))
		_game.friend.arrive()
		for _i in 90:
			_game.friend.chick.position = DEN + Vector2(-1.5, 0)
			_game.tick(TICK)
		assert_str(String(_level.den.phase)).is_equal("sleeping")
