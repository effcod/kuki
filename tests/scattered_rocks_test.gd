extends GdUnitTestSuite
## Kameny v levelech 2 až 4: v každé hře leží jinde a nikdy nic nezavřou (H375 až H380).

const MAPS: Array[StringName] = [&"web_meadow", &"wolf_forest", &"bear_forest"]
const JULI := &"red"
const MAJA := &"rainbow"
## Kolik náhodných rozložení se na každé mapě zkouší.
const LAYOUTS := 60
const RADIUS := 0.4
## Místo, kterým se mezi kamenem a ostatními věcmi protáhne kuřátko i vlk.
const PASSAGE := 0.9
## Jak daleko od kamene jsou místa úkolů: od okraje kamene k jejich středu, v metrech.
const AWAY: Dictionary[StringName, float] = {
	&"web": 3.0,
	&"nest": 3.0,
	&"bed": 3.0,
	&"den": 4.0,
	&"frog": 2.5,
	&"leaves": 2.5,
	&"wolf": 4.9,
	&"bush": 2.9,
	&"branch": 1.9,
	&"thicket": 3.5,
	&"pond": 3.3,
	&"forest": 2.9,
	&"feather": 2.5,
	&"bear": 7.0,
	&"tree": 3.9,
	&"log": 3.0,
	&"hive": 2.9,
	&"burrow": 1.6,
}

var _game: Game


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	Game.rocks_dice = func() -> int: return GameFixture.ROCKS_SEED


func after() -> void:
	Main.chosen = JULI
	GameFixture.forget_save()


func _open(id: StringName, map: StringName, number: int = 1) -> WormRocks:
	Game.rocks_dice = func() -> int: return number
	return _load(id, map)


func _load(id: StringName, map: StringName) -> WormRocks:
	_game = GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as ChickData)
	_game.clock.day_seconds = 100000.0
	BearLevel.prepare(_game.chick)
	_game.visit(map)
	_rocks().luck = func() -> float: return 0.0
	return _rocks()


func _rocks() -> WormRocks:
	return _game.level.rocks


func _all_rocks(map: StringName) -> Array[RockData]:
	return (load("res://content/maps/%s/map.tres" % map) as MapData).rocks


func _lies_at(rock: RockData) -> PackedVector2Array:
	var places := rock.rolls_to.duplicate()
	places.append(rock.position)
	return places


func _where(rocks: WormRocks) -> PackedVector2Array:
	var places := PackedVector2Array()
	for place in rocks.places:
		places.append(place.position)
	return places


## Všechno, co na mapě kdy stojí, i co později zmizí.
func _walls(map: StringName) -> Array[ObstacleData]:
	var walls: Array[ObstacleData] = []
	for id: StringName in [JULI, MAJA]:
		GameFixture.forget_save()
		_open(id, map)
		_game.chick.deeds.clear()
		var level := Levels.open(map, _game.chick)
		walls.append_array(level.obstacles())
	walls.append_array((load("res://content/maps/%s/map.tres" % map) as MapData).obstacles)
	if map == &"web_meadow":
		walls.append(ObstacleData.create(&"spider", _game.map.places[&"den"], 0.85))
	return walls


func test_every_new_game_scatters_the_rocks_differently_and_always_enough_of_them() -> void:
	for map in MAPS:
		var seen: Dictionary[PackedVector2Array, bool] = {}
		var shared: MapData = load("res://content/maps/%s/map.tres" % map)
		for number in 400:
			var copy := WormRocks.copy_of(shared, number * 7919)
			var rocks := WormRocks.new(copy, Character.new(GameFixture.chick(), Vector2.ZERO))
			assert_int(rocks.rocks.size()).is_equal(shared.rocks_lying)
			seen[_where(rocks)] = true
			for i in rocks.rocks.size():
				for j in i:
					var is_apart := rocks.rocks[i].leaves_room_for(rocks.rocks[j], PASSAGE)
					assert_bool(is_apart).is_true()
			var again := WormRocks.copy_of(shared, number * 7919)
			assert_array(again.obstacles).is_equal(copy.obstacles)
		assert_int(seen.size()).override_failure_message(str(map)).is_greater(100)
		(
			assert_bool(shared.obstacles.any(func(o: ObstacleData) -> bool: return o is RockData))
			. is_false()
		)
	GameFixture.forget_save()
	var first := _where(_open(MAJA, &"web_meadow", 5))
	GameFixture.forget_save()
	assert_array(_where(_open(MAJA, &"web_meadow", 6))).is_not_equal(first)


