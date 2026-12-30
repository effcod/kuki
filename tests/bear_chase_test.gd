extends GdUnitTestSuite
## Honičky s medvědem z mnoha míst: kam se dá utéct, kam medvěd nesmí a co po ráně.
## Hraje se za Juli. Majin medvěd je pomalejší, kde uteče ona, uteče i Maja.

const TICK := GameFixture.TICK
const DEN := Vector2(0, -1.3)
## Medvěd si jinak vybírá pokaždé jinak dlouhý spánek a náhodná hra by nešla zopakovat.
const SEED := 4
## Jak velký oblouk kolem medvěda utíkající kuřátko dělá.
const DETOUR := 4.5
## O kolik radši poběží jinam než k úkrytu, u kterého je medvěd dřív.
const FAR := 100.0

var _game: Game
var _bear: Bear
var _seen: Array[StringName] = []
var _finder: Pathfinder
var _walkable: Walkable


func before() -> void:
	GameFixture.forget_save()
	var juli: ChickData = load("res://content/chicks/red/chick.tres")
	_game = Game.new(juli, SaveFile.new(GameFixture.save_path()))
	_game.clock.day_seconds = 1000000.0
	BearLevel.prepare(_game.chick)
	_game.chick.remember(&"feather_found")
	_game.visit(&"bear_forest")
	_meet_bear()
	_finder = Pathfinder.new(_game.map, 0.4)
	_walkable = Walkable.new(_game.map)
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	# Po ztrátě všech srdíček začíná level znovu, s novým medvědem.
	_game.travelled.connect(
		func() -> void:
			if _game.level is BearLevel:
				_meet_bear()
	)


func after() -> void:
	GameFixture.forget_save()


func before_test() -> void:
	while _game.is_defeated():
		_game.tick(TICK)
	_meet_bear()
	_bear.settle()
	_game.wolf._vanish()
	_game.clock.time = 0.0
	_place(Vector2(-19, 0.3))


func _meet_bear() -> void:
	_bear = (_game.level as BearLevel).bear
	_bear._random.seed = SEED


func _place(at: Vector2) -> void:
	_game.chick.brain.stop()
	_game.chick.leap.land()
	_game._hop = Vector2.INF
	_game.chick.hearts.refill()
	_game.chick.energy.value = 1.0
	_game._appear_at(at)
	_seen.clear()


func _log() -> Array[ObstacleData]:
	return (_game.level as BearLevel).trunk.obstacles.duplicate()


func _shelters() -> Array[Vector2]:
	var places: Array[Vector2] = [_game.map.door]
	for i in 6:
		places.append(_game.map.places[StringName("burrow_%d" % (i + 1))])
	return places


## Nejkratší cesta k některému z úkrytů, která se medvědovi vyhne.
func _way_out(shelters: Array[Vector2]) -> PackedVector2Array:
	var walls := _log()
	walls.append(ObstacleData.create(&"bear", _bear.character.position, DETOUR))
	var best := PackedVector2Array()
	var shortest := INF
	for shelter in shelters:
		var way := _finder.path(_game.chick.position, shelter, walls)
		var length := PathWalk._length(_game.chick.position, way)
		if _bear.character.position.distance_to(shelter) < length:
			length += FAR
		if way[-1].distance_to(shelter) < 0.1 and length < shortest:
			shortest = length
			best = way
	return best


## Utíká, dokud ho medvěd honí nebo dokud nedoběhne. Vrátí, jestli to vyšlo bez rány.
func _escapes(shelters: Array[Vector2], energy: float) -> bool:
	var way := _way_out(shelters)
	for _i in roundi(20.0 / TICK):
		while not way.is_empty() and _game.chick.position.distance_to(way[0]) < 0.12:
			way.remove_at(0)
		if way.is_empty() or _bear.phase == &"searching":
			break
		_game.chick.energy.value = energy
		_game.tick(TICK, _game.chick.position.direction_to(way[0]))
		if _seen.has(&"clawed"):
			return false
	return _seen.has(&"bear_gave_up") or _bear.is_chick_safe()


## Oko se otevře a kuřátko se rozběhne pryč.
func _flee_from(at: Vector2, shelters: Array[Vector2], energy: float, time: float) -> void:
	_bear.settle()
	_place(at)
	_game.clock.time = time
	_bear._open_eye(false)
	var message := "Z %s neuteklo, energie %.2f, čas %.2f" % [at, energy, time]
	assert_bool(_escapes(shelters, energy)).override_failure_message(message).is_true()
	assert_array(_seen).override_failure_message(message).contains([&"bear_woke"])


