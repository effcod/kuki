extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/015-rod-and-fish.md. Krmení vlka je ve spec_015_wolf_test.gd.
## Čas na klepnutí a počítání zásahů zkouší fishing_test.gd, klepání skutečnými událostmi
## spec_015_touch_test.gd.

const CHICKS: Array[String] = ["red", "rainbow"]
const BY_WEB := Vector2(3.05, -5.3)
const BY_BUSH := Vector2(-8.5, -4.6)
const BY_POND := Vector2(-4.6, 5.4)

var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	_open("red")


func after() -> void:
	GameFixture.forget_save()


func _open(chick: String) -> void:
	GameFixture.forget_save()
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % chick)
	_watch(GameFixture.open(data))
	GameFixture.go_to_second_map(_game)


func _watch(game: Game) -> void:
	_game = game
	_game.clock.day_seconds = 100000.0
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _forest() -> ForestLevel:
	return _game.level as ForestLevel


func _things() -> Array[StringName]:
	return _game.chick.things


func _go_to_bush() -> void:
	_game.visit(&"wolf_forest")
	_game.chick.position = BY_BUSH


## Projde přechodem, ať je les na mapě vedle, jako ve skutečné hře.
func _go_back_to_web() -> void:
	_game.chick.position = _game.map.gates[0].place
	_game.tick(GameFixture.TICK)
	_game.chick.position = BY_WEB


func _act(seconds: float) -> void:
	_game.act()
	GameFixture.run(_game, seconds)


func _free_mouse() -> void:
	_game.chick.position = BY_WEB
	for _i in WebLevel.WEB_CUTS:
		_act(0.7)
	# Kuřátko se z myšky raduje, chvíli nic jiného nedělá.
	GameFixture.run(_game, 3.0)


func _make_rod() -> void:
	_go_to_bush()
	_act(0.7)
	GameFixture.run(_game, 3.0)


func _cast(at: Vector2 = BY_POND) -> void:
	_game.chick.position = at
	_act(0.8)


func _wait_for_bite() -> void:
	for _i in 200:
		if _forest().fishing.is_biting():
			return
		_game.tick(GameFixture.TICK)
	fail("Záběr nepřišel")


func _catch_fish() -> void:
	for _i in 3:
		_wait_for_bite()
		_game.act()
		_game.tick(GameFixture.TICK)


func test_one_cut_with_the_sickle_makes_a_rod() -> void:
	_go_to_bush()
	assert_str(String(_game.context())).is_equal("cut")
	assert_bool(_forest().is_bush_cut()).is_false()
	_act(0.7)
	assert_array(_things()).contains([&"rod"])
	assert_bool(_forest().is_bush_cut()).is_true()
	assert_array(_seen).contains([&"branch_cut", &"rod_made"])
	assert_str(String(_game.chick.icon())).is_equal("rod")
	assert_str(String(_game.chick.carrying)).is_empty()
	GameFixture.run(_game, 3.0)
	assert_str(String(_game.context())).is_empty()


func test_bush_cannot_be_cut_from_afar_or_without_the_sickle() -> void:
	_go_to_bush()
	_game.chick.position = Vector2(-8.5, -3.9)
	assert_str(String(_game.context())).is_empty()
	_game.chick.position = BY_BUSH
	_things().clear()
	assert_str(String(_game.context())).is_empty()


func test_mouse_first_and_the_sickle_breaks_at_the_bush() -> void:
	_free_mouse()
	assert_array(_things()).contains_exactly([&"sickle"])
	_go_to_bush()
	_act(0.7)
	assert_array(_things()).contains_exactly([&"rod"])
	assert_int(_seen.count(&"sickle_broke")).is_equal(1)


