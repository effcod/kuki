extends GdUnitTestSuite
## Pavouk v pelíšku spí a válí se, kousnutou Juli kus cesty honí (docs/specs/030-difficulty.md).

const TICK := GameFixture.TICK
const JULI := &"red"
const MAJA := &"rainbow"
const CHICKS: Array[StringName] = [JULI, MAJA]
const DEN := Vector2(8, -5)
const AWAY := Vector2(-2.0, 0.3)
const SPIDER_RADIUS := 0.85

var _game: Game
var _level: WebLevel
var _spider: Character
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName, difficulty: StringName = GameFixture.difficulty_of(id)) -> void:
	GameFixture.forget_save()
	_game = _load(id, difficulty)
	_game.clock.day_seconds = 100000.0
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_level.web_cuts = WebLevel.WEB_CUTS
	_level.key_given = true
	_level.nest_shown = true
	_spider = _level.spider
	_level.repair.settle()
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_put(AWAY)


func _load(id: StringName, difficulty: StringName) -> Game:
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	return Game.new(data, SaveFile.new(GameFixture.save_path()), difficulty)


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


## Po kousnutí Juli utíká: pavouk běží za ní, ale pomaleji než ona, a potom se vrátí domů.
## Kdo se při honičce zastaví, toho kousne ještě jednou a pak už mu dá pokoj.
func test_spider_chases_juli_who_runs_away() -> void:
	for stops: bool in [false, true]:
		_open(JULI)
		_put(DEN + Vector2(-1.5, 1.5))
		_wait_for_the_bite()
		var walkable := Walkable.new(_game.map)
		var chased := 0.0
		var farthest := 0.0
		for _i in roundi(16.0 / TICK):
			var chick := _game.chick
			var is_chased := _level.den.phase == &"chasing"
			chased += TICK if is_chased else 0.0
			var before := _spider.position
			var way := Vector2.ZERO if stops and chased > 0.3 else DEN.direction_to(chick.position)
			_game.tick(TICK, way)
			if is_chased:
				var step := _spider.position.distance_to(before)
				assert_float(step).is_less_equal(chick.top_speed * TICK * 0.86)
			farthest = maxf(farthest, _spider.position.distance_to(DEN))
			var at := _spider.position
			assert_bool(walkable.is_free(at, SPIDER_RADIUS, _level._things())).is_true()
		assert_float(chased).is_greater(0.8)
		assert_float(farthest).is_greater(3.0)
		assert_int(_seen.count(&"spider_bit")).is_equal(2 if stops else 1)
		assert_vector(_spider.position).is_equal_approx(DEN, Vector2(0.01, 0.01))
		assert_str(String(_level.den.phase)).is_equal("sleeping")


## Maju nehoní nikdy.
func test_maja_is_never_chased() -> void:
	_open(MAJA)
	var random := RandomNumberGenerator.new()
	random.seed = 9
	var wanted := Vector2.ZERO
	for i in 3000:
		if i % 20 == 0:
			var goal := DEN + Vector2.from_angle(random.randf() * TAU) * random.randf() * 6.0
			wanted = _game.chick.position.direction_to(goal)
			_game.chick.energy.value = 1.0
		_game.tick(TICK, wanted)
		assert_bool(_level.den.phase in [&"rushing", &"biting", &"chasing"]).is_false()


## Uteče po kousnutí pryč. Vrátí, jestli ji pavouk honil.
func _is_chased_away() -> bool:
	_put(DEN + Vector2(-1.5, 1.5))
	for _i in roundi(12.0 / TICK):
		var flees := _seen.has(&"spider_bit") or _level.den.phase == &"waiting"
		_game.tick(TICK, DEN.direction_to(_game.chick.position) if flees else Vector2.ZERO)
		if _level.den.phase == &"chasing":
			return true
	return false


## Jestli honí, záleží na zvolené náročnosti, ne na kuřátku (H340).
func test_the_chase_depends_on_the_difficulty_and_not_on_the_chick() -> void:
	for id in CHICKS:
		_open(id, DifficultyData.HARD)
		assert_bool(_is_chased_away()).override_failure_message(id + " těžší").is_true()
		_open(id, DifficultyData.EASY)
		assert_bool(_is_chased_away()).override_failure_message(id + " lehčí").is_false()
		assert_array(_seen).not_contains([&"spider_bit"])


## Kdo hru při honičce uloží a zapne znovu, najde pavouka spát v pelíšku a náročnost zůstane.
func test_the_spider_sleeps_in_its_den_after_loading_a_chase() -> void:
	_open(MAJA, DifficultyData.HARD)
	assert_bool(_is_chased_away()).is_true()
	_game._save()
	_game = _load(MAJA, DifficultyData.EASY)
	_level = _game.level as WebLevel
	assert_str(String(_game.map.id())).is_equal("web_meadow")
	assert_bool(_game.chick.rules.is_spider_strict).is_true()
	GameFixture.run(_game, 1.0)
	assert_str(String(_level.den.phase)).is_equal("sleeping")
	assert_vector(_level.spider.position).is_equal(DEN)
	assert_float(_level.repair.mended()).is_equal(1.0)


## Kámen, který mezitím někdo odvalil na cestu zpátky, pavouk obejde a dojde domů.
func test_the_spider_gets_home_around_a_rock_rolled_into_its_way() -> void:
	var from := Vector2(8, 0.8)
	for aside: float in [-0.6, 0.0, 0.6]:
		_open(JULI)
		var way := PackedVector2Array()
		for i in 14:
			way.append(DEN.lerp(from, (i + 1) / 14.0))
		_level.den._way_back = way
		_spider.position = from
		_level.den._enter(&"returning")
		var rock := ObstacleData.create(&"rock", Vector2(8 + aside, -1.5), 0.7)
		_game.map.obstacles.append(rock)
		GameFixture.run(_game, 12.0)
		assert_str(String(_level.den.phase)).is_equal("sleeping")
		assert_vector(_spider.position).is_equal_approx(DEN, Vector2(0.01, 0.01))


## Chvíli spí a chvíli se jen válí, obojí u pelíšku a bez bubliny. Vzbudí ho pořád totéž.
func test_spider_sleeps_and_lazes_around() -> void:
	for id in CHICKS:
		_open(id)
		var seen: Dictionary[StringName, float] = {&"sleep": 0.0, &"laze": 0.0}
		for _i in roundi(90.0 / TICK):
			_game.tick(TICK)
			assert_str(String(_level.den.phase)).is_equal("sleeping")
			assert_str(String(_spider.icon())).is_empty()
			assert_vector(_spider.position).is_equal(DEN)
			seen[_spider.action()] += TICK
		assert_float(seen[&"sleep"]).is_greater(30.0)
		assert_float(seen[&"laze"]).is_greater(14.0)
		while _spider.action() != &"laze":
			_game.tick(TICK)
		_put(DEN + Vector2(0, 2.65))
		assert_array(_seen).not_contains([&"spider_woke", &"spider_rushed"])
		_put(DEN + Vector2(0, 2.55))
		assert_str(String(_level.den.phase)).is_equal("rushing" if id == JULI else "rising")
