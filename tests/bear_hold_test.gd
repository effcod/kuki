extends GdUnitTestSuite
## Vlk drží medvěda: kdykoli a odkudkoli se zapíská, medvěd se neztratí, nezdvojí ani neuvízne.
## Hraje se za Juli, medvěda má rychlejšího. Co stihne ona, stihne i Maja.

const TICK := GameFixture.TICK
const DEN := Vector2(0, -1.3)
const BY_LOG := Vector2(12.6, -3.1)

var _game: Game
var _level: BearLevel
var _bear: Bear
var _wolf: FreeWolf
var _seen: Array[StringName] = []


func before_test() -> void:
	var juli: ChickData = load("res://content/chicks/red/chick.tres")
	GameFixture.forget_save()
	_game = GameFixture.open(juli)
	_game.clock.day_seconds = 1000000.0
	BearLevel.prepare(_game.chick)
	_game.chick.remember(FamilyFeather.FOUND)
	_game.visit(&"bear_forest")
	_level = _game.level as BearLevel
	_bear = _level.bear
	_wolf = _game.wolf
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func after() -> void:
	GameFixture.forget_save()


func _wait_until(happens: Callable, limit: float = 30.0) -> float:
	for i in roundi(limit / TICK):
		if happens.call():
			return i * TICK
		_game.tick(TICK)
	return INF


func _is_held() -> bool:
	return _bear.phase == &"held"


func _hold_from(at: Vector2) -> void:
	_game._appear_at(at)
	_bear._wake(_bear._news)
	_game.whistle()
	assert_float(_wait_until(_is_held, 10.0)).override_failure_message(str(at)).is_less(8.0)


## Medvěd je na svém místě a spí, jako by se nic nestalo.
func _check_sleeping_bear() -> void:
	assert_bool(_bear.is_lying()).is_true()
	assert_vector(_bear.character.position).is_equal(DEN)
	assert_int(_bear.body().size()).is_equal(2)


func test_whistle_works_in_every_phase_of_the_bear() -> void:
	for phase: StringName in [
		&"sleeping",
		&"stirring",
		&"watching",
		&"roaring",
		&"chasing",
		&"swiping",
		&"standing",
		&"searching",
		&"returning",
	]:
		_bear.settle()
		_wolf._vanish()
		_game.chick.hearts.refill()
		_game._appear_at(Vector2(8.0, 0.5))
		if not phase in [&"sleeping", &"stirring", &"watching"]:
			_bear.character.position = Vector2(4.4, 0.6)
		_bear._enter(phase)
		_bear._until_change = 5.0
		_bear._chased_for = 0.0
		_seen.clear()
		_game.whistle()
		var waited := _wait_until(_is_held, 10.0)
		assert_float(waited).override_failure_message(String(phase)).is_less(6.0)
		assert_array(_seen).override_failure_message(String(phase)).contains([&"bear_held"])
		var held := _wait_until(func() -> bool: return not _is_held())
		assert_float(held).override_failure_message(String(phase)).is_equal_approx(20.0, 0.2)
		assert_bool(_bear.is_hunting()).is_true()
	# Když ho vlk drží, nic se zapískáním nezmění a drží ho dál.
	_wolf._vanish()
	_bear.settle()
	_hold_from(BY_LOG)
	GameFixture.run(_game, 8.0)
	_game.whistle()
	assert_float(_wait_until(func() -> bool: return not _is_held())).is_equal_approx(12.0, 0.3)


## Od trní, z křoví i od dveří lesa: medvěd ani tam zavolaný neotočí a vlk ho chytí.
func test_whistle_works_from_every_shelter() -> void:
	var places: Array[Vector2] = [_game.map.door, Vector2(-17.2, -1.9)]
	for i in 6:
		var burrow := _game.map.places[StringName("burrow_%d" % (i + 1))]
		places.append(_level.nearest_shore(burrow))
	for place in places:
		_bear.settle()
		_wolf._vanish()
		_seen.clear()
		_hold_from(place)
		assert_array(_seen).override_failure_message(str(place)).not_contains([&"clawed"])


