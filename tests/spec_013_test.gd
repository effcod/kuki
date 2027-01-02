extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/013-second-chick.md.

const CHICKS: Array[String] = ["red", "rainbow"]
const THICKET := Vector2(9.6, -6.6)
const OTHER_SAVE := "user://test_other_save_%d.json"

var _game: Game
var _friend: Character
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()
	_open("red")


func after() -> void:
	GameFixture.forget_save()


func _open(chick: String, path: String = GameFixture.save_path()) -> void:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % chick)
	_game = GameFixture.open(data, path)
	_friend = _game.friend.chick
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	# Trsy s žížalkou se vrtí samy od sebe.
	_game.happened.connect(
		func(event: WorldEvent) -> void:
			if event.kind != &"bark_rustled":
				_seen.append(event.kind)
	)


## Past otevírá část 016 a větve odtahuje 080, tady stačí jejich skutky.
func _free_friend() -> void:
	_game.chick.remember(&"trap_open")
	_game.chick.remember(Friend.FREE)


## Kuřátka jsou spolu na mapě, na které hráč stojí na zvoleném místě.
func _go_together(map: StringName, at: Vector2) -> void:
	_free_friend()
	_game.visit(map)
	_put(at)


func _put(at: Vector2) -> void:
	_game.chick.position = at
	_game.friend.arrive()


func _map_name() -> String:
	return _game.map.resource_path.get_base_dir().get_file()


func _gap() -> float:
	return _friend.position.distance_to(_game.chick.position)


## Hráč jde daným směrem. Vrátí nejmenší a největší vzdálenost cestou.
func _walk(seconds: float, wanted: Vector2) -> Vector2:
	var limits := Vector2(INF, 0.0)
	for _i in roundi(seconds / GameFixture.TICK):
		_game.tick(GameFixture.TICK, wanted)
		limits = Vector2(minf(limits.x, _gap()), maxf(limits.y, _gap()))
		(
			assert_bool(GameFixture.is_friend_well_placed(_game))
			. override_failure_message(str(_friend.position))
			. is_true()
		)
	return limits


## V lehčí hře vykoukne jednou a ukáže, koho se bojí. V těžší se neukáže (080).
func test_peeks_out_of_the_thicket_once_and_only_in_the_easy_game() -> void:
	for chick in CHICKS:
		var may_peek := chick == "rainbow"
		GameFixture.forget_save()
		_open(chick)
		_game.visit(&"wolf_forest")
		assert_bool(_game.friend.is_shown()).is_false()
		_game.chick.position = THICKET + Vector2(0, 4.2)
		GameFixture.run(_game, 1.0)
		assert_array(_seen).not_contains([&"thicket_rustled"])
		_game.chick.position = THICKET + Vector2(0, 3.9)
		GameFixture.run(_game, 1.0)
		assert_array(_seen).contains([&"thicket_rustled", &"friend_peeped_near"])
		assert_bool(_game.friend.is_shown()).is_equal(may_peek)
		assert_str(String(_friend.icon())).is_equal("wolf" if may_peek else "")
		GameFixture.run(_game, 2.0)
		assert_bool(_game.friend.is_shown()).is_false()
		assert_str(String(_friend.icon())).is_empty()
		# Kdo tu zůstane, tomu už nepípne. Kdo se vrátí, tomu ano, ale vykouklo jen jednou.
		assert_int(_seen.count(&"thicket_rustled")).is_equal(1)
		_game.chick.position = THICKET + Vector2(0, 6.0)
		GameFixture.run(_game, 0.2)
		_game.chick.position = THICKET + Vector2(0, 3.0)
		GameFixture.run(_game, 0.2)
		assert_int(_seen.count(&"thicket_rustled")).is_equal(2)
		assert_bool(_game.friend.is_shown()).is_false()


func test_freed_friend_jumps_out_and_both_rejoice() -> void:
	# Past jde otevřít jen u nakrmeného vlka.
	_game.chick.remember(&"wolf_fed")
	_game.visit(&"wolf_forest")
	_game.chick.position = Vector2(3.2, 0.6)
	GameFixture.run(_game, 0.5)
	assert_bool(_game.friend.is_shown()).is_false()
	_free_friend()
	GameFixture.run(_game, 0.2)
	assert_bool(_game.friend.is_shown()).is_true()
	for _i in 200:
		if _seen.has(&"friend_met"):
			break
		_game.tick(GameFixture.TICK)
	assert_array(_seen).contains_exactly([&"friend_came_out", &"friend_met"])
	assert_float(_gap()).is_between(1.0, 3.0)
	for chick: Character in [_game.chick, _friend]:
		assert_str(String(chick.action())).is_equal("enjoy")
		assert_str(String(chick.icon())).is_equal("joy")
	# Bubliny jsou vedle sebe, ne přes sebe.
	assert_float(absf(_friend.position.x - _game.chick.position.x)).is_greater(1.0)


