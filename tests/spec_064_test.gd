extends MainButtonSuite
## Mávnutí za letu (docs/specs/064-wing-flap.md). Co delší let na mapách přeskočí, je
## ve spec_064_maps_test.gd.

const WEST_BANK := Vector2(9.0, 0.1)
const LONGEST := 6.0


## Odkud se na louce dá letět doprava, aniž by se o něco zavadilo.
## Dál od trsu, u něj by mezerník hrabal.
func _take_off(skill: float, feathers: int, by: Callable = _press.bind(KEY_SPACE)) -> void:
	_chick().leap.land()
	_chick().brain.stop()
	_chick().energy.value = 1.0
	_chick().leap.flight_skill = skill
	_chick().leap.feathers = feathers
	_put(Vector2(-4.0, 1.4), Vector2.RIGHT)
	# Na tlačítku ještě může být, co se nabízelo na místě, kam kuřátko doletělo minule.
	_step()
	_chick().leap.running = 10.0
	_seen.clear()
	by.call()


## Doletí a po každém z daných kroků zmáčkne skok. Vrátí, jak daleko a jak vysoko se dostalo.
func _fly(presses: Array[int]) -> Vector2:
	var from := _chick().position
	var top := 0.0
	for i in roundi(LONGEST / TICK):
		if not _chick().leap.is_airborne():
			return Vector2(from.distance_to(_chick().position), top)
		if presses.has(i):
			_press(KEY_SPACE)
		_step()
		top = maxf(top, _chick().leap.height)
	fail("Ani za %s s nedopadlo" % LONGEST)
	return Vector2.ZERO


func _flown(skill: float, feathers: int, presses: Array[int]) -> Vector2:
	_take_off(skill, feathers)
	return _fly(presses)


func test_flap_carries_up_or_forward() -> void:
	_open(&"meadow")
	for skill: float in [0.0, 1.0]:
		_take_off(skill, 1)
		var last := roundi(_chick().leap.flight_seconds() / TICK) - 2
		var plain := _flown(skill, 0, [])
		var early := _flown(skill, 1, [7])
		var late := _flown(skill, 1, [last])
		# Na začátku výš, na konci dál, nejvýš o dva metry.
		assert_float(early.y).is_greater(plain.y + 0.3)
		assert_float(late.y).is_between(plain.y - 0.01, plain.y + 0.01)
		assert_float(early.x - plain.x).is_between(1.2, 1.8)
		assert_float(late.x - plain.x).is_between(1.8, Tuning.FLAP_DISTANCE + 0.2)
		assert_int(_seen.count(&"flapped")).is_equal(1)
		assert_float(_chick().energy.value).is_greater(0.9)


func test_there_are_as_many_flaps_as_feathers_and_landing_gives_them_back() -> void:
	_open(&"meadow")
	var plain := _flown(1.0, 0, [])
	# Bez pírek stisk nezmění nic.
	assert_vector(_flown(1.0, 0, [7, 20, 40])).is_equal(plain)
	assert_array(_seen).not_contains([&"flapped"])
	for _flight in 2:
		_flown(1.0, 2, [20, 40, 60])
		assert_int(_seen.count(&"flapped")).is_equal(2)
		assert_int(_chick().leap.flaps_left()).is_equal(2)
	# Dvojí stisk nespálí dvě a hned při vzletu žádné.
	_flown(1.0, 2, [1, 30, 32])
	assert_int(_seen.count(&"flapped")).is_equal(1)
	# Stisk v posledním kroku před dopadem ještě platí a kuřátko pak zase chodí.
	_take_off(1.0, 1)
	while _chick().leap.seconds_left() > TICK * 1.5:
		_step()
	_press(KEY_SPACE)
	_fly([])
	assert_int(_seen.count(&"flapped")).is_equal(1)
	var stands := _chick().position
	_key(KEY_RIGHT, true)
	_step(0.5)
	assert_float(_chick().position.distance_to(stands)).is_greater(0.5)


