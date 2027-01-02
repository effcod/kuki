extends GdUnitTestSuite
## Žaludy pod dubem v levelu 2: padají, myška si je odnáší a jí a kuřátko do nich může kopnout.

const TICK := GameFixture.TICK
const OAK := Vector2(-6.8, 7.9)
const FAR := Vector2(-4.0, -1.0)
const SECONDS := 150.0
const PLANTINGS := 8

var _game: Game
var _level: WebLevel
var _mouse: Character


func after() -> void:
	GameFixture.forget_save()


func _start(random_seed: int) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/red/chick.tres")
	_game = GameFixture.open(data)
	_game.visit(&"web_meadow")
	_level = _game.level as WebLevel
	_mouse = _level.mouse
	_level.web_cuts = WebLevel.WEB_CUTS
	_level.nest_shown = true
	_level.key_given = true
	_level.repair.settle()
	_mouse.wish = &""
	_mouse.position = Vector2(-8.8, 9.5)
	_level.life._random.seed = random_seed
	_level.life.acorns._random.seed = random_seed
	_game.clock.time = 0.3
	_game.clock.day_seconds = 100000.0
	_game.chick.position = FAR


func _lying() -> Array[Vector2]:
	var found: Array[Vector2] = []
	for place in _level.life.acorns.places:
		if place.is_finite():
			found.append(place)
	return found


func _run_until(is_done: Callable) -> bool:
	for _i in roundi(SECONDS / TICK):
		if is_done.call():
			return true
		_game.tick(TICK)
	return false


## Za pár minut stihne všechno. Žalud vezme ze země, odnese ho jinam a tam ho sní.
func test_the_mouse_gathers_and_eats_acorns_plays_and_naps() -> void:
	for random_seed: int in [1, 2, 3]:
		_start(random_seed)
		var seen: Dictionary[StringName, int] = {}
		var taken_at := Vector2.INF
		var eaten := 0
		var before := _mouse.action()
		var carried := &""
		for _i in roundi(2.0 * SECONDS / TICK):
			var lying := _lying()
			_game.tick(TICK)
			if _mouse.action() != before:
				before = _mouse.action()
				seen[before] = seen.get(before, 0) + 1
			if _mouse.carrying == &"acorn" and carried.is_empty():
				taken_at = _mouse.position
				assert_int(_lying().size()).is_less(lying.size())
			elif carried == &"acorn" and _mouse.carrying.is_empty():
				eaten += 1
				assert_float(_mouse.position.distance_to(taken_at)).is_greater(0.4)
			carried = _mouse.carrying
		assert_int(eaten).is_greater(2)
		for what: StringName in [&"eat", &"play", &"nap", &"sniff", &"walk"]:
			assert_bool(seen.has(what)).override_failure_message(String(what)).is_true()


func test_acorns_fall_only_on_free_places_under_the_oak() -> void:
	_start(1)
	var acorns := _level.life.acorns
	var walkable := Walkable.new(_level.map, false)
	for random_seed in 40:
		acorns.places.fill(Vector2.INF)
		acorns._random.seed = random_seed
		acorns.tick(MouseAcorns.FALLS_AFTER, _game.chick, _level.obstacles())
		for place in _lying():
			assert_float(place.distance_to(OAK)).is_between(1.0, 2.0)
			assert_float(place.y).is_greater(OAK.y)
			assert_bool(walkable.is_free(place, 0.2, _level.obstacles())).is_true()
			assert_bool(NestView.covers(_level.map.places[&"bed"], place)).is_false()
	for _i in 10:
		acorns.tick(MouseAcorns.FALLS_AFTER, _game.chick, _level.obstacles())
	assert_int(_lying().size()).is_less_equal(MouseAcorns.MOST)


## Kameny leží v každé hře jinde a dají se odvalit. Na žalud žádný nedopadne.
func test_no_rock_ever_lies_where_an_acorn_can_be() -> void:
	var map: MapData = load("res://content/maps/web_meadow/map.tres")
	var least := MouseAcorns.ROLLS_TO + MouseAcorns.ROOM
	for rock in map.rocks:
		for at in rock._lies_at():
			var message := "kámen %s na %s" % [rock.position, at]
			var gap := at.distance_to(OAK) - rock.radius
			assert_float(gap).override_failure_message(message).is_greater(least)