func test_bush_first_and_the_sickle_breaks_at_the_web() -> void:
	_make_rod()
	assert_array(_things()).contains_exactly([&"sickle", &"rod"])
	assert_array(_seen).not_contains([&"sickle_broke"])
	_go_back_to_web()
	for cut in WebLevel.WEB_CUTS:
		assert_array(_things()).contains([&"sickle"])
		assert_str(String(_game.context())).is_equal("cut")
		_act(0.7)
	assert_array(_things()).contains_exactly([&"rod"])
	assert_int(_seen.count(&"sickle_broke")).is_equal(1)
	assert_bool((_game.level as WebLevel).is_mouse_free()).is_true()


## I když se mezi seknutími do pavučiny hra uloží a hráč si odskočí do lesa.
func test_half_cut_web_keeps_the_sickle_through_the_bush_and_a_save() -> void:
	_game.chick.position = BY_WEB
	_act(0.7)
	_make_rod()
	_game._save()
	_watch(GameFixture.load_game())
	assert_array(_things()).contains([&"sickle", &"rod"])
	_go_back_to_web()
	for _i in WebLevel.WEB_CUTS - 1:
		_act(0.7)
	assert_bool((_game.level as WebLevel).is_mouse_free()).is_true()
	assert_array(_things()).contains_exactly([&"rod"])


func _load_with(things: Array[StringName], deeds: Array[StringName], version: int) -> SaveData:
	var saved := SaveData.new()
	saved.sickle_taken = true
	saved.things = things
	saved.deeds = deeds
	saved.web_cuts = SaveData.OLD_WEB_CUTS if deeds.has(&"mouse_free") else 0
	var source := saved.to_dictionary()
	source["version"] = version
	return SaveData.from_dictionary(source)


func test_older_save_without_the_sickle_gets_it_back_until_the_branch_is_cut() -> void:
	for version: int in [7, 8, 9, 10]:
		var data := _load_with([&"key"], [&"mouse_free"], version)
		assert_array(data.things).contains_exactly([&"sickle", &"key"])
	assert_array(_load_with([], [], 9).things).contains_exactly([&"sickle"])
	assert_array(_load_with([&"rod"], [&"branch_cut"], 9).things).contains([&"sickle"])
	var both: Array[StringName] = [&"mouse_free", &"branch_cut"]
	assert_array(_load_with([&"rod"], both, 9).things).contains_exactly([&"rod"])
	# Kdo srp ještě nenašel, ten ho nedostane.
	assert_array(SaveData.from_dictionary(SaveData.new().to_dictionary()).things).is_empty()


func test_broken_sickle_stays_broken_after_loading() -> void:
	_free_mouse()
	_make_rod()
	_game._save()
	_watch(GameFixture.load_game())
	assert_array(_things()).contains_exactly([&"rod"])
	assert_bool(_forest().is_bush_cut()).is_true()
	assert_bool(_forest().is_branch_lying()).is_false()


func test_after_losing_all_hearts_a_new_branch_lies_by_the_bush() -> void:
	_free_mouse()
	_things().append(&"key")
	_make_rod()
	_cast()
	_catch_fish()
	assert_array(_things()).contains_exactly([&"key", &"rod", &"fish"])
	_game.chick.remember(&"wolf_fed")
	for _i in 3:
		_game._announce(WorldEvent.new(&"bitten", _game.chick.position + Vector2(0.8, 0)))
		GameFixture.run(_game, 1.2)
	GameFixture.run(_game, 2.0)
	assert_int(_game.chick.hearts.value).is_equal(3)
	# Keř je zase celý, srp proto kuřátko dostalo zpátky. Platí to i po načtení.
	for _i in 2:
		assert_vector(_game.chick.position).is_equal(_game.map.door)
		assert_array(_things()).contains_exactly_in_any_order([&"key", &"sickle"])
		assert_array(_game.chick.deeds).contains([&"mouse_free"])
		assert_array(_game.chick.deeds).not_contains([&"wolf_fed", &"branch_cut"])
		_watch(GameFixture.load_game())
	_go_to_bush()
	assert_bool(_forest().is_branch_lying()).is_false()
	assert_str(String(_game.context())).is_equal("cut")
	_act(1.6)
	assert_array(_seen).contains([&"sickle_broke"])
	assert_array(_things()).contains_exactly([&"key", &"rod"])
	assert_str(String(_game.chick.carrying)).is_empty()
	assert_bool(_forest().is_branch_lying()).is_false()
	GameFixture.run(_game, 3.0)
	_cast()
	_catch_fish()
	assert_array(_things()).contains([&"fish"])


