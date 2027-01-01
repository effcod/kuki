extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/002-first-impressions.md.

const TICK := GameFixture.TICK

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func after() -> void:
	GameFixture.forget_save()


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in int(seconds / TICK):
		_game.tick(TICK, wanted)


## Skočí a vrátí nejvyšší výšku a dobu ve vzduchu.
func _leap(wanted: Vector2) -> Vector2:
	_game.jump()
	var top := 0.0
	var seconds := 0.0
	while _game.chick.leap.is_airborne() and seconds < 5.0:
		_game.tick(TICK, wanted)
		seconds += TICK
		top = maxf(top, _game.chick.leap.height)
	return Vector2(top, seconds)


func _shore() -> Vector2:
	var pond := _game.map.obstacles[4]
	return pond.position + Vector2(-pond.radius - 0.5, 0)


func _by_the_bowl() -> Vector2:
	return _game.map.bowl + Vector2(-0.2, 0.9)


func test_chick_walks_into_the_house_only_by_the_ramp() -> void:
	assert_bool(_game.map.is_in_home(_game.chick.position)).is_false()
	assert_bool(GameFixture.walk_to(_game, GameFixture.nest(_game))).is_true()
	assert_bool(_game.map.is_in_home(_game.chick.position)).is_true()
	assert_bool(GameFixture.walk_to(_game, _game.map.door)).is_true()
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()


func test_house_walls_hold_from_outside_and_inside() -> void:
	for start: Vector2 in [Vector2(-13, -2.4), Vector2(-11.5, -1.8), Vector2(-10, -1.4)]:
		_game.chick.position = start
		_run(1.5, Vector2.UP)
		assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()
	for i in 16:
		_game.chick.position = GameFixture.nest(_game)
		_run(0.5, Vector2.from_angle(TAU * i / 16.0))
		assert_bool(_game.map.is_on_home(_game.chick.position)).is_true()


func test_sleep_button_is_offered_inside_and_starts_next_day() -> void:
	GameFixture.stand_by_nest(_game)
	assert_str(String(_game.context())).is_equal("sleep")
	_game.act()
	_run(Game.SLEEP_SECONDS + 0.2)
	assert_int(_game.clock.day).is_equal(2)
	assert_bool(_game.is_sleeping()).is_false()


func _wake_up_at_home() -> void:
	GameFixture.stand_by_nest(_game)
	_game.act()
	_run(Game.SLEEP_SECONDS + 0.2)
	assert_int(_game.clock.day).is_equal(2)
	assert_bool(_game.is_sleeping()).is_false()


func test_sleep_is_offered_again_only_after_the_chick_goes_out() -> void:
	_wake_up_at_home()
	for _press in 3:
		assert_str(String(_game.context())).is_empty()
		_game.act()
		_run(Game.SLEEP_SECONDS + 0.2)
	assert_int(_game.clock.day).is_equal(2)
	# Na rampě ještě není venku.
	var ramp := _game.map.home_ramp[0]
	_game.chick.position = Vector2(ramp.x, ramp.y)
	_run(0.1)
	GameFixture.stand_by_nest(_game)
	_run(0.1)
	assert_str(String(_game.context())).is_empty()
	# Po hladovém ránu by mu cestou došly síly.
	_game.chick.energy.value = Energy.FULL
	assert_bool(GameFixture.walk_to(_game, _game.map.door)).is_true()
	assert_bool(GameFixture.walk_to(_game, GameFixture.nest(_game))).is_true()
	assert_str(String(_game.context())).is_empty()
	_run(Night.STANDS + 0.1)
	assert_str(String(_game.context())).is_equal("sleep")
	_game.act()
	assert_bool(_game.is_sleeping()).is_true()


## Přecházení přes práh nabídku nezmění: na prahu ani za dveřmi není (H435), u hnízda ji má
## pokaždé, kdo už venku byl, a nikdy, kdo ještě nevyšel.
func test_offer_of_sleep_does_not_flicker_on_the_threshold() -> void:
	_wake_up_at_home()
	var ramp := _game.map.home_ramp[-1]
	var room := _game.map.home_floor[0]
	for has_been_out: bool in [false, true]:
		if has_been_out:
			GameFixture.go_out(_game)
		for _i in 3:
			for place: Vector3 in [ramp, room]:
				_game.chick.position = Vector2(place.x, place.y)
				_game.tick(TICK)
				assert_bool(_game._night.is_offered(_game.level)).is_false()
			GameFixture.stand_by_nest(_game)
			_game.tick(TICK)
			assert_bool(_game._night.is_offered(_game.level)).is_equal(has_been_out)


