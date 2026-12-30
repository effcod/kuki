extends GdUnitTestSuite
## Ukládání: co přežije uložení a načtení, co se stane s poškozenou hrou a meze načtených hodnot.

const MAIN: PackedScene = preload("res://world/main.tscn")


## Počítá chyby, které Godot vypíše.
class ErrorCounter:
	extends Logger
	var count: int = 0

	func _log_error(
		_function: String,
		_file: String,
		_line: int,
		_code: String,
		_rationale: String,
		_editor_notify: bool,
		error_type: int,
		_backtraces: Array[ScriptBacktrace]
	) -> void:
		if error_type != ErrorType.ERROR_TYPE_WARNING:
			count += 1


func before_test() -> void:
	_clean()


func after_test() -> void:
	Main._paused.clear()
	_clean()


func _clean() -> void:
	GameFixture.forget_save()
	for file in _files():
		DirAccess.remove_absolute("user://" + file)


## Uložená hra tohohle testu a všechno, co vedle ní vzniklo.
func _files() -> Array[String]:
	var files: Array[String] = []
	var own := GameFixture.save_path().get_file()
	for file in DirAccess.get_files_at("user://") + DirAccess.get_directories_at("user://"):
		if file.begins_with(own):
			files.append(file)
	files.sort()
	return files


func _put(content: PackedByteArray) -> void:
	var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
	file.store_buffer(content)
	file.close()


## Dnešní uložená hra s jednou změněnou hodnotou, přečtená jako ze souboru.
func _with(key: String, value: Variant) -> SaveData:
	var source := SaveData.new().to_dictionary()
	source[key] = value
	var content: Dictionary = JSON.parse_string(JSON.stringify(source))
	return SaveData.from_dictionary(content)


func _open_main(arguments: PackedStringArray) -> Main:
	var main: Main = auto_free(MAIN.instantiate())
	main.arguments = arguments
	main.save_path = GameFixture.save_path()
	main.saves_to_disk = true
	main.opens_menu = false
	add_child(main)
	main.set_process(false)
	GameFixture.keep_assets()
	return main


## Všechno, co se ukládá, a pokaždé jiné než na začátku hry.
func _full_save() -> SaveData:
	var saved := SaveData.new()
	saved.day = 5
	saved.quest_solved = true
	saved.water_cups = 3
	saved.jump_skill = 0.5
	saved.flight_skill = 0.25
	saved.energy = 0.75
	saved.stone_tries = 8
	saved.has_stick = true
	saved.stick_given = true
	saved.stick = Vector2(6, -2.5)
	saved.stump_open = true
	saved.sickle_taken = true
	saved.meadow_cuts = 3
	saved.map = &"web_meadow"
	saved.things = [&"sickle", &"key"]
	saved.web_cuts = 3
	saved.nest_shown = true
	saved.key_given = true
	saved.spider_home = true
	saved.frog_verses = 2
	saved.deeds = [&"mouse_free", &"leaves_cleared"]
	saved.hearts = 2
	saved.most_hearts = 4
	saved.chick_name = "Žofie"
	return saved


## Kdo do SaveData přidá pole, musí ho přidat i do _full_save(), jinak první kontrola neprojde.
func test_every_saved_field_survives_loading_and_saving_the_game() -> void:
	var saved := _full_save()
	var expected := _full_save()
	var file := SaveFile.new(GameFixture.save_path())
	assert_bool(file.write(saved)).is_true()
	GameFixture.load_game()._save()
	var again := file.read()
	var fresh := SaveData.new()
	var checked := 0
	for property in saved.get_property_list():
		var name := str(property["name"])
		if not int(str(property["usage"])) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		checked += 1
		(
			assert_bool(expected.get(name) == fresh.get(name))
			. override_failure_message("_full_save() nenastavuje %s" % name)
			. is_false()
		)
		(
			assert_bool(again.get(name) == expected.get(name))
			. override_failure_message("%s: po načtení je %s" % [name, again.get(name)])
			. is_true()
		)
	assert_int(checked).is_greater(20)


## Skutky a věci z levelů 3 a 4 a mapa, na které hráč skončil.
func test_progress_of_the_last_levels_survives_loading() -> void:
	var saved := _full_save()
	saved.map = &"bear_forest"
	saved.things = [&"whistle", &"feather"]
	saved.deeds = BearLevel.DONE_BEFORE.duplicate()
	saved.deeds.append_array([&"wolf_called", &"saw_forest", &"feather_found"])
	var file := SaveFile.new(GameFixture.save_path())
	assert_bool(file.write(saved)).is_true()
	var game := GameFixture.load_game()
	assert_str(game.map.resource_path).contains("bear_forest")
	assert_int(game.chick.hearts.value).is_equal(2)
	assert_int(game.chick.hearts.most).is_equal(4)
	game._save()
	var again := file.read()
	assert_str(String(again.map)).is_equal("bear_forest")
	assert_array(again.things).contains_exactly([&"whistle", &"feather"])
	assert_array(again.deeds).contains_exactly(saved.deeds)


