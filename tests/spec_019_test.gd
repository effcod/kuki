extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/019-bear-forest.md, každý za obě kuřátka.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const FULL_ENERGY := 1.0

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


## Kuřátko stojí na konci levelu 3 před tmavým lesem.
func _stand_before_dark_forest(id: StringName, deeds: Array[StringName]) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_game.chick.deeds = deeds.duplicate()
	_game.visit(&"wolf_forest")
	_game._appear_at(Vector2(14.2, 0.3))


## Vlk je volný, píšťalku už kuřátko má a stojí na kraji medvědího lesa.
func _enter_bear_forest(id: StringName) -> void:
	_stand_before_dark_forest(id, BearLevel.DONE_BEFORE)
	GameFixture.run(_game, 2.0, Vector2.RIGHT)
	assert_str(_map_name()).is_equal("bear_forest")


func _map_name() -> String:
	return _game.map.resource_path.get_base_dir().get_file()


func _bear() -> Character:
	return (_game.level as BearLevel).bear.character


func _is_watched() -> bool:
	return _game.level is BearLevel and (_game.level as BearLevel).bear.phase == &"watching"


## Dojde k cíli jako hráč, jen přáním směru. Když medvěd otevře oko, počká, až ho zavře (020).
## Kolem čeho nechce, je v avoids.
## Vrátí, jak blízko cestou bylo k medvědovi, INF, když tam nedošlo nebo tu medvěd není.
func _walk(to: Vector2, avoids: Array[ObstacleData] = []) -> float:
	var finder := Pathfinder.new(_game.map, _game.chick.data.radius)
	var nearest := 99.0
	for place in finder.path(_game.chick.position, to, _game.level.obstacles() + avoids):
		for _i in 600:
			var gap := place - _game.chick.position
			if gap.length() < 0.1:
				break
			_game.chick.energy.value = FULL_ENERGY
			while _is_watched():
				_game.tick(GameFixture.TICK)
			_game.tick(GameFixture.TICK, gap.normalized() * minf(1.0, gap.length() * 8.0))
			if _game.level is BearLevel:
				nearest = minf(nearest, _game.chick.position.distance_to(_bear().position))
	return nearest if _game.chick.position.distance_to(to) < 0.4 else INF


func test_map_is_about_44_by_26_meters_and_darker_than_the_others() -> void:
	var forest: MapData = load("res://content/maps/bear_forest/map.tres")
	assert_vector(forest.half_size * 2.0).is_equal(Vector2(44, 26))
	assert_float(forest.gloom).is_equal(1.0)
	for id: String in ["meadow", "web_meadow", "wolf_forest"]:
		var other: MapData = load("res://content/maps/%s/map.tres" % id)
		assert_float(other.gloom).is_equal(0.0)


func test_dark_forest_is_closed_until_the_wolf_is_free() -> void:
	for id in CHICKS:
		for is_trap_open: bool in [false, true]:
			_stand_before_dark_forest(id, [])
			if is_trap_open:
				# Vlk je venku, ale píšťalku kuřátku ještě nedal.
				_game.chick.remember(&"trap_open")
			var level := _game.level as ForestLevel
			assert_bool(level.is_gate_open(_game.map.gates[0])).is_true()
			assert_bool(level.is_gate_open(_game.map.gates[1])).is_false()
			GameFixture.run(_game, 3.0, Vector2.RIGHT)
			assert_str(_map_name()).is_equal("wolf_forest")
			assert_float(_game.chick.position.x).is_less(15.0)
			var cells := GameFixture.reachable(_game, _game.chick.position, level.obstacles())
			for cell: Vector2i in cells:
				assert_float(cell.x * GameFixture.CELL).is_less(16.0)