func test_loaded_game_starts_outside_so_the_chick_can_come_in_and_sleep() -> void:
	_wake_up_at_home()
	_game = GameFixture.load_game()
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()
	GameFixture.stand_by_nest(_game)
	assert_bool(_game._night.is_offered(_game.level)).is_true()


func test_chick_that_never_went_out_still_falls_asleep_at_home() -> void:
	for is_night: bool in [true, false]:
		_game = GameFixture.new_game()
		_wake_up_at_home()
		_game.has_eaten = true
		if is_night:
			_game.clock.time = DayClock.NIGHT - 0.0001
		else:
			_game.chick.energy.value = 0.0
		_run(0.2)
		assert_bool(_game.is_sleeping()).is_true()
		_run(Game.SLEEP_SECONDS + 0.2)
		assert_int(_game.clock.day).is_equal(3)
		assert_float(_game.chick.energy.value).is_greater(0.99)
		assert_int(GameFixture.load_game().clock.day).is_equal(3)
		assert_bool(_game._night.is_offered(_game.level)).is_false()


func test_night_inside_counts_as_sleep_at_home() -> void:
	_game.chick.position = GameFixture.nest(_game)
	_game.clock.time = DayClock.NIGHT - 0.0001
	_game.has_eaten = true
	_run(Game.SLEEP_SECONDS + 0.5)
	assert_float(_game.chick.energy.value).is_greater(0.99)


func test_button_changes_with_the_place() -> void:
	_game.chick.position = Vector2(-4, 1.2)
	assert_str(String(_game.context())).is_empty()
	for i in _game.map.soils.size():
		_game.chick.position = _game.map.soil_center(i)
		assert_str(String(_game.context())).is_equal("dig")
	_game.chick.position = _shore()
	assert_str(String(_game.context())).is_equal("drink")
	_game.act()
	_run(MeadowLevel.DRINK_SECONDS + 0.1)
	assert_str(String(_game.context())).is_empty()
	_game.chick.position = _by_the_bowl()
	assert_str(String(_game.context())).is_equal("pour")


func test_three_beaks_of_water_make_squirrel_happy() -> void:
	assert_str(String(_game.meadow.squirrel.icon())).is_equal("thirsty")
	for trip in 3:
		assert_bool(_game.meadow.water.solved).is_false()
		assert_bool(GameFixture.walk_to(_game, _shore())).is_true()
		_game.act()
		_run(MeadowLevel.DRINK_SECONDS + 0.1)
		assert_str(String(_game.chick.carrying)).is_equal("water")
		assert_bool(GameFixture.walk_to(_game, _by_the_bowl())).is_true()
		_game.act()
		_run(MeadowLevel.POUR_SECONDS + 0.1)
		assert_str(String(_game.chick.carrying)).is_empty()
		assert_int(_game.meadow.water.cups).is_equal(trip + 1)
	assert_array(_seen).contains([&"thirst_gone"])
	assert_str(String(_game.meadow.squirrel.action())).is_equal("cheer")
	# Po radosti se veverka ještě napije, viz spec_003_test.gd.
	_run(9.0)
	assert_str(String(_game.meadow.squirrel.icon())).is_empty()


func test_acorns_wait_until_squirrel_is_not_thirsty() -> void:
	_run(AcornQuest.FIRST_DROP + 2.0)
	assert_array(_seen).not_contains([&"acorn_fell"])
	_game.meadow.water.cups = WaterQuest.NEEDED
	_run(AcornQuest.FIRST_DROP + 1.0)
	assert_array(_seen).contains([&"acorn_fell"])


func test_jump_is_small_and_gets_higher_with_practice() -> void:
	_game.chick.position = Vector2(-4, 1.2)
	var first := _leap(Vector2.ZERO)
	assert_float(first.x).is_between(0.2, 0.45)
	assert_vector(_game.chick.position).is_equal(Vector2(-4, 1.2))
	for _i in 40:
		_leap(Vector2.ZERO)
	assert_float(_leap(Vector2.ZERO).x).is_greater(first.x * 2.0)


