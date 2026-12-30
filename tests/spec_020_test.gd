extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/020-feather-and-bear.md, každý za obě kuřátka.
## Honičky z mnoha míst a co se nesmí stát hlídá bear_chase_test.gd.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TICK := GameFixture.TICK
const DEN := Vector2(0, -1.3)
const EDGE := Vector2(-19, 0.3)
## Místo na cestě pod medvědem, 5 m od něj.
const NEAR := Vector2(-3.0, 2.7)

var _game: Game
var _bear: Bear
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _enter_bear_forest(id: StringName) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = Game.new(data, SaveFile.new(GameFixture.save_path()))
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	_bear = (_game.level as BearLevel).bear
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


## Kuřátko stojí na místě a medvěd zrovna usnul.
func _stand_at(place: Vector2) -> void:
	_bear.settle()
	_game._appear_at(place)
	_game.tick(TICK)


## Jak dlouho trvá, než medvěd dělá něco z daného. Kuřátko mezitím dělá, co hráč chce.
func _wait_for(phases: Array[StringName], wanted: Vector2 = Vector2.ZERO) -> float:
	for i in 900:
		if _bear.phase in phases:
			return i * TICK
		_game.tick(TICK, wanted)
	return INF


## Medvěd právě vyběhl a kuřátko před ním stojí.
func _start_chase(place: Vector2 = NEAR) -> void:
	_stand_at(place)
	_wait_for([&"watching"])
	_wait_for([&"roaring"], Vector2.LEFT)
	_wait_for([&"chasing"])


func test_feather_from_the_thorns_reminds_the_chick_of_mother() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		GameFixture.run(_game, 1.0)
		assert_array(_game.chick.things).not_contains([&"feather"])
		var thorns := _game.map.places[&"feather"]
		for _i in 90:
			if _game.chick.things.has(&"feather"):
				break
			_game.tick(TICK, _game.chick.position.direction_to(thorns))
		assert_array(_game.chick.things).contains([&"feather"])
		assert_str(String(_game.chick.icon())).is_equal("photo")
		assert_vector(_game.chick.facing).is_equal(Vector2.DOWN)
		assert_bool(_game.chick.deeds.has(&"feather_found")).is_true()
		GameFixture.run(_game, 5.0, Vector2.UP)
		assert_int(_seen.count(&"feather_found")).is_equal(1)
		assert_int(_game.chick.things.count(&"feather")).is_equal(1)


func test_both_chicks_tiptoe_half_as_fast_within_seven_meters() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_stand_at(DEN + Vector2(-9.0, 4.0))
		var steps: Dictionary[bool, float] = {}
		for _i in 200:
			if _game.chick.position.x > -3.0:
				break
			var before := _game.chick.position
			var is_near := before.distance_to(DEN) <= 7.0
			# Medvěd pořád spí, jen kvůli měření rychlosti.
			_bear.settle()
			_game.tick(TICK, Vector2.RIGHT)
			_game.chick.energy.value = 1.0
			if absf(before.distance_to(DEN) - 7.0) > 0.2:
				steps[is_near] = before.distance_to(_game.chick.position) / TICK
				var pace := "sneak" if is_near else "walk"
				assert_str(String(_game.chick.action())).is_equal(pace)
				if _game.friend.chick.walking:
					assert_str(String(_game.friend.chick.action())).is_equal(pace)
		assert_float(steps[false]).is_equal_approx(2.8, 0.01)
		assert_float(steps[true]).is_equal_approx(1.4, 0.01)
		assert_float(_game.friend.chick.position.distance_to(_game.chick.position)).is_less(3.0)


func test_nobody_tiptoes_once_the_bear_is_up() -> void:
	_enter_bear_forest(&"red")
	_start_chase()
	_game.tick(TICK, Vector2.LEFT)
	assert_str(String(_game.chick.action())).is_equal("walk")


func test_bear_sleeps_two_and_half_to_four_seconds_then_stirs() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		for _i in 12:
			_bear.settle()
			assert_str(String(_bear.character.action())).is_equal("sleep")
			assert_float(_wait_for([&"stirring"])).is_between(2.45, 4.1)
		assert_int(_seen.count(&"bear_stirred")).is_equal(12)