func test_training_and_the_spider_at_home_survive_loading() -> void:
	SaveFile.new(GameFixture.save_path()).write(_full_save())
	var game := GameFixture.load_game()
	assert_float(game.chick.leap.jump_skill).is_equal(0.5)
	assert_float(game.chick.leap.flight_skill).is_equal(0.25)
	assert_str(String((game.level as WebLevel).repair.phase)).is_equal("asleep")
	game.chick.leap.jump_skill = 0.75
	game.chick.leap.flight_skill = 1.0
	game._save()
	var again := GameFixture.load_game()
	assert_float(again.chick.leap.jump_skill).is_equal(0.75)
	assert_float(again.chick.leap.flight_skill).is_equal(1.0)


## Prázdný, useknutý, binární, jinak tvarovaný a z novější hry.
func _unreadable() -> Array[PackedByteArray]:
	var whole := JSON.stringify(SaveData.new().to_dictionary())
	var newer := SaveData.new().to_dictionary()
	newer["version"] = SaveData.VERSION + 1
	var contents: Array[PackedByteArray] = [
		PackedByteArray(),
		whole.left(whole.length() / 2).to_utf8_buffer(),
		PackedByteArray([0, 255, 254, 7, 0, 128, 200, 13]),
	]
	for text: String in ["null", "7", '"save"', "[1, 2]", "{}", '{"version":[],"day":{}}']:
		contents.append(text.to_utf8_buffer())
	contents.append(JSON.stringify(newer).to_utf8_buffer())
	return contents


func test_unreadable_save_is_put_aside_before_a_new_game_replaces_it() -> void:
	for content in _unreadable():
		_clean()
		_put(content)
		var errors := ErrorCounter.new()
		OS.add_logger(errors)
		assert_object(SaveFile.new(GameFixture.save_path()).read()).is_null()
		OS.remove_logger(errors)
		assert_int(errors.count).is_equal(0)
		var game := GameFixture.load_game()
		assert_bool(game.is_new).is_true()
		# Dokud nová hra nic neuloží, zůstane soubor na místě.
		assert_int(_files().size()).is_equal(1)
		game._save()
		var backup := GameFixture.save_path() + ".bak"
		assert_array(FileAccess.get_file_as_bytes(backup)).is_equal(content)
		assert_bool(GameFixture.load_game().is_new).is_false()
		game._save()
		assert_int(_files().size()).is_equal(2)


func test_second_unreadable_save_does_not_replace_the_first_backup() -> void:
	var path := GameFixture.save_path()
	for text: String in ["first", "second", "third"]:
		_put(text.to_utf8_buffer())
		GameFixture.load_game()._save()
	assert_str(FileAccess.get_file_as_string(path + ".bak")).is_equal("first")
	assert_str(FileAccess.get_file_as_string(path + ".bak2")).is_equal("second")
	assert_str(FileAccess.get_file_as_string(path + ".bak3")).is_equal("third")


## Zápis vedle nejde, protože na jeho místě je složka. Starší hra to musí přežít.
func test_failed_writing_leaves_the_older_save_alone() -> void:
	var path := GameFixture.save_path()
	var file := SaveFile.new(path)
	assert_bool(file.write(_full_save())).is_true()
	assert_array(_files()).is_equal([path.get_file()])
	DirAccess.make_dir_absolute(path + ".new")
	assert_bool(file.write(SaveData.new())).is_false()
	assert_int(file.read().day).is_equal(5)


func test_new_game_argument_deletes_the_old_save() -> void:
	SaveFile.new(GameFixture.save_path()).write(_full_save())
	assert_int(_open_main([]).game.clock.day).is_equal(5)
	Main._paused.clear()
	assert_bool(_open_main(["--new-game"]).game.is_new).is_true()
	assert_array(_files()).is_empty()


func test_smoke_test_never_reads_or_writes_the_disk() -> void:
	SaveFile.new(GameFixture.save_path()).write(_full_save())
	var before := FileAccess.get_file_as_string(GameFixture.save_path())
	var main := _open_main(["--smoke-test"])
	assert_bool(main.saves_to_disk).is_false()
	assert_object(main.game.hatching).is_not_null()
	main.game._save()
	assert_str(FileAccess.get_file_as_string(GameFixture.save_path())).is_equal(before)


func test_nonsense_numbers_in_a_save_are_put_right() -> void:
	var most: Dictionary[String, int] = {
		"day": 100000,
		"water_cups": 3,
		"stone_tries": 8,
		"meadow_cuts": 3,
		"web_cuts": 3,
		"frog_verses": 100000,
	}
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	for key in most:
		var least := 1 if key == "day" else 0
		for value: float in [-1000.0, -1e300]:
			assert_int(int(str(_with(key, value).get(key)))).is_equal(least)
		for value: float in [1e9, 1e300, 99999999999999999999.0]:
			(
				assert_int(int(str(_with(key, value).get(key))))
				. override_failure_message("%s: %s" % [key, value])
				. is_equal(most[key])
			)
	OS.remove_logger(errors)
	assert_int(errors.count).is_equal(0)


