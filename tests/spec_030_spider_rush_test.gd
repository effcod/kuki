extends SpiderSuite
## Pavouk vyrazí na Juli a kousne ji (docs/specs/030-difficulty.md). Zbytek je
## ve spec_030_spider_test.gd, vlastní soubor je kvůli délce, viz verify.sh.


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
				chick.energy.value = 0.0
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


## Druhé kuřátko neodstrčí a nepoleze skrz něj.
func test_rushing_spider_goes_around_nobody() -> void:
	_open(JULI)
	_game.chick.remember(&"trap_open")
	_game.chick.remember(Friend.FREE)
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
