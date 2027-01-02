extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/063-logs-and-rainbow-worms.md.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
const EATEN := &"rock_0_eaten"
const SAVE := "res://tests/saves/0.2.0/2_meadow_evening.json"

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_start(GameFixture.new_game())


func after_test() -> void:
	FoodSpot.rainbow_dice = func() -> float: return 1.0
	WormRocks.returns_dice = func() -> float: return 1.0


func after() -> void:
	GameFixture.forget_save()


func _start(game: Game) -> void:
	_game = game
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _dig(luck: float) -> void:
	_game.level.food.luck = func() -> float: return luck
	_seen.clear()
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 0.5)


## Uložená hra z 0.2.0, ve které je kámen na louce odvalený a žížalka pod ním snědená.
func _load_old() -> void:
	DirAccess.copy_absolute(SAVE, GameFixture.save_path())
	_start(GameFixture.load_game())


func _sleep() -> void:
	_game.chick.position = _game.map.nest()
	_game._night.fall_asleep(_game.level, true)
	GameFixture.run(_game, Game.SLEEP_SECONDS + 1.0)
	assert_bool(_game.is_sleeping()).is_false()


func test_every_map_has_food_in_a_log_the_chick_can_reach() -> void:
	for map in MAPS:
		_game.visit(map)
		var logs := _game.map.food_logs
		assert_int(logs.size()).is_greater_equal(Tuning.FOOD_LOGS_MIN)
		var cells := GameFixture.reachable(_game, _game.map.door, _game.level.obstacles())
		for place in logs:
			var message := "%s %s" % [map, place]
			var wood := _game.map.obstacles.filter(
				func(thing: ObstacleData) -> bool: return thing.position == place
			)
			assert_int(wood.size()).override_failure_message(message).is_equal(1)
			var trunk: ObstacleData = wood[0]
			assert_array([&"log", &"stump"]).contains([trunk.kind])
			assert_float(trunk.radius).is_equal(FoodSpot.RADIUS)
			# Zepředu, tam je díra, ze které žížalka kouká.
			var cell := Vector2i(((place + Vector2(0, 1.2)) / GameFixture.CELL).round())
			assert_bool(cells.has(cell)).override_failure_message(message).is_true()
			for what: StringName in [&"leaves", &"log", &"wolf", &"bear"]:
				if _game.map.places.has(what):
					var gap := place.distance_to(_game.map.places[what])
					assert_float(gap).override_failure_message(message).is_greater(4.0)
			assert_bool(place == _game.map.stump).is_false()


## První hrábnutí nenajde nic, třetí vždycky. Kůra přitom odpadává.
func test_bark_is_peeled_until_the_worm_is_found() -> void:
	_game.chick.energy.value = 0.2
	_game.chick.position = _game.map.food_logs[0] + Vector2(0, 0.95)
	_dig(0.0)
	assert_array(_seen).contains([&"bark_peeled"]).not_contains([&"worm_found"])
	_dig(0.51)
	assert_array(_seen).contains([&"bark_peeled"]).not_contains([&"worm_found"])
	_dig(1.0)
	assert_array(_seen).contains([&"worm_found"]).not_contains([&"bark_peeled"])
	var expected := 0.2 + Tuning.WORM_ENERGY - 3.0 * Tuning.DIG_ENERGY
	assert_float(_game.chick.energy.value).is_equal_approx(expected, 0.001)
	assert_str(String(_game.context())).is_empty()
	GameFixture.run(_game, Tuning.FOOD_REGROWS_AFTER)
	assert_str(String(_game.context())).is_equal("dig")


func test_rainbow_worm_in_the_grass_works_like_the_one_under_the_rock() -> void:
	for chance: float in [Tuning.RAINBOW_WORM_CHANCE - 0.01, Tuning.RAINBOW_WORM_CHANCE]:
		FoodSpot.rainbow_dice = func() -> float: return chance
		var is_rainbow := chance < Tuning.RAINBOW_WORM_CHANCE
		_start(GameFixture.new_game())
		for spot in _game.level.food.spots:
			assert_bool(spot.is_rainbow).is_equal(is_rainbow)
		_game.chick.position = FoodFixture.worm(_game)
		_dig(0.0)
		assert_bool(_seen.has(&"rainbow_worm_found")).is_equal(is_rainbow)
		assert_bool(_seen.has(&"worm_found")).is_equal(not is_rainbow)
		assert_bool(_game.chick.energy.is_rainbow).is_equal(is_rainbow)
		assert_bool(_game.has_eaten).is_true()
	# Nová žížalka si hází znovu.
	FoodSpot.rainbow_dice = func() -> float: return 0.0
	FoodFixture.eat_everything(_game)
	_game.level.food.grow()
	assert_bool(_game.level.food.spots[0].is_rainbow).is_true()


