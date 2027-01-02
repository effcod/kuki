extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/005-squirrel-stick.md.

const MEADOW := Vector2(2, 0.5)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_watch(GameFixture.new_game())
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.chick.position = MEADOW


func after() -> void:
	GameFixture.forget_save()


func _watch(game: Game) -> void:
	_game = game
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _run(seconds: float) -> void:
	GameFixture.run(_game, seconds)


func _wait_for(kind: StringName, seconds: float = 20.0) -> void:
	for _i in int(seconds / GameFixture.TICK):
		if _seen.has(kind):
			return
		_game.tick(GameFixture.TICK)
	assert_array(_seen).contains([kind])


func _sleep_at_home() -> void:
	GameFixture.stand_by_nest(_game)
	_game.act()
	_run(Game.SLEEP_SECONDS + 0.2)


func _by_the_stump() -> Vector2:
	return _game.map.stump + Vector2(0, 1.1)


func _free_stick() -> void:
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.stick.is_free = true


## Vezme dřívko zpod odvaleného kamene a donese ho veverce ke stromu.
func _bring_stick() -> void:
	_game.meadow.stone_quest.tries = StoneQuest.NEEDED
	_game.meadow.stone.position = _game.map.stone + Vector2(0, -1.1)
	_game.meadow.stick.is_free = true
	GameFixture.walk_to(_game, _game.meadow.stick.position)
	_game.act()
	GameFixture.run(_game, MeadowLevel.TAKE_SECONDS + 0.1)
	GameFixture.walk_to(_game, _game.map.gift + Vector2(0, 0.6))
	for _i in 600:
		if _game.context() == &"give":
			break
		_game.tick(GameFixture.TICK)
	_game.act()
	GameFixture.run(_game, MeadowLevel.GIVE_SECONDS + 0.1)


func _take_stick() -> void:
	_free_stick()
	_game.chick.position = _game.meadow.stick.position
	assert_str(String(_game.context())).is_equal("stick")
	_game.act()
	_run(MeadowLevel.TAKE_SECONDS + 0.1)
	assert_str(String(_game.chick.carrying)).is_equal("stick")


func test_squirrel_wants_a_stick_after_the_first_fallen_acorn() -> void:
	_run(1.0)
	assert_str(String(_game.meadow.squirrel.icon())).is_empty()
	_wait_for(&"acorn_fell")
	_run(3.0)
	assert_str(String(_game.meadow.squirrel.icon())).is_equal("stick")


func test_closed_stump_only_sounds_hollow() -> void:
	_game.chick.position = _by_the_stump()
	assert_str(String(_game.context())).is_equal("knock")
	_game.act()
	_run(MeadowLevel.KNOCK_SECONDS + 0.1)
	assert_array(_seen).contains([&"stump_knocked"])
	assert_str(String(_game.chick.icon())).is_equal("alert")
	assert_bool(_game.meadow.stump.is_open).is_false()


func test_stick_is_out_of_reach_until_the_stone_rolls_away() -> void:
	_game.chick.position = _game.meadow.stone.position + Vector2(0, 1.1)
	assert_str(String(_game.context())).is_equal("push")
	for _try in StoneQuest.NEEDED:
		_game.act()
		_run(MeadowLevel.PUSH_SECONDS + 1.2)
	assert_array(_seen).contains([&"stone_rolled"])
	assert_bool(GameFixture.walk_to(_game, _game.meadow.stick.position)).is_true()
	assert_str(String(_game.context())).is_equal("stick")


func test_stick_stays_in_the_beak_when_jumping_sleeping_and_after_loading() -> void:
	_take_stick()
	_game.jump()
	_run(1.0 + Night.AFTER_JUMP)
	assert_str(String(_game.chick.carrying)).is_equal("stick")
	_sleep_at_home()
	assert_str(String(_game.chick.carrying)).is_equal("stick")
	_watch(GameFixture.load_game())
	assert_str(String(_game.chick.carrying)).is_equal("stick")
	assert_str(String(_game.chick.icon())).is_equal("stick")


## Jako by první vodu veverka ještě nedostala.
func _empty_bowl() -> void:
	_game.meadow.water.cups = 0
	_game.meadow.water.solved = false
	_game.meadow.water.thirsty_on = 0


func test_stick_waits_on_the_shore_when_chick_takes_water() -> void:
	_empty_bowl()
	_take_stick()
	var shore := Vector2(8, 5) + Vector2(-0.5, -2.75)
	_game.chick.position = shore
	assert_str(String(_game.context())).is_equal("drink")
	_game.act()
	_run(MeadowLevel.DRINK_SECONDS + 0.1)
	assert_str(String(_game.chick.carrying)).is_equal("water")
	assert_vector(_game.meadow.stick.position).is_equal(shore)
	_sleep_at_home()
	_watch(GameFixture.load_game())
	assert_float(_game.meadow.stick.position.distance_to(shore)).is_less(0.01)
	_game.meadow.water.cups = WaterQuest.NEEDED
	_game.chick.position = shore
	assert_str(String(_game.context())).is_equal("stick")


