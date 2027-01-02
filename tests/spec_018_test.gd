extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/018-leaves-in-the-log.md.

const LEAVES := Vector2(-2.1, 8.3)
const BY_LEAVES := Vector2(-2.1, 9.4)
const BY_NEST := Vector2(-11.8, 10.2)

var _game: Game
var _level: WebLevel
var _seen: Array[StringName] = []


func before_test() -> void:
	_open(GameFixture.new_game())
	GameFixture.go_to_second_map(_game)
	_level = _game.level as WebLevel
	_game.clock.day_seconds = 100000.0


func after() -> void:
	GameFixture.forget_save()


func _open(game: Game) -> void:
	_game = game
	_level = _game.level as WebLevel
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _free_mouse() -> void:
	_level.web_cuts = WebLevel.WEB_CUTS
	_level.mouse.wish = &""
	_game.chick.remember(&"mouse_free")


func _put(at: Vector2, look: Vector2 = Vector2.UP) -> void:
	_game.chick.brain.stop()
	_game.chick.position = at
	_game.chick.facing = look


## Zahrabe tlačítkem a počká, až kuřátko dokončí i radost nebo zklamání.
func _dig() -> void:
	_game.act()
	GameFixture.run(_game, 1.0)
	_game.chick.brain.stop()


func _clear_leaves() -> void:
	_free_mouse()
	_put(BY_LEAVES)
	for _i in 3:
		_dig()


func test_log_is_blocked_and_there_is_no_food_at_first() -> void:
	assert_bool(_level.is_soil_covered).is_true()
	assert_float(_level.leaves.left()).is_equal(1.0)
	assert_bool(Walkable.new(_game.map).is_free(LEAVES, 0.4, _level.obstacles())).is_false()
	_put(BY_LEAVES)
	assert_str(String(_game.context())).is_empty()
	for _i in 4:
		_dig()
	assert_array(_seen).not_contains([&"leaves_raked", &"worm_found", &"grass_dug"])
	assert_float(_level.leaves.left()).is_equal(1.0)
	assert_bool(_game.has_eaten).is_false()


func test_leaves_rustle_only_when_the_mouse_is_free() -> void:
	_put(Vector2(0, 5))
	GameFixture.run(_game, 12.0)
	assert_array(_seen).not_contains([&"leaves_rustled"])
	_free_mouse()
	GameFixture.run(_game, 12.0)
	assert_int(_seen.count(&"leaves_rustled")).is_between(2, 3)


func test_button_offers_digging_only_by_the_leaves() -> void:
	_free_mouse()
	# Ze všech stran, kam se dá stoupnout, a ať se kuřátko dívá kamkoli.
	for place: Vector2 in [BY_LEAVES, Vector2(-1.2, 9.1), Vector2(-3.2, 8.4)]:
		for look: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_put(place, look)
			assert_str(String(_game.context())).is_equal("dig")
	# Za kmenem, kde by kuřátko nebylo vidět, a dál od listí ne.
	for place: Vector2 in [Vector2(-0.6, 6.0), Vector2(1.0, 8.4), Vector2(-2.1, 10.4)]:
		_put(place)
		assert_str(String(_game.context())).is_empty()


func test_three_rakes_clear_the_leaves_and_two_do_not() -> void:
	_free_mouse()
	_put(BY_LEAVES, Vector2.DOWN)
	var left: Array[float] = [1.0]
	for _i in 2:
		_dig()
		assert_float(_level.leaves.left()).is_less(left[-1])
		left.append(_level.leaves.left())
	assert_float(_game.chick.facing.dot(Vector2.UP)).is_greater(0.99)
	assert_int(_seen.count(&"leaves_raked")).is_equal(2)
	assert_array(_seen).not_contains([&"leaves_cleared", &"nothing_found", &"worm_found"])
	assert_bool(_level.is_soil_covered).is_true()
	assert_bool(_game.chick.deeds.has(&"leaves_cleared")).is_false()
	_dig()
	assert_array(_seen).contains([&"leaves_cleared"])
	assert_float(_level.leaves.left()).is_equal(0.0)
	assert_bool(_game.chick.deeds.has(&"leaves_cleared")).is_true()


