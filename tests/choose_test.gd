extends GdUnitTestSuite
## Úvodní obrazovka: výběr Juli nebo Maji a jejich oddělené hry.

const MAIN: PackedScene = preload("res://world/main.tscn")
## Počítač, telefon a tablet.
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1280, 960)]


## Výběr, který hru jen počítá, místo aby ji otevřel.
class CountingChoose:
	extends Choose

	var opened: int = 0

	func _open_game() -> void:
		opened += 1


## Výběr, který při otevření hry ze scény hned zmizí, jako při skutečné výměně scény.
class LeavingChoose:
	extends Choose

	func _open_game() -> void:
		get_parent().remove_child(self)


func after_test() -> void:
	GameFixture.forget_everything()


## Hra se zvoleným kuřátkem, jako po klepnutí na úvodní obrazovce.
func _open_main(chick: StringName) -> Main:
	Main.chosen = chick
	var main: Main = auto_free(MAIN.instantiate())
	main.opens_with_hatching = false
	main.opens_menu = false
	add_child(main)
	GameFixture.keep_assets()
	return main


func _open_choose() -> Choose:
	var choose: Choose = auto_free((load("res://world/choose.tscn") as PackedScene).instantiate())
	choose.opens_game = false
	add_child(choose)
	GameFixture.keep_assets()
	return choose


## Uložená hra kuřátka tam, kde ji hledá úvodní obrazovka.
func _put_save(chick: StringName, day: int = 5, difficulty: StringName = &"easy") -> void:
	var data := SaveData.new()
	data.day = day
	data.difficulty = difficulty
	SaveFile.new(Main.saved_at(chick)).write(data)