func test_stirring_bear_has_an_alert_and_opens_an_eye_after_point_eight_seconds() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_stand_at(NEAR)
		assert_str(String(_bear.character.icon())).is_equal("sleep")
		_wait_for([&"stirring"])
		assert_str(String(_bear.character.action())).is_equal("stir")
		assert_str(String(_bear.character.icon())).is_equal("alert")
		assert_str(String(_game.chick.icon())).is_equal("alert")
		assert_float(_wait_for([&"watching"])).is_equal_approx(0.8, 0.07)
		assert_str(String(_bear.character.action())).is_equal("one_eye")
		assert_str(String(_bear.character.icon())).is_equal("eye")


func test_standing_chick_lets_the_bear_fall_asleep_in_one_and_half_to_two_seconds() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		for _i in 8:
			_stand_at(NEAR)
			_wait_for([&"watching"])
			assert_float(_wait_for([&"sleeping", &"roaring"])).is_between(1.45, 2.1)
			assert_str(String(_bear.phase)).is_equal("sleeping")
		assert_array(_seen).not_contains([&"bear_woke"])


## Kolik času na zastavení které kuřátko má, viz docs/specs/030-difficulty.md.
func test_chick_has_a_moment_to_stop() -> void:
	var moments: Dictionary[StringName, float] = {&"red": 0.3, &"rainbow": 0.5}
	for id in CHICKS:
		_enter_bear_forest(id)
		_stand_at(NEAR)
		_wait_for([&"watching"])
		GameFixture.run(_game, moments[id] - 0.06, Vector2.LEFT)
		assert_float(_wait_for([&"sleeping", &"roaring"])).is_greater(0.9)
		assert_str(String(_bear.phase)).is_equal("sleeping")
		_wait_for([&"watching"])
		assert_float(_wait_for([&"roaring"], Vector2.LEFT)).is_equal_approx(moments[id], 0.04)
		assert_array(_seen).contains([&"bear_woke"])
		GameFixture.run(_game, 0.4)
		assert_array(_seen).contains([&"bear_roared"])
		assert_str(String(_bear.character.action())).is_equal("roar")


func test_far_chick_may_move_when_the_eye_is_open() -> void:
	_enter_bear_forest(&"red")
	_stand_at(DEN + Vector2(-7.6, 3.0))
	_wait_for([&"watching"])
	assert_float(_wait_for([&"roaring", &"sleeping"], Vector2.LEFT)).is_greater(1.4)
	assert_str(String(_bear.phase)).is_equal("sleeping")


func test_jump_or_flight_within_seven_meters_opens_the_eye_at_once() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_stand_at(NEAR)
		_game.jump()
		_game.tick(TICK)
		assert_str(String(_bear.phase)).is_equal("watching")
		# Kdo po skoku zůstane stát, tomu nic neudělá.
		_wait_for([&"sleeping", &"roaring"])
		assert_str(String(_bear.phase)).is_equal("sleeping")
		_wait_for([&"watching"])
		_game.jump()
		_wait_for([&"sleeping", &"roaring"])
		assert_str(String(_bear.phase)).is_equal("roaring")
		# Rozběhne se zdálky a do kruhu vletí.
		_stand_at(DEN + Vector2(-10.6, 3.0))
		GameFixture.run(_game, 1.0)
		GameFixture.run(_game, 1.1, Vector2.RIGHT)
		_game.jump()
		assert_bool(_game.chick.leap.flying).is_true()
		for _i in 30:
			_bear.settle()
			_game.tick(TICK, Vector2.RIGHT)
			if _bear.distance() < 7.0:
				break
			assert_str(String(_bear.phase)).is_equal("sleeping")
		assert_bool(_game.chick.leap.flying).is_true()
		assert_str(String(_bear.phase)).is_equal("watching")
		_game.chick.leap.land()
		_stand_at(DEN + Vector2(-7.5, 3.0))
		_game.jump()
		GameFixture.run(_game, 0.3)
		assert_str(String(_bear.phase)).is_equal("sleeping")