## Medvěd kuřátko dohonil u křoví v úzké uličce a vlk ho tam chytil. Kuřátko se kolem něj
## protáhne a dojde až k úlu.
func test_held_bear_never_closes_the_chick_in() -> void:
	var finder := Pathfinder.new(_game.map, 0.4)
	for at: Vector2 in [
		Vector2(-13.2, 9.0), Vector2(-6.7, 7.9), Vector2(5.7, -9.2), Vector2(18.9, 5.0)
	]:
		_bear.settle()
		_wolf._vanish()
		_game._appear_at(at)
		assert_bool(_bear.is_chick_safe()).is_true()
		_bear._enter(&"chasing")
		_bear._is_called = true
		_wait_until(func() -> bool: return _bear.distance() < 3.5, 12.0)
		_game.whistle()
		assert_float(_wait_until(_is_held, 6.0)).is_less(6.0)
		GameFixture.run(_game, 0.5)
		var hive := _level.hive
		var way := finder.path(_game.chick.position, hive.place, _level.obstacles(), true)
		for _i in roundi(19.0 / TICK):
			if way.size() > 1 and _game.chick.position.distance_to(way[0]) < 0.12:
				way.remove_at(0)
			_game.tick(TICK, _game.chick.position.direction_to(way[0]))
			if hive.is_under(_game.chick):
				break
		assert_bool(hive.is_under(_game.chick)).override_failure_message(str(at)).is_true()


## Zavolaný medvěd doběhne až ke křoví, když mu v tom vlk nezabrání. Kuřátko v něm nerozmačká.
func test_called_bear_waits_in_front_of_the_shelter() -> void:
	for i in 6:
		_bear.settle()
		_game.chick.hearts.refill()
		var burrow := _game.map.places[StringName("burrow_%d" % (i + 1))]
		var side := burrow.direction_to(_level.nearest_shore(burrow))
		# Stojí až na kraji úkrytu, kam by se k němu medvěd vešel.
		_game._appear_at(_level.nearest_shore(burrow) + side * 0.4)
		assert_bool(_bear.is_chick_safe()).is_true()
		var from := _game.chick.position + side * 4.0
		_bear.character.position = Walkable.new(_game.map).nearest_free(
			from, 1.1, _level.trunk.obstacles
		)
		_bear._enter(&"chasing")
		_bear._chased_for = 0.0
		_bear._is_called = true
		_wait_until(func() -> bool: return not _bear.is_hunting())
		assert_bool(_bear.is_hunting()).is_false()
		assert_float(_bear.distance()).override_failure_message(str(i)).is_greater(1.55)
		assert_array(_seen).not_contains([&"bear_swung"])
		assert_int(_game.chick.hearts.value).is_equal(3)


## Vlk ho drží aspoň deset vteřin, i když se kuřátko pořád motá kolem nich.
func test_held_bear_never_hurts_the_chick_that_runs_around() -> void:
	_hold_from(BY_LOG)
	var stood := _bear.character.position
	for i in roundi(18.0 / TICK):
		_game.tick(TICK, _game.chick.position.direction_to(stood).rotated(sin(i * 0.05) * 1.4))
		assert_vector(_bear.character.position).is_equal(stood)
		var gap := _wolf.character.position.distance_to(stood)
		assert_float(gap).is_between(1.9, Bear.HEARD_TO)
	assert_int(_game.chick.hearts.value).is_equal(3)


## Vlk stojí ve stopách, po kterých druhé kuřátko běží za hráčem. Snímky hry nejsou stejně dlouhé
## a právě tehdy se o vlka zasekávalo.
func test_second_chick_is_not_stuck_behind_the_wolf() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 1
	var hive := _game.map.places[&"hive"]
	for i in 12:
		var shift := Vector2(random.randf_range(-0.1, 0.1), random.randf_range(-0.1, 0.1))
		_game._appear_at(Vector2(10.4, -1.2))
		_bear.character.position = Vector2(6.4, -0.2)
		_bear.hold()
		_wolf.stays_left = 20.0
		_wolf._enter_phase(&"staying")
		_wolf.character.position = Vector2(9.7, 0.35) + shift
		_game.friend.chick.position = Vector2(9.2, -0.6)
		_game.friend._forget_trail()
		GameFixture.run(_game, 0.6)
		var passed := 0.0
		while passed < 5.0:
			var way := hive - _game.chick.position
			var step: float = [0.017, 0.033, 0.05, 0.067, 0.1][random.randi() % 5]
			_game.tick(step, way.normalized() if way.length() > 1.4 else Vector2.ZERO)
			passed += step
		var friend := _game.friend.chick.position
		var message := "%d zůstalo na %s" % [i, friend]
		(
			assert_float(friend.distance_to(_game.chick.position))
			. override_failure_message(message)
			. is_less(3.0)
		)


