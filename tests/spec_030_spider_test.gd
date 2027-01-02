extends SpiderSuite
## Pavouk v pelíšku ze zadání docs/specs/030-difficulty.md: Maje ustoupí, na Juli rovnou vyrazí.

const MAJA := &"rainbow"
const CHICKS: Array[StringName] = [JULI, MAJA]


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
	_game.chick.remember(Friend.FREE)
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


## Kdo jde dál než 2,6 m kolem, toho si nevšimne, i když by na něj dosáhl.
func test_passing_by_is_safe() -> void:
	_open(JULI)
	for i in 64:
		var place := DEN + Vector2.from_angle(TAU * i / 64.0) * 2.7
		if Walkable.new(_game.map).is_free(place, 0.4, _level.obstacles()):
			_put(place)
	assert_array(_seen).not_contains([&"spider_rushed", &"spider_bit"])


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
	_game._night.fall_asleep(_game.level, false)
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
		_game.chick.remember(Friend.FREE)
		_put(DEN + Vector2(-4.0, 0))
		_game.friend.arrive()
		for _i in 90:
			_game.friend.chick.position = DEN + Vector2(-1.5, 0)
			_game.tick(TICK)
		assert_str(String(_level.den.phase)).is_equal("sleeping")
