extends GdUnitTestSuite
## Náhodná chůze po mapě bear_forest: nikde neprojde překážkou, nevypadne ven a nezasekne se.


func after() -> void:
	GameFixture.forget_save()


func test_random_walk_never_enters_obstacle_or_leaves_or_gets_stuck() -> void:
	var game := GameFixture.new_game()
	game.visit(&"bear_forest")
	assert_str(GameFixture.random_walk(game)).is_empty()


func test_important_places_are_reachable_and_the_bear_cannot_be_avoided() -> void:
	var game := GameFixture.new_game()
	game.visit(&"bear_forest")
	var places := game.map.places
	var cells := GameFixture.reachable(game, game.map.door, [])
	for place: Vector2 in [
		places[&"feather"] + Vector2(0, 1.5),
		places[&"tree"],
		places[&"log"] + Vector2(0, 1.25),
		places[&"hive"],
		places[&"bear_exit"],
		places[&"wolf_from"],
		places[&"burrow_1"],
		places[&"burrow_2"],
		places[&"burrow_3"],
		places[&"burrow_4"],
		places[&"burrow_5"],
		places[&"burrow_6"],
		game.map.soil_center(0)
	]:
		var cell := Vector2i((place / GameFixture.CELL).round())
		assert_bool(cells.has(cell)).override_failure_message(str(place)).is_true()
	var zone := ObstacleData.create(&"bear", places[&"bear"], 6.6)
	cells = GameFixture.reachable(game, game.map.door, [zone])
	for cell: Vector2i in cells:
		assert_float(cell.x * GameFixture.CELL).is_less(0.0)


func test_border() -> void:
	var game := GameFixture.new_game()
	game.visit(&"bear_forest")
	var walkable := Walkable.new(game.map)
	for i in 72:
		var stop := walkable.move(Vector2.from_angle(TAU * i / 72.0) * 40.0, Vector2.ZERO, 0.4)
		var nearest := INF
		for bush in game.map.border_bushes():
			nearest = minf(nearest, bush.distance_to(stop))
		if walkable.is_free(stop, 0.4):
			for obstacle in game.map.obstacles:
				nearest = minf(nearest, stop.distance_to(obstacle.position) - obstacle.radius)
			assert_float(nearest).override_failure_message(str(stop)).is_less(1.3)