## Místa kolem medvěda, na kterých se dá stát, v daném rozsahu směrů.
func _around(rings: Array[float], ways: int, only_left: bool) -> Array[Vector2]:
	var places: Array[Vector2] = []
	for ring in rings:
		for i in ways:
			var place := DEN + Vector2.from_angle(TAU * i / ways) * ring
			if only_left and place.x > DEN.x - 1.0:
				continue
			if _walkable.is_free(place, 0.4, _game.level.obstacles()):
				places.append(place)
	return places


func test_even_a_tired_chick_escapes_to_the_nearest_shelter_from_anywhere() -> void:
	var places := _around([1.8, 3.2, 5.0, 6.0], 9, false)
	assert_int(places.size()).is_greater(25)
	for place in places:
		_flee_from(place, _shelters(), 0.03, 0.0)


func test_even_a_tired_chick_escapes_to_the_edge_of_the_forest() -> void:
	var edge: Array[Vector2] = [_game.map.door]
	for place in _around([2.4, 4.5, 6.0], 10, true):
		_flee_from(place, edge, 0.03, 0.75)


func test_rested_chick_escapes_too() -> void:
	for place in _around([1.8, 5.0], 8, false):
		_flee_from(place, _shelters(), 1.0, 0.0)


## Medvěd ho zasáhne, kde zrovna stojí. Potom má kuřátko kudy a kdy utéct.
func test_after_a_swipe_the_chick_has_time_to_escape() -> void:
	var hurt := 0
	for at: Vector2 in [
		Vector2(-9.9, 1.0),
		Vector2(-15.6, -1.9),
		Vector2(3.2, 2.2),
		Vector2(7.1, -6.1),
		Vector2(12.4, 7.8),
		Vector2(15.0, -1.5),
		Vector2(16.5, -2.8),
		Vector2(20.1, -2.2),
		Vector2(-13.6, 3.6),
		Vector2(1.6, 7.0),
	]:
		_place(at)
		_bear.character.position = _finder.path(at, DEN, _log())[0]
		_bear.character.position = at.move_toward(_bear.character.position, 5.0)
		var start := _bear.character.position
		_bear.character.position = _walkable.nearest_free(start, 1.1, _log())
		_bear._enter(&"chasing")
		_bear._chased_for = 0.0
		for _i in 360:
			if _seen.has(&"clawed"):
				break
			_game.tick(TICK)
		assert_array(_seen).override_failure_message(str(at)).contains([&"clawed"])
		hurt += 1
		while _game.chick.brain.is_holding() or _game.chick.leap.is_airborne():
			_game.tick(TICK)
		_seen.clear()
		var message := "Po ráně na %s neuteklo" % at
		assert_bool(_escapes(_shelters(), 1.0)).override_failure_message(message).is_true()
	assert_int(hurt).is_equal(10)


## Pláče stejně jako po kousnutí (H190). Při řevu se kuřátko jen lekne.
func test_chick_cries_after_the_swipe_but_not_at_the_roar() -> void:
	for hearts: int in [3, 1]:
		_bear.settle()
		_place(DEN + Vector2(-3.0, 4.0))
		_game.chick.hearts.value = hearts
		_bear._open_eye(false)
		while _bear.phase != &"roaring":
			_game.tick(TICK, Vector2.LEFT)
		_game.tick(TICK)
		assert_str(String(_game.chick.action())).is_equal("startle")
		while _bear.phase != &"standing":
			_game.tick(TICK)
		for _i in 30:
			assert_str(String(_game.chick.action())).is_equal("cry")
			assert_str(String(_game.chick.icon())).is_empty()
			assert_vector(_game.chick.facing).is_equal(Vector2.DOWN)
			_game.tick(TICK)
		assert_bool(_game.is_defeated()).is_equal(hearts == 1)
		while _game.is_defeated():
			_game.tick(TICK)