func test_passage_opens_when_the_wolf_gives_the_whistle() -> void:
	for id in CHICKS:
		_stand_before_dark_forest(id, [&"mouse_free", &"branch_cut", &"wolf_fed"])
		_game._appear_at(_game.map.places[&"wolf"] + Vector2(0, 2.0))
		_game.chick.things.append(&"key")
		_game.tick(4.0)
		_game.act()
		GameFixture.run(_game, 1.2)
		assert_array(_seen).contains([&"trap_opened"])
		var gate := _game.map.gates[1]
		for _i in 900:
			if _seen.has(&"whistle_given"):
				break
			assert_bool(_game.level.is_gate_open(gate)).is_false()
			_game.tick(GameFixture.TICK)
		assert_array(_seen).contains([&"whistle_given"])
		assert_bool(_game.level.is_gate_open(gate)).is_true()
		GameFixture.run(_game, 3.0)
		# Po medvědích stopách rovnou do průchodu.
		_walk(gate.place + Vector2.LEFT)
		GameFixture.run(_game, 1.0, Vector2.RIGHT)
		assert_str(_map_name()).is_equal("bear_forest")


func test_chick_arrives_at_the_edge_with_the_friend_beside() -> void:
	for id in CHICKS:
		_stand_before_dark_forest(id, BearLevel.DONE_BEFORE)
		for _i in 90:
			if _map_name() == "bear_forest":
				break
			_game.tick(GameFixture.TICK, Vector2.RIGHT)
		assert_vector(_game.chick.position).is_equal(Vector2(-19, 0.3))
		assert_bool(_game.friend.is_out()).is_true()
		assert_str(_game.friend.chick.data.id).is_not_equal(id)
		assert_float(_game.friend.chick.position.distance_to(Vector2(-19, 0.3))).is_less(2.5)
		assert_bool(_game.chick.things.has(&"whistle")).is_true()
		GameFixture.run(_game, 1.0)
		assert_str(_map_name()).is_equal("bear_forest")
		assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()


func test_way_back_leads_to_the_forest_and_home() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		for _i in 90:
			if _map_name() == "wolf_forest":
				break
			_game.tick(GameFixture.TICK, Vector2.LEFT)
		assert_vector(_game.chick.position).is_equal(Vector2(13, 0.3))
		GameFixture.run(_game, 1.0)
		assert_str(_map_name()).is_equal("wolf_forest")
		_walk(_game.map.door)
		GameFixture.run(_game, 1.0, Vector2.LEFT)
		assert_str(_map_name()).is_equal("web_meadow")
		var web := _game.level as WebLevel
		web.song.finish()
		web.web_cuts = WebLevel.WEB_CUTS
		_cross_the_lake()
		_walk(_game.map.gates[0].place + Vector2(1.2, 0))
		GameFixture.run(_game, 1.0, Vector2.LEFT)
		assert_str(_map_name()).is_equal("meadow")
		assert_float(_walk(_game.map.door)).is_less(INF)


## Přes velké lekníny zpátky na břeh, na kterém je domeček.
func _cross_the_lake() -> void:
	var pads := Array(_game.level.song.crossing).map(
		func(pad: int) -> Vector3: return _game.map.pads[pad]
	)
	pads.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x > b.x)
	_walk(Vector2(21.4, 0.2))
	for _i in 900:
		if _game.chick.position.x < pads[-1].x and not _game.is_in_water():
			if _game.map.is_dry(_game.chick.position, 0.4):
				return
		var next := Vector2(_game.map.gates[0].place.x, _game.chick.position.y)
		for pad: Vector3 in pads:
			if pad.x < _game.chick.position.x - 0.5:
				next = Vector2(pad.x, pad.y)
				break
		_game.tick(GameFixture.TICK, _game.chick.position.direction_to(next))
		if not _game.chick.leap.is_airborne():
			_game.jump()


func test_chick_walks_to_everything_in_the_forest() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		var places := _game.map.places
		for place: Vector2 in [
			places[&"feather"] + Vector2(0, 1.5),
			places[&"bear"] + Vector2(0, 4.5),
			places[&"hive"],
			places[&"log"] + Vector2(0, 1.25),
			_game.map.door,
		]:
			var message := "%s nedojde na %s" % [id, place]
			assert_float(_walk(place)).override_failure_message(message).is_less(INF)


