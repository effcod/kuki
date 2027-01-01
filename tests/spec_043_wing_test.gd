extends "res://tests/things_suite.gd"
## Věc v křídle: co s ní kuřátko dělá, kdy to nejde a co zůstane (docs/specs/043-things-in-hand.md).

# --- do křídla a zpátky


func test_tap_takes_the_thing_and_the_second_one_hides_it() -> void:
	for id in CHICKS:
		_open(id, [&"sickle", &"key", &"rod"])
		_is(&"")
		_tap(1)
		_step(0.3)
		_is(&"key")
		assert_str(String(_in_wing())).is_equal("key")
		assert_str(String(_column().held)).is_equal("key")
		_tap(2)
		_step(0.3)
		assert_str(String(_in_wing())).is_equal("rod")
		assert_str(String(_column().held)).is_equal("rod")
		_tap(2)
		_step(0.3)
		_is(&"")
		assert_str(String(_in_wing())).is_empty()
		assert_str(String(_column().held)).is_empty()
		assert_array(_seen).not_contains([&"jumped", &"petted", &"whistled"])


func test_digits_do_the_same_as_taps() -> void:
	_open(&"red", NINE)
	for i in 9:
		_press(KEY_1 + i as Key)
		_is(NINE[i])
		_press(KEY_KP_1 + i as Key)
		_is(&"")
	_open(&"red", [&"sickle", &"key"])
	_press(KEY_3)
	_press(KEY_0)
	_is(&"")


func test_every_tap_on_the_whistle_whistles_and_the_second_puts_it_away() -> void:
	for id in CHICKS:
		_open(id, [&"key", &"whistle"])
		_tap(1)
		_step(0.5)
		assert_int(_seen.count(&"whistled")).is_equal(1)
		assert_bool(_main._chick._whistle.visible).is_true()
		assert_str(String(_in_wing())).is_empty()
		_step(0.5)
		assert_bool(_main._chick._whistle.visible).is_false()
		assert_str(String(_in_wing())).is_equal("whistle")
		_tap(1)
		_step(0.5)
		assert_int(_seen.count(&"whistled")).is_equal(2)
		assert_bool(_main._chick._whistle.visible).is_true()
		_step(0.5)
		_is(&"")
		assert_str(String(_in_wing())).is_empty()


func test_key_p_whistles_and_leaves_the_wing_alone() -> void:
	_open(&"red", [&"key", &"whistle"])
	_tap(0)
	_press(KEY_P)
	_step(0.5)
	assert_int(_seen.count(&"whistled")).is_equal(1)
	assert_bool(_main._chick._whistle.visible).is_true()
	_step(0.5)
	_is(&"key")
	assert_str(String(_in_wing())).is_equal("key")


# --- co s ní dělá kuřátko


func test_thing_in_the_wing_does_not_spoil_activities() -> void:
	for id in CHICKS:
		_open(id, [&"key"])
		_tap(0)
		var body := _main._chick
		for action: StringName in [
			&"dig",
			&"push",
			&"cut",
			&"fish",
			&"open",
			&"eat",
			&"drink",
			&"pour",
			&"take",
			&"give",
			&"knock",
			&"throw",
			&"sleep",
			&"cry"
		]:
			_chick().brain.start(Intent.new(action, 99, 100.0))
			body.refresh(_chick(), TICK, body.position)
			assert_str(String(_in_wing())).override_failure_message(action).is_empty()
			assert_bool(body._rod.visible).is_equal(action == &"fish")
			assert_bool(body._key.visible).is_equal(action == &"open")
			_chick().brain.stop()
			body.refresh(_chick(), TICK, body.position)
			assert_str(String(_in_wing())).is_equal("key")
		_chick().position = _game.map.food_logs[0] + Vector2(0, 0.95)
		_step()
		_press(KEY_SPACE)
		_step(0.5)
		assert_str(String(_main._chick._action)).is_equal("dig")
		assert_str(String(_in_wing())).is_empty()
		_is(&"key")


func test_thing_stays_in_the_wing_while_the_chick_shows_the_way() -> void:
	_open(&"red", [&"key"])
	_tap(0)
	_chick().brain.start(Intent.new(Advice.POSE, Advice.PRIORITY, Advice.SECONDS))
	_step(0.3)
	assert_bool(_chick().is_showing()).is_true()
	assert_str(String(_in_wing())).is_equal("key")


