extends GdUnitTestSuite
## Jména: přejmenování kuřátka na úvodní obrazovce a jmenovky zvířat ve hře (H146 až H149).

const MAIN: PackedScene = preload("res://world/main.tscn")
const LONG := "Příšerňoučká"
## Obrazovka 16:9 a dlouhý telefon 20:9.
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1280, 960)]


func after_test() -> void:
	GameFixture.forget_everything()


## Testy běží v malém čtvercovém okně, místa na obrazovce by v něm nebyla jako ve hře.
func _screen(size: Vector2i) -> SubViewport:
	var screen: SubViewport = auto_free(SubViewport.new())
	screen.size = size
	add_child(screen)
	return screen


func _open_choose(size: Vector2i = SCREENS[0]) -> Choose:
	var choose: Choose = auto_free((load("res://world/choose.tscn") as PackedScene).instantiate())
	choose.opens_game = false
	_screen(size).add_child(choose)
	GameFixture.keep_assets()
	return choose


func _open_main(chick: StringName, saves: bool = false, map: String = "") -> Main:
	Main.chosen = chick
	Main.difficulty = GameFixture.difficulty_of(chick)
	var main: Main = auto_free(MAIN.instantiate())
	main.save_path = Main.saved_at(chick) if saves else SaveFile.NOWHERE
	main.arguments = ["--map=" + map] if map else []
	main.opens_with_hatching = false
	main.opens_menu = false
	_screen(SCREENS[0]).add_child(main)
	main.set_process(false)
	GameFixture.keep_assets()
	return main


