extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/021-blocked-tree.md, každý za obě kuřátka.
## Zapískání odevšad a v každé chvíli zkouší bear_hold_test.gd.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TICK := GameFixture.TICK
const TREE := Vector2(13.2, -5.2)
const BY_LOG := Vector2(12.6, -3.1)

var _game: Game
var _level: BearLevel
var _bear: Bear
var _wolf: FreeWolf
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _enter_bear_forest(id: StringName, at: Vector2) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = Game.new(data, SaveFile.new(GameFixture.save_path()))
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel
	_bear = _level.bear
	_wolf = _game.wolf
	_game._appear_at(at)
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


## Za jak dlouho se to stane, INF, když nikdy.
func _wait_until(happens: Callable, limit: float = 30.0, wanted: Vector2 = Vector2.ZERO) -> float:
	for i in roundi(limit / TICK):
		if happens.call():
			return i * TICK
		_game.tick(TICK, wanted)
	return INF


func _wait_for(event: StringName, limit: float = 30.0) -> float:
	return _wait_until(func() -> bool: return _seen.has(event), limit)


## Kuřátko zatlačilo, zapískalo a vlk právě drží medvěda.
func _hold_the_bear(id: StringName, at: Vector2 = BY_LOG) -> void:
	_enter_bear_forest(id, at)
	_game.whistle()
	assert_float(_wait_for(&"bear_held", 10.0)).is_less(10.0)


func test_mother_clucks_within_eight_meters_and_both_chicks_look_around() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, TREE + Vector2(-8.4, 0.4))
		GameFixture.run(_game, 1.0)
		assert_array(_seen).not_contains([&"mother_heard"])
		var walked := _wait_until(
			func() -> bool: return _seen.has(&"mother_heard"), 3.0, Vector2.RIGHT
		)
		assert_float(walked).is_less(3.0)
		assert_float(_game.chick.position.distance_to(TREE)).is_equal_approx(8.0, 0.15)
		assert_str(String(_game.chick.action())).is_equal("peek")
		assert_str(String(_game.friend.chick.action())).is_equal("peek")
		# Potom už máma jen občas tiše kvokne a kuřátka nezdržuje.
		GameFixture.run(_game, 12.0)
		assert_int(_seen.count(&"mother_heard")).is_equal(1)
		assert_int(_seen.count(&"mother_called")).is_equal(1)


func test_button_by_the_log_offers_to_push() -> void:
	for id in CHICKS:
		for at: Vector2 in [Vector2(12.2, -3.15), Vector2(13.2, -3.1), Vector2(14.3, -3.1)]:
			_enter_bear_forest(id, at)
			assert_str(String(_game.context())).is_equal("push")
		_enter_bear_forest(id, Vector2(13.2, -2.3))
		assert_str(String(_game.context())).is_equal("")


func test_both_chicks_push_and_the_log_only_wobbles() -> void:
	for id in CHICKS:
		for at: Vector2 in [Vector2(12.2, -3.15), Vector2(13.2, -3.1), Vector2(14.3, -3.1)]:
			_enter_bear_forest(id, at)
			GameFixture.run(_game, 1.0)
			_game.act()
			GameFixture.run(_game, 1.0)
			assert_array(_seen).contains([&"log_heaved"])
			var friend := _game.friend.chick
			for chick: Character in [_game.chick, friend]:
				assert_str(String(chick.action())).is_equal("push")
				assert_float(chick.facing.y).is_less(-0.6)
				assert_float(chick.position.y).is_between(-3.6, -2.9)
			assert_float(friend.position.distance_to(_game.chick.position)).is_between(1.1, 2.6)
			assert_float(_wait_for(&"log_stuck", 1.0)).is_less(1.0)
			assert_bool(_level.trunk.is_there()).is_true()
			# Do stromu se nedostane ani teď, ani kolem klády.
			var finder := Pathfinder.new(_level.map, 0.4)
			var way := finder.path(_game.chick.position, TREE, _level.trunk.obstacles, true)
			assert_float(way[-1].distance_to(TREE)).is_greater(1.0)


func test_stuck_log_shows_the_whistle_and_the_button_pulses() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, BY_LOG)
		_game.chick.remember(FreeWolf.CALLED)
		GameFixture.run(_game, 3.0)
		assert_array(_level.hints).is_empty()
		assert_str(String(_game.chick.icon())).is_equal("")
		_game.act()
		_wait_for(&"log_stuck")
		_game.tick(TICK)
		for wait: float in [0.5, 3.0, 8.0]:
			GameFixture.run(_game, wait)
			assert_str(String(_game.chick.icon())).is_equal("whistle")
			assert_array(_level.hints).is_equal([&"whistle"])
		# Jakmile je vlk tady, už se po něm nevolá.
		_game.whistle()
		GameFixture.run(_game, 3.5)
		assert_array(_level.hints).is_empty()
		assert_str(String(_game.chick.icon())).is_not_equal("whistle")


func test_whistle_anywhere_brings_the_wolf_in_five_seconds_and_wakes_the_bear() -> void:
	for id in CHICKS:
		for at: Vector2 in [
			Vector2(-18.0, 0.3),
			Vector2(-17.2, -1.8),
			Vector2(-14.3, 8.5),
			Vector2(-4.0, 1.6),
			Vector2(0.0, 2.8),
			Vector2(4.8, -7.0),
			BY_LOG,
			Vector2(12.2, 6.0),
			Vector2(19.8, -1.6),
		]:
			_enter_bear_forest(id, at)
			assert_bool(_bear.is_lying()).is_true()
			_game.whistle()
			_game.tick(TICK)
			var message := "%s z %s" % [id, at]
			assert_array(_seen).override_failure_message(message).contains([&"bear_woke"])
			assert_float(_wait_for(&"bear_roared")).override_failure_message(message).is_less(1.0)
			assert_float(_wait_for(&"wolf_came")).override_failure_message(message).is_less(4.6)
			assert_int(_game.chick.hearts.value).override_failure_message(message).is_equal(3)


