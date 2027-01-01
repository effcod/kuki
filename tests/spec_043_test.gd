extends "res://tests/things_suite.gd"
## Řada věcí vlevo a klepání na ně (docs/specs/043-things-in-hand.md).

# --- řada


func test_things_are_in_the_order_the_chick_got_them() -> void:
	_open(&"red", [&"whistle", &"sickle", &"key"])
	assert_array(_main._hud.things).is_equal([&"whistle", &"sickle", &"key"])
	assert_array(_main._controls.things).is_equal([&"whistle", &"sickle", &"key"])
	_chick().carrying = &"stick"
	_step()
	assert_array(_main._hud.things).is_equal([&"whistle", &"sickle", &"key", &"stick"])
	_chick().carrying = &"water"
	_step()
	assert_array(_main._hud.things).is_equal([&"whistle", &"sickle", &"key"])


func test_seven_things_fit_below_each_other_and_two_more_beside() -> void:
	for i in PLACES.size():
		assert_vector(ThingColumn.place(i)).is_equal(PLACES[i])
		var column := ThingColumn.new()
		column.tick(NINE.slice(0, i), false, TICK)
		assert_str(String(column.thing_at(PLACES[i]))).is_empty()
		column.tick(NINE, false, TICK)
		assert_str(String(column.thing_at(PLACES[i]))).is_equal(String(NINE[i]))
	assert_that(ThingColumn.touch_area(PLACES[1])).is_equal(Rect2(0, 172, 98, 80))
	assert_that(ThingColumn.touch_area(PLACES[8])).is_equal(Rect2(98, 172, 84, 80))


func test_stick_keeps_its_place_when_other_things_come_and_go() -> void:
	_open(&"red", [&"sickle", &"key"])
	_chick().carrying = &"stick"
	_chick().things.append(&"rod")
	assert_array(_chick().belongings()).is_equal([&"sickle", &"key", &"stick", &"rod"])
	_chick().things.erase(&"sickle")
	assert_array(_chick().belongings()).is_equal([&"key", &"stick", &"rod"])
	_chick().carrying = &""
	assert_array(_chick().belongings()).is_equal([&"key", &"rod"])
	_chick().carrying = &"stick"
	assert_array(_chick().belongings()).is_equal([&"key", &"rod", &"stick"])


## Ani zvýrazněné věci se ničeho nedotknou a bublina s šipkou se k nim nepřitiskne.
func test_nine_things_cover_nothing_on_both_screens() -> void:
	for screen: Vector2 in [Vector2(1280, 720), Vector2(1600, 720)]:
		var hud: Hud = auto_free(Hud.new())
		var controls: Controls = auto_free(Controls.new())
		var hint: WalkHint = auto_free(WalkHint.new())
		for part: Control in [hud, controls, hint]:
			part.size = screen
		hud.shows_hearts = true
		hud.most_hearts = 3
		controls.offers_peep = true
		var others := hud.taken() + controls.taken() + [hint.area()]
		assert_int(others.size()).is_equal(7)
		hud.things = NINE
		for i in NINE.size():
			var thing := Rect2(PLACES[i], Vector2.ZERO).grow(40.0)
			assert_bool(Rect2(Vector2.ZERO, screen).encloses(thing)).is_true()
			for other: Rect2 in others:
				(
					assert_bool(other.intersects(thing))
					. override_failure_message("%d a %s" % [i, other])
					. is_false()
				)
			for j in i:
				assert_float(PLACES[i].distance_to(PLACES[j])).is_greater_equal(80.0)
			var bubble := HeadIcon.beside(PLACES[i], hud.taken(), screen, 72.0, 76.0)
			assert_bool(thing.intersects(Rect2(bubble, Vector2.ZERO).grow(71.0))).is_false()


func test_free_space_below_the_things_stays_free() -> void:
	var hud: Hud = auto_free(Hud.new())
	hud.things = [&"key", &"rod"]
	for area in hud.taken():
		assert_bool(area.has_point(Vector2(56, 260))).is_false()
	assert_bool(hud.taken()[-1].has_point(Vector2(56, 212))).is_true()