## Platí pro každé místo, kde kámen může ležet, i pro každé, kam se smí odvalit.
func test_no_rock_ever_stands_in_the_way_of_anything() -> void:
	for map in MAPS:
		var walls := _walls(map)
		var data := _game.map
		for rock in _all_rocks(map):
			for at in _lies_at(rock):
				var message := "%s: kámen na %s, teď %s" % [map, rock.position, at]
				for wall in walls:
					var gap := at.distance_to(wall.position) - wall.radius - rock.radius
					assert_float(gap).override_failure_message(message).is_greater(PASSAGE)
				var edge := (at / (data.half_size - Vector2.ONE * (rock.radius + PASSAGE))).length()
				assert_float(edge).override_failure_message(message).is_less(1.0)
				_check_places(data, rock, at, message)
				_check_ways(data, rock, at, message)


func _check_places(map: MapData, rock: RockData, at: Vector2, message: String) -> void:
	for place in map.places:
		var least: float = AWAY.get(StringName(place.get_slice("_", 0)), 2.0)
		var gap := at.distance_to(map.places[place]) - rock.radius
		assert_float(gap).override_failure_message(message + " " + place).is_greater_equal(least)
	assert_float(at.distance_to(map.door)).override_failure_message(message).is_greater(2.0)
	for gate in map.gates:
		assert_float(at.distance_to(gate.place)).override_failure_message(message).is_greater(2.0)
	for soil in map.soils:
		var gap := at.distance_to(Vector2(soil.x, soil.y)) - soil.z - rock.radius
		assert_float(gap).override_failure_message(message).is_greater(PASSAGE)
	for thing in map.scenery:
		if thing.picture in Picture.LYING:
			var gap := at.distance_to(thing.position) - thing.width / 2.0
			assert_float(gap).override_failure_message(message).is_greater(rock.radius)


## Cesta, trasy myšky a pavouka.
func _check_ways(map: MapData, rock: RockData, at: Vector2, message: String) -> void:
	var ways: Array[PackedVector2Array] = [map.path]
	ways.append_array(map.trails.values())
	if map.places.has(&"den"):
		ways.append(PackedVector2Array([map.places[&"web"], map.places[&"den"]]))
	for way in ways:
		for i in way.size() - 1:
			var near := Geometry2D.get_closest_point_to_segment(at, way[i], way[i + 1])
			var gap := near.distance_to(at) - rock.radius
			assert_float(gap).override_failure_message(message).is_greater(map.path_half_width)


## Odkudkoli kuřátko strčí, kámen se má kam odvalit, nepřejede ho a žížalka zůstane vidět.
func test_every_rock_can_be_rolled_from_every_side() -> void:
	for map in MAPS:
		var data: MapData = load("res://content/maps/%s/map.tres" % map)
		var alone: MapData = data.duplicate()
		for rock in data.rocks:
			for i in 24:
				alone.obstacles = [rock]
				var chick := Character.new(GameFixture.chick(), Vector2.ZERO)
				chick.position = rock.position
				chick.position += Vector2.from_angle(TAU * i / 24.0) * (rock.radius + 0.55)
				var rocks := WormRocks.new(alone, chick)
				rocks.tries[0] = chick.rules.rock_pushes - 1
				var message := "%s %s ze strany %d" % [map, rock.position, i]
				assert_int(rocks.rock_here()).override_failure_message(message).is_equal(0)
				var kind := rocks.push(0, [], Vector2.INF).kind
				assert_str(String(kind)).override_failure_message(message).starts_with("rock_")
			for to in rock.rolls_to:
				assert_float(to.distance_to(rock.worm)).is_greater(rock.radius + 0.3)


