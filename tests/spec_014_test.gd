extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/014-hearts-and-wolf.md.
## Krmení vlka zkouší spec_015_wolf_test.gd, obraz wolf_view_test.gd.

const WOLF := Vector2(3.2, -1.5)
const BY_BUSH := Vector2(-8.5, -4.6)
const BY_POND := Vector2(-4.6, 5.4)
const START := Vector2(-17.4, 0.3)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()
	_watch(Game.new(GameFixture.chick(), SaveFile.new(GameFixture.save_path())))


func after() -> void:
	GameFixture.forget_save()


func _watch(game: Game) -> void:
	_game = game
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _come_to_forest() -> void:
	_game.visit(&"wolf_forest")
	assert_vector(_wolf().position).is_equal(WOLF)


func _forest() -> ForestLevel:
	return _game.level as ForestLevel


func _wolf() -> Character:
	return _forest().wolf.character


func _things() -> Array[StringName]:
	return _game.chick.things


func _hearts() -> int:
	return _game.chick.hearts.value


## Postaví kuřátko tak daleko od vlka, ve směru way od něj.
func _stand(distance: float, way: Vector2 = Vector2.LEFT) -> void:
	_game.chick.position = WOLF + way.normalized() * distance


func _wait_for(event: StringName, seconds: float) -> bool:
	for _i in roundi(seconds / GameFixture.TICK):
		if _seen.has(event):
			return true
		_game.tick(GameFixture.TICK)
	return _seen.has(event)


## Mezi dvěma kousnutími musí uběhnout dvě vteřiny.
func _get_bitten() -> void:
	GameFixture.run(_game, 2.0)
	_seen.clear()
	_stand(1.7)
	assert_bool(_wait_for(&"bitten", 3.0)).is_true()


func _lose_all_hearts() -> void:
	while _hearts() > 0:
		_get_bitten()
	GameFixture.run(_game, 3.0)


func _catch_fish() -> void:
	_game.chick.position = BY_POND
	_game.act()
	GameFixture.run(_game, 0.8)
	for _i in 3:
		while not _forest().fishing.is_biting():
			_game.tick(GameFixture.TICK)
		_game.act()
		_game.tick(GameFixture.TICK)
	GameFixture.run(_game, 3.0)


func _feed() -> void:
	_things().append_array([&"rod", &"fish"])
	_stand(4.4)
	_game.act()
	assert_bool(_wait_for(&"wolf_calmed", 5.0)).is_true()


func test_three_hearts_are_shown_from_the_first_visit() -> void:
	assert_array(_game.chick.deeds).not_contains([&"saw_forest"])
	_come_to_forest()
	assert_array([_hearts(), _game.chick.hearts.most]).is_equal([3, 3])
	assert_array(_game.chick.deeds).contains([&"saw_forest"])
	_game.visit(&"meadow")
	assert_array(_game.chick.deeds).contains([&"saw_forest"])


func test_hungry_wolf_lies_and_whines_every_six_seconds() -> void:
	_come_to_forest()
	_stand(11.9)
	assert_str(String(_wolf().icon())).is_equal("fish")
	var times: Array[float] = []
	var now := 0.0
	for _i in roundi(19.0 / GameFixture.TICK):
		_seen.clear()
		_game.tick(GameFixture.TICK)
		now += GameFixture.TICK
		if _seen.has(&"wolf_whimpered"):
			times.append(now)
		assert_str(String(_wolf().action())).is_equal("trapped")
	assert_int(times.size()).is_equal(4)
	for i in 3:
		assert_float(times[i + 1] - times[i]).is_equal_approx(6.0, 0.05)


func test_whining_is_heard_twelve_meters_away() -> void:
	_come_to_forest()
	for distance: float in [11.9, 12.1]:
		_game.chick.brain.stop()
		_forest().wolf.settle()
		_stand(distance)
		_game.tick(GameFixture.TICK)
		assert_bool(_game.chick.brain.current != null).is_equal(distance < 12.0)