## Bublina pod věcmi by vypadala jako další věc. Koho ale věci nezakrývají, ten je dál vidět.
func test_bubble_never_stands_below_the_things() -> void:
	_open(&"red", [&"key", &"rod"], &"wolf_forest")
	_check_bubbles_right_of(96.0)
	assert_bool(_main._hud.taken()[-1].has_point(Vector2(56, 300))).is_false()


func test_bubble_never_stands_below_the_second_column() -> void:
	_open(&"red", NINE, &"wolf_forest")
	_check_bubbles_right_of(180.0)


## Kuřátko projde okolí vlka a jeho bublina u levého okraje je vždy až za věcmi.
func _check_bubbles_right_of(edge: float) -> void:
	var level := _game.level as ForestLevel
	var seen := 0
	for x in 24:
		for y in 16:
			_chick().position = level.wolf.character.position + Vector2(x * 0.5, y * 0.5 - 4.0)
			_main._chick.position = Vector3(_chick().position.x, 0, _chick().position.y)
			_main._camera.jump_to(_chick().position)
			_main._show_ui(1.0)
			for icon: HeadIcon in _main._animal_icons.get_children():
				if icon.visible and icon.position.x < 300.0:
					seen += 1
					assert_float(icon.position.x).is_greater_equal(edge + 45.0)
	assert_int(seen).is_greater(20)


# --- píšťalka, kterou hráč potřebuje


func test_whistle_in_the_column_beats_when_it_is_needed() -> void:
	_open(&"red", [&"key", &"whistle"])
	assert_str(String(_column().hinted)).is_equal("whistle")
	_tap(1)
	_step()
	assert_str(String(_column().hinted)).is_empty()
	# V levelu 4 ji příběh chce zase. Kde ji nabízí velké tlačítko, pulzuje jen to.
	_main._controls.hints_whistle = true
	_main._controls.action_icon = &""
	assert_bool(_main._controls.is_whistle_hinted()).is_true()
	assert_bool(_main._controls.is_main_hinted()).is_false()
	_main._controls.action_icon = &"whistle"
	assert_bool(_main._controls.is_whistle_hinted()).is_false()
	assert_bool(_main._controls.is_main_hinted()).is_true()


## Samostatné tlačítko píšťalka nemá, v levelu 4 proto musí pulzovat mezi věcmi.
func test_whistle_in_the_column_beats_in_level_four_until_the_wolf_is_called() -> void:
	for id in CHICKS:
		_open(id, [])
		BearLevel.prepare(_chick())
		_chick().things.assign([&"key", &"whistle"])
		_chick().remember(FreeWolf.CALLED)
		_game.visit(&"bear_forest")
		_main._show_map()
		_step()
		assert_str(String(_column().hinted)).is_empty()
		_chick().remember(FallenLog.TRIED)
		_step()
		assert_str(String(_column().hinted)).is_equal("whistle")
		assert_bool(_main._controls.is_main_hinted()).is_false()
		var there := _chick().position
		_game._appear_at(_game.map.places[&"log"] + Vector2(0, 1.2))
		_step()
		assert_str(String(_main._controls.action_icon)).is_equal("whistle")
		assert_str(String(_column().hinted)).is_empty()
		assert_bool(_main._controls.is_main_hinted()).is_true()
		_game._appear_at(there)
		_step()
		assert_str(String(_column().hinted)).is_equal("whistle")
		_tap(1)
		_step(0.5)
		assert_array(_seen).contains([&"whistled"])
		assert_str(String(_column().hinted)).is_empty()


func test_whistle_in_the_column_beats_when_the_advice_wants_it() -> void:
	_open(&"red", [&"key", &"whistle"])
	_chick().remember(FreeWolf.CALLED)
	_step()
	assert_str(String(_column().hinted)).is_empty()
	for kind: StringName in [&"call", &"haul"]:
		_game.advice.step = NextStep.new(kind, _chick().position, &"whistle")
		_main._show_ui()
		assert_str(String(_column().hinted)).is_equal("whistle")
		assert_bool(_main._controls.is_main_hinted()).is_false()
		_game.advice.step = null
		_main._show_ui()
		assert_str(String(_column().hinted)).is_empty()