func test_fish_and_stick_are_never_in_two_places() -> void:
	for id in CHICKS:
		_open(id, [&"fish"])
		var body := _main._chick
		assert_bool(body._fish.visible).is_true()
		_tap(0)
		_step()
		assert_bool(body._fish.visible).is_false()
		assert_str(String(_in_wing())).is_equal("fish")
		_tap(0)
		_step()
		assert_bool(body._fish.visible).is_true()
		assert_str(String(_in_wing())).is_empty()
		_chick().things.clear()
		_chick().carrying = &"stick"
		_step()
		assert_bool(body._stick.visible).is_true()
		_tap(0)
		_step()
		assert_bool(body._stick.visible).is_false()
		assert_str(String(_in_wing())).is_equal("stick")
		assert_str(String(_chick().carrying)).is_equal("stick")


# --- kdy to nejde


func test_tap_on_a_thing_belongs_to_the_float_while_fishing() -> void:
	_open(&"red", [&"key", &"rod"], &"wolf_forest")
	var heard: Array[Vector2] = []
	_main._controls.tapped.connect(func(at: Vector2) -> void: heard.append(at))
	_chick().brain.start(Intent.new(&"fish", 99, 100.0))
	_chick().brain.current.is_tapped = true
	_main._show_ui(TICK)
	assert_bool(_main._controls.wants_taps).is_true()
	_tap(0)
	_press(KEY_1)
	assert_int(heard.size()).is_equal(1)
	_is(&"")


func test_things_wait_while_the_chick_sleeps_or_cries() -> void:
	for id in CHICKS:
		_open(id, [&"key", &"whistle"], &"wolf_forest")
		_tap(0)
		_step()
		GameFixture.fall_asleep(_game)
		_step()
		assert_bool(_game.is_sleeping()).is_true()
		assert_str(String(_in_wing())).is_empty()
		for i: int in [0, 1]:
			_tap(i)
			_press(KEY_1 + i as Key)
		assert_array(_seen).not_contains([&"whistled"])
		while _game.is_sleeping():
			_step()
		_step(0.3)
		_is(&"key")
		for _i in _chick().hearts.value:
			_game._hurt(_chick().position + Vector2(0, 1), 1.0)
		assert_bool(_game.is_defeated()).is_true()
		for i: int in [0, 1]:
			_tap(i)
		assert_array(_seen).not_contains([&"whistled"])
		_is(&"key")
		while _game.is_defeated():
			_step()
		_is(&"key" if _chick().things.has(&"key") else &"")


func test_things_wait_while_the_story_leads() -> void:
	_open(&"red", [&"key", &"whistle"])
	_game.hatch()
	_tap(0)
	_press(KEY_2)
	_is(&"")
	assert_array(_seen).not_contains([&"whistled"])


func test_wings_are_empty_in_the_finale() -> void:
	_open(&"red", [&"whistle"])
	_tap(0)
	_step()
	_is(&"whistle")
	_game._begin_finale()
	_is(&"")
	_step()
	_press(KEY_1)
	_is(&"")


# --- co zůstane


func test_thing_stays_in_the_wing_on_another_map_and_after_a_visit_to_the_menu() -> void:
	_start(&"red", GameFixture.save_path())
	_chick().things.assign([&"key", &"sickle"])
	_step()
	_press(KEY_2)
	_game.visit(&"web_meadow")
	_main._show_map()
	_step(0.3)
	_is(&"sickle")
	assert_str(String(_in_wing())).is_equal("sickle")
	_main.leave_to_menu()
	_start(&"red", GameFixture.save_path())
	_step(0.3)
	assert_str(String(_in_wing())).is_equal("sickle")
	assert_bool(_column().is_flying(&"key")).is_false()
	# Po zavření hry se křídla vyprázdní, pořadí věcí zůstane.
	_game._save()
	Main._paused.clear()
	_start(&"red", GameFixture.save_path())
	_step()
	assert_array(_main._hud.things).is_equal([&"key", &"sickle"])
	assert_bool(_column().is_flying(&"key")).is_false()
	_is(&"")