## Kňučení nezastaví chůzi ani nepřeruší chytání.
func test_whining_does_not_disturb() -> void:
	_come_to_forest()
	_things().append(&"rod")
	_game.chick.position = BY_POND
	_game.act()
	GameFixture.run(_game, 7.0)
	assert_int(_seen.count(&"wolf_whimpered")).is_greater_equal(2)
	assert_bool(_forest().is_fishing()).is_true()
	_game.chick.brain.stop()
	_forest().wolf.settle()
	_game.chick.position = Vector2(-6.0, 0.0)
	var before := _game.chick.position
	GameFixture.run(_game, 1.0, Vector2.LEFT)
	assert_float(_game.chick.position.distance_to(before)).is_greater(2.6)


func test_wolf_growls_and_the_chick_is_startled() -> void:
	_come_to_forest()
	_stand(3.5)
	GameFixture.run(_game, 1.0)
	assert_array(_seen).not_contains([&"wolf_growled"])
	_stand(3.399)
	_game.tick(GameFixture.TICK)
	assert_array(_seen).contains([&"wolf_growled"])
	assert_str(String(_wolf().action())).is_equal("growl")
	assert_str(String(_game.chick.action())).is_equal("startle")
	GameFixture.run(_game, 5.0)
	assert_array(_seen).not_contains([&"bitten"])
	assert_int(_hearts()).is_equal(3)
	_stand(4.0)
	GameFixture.run(_game, 1.2)
	assert_str(String(_wolf().action())).is_equal("trapped")


## Kdo jde rovnou k vlkovi, uslyší vrčení včas, aby se stihl otočit.
func test_growl_comes_well_before_the_bite() -> void:
	_come_to_forest()
	_stand(5.0)
	var growled_at := -1.0
	for i in 200:
		_game.tick(GameFixture.TICK, Vector2.RIGHT)
		if growled_at < 0.0 and _seen.has(&"wolf_growled"):
			growled_at = i * GameFixture.TICK
		if _seen.has(&"bitten"):
			assert_float(i * GameFixture.TICK - growled_at).is_greater(0.9)
			return
	fail("Vlk nekousl")


func test_bite_lands_when_the_teeth_snap() -> void:
	_come_to_forest()
	_stand(1.9)
	GameFixture.run(_game, 2.0)
	assert_array(_seen).not_contains([&"bitten"])
	_stand(1.799)
	_game.tick(0.01)
	assert_str(String(_wolf().action())).is_equal("bite")
	var waited := 0.0
	while not _seen.has(&"bitten"):
		assert_int(_hearts()).is_equal(3)
		_game.tick(0.01)
		waited += 0.01
	assert_float(waited).is_equal_approx(0.24, 0.021)
	assert_int(_hearts()).is_equal(2)


## Ze všech stran: dopadne na volné sucho aspoň 2 m od vlka, a když tam zůstane stát, je v bezpečí.
func test_bitten_chick_lands_two_meters_away_and_can_flee() -> void:
	for i in 24:
		before_test()
		_come_to_forest()
		_stand(1.75, Vector2.from_angle(TAU * i / 24.0))
		if not Walkable.new(_game.map).is_free(_game.chick.position, 0.4, _forest().obstacles()):
			continue
		assert_bool(_wait_for(&"bitten", 1.0)).is_true()
		GameFixture.run(_game, 1.1)
		var place := _game.chick.position
		var message := "Směr %d, dopadlo na %s" % [i, place]
		assert_bool(_game.chick.leap.is_airborne()).is_false()
		assert_float(place.distance_to(WOLF)).override_failure_message(message).is_greater_equal(
			2.0
		)
		var is_free := Walkable.new(_game.map).is_free(place, 0.4, _forest().obstacles())
		assert_bool(is_free).override_failure_message(message).is_true()
		GameFixture.run(_game, 6.0)
		assert_int(_hearts()).override_failure_message(message).is_equal(2)
		GameFixture.run(_game, 1.0, WOLF.direction_to(place))
		assert_float(_game.chick.position.distance_to(WOLF)).is_greater(3.4)


func test_wolf_leaves_no_way_to_touch_him_without_a_bite() -> void:
	_come_to_forest()
	for i in 48:
		var way := Vector2.from_angle(TAU * i / 48.0)
		var walkable := Walkable.new(_game.map)
		assert_bool(walkable.is_free(WOLF + way * 1.8, 0.4, _forest().obstacles())).is_true()