func test_chick_has_one_point_two_seconds_of_head_start() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_stand_at(NEAR)
		_wait_for([&"watching"])
		assert_bool(_bear.is_hunting()).is_false()
		_wait_for([&"roaring"], Vector2.LEFT)
		assert_bool(_bear.is_hunting()).is_true()
		var start := _game.chick.position
		var seconds := 0.0
		while _bear.character.position == DEN and seconds < 5.0:
			_game.tick(TICK, Vector2.LEFT)
			seconds += TICK
		assert_float(seconds).is_equal_approx(1.2, 0.1)
		assert_float(_game.chick.position.distance_to(start)).is_greater(3.0)


func test_bear_is_a_bit_slower_than_even_a_tired_chick() -> void:
	var shares: Dictionary[StringName, float] = {&"red": 0.9, &"rainbow": 0.8}
	for id in CHICKS:
		for energy: float in [1.0, 0.03]:
			for time: float in [0.0, 0.75]:
				_enter_bear_forest(id)
				_game.clock.time = time
				_game.chick.energy.value = energy
				_start_chase(Vector2(-4.0, 1.5))
				var gap := _bear.distance()
				var chick_from := _game.chick.position
				var bear_from := _bear.character.position
				var away := bear_from.direction_to(chick_from)
				for _i in 45:
					_game.chick.energy.value = energy
					_game.tick(TICK, away)
				var ran := _game.chick.position.distance_to(chick_from)
				var chased := _bear.character.position.distance_to(bear_from)
				assert_float(_bear.distance()).is_greater(gap)
				assert_float(chased / ran).is_equal_approx(shares[id], 0.03)


func test_thicket_and_edge_of_the_forest_hide_the_chick() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		var shelters: Array[Vector2] = [EDGE]
		for i in 6:
			shelters.append(_game.map.places[StringName("burrow_%d" % (i + 1))])
		for shelter in shelters:
			_start_chase()
			_game._appear_at(shelter)
			GameFixture.run(_game, 0.1)
			assert_str(String(_bear.phase)).is_equal("searching")
			assert_bool(_bear.is_hunting()).is_false()
			assert_str(String(_bear.character.icon())).is_equal("sleep")
			assert_float(_wait_for([&"returning"])).is_less(2.0)
			assert_float(_wait_for([&"sleeping"])).is_less(10.0)
			assert_vector(_bear.character.position).is_equal_approx(DEN, Vector2(0.05, 0.05))
			assert_str(String(_bear.character.action())).is_equal("sleep")


func test_bear_gives_up_after_twelve_seconds_or_ten_meters() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_start_chase()
		_game._appear_at(DEN + Vector2(-9.5, 1.5))
		_game.tick(TICK)
		assert_str(String(_bear.phase)).is_equal("chasing")
		_game._appear_at(DEN + Vector2(-10.4, 1.5))
		_game.tick(TICK)
		assert_str(String(_bear.phase)).is_equal("searching")
		_start_chase()
		# Kuřátko je pořád kousek před ním.
		var seconds := 0.0
		while _bear.is_hunting() and seconds < 20.0:
			var side := Vector2.from_angle(seconds)
			_game.chick.position = _bear.character.position + side * 4.0
			_game.tick(TICK)
			seconds += TICK
		assert_float(seconds).is_equal_approx(12.0, 0.2)
		_game._appear_at(EDGE)
		_wait_for([&"sleeping"])
		assert_vector(_bear.character.position).is_equal_approx(DEN, Vector2(0.05, 0.05))


func test_swipe_takes_one_heart_after_half_a_second_and_throws_three_meters() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_start_chase()
		_wait_for([&"swiping"])
		assert_str(String(_bear.character.action())).is_equal("swipe")
		assert_int(_game.chick.hearts.value).is_equal(3)
		var gap := _bear.distance()
		assert_float(_wait_for([&"standing"])).is_equal_approx(0.5, 0.07)
		assert_int(_game.chick.hearts.value).is_equal(2)
		assert_array(_seen).contains([&"clawed", &"heart_lost"])
		GameFixture.run(_game, 1.2)
		assert_float(_bear.distance() - gap).is_equal_approx(3.0, 0.15)
		var stood := _bear.character.position
		assert_float(1.2 + _wait_for([&"chasing"])).is_equal_approx(2.0, 0.1)
		assert_vector(_bear.character.position).is_equal(stood)