func _tap(choose: Choose, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	choose.get_viewport().push_input(event, true)


func _press(choose: Choose, code: Key, letter: String = "") -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.unicode = letter.unicode_at(0) if letter else 0
	event.pressed = true
	choose.get_viewport().push_input(event, true)


## Písmena přijdou jako z klávesnice, i s kódem klávesy, na kterou úvodní obrazovka jinak čeká.
func _write(choose: Choose, text: String) -> void:
	for letter in text:
		_press(choose, OS.find_keycode_from_string(letter.to_upper()), letter)


## Přejmenuje kuřátko tak, jak to udělá hráč: klepne na jméno, napíše a potvrdí Enterem.
func _rename(choose: Choose, chick: StringName, text: String) -> void:
	_tap(choose, choose.name_area(chick).get_center())
	if text.is_empty():
		_press(choose, KEY_BACKSPACE)
	_write(choose, text)
	_press(choose, KEY_ENTER)


func test_name_is_written_without_choosing_or_closing() -> void:
	var choose := _open_choose()
	_tap(choose, choose.name_area(&"red").get_center())
	assert_bool(choose._field.visible).is_true()
	_write(choose, "Eda e dada")
	assert_str(String(choose.chosen)).is_empty()
	assert_str(choose.name_of(&"red")).is_equal("Juli")
	_press(choose, KEY_ENTER)
	assert_bool(choose._field.visible).is_false()
	assert_str(choose.name_of(&"red")).is_equal("Eda e dada")
	assert_str(choose.name_of(&"rainbow")).is_equal("Maja")
	assert_str(String(choose.chosen)).is_empty()
	assert_bool(choose.is_closed).is_false()


func test_escape_and_the_back_button_leave_the_old_name() -> void:
	var choose := _open_choose()
	_tap(choose, choose.name_area(&"rainbow").get_center())
	_write(choose, "Eva")
	_press(choose, KEY_ESCAPE)
	assert_bool(choose._field.visible).is_false()
	_tap(choose, choose.name_area(&"rainbow").get_center())
	_write(choose, "Eva")
	choose.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_bool(choose._field.visible).is_false()
	assert_str(choose.name_of(&"rainbow")).is_equal("Maja")
	assert_bool(choose.is_closed).is_false()
	# Teprve další Esc zavře hru.
	choose._shown_for = Choose.STAYS_OPEN_FOR
	_press(choose, KEY_ESCAPE)
	assert_bool(choose.is_closed).is_true()


func test_touch_confirms_or_cancels_and_never_chooses() -> void:
	var choose := _open_choose()
	await await_idle_frame()
	var field := choose._field
	var taps: Dictionary[Vector2, String] = {
		field.no_center(): "Juli", field.yes_center(): "Eva", choose.center_of(&"rainbow"): "Eva"
	}
	for at in taps:
		GameFixture.forget_everything()
		_tap(choose, choose.name_area(&"red").get_center())
		_write(choose, "Eva")
		# Klepnutí do políčka psaní neukončí.
		_tap(choose, field.field_area().get_center())
		assert_bool(field.visible).is_true()
		_tap(choose, at)
		assert_bool(field.visible).is_false()
		assert_str(choose.name_of(&"red")).is_equal(taps[at])
		assert_str(String(choose.chosen)).is_empty()


func test_name_has_at_most_twelve_letters_and_no_spaces_around() -> void:
	var choose := _open_choose()
	_rename(choose, &"red", LONG + "xyz")
	assert_str(choose.name_of(&"red")).is_equal(LONG)
	_rename(choose, &"red", "  Áďa ")
	assert_str(choose.name_of(&"red")).is_equal("Áďa")
	for nothing: String in ["", "   "]:
		_rename(choose, &"red", "Eva")
		_rename(choose, &"red", nothing)
		assert_str(choose.name_of(&"red")).is_equal("Juli")
	assert_str(Character.tidy_name("\n\u00a0" + LONG + LONG)).is_equal(LONG)
	assert_int(LONG.length()).is_equal(12)


## Políčko musí být v horní třetině, dolní část na telefonu zakryje klávesnice.
func test_field_is_high_and_the_longest_names_fit_beside_each_other() -> void:
	for size in SCREENS:
		var choose := _open_choose(size)
		await await_idle_frame()
		var screen := choose.get_viewport().get_visible_rect()
		assert_vector(screen.size).is_equal(Vector2(size))
		assert_float(choose._field.field_area().end.y).is_less(screen.size.y / 3.0)
		for text: String in [LONG, "WWWWWWWWWWWW", "Q"]:
			var areas: Array[Rect2] = []
			for chick in Choose.PLACES:
				Main.rename(chick, text)
				var area := choose.name_area(chick)
				assert_bool(screen.encloses(area)).override_failure_message(text).is_true()
				assert_int(choose._name_size(text)).is_greater(24)
				areas.append(area)
			assert_bool(areas[0].intersects(areas[1])).is_false()


func test_name_goes_with_the_game_and_its_save() -> void:
	Main.rename(&"red", "Eva")
	var main := _open_main(&"red", true)
	assert_str(main.game.chick.nickname).is_equal("Eva")
	main.game._save()
	assert_str(SaveFile.new(Main.saved_at(&"red")).read().chick_name).is_equal("Eva")
	# Po novém spuštění hry ho úvodní obrazovka zná, i kdyby bylo jen v uložené hře.
	Main._nicknames.clear()
	assert_str(Main.nickname(&"red")).is_equal("Eva")
	DirAccess.remove_absolute(Main.on_disk(Main.NAMES_FILE))
	Main._nicknames.clear()
	assert_str(Main.nickname(&"red")).is_equal("Eva")
	Main._nicknames.clear()
	assert_str(_open_main(&"red", true).game.chick.nickname).is_equal("Eva")
	# Původní jméno přebije to uložené.
	Main.rename(&"red", "")
	assert_str(_open_main(&"red", true).game.chick.nickname).is_empty()


## Jméno se uloží hned, i když se za kuřátko ještě nehrálo, a druhému se nic nestane.
func test_name_is_remembered_without_any_game() -> void:
	Main.rename(&"red", "Eva")
	Main._nicknames.clear()
	Main.rename(&"rainbow", "Žofie")
	Main._nicknames.clear()
	assert_str(Main.nickname(&"red")).is_equal("Eva")
	assert_str(Main.nickname(&"rainbow")).is_equal("Žofie")
	for nonsense: String in ["", "[1]", '{"red": 5, "rainbow": "Eliška z dlouhé louky"}']:
		var file := FileAccess.open(Main.on_disk(Main.NAMES_FILE), FileAccess.WRITE)
		file.store_string(nonsense)
		file.close()
		Main._nicknames.clear()
		assert_str(Main.nickname(&"red")).is_empty()
		assert_int(Main.nickname(&"rainbow").length()).is_less_equal(12)


func test_paused_game_gets_the_new_name() -> void:
	var main := _open_main(&"rainbow")
	main.leave_to_menu()
	Main.rename(&"rainbow", "Eva")
	var again := _open_main(&"rainbow")
	assert_object(again.game).is_same(main.game)
	assert_str(again.game.chick.nickname).is_equal("Eva")


## Máma je máma, jmenovku nemá.
func test_every_animal_has_its_own_short_name() -> void:
	var names: Array[String] = []
	var kinds: Dictionary[String, String] = {}
	for folder in ResourceLoader.list_directory("res://content/animals"):
		var data: CharacterData = load("res://content/animals/%sanimal.tres" % folder)
		if data.id == &"mother":
			assert_str(data.name + data.kind).is_empty()
			continue
		assert_int(data.name.length()).override_failure_message(folder).is_between(3, 12)
		assert_array(names).not_contains([data.name])
		names.append(data.name)
		kinds["%s · %s" % [data.kind, Texts.in_english(data.kind)]] = data.name
	var expected: Array[String] = ["veverka · squirrel", "myška · mouse", "pavouk · spider"]
	expected.append_array(["žába · frog", "vlk · wolf", "medvěd · bear"])
	assert_array(kinds.keys()).contains_exactly_in_any_order(expected)
	assert_str(kinds["vlk · wolf"]).is_equal("Tara")


## Druh je menší než jméno a oba řádky se vejdou do místa, které si jmenovka drží volné.
func test_name_tag_has_the_kind_below_the_name() -> void:
	var tag := _tag("Ťuk")
	var area := tag.area()
	var font := Lettering.font()
	assert_int(NameTag.KIND_SIZE).is_less(NameTag.FONT_SIZE)
	assert_float(area.size.x).is_greater(Lettering.width("medvěd · bear", NameTag.KIND_SIZE))
	assert_float(NameTag.NAME_LINE - font.get_ascent(NameTag.FONT_SIZE) * 0.75).is_greater(
		area.position.y
	)
	var top := NameTag.KIND_LINE - NameTag.KIND_SIZE * 0.8
	assert_float(top).is_greater(NameTag.NAME_LINE)
	assert_float(NameTag.KIND_LINE + font.get_descent(NameTag.KIND_SIZE) * 0.6).is_less(area.end.y)


func _tag(text: String) -> NameTag:
	var tag: NameTag = auto_free(NameTag.new())
	add_child(tag)
	tag.start(text, "medvěd · bear")
	return tag


func test_name_tag_finds_a_free_place_or_waits() -> void:
	var tag := _tag("Kuňka")
	var bubble := Rect2(600, 300, 92, 92)
	var feet := Vector2(646, 480)
	var taken: Array[Rect2] = [bubble]
	var sides: Array[Vector2] = []
	# Každé místo, kde jmenovka je, se obsadí. Přejde na další, a když žádné není, čeká.
	for _i in 4:
		tag.show_by(bubble, feet, taken, 0.1)
		assert_bool(tag.visible).is_true()
		for other in taken:
			assert_bool(tag.area().intersects(other)).is_false()
		sides.append(tag.position)
		taken.append(tag.area())
	assert_float(sides[0].y).is_less(bubble.position.y)
	tag.show_by(bubble, feet, taken, NameTag.SECONDS)
	assert_bool(tag.visible).is_false()
	assert_bool(tag.is_over()).is_false()
	taken.clear()
	tag.show_by(bubble, feet, taken, NameTag.SECONDS)
	assert_bool(tag.visible).is_true()
	assert_bool(tag.is_over()).is_true()


func test_name_tag_never_leaves_the_screen() -> void:
	var tag := _tag("Bručoun")
	var screen := tag.get_viewport_rect()
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(0.5, 0)]:
		var at := screen.size * corner
		tag.start("Bručoun", "medvěd · bear")
		tag.show_by(Rect2(at, Vector2.ZERO).grow(46), at + Vector2(0, 90), [], 0.1)
		assert_bool(not tag.visible or screen.encloses(tag.area())).is_true()


