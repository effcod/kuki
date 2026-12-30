extends "res://tests/finale_suite.gd"
## Stav světa po závěru podle docs/specs/024-finale.md: máma, volné mapy a pírko ve schránce.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
const MAILBOX := Vector2(-5.35, -2.1)

# Po animaci, i po načtení → máma je u domečku, vlk v pelíšku a druhé kuřátko s hráčem


func test_everyone_is_at_home_in_the_morning() -> void:
	for id in CHICKS:
		_finish(id)
		_check_morning(id)
		_load(id)
		_check_morning(id)


func _check_morning(id: StringName) -> void:
	assert_bool(_game.level is MeadowLevel).is_true()
	assert_float(_game.darkness()).is_equal(0.0)
	assert_float(_game.clock.time).is_less(0.05)
	assert_float(_game.chick.energy.value).is_equal(1.0)
	var mother := _game.meadow.mother
	assert_bool(mother.is_home()).is_true()
	assert_vector(mother.character.position).is_equal(Vector2(-3.9, -2.3))
	assert_float(mother.character.position.distance_to(_game.map.door)).is_between(2.5, 5.0)
	assert_vector(_game.wolf.character.position).is_equal(BED)
	assert_str(_action(_game.wolf.character)).is_equal("sleep")
	assert_str(String(_game.chick.data.id)).is_equal(String(id))
	assert_str(String(_game.friend.chick.data.id)).is_equal("rainbow" if id == &"red" else "red")
	assert_float(_game.friend.chick.position.distance_to(_game.chick.position)).is_less(2.0)


func test_mother_is_not_home_before_the_finale() -> void:
	_start()
	assert_bool(_game.meadow.mother.is_home()).is_false()
	var kinds := _game.meadow.obstacles().map(
		func(one: ObstacleData) -> StringName: return one.kind
	)
	assert_array(kinds).not_contains([&"mother"])


func test_mother_stands_in_nobodys_way() -> void:
	_finish()
	var map := _game.map
	var at := _game.meadow.mother.character.position
	var radius := _game.meadow.mother.character.data.radius
	for i in map.path.size() - 1:
		var near := Geometry2D.get_closest_point_to_segment(at, map.path[i], map.path[i + 1])
		assert_float(near.distance_to(at)).is_greater(radius + 0.7)
	for soil in map.soils:
		assert_float(at.distance_to(Vector2(soil.x, soil.y))).is_greater(radius + soil.z)
	for obstacle in map.obstacles:
		var gap := at.distance_to(obstacle.position) - obstacle.radius - radius
		assert_float(gap).override_failure_message("Moc blízko: %s" % obstacle.kind).is_greater(0.1)
	# Všude, kam se dalo dojít bez ní, se dá dojít i s ní, jen skrz ni ne.
	var others := _game.level.obstacles()
	assert_int(_game.meadow.mother.obstacles().size()).is_equal(1)
	var free: Array[ObstacleData] = []
	free.assign(others.filter(func(one: ObstacleData) -> bool: return one.kind != &"mother"))
	var before := GameFixture.reachable(_game, map.door, free)
	var now := GameFixture.reachable(_game, map.door, others)
	var reach := radius + _game.chick.data.radius
	for cell: Vector2i in before:
		if (Vector2(cell) * GameFixture.CELL).distance_to(at) > reach + 0.01:
			assert_bool(now.has(cell)).override_failure_message(str(cell)).is_true()


func test_chick_cannot_walk_through_mother() -> void:
	_finish()
	var at := _game.meadow.mother.character.position
	_game.chick.position = at + Vector2(0, 2.0)
	var nearest := INF
	for _i in 90:
		_game.tick(TICK, Vector2.UP)
		nearest = minf(nearest, _game.chick.position.distance_to(at))
	assert_float(nearest).is_greater(1.0)


func test_mother_greets_the_chick_and_sleeps_at_night() -> void:
	_finish()
	_game.clock.day_seconds = 100000.0
	var mother := _game.meadow.mother.character
	_game.chick.position = Vector2(3.0, 0.5)
	GameFixture.run(_game, 1.0)
	_heard.clear()
	_game.chick.position = mother.position + Vector2(0, 2.0)
	GameFixture.run(_game, 5.0)
	# Jednou, dokud kuřátko neodejde a nevrátí se.
	assert_int(_heard[&"mother_greeted"].size()).is_equal(1)
	_game.chick.position = Vector2(3.0, 0.5)
	GameFixture.run(_game, 0.5)
	_game.chick.position = mother.position + Vector2(0, 2.0)
	GameFixture.run(_game, 0.5)
	assert_int(_heard[&"mother_greeted"].size()).is_equal(2)
	_game.clock.time = DayClock.DUSK + 0.01
	GameFixture.run(_game, 3.0)
	assert_str(_action(mother)).is_equal("sleep")


func test_mother_sleeps_while_the_chick_sleeps() -> void:
	_finish()
	_game.chick.position = _game.meadow.mother.character.position + Vector2(0, 2.0)
	GameFixture.run(_game, 1.0)
	_game.clock.time = 0.9
	GameFixture.run(_game, 3.0)
	assert_bool(_game.is_sleeping()).is_true()
	assert_str(_action(_game.meadow.mother.character)).is_equal("sleep")


func test_all_maps_stay_open() -> void:
	for id in CHICKS:
		_finish(id)
		for map in MAPS:
			_game.visit(map)
			var from := _game.chick.position
			var moved := 0.0
			for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				GameFixture.run(_game, 0.5, way)
				moved = maxf(moved, _game.chick.position.distance_to(from))
			assert_object(_game.finale).is_null()
			assert_float(moved).override_failure_message(map).is_greater(0.5)


# Na schránce je „!“, uvnitř je zelené pírko, kuřátko si ho vezme a ukáže se fotografie s tátou


func test_chick_takes_the_green_feather_from_the_mailbox() -> void:
	for id in CHICKS:
		_finish(id)
		var letter := _game.meadow.letter
		assert_bool(letter.is_waiting()).is_true()
		assert_vector(letter.at).is_equal_approx(MAILBOX, Vector2.ONE * 0.5)
		assert_bool(GameFixture.walk_to(_game, letter.at + Vector2(0, 0.9), 0.4)).is_true()
		# Tlačítko otevírá schránku, co je v ní, ještě neprozradí (H330).
		assert_str(String(_game.context())).is_equal("mailbox")
		_game.act()
		GameFixture.run(_game, 1.5)
		assert_bool(_game.chick.things.has(&"feather_green")).is_true()
		assert_array(_heard.keys()).contains([&"green_feather_found"])
		assert_str(String(_game.chick.icon())).is_equal("photo_father")
		_check_empty_mailbox()
		# Pírko zůstane i po vypnutí hry a podruhé nepřijde.
		_load(id)
		assert_bool(_game.chick.things.has(&"feather_green")).is_true()
		_game.chick.position = _game.meadow.letter.at + Vector2(0, 0.9)
		_check_empty_mailbox()


func _check_empty_mailbox() -> void:
	assert_bool(_game.meadow.letter.is_waiting()).is_false()
	assert_array([&"mailbox", &"feather_green"]).not_contains([_game.context()])


func test_mailbox_is_empty_before_the_finale() -> void:
	_start()
	_game.chick.position = _game.meadow.letter.at + Vector2(0, 0.9)
	GameFixture.run(_game, 0.2)
	_check_empty_mailbox()
