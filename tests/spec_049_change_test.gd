extends TapWalkSuite
## Zadání docs/specs/049-tap-to-walk.md: co cestu za ťuknutím zruší a co ji změní.
## Čísla jsou schválně napsaná doslova.


func test_joystick_and_every_button_end_the_walk() -> void:
	var ends: Array[Callable] = [
		_game.tick.bind(GameFixture.TICK, Vector2.LEFT),
		_game.act,
		_game.jump,
		_game.pet,
		_game.whistle,
		_game.hold.bind(&"whistle"),
		_game.peep,
	]
	for end in ends:
		GameFixture.run(_game, 2.0)
		_go(_game.map.door + Vector2(3.0, 1.0))
		end.call()
		assert_bool(_game.is_going).override_failure_message(str(end)).is_false()


func test_new_tap_replaces_the_old_one() -> void:
	_go(_game.map.door + Vector2(5.0, 1.0))
	GameFixture.run(_game, 0.5)
	var to := _game.map.door + Vector2(1.0, 2.0)
	_go(to)
	_arrive()
	assert_float(_game.chick.position.distance_to(to)).is_less_equal(0.1)


func test_hit_sleep_and_another_map_end_the_walk() -> void:
	_go(_game.map.door + Vector2(3.0, 1.0))
	_game._hurt(_game.chick.position + Vector2.RIGHT, 1.0)
	assert_bool(_game.is_going).is_false()
	assert_bool(_game.go(TapGoal.new(_game.map.door))).is_false()
	_open(&"meadow")
	_go(_game.map.door + Vector2(3.0, 1.0))
	_game.chick.energy.value = 0.0
	GameFixture.run(_game, 0.2)
	assert_bool(_game.is_sleeping()).is_true()
	assert_bool(_game.is_going).is_false()
	assert_bool(_game.go(TapGoal.new(_game.map.door))).is_false()
	_open(&"meadow")
	_game.level.cuts = Level.CUTS_NEEDED
	_game.chick.position = Vector2(12.2, 0.4)
	_go(Vector2(14.1, 0.4))
	_arrive()
	assert_object(_game.level).is_instanceof(WebLevel)
	assert_bool(_stands_still()).is_true()


func test_story_that_leads_the_chick_ends_the_walk() -> void:
	_open(&"bear_forest")
	_go(_game.map.door + Vector2(4, 0))
	var level := LedLevel.new(_game.map, _game.chick)
	_game.level = level
	_game.tick(GameFixture.TICK)
	assert_bool(_game.is_going).is_false()
	assert_bool(_game.go(TapGoal.new(_game.map.door))).is_false()


## Kdo jen ťuká, nemůže pustit joystick. Kuřátko proto počká samo a platí poslední ťuknutí.
func test_chick_waits_until_the_bear_closes_the_eye() -> void:
	var bear := _meet_bear()
	bear._open_eye(false)
	bear._until_change = 3.0
	GameFixture.run(_game, 0.1)
	assert_bool(_stands_still()).is_true()
	assert_bool(_game.is_going).is_true()
	_go(Vector2(-7, 4))
	assert_bool(_stands_still()).is_true()
	assert_str(String(bear.phase)).is_equal("watching")
	_arrive()
	assert_float(_game.chick.position.distance_to(Vector2(-7, 4))).is_less_equal(0.1)
	assert_bool(bear.is_lying()).is_true()


## Dítě ťuká pořád dál, i když se kuřátko zastaví.
func test_tapping_all_the_time_never_wakes_the_bear() -> void:
	for every: float in [0.5, 1.0, 1.5]:
		for dice in 5:
			_open(&"bear_forest")
			var bear := (_game.level as BearLevel).bear
			bear._random.seed = dice
			bear._until_change = 0.5 * dice
			_game.chick.position = Vector2(-10, 0.6)
			for _i in roundi(LONG * 2.0 / every):
				if _game.chick.position.x > 7.0:
					break
				_go(Vector2(minf(_game.chick.position.x + 4.0, 8.0), 0.6))
				GameFixture.run(_game, every)
				assert_bool(bear.is_lying()).is_true()
			assert_float(_game.chick.position.x).is_greater(7.0)


func test_joystick_and_jump_work_even_when_the_bear_watches() -> void:
	for press: Callable in [
		func() -> void: _game.tick(GameFixture.TICK, Vector2.LEFT), func() -> void: _game.jump()
	]:
		var bear := _meet_bear()
		bear._open_eye(false)
		GameFixture.run(_game, 0.1)
		press.call()
		assert_bool(_game.is_going).is_false()
		assert_bool(_game.chick.walking or _game.chick.leap.is_airborne()).is_true()


