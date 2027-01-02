extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/003-first-level-tuning.md.

const TICK := GameFixture.TICK
const MEADOW := Vector2(-4, 1.2)

var _game: Game
var _seen: Array[WorldEvent] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.chick.position = MEADOW
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event))


func after() -> void:
	GameFixture.forget_save()


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / TICK):
		_game.tick(TICK, wanted)


func _count(kind: StringName) -> int:
	return _seen.filter(func(event: WorldEvent) -> bool: return event.kind == kind).size()


## Kolikrát se během daných sekund ikona žížalky objevila a jak dlouho byla vidět.
func _watch_worm_icon(seconds: float) -> Vector2:
	var times := 0
	var shown := 0.0
	var was_shown := false
	for _i in roundi(seconds / TICK):
		_game.tick(TICK)
		var is_shown := _game.chick.icon() == &"worm"
		if is_shown:
			shown += TICK
			times += 0 if was_shown else 1
		was_shown = is_shown
	return Vector2(times, shown)


## Naplní korýtko posledním zobáčkem vody.
func _fill_bowl() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED - 1
	_game.chick.position = _game.map.bowl + Vector2(-0.2, 0.9)
	_game.chick.carrying = &"water"
	_game.act()
	_run(MeadowLevel.POUR_SECONDS + 0.1)
	assert_bool(_game.meadow.water.solved).is_true()


func test_walking_costs_energy_but_standing_does_not() -> void:
	_run(2.0)
	assert_float(_game.chick.energy.value).is_equal(1.0)
	_run(2.0, Vector2.RIGHT)
	var short_walk := 1.0 - _game.chick.energy.value
	_run(4.0, Vector2.LEFT)
	assert_float(1.0 - _game.chick.energy.value).is_equal_approx(short_walk * 3.0, 0.0007)


func test_flight_costs_one_percent_and_jump_a_third_of_it() -> void:
	_game.jump()
	assert_bool(_game.chick.leap.flying).is_false()
	assert_float(_game.chick.energy.value).is_equal_approx(0.9967, 0.0001)
	_run(1.0)
	_game.chick.energy.value = 1.0
	_game.chick.leap.running = 2.0
	_game.jump()
	assert_bool(_game.chick.leap.flying).is_true()
	assert_float(_game.chick.energy.value).is_equal_approx(0.99, 0.0001)


func test_pushing_the_stone_is_harder_than_walking() -> void:
	_run(MeadowLevel.PUSH_SECONDS, Vector2.RIGHT)
	var walk := 1.0 - _game.chick.energy.value
	_game.chick.energy.value = 1.0
	_game.chick.position = _game.meadow.stone.position + Vector2(0, 1.1)
	assert_str(String(_game.context())).is_equal("push")
	_game.act()
	_run(MeadowLevel.PUSH_SECONDS + 0.1)
	assert_float(1.0 - _game.chick.energy.value).is_greater(walk)


func test_below_a_quarter_worm_shows_once_for_five_seconds() -> void:
	_game.chick.energy.value = 0.24
	var icon := _watch_worm_icon(12.0)
	assert_float(icon.x).is_equal(1.0)
	assert_float(icon.y).is_equal_approx(5.0, 0.1)
	assert_int(_count(&"hungry")).is_equal(0)


func test_below_ten_percent_worm_blinks_every_second() -> void:
	_game.chick.energy.value = 0.09
	var icon := _watch_worm_icon(12.0)
	assert_float(icon.x).is_equal(5.0)
	assert_float(icon.y).is_equal_approx(2.5, 0.2)


func test_without_energy_worm_stays_and_chick_peeps_until_it_eats() -> void:
	_game.chick.energy.value = 0.0
	var icon := _watch_worm_icon(12.0)
	assert_float(icon.x).is_equal(1.0)
	assert_float(icon.y).is_equal_approx(12.0, 0.1)
	assert_int(_count(&"hungry")).is_equal(2)
	_run(2.0)
	_game.chick.position = FoodFixture.worm(_game)
	_game.act()
	_run(Game.DIG_SECONDS + 2.0)
	_seen.clear()
	assert_float(_watch_worm_icon(6.0).x).is_equal(0.0)
	assert_int(_count(&"hungry")).is_equal(0)


## Ve dne neusne nikdy. Chodí na polovinu, skákat a létat smí dál a let je stejně dlouhý.
func test_without_energy_chick_walks_half_as_fast_but_flies_the_same() -> void:
	var walked: Array[float] = []
	var flown: Array[float] = []
	for energy: float in [1.0, 0.02, 0.0]:
		_game = GameFixture.new_game()
		_game.chick.position = Vector2(-4, 1.2)
		_game.chick.energy.value = energy
		var start := _game.chick.position
		_run(1.0, Vector2.RIGHT)
		walked.append(_game.chick.position.distance_to(start))
		_game.chick.leap.running = 2.0
		start = _game.chick.position
		_game.jump()
		assert_bool(_game.chick.leap.flying).is_true()
		while _game.chick.leap.is_airborne():
			_game.tick(GameFixture.TICK, Vector2.LEFT)
		flown.append(_game.chick.position.distance_to(start))
		_game.jump()
		assert_bool(_game.chick.leap.is_airborne()).is_true()
		_run(60.0)
		assert_bool(_game.is_sleeping()).is_false()
	assert_float(walked[1]).is_equal_approx(walked[0], 0.001)
	assert_float(walked[2]).is_equal_approx(walked[0] / 2.0, 0.001)
	assert_float(flown[1]).is_equal_approx(flown[0], 0.001)
	assert_float(flown[2]).is_equal_approx(flown[0], 0.001)


