extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/022-bee-hive.md, každý za obě kuřátka.
## Obraz a zvuk úlu zkouší hive_view_test.gd.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TICK := GameFixture.TICK
const DEN := Vector2(0, -1.3)
const HIVE := Vector2(12.2, 6.0)
const EXIT := Vector2(20.2, -1.6)
const BY_LOG := Vector2(12.6, -3.1)

var _game: Game
var _level: BearLevel
var _bear: Bear
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _enter_bear_forest(id: StringName, at: Vector2, deeds: Array[StringName] = []) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	for deed: StringName in deeds + [BearLevel.FEATHER]:
		_game.chick.remember(deed)
	_come(at)


func _come(at: Vector2) -> void:
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel
	_bear = _level.bear
	_game._appear_at(at)
	_seen.clear()
	if not _game.happened.is_connected(_on_happened):
		_game.happened.connect(_on_happened)


func _on_happened(event: WorldEvent) -> void:
	_seen.append(event.kind)


func _wait_until(happens: Callable, limit: float = 30.0) -> float:
	for i in roundi(limit / TICK):
		if happens.call():
			return i * TICK
		_game.tick(TICK)
	return INF


## Vyskočí a počká, až dopadne.
func _jump() -> void:
	_game.jump()
	GameFixture.run(_game, 1.1)


func _hold_the_bear() -> void:
	_game.whistle()
	var waited := _wait_until(func() -> bool: return _bear.phase == &"held", 12.0)
	assert_float(waited).is_less(12.0)


## Kuřátko shodilo úl a včely medvěda vyhnaly.
func _chase_the_bear_away() -> void:
	_hold_the_bear()
	for _i in 3:
		_jump()
	assert_float(_wait_until(func() -> bool: return _level.is_bear_gone())).is_less(15.0)


func test_hive_falls_after_the_third_jump_and_not_after_the_second() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, HIVE + Vector2(-0.8, 0.3))
		_hold_the_bear()
		for jumps in 2:
			_jump()
			assert_int(_seen.count(&"hive_shaken")).is_equal(jumps + 1)
			assert_bool(_level.hive.is_there()).is_true()
		GameFixture.run(_game, 5.0)
		assert_bool(_level.hive.is_there()).is_true()
		assert_array(_seen).not_contains([&"hive_fell"])
		_jump()
		assert_array(_seen).contains([&"hive_fell"])
		assert_bool(_level.hive.is_there()).is_false()


func test_jumps_count_when_the_wolf_runs_off_between_them() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, HIVE)
		_hold_the_bear()
		_jump()
		_jump()
		_wait_until(func() -> bool: return not _game.wolf.is_shown())
		assert_bool(_game.wolf.is_shown()).is_false()
		assert_int(_level.hive.hits).is_equal(2)
		_game.chick.hearts.refill()
		_game._appear_at(HIVE)
		_hold_the_bear()
		assert_array(_seen).not_contains([&"hive_fell"])
		_jump()
		assert_array(_seen).contains([&"hive_fell"])
		assert_int(_seen.count(&"hive_shaken")).is_equal(2)


func test_hive_only_sways_when_the_bear_sleeps() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, HIVE)
		for jumps in 5:
			_jump()
			assert_int(_seen.count(&"hive_swayed")).is_equal(jumps + 1)
		assert_int(_level.hive.hits).is_equal(0)
		assert_bool(_level.hive.is_there()).is_true()
		assert_bool(_bear.is_lying()).is_true()
		assert_array(_seen).not_contains([&"hive_shaken", &"hive_fell", &"bear_woke"])


