extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/004-second-tuning.md.

const TICK := GameFixture.TICK
const MEADOW := Vector2(-4, 1.2)
const POND := Vector2(8, 5)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.chick.position = MEADOW
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func after() -> void:
	GameFixture.forget_save()


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_game.tick(TICK, wanted)


func _dig_at(place: Vector2) -> void:
	_game.chick.position = place
	_game.chick.facing = Vector2.DOWN
	_game.act()
	_run(Game.DIG_SECONDS + 2.0)


func _sleep(at_home: bool) -> void:
	_game.chick.position = GameFixture.nest(_game) if at_home else MEADOW
	_game.clock.time = DayClock.NIGHT - 0.0001
	_run(Game.SLEEP_SECONDS + 0.3)
	assert_bool(_game.is_sleeping()).is_false()


func _push_stone() -> void:
	_game.chick.position = _game.meadow.stone.position + Vector2(0, 1.1)
	assert_str(String(_game.context())).is_equal("push")
	_game.act()
	_run(MeadowLevel.PUSH_SECONDS + 1.0)


func test_worm_adds_a_third_and_soil_has_one_or_two_a_day() -> void:
	var counts: Dictionary[int, bool] = {}
	for _day in 12:
		for soil in _game.map.soils.size():
			counts[_game.worms[soil]] = true
		_sleep(true)
	assert_array(counts.keys()).contains_exactly_in_any_order([1, 2])
	_game.worms[0] = 2
	for expected: float in [0.33 - 0.02, 0.33 - 0.02, -0.02]:
		_game.chick.energy.value = 0.4
		_dig_at(_game.map.soil_center(0))
		assert_float(_game.chick.energy.value).is_equal_approx(0.4 + expected, 0.001)


func test_day_without_food_ends_with_thirty_percent() -> void:
	for at_home: bool in [true, false]:
		_game = GameFixture.new_game()
		_sleep(at_home)
		assert_float(_game.chick.energy.value).is_equal_approx(0.3, 0.001)


func test_every_next_night_outside_is_worse_until_chick_sleeps_at_home() -> void:
	for expected: float in [0.5, 0.3, 0.3]:
		_game.has_eaten = true
		_sleep(false)
		assert_float(_game.chick.energy.value).is_equal_approx(expected, 0.001)
	_game.has_eaten = true
	_sleep(true)
	assert_float(_game.chick.energy.value).is_equal(1.0)
	_game.has_eaten = true
	_sleep(false)
	assert_float(_game.chick.energy.value).is_equal_approx(0.5, 0.001)


func test_hungry_morning_stays_hungry_after_loading() -> void:
	_sleep(true)
	assert_float(GameFixture.load_game().chick.energy.value).is_equal_approx(0.3, 0.001)


func test_chick_walks_home_and_out_by_itself() -> void:
	_game.chick.position = _game.map.door
	_run(0.2, Vector2.UP)
	_run(6.0)
	assert_float(_game.chick.position.distance_to(_game.map.home_route[-1])).is_less(0.2)
	assert_str(String(_game.context())).is_equal("sleep")
	_run(0.2, Vector2.DOWN)
	_run(6.0)
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()
	assert_float(_game.chick.position.distance_to(_game.map.door)).is_less(0.2)


func test_chick_stops_in_front_of_the_nest_even_when_player_keeps_going() -> void:
	var stop := _game.map.home_route[-1]
	for way: Vector2 in [Vector2.UP, Vector2(-1, -1).normalized()]:
		_game.chick.position = _game.map.door
		_run(8.0, way)
		assert_float(_game.chick.position.distance_to(stop)).is_less(0.2)
		assert_bool(_game.chick.walking).is_false()
		_run(0.1)
	# Kdo směr pustí a zmáčkne znovu, dojde až do hnízda.
	_run(1.0, stop.direction_to(GameFixture.nest(_game)))
	assert_float(_game.chick.position.distance_to(GameFixture.nest(_game))).is_less(0.6)


func test_player_can_change_mind_on_the_ramp() -> void:
	_game.chick.position = _game.map.door
	_run(0.8, Vector2.UP)
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_true()
	_run(0.2, Vector2.DOWN)
	_run(4.0)
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()