func test_chick_without_energy_still_digs_and_eats() -> void:
	_game.chick.position = FoodFixture.worm(_game)
	_game.chick.energy.value = 0.0
	_game.act()
	_run(Game.DIG_SECONDS + 0.5)
	assert_bool(_game.is_sleeping()).is_false()
	assert_float(_game.chick.energy.value).is_equal_approx(0.66, 0.001)


func test_squirrel_drinks_from_the_full_bowl_and_returns() -> void:
	var home := _game.meadow.squirrel.position
	_fill_bowl()
	_run(5.0)
	assert_int(_count(&"squirrel_drinks")).is_equal(1)
	assert_str(String(_game.meadow.squirrel.action())).is_equal("drink")
	assert_float(_game.meadow.errands.trip.down()).is_equal(1.0)
	assert_float(_game.meadow.squirrel.position.distance_to(_game.map.bowl)).is_less(1.0)
	assert_int(_count(&"acorn_fell")).is_equal(0)
	_run(SquirrelErrands.DRINK_SECONDS + SquirrelTrip.JUMP_SECONDS)
	assert_bool(_game.meadow.errands.trip.is_away()).is_false()
	assert_vector(_game.meadow.squirrel.position).is_equal(home)
	assert_int(_game.meadow.water.cups).is_equal(WaterQuest.NEEDED)
	_run(20.0)
	assert_int(_count(&"squirrel_drinks")).is_equal(1)
	assert_int(_count(&"acorn_fell")).is_greater(0)


func test_squirrel_drinks_again_every_day_and_water_stays() -> void:
	_fill_bowl()
	_run(12.0)
	for day: int in [2, 3]:
		_seen.clear()
		GameFixture.stand_by_nest(_game)
		_game.act()
		_run(Game.SLEEP_SECONDS + 1.0)
		assert_int(_game.clock.day).is_equal(day)
		assert_int(_count(&"squirrel_drinks")).is_equal(0)
		_game.chick.position = Vector2(2, 0)
		_run(8.0)
		assert_int(_count(&"squirrel_drinks")).is_equal(1)
		assert_int(_game.meadow.water.cups).is_equal(WaterQuest.NEEDED)


func test_squirrel_drinks_around_noon_even_when_nobody_is_near() -> void:
	_game.meadow.water.cups = 3
	_game.meadow.errands.start_day()
	while _count(&"squirrel_drinks") == 0 and not _game.clock.is_dusk():
		_game.tick(TICK)
	assert_int(_count(&"squirrel_drinks")).is_equal(1)
	assert_float(_game.clock.time).is_between(0.3, 0.5)


func test_squirrel_on_the_ground_keeps_away_from_chick_and_blocks_it() -> void:
	for side: int in 2:
		_game = GameFixture.new_game()
		_game.meadow.water.cups = WaterQuest.NEEDED
		_game.meadow.errands.is_thirsty = true
		_game.chick.position = _game.map.bowl + Vector2(side * 2.0 - 1.0, 0)
		_run(SquirrelTrip.JUMP_SECONDS + 0.2)
		var spot := SquirrelErrands.BOWL_SIDES[1 - side] * SquirrelTrip.BESIDE
		assert_vector(_game.meadow.squirrel.position).is_equal_approx(
			_game.map.bowl + spot, Vector2.ONE * 0.01
		)
		_game.chick.position = _game.meadow.squirrel.position + Vector2(0, -1.2)
		_run(1.5, Vector2.DOWN)
		assert_float(_game.chick.position.distance_to(_game.meadow.squirrel.position)).is_greater(
			0.69
		)


func test_acorns_fall_all_around_and_never_into_something() -> void:
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.clock.day_seconds = 100000.0
	# Pevná náhoda: zhruba jednou za čas dva oříšky spadnou blíž a test by padal bez příčiny.
	_game.meadow.quest._random.seed = 5
	_run(AcornQuest.FIRST_DROP + AcornQuest.DROP_EVERY * 19.0)
	var falls: Array[Vector2] = []
	for event in _seen:
		if event.kind == &"acorn_fell":
			falls.append(event.target)
	assert_int(falls.size()).is_greater_equal(19)
	for i in falls.size():
		assert_float(_game.map.water_distance(falls[i])).is_greater(0.0)
		assert_float(falls[i].distance_to(_game.map.bowl)).is_greater(0.42)
		assert_float(falls[i].distance_to(_game.map.tree)).is_less(AcornQuest.FARTHEST_FALL + 0.01)
		for j in range(maxi(0, i - 4), i):
			assert_float(falls[i].distance_to(falls[j])).is_greater(0.5)