func test_wolf_and_bear_only_stand_against_each_other() -> void:
	_hold_from(BY_LOG)
	_seen.clear()
	GameFixture.run(_game, 18.0)
	var expected: Array[StringName] = [
		&"wolf_defended", &"friend_cheered", &"mother_called", &"hungry", &"bark_rustled"
	]
	for kind in _seen:
		assert_array(expected).contains([kind])
	assert_int(_seen.count(&"wolf_defended")).is_between(4, 7)


func test_whistle_works_when_the_hunt_was_about_to_end() -> void:
	_game._appear_at(Vector2(8.0, 0.5))
	_bear.character.position = Vector2(4.4, 0.6)
	_bear._enter(&"roaring")
	_bear._since = _bear.data.head_start
	_game.tick(TICK)
	_bear._chased_for = _bear.data.chase_seconds - 0.1
	_game.whistle()
	assert_float(_wait_until(_is_held, 10.0)).is_less(6.0)
	assert_array(_seen).not_contains([&"bear_gave_up"])


## Medvěd honičku vzdal, když k němu zavolaný vlk teprve běžel. Vlk doběhne ke kuřátku a ohlásí se.
func test_called_wolf_comes_even_when_the_bear_gives_up_before() -> void:
	_game._appear_at(Vector2(-10.0, 0.3))
	_wolf._run_from_afar(&"coming")
	_bear.character.position = Vector2(-5.0, 0.3)
	_bear._enter(&"chasing")
	_wait_until(func() -> bool: return _wolf.phase == &"holding", 1.0)
	assert_str(String(_wolf.phase)).is_equal("holding")
	assert_bool(_is_held()).is_false()
	_bear.settle()
	_seen.clear()
	assert_float(_wait_until(func() -> bool: return _seen.has(&"wolf_came"), 10.0)).is_less(6.0)
	assert_str(String(_wolf.phase)).is_equal("staying")
	assert_float(_wolf.distance()).is_less(FreeWolf.FOLLOWS_FROM)
	assert_float(_wolf.stays_left).is_greater(FreeWolf.STAYS_SECONDS - 1.0)
	GameFixture.run(_game, 5.0)
	assert_int(_seen.count(&"wolf_came")).is_equal(1)


func test_wolf_beside_the_chick_holds_the_bear_that_woke_by_itself() -> void:
	_game._appear_at(Vector2(-16.0, 0.3))
	_wolf._run_from_afar(&"coming")
	_wait_until(func() -> bool: return _wolf.phase == &"staying")
	_game._appear_at(DEN + Vector2(-4.0, 2.4))
	_bear._open_eye(false)
	GameFixture.run(_game, 0.5, Vector2.LEFT)
	assert_bool(_bear.is_hunting()).is_true()
	assert_float(_wait_until(_is_held, 5.0)).is_less(3.0)
	assert_int(_game.chick.hearts.value).is_equal(3)


func test_whistle_works_in_the_very_moment_the_wolf_lets_go() -> void:
	_hold_from(BY_LOG)
	_wait_until(func() -> bool: return not _is_held())
	_game.whistle()
	assert_float(_wait_until(_is_held, 10.0)).is_less(5.0)