func test_friend_no_longer_peeks_when_it_is_out() -> void:
	_go_together(&"wolf_forest", THICKET + Vector2(0, 6))
	_game.chick.position = THICKET + Vector2(0, 3)
	GameFixture.run(_game, 1.0)
	assert_array(_seen).not_contains([&"thicket_rustled"])


func test_follows_between_one_and_three_meters() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest"]:
		_go_together(map, Vector2(-6, 0.4))
		GameFixture.run(_game, 1.0)
		for way: Vector2 in [
			Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP, Vector2(0.5, 0), Vector2(-1, 1)
		]:
			var limits := _walk(1.6, way)
			(
				assert_bool(limits.x >= 1.0 and limits.y <= 3.0)
				. override_failure_message("%s %s: %s" % [map, way, limits])
				. is_true()
			)


func test_walks_around_obstacles() -> void:
	# Kolem klád, křoví, tůně a kamenů v lese, za hnízdem a pavučinou v levelu 2.
	_go_together(&"wolf_forest", Vector2(-1.5, 2))
	for place: Vector2 in [
		Vector2(2.2, -8), Vector2(-8.5, -8), Vector2(-4.4, 10.4), Vector2(13, 6), Vector2(-15, 1)
	]:
		_travel_to(place)
	_go_together(&"web_meadow", Vector2(-11.5, -0.5))
	for place: Vector2 in [Vector2(3, -9), Vector2(-16.5, 5), Vector2(-12.3, 11), Vector2(0, 5)]:
		_travel_to(place)


func _travel_to(place: Vector2) -> void:
	var route := Pathfinder.new(_game.map, 0.4).path(
		_game.chick.position, place, _game.level.obstacles()
	)
	var farthest := 0.0
	for corner in route:
		for _i in 600:
			if _game.chick.position.distance_to(corner) < 0.12:
				break
			_game.tick(GameFixture.TICK, _game.chick.position.direction_to(corner))
			farthest = maxf(farthest, _gap())
			assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()
	assert_float(_game.chick.position.distance_to(place)).is_less(0.6)
	assert_float(farthest).override_failure_message("%s: %s" % [place, farthest]).is_less(3.0)


func test_steps_out_of_the_way_and_out_of_the_view() -> void:
	_go_together(&"meadow", Vector2(-2, 1.5))
	for side: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]:
		_put(Vector2(-2, 1.5))
		_friend.position = _game.chick.position + side * 1.4
		_game.chick.facing = side
		GameFixture.run(_game, 1.6)
		var away := _friend.position - _game.chick.position
		assert_float(away.length()).is_between(1.0, 3.0)
		# Nezakrývá hráčovo kuřátko ani bublinu nad ním a není tam, kam se kuřátko dívá.
		assert_float(absf(away.x)).is_greater(0.95)
		assert_float(away.normalized().dot(side)).is_less(0.8)


func test_changes_nothing_the_player_can_do() -> void:
	_go_together(&"meadow", FoodFixture.grass(_game))
	GameFixture.run(_game, 1.0)
	assert_str(String(_game.nearby)).is_equal("dig_grass")
	_friend.position = _game.chick.position + _game.chick.facing * 0.5
	assert_str(String(_game.nearby)).is_equal("dig_grass")
	var before := _game.chick.position
	_game.tick(GameFixture.TICK, _game.chick.facing)
	assert_float(_game.chick.position.distance_to(before)).is_greater(0.08)


func test_catches_up_in_two_seconds() -> void:
	for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest"]:
		var half := (load("res://content/maps/%s/map.tres" % map) as MapData).half_size
		for share: float in [0.75, -0.75]:
			_go_together(map, Vector2(-half.x * share, 0.4))
			_game.chick.position = Vector2(half.x * share, 0.4)
			if not _game.map.is_dry(_game.chick.position, 0.4):
				_game.chick.position = _game.level.nearest_shore(_game.chick.position)
			assert_float(_gap()).is_greater(8.0)
			GameFixture.run(_game, 2.0)
			assert_float(_gap()).override_failure_message("%s %s" % [map, share]).is_less(3.0)
			assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()


