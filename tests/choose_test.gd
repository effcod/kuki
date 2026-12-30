extends GdUnitTestSuite
## Úvodní obrazovka: výběr Juli nebo Maji a jejich oddělené hry.

const MAIN: PackedScene = preload("res://world/main.tscn")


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


## Soubor, do kterého by naposledy otevřená hra ukládala, kdyby nebyla v testu.
var _own_save: String


func after_test() -> void:
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


## Hra se zvoleným kuřátkem, jako po klepnutí na úvodní obrazovce.
func _open_main(chick: StringName, saves: bool = Main.SAVES_TO_DISK) -> Main:
	Main.chosen = chick
	var main: Main = auto_free(MAIN.instantiate())
	_own_save = main.save_path
	main.save_path = GameFixture.save_path()
	main.saves_to_disk = saves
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
		var event := InputEventScreenTouch.new()
		event.position = choose.center_of(chick)
		event.pressed = true
		choose.get_viewport().push_input(event, true)
		assert_str(String(choose.chosen)).is_equal(String(chick))


func test_both_chicks_can_be_chosen_by_keys() -> void:
	var keys: Dictionary[Key, StringName] = {KEY_RIGHT: &"rainbow", KEY_LEFT: &"red"}
	for arrow in keys:
		var choose := _open_choose()
		for code: Key in [arrow, KEY_SPACE]:
			var event := InputEventKey.new()
			event.physical_keycode = code
			event.pressed = true
			choose.get_viewport().push_input(event, true)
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
	_press(choose, KEY_H)
	assert_bool(choose.is_closed).is_false()
	# Držené Esc z louky sem dorazí jako opakování a hru zavřít nesmí.
	_press(choose, KEY_ESCAPE, true)
	assert_bool(choose.is_closed).is_false()
	_press(choose, KEY_ESCAPE)
	assert_bool(choose.is_closed).is_true()
	assert_str(String(choose.chosen)).is_empty()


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
		_open_main(chick)
		assert_str(_own_save).is_equal(Main.SAVES[chick])
	assert_str(Main.SAVES[&"red"]).is_not_equal(Main.SAVES[&"rainbow"])


func test_night_at_home_is_saved_only_when_saving_is_on() -> void:
	for is_on: bool in [false, true]:
		Main._paused.clear()
		GameFixture.forget_save()
		var game := _open_main(&"red", is_on).game
		game.chick.position = GameFixture.nest(game)
		game.act()
		GameFixture.run(game, Game.SLEEP_SECONDS + 0.2)
		assert_int(game.clock.day).is_equal(2)
		assert_bool(FileAccess.file_exists(GameFixture.save_path())).is_equal(is_on)


func test_saved_game_is_ignored_when_saving_is_off() -> void:
	var data := SaveData.new()
	data.day = 5
	SaveFile.new(GameFixture.save_path()).write(data)
	assert_int(_open_main(&"red", false).game.clock.day).is_equal(1)
	assert_int(_open_main(&"red", true).game.clock.day).is_equal(5)
	# Starší uložená hra zůstane na disku nedotčená.
	assert_int(SaveFile.new(GameFixture.save_path()).read().day).is_equal(5)


func test_both_chicks_react_to_the_same_events() -> void:
	var known: Array[Array] = []
	for chick: StringName in Main.SAVES:
		var events: Array = []
		for reaction in (load(Main.CHICK % chick) as CharacterData).reactions:
			events.append([reaction.event, reaction.intent, reaction.icon])
		known.append(events)
	assert_array(known[1]).is_equal(known[0])