## Všemi tlačítky, kterými se skáče. Držená klávesa mávne jednou a je to vidět.
func test_every_jump_button_flaps_and_it_shows() -> void:
	for way: String in ["mezerník", "velké tlačítko", "Shift"]:
		_open(&"meadow")
		_take_off(1.0, 2)
		_step(0.5)
		var feathers := _pictures()
		_press_main_by(way)
		assert_array(_seen).override_failure_message(way).contains([&"flapped"])
		assert_int(_pictures() - feathers).is_equal(Feathers.SHED)
		_step(0.1)
		assert_float(_main._chick._flap_left).is_greater(0.0)
		_fly([])
		assert_float(_main._chick._flap_left).is_equal(0.0)
	_take_off(1.0, 2, _key.bind(KEY_SPACE, true))
	_step(0.5)
	for _i in 10:
		var held := InputEventKey.new()
		held.physical_keycode = KEY_SPACE
		held.pressed = true
		held.echo = true
		_send(held)
		_step()
	assert_array(_seen).not_contains([&"flapped"])
	# Ťuknutí na zem za letu mávnutí není.
	_tap(_main.get_viewport().get_visible_rect().size * Vector2(0.5, 0.25))
	assert_array(_seen).not_contains([&"flapped"])


## V noci je let poloviční a mávnutí ho už nezvedne, dopředu ale nese stejně.
func test_night_flight_is_low_and_the_flap_goes_only_forward() -> void:
	var tops: Array[float] = []
	var lasts: Array[float] = []
	for is_night: bool in [false, true]:
		for flaps: int in [0, 1]:
			var leap := Leap.new()
			leap.flight_skill = 1.0
			leap.feathers = flaps
			leap.running = 10.0
			leap.start(true, is_night)
			var top := 0.0
			var seconds := 0.0
			while leap.is_airborne():
				if seconds > 0.3:
					leap.flap(4.76, is_night)
				leap.tick(TICK)
				top = maxf(top, leap.height)
				seconds += TICK
			tops.append(top)
			lasts.append(seconds)
	assert_float(tops[2]).is_equal_approx(tops[0] * Tuning.NIGHT_FLIGHT_HEIGHT, 0.01)
	assert_float(tops[3]).is_equal_approx(tops[2], 0.01)
	assert_float(lasts[2]).is_equal_approx(lasts[0], TICK * 1.5)
	assert_float(lasts[3]).is_equal_approx(lasts[1], TICK * 1.5)
	# Jestli je noc, ví hra.
	_open(&"meadow")
	_take_off(
		1.0,
		1,
		func() -> void:
			_game.clock.time = DayClock.NIGHT
			_game.jump()
	)
	assert_float(_chick().leap._rise ** 2 / (2.0 * _chick().leap._pull)).is_equal_approx(0.75, 0.01)
	_chick().leap.tick(0.4)
	_game.jump()
	assert_int(_chick().leap.flaps_left()).is_equal(0)
	var climb := _chick().leap._rise ** 2 / (2.0 * _chick().leap._pull)
	assert_float(_chick().leap.height + climb).is_equal_approx(0.75, 0.01)


## Nad jezerem se mávnout dá, a kdo přesto spadne, toho voda vynese na břeh.
func test_flap_works_over_the_lake() -> void:
	_open(&"web_meadow")
	for feathers: int in [0, 1, 2]:
		_take_off(0.0, feathers)
		_put(WEST_BANK, Vector2.RIGHT)
		_step(0.5)
		_press(KEY_SPACE)
		_step(0.4)
		_press(KEY_SPACE)
		assert_int(_seen.count(&"flapped")).is_equal(feathers)
		_step(LONGEST)
		assert_bool(_game.map.is_dry(_chick().position, _chick().data.radius)).is_true()
		assert_bool(_chick().leap.is_airborne()).is_false()


func _pictures() -> int:
	return _main.find_children("*", "Sprite3D", true, false).size()
