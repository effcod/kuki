extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/062-worm-tufts.md.

const TICK := GameFixture.TICK
const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
## Kde se na mapě spí nebo kudy se na ni přijde. Poblíž mají být aspoň dva trsy.
const NEAR_HOME := 9.0
## Kdo ubližuje a jak daleko od něj musí trs být.
const DANGERS: Dictionary[StringName, float] = {&"wolf": 4.0, &"bear": 7.5}

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.clock.day_seconds = 1000000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func after() -> void:
	GameFixture.forget_save()


func _dig() -> void:
	_seen.clear()
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 1.5)


## Náhoda je v každém hrábnutí jiná a dá se nastavit.
func _set_luck(chance: float) -> void:
	_game.level.food.luck = func() -> float: return chance


func test_every_map_has_enough_tufts_in_safe_places() -> void:
	for map in MAPS:
		_game.visit(map)
		var tufts := _game.map.tufts
		assert_int(tufts.size()).is_between(Tuning.TUFTS_MIN, Tuning.TUFTS_MAX)
		assert_int(_game.level.food.spots.size()).is_equal(
			tufts.size() + _game.map.food_logs.size()
		)
		var cells := GameFixture.reachable(_game, _game.map.door, _game.level.obstacles())
		var near := 0
		for tuft in tufts:
			var message := "%s %s" % [map, tuft]
			near += 1 if tuft.distance_to(_game.map.door) < NEAR_HOME else 0
			var cell := Vector2i((tuft / GameFixture.CELL).round())
			assert_bool(cells.has(cell)).override_failure_message(message).is_true()
			(
				assert_float(_game.map.water_distance(tuft))
				. override_failure_message(message)
				. is_greater(1.2)
			)
			for who in DANGERS:
				if _game.map.places.has(who):
					var gap := tuft.distance_to(_game.map.places[who])
					assert_float(gap).override_failure_message(message).is_greater(DANGERS[who])
		assert_int(near).override_failure_message(map).is_greater_equal(2)


func test_first_dig_never_finds_the_third_always() -> void:
	_game.chick.position = _game.map.tufts[0]
	_set_luck(0.0)
	_dig()
	assert_array(_seen).contains([&"tuft_raked"]).not_contains([&"worm_found", &"nothing_found"])
	_set_luck(0.51)
	_dig()
	assert_array(_seen).contains([&"tuft_raked"]).not_contains([&"worm_found"])
	_set_luck(1.0)
	_dig()
	assert_array(_seen).contains([&"worm_found"])
	# Druhé hrábnutí najde žížalku s poloviční šancí.
	_game.chick.position = _game.map.tufts[1]
	_set_luck(0.5)
	_dig()
	_dig()
	assert_array(_seen).contains([&"worm_found"])


## Vyjedený trs nic nenabízí, po minutě a půl je v něm žížalka zase, ve dne i v noci.
func test_eaten_tuft_grows_back() -> void:
	for time: float in [0.3, DayClock.NIGHT - 0.05]:
		_game.clock.time = time
		_game.chick.energy.value = 1.0
		_game.chick.position = FoodFixture.tuft(_game)
		_dig()
		assert_array(_seen).contains([&"worm_found"])
		assert_str(String(_game.context())).is_empty()
		GameFixture.run(_game, Tuning.FOOD_REGROWS_AFTER - 5.0)
		assert_str(String(_game.context())).is_empty()
		GameFixture.run(_game, 5.0)
		assert_str(String(_game.context())).is_equal("dig")
		assert_int(_game.level.food.spots[0].digs).is_equal(0)


## Dorůstá i na mapě, ze které kuřátko mezitím odešlo.
func test_tuft_grows_back_while_the_chick_is_elsewhere() -> void:
	var spot := _game.level.food.spots[0]
	_game.chick.position = FoodFixture.tuft(_game)
	_dig()
	assert_bool(spot.is_eaten).is_true()
	_game.visit(&"web_meadow")
	GameFixture.run(_game, Tuning.FOOD_REGROWS_AFTER)
	assert_bool(spot.is_eaten).is_false()


func test_tufts_wiggle_but_not_when_eaten() -> void:
	_game.chick.position = Vector2(-4, 1.2)
	GameFixture.run(_game, FoodSpot.WIGGLE_EVERY + TICK)
	assert_int(_seen.count(&"tuft_wiggled")).is_equal(_game.level.food.spots.size())
	FoodFixture.eat_everything(_game)
	_seen.clear()
	GameFixture.run(_game, FoodSpot.WIGGLE_EVERY + TICK)
	assert_array(_seen).not_contains([&"tuft_wiggled"])


## Starší uložená hra si pamatovala jen skutky, trsy v ní jsou jako v nové.
func test_tufts_are_there_after_loading() -> void:
	_game.chick.position = FoodFixture.tuft(_game)
	_dig()
	_game._save()
	var loaded := GameFixture.load_game()
	assert_int(loaded.level.food.spots.size()).is_equal(_game.level.food.spots.size())
	assert_object(NextStep.food(loaded.level, loaded.chick)).is_not_null()