func test_log_blocks_the_hollow_tree() -> void:
	_enter_bear_forest(&"red")
	var hollow := _game.map.places[&"tree"]
	var cell := Vector2i((hollow / GameFixture.CELL).round())
	var from := _game.chick.position
	assert_bool(GameFixture.reachable(_game, from, []).has(cell)).is_true()
	assert_bool(GameFixture.reachable(_game, from, _game.level.obstacles()).has(cell)).is_false()


func test_bear_can_be_passed_at_least_three_and_half_meters_away() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		var den := _game.map.places[&"bear"]
		var zone := ObstacleData.create(&"bear", den, 3.2)
		var goal := _game.map.places[&"wolf_from"] + Vector2(0, 2.4)
		# Tam spodem po cestě, zpátky vrchem.
		for stop: Vector2 in [den + Vector2(0, 4.5), goal, den + Vector2(0, -4.6), _game.map.door]:
			assert_float(_walk(stop, [zone])).is_between(3.5, 90.0)
		assert_bool((_game.level as BearLevel).bear.is_lying()).is_true()


func test_nobody_walks_through_the_bear() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		for side: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			_game._appear_at(_bear().position + side * 3.0)
			GameFixture.run(_game, 1.5, -side)
			assert_float(_game.chick.position.distance_to(_bear().position)).is_greater(1.3)
			assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()


func test_one_patch_with_worms_is_right_at_the_entrance() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		assert_int(_game.map.soils.size()).is_equal(1)
		assert_float(_game.map.soil_center(0).distance_to(_game.map.door)).is_less(3.5)
		_walk(_game.map.soil_center(0))
		assert_str(_game.context()).is_equal("dig")
		_game.act()
		GameFixture.run(_game, 1.0)
		assert_array(_seen).contains([&"worm_found"])


func test_night_in_the_forest_is_outside_and_the_bear_does_nothing() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		var place := _bear().position + Vector2(0, 1.6)
		_game._appear_at(place)
		_game.clock.time = DayClock.NIGHT
		GameFixture.run(_game, 0.5)
		assert_bool(_game.is_sleeping()).is_true()
		GameFixture.run(_game, 3.3)
		assert_bool(_game.is_sleeping()).is_false()
		assert_int(_game.clock.day).is_equal(2)
		assert_int(_game.nights_outside).is_equal(1)
		assert_str(_map_name()).is_equal("bear_forest")
		assert_float(_game.chick.position.distance_to(place)).is_less(0.1)
		assert_int(_game.chick.hearts.value).is_equal(3)
		assert_vector(_bear().position).is_equal(Vector2(0, -1.3))
		assert_str(_bear().action()).is_equal("sleep")
		assert_array(_seen).not_contains([&"heart_lost"])
		# Uložený je jen příchod do lesa, noc venku nic neukládá.
		assert_int(SaveFile.new(GameFixture.save_path()).read().day).is_equal(1)


func test_whistle_calls_the_wolf_within_five_seconds_here_too() -> void:
	for id in CHICKS:
		_enter_bear_forest(id)
		var places := _game.map.places
		for place: Vector2 in [
			_game.map.door,
			places[&"bear"] + Vector2(0, 4.5),
			places[&"log"] + Vector2(0, 1.4),
			places[&"hive"],
			places[&"burrow_2"],
			places[&"burrow_4"],
		]:
			_game.wolf._vanish()
			_game._appear_at(place)
			GameFixture.run(_game, 0.5)
			_seen.clear()
			_game.whistle()
			GameFixture.run(_game, 5.0)
			assert_array(_seen).override_failure_message(str(place)).contains([&"wolf_came"])
			var wolf := _game.wolf.character.position
			var walls := _game.level.obstacles()
			assert_bool(Walkable.new(_game.map).is_free(wolf, 0.35, walls)).is_true()


func test_preview_gives_the_whistle_and_the_friend() -> void:
	for id in CHICKS:
		var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
		_game = GameFixture.open(data, SaveFile.NOWHERE)
		BearLevel.prepare(_game.chick)
		_game.visit(&"bear_forest")
		assert_array(_game.chick.things).is_equal([&"whistle"])
		assert_str(_game.wolf.phase).is_equal("away")
		assert_bool(_game.friend.is_out()).is_true()
		assert_bool(_game.chick.deeds.has(&"saw_forest")).is_true()