## Hodně náhodných rozložení, některé kameny jsou odvalené: na každé místo úkolu se dá dojít.
func test_every_level_can_be_walked_through_with_any_rocks() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for map in MAPS:
		var cells := _cells_without_rocks(map)
		var goals := _goals(map)
		var shared: MapData = load("res://content/maps/%s/map.tres" % map)
		var chick := Character.new(GameFixture.chick(), Vector2.ZERO)
		for _layout in LAYOUTS:
			var number := random.randi()
			var copy := WormRocks.copy_of(shared, number)
			var rocks := WormRocks.new(copy, chick)
			for i in rocks.rocks.size():
				var way := random.randi_range(-1, rocks.rocks[i].rolls_to.size() - 1)
				if way >= 0:
					rocks._place(i, rocks.rocks[i].rolls_to[way])
			var reached := _walk(cells, _starts(map), rocks.places)
			for goal in goals + _by_rocks(rocks):
				var message := "%s, hra %d: na %s se nedá dojít" % [map, number, goal]
				var is_near := reached.has(_cell(goal)) or _is_next_to(goal, reached)
				assert_bool(is_near).override_failure_message(message).is_true()
			_check_animals(map, copy, "%s, hra %d" % [map, number])


func _cell(place: Vector2) -> Vector2i:
	return Vector2i((place / GameFixture.CELL).round())


func _is_next_to(goal: Vector2, reached: Dictionary[Vector2i, bool]) -> bool:
	for x in range(-2, 3):
		for y in range(-2, 3):
			if reached.has(_cell(goal) + Vector2i(x, y)):
				return true
	return false


## Odkud se dá strkat do kamene a dojít k žížalce.
func _by_rocks(rocks: WormRocks) -> Array[Vector2]:
	var goals: Array[Vector2] = []
	for i in rocks.rocks.size():
		if rocks.is_rolled(i):
			goals.append(rocks.rocks[i].worm)
		else:
			goals.append(rocks.rocks[i].position + Vector2(0, rocks.rocks[i].radius + 0.6))
	return goals


## Jezero jde přejít po leknínech, proto má level 2 začátek na obou březích.
func _starts(map: StringName) -> Array[Vector2]:
	var data: MapData = load("res://content/maps/%s/map.tres" % map)
	var starts: Array[Vector2] = [data.door]
	if map == &"web_meadow":
		starts.append(Vector2(21.4, 0.2))
	return starts


## Místa, kam se dostane kuřátko, když na mapě žádný kámen není a všechno ostatní na ní stojí.
func _cells_without_rocks(map: StringName) -> Dictionary[Vector2i, bool]:
	GameFixture.forget_save()
	_open(MAJA, map)
	_game.chick.deeds.clear()
	var level := Levels.open(map, _game.chick)
	_game.level = level
	level.map.obstacles = level.map.obstacles.filter(
		func(thing: ObstacleData) -> bool: return thing is not RockData
	)
	var cells: Dictionary[Vector2i, bool] = {}
	for start in _starts(map):
		for cell: Vector2i in GameFixture.reachable(_game, start, level.obstacles()):
			cells[cell] = true
	return cells


## Kam se z míst starts dojde, když na mapě leží ještě kameny.
func _walk(
	free: Dictionary[Vector2i, bool], starts: Array[Vector2], rocks: Array[ObstacleData]
) -> Dictionary[Vector2i, bool]:
	var taken: Dictionary[Vector2i, bool] = {}
	for rock in rocks:
		var limit := rock.radius + RADIUS
		var reach := ceili(limit / GameFixture.CELL)
		for x in range(-reach, reach + 1):
			for y in range(-reach, reach + 1):
				var cell := _cell(rock.position) + Vector2i(x, y)
				if (Vector2(cell) * GameFixture.CELL).distance_to(rock.position) < limit:
					taken[cell] = true
	var reached: Dictionary[Vector2i, bool] = {}
	var queue: Array[Vector2i] = []
	for start in starts:
		queue.append(_cell(start))
		reached[_cell(start)] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var next := cell + side
			if free.has(next) and not taken.has(next) and not reached.has(next):
				reached[next] = true
				queue.append(next)
	return reached