func test_too_many_frog_verses_mean_a_finished_song() -> void:
	var saved := _full_save()
	saved.frog_verses = 99
	SaveFile.new(GameFixture.save_path()).write(saved)
	var song := GameFixture.load_game().level.song
	assert_bool(song.is_over()).is_true()
	assert_int(song.verses).is_equal(3)


## Dřívko v rybníce, za okrajem mapy a na louce, kde ho kuřátko opravdu odložilo.
func test_stick_that_cannot_be_reached_is_back_under_the_stone() -> void:
	var map := GameFixture.new_game().map
	var pond: ObstacleData
	for obstacle in map.obstacles:
		if obstacle.kind == MapData.WATER and (pond == null or obstacle.radius > pond.radius):
			pond = obstacle
	var shore := Walkable.new(map).nearest_free(pond.position, 0.4, [])
	var places: Dictionary[Vector2, Vector2] = {
		pond.position: map.stone, Vector2(500, 0): map.stone, shore: shore
	}
	for place in places:
		var saved := SaveData.new()
		saved.water_cups = WaterQuest.NEEDED
		saved.stone_tries = StoneQuest.NEEDED
		saved.stick = place
		SaveFile.new(GameFixture.save_path()).write(saved)
		var game := GameFixture.load_game()
		assert_vector(game.meadow.stick.position).is_equal(places[place])
		assert_bool(GameFixture.walk_to(game, places[place])).is_true()
		assert_str(String(game.context())).is_equal("stick")


func test_things_and_deeds_are_texts_without_repeating() -> void:
	for key: String in ["things", "deeds"]:
		var data := _with(key, [1, null, {}, "key", [], true, "key", "new_thing"])
		# Neznámé jméno zůstane, může být z novější úpravy hry.
		assert_array(data.get(key)).is_equal([&"key", &"new_thing"])


func test_map_is_only_a_folder_with_a_map() -> void:
	for map in ResourceLoader.list_directory("res://content/maps"):
		var id := map.trim_suffix("/")
		assert_str(String(_with("map", id).map)).is_equal(id)
	for nonsense: Variant in ["../maps/web_meadow", "web_meadow/../wolf_forest", "moon", "", 7]:
		assert_str(String(_with("map", nonsense).map)).is_equal("meadow")


func test_unknown_icon_is_left_out_without_an_error_every_frame() -> void:
	var canvas: Control = auto_free(Control.new())
	var frames: Array[int] = [0]
	canvas.draw.connect(
		func() -> void:
			frames[0] += 1
			Icons.draw(canvas, &"banana", Vector2.ZERO, 20.0)
			Icons.draw(canvas, &"key", Vector2.ZERO, 20.0)
	)
	add_child(canvas)
	await await_idle_frame()
	var errors := ErrorCounter.new()
	OS.add_logger(errors)
	for _i in 5:
		canvas.queue_redraw()
		await await_idle_frame()
	OS.remove_logger(errors)
	assert_int(frames[0]).is_greater(3)
	assert_int(errors.count).is_equal(0)


## Pírko je milník: kdo hru hned po něm vypne, má ho a stojí na kraji medvědího lesa.
func test_found_feather_is_saved_at_once() -> void:
	for id: String in ["red", "rainbow"]:
		GameFixture.forget_save()
		var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
		var game := Game.new(data, SaveFile.new(GameFixture.save_path()))
		BearLevel.prepare(game.chick)
		game.visit(&"bear_forest")
		game.chick.hearts.value = 2
		game.chick.position = game.map.places[&"feather"] + Vector2(0, 1.6)
		GameFixture.run(game, 0.2)
		var again := Game.new(data, SaveFile.new(GameFixture.save_path()))
		assert_object(again.level).is_instanceof(BearLevel)
		assert_vector(again.chick.position).is_equal(again.map.door)
		assert_array(again.chick.things).contains([&"feather"])
		assert_int(again.chick.hearts.value).is_equal(2)
		GameFixture.run(again, 0.5)
		assert_int(again.chick.things.count(&"feather")).is_equal(1)


## Zkušená píšťalka po načtení nepulzuje, nic jiného se ale mimo domeček neuloží (H23).
func test_first_whistle_is_remembered_and_nothing_else_is_saved() -> void:
	var game := GameFixture.new_game()
	game.chick.deeds = [&"mouse_free", &"branch_cut", &"trap_open", FreeWolf.FREE]
	game.chick.things = [&"whistle"]
	game._save()
	game.chick.remember(&"feather_found")
	game.chick.energy.value = 0.3
	game.whistle()
	var saved := SaveFile.new(GameFixture.save_path()).read()
	assert_array(saved.deeds).contains([FreeWolf.CALLED]).not_contains([&"feather_found"])
	assert_float(saved.energy).is_greater(0.9)
	game.whistle()
	assert_int(game._saved.deeds.count(FreeWolf.CALLED)).is_equal(1)
	assert_array(GameFixture.load_game().chick.deeds).contains([FreeWolf.CALLED])
