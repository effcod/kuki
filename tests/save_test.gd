extends GdUnitTestSuite
## Ukládání: co přežije uložení a načtení a co se stane s poškozenou hrou. Meze načtených hodnot
## hlídá save_bounds_test.gd.

const MAIN: PackedScene = preload("res://world/main.tscn")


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


func _open_main(arguments: PackedStringArray) -> Main:
	var main: Main = auto_free(MAIN.instantiate())
	main.arguments = arguments
	main.save_path = GameFixture.save_path()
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
	saved.water_cups = WaterQuest.NEEDED
	saved.water_done = true
	saved.poured_on = 4
	saved.thirsty_on = 6
	saved.jump_skill = 0.5
	saved.flight_skill = 0.25
	saved.energy = 0.75
	saved.has_eaten = true
	saved.nights_outside = 2
	saved.is_rainbow = true
	saved.stone_tries = StoneQuest.NEEDED
	saved.stone_rolled = true
	saved.has_stick = true
	saved.stick_given = true
	saved.stick = Vector2(6, -2.5)
	saved.stump_open = true
	saved.sickle_taken = true
	saved.meadow_cuts = 3
	saved.map = &"web_meadow"
	saved.things = [&"sickle", &"key"]
	saved.web_cuts = WebLevel.WEB_CUTS
	saved.nest_shown = true
	saved.key_given = true
	saved.spider_home = true
	saved.frog_verses = 2
	# V těžší hře kouše i pavouk, srdíčka jsou proto vidět už u jezera.
	saved.deeds = [&"mouse_free", &"leaves_cleared", &"saw_forest"]
	saved.hearts = 2
	saved.most_hearts = 4
	saved.chick_name = "Žofie"
	saved.difficulty = &"hard"
	saved.rocks_seed = 123456789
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
	saved.deeds.append_array([&"wolf_called", &"saw_forest"])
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
		# Hra, ta před ní a odložená nečitelná.
		assert_int(_files().size()).is_equal(3)


func test_second_unreadable_save_does_not_replace_the_first_backup() -> void:
	var path := GameFixture.save_path()
	for text: String in ["first", "second", "third"]:
		_put(text.to_utf8_buffer())
		GameFixture.load_game()._save()
	assert_str(FileAccess.get_file_as_string(path + ".bak")).is_equal("first")
	assert_str(FileAccess.get_file_as_string(path + ".bak2")).is_equal("second")
	assert_str(FileAccess.get_file_as_string(path + ".bak3")).is_equal("third")


## Telefon může aplikaci zabít kdykoli. Když poslední hru nejde přečíst, použije se ta před ní.
func test_damaged_save_falls_back_to_the_one_before() -> void:
	var path := GameFixture.save_path()
	for content in _unreadable():
		_clean()
		var file := SaveFile.new(path)
		for day: int in [5, 6]:
			var saved := _full_save()
			saved.day = day
			assert_bool(file.write(saved)).is_true()
		assert_int(file.read().day).is_equal(6)
		_put(content)
		assert_int(file.read().day).is_equal(5)
		assert_bool(file.is_unreadable()).is_false()
		# Další uložení poškozenou odloží a tu před ní nezahodí.
		GameFixture.load_game()._save()
		assert_int(file.read().day).is_equal(5)
		assert_array(FileAccess.get_file_as_bytes(path + ".bak")).is_equal(content)


## Hra ze starší verze se nepřevádí (H781): zmizí i s tou předchozí a hráč začne novou bez hlášky.
## Poškozená a novější vedle ní zůstanou, jak byly.
func test_save_from_an_older_version_is_deleted_and_nothing_else() -> void:
	var path := GameFixture.save_path()
	var outdated: Array[PackedByteArray] = []
	for version: int in [1, SaveData.VERSION - 1]:
		var older := _full_save().to_dictionary()
		older["version"] = version
		outdated.append(JSON.stringify(older).to_utf8_buffer())
	for content in outdated:
		_clean()
		_put(content)
		DirAccess.copy_absolute(path, path + ".old")
		# Hned první otázka smí být, jestli se hra ztratila.
		assert_bool(SaveFile.new(path).is_unreadable()).is_false()
		assert_array(_files()).is_empty()
		var game := GameFixture.load_game()
		assert_bool(game.is_new).is_true()
		game._save()
		game._save()
		assert_int(_files().size()).is_equal(2)
		assert_bool(GameFixture.load_game().is_new).is_false()
	for content in _unreadable():
		_clean()
		_put(outdated[-1])
		DirAccess.rename_absolute(path, path + ".old")
		_put(content)
		assert_bool(SaveFile.new(path).is_unreadable()).is_true()
		assert_array(_files()).is_equal([path.get_file()])
		GameFixture.load_game()._save()
		assert_array(FileAccess.get_file_as_bytes(path + ".bak")).is_equal(content)