func test_falling_acorn_does_not_shorten_or_turn_a_jump() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.meadow.quest._random.seed = 5
	var lengths: Array[float] = []
	# Skok bez oříšku, stejný skok s oříškem a s oříškem skok na místě.
	for acorn_after: float in [1000.0, 0.1, 0.1]:
		_game.chick.leap.jump_skill = 1.0
		_game.chick.energy.value = 1.0
		_game.chick.position = Vector2(2, 0.5)
		_game.chick.facing = Vector2.LEFT
		_seen.clear()
		_game.meadow.quest._until_carried = acorn_after
		_leap(Vector2.LEFT if lengths.size() < 2 else Vector2.ZERO)
		assert_int(_seen.count(&"acorn_fell")).is_equal(1 if acorn_after < 1.0 else 0)
		assert_vector(_game.chick.facing).is_equal(Vector2.LEFT)
		lengths.append(_game.chick.position.distance_to(Vector2(2, 0.5)))
	assert_str(String(_game.chick.icon())).is_equal("alert")
	assert_float(lengths[0]).is_between(2.6, 3.0)
	assert_float(lengths[1]).is_equal_approx(lengths[0], 0.01)
	assert_float(lengths[2]).is_equal(0.0)


func test_running_jump_becomes_a_flight_that_improves() -> void:
	_game.chick.position = Vector2(-6, 0.9)
	_run(0.3, Vector2.RIGHT)
	_leap(Vector2.RIGHT)
	assert_array(_seen).not_contains([&"took_off"])
	_game.chick.position = Vector2(-6, 0.9)
	_run(Leap.RUN_UP_LONG + 0.2, Vector2.RIGHT)
	var from := _game.chick.position
	var first := _leap(Vector2.RIGHT)
	var first_length := _game.chick.position.distance_to(from)
	assert_array(_seen).contains([&"took_off"])
	assert_float(first_length).is_greater(first.y * _game.chick.data.walk_speed * 1.4)
	_game.chick.leap.flight_skill = 1.0
	_game.chick.position = Vector2(-6, 0.9)
	_run(Leap.RUN_UP_SHORT + 0.1, Vector2.RIGHT)
	from = _game.chick.position
	_leap(Vector2.RIGHT)
	assert_float(_game.chick.position.distance_to(from)).is_greater(first_length * 2.0)


func test_flight_does_not_pass_through_obstacles() -> void:
	_game.chick.leap.flight_skill = 1.0
	var walkable := Walkable.new(_game.map)
	for i in 24:
		_game.clock.time = 0.0
		_game.chick.energy.value = 1.0
		_game.chick.position = Vector2(2, 1.5)
		_run(0.6, Vector2.from_angle(TAU * i / 24.0))
		_leap(Vector2.from_angle(TAU * i / 24.0))
		var place := _game.chick.position
		# Do vody se spadnout smí, viz spec_004_test.gd.
		assert_bool(walkable.is_free(place, _game.chick.data.radius, [], true)).is_true()


func test_own_tempo_speeds_up_only_that_character() -> void:
	var lengths: Array[float] = []
	for tempo: float in [1.0, 2.0]:
		_game.chick.position = Vector2(-4, 1.2)
		_game.chick.tempo = tempo
		_game.clock.time = 0.0
		_run(1.0, Vector2.RIGHT)
		lengths.append(_game.chick.position.x + 4.0)
		assert_float(_game.clock.time * _game.clock.day_seconds).is_equal_approx(1.0, 0.05)
	assert_float(lengths[1]).is_equal_approx(lengths[0] * 2.0, 0.05)


## Noc přijde uprostřed skoku. Kuřátko spí na zemi, ne ve vzduchu, a ve spánku už nedopadá.
func test_sleep_ends_a_jump() -> void:
	_game.clock.time = DayClock.NIGHT - 0.0005
	_game.jump()
	_game.tick(TICK)
	assert_bool(_game.is_sleeping()).is_false()
	assert_bool(_game.chick.leap.is_airborne()).is_true()
	_run(0.2)
	assert_bool(_game.is_sleeping()).is_true()
	assert_float(_game.chick.leap.height).is_equal(0.0)
	_run(Game.SLEEP_SECONDS)
	assert_bool(_game.is_sleeping()).is_false()
	assert_array(_seen).contains([&"jumped"]).not_contains([&"landed"])
