extends GdUnitTestSuite
## Meze načtených hodnot: nesmysl v uložené hře nesmí hru rozbít.


func after_test() -> void:
	GameFixture.forget_save()


## Dnešní uložená hra s jednou změněnou hodnotou, přečtená jako ze souboru.
func _with(key: String, value: Variant) -> SaveData:
	var source := SaveData.new().to_dictionary()
	source[key] = value
	var content: Dictionary = JSON.parse_string(JSON.stringify(source))
	return SaveData.from_dictionary(content)


func test_nonsense_numbers_in_a_save_are_put_right() -> void:
	var most: Dictionary[String, int] = {
		"day": 100000,
		"nights_outside": 100000,
		# Nedodělanému vždycky aspoň jednou chybí.
		"water_cups": WaterQuest.NEEDED - 1,
		"stone_tries": StoneQuest.NEEDED - 1,
		"meadow_cuts": 3,
		"web_cuts": WebLevel.WEB_CUTS - 1,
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


func test_nonsense_number_of_rocks_still_lays_them_out() -> void:
	for nonsense: Variant in [-5, 1e300, "x", null, []]:
		var number: int = _with("rocks_seed", nonsense).rocks_seed
		assert_int(number).is_between(0, SaveData.MOST_SEED)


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
		saved.water_done = true
		saved.thirsty_on = 3
		saved.stone_rolled = true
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