## Vzbuzenému medvědovi se utíká jinudy, starý cíl neplatí.
func test_woken_bear_ends_the_waiting() -> void:
	var bear := _meet_bear()
	bear._open_eye(false)
	GameFixture.run(_game, 0.1)
	# Zrovna by se cesta hledala znovu, a cíl už není.
	_game._tap_walk._until_look = 0.0
	bear._wake(bear._news)
	GameFixture.run(_game, 0.1)
	assert_bool(_game.is_going).is_false()


func _meet_bear() -> Bear:
	_open(&"bear_forest")
	var bear := _bear()
	_game.chick.position = Vector2(-5, 0.6)
	_go(Vector2(-5, 5))
	GameFixture.run(_game, 0.3)
	return bear


## Když se na mapě něco hýbe, hledá se cesta za chůze pořád znovu. Kuřátko se přitom nesmí vracet
## k místu, které už minulo.
func test_chick_never_steps_back_while_the_way_is_searched_again() -> void:
	_open(&"bear_forest")
	(_game.level as BearLevel).bear.leave()
	for walk: PackedVector2Array in [
		PackedVector2Array([Vector2(6.8, -2.6), Vector2(4.3, 4.1)]),
		PackedVector2Array([Vector2(6.4, -3.6), Vector2(3.1, 6.4)]),
		PackedVector2Array([Vector2(2.8, 5.2), Vector2(7.6, -8.9)]),
		PackedVector2Array([Vector2(3.0, -3.3), Vector2(2.7, 8.9)]),
	]:
		_game.chick.position = walk[0]
		_go(walk[1])
		var way := Vector2.ZERO
		while _game.is_going:
			_game._tap_walk._seen.clear()
			_game._tap_walk._until_look = 0.0
			_game.tick(GameFixture.TICK)
			if _game.chick.walking:
				assert_float(way.dot(_game.chick.facing)).is_greater(-0.5)
			way = _game.chick.facing


func test_something_put_in_the_way_is_walked_around() -> void:
	_game.chick.position = Vector2(-3, 1)
	_go(Vector2(3, 1))
	GameFixture.run(_game, 0.3)
	_game.meadow.stone.position = Vector2(0, 1)
	_arrive()
	assert_float(_game.chick.position.distance_to(Vector2(3, 1))).is_less_equal(0.1)


## Nečeká, až do toho kuřátko narazí.
func test_new_way_is_found_within_a_quarter_of_a_second() -> void:
	_game.chick.position = Vector2(-3, 1)
	_go(Vector2(3, 1))
	GameFixture.run(_game, 0.3)
	assert_float(_game.chick.facing.y).is_equal_approx(0.0, 0.01)
	_game.meadow.stone.position = Vector2(0, 1)
	GameFixture.run(_game, 0.3)
	assert_float(_game.chick.position.x).is_less(-1.2)
	assert_float(absf(_game.chick.facing.y)).is_greater(0.1)


## Kdo stojí obestavěný, nepřešlapuje.
func test_walled_in_chick_gives_up() -> void:
	_game.chick.position = Vector2(-3, 1)
	_go(Vector2(3, 1))
	_game.level.map = _game.map.duplicate()
	var trees := _game.map.obstacles.duplicate()
	for i in 12:
		var at := Vector2(-3, 1) + Vector2.from_angle(TAU * i / 12.0) * 0.9
		trees.append(ObstacleData.create(&"tree", at, 0.4))
	_game.map.obstacles = trees
	_game._walk.enter(_game.level)
	_game._tap_walk._level = _game.level
	GameFixture.run(_game, 2.5)
	assert_bool(_game.is_going).is_false()
	assert_bool(_stands_still()).is_true()


func test_goal_that_moves_is_followed() -> void:
	var squirrel := _game.meadow.squirrel
	_game.chick.position = Vector2(-3, 1)
	var goal := TapGoal.follow(squirrel)
	goal.near = 1.2
	assert_bool(_game.go(goal)).is_true()
	for _i in 600:
		if not _game.is_going:
			break
		_game.tick(GameFixture.TICK)
	assert_float(_game.chick.position.distance_to(squirrel.position)).is_less_equal(1.4)


func test_goal_that_runs_away_is_followed_within_a_quarter_of_a_second() -> void:
	var runner := Character.new(GameFixture.chick(), Vector2(3, 1))
	_game.chick.position = Vector2(-3, 1)
	assert_bool(_game.go(TapGoal.follow(runner))).is_true()
	GameFixture.run(_game, 0.3)
	runner.position = Vector2(-3, 5)
	GameFixture.run(_game, 0.3)
	assert_float(_game.chick.facing.y).is_greater(0.7)
	_arrive()
	assert_float(_game.chick.position.distance_to(Vector2(-3, 5))).is_less_equal(0.1)


## Postavy vede příběh.
class LedLevel:
	extends Level

	func _is_leading() -> bool:
		return true
