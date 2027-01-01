extends PassageSuite
## Zadání 041: ve tmě při přechodu se nic nestane a dá se z ní odejít i vrátit.


func test_game_stands_still_in_the_dark() -> void:
	_open_and_light()
	_leave()
	_slow(20)
	var game := _main.game
	var time := game.clock.time
	var place := game.chick.position
	var energy := _main._hud.energy
	var day_time := _main._hud.day_time
	# Příchod může energii změnit, ukáže se to až s novou mapou.
	game.chick.energy.spend(0.1)
	var played := _main._sounds.played
	_steer_right()
	while _main._passage.is_building():
		assert_float(_main._hud.energy).is_equal(energy)
		assert_float(_main._hud.day_time).is_equal(day_time)
		_frame(0.1)
		OS.delay_msec(1)
	assert_float(game.clock.time).is_equal(time)
	assert_vector(game.chick.position).is_equal(place)
	assert_float(_main._hud.energy).is_equal(game.chick.energy.value)
	assert_int(_main._sounds.played).is_equal(played)
	_frame(0.1)
	assert_float(game.clock.time).is_greater(time)


func test_music_plays_on_in_the_dark() -> void:
	_open_and_light()
	var music := _main._sounds._music[&"calm"]
	assert_bool(music.playing).is_true()
	_leave()
	var volume := music.loudness
	_slow(10)
	while _main._passage._waited < 0.1:
		_frame(FRAME)
		assert_bool(music.playing).is_true()
		assert_float(music.loudness).is_equal(volume)
	_finish()
	assert_float(music.loudness).is_equal_approx(volume, 0.5)


func test_what_is_pressed_in_the_dark_never_happens() -> void:
	_open_and_light()
	_leave()
	var game := _main.game
	var seen: Array[StringName] = []
	game.happened.connect(func(event: WorldEvent) -> void: seen.append(event.kind))
	game.chick.things.assign([&"key", &"whistle"])
	_main._controls.things = game.chick.things
	_slow(3)
	while _main._passage.is_dark:
		for key: Key in [KEY_SPACE, KEY_E, KEY_H, KEY_C, KEY_P, KEY_2]:
			_press(key)
		_touch(_main._controls.main_center(), true)
		_touch(ThingColumn.place(1), true)
		_touch(ThingColumn.place(1), false)
		_touch(_main.get_viewport().get_camera_3d().unproject_position(_main._chick.position), true)
		_touch(
			_main.get_viewport().get_camera_3d().unproject_position(_main._chick.position), false
		)
		_frame(FRAME)
		OS.delay_msec(1)
	_light()
	assert_array(seen).not_contains([&"jumped", &"took_off", &"petted", &"peeped", &"whistled"])
	assert_str(String(game.chick.in_wing)).is_empty()
	assert_bool(game.chick.brain.is_holding()).is_false()
	_press(KEY_H)
	assert_array(seen).contains([&"petted"])


## Prst položený ve tmě a zvednutý až po ní není klepnutí. Kdo s ním ale táhne, ten jde.
func test_finger_put_down_in_the_dark_only_steers() -> void:
	_open_and_light()
	_leave()
	var pets := [0]
	_main.game.happened.connect(
		func(event: WorldEvent) -> void: pets[0] += 1 if event.kind == &"petted" else 0
	)
	_finish()
	var at := _main._camera.unproject_position(_main._chick.position + Vector3(0, 0.6, 0))
	_touch(at, true)
	_frame(FRAME)
	assert_bool(_main._passage.is_dark).is_false()
	_touch(at, false)
	assert_int(pets[0]).is_equal(0)
	_touch(at, true)
	_touch(at, false)
	assert_int(pets[0]).is_equal(1)


func test_direction_held_through_the_dark_goes_on() -> void:
	_open_and_light()
	_steer_right()
	_leave()
	_finish()
	var before := _main.game.chick.position
	_light()
	assert_float(_main.game.chick.position.x).is_greater(before.x + 0.5)


func test_escape_in_the_dark_leaves_and_the_way_back_is_on_the_new_map() -> void:
	_open_and_light()
	_leave()
	# Jednou při zatmívání, podruhé uprostřed stavby.
	for wait: int in [1, 9]:
		_slow(50)
		for _i in wait:
			_frame(FRAME)
		assert_bool(_main._passage.is_building()).is_true()
		var game := _main.game
		_press(KEY_ESCAPE)
		assert_object(Main._paused[&"red"]).is_same(game)
		_main.free()
		await await_idle_frame()
		_open()
		assert_object(_main.game).is_same(game)
	_finish()
	assert_bool(_main._story is WebStory).is_true()
	_light()