func test_last_heart_is_never_taken_in_the_same_chase_as_the_one_before() -> void:
	_place(DEN + Vector2(-4.5, 0.5))
	_bear._open_eye(false)
	GameFixture.run(_game, 0.5, Vector2.LEFT)
	assert_str(String(_bear.phase)).is_equal("roaring")
	# Kuřátko jen stojí a nechá se bít.
	GameFixture.run(_game, 14.0)
	assert_int(_game.chick.hearts.value).is_equal(1)
	assert_int(_seen.count(&"clawed")).is_equal(2)
	assert_bool(_bear.is_hunting()).is_false()
	# S posledním srdíčkem honí dál, ale až když ho kuřátko znovu probudí.
	_bear.settle()
	_game._appear_at(DEN + Vector2(-4.5, 0.5))
	_bear._open_eye(false)
	GameFixture.run(_game, 0.5, Vector2.LEFT)
	GameFixture.run(_game, 4.0)
	assert_bool(_game.is_defeated()).is_true()


## Kuřátko stojí za křovím, za kládou nebo za smrkem a medvěd z druhé strany nedosáhne.
func test_bear_does_not_strike_through_things() -> void:
	var struck := 0
	for wall: ObstacleData in _game.map.obstacles + _log():
		for i in 4:
			var side := Vector2.from_angle(TAU * i / 4.0)
			var at := wall.position + side * (wall.radius + 0.42)
			_bear.character.position = at - side * 2.2
			_bear.character.facing = side
			_place(at)
			if _bear._sees_chick(_log()):
				struck += 1
	assert_int(struck).is_equal(0)
	# Bez překážky na stejnou dálku dosáhne.
	_bear.character.position = Vector2(-4.0, 1.0)
	_place(Vector2(-6.2, 1.0))
	assert_bool(_bear._sees_chick(_log())).is_true()


func test_sidestep_saves_the_chick() -> void:
	for is_moving: bool in [false, true]:
		_bear.settle()
		_place(Vector2(-6.2, 1.0))
		_bear.character.position = Vector2(-4.0, 1.0)
		_bear._enter(&"chasing")
		_game.tick(TICK)
		assert_str(String(_bear.phase)).is_equal("swiping")
		GameFixture.run(_game, 0.6, Vector2.LEFT if is_moving else Vector2.ZERO)
		assert_bool(_seen.has(&"clawed")).is_equal(not is_moving)
	# Kdo mu mezitím oběhne za záda, toho tlapa taky mine.
	_bear.settle()
	_place(Vector2(-6.2, 1.0))
	_bear.character.position = Vector2(-4.0, 1.0)
	_bear._enter(&"chasing")
	_game.tick(TICK)
	_game.chick.position = Vector2(-1.8, 1.0)
	GameFixture.run(_game, 0.6)
	assert_array(_seen).not_contains([&"clawed"])


## Náhodná hra: medvěd nikdy nestojí v překážce, neuvízne a do nikoho nevrazí.
func test_random_play_never_breaks_the_bear() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var way := PackedVector2Array()
	var still := 0.0
	var seen_phases: Array[StringName] = []
	for tick in roundi(150.0 / TICK):
		var chick := _game.chick
		if way.is_empty():
			var side := Vector2.from_angle(random.randf() * TAU)
			var to := DEN + side * random.randf_range(1.6, 12.0)
			if _walkable.is_free(to, 0.45, _game.level.obstacles()):
				way = _finder.path(chick.position, to, _game.level.obstacles())
		elif chick.position.distance_to(way[0]) < 0.15 or random.randf() < 0.01:
			way.remove_at(0)
		if tick % 1500 == 1100:
			_game.whistle()
		if random.randf() < 0.004:
			_game.jump()
		chick.energy.gain(0.01)
		var before := _bear.character.position
		_game.tick(TICK, Vector2.ZERO if way.is_empty() else chick.position.direction_to(way[0]))
		if not seen_phases.has(_bear.phase):
			seen_phases.append(_bear.phase)
		var at := _bear.character.position
		var message := "%s na %s" % [_bear.phase, at]
		assert_bool(_walkable.is_free(at, 1.02, _log())).override_failure_message(message).is_true()
		var friend := _game.friend.chick.position.distance_to(at)
		assert_float(friend).override_failure_message(message).is_greater(1.3)
		if _game.wolf.is_shown():
			var wolf := _game.wolf.character.position.distance_to(at)
			assert_float(wolf).override_failure_message(message).is_greater(1.45)
		var is_going := _bear.phase in [&"chasing", &"returning"]
		still = still + TICK if is_going and at.distance_to(before) < 0.005 else 0.0
		assert_float(still).override_failure_message(message).is_less(1.5)
	assert_int(seen_phases.size()).is_equal(10)