func test_gets_over_a_jump_and_a_long_flight() -> void:
	_go_together(&"meadow", Vector2(-10, 1.5))
	_game.jump()
	_walk(1.0, Vector2.RIGHT)
	_game.chick.leap.flight_skill = 1.0
	_game.chick.leap.running = 2.0
	_game.jump()
	assert_bool(_game.chick.leap.flying).is_true()
	assert_float(_walk(2.2, Vector2.RIGHT).y).is_less(3.2)
	_walk(1.0, Vector2.ZERO)
	assert_float(_gap()).is_less(3.0)
	assert_bool(_friend.leap.is_airborne()).is_false()


func test_crosses_the_lake_on_the_pads_and_back() -> void:
	_go_together(&"web_meadow", Vector2(9, 0.2))
	_game.level.song.finish()
	GameFixture.run(_game, 1.0)
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		for _i in 60:
			if _game.map.is_dry(_game.chick.position + way * 0.5, 0.4) and _i > 6:
				break
			_look_at_next_pad(way)
			_game.jump()
			_walk(1.8, Vector2.ZERO)
			assert_float(_gap()).is_less(3.5)
			assert_bool(_friend.leap.is_airborne()).is_false()
			if _game.map.is_dry(_game.chick.position, 0.4):
				_walk(0.2, way)
		_walk(1.2, way)
		assert_float((_game.chick.position.x - 14.6) * way.x).is_greater(4.0)
		assert_bool(_game.map.is_dry(_game.chick.position, 0.4)).is_true()
		assert_float(_gap()).is_less(3.0)
		# Kdo stojí hned na kraji břehu, na toho počká na posledním leknínu.
		var is_dry := _game.map.is_dry(_friend.position, 0.4)
		assert_bool(is_dry or _game.level.song.holds(_friend.position)).is_true()


## Otočí se k dalšímu leknínu cesty, která po písničce zůstala.
func _look_at_next_pad(way: Vector2) -> void:
	var path := Array(_game.level.song.crossing)
	if way == Vector2.LEFT:
		path.reverse()
	for pad: int in path:
		var at := Vector2(_game.map.pads[pad].x, _game.map.pads[pad].y)
		if (at - _game.chick.position).dot(way) > 0.5:
			_game.chick.look_at(at)
			return
	_game.chick.facing = way


func test_waits_for_the_song_on_solid_ground() -> void:
	_go_together(&"web_meadow", Vector2(9.4, 0.05))
	var pads := _game.map.pads
	for pad: int in [6, 1, 8]:
		var at := Vector2(pads[pad].x, pads[pad].y)
		_game.chick.facing = _game.chick.position.direction_to(at)
		_game.jump()
		_walk(1.8, Vector2.ZERO)
		# Myška volá a kuřátko se po ní na chvilku ohlédne.
		_game.chick.brain.stop()
		assert_vector(_game.chick.position).is_equal_approx(at, Vector2(0.1, 0.1))
		assert_bool(_friend.leap.is_airborne()).is_false()
	assert_int(_game.level.song.verses).is_equal(1)
	# Špatný leknín se potopí, hráče odnese proud a druhé kuřátko zase stojí na suchu u něj.
	_game.chick.facing = Vector2.RIGHT
	_game.jump()
	_walk(4.0, Vector2.ZERO)
	assert_array(_seen).contains([&"pad_sank"])
	assert_float(_gap()).is_less(3.0)
	assert_bool(_friend.leap.is_airborne()).is_false()


func test_comes_to_every_map() -> void:
	_go_together(&"wolf_forest", Vector2(-17.0, 0.3))
	_walk(1.2, Vector2.LEFT)
	assert_str(_map_name()).is_equal("web_meadow")
	assert_float(_gap()).is_less(3.0)
	_put(Vector2(-22, 0.3))
	_walk(1.0, Vector2.LEFT)
	assert_object(_game.level).is_same(_game.meadow)
	assert_float(_gap()).is_less(3.0)
	# Vysoká tráva zavřeného přechodu obě kuřátka zastaví, posekaná je pustí.
	_put(Vector2(12.0, 0.4))
	assert_float(_walk(2.0, Vector2.RIGHT).y).is_less(3.0)
	assert_object(_game.level).is_same(_game.meadow)
	_game.meadow.cuts = 3
	_walk(1.5, Vector2.RIGHT)
	assert_str(_map_name()).is_equal("web_meadow")
	assert_float(_gap()).is_less(3.0)