func test_soil_appears_and_the_first_worm_peeks_out() -> void:
	_clear_leaves()
	assert_bool(_level.is_soil_covered).is_false()
	assert_bool(Walkable.new(_game.map).is_free(LEAVES, 0.4, _level.obstacles())).is_true()
	assert_int(_level.worms[0]).is_between(1, 2)
	GameFixture.run(_game, 1.0)
	assert_int(_seen.count(&"worm_peeked")).is_equal(1)
	# Podruhé už nic nešustí ani nevykukuje.
	_seen.clear()
	GameFixture.run(_game, 12.0)
	assert_array(_seen).not_contains([&"worm_peeked", &"leaves_rustled"])


func test_ground_shows_the_soil_only_without_the_leaves() -> void:
	var meadow: Meadow = auto_free(Meadow.new())
	add_child(meadow)
	meadow.build(_game.map)
	meadow.refresh(0.0, 0.0, true)
	assert_int(meadow._ground.get_shader_parameter("soil_count")).is_equal(0)
	meadow.refresh(0.0, 0.0, false)
	assert_int(meadow._ground.get_shader_parameter("soil_count")).is_equal(1)
	GameFixture.keep_assets()


func test_worms_are_like_on_the_meadow() -> void:
	_clear_leaves()
	var counts: Dictionary[int, bool] = {}
	for _i in 60:
		_level.start_day()
		assert_int(_level.worms.size()).is_equal(1)
		counts[_level.worms[0]] = true
	assert_array(counts.keys()).contains_exactly_in_any_order([1, 2])
	_level.worms[0] = 2
	_seen.clear()
	assert_str(String(_game.context())).is_equal("dig")
	for eaten: int in [1, 2]:
		_game.chick.energy.value = 0.2
		_dig()
		assert_int(_seen.count(&"worm_found")).is_equal(eaten)
		# Žížalka přidá 66 % a zahrabání stojí 0,67 %.
		assert_float(_game.chick.energy.value).is_equal_approx(0.8533, 0.001)
	_dig()
	assert_int(_seen.count(&"worm_found")).is_equal(2)
	assert_array(_seen).contains([&"nothing_found"])


## Od hladového kuřátka po ráno, jen tlačítkem a chůzí.
func test_hungry_chick_eats_here_and_wakes_up_full_in_the_nest() -> void:
	_free_mouse()
	_level.nest_shown = true
	_level.key_given = true
	_game.chick.energy.value = 0.2
	_put(Vector2(-1.0, 9.8))
	assert_bool(GameFixture.walk_to(_game, Vector2(-1.4, 9.4), 0.4)).is_true()
	for _i in 4:
		assert_str(String(_game.context())).is_equal("dig")
		_dig()
	assert_int(_seen.count(&"worm_found")).is_equal(1)
	assert_bool(_game.has_eaten).is_true()
	assert_float(_game.chick.energy.value).is_greater(0.3)
	assert_bool(GameFixture.walk_to(_game, BY_NEST)).is_true()
	GameFixture.run(_game, Night.STANDS + 0.1)
	assert_str(String(_game.context())).is_equal("sleep")
	_game.act()
	GameFixture.run(_game, 3.7)
	assert_int(_game.clock.day).is_equal(2)
	assert_float(_game.chick.energy.value).is_equal_approx(1.0, 0.001)
	assert_int(_level.worms[0]).is_between(1, 2)


## Kdo se ve hnízdě vyspí hladový, plnou energii nemá.
func test_hungry_night_in_the_nest_adds_no_energy() -> void:
	_clear_leaves()
	_level.nest_shown = true
	_put(BY_NEST)
	GameFixture.run(_game, Night.AFTER_JUMP + 0.1)
	_game.chick.energy.value = 0.6
	_game.act()
	GameFixture.run(_game, 3.7)
	assert_int(_game.clock.day).is_equal(2)
	assert_float(_game.chick.energy.value).is_equal_approx(0.6, 0.001)