func test_night_or_exhaustion_ends_the_chase() -> void:
	for id in CHICKS:
		for is_tired: bool in [false, true]:
			_enter_bear_forest(id)
			_start_chase()
			GameFixture.run(_game, 0.5, Vector2.LEFT)
			if is_tired:
				_game.chick.energy.value = 0.0
			else:
				_game.clock.time = DayClock.NIGHT
			_game.tick(TICK)
			assert_bool(_game.is_sleeping()).is_true()
			assert_bool(_bear.is_hunting()).is_false()
			GameFixture.run(_game, 1.9)
			# Za tmy už leží, ráno se nikam nepřenese.
			assert_vector(_bear.character.position).is_equal(DEN)
			while _game.is_sleeping():
				_game.tick(TICK)
			assert_int(_game.clock.day).is_equal(2)
			assert_int(_game.chick.hearts.value).is_equal(3)
			assert_str(String(_bear.phase)).is_equal("sleeping")
			assert_float(_wait_for([&"stirring"])).is_greater(2.3)


func test_bear_goes_only_after_the_players_chick() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_start_chase(Vector2(-4.0, 1.5))
		var friend := _game.friend.chick
		# Druhé kuřátko má medvěd přímo před čumákem, hráčovo utíká.
		friend.position = _bear.character.position + Vector2(-2.0, 0)
		for _i in 90:
			_game.tick(TICK, Vector2.LEFT)
			var ahead := _bear.character.facing.dot(_bear.offset().normalized())
			assert_float(ahead).is_less(-0.8)
		assert_str(String(_bear.phase)).is_equal("chasing")
		assert_int(friend.hearts.value).is_equal(3)
		assert_array(_seen).not_contains([&"bear_swung", &"clawed", &"heart_lost"])


## Kuřátko přijde o poslední srdíčko.
func _get_defeated() -> void:
	_game.chick.hearts.value = 1
	_start_chase()
	for _i in 300:
		if _game.is_defeated():
			return
		_game.tick(TICK)


func test_after_the_last_heart_the_chick_is_back_at_the_edge_and_the_bear_sleeps() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_game.clock.time = 0.4
		_get_defeated()
		assert_bool(_game.is_defeated()).is_true()
		assert_int(_game.chick.hearts.value).is_equal(0)
		GameFixture.run(_game, 2.3)
		assert_float(_game.defeat_shade()).is_greater(0.9)
		GameFixture.run(_game, 0.4)
		assert_bool(_game.is_defeated()).is_false()
		assert_vector(_game.chick.position).is_equal(EDGE)
		assert_int(_game.chick.hearts.value).is_equal(3)
		assert_vector(_bear.character.position).is_equal(DEN)
		assert_str(String(_bear.phase)).is_equal("sleeping")
		assert_int(_game.clock.day).is_equal(1)
		assert_float(_game.friend.chick.position.distance_to(EDGE)).is_less(2.5)
		# Na kraji lesa je klid, i když hráč hned někam běží.
		_seen.clear()
		GameFixture.run(_game, 3.0, Vector2.RIGHT)
		assert_array(_seen).not_contains([&"bear_woke"])


func test_defeat_takes_only_what_was_done_in_the_dark_forest() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		_game._appear_at(_game.map.places[&"feather"] + Vector2(0, 1.5))
		GameFixture.run(_game, 3.0)
		_game.chick.remember(FallenLog.TRIED)
		assert_array(_game.chick.things).contains([&"feather"])
		_get_defeated()
		GameFixture.run(_game, 3.0)
		assert_bool(_game.is_defeated()).is_false()
		assert_array(_game.chick.things).contains([&"whistle"]).not_contains([&"feather"])
		assert_array(_game.chick.deeds).not_contains([&"feather_found", &"log_tried"])
		assert_bool((_game.level as BearLevel).has_feather()).is_false()
		assert_bool(_game.friend.is_out()).is_true()
		for deed: StringName in [
			&"mouse_free", &"branch_cut", &"wolf_fed", &"trap_open", &"wolf_free"
		]:
			assert_bool(_game.chick.deeds.has(deed)).override_failure_message(deed).is_true()