func _tap(choose: Choose, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	choose.get_viewport().push_input(event, true)


## Panel první chvíli neposlouchá, aby na něj neodpovědělo dvojí klepnutí.
func _wait_for_panel(choose: Choose) -> void:
	choose._panel._process(ChoicePanel.DEAF_FOR + 0.01)


func _press(choose: Choose, code: Key, is_echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	event.echo = is_echo
	choose.get_viewport().push_input(event, true)


func test_both_chicks_can_be_chosen_by_touch() -> void:
	for chick: StringName in [&"rainbow", &"red"]:
		var choose := _open_choose()
		await await_idle_frame()
		_tap(choose, choose.center_of(chick))
		assert_str(String(choose.chosen)).is_empty()
		_wait_for_panel(choose)
		_tap(choose, choose._panel.button_place(0))
		assert_str(String(choose.chosen)).is_equal(String(chick))


func test_both_chicks_can_be_chosen_by_keys() -> void:
	var keys: Dictionary[Key, StringName] = {KEY_RIGHT: &"rainbow", KEY_LEFT: &"red"}
	for arrow in keys:
		for confirm: Key in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
			var choose := _open_choose()
			_press(choose, arrow)
			_press(choose, confirm)
			_wait_for_panel(choose)
			_press(choose, confirm)
			assert_str(String(choose.chosen)).is_equal(String(keys[arrow]))


## Vybrané kuřátko se otřepe a zaraduje, druhé mávne. Hra začne do vteřiny a jen jednou.
func test_chosen_chick_rejoices_and_the_game_opens_once() -> void:
	var choose: CountingChoose = auto_free(CountingChoose.new())
	add_child(choose)
	choose.set_process(false)
	GameFixture.keep_assets()
	choose.choose(&"rainbow")
	assert_bool(choose._voice.playing).is_true()
	var seen: Array[StringName] = []
	var seconds := 0.0
	while choose.opened == 0 and seconds < 5.0:
		for code: Key in [KEY_LEFT, KEY_SPACE, KEY_ENTER]:
			_press(choose, code)
		choose._process(GameFixture.TICK)
		seconds += GameFixture.TICK
		var action := choose._characters[&"rainbow"].action()
		if not seen.has(action):
			seen.append(action)
		assert_str(String(choose._characters[&"red"].action())).is_equal("point")
	assert_float(seconds).is_between(0.5, 1.1)
	assert_float(choose._shade.color.a).is_equal(1.0)
	assert_array(seen).is_equal([&"shake_off", &"enjoy"])
	for _i in 60:
		_press(choose, KEY_SPACE)
		choose._process(GameFixture.TICK)
	assert_int(choose.opened).is_equal(1)
	assert_str(String(choose.chosen)).is_equal("rainbow")


func test_choice_stops_when_the_game_takes_over() -> void:
	var choose: LeavingChoose = auto_free(LeavingChoose.new())
	add_child(choose)
	choose.set_process(false)
	GameFixture.keep_assets()
	choose.choose(&"red")
	choose._joy_left = GameFixture.TICK / 2.0
	var before := choose._characters[&"red"].brain.current
	assert_object(before).is_not_null()
	var left := before.seconds_left
	# Obnovené tělo by se vrátilo na své místo.
	var aside := Vector3(9, 0, 9)
	for chick in choose._bodies:
		choose._bodies[chick].position = aside
	choose._process(GameFixture.TICK)
	assert_bool(choose.is_inside_tree()).is_false()
	assert_float(before.seconds_left).is_equal(left)
	for chick in choose._bodies:
		assert_vector(choose._bodies[chick].position).is_equal(aside)


func test_escape_closes_the_game() -> void:
	var choose := _open_choose()
	choose._shown_for = Choose.STAYS_OPEN_FOR
	_press(choose, KEY_H)
	assert_bool(choose.is_closed).is_false()
	# Držené Esc z louky sem dorazí jako opakování a hru zavřít nesmí.
	_press(choose, KEY_ESCAPE, true)
	assert_bool(choose.is_closed).is_false()
	_press(choose, KEY_ESCAPE)
	assert_bool(choose.is_closed).is_true()
	assert_str(String(choose.chosen)).is_empty()


## Druhé Esc nebo zpět hned po odchodu ze hry by zavřelo aplikaci a zahodilo neuložený postup.
func test_leaving_the_game_twice_does_not_close_it() -> void:
	var back := NOTIFICATION_WM_GO_BACK_REQUEST
	for is_key: bool in [true, false]:
		var choose := _open_choose()
		choose.set_process(false)
		var leave := func() -> void:
			if is_key:
				_press(choose, KEY_ESCAPE)
			else:
				choose.propagate_notification(back)
		leave.call()
		assert_bool(choose.is_closed).is_false()
		# Ani dlouhé načítání na pomalém telefonu se nepočítá jako čekání.
		choose._process(5.0)
		leave.call()
		assert_bool(choose.is_closed).is_false()
		for _i in 20:
			choose._process(GameFixture.TICK)
		leave.call()
		assert_bool(choose.is_closed).is_true()


func test_chosen_chick_has_its_own_game() -> void:
	var juli := _open_main(&"red")
	juli.leave_to_menu()
	var maja := _open_main(&"rainbow")
	assert_str(String(maja.game.chick.data.id)).is_equal("rainbow")
	assert_object(maja.game).is_not_same(juli.game)
	# Rozehraný den Juli mezitím počká.
	assert_object(_open_main(&"red").game).is_same(juli.game)


func test_each_chick_saves_to_its_own_file() -> void:
	for chick in Main.SAVES:
		var main := _open_main(chick)
		assert_str(main.save_path).is_equal(Main.folder.path_join(Main.SAVES[chick]))
		main.game._save()
		assert_bool(FileAccess.file_exists(main.save_path)).is_true()
	assert_str(Main.SAVES[&"red"]).is_not_equal(Main.SAVES[&"rainbow"])


func test_night_at_home_is_saved() -> void:
	var main := _open_main(&"red")
	var game := main.game
	assert_object(SaveFile.new(main.save_path).read()).is_null()
	GameFixture.stand_by_nest(game)
	game.act()
	GameFixture.run(game, Game.SLEEP_SECONDS + 0.2)
	assert_int(SaveFile.new(main.save_path).read().day).is_equal(2)


func test_new_game_asks_how_hard_and_any_chick_can_have_any() -> void:
	for chick: StringName in Main.SAVES:
		for i in DifficultyData.ALL.size():
			GameFixture.forget_everything()
			var choose := _open_choose()
			await await_idle_frame()
			choose.pick(chick)
			assert_bool(choose._panel.visible).is_true()
			_wait_for_panel(choose)
			for _step in i:
				_press(choose, KEY_RIGHT)
			_press(choose, KEY_ENTER)
			assert_str(String(choose.chosen)).is_equal(String(chick))
			var main := _open_main(chick)
			assert_str(String(main.game.chick.rules.id)).is_equal(String(DifficultyData.ALL[i]))
			main.game._save()
			assert_str(String(Main.difficulty_of(chick))).is_equal(String(DifficultyData.ALL[i]))


## Rozehraná hra se na nic neptá a náročnost, kterou si hráč vybral jinde, ji nezmění.
func test_saved_game_continues_at_once_with_its_own_difficulty() -> void:
	_put_save(&"rainbow", 5, &"hard")
	Main.difficulty = &"easy"
	var choose := _open_choose()
	await await_idle_frame()
	assert_bool(choose.has_game(&"rainbow")).is_true()
	assert_bool(choose.has_game(&"red")).is_false()
	_tap(choose, choose._play_area(&"rainbow").get_center())
	assert_bool(choose._panel.visible).is_false()
	assert_str(String(choose.chosen)).is_equal("rainbow")
	var game := _open_main(&"rainbow").game
	assert_int(game.clock.day).is_equal(5)
	assert_str(String(game.chick.rules.id)).is_equal("hard")


func test_question_is_closed_without_choosing() -> void:
	var choose := _open_choose()
	await await_idle_frame()
	for way in 3:
		choose.pick(&"red")
		# Druhé klepnutí hned za prvním neodpoví, ať je kdekoli.
		_tap(choose, choose._panel.button_place(1))
		_press(choose, KEY_SPACE)
		assert_bool(choose._panel.visible).is_true()
		_wait_for_panel(choose)
		match way:
			0:
				_press(choose, KEY_ESCAPE)
			1:
				choose.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
			2:
				_tap(choose, Vector2(5, 5))
		assert_bool(choose._panel.visible).is_false()
	assert_str(String(choose.chosen)).is_empty()
	assert_bool(choose.is_closed).is_false()


## Začít znovu jde jen po potvrzení a jen tomu kuřátku, u kterého hráč klepl.
func test_starting_over_erases_only_that_chick_and_keeps_its_name() -> void:
	for chick in Main.SAVES:
		_put_save(chick, 5, &"hard")
	Main.rename(&"red", "Eva")
	var choose := _open_choose()
	await await_idle_frame()
	_tap(choose, choose.again_center(&"red"))
	assert_bool(choose._panel.visible).is_true()
	_wait_for_panel(choose)
	# Předem je zvolené ne.
	_press(choose, KEY_SPACE)
	assert_int(SaveFile.new(Main.saved_at(&"red")).read().day).is_equal(5)
	assert_bool(choose.has_game(&"red")).is_true()
	_wait_for_panel(choose)
	_tap(choose, choose.again_center(&"red"))
	_wait_for_panel(choose)
	_tap(choose, choose._panel.button_place(Choose.YES))
	assert_str(String(choose.chosen)).is_empty()
	assert_bool(choose.has_game(&"red")).is_false()
	assert_object(SaveFile.new(Main.saved_at(&"red")).read()).is_null()
	assert_int(SaveFile.new(Main.saved_at(&"rainbow")).read().day).is_equal(5)
	Main._nicknames.clear()
	assert_str(Main.nickname(&"red")).is_equal("Eva")
	# Hra zase začíná a ptá se na náročnost.
	choose.pick(&"red")
	assert_bool(choose._panel.visible).is_true()
	assert_bool(_open_main(&"red").game.is_new).is_true()


## Jméno mohlo být jen v uložené hře, a rozehraný den čeká v paměti.
func test_starting_over_forgets_the_paused_day_and_saves_the_name_first() -> void:
	var data := SaveData.new()
	data.chick_name = "Eva"
	data.difficulty = DifficultyData.HARD
	SaveFile.new(Main.saved_at(&"red")).write(data)
	var main := _open_main(&"red")
	main.leave_to_menu()
	assert_str(String(Main.difficulty_of(&"red"))).is_equal("hard")
	Main.start_over(&"red")
	assert_str(String(Main.difficulty_of(&"red"))).is_empty()
	Main._nicknames.clear()
	assert_str(Main.nickname(&"red")).is_equal("Eva")
	assert_object(_open_main(&"red").game).is_not_same(main.game)


func test_starting_over_works_with_keys_and_never_without_a_game() -> void:
	_put_save(&"rainbow")
	var choose := _open_choose()
	_press(choose, KEY_LEFT)
	_press(choose, KEY_DOWN)
	assert_bool(choose._is_on_again).is_false()
	_press(choose, KEY_RIGHT)
	_press(choose, KEY_DOWN)
	assert_bool(choose._is_on_again).is_true()
	_press(choose, KEY_SPACE)
	_wait_for_panel(choose)
	_press(choose, KEY_RIGHT)
	_press(choose, KEY_SPACE)
	assert_bool(choose.has_game(&"rainbow")).is_false()
	assert_str(String(choose.chosen)).is_empty()


func test_save_that_cannot_be_read_is_not_lost_silently() -> void:
	var file := FileAccess.open(Main.saved_at(&"red"), FileAccess.WRITE)
	file.store_string("useknutá hra")
	file.close()
	var choose := _open_choose()
	choose.pick(&"red")
	assert_str(choose._panel._note).is_equal(Choose.LOST)
	choose._panel.cancel()
	choose.pick(&"rainbow")
	assert_str(choose._panel._note).is_empty()


## Tlačítka pod jménem jsou celá vidět, nepřekrývají jméno ani sebe navzájem.
func test_buttons_of_a_game_fit_under_the_name() -> void:
	for size in SCREENS:
		var screen: SubViewport = auto_free(SubViewport.new())
		screen.size = size
		add_child(screen)
		var choose := _open_choose()
		choose.reparent(screen)
		await await_idle_frame()
		var all := Rect2(Vector2.ZERO, size)
		for chick in Choose.PLACES:
			var play := choose._play_area(chick)
			var side := Vector2.ONE * (Choose.AGAIN_SIZE + Choose.FINGER / 2.0)
			var again := Rect2(choose.again_center(chick) - side, side * 2.0)
			assert_bool(all.encloses(play) and all.encloses(again)).is_true()
			assert_bool(play.intersects(again)).is_false()
			for area: Rect2 in [play, again]:
				assert_bool(area.intersects(choose.name_area(chick))).is_false()


func test_both_chicks_react_to_the_same_events() -> void:
	var known: Array[Array] = []
	for chick: StringName in Main.SAVES:
		var events: Array = []
		for reaction in (load(Main.CHICK % chick) as CharacterData).reactions:
			events.append([reaction.event, reaction.intent, reaction.icon])
		known.append(events)
	assert_array(known[1]).is_equal(known[0])
