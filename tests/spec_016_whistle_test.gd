extends GdUnitTestSuite
## Přivolání vlka ze zadání docs/specs/016-trap-and-whistle.md, každý řádek za obě kuřátka.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest"]
## Kde kuřátko píská: na louce, za jezerem a v rohu lesa.
const PLACES: Dictionary[StringName, Array] = {
	&"meadow": [Vector2(-3.0, 1.0), Vector2(12.0, 0.4), Vector2(0.0, 9.0), Vector2(-10.05, -5.0)],
	&"web_meadow":
	[Vector2(-20.0, 0.5), Vector2(0.0, 0.3), Vector2(13.81, 0.08), Vector2(21.4, 0.2)],
	&"wolf_forest":
	[Vector2(-17.4, 0.3), Vector2(0.0, 3.0), Vector2(14.0, 0.3), Vector2(-4.6, 5.4)],
}

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()


func after() -> void:
	GameFixture.forget_save()


func _start(id: StringName) -> void:
	GameFixture.forget_save()
	_load(id)


func _load(id: StringName) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % id)
	_game = Game.new(data, SaveFile.new(GameFixture.save_path()))
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


## Kuřátko má píšťalku a vlk je doma.
func _have_whistle(id: StringName, map: StringName = &"meadow") -> void:
	_start(id)
	_game.chick.deeds = [&"mouse_free", &"branch_cut", &"trap_open"]
	_game.visit(map)


func _stand(place: Vector2) -> void:
	_game._appear_at(place)
	_game.chick.brain.stop()


func _wolf() -> FreeWolf:
	return _game.wolf


func _wait_for(event: StringName, seconds: float) -> bool:
	return _wait_until(func() -> bool: return _seen.has(event), seconds) >= 0.0


## Za kolik vteřin se to stane, -1.0, když se to nestane.
func _wait_until(happens: Callable, seconds: float, way: Vector2 = Vector2.ZERO) -> float:
	for i in roundi(seconds / GameFixture.TICK) + 1:
		if happens.call():
			return i * GameFixture.TICK
		_game.tick(GameFixture.TICK, way)
	return -1.0


func _is_away() -> bool:
	return not _wolf().is_shown()


## Na louce je doma v pelíšku (017), jinde pryč.
func _is_home() -> bool:
	return _wolf().phase in [&"away", &"sleeping"]


func _sees(place: Vector2) -> bool:
	return Sight.shows(_game.map, _game.chick.position, place)


func test_whistle_calls_the_wolf_within_five_seconds_on_every_map() -> void:
	for id in CHICKS:
		for map in MAPS:
			_have_whistle(id, map)
			if map == &"web_meadow":
				_game.level.song.finish()
			for place: Vector2 in PLACES[map]:
				_wolf()._vanish()
				_stand(place)
				_seen.clear()
				_game.whistle()
				assert_array(_seen).contains([&"whistled"])
				var message := "%s %s" % [map, place]
				var from := _wolf().character.position
				# Na louce smí vyběhnout i z pelíšku, na který je vidět (017).
				var is_from_bed := map == &"meadow" and from == _game.meadow.bed.at
				var pops_up := _sees(from) and not is_from_bed
				assert_bool(pops_up).override_failure_message(message).is_false()
				var came := _wait_until(func() -> bool: return _seen.has(&"wolf_came"), 5.0)
				assert_float(came).override_failure_message(message).is_between(0.01, 5.0)
				# Do domečku vlk nevleze, čeká vedle dveří.
				var center := _game.map.door if _game.map.is_on_home(place) else place
				var gap := _wolf().character.position.distance_to(center)
				assert_float(gap).override_failure_message(message).is_less(3.0)


## Ke kuřátku na leknínu se dobrodí.
func test_wolf_wades_to_a_chick_on_a_lily_pad() -> void:
	for id in CHICKS:
		_have_whistle(id, &"web_meadow")
		_game.level.song.finish()
		for i in _game.map.crossing:
			var pad := _game.map.pads[i]
			_wolf()._vanish()
			_stand(Vector2(pad.x, pad.y))
			_seen.clear()
			_game.whistle()
			assert_bool(_wait_for(&"wolf_came", 5.0)).is_true()
			GameFixture.run(_game, 2.0)
			assert_float(_wolf().distance()).is_less(3.0)