## Kolik vteřin je jmenovka vidět, když kuřátko stojí na místě. Hlídá i to, že nic nezakrývá.
func _seconds_shown(main: Main, seconds: float) -> float:
	var shown := 0.0
	for _i in ceili(seconds / GameFixture.TICK):
		main._process(GameFixture.TICK)
		if not main._name_tag.visible:
			continue
		shown += GameFixture.TICK
		var area := main._name_tag.area()
		for other: Rect2 in main._hud.taken() + main._controls.taken() + [main._chick_icon.area()]:
			assert_bool(area.intersects(other)).is_false()
	return shown


func test_squirrel_shows_its_name_only_at_the_first_meeting() -> void:
	var main := _open_main(&"red")
	var game := main.game
	game.chick.position = game.map.door
	assert_float(_seconds_shown(main, 2.0)).is_equal(0.0)
	game.chick.position = game.map.gift + Vector2(0, 1)
	assert_float(_seconds_shown(main, 6.0)).is_between(2.5, 5.0)
	assert_str(main._name_tag._text).is_equal("Zrzka")
	assert_str(main._name_tag._kind).is_equal("veverka · squirrel")
	game.chick.position = game.map.door
	_seconds_shown(main, 1.0)
	game.chick.position = game.map.gift + Vector2(0, 1)
	assert_float(_seconds_shown(main, 3.0)).is_equal(0.0)


