extends "res://tests/finale_view_suite.gd"
## Po vyzvednutí zeleného pírka se příběh uzavře: „Pokračování příště“ a dvě tlačítka (H286).

const TOUCHES: Array[int] = [EndScreen.PLAY, EndScreen.LEAVE]


func _run(seconds: float) -> void:
	for _i in ceili(seconds / STEP):
		_main._process(STEP)


## Kuřátko si vezme pírko ze schránky a fotografie s tátou nad ním zmizí.
func _take_feather(id: StringName) -> void:
	_finish(id)
	_main.game.chick.position = _main.game.meadow.letter.at + Vector2(0, 0.9)
	_run(STEP)
	_main.game.act()
	_run(1.5)
	assert_str(String(_main.game.chick.icon())).is_equal("photo_father")
	assert_object(_main._end).is_null()
	_run(5.0)
	assert_object(_main._end).is_not_null()


## Než se obrazovka objeví celá, tlačítka nic nedělají.
func _wait_for_buttons() -> void:
	_main._end._process(EndScreen.DEAF_FOR)


func _key(code: Key) -> void:
	for is_pressed: bool in [true, false]:
		_hold(code, is_pressed)


func _hold(code: Key, is_pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = is_pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _touch(at: Vector2) -> void:
	for is_pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = _main.get_viewport().get_final_transform() * at
		event.pressed = is_pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _is_left() -> bool:
	return Main._paused.has(Main.chosen)


func test_screen_comes_once_after_the_photo_and_the_game_is_saved_first() -> void:
	for id in CHICKS:
		_take_feather(id)
		assert_bool(_main._ui.visible).is_false()
		var saved := SaveFile.new(GameFixture.save_path()).read()
		assert_array(saved.things).contains([&"feather_green"])
		assert_array(saved.deeds).contains([Letter.TAKEN, Letter.ENDED])
		_wait_for_buttons()
		_key(KEY_ESCAPE)
		_run(3.0)
		assert_object(_main._end).is_null()
		_main.free()
		Main._paused.clear()
		_open(id)
		_run(3.0)
		assert_object(_main._end).is_null()


## Hra zabitá hned po pírku: po načtení se nejdřív rozední, potom kuřátko fotografii ukáže znovu
## a teprve po ní přijde obrazovka. Ani teď víc než jednou.
func test_game_closed_right_after_the_feather_ends_in_peace() -> void:
	for id in CHICKS:
		_finish(id)
		_main.game.chick.position = _main.game.meadow.letter.at + Vector2(0, 0.9)
		_run(STEP)
		_main.game.act()
		_run(1.0)
		_main.free()
		Main._paused.clear()
		_open(id)
		assert_array(_main.game.chick.things).contains([Letter.FEATHER])
		_run(Letter.LOOKS_ROUND - 0.2)
		assert_float(_main._passage.shade).is_equal(0.0)
		assert_object(_main._end).is_null()
		assert_str(String(_main.game.chick.icon())).is_not_equal("photo_father")
		_run(0.5)
		assert_str(String(_main.game.chick.icon())).is_equal("photo_father")
		_run(4.0)
		assert_object(_main._end).is_null()
		_run(1.5)
		assert_object(_main._end).is_not_null()
		assert_int(_main.game.chick.things.count(Letter.FEATHER)).is_equal(1)
		_main.free()
		Main._paused.clear()
		_open(id)
		_run(10.0)
		assert_object(_main._end).is_null()
		_main.free()


## Dokud je obrazovka vidět, hra stojí. Potom se hraje dál od stejné chvíle.
func test_game_waits_and_goes_on_where_it_was() -> void:
	_take_feather(&"rainbow")
	var time := _main.game.clock.time
	var at := _main.game.chick.position
	_run(20.0)
	assert_float(_main.game.clock.time).is_equal(time)
	_touch(_main._end.button_place(EndScreen.PLAY))
	assert_object(_main._end).is_not_null()
	_wait_for_buttons()
	_key(KEY_UP)
	_touch(Vector2(40, 40))
	assert_object(_main._end).is_not_null()
	_touch(_main._end.button_place(EndScreen.PLAY))
	assert_object(_main._end).is_null()
	assert_bool(_is_left()).is_false()
	assert_bool(_main._ui.visible).is_true()
	assert_vector(_main.game.chick.position).is_equal(at)
	_run(1.0)
	assert_float(_main.game.clock.time).is_greater(time)


## Pod obrazovkou se nepípá a kuřátka se sama nebaví. Potom zase ano.
func test_nobody_peeps_or_plays_under_the_screen() -> void:
	for id in CHICKS:
		_take_feather(id)
		var heard: Array[StringName] = []
		_main.game.happened.connect(func(event: WorldEvent) -> void: heard.append(event.kind))
		var bodies: Array[ChickBody] = [_main._chick, _main._company.friend_body()]
		assert_bool(_main.game.is_carefree()).is_true()
		_wait_for_buttons()
		_key(KEY_C)
		_touch(_main._controls.peep_center())
		for _i in ceili(20.0 / STEP):
			_main._process(STEP)
			for body in bodies:
				assert_str(String(body.pastime.doing)).is_empty()
		assert_array(heard).is_empty()
		_key(KEY_ESCAPE)
		# Obrazovka zmizí i se svým vstupem až na konci snímku.
		await get_tree().process_frame
		_run(STEP)
		_key(KEY_C)
		assert_array(heard).contains([&"peeped"])
		_main.free()


## Kdo při příchodu obrazovky zrovna šel, pod ní nešlape na místě. Potom jde dál.
func test_nobody_walks_on_the_spot_under_the_screen() -> void:
	for id in CHICKS:
		_hold(KEY_DOWN, true)
		_take_feather(id)
		var game := _main.game
		var friend := game.friend.chick
		friend.walking = true
		game.wolf.phase = &"coming"
		game.wolf.character.position = game.chick.position + Vector2(9, 0)
		game.wolf.character.brain.start(Intent.new(&"run", FreeWolf.PRIORITY, INF))
		_run(STEP)
		for who: Character in [game.chick, friend, game.wolf.character]:
			assert_str(String(who.action())).is_equal("idle")
		_main._close_end()
		_run(STEP)
		assert_str(String(game.chick.action())).is_equal("walk")
		assert_str(String(game.wolf.character.action())).is_equal("run")
		_hold(KEY_DOWN, false)
		_main.free()


## Kamera ještě dojíždí ke kuřátku. Kruh světla kolem lucerny musí zůstat u ní.
func test_light_stays_round_the_lantern_under_the_screen() -> void:
	_take_feather(&"red")
	_main.game.clock.time = DayClock.NIGHT
	_main._camera.jump_to(_main.game.chick.position + Vector2(3, 0))
	_main._process(STEP)
	_main._process(STEP)
	var at: Vector2 = _main._daylight._with_lamp.get_shader_parameter(&"lamp")
	var lantern := _main._meadow.shining_lantern()
	var expected := _main._camera.unproject_position(lantern.middle())
	assert_vector(at).is_equal_approx(expected, Vector2.ONE)


func test_play_on_by_keys() -> void:
	for keys: Array in [[KEY_ESCAPE], [KEY_ENTER], [KEY_SPACE], [KEY_RIGHT, KEY_LEFT, KEY_ENTER]]:
		_take_feather(&"red")
		_wait_for_buttons()
		for code: Key in keys:
			_key(code)
		assert_object(_main._end).override_failure_message(str(keys)).is_null()
		assert_bool(_is_left()).is_false()
		# Stejný stisk nesmí kuřátko zároveň poslat do vzduchu nebo hrabat.
		assert_str(String(_main.game.chick.action())).is_equal("idle")
		_main.free()


## Dva prsty nebo mezerník s Enterem v jednom snímku: platí první stisk, druhý už nic nedělá.
func test_two_presses_at_once_count_as_one() -> void:
	for second: int in [EndScreen.PLAY, EndScreen.LEAVE]:
		_take_feather(&"red")
		_wait_for_buttons()
		var places: Array[Vector2] = [
			_main._end.button_place(EndScreen.PLAY), _main._end.button_place(second)
		]
		var counter := ErrorCounter.new()
		OS.add_logger(counter)
		for at in places:
			_touch(at)
		_key(KEY_ENTER)
		OS.remove_logger(counter)
		assert_int(counter.count).is_equal(0)
		assert_object(_main._end).is_null()
		assert_bool(_is_left()).is_false()
		_main.free()


func test_back_button_on_the_phone_plays_on_too() -> void:
	_take_feather(&"red")
	_main.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_object(_main._end).is_null()
	assert_bool(_is_left()).is_false()


func test_end_leads_to_the_title_screen_by_touch_and_keys() -> void:
	for by_touch: bool in [true, false]:
		_take_feather(&"red")
		_wait_for_buttons()
		assert_bool(_is_left()).is_false()
		if by_touch:
			_touch(_main._end.button_place(EndScreen.LEAVE))
		else:
			_key(KEY_RIGHT)
			_key(KEY_ENTER)
		assert_bool(_is_left()).is_true()
		var game := _main.game
		_main.free()
		# Kdo se vrátí, hraje dál a obrazovka se podruhé neukáže.
		_open(&"red")
		assert_object(_main.game).is_same(game)
		_run(2.0)
		assert_object(_main._end).is_null()
		_main.free()


func test_buttons_and_words_fit_on_every_screen() -> void:
	var screen: EndScreen = auto_free(EndScreen.new())
	add_child(screen)
	for area: Vector2 in [Vector2(1280, 720), Vector2(1600, 720), Vector2(960, 720)]:
		screen._canvas.size = area
		for i in TOUCHES:
			var place := screen.button_place(i)
			assert_float(place.x).is_between(EndScreen.RADIUS, area.x - EndScreen.RADIUS)
			assert_float(place.y + EndScreen.LABEL_DOWN).is_less(area.y - 20.0)
		var gap := screen.button_place(1).x - screen.button_place(0).x
		assert_float(gap).is_greater(EndScreen.RADIUS * 2.4)
		assert_float(Lettering.width("Pokračování příště", EndScreen.TITLE_SIZE)).is_less(area.x)
