extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/001-proof-of-concept.md.

const TICK := GameFixture.TICK

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_game = GameFixture.new_game()
	# Žízeň veverky má vlastní testy, tady už je za námi.
	_game.meadow.water.cups = WaterQuest.NEEDED
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func after() -> void:
	GameFixture.forget_save()


func _run(seconds: float, wanted: Vector2 = Vector2.ZERO) -> void:
	for _i in int(seconds / TICK):
		_game.tick(TICK, wanted)


## Čeká, než se něco stane, nejdéle daný počet sekund.
func _wait_for(kind: StringName, seconds: float = 15.0) -> void:
	for _i in int(seconds / TICK):
		if _seen.has(kind):
			return
		_game.tick(TICK)
	assert_array(_seen).contains([kind])


func _dig_at(place: Vector2) -> void:
	_game.chick.position = place
	_game.chick.facing = Vector2.DOWN
	_game.act()
	_run(Game.DIG_SECONDS + 0.05)


func test_walks_and_faces_wanted_direction() -> void:
	for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2(0.6, 0.8)]:
		_game.chick.position = Vector2(-1, 1)
		_run(0.5, direction)
		assert_vector(_game.chick.facing).is_equal_approx(direction, Vector2(0.01, 0.01))
		var moved := Vector2(-1, 1).direction_to(_game.chick.position)
		assert_vector(moved).is_equal_approx(direction, Vector2(0.01, 0.01))
		assert_str(String(_game.chick.action())).is_equal("walk")


## H103: za stejný čas ujde za šera jen 0,8 vzdálenosti ze dne.
func test_walks_as_fast_at_dusk_and_at_night_as_by_day() -> void:
	var walked: Array[float] = []
	for time: float in [0.0, DayClock.DUSK, DayClock.NIGHT]:
		_game.clock.time = time
		_game.chick.energy.value = 1.0
		_game.chick.position = Vector2(-1, 1)
		_run(0.5, Vector2.RIGHT)
		walked.append(_game.chick.position.distance_to(Vector2(-1, 1)))
	assert_float(walked[0]).is_greater(0.5)
	assert_float(walked[1]).is_equal_approx(walked[0], 0.001)
	assert_float(walked[2]).is_equal_approx(walked[0], 0.001)


func test_stops_at_or_slides_along_every_obstacle() -> void:
	for obstacle in _game.map.obstacles:
		# Do domečku se smí po rampě, viz spec_002_test.gd.
		if obstacle.kind == &"house":
			continue
		for i in 12:
			var side := Vector2.from_angle(TAU * i / 12.0 + 0.1)
			var start := obstacle.position + side * (obstacle.radius + 0.7)
			var walkable := Walkable.new(_game.map)
			if not walkable.is_free(start, 0.4):
				continue
			_game.clock.time = 0.0
			_game.chick.energy.value = 1.0
			_game.chick.position = start
			_run(2.0, -side)
			var distance := _game.chick.position.distance_to(obstacle.position)
			assert_float(distance).is_greater_equal(obstacle.radius + 0.39)


func test_hedge_stops_chick_at_the_edge() -> void:
	_game.chick.position = Vector2(-10, 5)
	_run(8.0, Vector2(-1, 0.4).normalized())
	assert_float((_game.chick.position / _game.map.half_size).length()).is_less(1.0)


func test_chick_in_earshot_points_at_fallen_acorn() -> void:
	_game.chick.position = Vector2(4, 1)
	_wait_for(&"acorn_fell")
	assert_str(String(_game.chick.action())).is_equal("point")
	assert_str(String(_game.chick.icon())).is_equal("alert")
	var acorn := _game.chick.brain.current.target
	var direction := _game.chick.position.direction_to(acorn)
	assert_vector(_game.chick.facing).is_equal_approx(direction, Vector2(0.01, 0.01))