# --- prst


func test_sliding_finger_is_still_a_tap() -> void:
	_open(&"red", [&"sickle", &"key"])
	var from := _chick().position
	_touch(PLACES[1], true)
	_step(0.3)
	assert_str(String(_column().touched)).is_equal("key")
	_drag(PLACES[1] + Vector2(44, 0))
	_step(0.3)
	_touch(PLACES[1] + Vector2(44, 0), false)
	_step()
	_is(&"key")
	assert_vector(_chick().position).is_equal(from)
	assert_array(_seen).not_contains([&"jumped", &"petted"])


func test_pulling_from_a_thing_walks() -> void:
	_open(&"red", [&"sickle", &"key"])
	var from := _chick().position
	_touch(PLACES[1], true)
	_drag(PLACES[1] + Vector2(46, 0))
	_step(0.5)
	assert_float(_chick().position.x).is_greater(from.x + 0.3)
	_touch(PLACES[1] + Vector2(46, 0), false)
	_step()
	_is(&"")
	assert_vector(_main._controls.direction()).is_equal(Vector2.ZERO)


func test_other_finger_takes_a_thing_while_the_chick_walks() -> void:
	_open(&"red", [&"sickle", &"key"])
	var from := _chick().position
	_touch(Vector2(330, 480), true, 0)
	_drag(Vector2(400, 480), 0)
	_step(0.3)
	_tap(0)
	_step(0.3)
	_is(&"sickle")
	assert_bool(_chick().walking).is_true()
	assert_float(_chick().position.x).is_greater(from.x + 0.5)
	_touch(Vector2(400, 480), false, 0)


## Druhý prst, který z věci táhne, prvnímu směr nevezme.
func test_pulling_from_a_thing_does_not_steer_a_walking_chick() -> void:
	_open(&"red", [&"sickle", &"key"])
	_touch(Vector2(330, 480), true, 0)
	_drag(Vector2(420, 480), 0)
	_touch(PLACES[1], true, 1)
	_drag(PLACES[1] + Vector2(0, 90), 1)
	_step()
	assert_vector(_main._controls.direction()).is_equal(Vector2.RIGHT)
	_touch(PLACES[1] + Vector2(0, 90), false, 1)
	_is(&"")
	assert_vector(_main._controls.direction()).is_equal(Vector2.RIGHT)
	_touch(Vector2(420, 480), false, 0)


## Prst zůstal na píšťalce a mezitím se stalo něco, po čem už zvednutí není klepnutí.
func test_lifted_finger_is_not_a_tap_after_an_interruption() -> void:
	var interruptions: Dictionary[String, Callable] = {
		"tma": _be_dark,
		"ryby": _fish_for_a_while,
		"jiné okno":
		func() -> void: _main._controls.notification(NOTIFICATION_APPLICATION_FOCUS_OUT),
		"obrazovka konce": func() -> void: _main._open_end(),
	}
	for what in interruptions:
		_open(&"red", [&"key", &"whistle"])
		_touch(PLACES[1], true)
		interruptions[what].call()
		_touch(PLACES[1], false)
		_is(&"", what)
		assert_array(_seen).override_failure_message(what).not_contains([&"whistled"])
		if _main._end:
			_main._close_end()
			await await_idle_frame()
		_step()
		_tap(1)
		_is(&"whistle", what)


func _be_dark() -> void:
	_main._passage.is_dark = true
	_step()
	assert_bool(_main._passage.is_dark).is_false()


func _fish_for_a_while() -> void:
	_chick().brain.start(Intent.new(&"fish", 99, 100.0))
	_chick().brain.current.is_tapped = true
	_main._show_ui()
	assert_bool(_main._controls.wants_taps).is_true()
	_chick().brain.stop()
	_main._show_ui()
	assert_bool(_main._controls.wants_taps).is_false()