func test_leaving_the_application_in_the_dark_ends_in_the_light() -> void:
	_open_and_light()
	_leave()
	_slow(5)
	for _i in 10:
		_frame(FRAME)
	assert_float(_main._passage.shade).is_equal(1.0)
	for what: int in [
		NOTIFICATION_APPLICATION_FOCUS_OUT,
		NOTIFICATION_APPLICATION_PAUSED,
		NOTIFICATION_APPLICATION_RESUMED,
		NOTIFICATION_APPLICATION_FOCUS_IN
	]:
		_main.propagate_notification(what)
	# První snímek po návratu trvá tak dlouho, jak byl hráč pryč.
	_main._process(60.0)
	_finish()
	_light()
	assert_float(_main._hud.travel_shade).is_equal(0.0)
	assert_bool(_main._story is WebStory).is_true()


## Minuta v jiné aplikaci není čekání, stopy se po návratu neukážou. Až když tma opravdu trvá.
func test_time_in_another_application_is_not_waiting() -> void:
	_open_and_light()
	_leave()
	_frame(0.15)
	_slow(30)
	for _i in 5:
		_frame(FRAME)
	_main.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	_now += 60 * 1000000
	_main.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	for _i in 15:
		_frame(FRAME)
		assert_bool(_main._passage.is_building()).is_true()
		assert_float(_main._footsteps.strength).is_equal(0.0)
	_frame(0.1, 0.2)
	assert_float(_main._footsteps.strength).is_greater(0.0)


func test_second_passage_replaces_the_unfinished_one() -> void:
	_open_and_light()
	_leave()
	# Třikrát: při zatmívání, uprostřed stavby a při rozednívání.
	for wait: int in [1, 12, 0]:
		if wait == 0:
			_finish()
			_frame(0.1)
		for _i in wait:
			_frame(FRAME)
			OS.delay_msec(1)
		_main.game.visit(&"wolf_forest" if wait == 1 else &"web_meadow")
		_main.game.travelled.emit()
	_finish()
	await await_idle_frame()
	_light()
	assert_bool(_main._story is WebStory).is_true()
	assert_int(_main.find_children("*", "Meadow", false, false).size()).is_equal(1)
	assert_int(_main.find_children("*", "Story", false, false).size()).is_equal(1)
	assert_array(Ahead._borrowed).is_empty()


## Z rozdělané stavby nezbude nic, mapa se nepostaví dvakrát.
func test_the_last_map_is_built_only_once() -> void:
	_open_and_light()
	_leave()
	_frame(FRAME)
	var built := [0]
	_main.child_entered_tree.connect(
		func(child: Node) -> void: built[0] += 1 if child is Meadow else 0
	)
	_main.game.travelled.emit()
	_finish()
	assert_int(built[0]).is_equal(1)


func test_game_is_saved_before_the_map_is_built() -> void:
	_open(GameFixture.save_path())
	_finish()
	_light()
	var old := _main._meadow
	_leave()
	assert_object(_main._meadow).is_same(old)
	var saved := SaveFile.new(GameFixture.save_path()).read()
	assert_str(String(saved.map)).is_equal("web_meadow")


## Co se stane na nové mapě ještě v tom samém kroku hry, ukáže až její obraz.
func test_events_of_the_new_map_wait_for_its_picture() -> void:
	var pictures: Array[int] = []
	for happens: bool in [false, true]:
		_open_and_light()
		var children := _main._meadow.get_child_count()
		_leave()
		if happens:
			_main.game.happened.emit(WorldEvent.new(&"web_cut", Vector2.ZERO))
		assert_int(_main._meadow.get_child_count()).is_equal(children)
		assert_int(_main._unseen.size()).is_equal(1 if happens else 0)
		_finish()
		assert_array(_main._unseen).is_empty()
		pictures.append(_main._meadow.get_child_count())
		_main.free()
	# Z přestřižené pavučiny odlétnou vlákna.
	assert_int(pictures[1]).is_greater(pictures[0])


## Karta si shader žížalky připraví ve tmě. Jinak by se hra zasekla, až poprvé vykoukne z kmene.
func test_worm_is_drawn_in_the_dark_and_hidden_before_the_light() -> void:
	for hatches: bool in [false, true]:
		WorldView._drawn.clear()
		_open(SaveFile.NOWHERE, hatches)
		var was_drawn := false
		while _main._passage.is_building():
			_frame(FRAME)
			OS.delay_msec(1)
			if _main._story and _main._passage.is_building():
				var worm := _main._story._dug._worm
				var is_seen := _main._camera.is_position_in_frustum(worm.global_position)
				was_drawn = was_drawn or (worm.is_visible_in_tree() and is_seen)
		assert_bool(was_drawn).is_true()
		assert_bool(_main._passage.is_dark).is_true()
		assert_bool(_main._story._dug._worm.visible).is_false()
		_main.free()