func test_losing_hearts_before_the_bush_leaves_it_whole() -> void:
	_go_to_bush()
	assert_bool(_forest().forget()).is_true()
	assert_array(_things()).contains_exactly([&"sickle"])
	assert_bool(_forest().is_branch_lying()).is_false()
	assert_str(String(_game.context())).is_equal("cut")


func test_rod_is_cast_at_the_pond_and_the_float_is_on_the_water() -> void:
	_make_rod()
	_game.chick.position = BY_POND
	assert_str(String(_game.context())).is_equal("rod")
	_act(0.8)
	assert_array(_seen).contains([&"line_cast"])
	assert_str(String(_game.chick.action())).is_equal("fish")
	assert_float(_game.map.water_distance(_forest().fishing.spot)).is_less(-0.4)
	_game.chick.brain.stop()
	_game.chick.position = Vector2(-4.6, 4.6)
	assert_str(String(_game.context())).is_empty()


func test_no_fishing_without_a_rod_with_a_fish_or_for_a_fed_wolf() -> void:
	_go_to_bush()
	_game.chick.position = BY_POND
	assert_str(String(_game.context())).is_empty()
	_things().append(&"rod")
	assert_str(String(_game.context())).is_equal("rod")
	_things().append(&"fish")
	assert_str(String(_game.context())).is_empty()
	_things().erase(&"fish")
	_game.chick.remember(&"wolf_fed")
	assert_bool(_forest().is_wolf_fed()).is_true()
	assert_str(String(_game.context())).is_empty()


## Z každého místa na břehu jde nahodit a kuřátko splávek nezakryje.
func test_float_is_seen_from_every_shore() -> void:
	_make_rod()
	var walkable := Walkable.new(_game.map)
	var checked := 0
	for x in range(-40, 0):
		for y in range(20, 60):
			var place := Vector2(x, y) * 0.2
			var gap := _game.map.water_distance(place)
			if gap < 0.45 or gap > 1.0 or not walkable.is_free(place, 0.4):
				continue
			checked += 1
			_game.chick.position = place
			var message := "z %s" % place
			assert_str(String(_game.context())).override_failure_message(message).is_equal("rod")
			_game.act()
			# Dokud ryba nezabere, tlačítko nenabízí nic, ani hrabání.
			assert_str(String(_game.context())).override_failure_message(message).is_empty()
			var away := _forest().fishing.spot - place
			_game.chick.brain.stop()
			var is_seen := away.y > 0.7 or absf(away.x) > 1.2
			assert_bool(is_seen).override_failure_message(message).is_true()
	assert_int(checked).is_greater(100)


## Nad kuřátkem jsou při chytání jen rybky (H310), záběr prozradí splávek, zvuk a tlačítko.
func test_bite_is_announced_and_shown_even_to_a_hungry_chick() -> void:
	_make_rod()
	_cast()
	_game.chick.energy.value = 0.0
	_game.tick(GameFixture.TICK)
	assert_str(String(_game.chick.icon())).is_empty()
	_wait_for_bite()
	assert_array(_seen).contains([&"fish_bites"])
	assert_str(String(_game.chick.icon())).is_empty()
	assert_str(String(_game.context())).is_equal("bite")
	_game.chick.brain.stop()
	assert_str(String(_game.chick.icon())).is_equal("worm")