## Kde kuřátko v úkolech stojí a kudy z mapy odchází.
func _goals(map: StringName) -> Array[Vector2]:
	var data: MapData = load("res://content/maps/%s/map.tres" % map)
	var at := data.places
	var goals: Array[Vector2] = [data.door, data.gates[0].place]
	match map:
		&"web_meadow":
			goals.append_array([data.gates[1].place, at[&"web"] + Vector2(0, 1.4), at[&"bed"]])
			goals.append_array([at[&"den"] + Vector2(0, 1.6), at[&"leaves"] + Vector2(0, 1.2)])
			goals.append_array([Vector2(9.8, 0), Vector2(19.4, 0)])
			for trail: StringName in data.trails:
				goals.append_array(Array(data.trails[trail]))
			# První bod trasy je pod pavučinou, kde visí myška.
		&"wolf_forest":
			goals.append_array([at[&"bush"] + Vector2(0, 1.6), at[&"branch"], at[&"forest"]])
			goals.append_array([at[&"pond"] + Vector2(0, -2.8), data.soil_center(0)])
			goals.append_array([at[&"thicket"] + Vector2(0, 1), at[&"wolf"] + Vector2(0, 2.6)])
			goals.append(at[&"wolf"] + Vector2(0, -2.6))
		&"bear_forest":
			goals.append_array([at[&"feather"] + Vector2(0, 1.5), at[&"log"] + Vector2(0, 1.25)])
			goals.append_array([at[&"hive"], at[&"bear_exit"], at[&"wolf_from"]])
			goals.append(data.soil_center(0))
			for i in range(1, 7):
				goals.append(at[StringName("burrow_%d" % i)])
	return goals


## Medvěd doběhne k východu i ke všem úkrytům a vlk ke kládě stejně blízko jako bez kamenů.
func _check_animals(map: StringName, with_rocks: MapData, message: String) -> void:
	if map != &"bear_forest":
		return
	var at := with_rocks.places
	var bear := Pathfinder.new(with_rocks, 1.1)
	for goal: Vector2 in [at[&"bear_exit"], with_rocks.door]:
		var end := bear.path(at[&"bear"], goal, [], true)[-1]
		assert_float(end.distance_to(goal)).override_failure_message(message).is_less(0.6)
	var wolf := Pathfinder.new(with_rocks, FreeWolf.RADIUS)
	var log_at := at[&"log"] + Vector2(0, 1.6)
	var way := wolf.path(at[&"wolf_from"], log_at, [], true)
	assert_float(way[-1].distance_to(log_at)).override_failure_message(message).is_less(0.4)


## Přímé únikové cesty od medvěda: kámen neleží na žádné, ani když se odvalí.
func test_rocks_leave_the_ways_from_the_bear_free() -> void:
	var map: MapData = load("res://content/maps/bear_forest/map.tres")
	var finder := Pathfinder.new(map, RADIUS)
	var bear := map.places[&"bear"]
	for i in 8:
		var from := bear + Vector2.from_angle(TAU * i / 8.0) * 4.0
		if not Walkable.new(map).is_free(from, RADIUS):
			continue
		var goals: Array[Vector2] = []
		for bush in range(1, 7):
			goals.append(map.places[StringName("burrow_%d" % bush)])
		goals.sort_custom(
			func(a: Vector2, b: Vector2) -> bool: return a.distance_to(from) < b.distance_to(from)
		)
		for goal: Vector2 in [goals[0], goals[1], goals[2], map.door]:
			var way := finder.path(from, goal)
			way.insert(0, from)
			for rock in map.rocks:
				for at in _lies_at(rock):
					for k in way.size() - 1:
						var near := Geometry2D.get_closest_point_to_segment(at, way[k], way[k + 1])
						var gap := near.distance_to(at) - rock.radius
						var message := "z %s do %s, kámen %s" % [from, goal, at]
						assert_float(gap).override_failure_message(message).is_greater(RADIUS)


func _stand_by(index: int) -> void:
	var rock := _rocks().rocks[index]
	for i in 24:
		_game.chick.position = rock.position
		_game.chick.position += Vector2.from_angle(TAU * i / 24.0) * (rock.radius + 0.5)
		if _rocks().rock_here() == index and _game.context() == &"push":
			return
	fail("Ke kameni %d se nedá postavit." % index)


func _roll(index: int) -> void:
	_stand_by(index)
	for _i in _game.chick.rules.rock_pushes:
		assert_str(String(_game.context())).is_equal("push")
		_game.act()
		GameFixture.run(_game, Level.PUSH_SECONDS + 1.7)
	assert_bool(_rocks().is_rolled(index)).is_true()


