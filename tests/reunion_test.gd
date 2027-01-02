extends "res://tests/reunion_suite.gd"
## Přivítání s mámou v neobvyklých chvílích: vlk je kdekoli, někdo stojí v cestě, hráč mačká
## všechno dokola, kuřátko je unavené nebo se stmívá.


## Celý konec od pádu úlu, jak ho hráč opravdu zažije.
func test_reunion_follows_the_fall_of_the_hive() -> void:
	for id in CHICKS:
		GameFixture.forget_save()
		_game = GameFixture.open(_data(id))
		_game.clock.day_seconds = 100000.0
		BearLevel.prepare(_game.chick)
		_come()
		_game._appear_at(HIVE)
		_game.whistle()
		_wait_until(func() -> bool: return _level.bear.phase == &"held", 12.0)
		for _i in 3:
			_game.jump()
			GameFixture.run(_game, 1.1)
		assert_bool(_level.hive.is_there()).is_false()
		_wait_until(func() -> bool: return _level.is_bear_gone(), 20.0)
		assert_bool(_reunion.is_on()).is_false()
		_finish()


func test_wolf_helps_whatever_he_was_just_doing() -> void:
	for id in CHICKS:
		# Právě odchází, je na kraji obrazovky nebo daleko v lese.
		for start: Array in [
			[&"leaving", Vector2(8.0, 2.0)],
			[&"leaving", Vector2(-6.0, 2.0)],
			[&"staying", Vector2(-16.0, 1.0)],
			[&"coming", Vector2(16.0, 8.0)],
		]:
			_open(id, HIVE + Vector2(-1, 0), false)
			var phase: StringName = start[0]
			var at: Vector2 = start[1]
			_put_wolf(at, phase, 0.1)
			_finish()


func test_wolf_left_for_good_comes_back_when_called() -> void:
	for id in CHICKS:
		_open(id, HIVE, false)
		GameFixture.run(_game, 30.0)
		assert_bool(_reunion.is_on()).is_false()
		assert_bool(_level.trunk.is_there()).is_true()
		_game.whistle()
		_finish()


func test_nobody_stands_in_the_way_of_the_log() -> void:
	for id in CHICKS:
		# U klády vepředu, na její levé půlce a na obou koncích.
		for at: Vector2 in [
			Vector2(13.0, -3.1), Vector2(12.2, -3.0), Vector2(15.2, -3.8), Vector2(11.0, -4.3)
		]:
			_open(id, at)
			_game.friend.chick.position = Vector2(12.0, -3.1)
			_game.tick(TICK)
			_game._appear_at(at)
			_game.act()
			for _i in roundi(10.0 / TICK):
				if _reunion.has_reached(&"hush"):
					break
				_game.tick(TICK)
				for chick: Character in [_game.chick, _game.friend.chick]:
					_check_clear_of_the_log(chick)
					# Od levého konce se kolem vlka jen protáhne, při strkání už má místo.
					var room := 1.2 if _seen.has(&"log_moved") else 0.6
					(
						assert_float(chick.position.distance_to(_game.wolf.character.position))
						. is_greater(room)
					)
			assert_bool(_reunion.has_reached(&"hush")).is_true()
			_finish()
			_check_clear_of_the_log(_game.chick)
			_check_clear_of_the_log(_game.friend.chick)


func _check_clear_of_the_log(chick: Character) -> void:
	for part in _level.trunk.obstacles:
		assert_float(chick.position.distance_to(part.position)).is_greater(part.radius + 0.38)


func test_mashing_everything_changes_nothing() -> void:
	for id in CHICKS:
		_open(id, HIVE)
		_game.chick.hearts.value = 2
		var mash := func(i: int) -> void:
			_game.jump()
			_game.act()
			_game.pet()
			if i % 3 == 0:
				_game.whistle()
		_finish(mash)
		assert_array(_seen).not_contains([&"petted"])
		# Během přivítání se nepíská ani neskáče.
		var begun := _seen.find(FallenLog.RELEASED)
		assert_int(begun).is_greater(-1)
		for kind: StringName in _seen.slice(begun):
			assert_array([&"whistled", &"jumped", &"took_off"]).not_contains([kind])


func test_night_and_tiredness_do_not_break_the_hug() -> void:
	for id in CHICKS:
		for energy: float in [0.0, 0.02]:
			_open(id, BY_LOG)
			_wait_for(&"gather")
			_game.chick.energy.value = energy
			_game.clock.day_seconds = 60.0
			_game.clock.time = 0.999 * DayClock.NIGHT if energy > 0.0 else 0.4
			var time := _game.clock.time
			while _reunion.is_on():
				_game.tick(TICK)
				assert_bool(_game.is_sleeping()).is_false()
			assert_float(_game.clock.time).is_equal(time)
			assert_array(_seen).contains([&"family_met"])
			assert_array(_seen).not_contains([&"hungry"])