func test_names_are_shown_in_every_level() -> void:
	var meetings: Array[Array] = [
		["web_meadow", &"web", Vector2(0, 2.4), "Tinka"],
		["web_meadow", &"frog", Vector2(-3, 0.5), "Kuňka"],
		["wolf_forest", &"wolf", Vector2(-2.6, 1.6), "Tara"],
		["bear_forest", &"bear", Vector2(-3.0, 1.6), "Bručoun"],
	]
	for meeting in meetings:
		var map: String = meeting[0]
		var main := _open_main(&"red", false, map)
		var place: StringName = meeting[1]
		var shift: Vector2 = meeting[2]
		var name: String = meeting[3]
		main.game.chick.position = main.game.map.places[place] + shift
		main._camera.jump_to(main.game.chick.position)
		assert_float(_seconds_shown(main, 5.0)).override_failure_message(name).is_greater(2.0)
		assert_str(main._name_tag._text).is_equal(name)


## Schovaný pavouk se neprozradí. Pod tmou spánku se jmenovka neukáže.
func test_hidden_animals_and_sleep_show_no_name() -> void:
	var main := _open_main(&"red", false, "web_meadow")
	main.game.chick.position = main.game.map.places[&"den"] + Vector2(-1.5, 1.5)
	assert_float(_seconds_shown(main, 2.0)).is_equal(0.0)
	main = _open_main(&"red")
	main.game.chick.position = main.game.map.gift + Vector2(0, 1)
	main.game._night.fall_asleep(main.game.level, false)
	assert_float(_seconds_shown(main, 2.0)).is_equal(0.0)