func test_sleeps_next_to_the_chick_and_gets_up_with_it() -> void:
	# Doma, v hnízdě v levelu 2 a venku v lese.
	_go_together(&"meadow", _game.map.door)
	_walk(4.0, Vector2(-0.5, -1))
	assert_bool(_game._night.is_offered(_game.level)).is_true()
	_sleep_and_wake()
	_go_together(&"web_meadow", Vector2(-12.3, 7.4))
	(_game.level as WebLevel).nest_shown = true
	_sleep_and_wake()
	_go_together(&"wolf_forest", Vector2(0, 0))
	_sleep_and_wake()


func _sleep_and_wake() -> void:
	var day := _game.clock.day
	_game._night.fall_asleep(_game.level, _game.level.can_sleep())
	GameFixture.run(_game, 2.0)
	assert_bool(_game.is_sleeping()).is_true()
	assert_str(String(_friend.action())).is_equal("sleep")
	assert_float(_gap()).is_between(0.8, 2.0)
	GameFixture.run(_game, 1.6)
	assert_int(_game.clock.day).is_equal(day + 1)
	assert_bool(_game.is_sleeping()).is_false()
	assert_str(String(_friend.action())).is_not_equal("sleep")


func test_goes_into_the_house_and_out_again() -> void:
	_go_together(&"meadow", _game.map.door + Vector2(1, 1))
	_walk(4.0, Vector2(-0.5, -1))
	assert_bool(_game.map.is_in_home(_game.chick.position)).is_true()
	assert_bool(_game.map.is_on_home(_friend.position)).is_true()
	_walk(5.0, Vector2(0.5, 1))
	assert_bool(_game.map.is_on_home(_game.chick.position)).is_false()
	assert_bool(_game.map.is_on_home(_friend.position)).is_false()
	assert_float(_gap()).is_less(3.0)


func test_costs_and_gives_nothing() -> void:
	var alone := GameFixture.new_game()
	_open("rainbow")
	_go_together(&"meadow", alone.map.door)
	for game: Game in [alone, _game]:
		game.clock.day_seconds = 100000.0
		game.chick.position = Vector2(-4, 1.2)
		GameFixture.run(game, 4.0, Vector2.RIGHT)
		game.jump()
		GameFixture.run(game, 1.0)
	assert_float(_game.chick.energy.value).is_equal_approx(alone.chick.energy.value, 0.0001)
	assert_int(_game.chick.hearts.value).is_equal(3)
	assert_array([_friend.energy.value, _friend.hearts.value]).is_equal([1.0, 3])


func test_loses_no_hearts_and_waits_at_the_entrance_after_defeat() -> void:
	_go_together(&"wolf_forest", Vector2(-11, 0))
	_game.level.hits = {&"bitten": 2.0}
	for _i in 3:
		_game._announce(WorldEvent.new(&"bitten", _game.chick.position + Vector2(0.8, 0), 5.0))
		GameFixture.run(_game, 1.2)
	assert_int(_friend.hearts.value).is_equal(3)
	GameFixture.run(_game, 2.0)
	assert_vector(_game.chick.position).is_equal(_game.map.door)
	assert_float(_gap()).is_less(3.0)
	assert_bool(GameFixture.is_friend_well_placed(_game)).is_true()


func test_loaded_game_has_the_friend_right_there() -> void:
	for chick in CHICKS:
		GameFixture.forget_save()
		_open(chick)
		_free_friend()
		_game._save()
		_open(chick)
		assert_str(String(_friend.data.id)).is_equal("rainbow" if chick == "red" else "red")
		assert_bool(_game.friend.is_shown()).is_true()
		assert_float(_gap()).is_less(3.0)
		GameFixture.run(_game, 1.0)
		assert_array(_seen).is_empty()
	GameFixture.forget_save()
	_open("red")
	assert_bool(_game.friend.is_shown()).is_false()


func test_the_other_saved_game_stays_the_same() -> void:
	var path := OTHER_SAVE % OS.get_process_id()
	_open("rainbow", path)
	_game.chick.things.append(&"sickle")
	_game._save()
	var before := FileAccess.get_file_as_string(path)
	_open("red")
	_free_friend()
	GameFixture.run(_game, 1.0)
	_game._save()
	assert_str(FileAccess.get_file_as_string(path)).is_equal(before)
	_open("rainbow", path)
	assert_bool(_game.friend.is_shown()).is_false()
	DirAccess.remove_absolute(path)
	assert_str(Main.SAVES[&"red"]).is_not_equal(Main.SAVES[&"rainbow"])