func test_chick_that_falls_asleep_first_is_not_woken() -> void:
	for id in CHICKS:
		# Vlk je u klády dřív, než se kuřátko vyspí.
		_open(id, HIVE)
		_put_wolf(Vector2(9.0, -2.0))
		_game.tick(TICK)
		_game.tick(TICK)
		assert_str(String(_game.wolf.phase)).is_equal("hauling")
		_game._night.fall_asleep(_game.level, false)
		while _game.is_sleeping():
			_game.tick(TICK)
			assert_bool(_reunion.is_on()).is_false()
		_finish()


func test_wolf_waits_by_the_log_for_a_chick_that_is_far() -> void:
	for id in CHICKS:
		_open(id, Vector2(-15.0, 1.0))
		var waits := func() -> bool: return _seen.has(&"wolf_waits")
		assert_float(_wait_until(waits, 8.0)).is_less(8.0)
		assert_bool(_reunion.is_on()).is_false()
		assert_bool(_level.is_wolf_waiting).is_true()
		# Sám nezačne, ani když je kuřátko u něj. Začne, až když se opře do klády.
		for at: Vector2 in [_game.chick.position, BY_LOG]:
			_game._appear_at(at)
			GameFixture.run(_game, 60.0)
			assert_bool(_reunion.is_on()).is_false()
			assert_str(String(_game.wolf.phase)).is_equal("hauling")
		_finish()
		assert_bool(_level.is_wolf_waiting).is_false()


func test_leaving_the_forest_only_postpones_the_reunion() -> void:
	for id in CHICKS:
		_open(id, Vector2(-15.0, 1.0))
		_wait_until(func() -> bool: return _seen.has(&"wolf_waits"), 8.0)
		_game.visit(&"wolf_forest")
		GameFixture.run(_game, 2.0)
		assert_str(String(_game.wolf.phase)).is_equal("staying")
		assert_bool(_level.is_wolf_waiting).is_false()
		assert_bool(_reunion.is_on()).is_false()
		_come()
		_game._appear_at(BY_LOG)
		_finish()


func test_loaded_game_after_the_reunion_has_no_second_one() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_finish()
		_load_again(id)
		_skip_finale()
		_game._appear_at(BY_LOG)
		_game.whistle()
		GameFixture.run(_game, 12.0)
		assert_bool(_reunion.is_on()).is_false()
		assert_array(_seen).not_contains([FallenLog.RELEASED, &"mother_heard", &"mother_called"])
		assert_array(_level.hints).is_empty()
		assert_str(String(_level.offer())).is_empty()


## Hra uložená před přivítáním pokračuje bez medvěda (H344), máma pořád čeká ve stromě.
func test_loaded_game_before_the_end_of_the_reunion_keeps_the_mother_in_the_tree() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_game._save()
		_wait_for(&"hug")
		_load_again(id)
		assert_bool(_level.trunk.is_there()).is_true()
		assert_bool(_level.is_bear_gone()).is_true()
		assert_int(_game.chick.hearts.most).is_equal(3)
		assert_bool(_reunion.is_on()).is_false()


## Na pomalém telefonu trvá snímek i desetinu vteřiny.
func test_reunion_lasts_the_same_on_a_slow_phone() -> void:
	for id in CHICKS:
		var lengths: Array[float] = []
		for frame: float in [1.0 / 60.0, 0.1]:
			_open(id, BY_LOG)
			_wait_for(&"gather")
			var seconds := 0.0
			while _reunion.is_on():
				_game.tick(frame)
				seconds += frame
			lengths.append(seconds)
			assert_int(_seen.count(&"heart_gained")).is_equal(1)
			assert_int(_seen.count(&"log_moved")).is_equal(1)
		assert_float(absf(lengths[0] - lengths[1])).is_less(0.4)


## Bez závěru hry jdou všichni dál po svém.
func test_friend_and_wolf_go_on_when_nothing_follows() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_game.chick.remember(Finale.SEEN)
		_finish()
		GameFixture.run(_game, 2.0)
		assert_str(String(_game.wolf.phase)).is_equal("staying")
		GameFixture.run(_game, 3.0, Vector2.DOWN)
		assert_float(_game.chick.position.y).is_greater(2.0)
		assert_float(_game.friend.chick.position.distance_to(_game.chick.position)).is_less(3.2)


## Věc z křídla kuřátko při přivítání schová, máma ho má pod křídlem (043).
func test_chick_puts_the_thing_away_when_the_reunion_starts() -> void:
	for id in CHICKS:
		_open(id, BY_LOG)
		_game.hold(&"whistle")
		assert_str(String(_game.chick.in_wing)).is_equal("whistle")
		_push_the_log()
		assert_bool(_level.is_leading).is_true()
		assert_str(String(_game.chick.in_wing)).is_empty()
