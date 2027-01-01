extends GdUnitTestSuite
## Zadání 047: hra anglicky i česky.

const PICK := "res://tests/pick_language.gd"
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1280, 960)]


func before_test() -> void:
	GameFixture.forget_everything()


func after_test() -> void:
	GameFixture.forget_everything()


func _open_choose(size: Vector2i = SCREENS[0]) -> Choose:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = size
	add_child(screen)
	var choose: Choose = (load("res://world/choose.tscn") as PackedScene).instantiate()
	choose.opens_game = false
	screen.add_child(choose)
	GameFixture.keep_assets()
	return choose


func _tap(choose: Choose, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	choose.get_viewport().push_input(event, true)


func _press(choose: Choose, code: Key, is_echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.echo = is_echo
	event.physical_keycode = code
	event.pressed = true
	choose.get_viewport().push_input(event, true)


## Zapomene, co je jen v paměti, jako když se hra zavře a znovu pustí.
func _restart(device: String) -> void:
	GameFixture.speak(device)
	Language.start()


func test_first_start_follows_the_device() -> void:
	var expected: Dictionary[String, String] = {
		"cs": "cs",
		"cs_CZ": "cs",
		"sk_SK": "cs",
		"sk": "cs",
		"sk-SK": "cs",
		"en_US": "en",
		"en": "en",
		"de_DE": "en",
		"pl_PL": "en",
		"sl_SI": "en",
		"C": "en",
		"": "en",
	}
	for device in expected:
		_restart(device)
		assert_str(String(Language.current())).override_failure_message(device).is_equal(
			expected[device]
		)


func test_flags_change_the_language_by_touch() -> void:
	for size in SCREENS:
		GameFixture.speak("cs")
		var choose := _open_choose(size)
		await await_idle_frame()
		for language: StringName in [&"en", &"cs", &"en"]:
			_tap(choose, choose._flags.place(language))
			assert_str(String(Language.current())).is_equal(String(language))
			assert_str(String(choose._flags.chosen)).is_equal(String(language))
		assert_str(choose.tr("Ano")).is_equal("Yes")
		assert_str(String(choose.chosen)).is_empty()
		assert_bool(choose._panel.visible or choose._field.visible).is_false()


func test_flags_change_the_language_by_keys() -> void:
	var choose := _open_choose()
	_press(choose, KEY_RIGHT)
	assert_str(String(Language.current())).is_equal("cs")
	_press(choose, KEY_UP)
	assert_bool(choose._flags.is_focused).is_true()
	_press(choose, KEY_RIGHT)
	assert_str(String(Language.current())).is_equal("en")
	# Za poslední vlaječkou už nic není.
	_press(choose, KEY_RIGHT)
	assert_str(String(Language.current())).is_equal("en")
	_press(choose, KEY_LEFT)
	assert_str(String(Language.current())).is_equal("cs")
	_press(choose, KEY_SPACE)
	assert_str(String(Language.current())).is_equal("en")
	assert_bool(choose._panel.visible).is_false()
	# Dolů se jde zpátky ke stejnému kuřátku a mezerník vybírá zase je.
	_press(choose, KEY_DOWN)
	_press(choose, KEY_SPACE)
	assert_bool(choose._panel.visible).is_true()
	assert_str(String(choose._focused)).is_equal("rainbow")


## Od tlačítka „začít znovu“ vede nahoru nejdřív jméno a teprve potom vlaječky.
func test_up_leads_through_the_name_to_the_flags() -> void:
	var choose := _open_choose()
	choose._games[&"red"] = DifficultyData.EASY
	_press(choose, KEY_DOWN)
	assert_bool(choose._is_on_again).is_true()
	_press(choose, KEY_UP)
	assert_bool(choose._is_on_again or choose._flags.is_focused).is_false()
	# Podržená šipka u jména zůstane.
	_press(choose, KEY_UP, true)
	assert_bool(choose._flags.is_focused).is_false()
	_press(choose, KEY_UP)
	assert_bool(choose._flags.is_focused).is_true()


func test_language_stays_when_the_chick_is_already_chosen() -> void:
	for is_focused: bool in [true, false]:
		var choose := _open_choose()
		await await_idle_frame()
		if is_focused:
			_press(choose, KEY_UP)
		choose.choose(&"red")
		for code: Key in [KEY_UP, KEY_RIGHT, KEY_SPACE]:
			_press(choose, code)
			assert_str(String(Language.current())).is_equal("cs")
		_tap(choose, choose._flags.place(&"en"))
		assert_str(String(Language.current())).is_equal("cs")


func test_flags_are_on_the_screen_and_clear_of_everything_else() -> void:
	for size in SCREENS:
		var choose := _open_choose(size)
		await await_idle_frame()
		var flags := choose._flags
		var areas: Array[Rect2] = [flags.area(&"cs"), flags.area(&"en")]
		assert_bool(areas[0].intersects(areas[1])).is_false()
		assert_float(areas[0].position.x).is_less(areas[1].position.x)
		for area in areas:
			assert_bool(Rect2(Vector2.ZERO, size).encloses(area)).is_true()
			# Prst potřebuje asi sedminu výšky obrazovky telefonu.
			assert_float(minf(area.size.x, area.size.y)).is_greater_equal(100.0)
			assert_float(area.position.x).is_greater(size.x / 2.0 + 260.0)
			var cross := choose._field.no_center().x + NameField.BUTTON_RADIUS
			assert_float(area.position.x).is_greater(cross)
			for chick in Choose.PLACES:
				assert_bool(area.intersects(choose.name_area(chick))).is_false()
				var corner := choose.center_of(chick).clamp(area.position, area.end)
				assert_float(corner.distance_to(choose.center_of(chick))).is_greater(190.0)


func test_chosen_flag_is_bigger_and_only_flags_are_in_the_catalog() -> void:
	assert_float(LanguageSwitch.SIZE).is_greater(LanguageSwitch.OTHER_SIZE * 1.25)
	assert_float(LanguageSwitch.FADED.a).is_less(0.7)
	for language in Language.ALL:
		assert_bool(ResourceLoader.exists(Icons.FOLDER % ("flag_" + language))).is_true()


func test_choice_is_remembered_and_beats_the_device() -> void:
	Language.choose(&"en")
	_restart("cs_CZ")
	assert_str(String(Language.current())).is_equal("en")
	Language.choose(&"cs")
	_restart("de_DE")
	assert_str(String(Language.current())).is_equal("cs")


func test_choice_survives_starting_over() -> void:
	Language.choose(&"en")
	for chick in Main.SAVES:
		SaveFile.new(Main.saved_at(chick)).write(SaveData.new())
		Main.start_over(chick)
	_restart("cs_CZ")
	assert_str(String(Language.current())).is_equal("en")


func test_damaged_choice_falls_back_to_the_device() -> void:
	for nonsense: String in ["", "xx", "en cs", "{}"]:
		var file := FileAccess.open(Main.on_disk("language.txt"), FileAccess.WRITE)
		file.store_string(nonsense)
		file.close()
		_restart("sk_SK")
		assert_str(String(Language.current())).is_equal("cs")


## Skutečná hra ve vlastním procesu, protože na zkoušku se pozná jen podle argumentů.
func test_trial_neither_reads_nor_writes_the_choice() -> void:
	var file := ProjectSettings.globalize_path(Main.folder).path_join("language.txt")
	assert_str(_play("de", "--map=meadow")).contains("STARTS IN en")
	assert_bool(FileAccess.file_exists(file)).is_false()
	assert_str(_play("de", "--again")).contains("STARTS IN en")
	assert_str(FileAccess.get_file_as_string(file)).is_equal("cs")
	assert_str(_play("de", "--again")).contains("STARTS IN cs")
	assert_str(FileAccess.get_file_as_string(file)).is_equal("en")
	assert_str(_play("cs", "--new-game")).contains("STARTS IN cs")
	assert_str(FileAccess.get_file_as_string(file)).is_equal("en")


func _play(device: String, argument: String) -> String:
	var output: Array = []
	var project := ProjectSettings.globalize_path("res://")
	var folder := "--folder=" + ProjectSettings.globalize_path(Main.folder)
	var arguments := ["--headless", "--language", device, "--path", project, "-s", PICK, "--"]
	arguments.append_array([folder, argument])
	assert_int(OS.execute(OS.get_executable_path(), arguments, output, true)).is_equal(0)
	return output[0]


func test_questions_are_in_one_language() -> void:
	var expected: Dictionary[String, Array] = {
		"cs": ["Jak těžká hra to má být?", "Začít znovu od vajíčka?", "Uložená hra se smaže."],
		"en":
		[
			"How hard should the game be?",
			"Start over from the egg?",
			"Your saved game will be erased."
		],
	}
	for language in expected:
		GameFixture.speak(language)
		var choose := _open_choose()
		choose._games[&"rainbow"] = DifficultyData.EASY
		choose.pick(&"red")
		assert_str(choose._panel._heading).is_equal(expected[language][0])
		choose._panel.cancel()
		choose.ask_again(&"rainbow")
		assert_str(choose._panel._heading).is_equal(expected[language][1])
		assert_str(choose._panel._note).is_equal(expected[language][2])
		choose._panel.cancel()


## Anglický hráč českou uloženou hru nemá, ale poškozenou mít může.
func test_unreadable_save_is_explained_in_english() -> void:
	var file := FileAccess.open(Main.saved_at(&"red"), FileAccess.WRITE)
	file.store_string("useknutá hra")
	file.close()
	GameFixture.speak("en")
	var choose := _open_choose()
	choose.pick(&"red")
	assert_str(choose._panel._note).is_equal(
		"Your saved game can't be opened. Starting a new one won't erase it."
	)


func test_name_from_the_player_is_never_translated() -> void:
	Main.rename(&"red", "Konec")
	GameFixture.speak("en")
	var choose := _open_choose()
	assert_str(choose.name_of(&"red")).is_equal("Konec")
	assert_str(choose.name_of(&"rainbow")).is_equal("Maja")
	choose.pick(&"red")
	assert_str(choose._panel._name).is_equal("Konec")
	choose._panel.cancel()
	choose._open_field(&"red")
	assert_str(choose._field._line.text).is_equal("Konec")
	assert_bool(choose._field._line.can_auto_translate()).is_false()


func test_name_tags_speak_the_chosen_language() -> void:
	var expected: Dictionary[String, Array] = {
		"cs": ["Zrzka", "veverka · squirrel"], "en": ["Rusty", "squirrel"]
	}
	for language in expected:
		GameFixture.speak(language)
		var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
		main.save_path = SaveFile.NOWHERE
		main.opens_with_hatching = false
		add_child(main)
		main.set_process(false)
		main._introduce(load("res://content/animals/squirrel/animal.tres") as CharacterData)
		assert_str(main._name_tag._text).is_equal(expected[language][0])
		assert_str(main._name_tag._kind).is_equal(expected[language][1])


## Chybějící překlad nesmí hráč poznat jako klíč ani prázdné místo, zkouška ho ale musí ohlásit.
func test_text_without_translation_stays_czech_and_is_reported() -> void:
	GameFixture.speak("en")
	assert_str(tr("Nový nápis")).is_equal("Nový nápis")
	var canvas: Control = auto_free(Control.new())
	var draw := func() -> void:
		for text: String in ["konec", "Konec", tr("Konec"), tr("Hrát dál")]:
			Lettering.write(canvas, text, Vector2.ZERO, 20, Color.WHITE)
		Lettering.write_as_is(canvas, "Ano", Vector2.ZERO, 20, Color.WHITE)
	canvas.draw.connect(draw)
	Texts.shown.clear()
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	add_child(canvas)
	await await_idle_frame()
	await await_idle_frame()
	OS.remove_logger(errors)
	assert_array(Texts.shown.keys()).is_equal(["konec", "Konec", "Quit", "Keep playing"])
	assert_int(errors.count).is_equal(2)


func test_text_with_a_number_is_recognized() -> void:
	assert_bool(Texts.is_filled("Day %d", "Day 3")).is_true()
	assert_bool(Texts.is_filled("Day %d", "Den 3")).is_false()
	assert_bool(Texts.is_filled("%s has %.1f", "Maja has 2.5")).is_true()
	assert_bool(Texts.is_filled("Yes", "Yes?")).is_false()


## Nadpisy se vejdou v plné velikosti a popisky vedlejších tlačítek na sebe nenarazí.
func test_texts_fit_in_both_languages() -> void:
	for language: StringName in Language.ALL:
		GameFixture.speak(language)
		var room := 1280.0 - 2.0 * ChoicePanel.EDGE
		for heading: String in [tr("Jak těžká hra to má být?"), tr("Začít znovu od vajíčka?")]:
			assert_float(Lettering.width(heading, ChoicePanel.HEADING_SIZE)).is_less(room)
		for note: String in [tr(Choose.ERASES), tr(Choose.LOST)]:
			assert_float(Lettering.width(note, ChoicePanel.NOTE_SIZE)).is_less(room)
		for buttons: Array[Array] in [Choose.DIFFICULTIES, Choose.SURE]:
			_check_labels(buttons, ChoicePanel.LABEL_SIZE, ChoicePanel.APART)
		_check_labels(EndScreen.BUTTONS, EndScreen.LABEL_SIZE, EndScreen.APART)
		assert_float(Lettering.width(tr(EndScreen.TITLE), EndScreen.TITLE_SIZE)).is_less(1200.0)


func _check_labels(buttons: Array[Array], font_size: int, apart: float) -> void:
	var wide := 0.0
	for button in buttons:
		wide += Lettering.width(tr(str(button[1])), font_size)
	assert_float(wide / buttons.size()).is_less(apart * 2.0 - 40.0)
