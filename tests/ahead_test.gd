extends GdUnitTestSuite
## Velké soubory první mapy se načtou předem a mapa je pak najde v paměti.


func test_all_files_exist() -> void:
	var files := Ahead.FILES + Ahead.COMMON
	for map in Ahead.OF_MAPS:
		assert_bool(Levels.exists(map)).is_true()
		files.append_array(Ahead.OF_MAPS[map])
	for file in files:
		assert_bool(ResourceLoader.exists(file)).override_failure_message(file).is_true()


func test_files_wait_in_memory() -> void:
	# Předchozí sada už mohla načíst mapu a držet jen část souborů, zbytek by se pak nečetl.
	Ahead.take()
	Ahead._kept.clear()
	Ahead.start()
	Ahead.take()
	for file in Ahead.FILES:
		assert_bool(ResourceLoader.has_cached(file)).override_failure_message(file).is_true()


func test_second_start_loads_nothing_again() -> void:
	Ahead.start()
	Ahead.take()
	var kept := Ahead._kept.size()
	Ahead.start()
	Ahead.take()
	assert_int(Ahead._kept.size()).is_equal(kept)


## Bez toho by se velký obrázek četl až při stavbě a ta by na chvíli zastavila stopy ve tmě.
## Modely se tu nepoznají, po postavení těla v paměti nezůstanou.
func test_big_pictures_of_every_map_are_read_ahead() -> void:
	GameFixture._assets.clear()
	Ahead.take()
	Ahead._kept.clear()
	Ahead.let_go()
	var pictures := _pictures("res://assets")
	var chick: ChickBody = auto_free(ChickBody.new())
	add_child(chick)
	chick.build(&"red")
	var game := GameFixture.new_game()
	for id: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
		if id == &"bear_forest":
			BearLevel.prepare(game.chick)
		game.visit(id)
		var before := pictures.filter(ResourceLoader.has_cached)
		var meadow := Meadow.new()
		add_child(meadow)
		meadow.build(game.map)
		var story := Story.open(game.level)
		story.chick = chick
		story.friend = chick
		add_child(story)
		var known: Array = Ahead.COMMON + Ahead.OF_MAPS[id]
		if id == Levels.FIRST:
			known += Ahead.FILES
		var read := 0
		for file: String in pictures.filter(ResourceLoader.has_cached):
			if not before.has(file):
				read += 1
				assert_bool(known.has(file)).override_failure_message(file).is_true()
		assert_int(read).is_greater(5)
		story.free()
		meadow.free()
	GameFixture.forget_everything()


## Obrázky od 100 kB.
func _pictures(folder: String) -> Array:
	var found := []
	for file in ResourceLoader.list_directory(folder):
		var path := folder.path_join(file)
		if file.ends_with("/"):
			found.append_array(_pictures(path.trim_suffix("/")))
		elif (
			file.ends_with(".png") and FileAccess.open(path, FileAccess.READ).get_length() > 100000
		):
			found.append(path)
	return found