func test_thirsty_squirrel_does_not_want_the_stick_yet() -> void:
	_empty_bowl()
	_take_stick()
	_game.chick.position = _game.map.gift
	_run(8.0)
	assert_str(String(_game.context())).is_empty()


func test_squirrel_fetches_the_stick_and_acorn_stays_inside() -> void:
	var home := _game.meadow.squirrel.position
	_bring_stick()
	assert_array(_seen).contains([&"stick_taken", &"stick_given"])
	assert_str(String(_game.chick.carrying)).is_empty()
	var has_carried := false
	for _i in 300:
		_game.tick(GameFixture.TICK)
		has_carried = has_carried or _game.meadow.squirrel.carrying == &"stick"
		if _seen.has(&"board_placed"):
			break
	assert_bool(has_carried).is_true()
	assert_array(_seen).contains([&"board_placed"])
	assert_vector(_game.meadow.squirrel.position).is_equal(home)
	assert_str(String(_game.meadow.squirrel.carrying)).is_empty()
	_seen.clear()
	_wait_for(&"acorn_stored")
	_run(30.0)
	assert_array(_seen).not_contains([&"acorn_fell"])


func test_whole_story_leads_to_the_sickle_and_the_way_out() -> void:
	_bring_stick()
	_wait_for(&"stump_opened", 40.0)
	assert_bool(GameFixture.walk_to(_game, _by_the_stump())).is_true()
	assert_str(String(_game.context())).is_equal("sickle")
	_game.act()
	_run(MeadowLevel.TAKE_SECONDS + 0.1)
	assert_array(_seen).contains([&"sickle_found"])
	assert_str(String(_game.context())).is_empty()
	_wait_for(&"place_shown")
	assert_vector(_game.meadow.squirrel.brain.current.target).is_equal(_game.map.exit)
	_run(60.0)
	assert_int(_seen.count(&"place_shown")).is_equal(1)
	_sleep_at_home()
	_watch(GameFixture.load_game())
	assert_bool(_game.meadow.stump.sickle_taken).is_true()
	assert_bool(_game.meadow.quest.solved).is_true()
	_game.chick.position = MEADOW
	_wait_for(&"place_shown", 30.0)


func test_squirrel_waits_for_chick_before_it_opens_the_stump() -> void:
	_game.clock.day_seconds = 100000.0
	_game.meadow.quest.solve()
	_game.chick.position = Vector2(-6, 0.5)
	_run(30.0)
	assert_array(_seen).not_contains([&"stump_opened"])
	_game.chick.position = MEADOW
	_wait_for(&"stump_opened")


func test_running_squirrel_never_touches_chick_at_the_stump() -> void:
	for side: Vector2 in SquirrelErrands.STUMP_SIDES:
		_watch(GameFixture.new_game())
		_game.meadow.water.cups = WaterQuest.NEEDED
		_game.meadow.quest.solve()
		_game.chick.position = _game.map.stump + side * SquirrelTrip.BESIDE
		_wait_for(&"stump_knocked", 30.0)
		var gap := _game.chick.position.distance_to(_game.meadow.squirrel.position)
		assert_float(gap).is_greater(0.69)


func test_night_in_the_middle_of_any_errand_loses_nothing() -> void:
	for errand: StringName in [&"fetch", &"knock"]:
		for moment: float in [0.3, 1.2, 2.0]:
			_watch(GameFixture.new_game())
			_game.meadow.water.cups = WaterQuest.NEEDED
			_game.chick.position = MEADOW
			var home := _game.meadow.squirrel.position
			if errand == &"fetch":
				_free_stick()
				_game.meadow.stick.give(_game.map.gift)
			else:
				_game.meadow.quest.solve()
			for _i in 900:
				if _game.meadow.errands.trip.kind == errand:
					break
				_game.tick(GameFixture.TICK)
			assert_str(String(_game.meadow.errands.trip.kind)).is_equal(String(errand))
			_run(moment)
			_sleep_at_home()
			assert_vector(_game.meadow.squirrel.position).is_equal(home)
			assert_str(String(_game.meadow.squirrel.carrying)).is_empty()
			_watch(GameFixture.load_game())
			_game.chick.position = MEADOW
			_run(40.0)
			assert_bool(_game.meadow.quest.solved).is_true()
			assert_bool(_game.meadow.stump.is_open).is_true()