func test_chick_out_of_earshot_does_nothing() -> void:
	_game.chick.position = Vector2(-9, 1)
	var facing := _game.chick.facing
	_wait_for(&"acorn_fell")
	assert_str(String(_game.chick.action())).is_equal("idle")
	assert_str(String(_game.chick.icon())).is_empty()
	assert_vector(_game.chick.facing).is_equal(facing)


func test_worm_in_the_grass_gives_energy_once() -> void:
	_game.chick.energy.value = 0.4
	_dig_at(FoodFixture.worm(_game))
	assert_array(_seen).contains([&"worm_found"])
	assert_str(String(_game.chick.action())).is_equal("eat")
	assert_float(_game.chick.energy.value).is_greater(0.5)
	_run(2.0)
	_seen.clear()
	# Žížalka je venku, a než místo zaroste, hrabat se tu nedá.
	_game.act()
	_run(1.0)
	assert_array(_seen).is_empty()


func test_nobody_digs_on_the_path() -> void:
	_game.chick.energy.value = 0.8
	_dig_at(Vector2(4, -0.1))
	assert_str(String(_game.map.ground_at(_game.chick.position))).is_equal("path")
	assert_array(_seen).is_empty()
	assert_str(String(_game.chick.action())).is_equal("idle")
	assert_float(_game.chick.energy.value).is_equal_approx(0.8, 0.01)


func test_sleep_at_home_restores_energy_and_saves() -> void:
	_game.meadow.quest.solved = true
	_game.chick.energy.value = 0.2
	_game.has_eaten = true
	_game.clock.time = 0.75
	GameFixture.stand_by_nest(_game)
	assert_bool(_game._night.is_offered(_game.level)).is_true()
	_game.act()
	_run(Game.SLEEP_SECONDS + 0.2)
	assert_int(_game.clock.day).is_equal(2)
	assert_bool(_game.clock.is_dusk()).is_false()
	assert_float(_game.chick.energy.value).is_greater(0.99)
	var loaded := GameFixture.load_game()
	assert_int(loaded.clock.day).is_equal(2)
	assert_bool(loaded.meadow.quest.solved).is_true()


func test_night_outside_gives_half_energy_and_does_not_save() -> void:
	_game.chick.position = Vector2(0, 2)
	_game.has_eaten = true
	GameFixture.fall_asleep(_game)
	assert_bool(_game.is_sleeping()).is_true()
	var place := _game.chick.position
	_run(Game.SLEEP_SECONDS)
	assert_bool(_game.is_sleeping()).is_false()
	assert_vector(_game.chick.position).is_equal(place)
	assert_float(_game.chick.energy.value).is_equal_approx(0.5, 0.01)
	assert_int(_game.clock.day).is_equal(2)
	assert_bool(FileAccess.file_exists(GameFixture.save_path())).is_false()


func test_cannot_sleep_outside_by_choice() -> void:
	_game.clock.time = 0.8
	assert_bool(_game._night.is_offered(_game.level)).is_false()
	_game.act()
	assert_bool(_game.is_sleeping()).is_false()


func test_petting_makes_chick_happy() -> void:
	_game.chick.position = Vector2(-1, 1)
	_game.pet()
	assert_str(String(_game.chick.action())).is_equal("enjoy")
	assert_str(String(_game.chick.icon())).is_equal("pet")


func test_whole_day_can_be_played_without_a_window() -> void:
	assert_bool(GameFixture.walk_to(_game, FoodFixture.worm(_game))).is_true()
	_game.act()
	_run(1.0)
	assert_bool(_game.has_eaten).is_true()
	assert_bool(GameFixture.walk_to(_game, GameFixture.nest(_game))).is_true()
	_run(Night.STANDS + 0.1)
	assert_int(_game.clock.day).is_equal(1)
	_game.act()
	_run(Game.SLEEP_SECONDS + 0.2)
	assert_int(GameFixture.load_game().clock.day).is_equal(2)