func test_path_around_the_wolf_is_safe() -> void:
	_come_to_forest()
	assert_float(_game.map.path_half_width).is_equal(0.55)
	var path := _game.map.path
	for side: float in [-0.55, 0.0, 0.55]:
		_game.chick.position = START
		_walk_the_path(path, side)
		var back := path.duplicate()
		back.reverse()
		_walk_the_path(back, side)
	assert_array(_seen).not_contains([&"wolf_growled", &"bitten"])
	assert_int(_hearts()).is_equal(3)


## Druhé kuřátko si vlk nevšímá, ani když jde blíž k němu.
func test_path_is_safe_with_the_friend_too() -> void:
	_come_to_forest()
	_game.chick.remember(&"trap_open")
	_game.friend.arrive()
	_game.chick.deeds.erase(&"trap_open")
	_game.chick.position = START
	_game.friend.arrive()
	_walk_the_path(_game.map.path, 0.0)
	assert_float(_game.friend.chick.position.distance_to(_game.chick.position)).is_less(3.0)
	for i in 8:
		_game.friend.chick.position = WOLF + Vector2.from_angle(TAU * i / 8.0) * 1.75
		_game.tick(GameFixture.TICK)
	assert_array(_seen).not_contains([&"wolf_growled", &"bitten"])


func _walk_the_path(path: PackedVector2Array, side: float) -> void:
	for i in range(1, path.size() - 1):
		var aside := path[i - 1].direction_to(path[i + 1]).orthogonal() * side
		for _step in 300:
			var gap := path[i] + aside - _game.chick.position
			if gap.length() < 0.1:
				break
			_game.tick(GameFixture.TICK, gap.normalized())
			assert_float(_game.chick.position.distance_to(WOLF)).is_greater(3.4)
		assert_float(_game.chick.position.distance_to(path[i] + aside)).is_less(0.1)


func test_two_bites_are_at_least_two_seconds_apart() -> void:
	_come_to_forest()
	_get_bitten()
	_seen.clear()
	# Drží kuřátko pořád u vlka, i kdyby odletělo.
	for _i in roundi(1.95 / GameFixture.TICK):
		_stand(1.7)
		_game.tick(GameFixture.TICK)
	assert_array(_seen).not_contains([&"bitten"])
	assert_int(_hearts()).is_equal(2)
	for _i in roundi(0.6 / GameFixture.TICK):
		_stand(1.7)
		_game.tick(GameFixture.TICK)
	assert_int(_seen.count(&"bitten")).is_equal(1)
	assert_int(_hearts()).is_equal(1)


func test_wolf_lets_the_chick_with_a_fish_or_after_dinner_alone() -> void:
	_come_to_forest()
	_things().append(&"fish")
	for distance: float in [3.3, 1.7]:
		_stand(distance)
		GameFixture.run(_game, 3.0)
	assert_str(String(_wolf().action())).is_equal("trapped")
	assert_str(String(_wolf().icon())).is_equal("fish")
	_things().erase(&"fish")
	_feed()
	for distance: float in [3.3, 1.7]:
		_stand(distance)
		GameFixture.run(_game, 3.0)
	assert_array(_seen).not_contains([&"wolf_growled", &"bitten"])
	assert_int(_hearts()).is_equal(3)


## Spící kuřátko vlk nekousne a ráno má pořád čas odejít.
func test_sleep_does_not_refill_hearts_and_the_wolf_waits() -> void:
	_come_to_forest()
	_get_bitten()
	GameFixture.run(_game, 1.2)
	_game.clock.time = DayClock.NIGHT
	GameFixture.run(_game, 1.0)
	assert_bool(_game.is_sleeping()).is_true()
	_stand(1.7)
	_seen.clear()
	GameFixture.run(_game, 2.4)
	assert_array(_seen).not_contains([&"bitten"])
	_stand(2.1)
	GameFixture.run(_game, 2.0)
	assert_bool(_game.is_sleeping()).is_false()
	assert_int(_game.clock.day).is_equal(2)
	assert_int(_hearts()).is_equal(2)