## Vrátí se jen ráno a jen se šancí, uložená hra z 0.2.0 o tom nic vědět nemusí. Kde důlek zaroste
## hned první ráno, nemá se kam vrátit.
func test_eaten_worm_returns_under_the_rock_in_the_morning() -> void:
	if Tuning.HOLE_GONE_AFTER_DAYS == 1:
		return
	_load_old()
	assert_bool(_game.level.rocks.is_worm_out(0)).is_false()
	WormRocks.returns_dice = func() -> float: return Tuning.RAINBOW_RETURNS_CHANCE
	_sleep()
	assert_bool(_game.level.rocks.is_worm_out(0)).is_false()
	_load_old()
	WormRocks.returns_dice = func() -> float: return Tuning.RAINBOW_RETURNS_CHANCE - 0.01
	_sleep()
	assert_bool(_game.level.rocks.is_rolled(0)).is_true()
	assert_bool(_game.level.rocks.is_worm_out(0)).is_true()
	# Uložila se vrácená a dá se znovu sníst.
	_start(GameFixture.load_game())
	assert_bool(_game.level.rocks.is_worm_out(0)).is_true()
	_game.chick.position = _game.level.rocks.rocks[0].worm
	_dig(0.0)
	assert_array(_seen).contains([&"rainbow_worm_found"])
	assert_array(_game.chick.deeds).contains([EATEN])


## Načtením ani přechodem na jinou mapu se nehází, jinak by stačilo hru pořád zapínat.
func test_eaten_worm_does_not_return_by_loading() -> void:
	WormRocks.returns_dice = func() -> float: return 0.0
	_load_old()
	_game.visit(&"web_meadow")
	_game._save()
	_start(GameFixture.load_game())
	assert_array(_game.chick.deeds).contains([EATEN])


## Nový den začne i tomu, kdo nespal, a žížalky se vrací i v levelech, které hra nemá otevřené.
func test_eaten_worm_returns_everywhere_but_not_where_none_was() -> void:
	WormRocks.returns_dice = func() -> float: return 0.0
	_game.chick.deeds.append_array([&"rock_web_meadow_3_eaten", &"rock_web_meadow_4_empty"])
	_game.clock.time = 1.0 - 0.5 / _game.clock.day_seconds
	GameFixture.run(_game, 1.5)
	assert_int(_game.clock.day).is_equal(2)
	assert_bool(_game.is_sleeping()).is_false()
	assert_array(_game.chick.deeds).not_contains([&"rock_web_meadow_3_eaten"])
	var empty := StringName(WormRocks.EMPTY % "web_meadow_4")
	var is_gone := Tuning.HOLE_GONE_AFTER_DAYS == 1
	assert_bool(_game.chick.deeds.has(empty)).is_equal(not is_gone)


## Brouček uteče, tráva i kmen počkají. Kdo u nich doběhne broučka, kteréhokoli druhu, chytí ho.
func test_beetle_of_any_kind_goes_before_the_grass_and_the_log() -> void:
	for kind in Beetle.KINDS:
		for place: Vector2 in [FoodFixture.grass(_game), _game.map.food_logs[0] + Vector2(0, 0.95)]:
			var message := "%s %s" % [kind, place]
			_start(GameFixture.new_game())
			_game.chick.position = place
			_game.chick.energy.value = 0.1
			_game.tick(GameFixture.TICK)
			var digs: Array[StringName] = [&"dig", ChickActions.GRASS]
			assert_array(digs).override_failure_message(message).contains([_game.nearby])
			var beetle := Beetle.new(_game.chick)
			beetle.enter(_game.level)
			beetle.kind = kind
			beetle.character = Character.new(GameFixture.chick(), place + Vector2(0, 1.0))
			_game.beetles.append(beetle)
			_game.tick(GameFixture.TICK)
			var offered := String(_game.context())
			assert_str(offered).override_failure_message(message).is_equal(String(Beetle.OFFER))
			_game.act()
			_game.tick(GameFixture.TICK)
			assert_bool(_seen.has(Beetle.EATEN)).override_failure_message(message).is_true()
			var gained := _game.chick.energy.value - 0.1
			assert_float(gained).override_failure_message(message).is_equal_approx(
				Tuning.BEETLE_ENERGY[kind], 0.01
			)