## Kamarád se rád postaví zrovna tam, kam se má kámen skutálet. Uhne, jinak by to nešlo.
func test_the_friend_steps_out_of_the_way_of_a_rock() -> void:
	for map in MAPS:
		GameFixture.forget_save()
		_open(MAJA, map, 77)
		for index in _rocks().rocks.size():
			var rock := _rocks().rocks[index]
			for to in rock.rolls_to:
				_stand_by(index)
				_game.friend.arrive()
				_game.friend.chick.position = to
				GameFixture.run(_game, 2.5)
				var friend := _game.friend.chick
				var body := ObstacleData.create(&"chick", friend.position, friend.data.radius)
				var way := _rocks()._way_for(rock, [body], Vector2.INF)
				assert_int(way).override_failure_message("%s %s" % [map, to]).is_not_equal(-1)


## Místa, ke kterým se dá ke kameni postavit, dokola po čtvrtinách.
func _sides(index: int, turn: float) -> Array[Vector2]:
	var sides: Array[Vector2] = []
	var rock := _rocks().rocks[index]
	var walkable := Walkable.new(_game.map)
	for i in 4:
		var side := rock.position + Vector2.from_angle(TAU * i / 4.0 + turn) * (rock.radius + 0.5)
		if walkable.is_free(side, RADIUS, _game.level.obstacles()):
			sides.append(side)
	return sides


## Kameni uhne dál, než odkud jinak vychází za hráčem. Nesmí se pak vracet a uhýbat pořád dokola.
func test_the_friend_does_not_run_back_and_forth_by_a_rock() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
		for number in 4:
			GameFixture.forget_save()
			_open(JULI, map, number * 991)
			for index in _rocks().rocks.size():
				for side in _sides(index, number):
					_game._appear_at(side)
					GameFixture.run(_game, 3.0)
					var walked := 0.0
					for _i in 150:
						var before := _game.friend.chick.position
						_game.tick(GameFixture.TICK)
						walked += before.distance_to(_game.friend.chick.position)
					var message := "%s, hra %d, kámen %d z %s" % [map, number * 991, index, side]
					assert_float(walked).override_failure_message(message).is_less(3.0)


## Když v cestě někdo stojí, kámen se jen zakýve a energie neubude. Až odejde, jde odvalit.
func test_a_push_that_does_not_count_costs_nothing() -> void:
	for id: StringName in [MAJA, JULI]:
		for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
			GameFixture.forget_save()
			_open(id, map)
			_stand_by(0)
			var level := _game.level
			var rock := _rocks().rocks[0]
			var energy := _game.chick.energy
			var price := _game.chick.rules.push_energy
			for to in rock.rolls_to:
				level.avoids.append(ObstacleData.create(&"wolf", to, FreeWolf.RADIUS))
			energy.value = 1.0
			for i in _game.chick.rules.rock_pushes - 1:
				level.finish(&"push")
				assert_float(energy.value).is_equal_approx(1.0 - price * (i + 1), 0.001)
			var left := energy.value
			for _i in 5:
				assert_str(String(level.finish(&"push")[0].kind)).is_equal("stone_shaken")
			assert_float(energy.value).is_equal(left)
			level.avoids.clear()
			level.friend_at = Vector2.INF
			assert_str(String(level.finish(&"push")[0].kind)).is_equal("rock_rolled")
			assert_float(energy.value).is_equal_approx(left - price, 0.001)


func _eat(index: int) -> void:
	_game.chick.position = _rocks().rocks[index].worm + Vector2(0, 0.3)
	assert_str(String(_game.context())).is_equal("dig")
	_game.act()
	GameFixture.run(_game, Game.DIG_SECONDS + 1.5)


## Zadání c): kameny jdou odvalit v každém levelu a v těžší hře to stojí víc energie.
func test_rolling_a_rock_costs_more_in_the_harder_game_in_every_level() -> void:
	for map in MAPS:
		var costs: Dictionary[StringName, float] = {}
		for id: StringName in [MAJA, JULI]:
			GameFixture.forget_save()
			_open(id, map)
			for index in _rocks().rocks.size():
				_game.chick.energy.is_rainbow = false
				_game.chick.energy.value = 1.0
				_roll(index)
				costs[id] = 1.0 - _game.chick.energy.value
				var paid: float = _game.chick.rules.rock_pushes * _game.chick.rules.push_energy
				assert_float(costs[id]).is_equal_approx(paid, 0.001)
			_game.chick.energy.value = 0.2
			_eat(0)
			assert_float(_game.chick.energy.value).is_equal(1.0)
			assert_bool(_game.chick.energy.is_rainbow).is_true()
		assert_float(costs[JULI]).is_greater(costs[MAJA] * 2.0)