func test_missing_last_save_falls_back_to_the_one_before() -> void:
	var file := SaveFile.new(GameFixture.save_path())
	file.write(_full_save())
	file.write(_full_save())
	DirAccess.remove_absolute(GameFixture.save_path())
	assert_int(file.read().day).is_equal(5)


func test_only_a_save_that_cannot_be_read_at_all_is_lost() -> void:
	var file := SaveFile.new(GameFixture.save_path())
	assert_bool(file.is_unreadable()).is_false()
	_put("nesmysl".to_utf8_buffer())
	assert_bool(file.is_unreadable()).is_true()
	assert_bool(SaveFile.new(SaveFile.NOWHERE).is_unreadable()).is_false()


## Smazaná hra leží vedle, aby ji dospělý mohl vrátit, sama ale už neožije.
func test_erased_save_is_set_aside_and_never_comes_back_by_itself() -> void:
	var file := SaveFile.new(GameFixture.save_path())
	for is_last_broken: bool in [false, true]:
		for _i in 3:
			file.write(_full_save())
		if is_last_broken:
			_put("useknuté".to_utf8_buffer())
		assert_bool(file.erase()).is_true()
		assert_array(_files()).is_equal([file._erased().get_file()])
		assert_object(file.read()).is_null()
		assert_bool(file.is_unreadable()).is_false()
		# Další mazání, kdy už není co, odloženou hru nechá být.
		assert_bool(file.erase()).is_true()
		assert_int(SaveFile.new(file._erased()).read().day).is_equal(_full_save().day)
	# Vrátit ji jde pouhým přejmenováním.
	DirAccess.rename_absolute(file._erased(), GameFixture.save_path())
	assert_int(file.read().day).is_equal(_full_save().day)


func test_save_that_cannot_be_read_is_erased_too() -> void:
	_put("useknuté".to_utf8_buffer())
	assert_bool(SaveFile.new(GameFixture.save_path()).erase()).is_true()
	assert_array(_files()).is_empty()


## Zápis vedle nejde, protože na jeho místě je složka. Starší hra to musí přežít.
func test_failed_writing_leaves_the_older_save_alone() -> void:
	var path := GameFixture.save_path()
	var file := SaveFile.new(path)
	assert_bool(file.write(_full_save())).is_true()
	assert_array(_files()).is_equal([path.get_file()])
	DirAccess.make_dir_absolute(path + ".new")
	assert_bool(file.write(SaveData.new())).is_false()
	assert_int(file.read().day).is_equal(5)


## Zkušební spuštění hráčovu hru nečte, nepřepíše ani nesmaže. Samotné --at je také zkouška.
func test_trial_runs_never_read_or_write_the_disk() -> void:
	SaveFile.new(GameFixture.save_path()).write(_full_save())
	assert_int(_open_main([]).game.clock.day).is_equal(5)
	Main._paused.clear()
	var before := FileAccess.get_file_as_string(GameFixture.save_path())
	var trials: Array[PackedStringArray] = [
		["--smoke-test"],
		["--new-game"],
		["--map=web_meadow", "--at=frog"],
		["--at=gift"],
		["--finale"],
		["--difficulty=hard"],
	]
	for arguments in trials:
		assert_bool(Main.is_trial(arguments)).is_true()
		var game := _open_main(arguments).game
		assert_bool(game.is_new).override_failure_message(str(arguments)).is_true()
		game._save()
		assert_str(FileAccess.get_file_as_string(GameFixture.save_path())).is_equal(before)
		assert_int(_files().size()).is_equal(1)
	assert_bool(Main.is_trial([])).is_false()


func test_too_many_frog_verses_mean_a_finished_song() -> void:
	var saved := _full_save()
	saved.frog_verses = 99
	SaveFile.new(GameFixture.save_path()).write(saved)
	var song := GameFixture.load_game().level.song
	assert_bool(song.is_over()).is_true()
	assert_int(song.verses).is_equal(3)