## Spadlý žalud nesmí zakrýt žádná rostlina, ať vyrostou kdekoli.
func test_fallen_acorns_are_not_hidden_by_plants() -> void:
	_start(1)
	var acorns := _level.life.acorns
	for planting in PLANTINGS:
		var meadow: Meadow = auto_free(Meadow.new())
		meadow.planting = 11 + planting
		meadow.build(_level.map)
		var plants := PackedVector3Array()
		for picture in meadow._plants.crowds:
			for plant in meadow._plants.crowds[picture]:
				if Vector2(plant.x, plant.y).distance_to(OAK) < 4.0:
					# Kolik země za sebou na výšku zakryje.
					var height := meadow._plants._grass.height(picture, absf(plant.z))
					var hides := height * Meadow.DEPTH_PER_HEIGHT
					plants.append(Vector3(plant.x, plant.y, hides))
		assert_int(plants.size()).is_greater(10)
		acorns._random.seed = planting
		for _i in 20:
			acorns.places.fill(Vector2.INF)
			acorns._fall(_level.obstacles())
			for place in _lying():
				for plant in plants:
					var before := plant.y - place.y
					var is_covering := before > 0.0 and before < plant.z
					is_covering = is_covering and absf(plant.x - place.x) < 0.25
					var message := "Rozmístění %d: %s zakrývá %s" % [11 + planting, plant, place]
					assert_bool(is_covering).override_failure_message(message).is_false()


## Kopnutý žalud se odkutálí před kuřátkem, zůstane na volném místě a myška si pro něj dojde.
func test_the_chick_kicks_an_acorn_and_the_mouse_still_finds_it() -> void:
	_start(2)
	var from := Vector2(-6.0, 9.6)
	_level.life.acorns.places[0] = from
	_game.chick.position = from + Vector2(-0.9, 0)
	for _i in roundi(0.4 / TICK):
		_game.tick(TICK, Vector2.RIGHT)
	var place := _level.life.acorns.places[0]
	assert_float(place.x).is_greater(from.x + 0.6)
	assert_bool(Walkable.new(_level.map).is_free(place, 0.2, _level.obstacles())).is_true()
	_game.chick.position = FAR
	assert_bool(_run_until(func() -> bool: return not _lying().has(place))).is_true()
	assert_str(String(_mouse.carrying)).is_equal("acorn")


## Vyrušená se ohlédne, žalud si nechá a sní ho jinde.
func test_the_disturbed_mouse_keeps_its_acorn() -> void:
	_start(3)
	assert_bool(_run_until(func() -> bool: return _mouse.action() == &"eat")).is_true()
	var place := _mouse.position
	_game.chick.position = place + Vector2(1.6, 0.6)
	_game.tick(TICK)
	assert_str(String(_mouse.action())).is_equal("idle")
	assert_str(String(_mouse.carrying)).is_equal("acorn")
	_game.chick.position = FAR
	assert_bool(_run_until(func() -> bool: return _mouse.action() == &"eat")).is_true()
	assert_float(_mouse.position.distance_to(place)).is_greater(0.5)


## Do postele si žalud nebere a zdřímnutí přes den není noc.
func test_the_mouse_goes_to_bed_without_an_acorn() -> void:
	_start(1)
	assert_bool(_run_until(func() -> bool: return _mouse.carrying == &"acorn")).is_true()
	_game.clock.time = 0.75
	GameFixture.run(_game, 14.0)
	assert_bool(_level.life.is_asleep()).is_true()
	assert_str(String(_mouse.carrying)).is_empty()


func test_acorns_are_seen_where_they_lie() -> void:
	var view: FallenAcorns = auto_free(FallenAcorns.new())
	add_child(view)
	var places: PackedVector2Array = [Vector2(1, 2), Vector2.INF]
	view.refresh(places)
	await await_millis(700)
	assert_bool(view._sprites[0].visible).is_true()
	assert_bool(view._sprites[1].visible).is_false()
	assert_float(view._sprites[0].position.x).is_equal_approx(1.0, 0.01)
	assert_float(view._sprites[0].position.y).is_less(0.2)
	places[0] = Vector2.INF
	view.refresh(places)
	assert_bool(view._sprites[0].visible).is_false()