func test_night_during_the_hold_puts_the_bear_back_to_sleep() -> void:
	_hold_from(BY_LOG)
	_game._night.fall_asleep(_game.level, false)
	_wait_until(func() -> bool: return not _game.is_sleeping())
	assert_bool(_game.is_sleeping()).is_false()
	_check_sleeping_bear()
	# Medvěd je pořád v lese, vlk proto ukazuje úl, dokud neodejde.
	assert_str(String(_wolf.character.wish)).is_equal("hive")
	# Ráno se dá zavolat znovu.
	_wait_until(func() -> bool: return not _wolf.is_shown(), 40.0)
	_bear._wake(_bear._news)
	_game.whistle()
	assert_float(_wait_until(_is_held, 10.0)).is_less(8.0)


func test_defeat_during_the_hunt_puts_the_bear_back_to_sleep() -> void:
	_hold_from(Vector2(4.0, 2.0))
	_wait_until(func() -> bool: return not _is_held())
	_game.chick.hearts.value = 1
	_wait_until(_game.is_defeated)
	assert_bool(_game.is_defeated()).is_true()
	_wait_until(func() -> bool: return not _game.is_defeated())
	GameFixture.run(_game, 0.5)
	_check_sleeping_bear()
	assert_vector(_game.chick.position).is_equal_approx(_game.map.door, Vector2(1.0, 1.0))
	assert_int(_game.chick.hearts.value).is_equal(3)


func test_leaving_the_forest_during_the_hold_and_coming_back() -> void:
	_hold_from(Vector2(-16.0, 0.3))
	_game.visit(&"wolf_forest")
	GameFixture.run(_game, 1.0)
	assert_str(String(_game.chick.wish)).is_empty()
	assert_float(_game.chick.pace).is_equal(1.0)
	assert_str(String(_wolf.phase)).is_equal("staying")
	assert_str(String(_wolf.character.wish)).is_empty()
	_game.visit(&"bear_forest")
	assert_object(_game.level).is_same(_level)
	_check_sleeping_bear()
	GameFixture.run(_game, 3.0)
	assert_bool(_bear.is_lying()).is_true()


## Zapískal v lese a odešel dřív, než vlk doběhl.
func test_leaving_the_forest_before_the_wolf_comes() -> void:
	_game._appear_at(Vector2(-18.0, 0.3))
	_game.whistle()
	GameFixture.run(_game, 0.5)
	_game.visit(&"wolf_forest")
	GameFixture.run(_game, 5.0)
	assert_str(String(_wolf.phase)).is_equal("staying")
	_game.visit(&"bear_forest")
	_check_sleeping_bear()


## Kdo odejde po špičkách, chodí jinde normálně.
func test_tiptoe_ends_with_the_bear_forest() -> void:
	_game._appear_at(DEN + Vector2(-4.0, 2.4))
	_game.tick(TICK)
	assert_float(_game.chick.pace).is_equal(0.5)
	_game.visit(&"wolf_forest")
	GameFixture.run(_game, 0.2)
	assert_float(_game.chick.pace).is_equal(1.0)


func test_removed_log_opens_the_tree_for_good() -> void:
	_level.trunk.remove()
	assert_bool(_level.trunk.is_there()).is_false()
	_game._appear_at(BY_LOG)
	assert_str(String(_game.context())).is_empty()
	var tree := _game.map.places[&"tree"]
	var way := Pathfinder.new(_game.map, 0.4).path(BY_LOG, tree, _level.obstacles(), true)
	assert_float(way[-1].distance_to(tree)).is_less(0.6)
	_seen.clear()
	GameFixture.run(_game, 12.0)
	assert_array(_seen).not_contains([&"mother_heard", &"mother_called"])


func test_second_chick_comes_to_push_from_where_it_stands() -> void:
	for at: Vector2 in [Vector2(10.5, -1.5), Vector2(16.0, -2.0), Vector2(13.0, -1.0)]:
		_game._appear_at(BY_LOG)
		_game.friend.chick.position = at
		# Kdo už kládu zkusil, tomu se u ní místo strčení nabídne píšťalka.
		_game.chick.deeds.erase(FallenLog.TRIED)
		_game.tick(TICK)
		_game.act()
		GameFixture.run(_game, 1.3)
		var friend := _game.friend.chick
		assert_str(String(friend.action())).override_failure_message(str(at)).is_equal("push")
		assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()
		GameFixture.run(_game, 2.0)