## Na první leknín jde Maja dojít (H134) a Juli skočit i s vlkem a druhým kuřátkem, nikdo je
## nezastaví a písnička zní jen za hráče.
func test_chick_walks_on_the_first_leaf_with_the_wolf_and_the_friend() -> void:
	for id in CHICKS:
		for row: float in [-0.6, 0.0, 0.6]:
			_have_whistle(id, &"web_meadow")
			_stand(Vector2(8.5, row))
			_game.whistle()
			assert_bool(_wait_for(&"wolf_came", 5.0)).is_true()
			var pad := Vector2(_game.map.pads[6].x, _game.map.pads[6].y)
			var is_there := func() -> bool: return _game.chick.position.distance_to(pad) < 0.4
			var way := (pad - _game.chick.position).normalized()
			var message := "%s %s" % [id, row]
			var is_jumping := id == &"red"
			if is_jumping:
				var is_near := func() -> bool: return _game.chick.position.distance_to(pad) < 1.7
				_wait_until(is_near, 6.0, way)
				_game.jump()
			var came := _wait_until(is_there, 6.0, way)
			GameFixture.run(_game, 0.7)
			assert_float(came).override_failure_message(message).is_greater(0.0)
			assert_int(_game.level.song.next_pad()).is_equal(1)
			assert_array(_seen).not_contains([&"splashed", &"pad_sank"])
			assert_int(_seen.count(&"jumped")).is_equal(int(is_jumping))
			GameFixture.run(_game, 6.0)
			assert_int(_game.level.song.next_pad()).is_equal(1)
			assert_bool(is_there.call()).is_true()
			assert_float(_wolf().distance()).is_less(3.5)
			assert_float(_game.friend.chick.position.distance_to(pad)).is_less(3.5)
			assert_bool(_game.friend.chick.leap.is_airborne()).is_false()


## Kuřátko přeskáče jezero a jde dál. Po suchu za ním cesta nevede.
func test_wolf_follows_the_chick_across_the_lake() -> void:
	for id in CHICKS:
		_have_whistle(id, &"web_meadow")
		_game.level.song.finish()
		_stand(Vector2(9.3, 0.3))
		_game.whistle()
		assert_bool(_wait_for(&"wolf_came", 5.0)).is_true()
		_game.chick.position = Vector2(21.3, 3.3)
		(
			assert_float(_wait_until(func() -> bool: return _wolf().distance() < 3.0, 8.0))
			. is_greater(0.0)
		)


## Kam to po suchu nejde, tam cesta vede vodou.
func test_path_leads_through_water_when_there_is_no_other() -> void:
	_have_whistle(&"red", &"web_meadow")
	var walk := PathWalk.new(_wolf().character, _game.map, FreeWolf.RADIUS)
	var there := walk.distance(Vector2(9.3, 0.3), Vector2(21.3, 3.3), [])
	assert_float(there).is_between(12.0, 20.0)


## I ke kuřátku, které před ním utíká.
func test_wolf_catches_up_with_a_running_chick() -> void:
	for way: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_have_whistle(&"red", &"wolf_forest")
		_stand(Vector2(0.0, 3.0))
		_game.whistle()
		var came := _wait_until(func() -> bool: return _seen.has(&"wolf_came"), 5.0, way)
		assert_float(came).is_between(0.01, 5.0)
		assert_float(_wolf().distance()).is_less(3.0)


func test_wolf_stays_about_twenty_seconds_and_runs_home() -> void:
	for id in CHICKS:
		_have_whistle(id, &"web_meadow")
		_stand(Vector2(-4.0, 2.0))
		_game.whistle()
		assert_bool(_wait_for(&"wolf_came", 5.0)).is_true()
		var stayed := 0.0
		while _wolf().phase == &"staying" and stayed < 30.0:
			assert_float(_wolf().distance()).is_less(3.4)
			_game.tick(GameFixture.TICK)
			stayed += GameFixture.TICK
		assert_float(stayed).is_between(19.0, 21.0)
		assert_float(_wait_until(_is_away, 6.0)).is_greater(0.5)
		assert_bool(_sees(_wolf().character.position)).is_false()