func test_passing_by_the_house_does_not_pull_chick_inside() -> void:
	_game.chick.position = _game.map.door
	_run(1.5, Vector2.RIGHT)
	assert_float(_game.chick.position.x).is_greater(_game.map.door.x + 2.0)
	_run(1.5, Vector2.LEFT)
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()


func test_walking_stops_at_the_shore_but_flight_can_end_in_water() -> void:
	_game.chick.position = POND + Vector2(-0.5, -4.5)
	_run(3.0, Vector2.DOWN)
	assert_bool(_game.is_in_water()).is_false()
	_game.chick.position = POND + Vector2(-0.5, -6.0)
	_run(Leap.RUN_UP_LONG + 0.1, Vector2.DOWN)
	_game.jump()
	_run(1.6, Vector2.DOWN)
	assert_array(_seen).contains([&"splashed"])
	assert_bool(_game.is_in_water()).is_true()


func test_water_is_ankle_deep_by_the_shore_and_half_deep_inside() -> void:
	var pond := _game.map.obstacles[2]
	var edge := pond.position + Vector2(0, pond.radius)
	assert_float(_game.map.water_depth(edge + Vector2(0, 0.1))).is_equal(0.0)
	assert_float(_game.map.water_depth(edge - Vector2(0, 0.1))).is_between(0.1, 0.25)
	assert_float(_game.map.water_depth(pond.position)).is_equal(MapData.DEEP)


func test_chick_wades_out_of_water_on_every_side() -> void:
	var walkable := Walkable.new(_game.map)
	for i in 12:
		_game.clock.time = 0.0
		_game.chick.energy.value = 1.0
		_game.chick.position = POND
		_run(6.0, Vector2.from_angle(TAU * i / 12.0))
		assert_bool(_game.is_in_water()).is_false()
		assert_bool(walkable.is_free(_game.chick.position, _game.chick.data.radius)).is_true()


func test_wading_is_slow() -> void:
	var walked: Array[float] = []
	for start: Vector2 in [MEADOW, POND]:
		_game.chick.energy.value = 1.0
		_game.chick.position = start
		_run(0.5, Vector2.RIGHT)
		walked.append(_game.chick.position.distance_to(start))
	assert_bool(_game.is_in_water()).is_true()
	assert_float(walked[1] / walked[0]).is_between(0.3, 0.7)


func test_chick_never_sleeps_in_water() -> void:
	_game.chick.position = POND
	_game.chick.energy.value = 0.0
	_run(0.2)
	assert_bool(_game.is_sleeping()).is_true()
	assert_bool(_game.is_in_water()).is_false()


func test_stone_moves_at_the_eighth_try_and_hides_a_stick() -> void:
	var place := _game.meadow.stone.position
	for _try in 7:
		_push_stone()
	assert_array(_seen).not_contains([&"stone_rolled"])
	assert_vector(_game.meadow.stone.position).is_equal(place)
	_push_stone()
	assert_array(_seen).contains([&"stone_rolled"])
	assert_float(_game.meadow.stone.position.distance_to(place)).is_greater(0.8)
	assert_str(String(_game.context())).is_not_equal("push")
	_sleep(true)
	var loaded := GameFixture.load_game()
	assert_bool(loaded.meadow.stone_quest.solved).is_true()
	assert_vector(loaded.meadow.stone.position).is_not_equal(place)


func test_nobody_walks_through_the_stone() -> void:
	_game.chick.position = _game.meadow.stone.position + Vector2(0, 2)
	_run(1.5, Vector2.UP)
	var gap := _game.chick.position.distance_to(_game.meadow.stone.position)
	assert_float(gap).is_greater_equal(_game.meadow.stone.radius + 0.39)


func test_squirrel_with_full_bowl_never_shows_water() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED - 1
	_game.chick.position = _game.map.bowl + Vector2(-0.2, 0.9)
	_game.chick.carrying = &"water"
	_game.act()
	_run(MeadowLevel.POUR_SECONDS + 0.1)
	for _i in 600:
		_game.tick(TICK)
		var icon := _game.meadow.squirrel.icon()
		assert_bool(icon in [&"thirsty", &"drink", &"water", &"pour"]).is_false()
	assert_array(_seen).contains([&"squirrel_drinks"])