## Vrací se, i když mu kuřátko stojí na místě, a odstrčí ho.
func test_returning_bear_pushes_the_chick_out_of_its_bed() -> void:
	_bear.character.position = Vector2(-4.0, 1.0)
	_bear._enter(&"returning")
	_place(DEN)
	GameFixture.run(_game, 6.0)
	assert_str(String(_bear.phase)).is_not_equal("returning")
	assert_vector(_bear.character.position).is_equal(DEN)
	var chick := _game.chick.position
	assert_bool(_walkable.is_free(chick, 0.4, _game.level.obstacles())).is_true()


## Vlk běží ke kuřátku a medvěd se mu připlete do cesty.
func test_wolf_jumps_aside_from_the_bear() -> void:
	_place(DEN + Vector2(-5.0, 2.0))
	_bear._enter(&"chasing")
	var wolf := _game.wolf
	wolf._run_from_afar(&"coming")
	wolf.character.position = DEN + Vector2(1.2, 0.0)
	GameFixture.run(_game, 0.2)
	assert_float(wolf.character.position.distance_to(_bear.character.position)).is_greater(2.2)
	assert_bool(wolf.is_shown()).is_true()


## Kuřátko stojí mezi stromy, kam se medvěd nevejde. Přiběhne aspoň co nejblíž.
func test_bear_runs_as_near_as_it_can() -> void:
	_bear._enter(&"chasing")
	_bear._chased_for = 0.0
	_place(Vector2(-9.0, -3.5))
	GameFixture.run(_game, 2.5)
	assert_bool(_bear.is_hunting()).is_true()
	assert_float(_bear.distance()).is_less(5.0)


func test_wolf_cannot_shut_the_bear_out() -> void:
	var walls := _log()
	for i in 16:
		var at := DEN + Vector2.from_angle(TAU * i / 16.0) * 3.0
		walls.append(ObstacleData.create(&"wolf", at, 0.6))
	_bear.character.position = Vector2(-8.0, 0.6)
	_bear._go(DEN, walls)
	assert_vector(_bear._walk.goal()).is_equal_approx(DEN, Vector2(0.1, 0.1))


func test_chick_cannot_run_up_for_a_flight_on_tiptoe() -> void:
	_place(DEN + Vector2(-5.5, 3.0))
	for _i in 60:
		_bear.settle()
		_game.tick(TICK, Vector2.RIGHT)
	assert_bool(_game.chick.is_sneaking()).is_true()
	assert_bool(_game.will_fly()).is_false()


func test_leaving_the_forest_and_coming_back_is_safe() -> void:
	_place(Vector2(-15.0, 0.3))
	_bear.character.position = Vector2(-11.5, 0.3)
	_bear._enter(&"chasing")
	for _i in 200:
		if _game.level is ForestLevel:
			break
		_game.tick(TICK, Vector2.LEFT)
	assert_bool(_game.level is ForestLevel).is_true()
	assert_float(_game.chick.pace).is_equal(1.0)
	GameFixture.run(_game, 1.0, Vector2.LEFT)
	for _i in 200:
		if _game.level is BearLevel:
			break
		_game.tick(TICK, Vector2.RIGHT)
	assert_bool(_game.level is BearLevel).is_true()
	GameFixture.run(_game, 2.0, Vector2.RIGHT)
	assert_array(_seen).not_contains([&"clawed"])
	assert_bool(_bear.is_hunting()).is_false()


func test_difficulty_is_written_in_the_data() -> void:
	var data := FileAccess.get_file_as_string("res://content/animals/bear/animal.tres")
	var shared: Array[String] = []
	for property: Dictionary in (
		(load("res://core/character_data.gd") as Script).get_script_property_list()
	):
		shared.append(property["name"])
	var numbers := 0
	for property: Dictionary in (
		(load("res://core/bear_data.gd") as Script).get_script_property_list()
	):
		var name: String = property["name"]
		var type: int = property["type"]
		if type in [TYPE_FLOAT, TYPE_VECTOR2] and not shared.has(name):
			numbers += 1
			assert_str(data).contains("\n%s = " % name)
	assert_int(numbers).is_greater(15)