func test_wolf_stands_in_the_way_and_the_bear_does_nothing_for_twenty_seconds() -> void:
	for id in CHICKS:
		_hold_the_bear(id)
		var stood := _bear.character.position
		GameFixture.run(_game, 1.5)
		assert_str(String(_wolf.character.action())).is_equal("hold")
		assert_str(String(_bear.character.action())).is_equal("held")
		var to_wolf := _wolf.character.position - stood
		assert_float(to_wolf.length()).is_between(2.5, 3.5)
		assert_float(to_wolf.normalized().dot(stood.direction_to(BY_LOG))).is_greater(0.7)
		assert_float(_bear.character.facing.dot(to_wolf.normalized())).is_greater(0.99)
		assert_float(_wolf.character.facing.dot(-to_wolf.normalized())).is_greater(0.99)
		# Kuřátko stojí medvědovi za zády a nic se mu nestane.
		var behind := stood + Vector2(0, 1.9)
		_game.chick.position = _level.nearest_shore(behind)
		var held := 1.5 + _wait_until(func() -> bool: return _bear.phase != &"held")
		assert_float(held).is_equal_approx(20.0, 0.3)
		assert_vector(_bear.character.position).is_equal(stood)
		assert_int(_game.chick.hearts.value).is_equal(3)
		assert_array(_seen).not_contains([&"clawed", &"bear_swung"])


func test_wolf_with_the_bear_shows_the_hive() -> void:
	for id in CHICKS:
		_hold_the_bear(id)
		GameFixture.run(_game, 0.1)
		assert_str(String(_wolf.character.icon())).is_equal("hive")
		assert_str(String(_game.chick.icon())).is_equal("hive")
		var to_hive := _game.chick.position.direction_to(Vector2(12.2, 6.0))
		assert_float(_game.chick.facing.dot(to_hive)).is_greater(0.95)
		GameFixture.run(_game, 15.0)
		assert_str(String(_wolf.character.icon())).is_equal("hive")
		_wait_until(func() -> bool: return _bear.phase != &"held")
		_game.tick(TICK)
		assert_str(String(_wolf.character.icon())).is_not_equal("hive")


func test_after_twenty_seconds_the_wolf_runs_off_and_the_bear_hunts_again() -> void:
	for id in CHICKS:
		_hold_the_bear(id)
		_game.chick.position = _level.nearest_shore(_bear.character.position + Vector2(5.0, 0.5))
		_wait_until(func() -> bool: return _bear.phase != &"held")
		_seen.clear()
		assert_bool(_bear.is_hunting()).is_true()
		# Zařve a kuřátko má stejný náskok jako vždycky.
		(
			assert_float(_wait_until(func() -> bool: return _bear.phase == &"chasing"))
			. is_equal_approx(1.2, 0.1)
		)
		assert_array(_seen).contains([&"bear_roared"])
		assert_str(String(_wolf.phase)).is_equal("leaving")
		assert_float(_wait_for(&"clawed", 10.0)).is_less(10.0)
		assert_float(_wait_until(func() -> bool: return not _wolf.is_shown(), 10.0)).is_less(10.0)


func test_wolf_can_be_called_again_at_once_and_holds_the_bear_again() -> void:
	for id in CHICKS:
		_hold_the_bear(id)
		for _round in 3:
			_wait_until(func() -> bool: return _bear.phase != &"held")
			GameFixture.run(_game, 0.2)
			assert_array(_level.hints).is_empty()
			_wait_until(func() -> bool: return not _wolf.is_shown())
			_game.tick(TICK)
			# Hráč hned vidí, co má udělat.
			assert_array(_level.hints).is_equal([&"whistle"])
			assert_str(String(_game.chick.wish)).is_equal("whistle")
			_seen.clear()
			_game.whistle()
			assert_float(_wait_for(&"wolf_came")).is_less(5.0)
			assert_float(_wait_for(&"bear_held")).is_less(5.0)
			GameFixture.run(_game, 2.0)
			var held := 2.0 + _wait_until(func() -> bool: return _bear.phase != &"held")
			assert_float(held).is_equal_approx(20.0, 0.3)
		# I ve chvíli, kdy vlk teprve odbíhá.
		GameFixture.run(_game, 0.2)
		assert_str(String(_wolf.phase)).is_equal("leaving")
		_seen.clear()
		_game.whistle()
		assert_float(_wait_for(&"bear_held")).is_less(5.0)


## Že píšťalka je v obraze nad kládou, zkouší hive_view_test.gd.
func test_when_the_bear_is_gone_the_whistle_still_brings_the_wolf() -> void:
	for id in CHICKS:
		_enter_bear_forest(id, Vector2(12.2, 6.0))
		_level.hive.drop()
		_bear.leave()
		_game.tick(TICK)
		assert_bool(_level.is_bear_gone()).is_true()
		assert_array(_level.hints).is_equal([&"whistle"])
		_game.whistle()
		# Běží rovnou ke kládě, viz 023.
		assert_float(_wait_for(&"log_gripped")).is_less(5.0)
		assert_array(_seen).not_contains([&"bear_woke"])
		_game.tick(TICK)
		assert_array(_level.hints).is_empty()