## I vyčerpané kuřátko v těžší hře usne, ráno má zase sílu a kámen nakonec odvalí.
func test_nobody_gets_stuck_without_energy_by_a_rock() -> void:
	for map in MAPS:
		GameFixture.forget_save()
		_open(JULI, map)
		_game.chick.energy.value = 0.1
		_stand_by(0)
		var slept := 0
		for _i in 80:
			if _rocks().is_rolled(0):
				break
			if _game.is_sleeping():
				slept += 1
				GameFixture.run(_game, Game.SLEEP_SECONDS + 0.5)
				assert_float(_game.chick.energy.value).is_greater_equal(
					Energy.AFTER_BAD_NIGHT - 0.01
				)
				continue
			_game.act()
			GameFixture.run(_game, Level.PUSH_SECONDS + 0.2)
		assert_bool(_rocks().is_rolled(0)).override_failure_message(str(map)).is_true()
		assert_int(slept).is_between(1, 5)
		assert_bool(_game.is_defeated()).is_false()


func test_rocks_stay_the_same_after_saving_and_coming_back() -> void:
	for map in MAPS:
		GameFixture.forget_save()
		_open(MAJA, map, 77)
		_roll(0)
		_roll(1)
		_eat(0)
		var places := _where(_rocks())
		_game.visit(&"meadow")
		_game.visit(map)
		assert_array(_where(_rocks())).is_equal(places)
		_game._save()
		# Novou hru by tohle číslo rozložilo jinak, uložená má svoje.
		Game.rocks_dice = func() -> int: return 78
		for _i in 2:
			_load(MAJA, map)
			assert_array(_where(_rocks())).is_equal(places)
			assert_bool(_rocks().is_rolled(1)).is_true()
			assert_bool(_rocks().is_rolled(2)).is_false()
			assert_bool(_rocks().is_worm_out(0)).is_false()
			assert_bool(_rocks().is_worm_out(1)).is_true()
			_game._save()


## Kámen se stejným pořadím na jiné mapě o ničem neví.
func test_rocks_of_one_level_do_not_mix_with_another() -> void:
	_open(MAJA, &"web_meadow")
	_roll(0)
	for map: StringName in [&"meadow", &"wolf_forest", &"bear_forest"]:
		_game.visit(map)
		for i in _rocks().rocks.size():
			assert_bool(_rocks().is_rolled(i)).is_false()


func test_losing_all_hearts_keeps_the_rocks_where_they_are() -> void:
	for map: StringName in [&"wolf_forest", &"bear_forest"]:
		GameFixture.forget_save()
		_open(MAJA, map, 5)
		_game.chick.deeds.erase(&"trap_open")
		_roll(0)
		var places := _where(_rocks())
		var before := _game.level
		_game.chick.hearts.value = 1
		_game._hurt(_game.chick.position + Vector2(1, 0), 1.0)
		GameFixture.run(_game, Game.DEFEAT_SECONDS + 0.5)
		assert_object(_game.level).is_not_same(before)
		assert_array(_where(_rocks())).is_equal(places)
		assert_bool(_rocks().is_rolled(0)).is_true()


## Hra z verze 11 kameny neznala. Načte se, má je taky a při každém načtení na stejném místě.
func test_older_game_without_rocks_gets_them() -> void:
	var older := SaveData.new().to_dictionary()
	older.erase("rocks_seed")
	older["version"] = 11
	older["map"] = "wolf_forest"
	older["day"] = 6
	older["things"] = ["rod"]
	older["deeds"] = ["mouse_free", "branch_cut"]
	var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
	file.store_string(JSON.stringify(older))
	file.close()
	_game = GameFixture.load_game()
	assert_int(_game.clock.day).is_equal(6)
	assert_array(_game.chick.things).contains([&"rod"])
	var places := _where(_rocks())
	assert_int(places.size()).is_equal(4)
	_game = GameFixture.load_game()
	assert_array(_where(_rocks())).is_equal(places)
	_game._save()
	_game = GameFixture.load_game()
	assert_array(_where(_rocks())).is_equal(places)