func test_cleared_leaves_do_not_come_back_after_loading() -> void:
	_clear_leaves()
	_level.nest_shown = true
	_put(BY_NEST)
	GameFixture.run(_game, Night.AFTER_JUMP + 0.1)
	_game.act()
	GameFixture.run(_game, 3.7)
	_open(GameFixture.load_game())
	assert_bool(_level.leaves.is_gone).is_true()
	assert_bool(_level.is_soil_covered).is_false()
	_put(BY_LEAVES)
	_dig()
	assert_array(_seen).contains([&"worm_found"])
	assert_array(_seen).not_contains([&"leaves_raked", &"worm_peeked"])


## Hra z verze 8 o listí nic neví. S volnou myškou jde hned vyhnat, s chycenou ne.
func test_older_games_have_the_log_blocked() -> void:
	for cuts: int in [3, 2]:
		var old := {"version": 8, "day": 4, "quest_solved": true, "map": "web_meadow"}
		old["things"] = ["sickle"]
		old["web_cuts"] = cuts
		old["nest_shown"] = cuts == 3
		var file := FileAccess.open(GameFixture.save_path(), FileAccess.WRITE)
		file.store_string(JSON.stringify(old))
		file.close()
		_open(GameFixture.load_game())
		assert_int(_game.clock.day).is_equal(4)
		assert_bool(_level.is_soil_covered).is_true()
		_put(BY_LEAVES)
		assert_str(String(_game.context())).is_equal("dig" if cuts == 3 else "")
		for _i in 3:
			_dig()
		assert_bool(_level.leaves.is_gone).is_equal(cuts == 3)


## Chodí a skáče kolem kmene, chvíli s listím a chvíli bez něj. Nikdo se nezasekne.
func test_random_walk_around_the_log_never_gets_stuck() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 18
	_free_mouse()
	_game.chick.remember(&"trap_open")
	_put(Vector2(-1.0, 9.6))
	_game.friend.arrive()
	for is_cleared: bool in [false, true]:
		if is_cleared:
			_put(BY_LEAVES)
			_clear_leaves()
			assert_bool(_level.leaves.is_gone).is_true()
		assert_str(_walk_around(random)).is_empty()


## Vrátí, co je špatně, prázdné znamená nic.
func _walk_around(random: RandomNumberGenerator) -> String:
	var chick := _game.chick
	var friend := _game.friend.chick
	var walkable := Walkable.new(_game.map)
	for _leg in 45:
		var way := Vector2.from_angle(random.randf() * TAU)
		if chick.position.distance_to(LEAVES) > 3.5:
			way = chick.position.direction_to(LEAVES)
		chick.energy.value = 1.0
		var far_for := 0.0
		for _i in random.randi_range(8, 40):
			if random.randf() < 0.02:
				_game.jump()
			_game.tick(GameFixture.TICK, way)
			if not walkable.is_free(chick.position, 0.38, _level.obstacles()):
				return "Kuřátko v překážce %s" % chick.position
			if not GameFixture.is_friend_well_placed(_game):
				return "Druhé kuřátko v překážce %s" % friend.position
			var is_far := friend.position.distance_to(chick.position) > 3.5
			far_for = far_for + GameFixture.TICK if is_far else 0.0
			if far_for > 2.0:
				return "Druhé kuřátko uvízlo na %s, hráč %s" % [friend.position, chick.position]
		var can_leave := false
		for i in 16:
			var step := Vector2.from_angle(TAU * i / 16.0) * 0.1
			var place := walkable.move(chick.position, step, 0.4, _level.obstacles())
			can_leave = can_leave or place != chick.position
		if not can_leave:
			return "Zaseklo se na %s" % chick.position
	return ""