func test_after_the_third_heart_it_gets_dark_and_the_level_starts_again() -> void:
	_come_to_forest()
	_game.chick.energy.value = 0.4
	for _i in 3:
		assert_bool(_game.is_defeated()).is_false()
		_get_bitten()
	assert_bool(_game.is_defeated()).is_true()
	GameFixture.run(_game, 2.5)
	assert_float(_game.defeat_shade()).is_greater(0.95)
	GameFixture.run(_game, 0.3)
	assert_object(_forest()).is_not_null()
	assert_vector(_game.chick.position).is_equal(START)
	assert_int(_game.clock.day).is_equal(2)
	assert_float(_game.clock.time).is_less(0.01)
	assert_float(_game.chick.energy.value).is_equal(1.0)
	assert_int(_hearts()).is_equal(3)


func test_after_losing_hearts_only_this_level_starts_again() -> void:
	_game.meadow.stump.sickle_taken = true
	_game.meadow.cuts = 3
	_game.visit(&"web_meadow")
	var web := _game.level as WebLevel
	web.web_cuts = 3
	web.key_given = true
	web.song.finish()
	_game.chick.remember(&"mouse_free")
	_come_to_forest()
	# Srp se zlomil u keře, takže ho kuřátko dostane zpátky.
	_things().assign([&"key", &"rod"])
	_game.chick.remember(&"branch_cut")
	_lose_all_hearts()
	for game: Game in [_game, GameFixture.load_game()]:
		_watch(game)
		assert_array(_things()).contains_exactly_in_any_order([&"sickle", &"key"])
		assert_array(_game.chick.deeds).contains([&"mouse_free"])
		assert_array(_game.chick.deeds).not_contains([&"wolf_fed", &"branch_cut"])
		assert_vector(_game.chick.position).is_equal(START)
		assert_bool(_game.meadow.is_open()).is_true()
		_game.visit(&"web_meadow")
		var again := _game.level as WebLevel
		assert_bool(again.is_mouse_free()).is_true()
		assert_int(again.song.verses).is_equal(3)
		_come_to_forest()
		assert_bool(_forest().wolf.is_hungry()).is_true()
		assert_str(String(_wolf().icon())).is_equal("fish")


## S rybou v zobáčku vlk nekouše, ale kdyby kuřátko o srdíčka přišlo, prut získá znovu.
func test_new_rod_can_always_be_made() -> void:
	var losses: Array[StringName] = [&"fishing", &"with_fish", &"loaded", &"fed"]
	for how in losses:
		before_test()
		_come_to_forest()
		_game.chick.remember(&"mouse_free")
		_game.chick.position = BY_BUSH
		_game.act()
		GameFixture.run(_game, 4.0)
		assert_array(_things()).contains_exactly([&"rod"])
		if how == &"fishing":
			_game.chick.position = BY_POND
			_game.act()
			GameFixture.run(_game, 1.0)
			assert_bool(_forest().is_fishing()).is_true()
		else:
			_catch_fish()
			assert_array(_things()).contains_exactly([&"rod", &"fish"])
		if how == &"fed":
			_stand(4.4)
			_game.act()
			assert_bool(_wait_for(&"wolf_calmed", 5.0)).is_true()
		if how == &"loaded":
			_game._save()
			_watch(GameFixture.load_game())
			assert_array(_things()).contains_exactly([&"rod", &"fish"])
		for _i in 3:
			_game._announce(WorldEvent.new(&"bitten", _game.chick.position + Vector2(0.8, 0)))
			GameFixture.run(_game, 1.2)
		GameFixture.run(_game, 2.0)
		assert_vector(_game.chick.position).is_equal(START)
		assert_array(_things()).contains_exactly([&"sickle"])
		_watch(GameFixture.load_game())
		_come_to_forest()
		assert_bool(_forest().wolf.is_hungry()).is_true()
		_game.chick.position = BY_BUSH
		assert_str(String(_game.context())).is_equal("cut")
		_game.act()
		GameFixture.run(_game, 4.0)
		assert_array(_things()).contains_exactly([&"rod"])
		_catch_fish()
		assert_array(_things()).contains([&"fish"])


func test_hearts_are_saved_and_an_older_game_has_three() -> void:
	_come_to_forest()
	_get_bitten()
	GameFixture.run(_game, 1.2)
	_game._save()
	assert_int(GameFixture.load_game().chick.hearts.value).is_equal(2)
	var older := SaveData.new().to_dictionary()
	older.erase("hearts")
	older.erase("most_hearts")
	older["version"] = 8
	assert_int(SaveData.from_dictionary(older).hearts).is_equal(3)
