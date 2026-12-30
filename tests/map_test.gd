extends GdUnitTestSuite
## Mapy: okraj drží a všude důležitě se dá dojít. Chůzi po každé mapě zkouší walk_*_test.gd.


func test_all_important_places_are_reachable() -> void:
	var game := GameFixture.new_game()
	var cells: Dictionary[Vector2i, Vector2i] = GameFixture.reachable(
		game, game.map.door, [game.meadow.stone]
	)
	var places: Array[Vector2] = [game.map.door, game.map.exit, GameFixture.nest(game)]
	places.append(game.map.stone + Vector2(0, 1.1))
	places.append(game.map.gift + Vector2(0, 0.5))
	places.append(game.map.stump + Vector2(0, 1.1))
	places.append(game.map.bowl + Vector2(0, WaterQuest.BOWL_REACH - 0.2))
	for i in game.map.soils.size():
		places.append(game.map.soil_center(i))
	for place in places:
		var cell := Vector2i((place / GameFixture.CELL).round())
		assert_bool(cells.has(cell)).override_failure_message("Nedojde na %s" % place).is_true()


func test_border_is_a_closed_hedge() -> void:
	var game := GameFixture.new_game()
	_border_is_a_closed_hedge(game)
	GameFixture.go_to_second_map(game)
	_border_is_a_closed_hedge(game)
	game.visit(&"wolf_forest")
	_border_is_a_closed_hedge(game)


func _border_is_a_closed_hedge(game: Game) -> void:
	var bushes := game.map.border_bushes()
	for i in bushes.size():
		var gap := bushes[i].distance_to(bushes[(i + 1) % bushes.size()])
		assert_float(gap).is_less(2.0 * game.chick.data.radius + 0.4)
	for i in 72:
		var out := Vector2.from_angle(TAU * i / 72.0)
		var walkable := Walkable.new(game.map)
		var stop := out * 5.0
		var edge := out * 40.0
		stop = walkable.move(edge * 0.999, Vector2.ZERO, game.chick.data.radius)
		var nearest := INF
		for bush in bushes:
			nearest = minf(nearest, bush.distance_to(stop))
		if not walkable.is_free(stop, game.chick.data.radius):
			continue
		# Místo keřů může okraj držet i jiná viditelná překážka: domeček, voda nebo vysoká tráva.
		for obstacle in game.map.obstacles:
			nearest = minf(nearest, stop.distance_to(obstacle.position) - obstacle.radius)
		assert_float(nearest).override_failure_message("Neviditelná zeď na %s" % stop).is_less(1.3)


## Shader země má pole pevné délky. Co se nevejde, by na mapě chybělo.
func test_ground_of_every_map_fits_into_the_shader() -> void:
	var shader := FileAccess.get_file_as_string("res://world/ground.gdshader")
	for field: String in ["path_points[16]", "soils[8]", "waters[16]"]:
		assert_str(shader).contains(field)
	assert_int(Meadow.MOST_PATH_POINTS).is_equal(16)
	assert_int(Meadow.MOST_SOILS).is_equal(8)
	assert_int(Meadow.MOST_WATERS).is_equal(16)
	var folders := DirAccess.get_directories_at("res://content/maps")
	assert_int(folders.size()).is_greater_equal(3)
	for folder in folders:
		var map: MapData = load("res://content/maps/%s/map.tres" % folder)
		# S otevřenými přechody je cesta nejdelší.
		var path := Meadow.path_of(map, true).size()
		assert_int(path).override_failure_message("%s: cesta %d" % [folder, path]).is_less_equal(16)
		var soils := map.soils.size()
		assert_int(soils).override_failure_message("%s: hlín %d" % [folder, soils]).is_less_equal(8)
		var waters := Meadow.waters_of(map).size()
		assert_int(waters).override_failure_message("%s: vod %d" % [folder, waters]).is_less_equal(
			16
		)


func test_too_many_soils_are_reported_and_cut_off() -> void:
	assert_int(Meadow._fitting(8, 8)).is_equal(8)
	await (
		assert_error(func() -> void: assert_int(Meadow._fitting(9, 8)).is_equal(8))
		. is_push_error("Zem unese nejvýš 8 míst, mapa jich má 9.")
	)
