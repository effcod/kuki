extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/011-wolf-forest.md.

const CHICKS: Array[String] = ["red", "rainbow"]
const FAR_SHORE := Vector2(21.4, 0.2)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()
	_open("red")


func after() -> void:
	GameFixture.forget_save()


func _open(chick: String) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % chick)
	_game = GameFixture.open(data)
	GameFixture.go_to_second_map(_game)
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _go_to_forest() -> void:
	_game.chick.position = FAR_SHORE
	GameFixture.run(_game, 1.5, Vector2.RIGHT)


func _map_name() -> String:
	return _game.map.resource_path.get_base_dir().get_file()


func test_both_chicks_walk_to_the_forest_and_back_home() -> void:
	for chick in CHICKS:
		GameFixture.forget_save()
		_open(chick)
		(_game.level as WebLevel).song.finish()
		_go_to_forest()
		assert_str(_map_name()).is_equal("wolf_forest")
		GameFixture.run(_game, 1.0)
		assert_str(_map_name()).is_equal("wolf_forest")
		GameFixture.run(_game, 1.5, Vector2.LEFT)
		assert_str(_map_name()).is_equal("web_meadow")
		assert_float(_game.chick.position.x).is_greater(18.0)
		_game.chick.position = _game.map.gates[0].place
		_game.tick(GameFixture.TICK)
		assert_str(_map_name()).is_equal("meadow")


func test_every_place_in_the_forest_can_be_reached() -> void:
	_go_to_forest()
	var cells := GameFixture.reachable(_game, _game.chick.position, _game.level.obstacles())
	var places := _game.map.places
	for place: Vector2 in [
		places[&"bush"] + Vector2(0, 1.6),
		places[&"pond"] + Vector2(0, -2.8),
		places[&"thicket"] + Vector2(0, 1.0),
		places[&"wolf"] + Vector2(0, 2.6),
		places[&"wolf"] + Vector2(0, -2.6),
		places[&"forest"],
		_game.map.soil_center(0),
	]:
		var cell := Vector2i((place / GameFixture.CELL).round())
		assert_bool(cells.has(cell)).override_failure_message(str(place)).is_true()


func test_dark_forest_cannot_be_crossed() -> void:
	_go_to_forest()
	var cells := GameFixture.reachable(_game, _game.chick.position, _game.level.obstacles())
	for cell: Vector2i in cells:
		assert_float(cell.x * GameFixture.CELL).is_less(16.0)
	_game.chick.leap.flight_skill = 1.0
	for y: float in [-6.0, -3.0, 0.3, 3.0, 6.0]:
		_game.chick.position = Vector2(13.4, y)
		_game.chick.facing = Vector2.RIGHT
		_game.chick.leap.running = 2.0
		_game.jump()
		GameFixture.run(_game, 3.0, Vector2.RIGHT)
		assert_float(_game.chick.position.x).is_less(16.0)


func test_tired_chick_reaches_the_worms_in_time() -> void:
	_go_to_forest()
	_game.chick.energy.value = 0.3
	assert_bool(GameFixture.walk_to(_game, _game.map.soil_center(0))).is_true()
	assert_bool(_game.is_sleeping()).is_false()
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 0.1)
	assert_array(_seen).contains([&"worm_found"])
	assert_float(_game.chick.energy.value).is_greater(0.4)


func test_night_in_the_forest_is_a_night_outside_and_the_game_goes_on() -> void:
	_go_to_forest()
	var place := _game.chick.position
	_game.clock.time = DayClock.NIGHT
	GameFixture.run(_game, Game.SLEEP_SECONDS + 0.3)
	assert_int(_game.clock.day).is_equal(2)
	assert_str(_map_name()).is_equal("wolf_forest")
	assert_float(_game.chick.position.distance_to(place)).is_less(0.1)
	# Uložený je jen příchod do levelu, noc venku nic neukládá.
	assert_int(SaveFile.new(GameFixture.save_path()).read().day).is_equal(1)


func test_pond_can_be_left_after_a_fall() -> void:
	_go_to_forest()
	_game.chick.position = _game.map.places[&"pond"]
	assert_bool(_game.is_in_water()).is_true()
	GameFixture.run(_game, 6.0, Vector2.UP)
	assert_bool(_game.is_in_water()).is_false()