func test_three_taps_in_time_catch_the_fish() -> void:
	# Juli má na klepnutí míň času, viz docs/specs/030-difficulty.md.
	var waits: Dictionary[String, float] = {"red": 0.6, "rainbow": 0.8}
	for chick in CHICKS:
		_open(chick)
		_make_rod()
		_cast()
		for tug in 3:
			assert_array(_things()).not_contains([&"fish"])
			_wait_for_bite()
			GameFixture.run(_game, waits[chick])
			assert_bool(_forest().fishing.is_biting()).is_true()
			_game.act()
			_game.tick(GameFixture.TICK)
		assert_int(_seen.count(&"fish_tugged")).is_equal(2)
		assert_int(_seen.count(&"fish_caught")).is_equal(1)
		assert_array(_things()).contains_exactly([&"sickle", &"rod", &"fish"])
		assert_str(String(_game.chick.icon())).is_equal("fish")
		assert_bool(_forest().is_fishing()).is_false()


func test_walking_away_ends_fishing_and_the_rod_stays() -> void:
	_make_rod()
	for way: Vector2 in [Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		_cast()
		GameFixture.run(_game, 1.0)
		assert_bool(_forest().is_fishing()).is_true()
		var before := _game.chick.position
		GameFixture.run(_game, 0.5, way)
		assert_bool(_forest().is_fishing()).is_false()
		assert_float(_game.chick.position.distance_to(before)).is_greater(0.8)
		assert_array(_things()).contains([&"rod"])
		assert_bool(_game.help()).is_false()
	_cast()
	assert_bool(_forest().is_fishing()).is_true()


func test_tired_chick_fishes_even_at_night_and_sleeps_after_it() -> void:
	_make_rod()
	_cast()
	_game.clock.time = DayClock.NIGHT
	_game.chick.energy.value = 0.1
	GameFixture.run(_game, 3.0)
	assert_bool(_forest().is_fishing()).is_true()
	assert_bool(_game.is_sleeping()).is_false()
	GameFixture.run(_game, 0.2, Vector2.UP)
	assert_bool(_forest().is_fishing()).is_false()
	_game.chick.position = BY_POND
	GameFixture.fall_asleep(_game)
	assert_bool(_game.is_sleeping()).is_true()
	GameFixture.run(_game, 4.0)
	assert_str(String(_game.context())).is_equal("rod")


## Druhé kuřátko při chytání stojí stranou: nezakryje splávek, prut ani hráčovo kuřátko.
func test_friend_does_not_hide_the_float() -> void:
	_make_rod()
	_game.chick.remember(&"trap_open")
	for place: Vector2 in [BY_POND, Vector2(-4.4, 10.35), Vector2(-0.9, 7.6), Vector2(-8.2, 7.9)]:
		for side: Vector2 in [Vector2(1.4, 0.2), Vector2(-1.4, 0.2)]:
			_game.chick.brain.stop()
			_game.chick.position = place
			_game.friend.arrive()
			_game.friend.chick.position = _game.level.nearest_shore(place + side)
			_cast(place)
			GameFixture.run(_game, 2.0)
			assert_bool(_forest().is_fishing()).is_true()
			var friend := _game.friend.chick.position
			var spot := _forest().fishing.spot
			var message := "z %s stojí na %s, splávek %s" % [place, friend, spot]
			var is_aside := (spot.x - place.x) * (friend.x - place.x) <= 0.0
			assert_bool(is_aside).override_failure_message(message).is_true()
			assert_float(friend.distance_to(place)).is_between(1.0, 3.0)


## Celá část na obě pořadí a za obě kuřátka: od srpu až po rybu, pěšky od keře k tůni.
func test_whole_part_from_the_sickle_to_the_fish_in_both_orders() -> void:
	for chick in CHICKS:
		for is_mouse_first: bool in [true, false]:
			_open(chick)
			if is_mouse_first:
				_free_mouse()
			_make_rod()
			if not is_mouse_first:
				_go_back_to_web()
				_free_mouse()
				_game.visit(&"wolf_forest")
				_game.chick.position = BY_BUSH
			assert_array(_things()).contains([&"rod"])
			assert_array(_things()).not_contains([&"sickle"])
			assert_bool(GameFixture.walk_to(_game, BY_POND)).is_true()
			_act(0.8)
			_catch_fish()
			assert_array(_things()).contains([&"rod", &"fish"])