func _open_main(map: StringName, number: int) -> Main:
	Game.rocks_dice = func() -> int: return number
	Main.chosen = MAJA
	Main.difficulty = DifficultyData.EASY
	var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	main.arguments = PackedStringArray(["--map=" + map])
	main.opens_menu = false
	add_child(main)
	main.set_process(false)
	GameFixture.keep_assets()
	return main


## Kámen je vidět, nic před ním neroste a kolem ostatních věcí roste pořád totéž.
func test_rocks_are_drawn_and_plants_make_room_for_them() -> void:
	for map in MAPS:
		var near := _cells_near_rocks(map)
		var around: Array[int] = []
		for number: int in [3, 4]:
			var main := _open_main(map, number)
			var rocks := main.game.level.rocks
			main._process(0.03)
			assert_int(main._story._rocks._stones.size()).is_equal(rocks.rocks.size())
			var elsewhere := 0
			var grown_over := 0
			for picture in main._meadow._crowds:
				var is_low := picture in Meadow.TUFTS
				for plant in main._meadow._crowds[picture]:
					var at := Vector2(plant.x, plant.y)
					if not near.has(Vector2i(at.round())):
						elsewhere += 1
					elif not is_low:
						for rock in rocks.rocks:
							grown_over += int(at.distance_to(rock.position) < rock.radius)
			assert_int(grown_over).is_equal(0)
			around.append(elsewhere)
			main.free()
		assert_int(around[0]).is_greater(100)
		assert_int(around[0]).is_equal(around[1])


## Metrové čtverce, ve kterých se kvůli kamenům rostliny mění.
func _cells_near_rocks(map: StringName) -> Dictionary[Vector2i, bool]:
	var cells: Dictionary[Vector2i, bool] = {}
	for rock in _all_rocks(map):
		for at in _lies_at(rock):
			for x in range(-3, 4):
				for y in range(-3, 4):
					cells[Vector2i(at.round()) + Vector2i(x, y)] = true
	return cells


## Nad kuřátkem je ve všech levelech řada strčení a kámen se po odvalení opravdu posune.
func test_the_picture_follows_the_rock_in_every_level() -> void:
	for map in MAPS:
		var main := _open_main(map, 3)
		_game = main.game
		_rocks().luck = func() -> float: return 0.0
		_stand_by(0)
		_game.act()
		main._process(0.03)
		var rows: Array[Bubble] = main._story.bubbles().filter(
			func(bubble: Bubble) -> bool: return bubble.total == 5
		)
		assert_int(rows.size()).is_equal(1)
		_rocks().tries[0] = 4
		GameFixture.run(_game, Level.PUSH_SECONDS + 0.2)
		for _i in 60:
			main._process(0.03)
		var at := _rocks().places[0].position
		var view := main._story._rocks
		assert_bool(_rocks().is_rolled(0)).is_true()
		assert_bool(view._worms[0].visible).is_true()
		assert_bool(view._hollows[0].visible).is_true()
		assert_vector(view._stones[0].position).is_equal_approx(
			Vector3(at.x, 0, at.y), Vector3.ONE * 0.05
		)
		main.free()


## Kolik strčení ubralo, je na ukazateli chvíli vidět. V těžší hře je ten kousek dvakrát delší.
func test_the_meter_shows_how_much_a_push_took() -> void:
	for cost: float in [DifficultyData.open(&"easy").push_energy, 0.08]:
		var hud: Hud = auto_free(Hud.new())
		# Načtená hra může mít energie míň, to se nezvýrazní.
		hud.energy = 0.9
		hud._process(0.05)
		assert_float(hud._lost_left).is_equal(0.0)
		hud._process(1.0)
		hud.energy -= cost
		hud._process(0.05)
		assert_float(hud._lost_from - hud.energy).is_equal_approx(cost, 0.001)
		assert_float(hud._lost_left).is_greater(0.5)
		hud._process(1.0)
		assert_float(hud._lost_left).is_equal(0.0)
		# Chůze, skok ani noc se takhle nezvýrazní.
		for small: float in [0.001, 0.01, 0.5]:
			hud.energy -= small
			hud._process(0.05)
			assert_float(hud._lost_left).is_equal(0.0)
	var hard := DifficultyData.open(DifficultyData.HARD)
	assert_float(hard.push_energy).is_equal(0.08)