func test_bees_chase_the_bear_out_and_it_never_comes_back() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, HIVE)
		_hold_the_bear()
		var from := _bear.character.position
		for _i in 3:
			_jump()
		assert_str(String(_bear.phase)).is_equal("stung")
		assert_float(_wait_until(func() -> bool: return _seen.has(&"bear_stung"))).is_less(2.5)
		var passed_exit := INF
		for _i in roundi(15.0 / TICK):
			if _level.is_bear_gone():
				break
			assert_str(String(_bear.character.action())).is_equal("stung")
			_game.tick(TICK)
			passed_exit = minf(passed_exit, _bear.character.position.distance_to(EXIT))
		assert_bool(_level.is_bear_gone()).is_true()
		assert_float(passed_exit).is_less(0.5)
		assert_float(from.distance_to(EXIT)).is_greater(3.0)
		assert_array(_seen).contains([&"bear_left"])
		_check_no_bear()
		# Ani zapískání, ráno, porážka, ani odchod a návrat ho nevrátí.
		_game.whistle()
		GameFixture.run(_game, 5.0)
		_check_no_bear()
		_game._night.fall_asleep(_game.level, false)
		_wait_until(func() -> bool: return not _game.is_sleeping())
		_check_no_bear()
		_game.chick.hearts.value = 1
		_game._hurt(_game.chick.position + Vector2.LEFT, 2.0)
		_wait_until(func() -> bool: return not _game.is_defeated())
		_check_no_bear()
		_game.visit(&"wolf_forest")
		GameFixture.run(_game, 1.0)
		_come(DEN + Vector2(0.0, 0.2))
		GameFixture.run(_game, 1.0)
		_check_no_bear()
		assert_array(_seen).not_contains([&"bear_woke", &"bear_stirred", &"bear_roared"])


func _check_no_bear() -> void:
	assert_bool(_level.is_bear_gone()).is_true()
	assert_array(_bear.body()).is_empty()
	assert_array(_level.dangers).is_empty()
	assert_float(_bear.character.position.x).is_greater(_game.map.half_size.x + 3.0)


func test_forest_is_free_to_walk_when_the_bear_is_gone() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, HIVE)
		_chase_the_bear_away()
		assert_float(_game.chick.pace).is_equal(1.0)
		# Přes medvědovo místo se dá projít plnou rychlostí.
		_game._appear_at(DEN + Vector2(-2.8, 0.0))
		GameFixture.run(_game, 2.0, Vector2.RIGHT)
		assert_float(_game.chick.position.x).is_greater(DEN.x + 2.2)
		assert_bool(_game.chick.is_sneaking()).is_false()
		GameFixture.run(_game, 20.0)
		assert_int(_game.chick.hearts.value).is_equal(3)


func test_bees_do_nothing_to_anyone_but_the_bear() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, HIVE)
		_hold_the_bear()
		for _i in 3:
			_jump()
		_seen.clear()
		var friend := _game.friend.chick
		for _i in roundi(20.0 / TICK):
			if _level.is_bear_gone():
				break
			# Kuřátko běží medvědovi a včelám rovnou do cesty.
			_game.tick(TICK, _game.chick.position.direction_to(_bear.character.position))
			for chick: Character in [_game.chick, friend]:
				assert_array([&"startle", &"stung"]).not_contains([chick.action()])
			assert_bool(_game.wolf.character.action() == &"stung").is_false()
		assert_bool(_level.is_bear_gone()).is_true()
		assert_int(_game.chick.hearts.value).is_equal(3)
		for kind in _seen:
			assert_array([&"heart_lost", &"clawed", &"bear_swung"]).not_contains([kind])
		assert_bool(_game.wolf.is_shown()).is_true()


func test_loaded_game_has_the_bear_only_until_the_bees_chase_him_away() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, HIVE)
		_hold_the_bear()
		_game._save()
		_load_again(id)
		assert_bool(_level.is_bear_gone()).is_false()
		assert_bool(_bear.is_lying()).is_true()
		assert_vector(_bear.character.position).is_equal(DEN)
		assert_bool(_level.hive.is_there()).is_true()
		assert_bool(_level.trunk.is_there()).is_true()
		_game._appear_at(HIVE)
		_chase_the_bear_away()
		_load_again(id)
		_check_no_bear()
		assert_bool(_level.hive.is_there()).is_false()
		assert_bool(_level.trunk.is_there()).is_true()
		_game.chick.remember(&"mother_free")
		_game._save()
		_load_again(id)
		_check_no_bear()
		assert_bool(_level.hive.is_there()).is_false()
		assert_bool(_level.trunk.is_there()).is_false()
		GameFixture.run(_game, 3.0)
		assert_array(_level.hints).is_empty()


func _load_again(id: StringName) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_come(BY_LOG)
