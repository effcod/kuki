extends MainButtonSuite
## Skok vedle nabídky, v běhu a u leknínů (docs/specs/042-main-button.md). Zbytek je
## ve spec_042_test.gd, vlastní soubor je kvůli délce, viz verify.sh.

const SHORE := Vector2(9.2, 0.1)
const PATH := Vector2(-4, -0.4)


## Při záběru se neskáče, tam platí každé klepnutí jako škubnutí prutem.
func test_the_chick_can_jump_at_every_place() -> void:
	for place: Array in Offers.PLACES:
		for way: String in ["Shift", "malé tlačítko"]:
			var name: StringName = place[1]
			if place[2] == &"bite":
				continue
			var map: StringName = place[0]
			_open(map)
			_set_up(name)
			var message := "%s, %s" % [name, way]
			(
				assert_bool(_controls().small_action() == Controls.JUMP)
				. override_failure_message(message)
				. is_true()
			)
			_settle_small()
			_press_main_by(way)
			var is_jumping := _chick().leap.is_airborne()
			assert_bool(is_jumping).override_failure_message(message).is_true()
			var started := String(_game._actions._doing)
			assert_str(started).override_failure_message(message).is_empty()


## Kdo ve skoku za chůze uvidí na tlačítku hrabání a zmáčkne ho, dopadne tam a hrabe, i když
## dál drží směr a skok by ho nesl přes záhon.
func test_activity_pressed_in_a_moving_jump_is_always_done() -> void:
	var pressed := 0
	for id in CHICKS:
		_open(&"meadow", id)
		var garden := FoodFixture.grass(_game)
		FoodFixture.garden(_game, garden)
		for skill: float in [0.0, 1.0]:
			for i in 24:
				_chick().brain.stop()
				_chick().leap.land()
				_chick().leap.jump_skill = skill
				_chick().energy.value = 1.0
				# Přes okraj, aby ho skok mohl přenést na druhou stranu.
				_put(garden + Vector2(-1.1 - i * 0.1, 0.75), Vector2.RIGHT)
				_main._show_ui(TICK)
				_controls()._process(TICK)
				_press(KEY_SHIFT)
				_key(KEY_RIGHT, true)
				while _chick().leap.is_airborne() and _controls()._shown_main != &"dig":
					_step()
				if _chick().leap.is_airborne():
					pressed += 1
					_press(KEY_SPACE)
					var late := _wait_until_done(&"dig", Vector2.RIGHT)
					var message := "%s, trénink %s, začátek %d: %s" % [id, skill, i, late]
					assert_str(late).override_failure_message(message).is_empty()
				_key(KEY_RIGHT, false)
	assert_int(pressed).is_greater(30)


func test_small_jump_is_there_only_next_to_an_activity() -> void:
	_open(&"meadow")
	_put(PATH)
	_step(0.5)
	assert_str(String(_controls().small_action())).is_empty()
	assert_float(_controls()._small_size).is_equal(0.0)
	_tap(_controls().small_center())
	assert_bool(_chick().leap.is_airborne()).is_false()
	_set_up(&"food_log")
	_step(0.5)
	assert_float(_controls()._small_size).is_equal(1.0)
	# Kdo na něj sáhne, zrovna když mizí, taky skočí.
	_put(PATH)
	_step()
	assert_float(_controls()._small_size).is_between(0.1, 0.9)
	_tap(_controls().small_center())
	assert_bool(_chick().leap.is_airborne()).is_true()


## Z rozběhu kuřátko vzlétne hlavním tlačítkem, malým i Shiftem, u záhonu i mimo něj.
func test_running_chick_flies_by_every_jump_button() -> void:
	for way: String in ["mezerník", "velké tlačítko", "Shift", "malé tlačítko"]:
		var is_by_garden := way in ["Shift", "malé tlačítko"]
		_open(&"meadow")
		if is_by_garden:
			FoodFixture.garden(_game, Vector2(-0.5, 5))
		_put(Vector2(-4.9, 5.0) if is_by_garden else MEADOW, Vector2.RIGHT)
		_key(KEY_RIGHT, true)
		for _i in 60:
			if _controls().jump_icon == &"fly":
				break
			_step()
		if is_by_garden:
			# Doběhne až k záhonu, na velkém je hrabání.
			_wait_for(&"dig")
		assert_str(String(_controls().jump_icon)).override_failure_message(way).is_equal("fly")
		_settle_small()
		_press_main_by(way)
		_key(KEY_RIGHT, false)
		assert_array(_seen).override_failure_message(way).contains([&"took_off"])
		# Za letu nad hlínou se hrabat nedá, na tlačítku jsou křídla.
		_step()
		assert_str(String(_controls()._shown_main)).override_failure_message(way).is_equal("fly")


## Kde se skáče na určité místo, je na velkém tlačítku skok, i kdyby se tam dalo hrabat.
func test_jump_has_the_big_button_at_the_lily_pads_and_under_the_hive() -> void:
	_open(&"web_meadow")
	_game.level.is_soil_covered = false
	_game.map.soils = PackedVector3Array([Vector3(SHORE.x, SHORE.y, 1.5)])
	_put(SHORE, Vector2.RIGHT)
	_step()
	assert_str(String(_game.context())).is_equal("dig")
	assert_str(String(_controls()._shown_main)).is_equal("jump")
	_press(KEY_SPACE)
	assert_array(_seen).contains([&"jumped"])
	_step(1.5)
	# Kdo se od leknínů otočí, může hrabat.
	_put(SHORE, Vector2.LEFT)
	_step()
	assert_str(String(_controls()._shown_main)).is_equal("dig")
	_open(&"bear_forest")
	_chick().things = [&"whistle"]
	_chick().remember(FallenLog.TRIED)
	_game.map.soils = PackedVector3Array([Vector3(12.2, 6.0, 1.5)])
	for is_bear_up: bool in [false, true]:
		if is_bear_up:
			(_game.level as BearLevel).bear.hold()
		_put(_game.map.places[&"hive"] + Vector2(0.4, 0.4))
		_step()
		assert_str(String(_game.context())).is_equal("dig")
		assert_str(String(_controls()._shown_main)).is_equal("jump")
		_seen.clear()
		_tap(_controls().main_center())
		assert_array(_seen).contains([&"jumped"])
		_step(1.5)


## Co bylo na tlačítku při stisku, to se stane hned po dopadu nebo až kuřátko dodělá, co dělá.
func test_early_press_happens_as_soon_as_it_can() -> void:
	_open(&"meadow")
	_set_up(&"food_log")
	_press(KEY_SHIFT)
	_step(0.1)
	assert_str(String(_controls()._shown_main)).is_equal("dig")
	_press(KEY_SPACE)
	_step(1.0)
	assert_array(_seen).contains([&"jumped", &"landed"])
	assert_str(String(_doing())).is_equal("dig")
	# Druhé ťuknutí při hrabání nic nepřidá, skok počká.
	_press(KEY_SPACE)
	assert_str(String(_game._actions._pressed)).is_empty()
	_step(3.0)
	_put(MEADOW)
	_seen.clear()
	_step()
	_press(KEY_H)
	_press(KEY_SPACE)
	assert_array(_seen).is_equal([&"petted"])
	_step(1.5)
	assert_array(_seen).contains([&"jumped"])
	_set_up(&"nest")
	_step(2.0)
	_press(KEY_H)
	assert_bool(_chick().brain.is_holding()).is_true()
	assert_str(String(_controls()._shown_main)).is_equal("sleep")
	_press(KEY_SPACE)
	_step(1.5)
	assert_bool(_game.is_sleeping()).is_true()