## Když jde hráč dál, vlk jde s ním a neplete se mu do cesty.
func test_wolf_walks_along() -> void:
	_have_whistle(&"red", &"wolf_forest")
	_stand(Vector2(-6.0, 0.0))
	_game.whistle()
	_wait_for(&"wolf_came", 5.0)
	GameFixture.run(_game, 2.0)
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		for i in 90:
			_game.tick(GameFixture.TICK, way)
			assert_float(_wolf().distance()).is_less(6.0)
		GameFixture.run(_game, 2.0)
		assert_float(_wolf().distance()).is_between(1.2, 3.4)


func test_whistle_beside_the_wolf_only_makes_him_happy() -> void:
	for id in CHICKS:
		_have_whistle(id)
		_stand(Vector2(-3.0, 1.0))
		_game.whistle()
		_wait_for(&"wolf_came", 5.0)
		GameFixture.run(_game, 10.0)
		var before := _wolf().character.position
		var left := _wolf().stays_left
		_seen.clear()
		_game.whistle()
		assert_str(String(_wolf().character.action())).is_equal("cheer")
		assert_bool(_wait_for(&"wolf_cheered", 0.2)).is_true()
		GameFixture.run(_game, 1.0)
		assert_array(_seen).not_contains([&"wolf_came"])
		assert_vector(_wolf().character.position).is_equal(before)
		# Dvacet vteřin se tím neprodlouží.
		assert_float(_wolf().stays_left).is_less(left)


func test_wolf_can_be_called_again_at_once() -> void:
	for id in CHICKS:
		_have_whistle(id)
		_stand(Vector2(-3.0, 1.0))
		for _round in 3:
			_seen.clear()
			_game.whistle()
			assert_bool(_wait_for(&"wolf_came", 5.0)).is_true()
			assert_float(_wait_until(_is_home, 30.0)).is_greater(19.0)
		# I cestou domů se otočí.
		_game.whistle()
		_wait_for(&"wolf_came", 5.0)
		_wait_until(func() -> bool: return _wolf().phase == &"leaving", 25.0)
		GameFixture.run(_game, 0.4)
		_seen.clear()
		_game.whistle()
		assert_bool(_wait_for(&"wolf_came", 5.0)).is_true()


func test_whistle_is_silent_in_sleep_hatching_and_after_the_last_heart() -> void:
	for id in CHICKS:
		_have_whistle(id)
		_game.clock.time = DayClock.NIGHT
		_game.tick(GameFixture.TICK)
		assert_bool(_game.is_sleeping()).is_true()
		_game.whistle()
		assert_array(_seen).not_contains([&"whistled"])
		assert_bool(_is_home()).is_true()
		_have_whistle(id)
		_game.hatch()
		_game.whistle()
		assert_array(_seen).not_contains([&"whistled"])
		assert_bool(_is_home()).is_true()
		_have_whistle(id, &"wolf_forest")
		_game.chick.hearts.value = 1
		_game._announce(WorldEvent.new(&"bitten", _game.chick.position + Vector2.RIGHT))
		assert_bool(_game.is_defeated()).is_true()
		_game.whistle()
		assert_array(_seen).not_contains([&"whistled"])


## Kdo přejde na jinou mapu, má vlka u sebe i tam, dokud jeho čas neuplyne.
func test_wolf_goes_with_the_chick_to_another_map() -> void:
	_have_whistle(&"red", &"wolf_forest")
	_game.whistle()
	_wait_for(&"wolf_came", 5.0)
	var left := _wolf().stays_left
	_game.visit(&"web_meadow")
	assert_float(_wolf().distance()).is_less(3.0)
	assert_float(_wolf().stays_left).is_equal(left)
