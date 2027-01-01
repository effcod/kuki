extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/030-difficulty.md, každý za obě kuřátka. Medvěda zkouší
## spec_020_test.gd a bear_chase_test.gd, pavouka spec_030_spider_test.gd.

const TICK := GameFixture.TICK
const JULI := &"red"
const MAJA := &"rainbow"
const CHICKS: Array[StringName] = [JULI, MAJA]
const SHORE := Vector2(9.6, 0.0)
const WOLF := Vector2(3.2, -1.5)
## Za slokou její první leknín a místo, ze kterého se na něj jde.
const FIRST_PADS: Array[int] = [6, 14, 10]
const BEFORE: Array[int] = [-1, 8, 4]

var _game: Game
var _seen: Array[StringName] = []


func after() -> void:
	GameFixture.forget_save()


func _open(id: StringName, map: StringName = &"meadow") -> void:
	GameFixture.forget_save()
	var data: ChickData = load("res://content/chicks/%s/chick.tres" % id)
	_game = GameFixture.open(data)
	_game.clock.day_seconds = 100000.0
	if map != &"meadow":
		_game.visit(map)
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))


func _song() -> FrogSong:
	return _game.level.song


func _place(pad: int) -> Vector2:
	return Vector2(_game.map.pads[pad].x, _game.map.pads[pad].y)


func _forest() -> ForestLevel:
	return _game.level as ForestLevel


func _stand_by_wolf(distance: float, way: Vector2 = Vector2.LEFT) -> void:
	_forest().wolf.settle()
	_forest().wolf._until_growl = 0.0
	_game.chick.brain.stop()
	_game.chick.leap.land()
	_game._walk.hop = Vector2.INF
	_game.chick.position = WOLF + way * distance
	_seen.clear()


func test_hearts_have_the_color_of_the_chick() -> void:
	var scene: PackedScene = load("res://world/main.tscn")
	var icons: Dictionary[StringName, String] = {JULI: "heart", MAJA: "heart_rainbow"}
	for id in CHICKS:
		Main.chosen = id
		Main.difficulty = GameFixture.difficulty_of(id)
		var main: Main = auto_free(scene.instantiate())
		main.save_path = SaveFile.NOWHERE
		main.opens_with_hatching = false
		add_child(main)
		main.set_process(false)
		main._show_ui()
		assert_str(String(main._hud.heart)).is_equal(icons[id])
		assert_bool(ResourceLoader.exists(Icons.FOLDER % icons[id])).is_true()
	Main.chosen = JULI
	GameFixture.keep_assets()


func test_only_maja_walks_on_the_first_leaf_of_a_verse() -> void:
	for id in CHICKS:
		for verse in 3:
			_open(id, &"web_meadow")
			_song().verses = verse
			_game.chick.position = SHORE if verse == 0 else _place(BEFORE[verse])
			var target := _place(FIRST_PADS[verse])
			for _i in 45:
				_game.tick(TICK, _game.chick.position.direction_to(target))
			var next := _game.map.songs[verse][1 if id == MAJA else 0]
			assert_int(_song().next_pad()).override_failure_message("%s %d" % [id, verse]).is_equal(
				next
			)
			# Kdo na něj nesmí dojít, zůstane před ním na suchu a může skočit.
			assert_bool(_game.is_in_water()).is_false()
			assert_array(_seen).not_contains([&"splashed", &"pad_sank"])


func test_juli_can_jump_through_the_whole_song() -> void:
	_open(JULI, &"web_meadow")
	_game.chick.position = SHORE
	for verse in _game.map.songs:
		for pad in verse:
			while _game.chick.brain.is_holding():
				_game.tick(TICK)
			_game.chick.look_at(_place(pad))
			_game.jump()
			_game.tick(TICK)
			while _game.chick.leap.is_airborne():
				_game.tick(TICK)
	assert_bool(_song().is_over()).is_true()
	assert_array(_seen).not_contains([&"splashed", &"pad_sank"])


func test_frog_shows_the_leaf_to_maja_sooner_than_to_juli() -> void:
	var patience: Dictionary[StringName, int] = {JULI: 4, MAJA: 2}
	for id in CHICKS:
		for verse in 3:
			_open(id, &"web_meadow")
			_song().verses = verse
			var first := FIRST_PADS[verse]
			assert_int(_song().hint()).is_equal(first if id == MAJA and verse == 0 else -1)
			_song()._steps = 1
			for mistake in patience[id]:
				assert_int(_song().hint()).is_equal(-1)
				_song().land(_place(17))
				_song()._steps = 1
			assert_int(_song().hint()).is_equal(_game.map.songs[verse][1])


func test_hunger_reminds_maja_at_fifty_and_juli_only_at_thirty_percent() -> void:
	for id in CHICKS:
		_open(id)
		for energy: float in [0.51, 0.49, 0.31]:
			_game.chick.energy.value = energy
			_game.tick(TICK)
			var is_called := id == MAJA and energy < 0.5
			assert_bool(_game.chick.hunger.is_calling()).is_equal(is_called)
		GameFixture.run(_game, 6.0)
		assert_bool(_game.chick.hunger.is_calling()).is_false()
		# Pod 30 % obě blikají, pod 10 % obě pískají.
		_game.chick.energy.value = 0.29
		var icons: Array[StringName] = []
		for _i in 60:
			_game.tick(TICK)
			if not icons.has(_game.chick.hunger.icon()):
				icons.append(_game.chick.hunger.icon())
		assert_array(icons).contains_exactly_in_any_order([&"worm", &""])
		assert_array(_seen).not_contains([&"hungry"])
		_game.chick.energy.value = 0.09
		_game.tick(TICK)
		assert_array(_seen).contains([&"hungry"])


func test_wolf_shows_the_mouse_only_to_maja() -> void:
	for id in CHICKS:
		_open(id, &"wolf_forest")
		_game.chick.remember(&"wolf_fed")
		_stand_by_wolf(6.0)
		var icons: Array[StringName] = []
		for _i in 180:
			_game.tick(TICK)
			var icon := _forest().wolf.character.icon()
			if not icons.has(icon):
				icons.append(icon)
		var wanted: Array[StringName] = [&"key"]
		if id == MAJA:
			wanted.append(&"mouse")
		assert_array(icons).contains_exactly(wanted)


func test_wolf_growls_and_bites_juli_from_farther() -> void:
	# Kde vrčí, kde kouše a kam při kousnutí dosáhne.
	var reaches: Dictionary[StringName, Array] = {JULI: [4.76, 2.52, 3.5], MAJA: [3.4, 1.8, 2.5]}
	for id in CHICKS:
		_open(id, &"wolf_forest")
		var growls: float = reaches[id][0]
		var bites: float = reaches[id][1]
		var snaps: float = reaches[id][2]
		for nudge: float in [0.02, -0.02]:
			var is_in := nudge < 0.0
			_stand_by_wolf(growls + nudge)
			_game.tick(TICK)
			assert_bool(_seen.has(&"wolf_growled")).is_equal(is_in)
			_stand_by_wolf(bites + nudge)
			GameFixture.run(_game, 0.6)
			assert_bool(_seen.has(&"bitten")).is_equal(is_in)
			# Vlk se už napřáhl a kuřátko mezitím uletělo.
			_stand_by_wolf(bites - 0.02)
			_game.tick(TICK)
			_game.chick.position = WOLF + Vector2.LEFT * (snaps + nudge)
			GameFixture.run(_game, 0.4)
			assert_bool(_seen.has(&"bitten")).is_equal(is_in)
			_game.chick.hearts.refill()


## Kdo jde rovnou k vlkovi, uslyší nejdřív vrčení. Platí to i pro toho, kdo k němu letí.
func test_growl_always_comes_before_the_bite() -> void:
	for id in CHICKS:
		for flies: bool in [false, true]:
			_open(id, &"wolf_forest")
			_stand_by_wolf(9.0)
			var growled_at := INF
			var bitten_at := INF
			for i in 240:
				_game.tick(TICK, Vector2.RIGHT)
				if flies and _game.chick.position.distance_to(WOLF) < 6.5 and i > 30:
					_game.jump()
				if growled_at == INF and _seen.has(&"wolf_growled"):
					growled_at = i * TICK
				if _seen.has(&"bitten"):
					bitten_at = i * TICK
					break
			assert_float(bitten_at).is_less(INF)
			assert_float(bitten_at - growled_at).is_greater(0.4 if flies else 0.9)


## Kdo usne na dosah hladového vlka, toho ráno hned nekousne. Dá mu tři vteřiny jako pavouk.
func test_chick_that_slept_by_the_wolf_has_time_to_leave_in_the_morning() -> void:
	for id in CHICKS:
		_open(id, &"wolf_forest")
		_stand_by_wolf(1.6)
		_game.clock.time = DayClock.NIGHT
		_game.tick(TICK)
		assert_bool(_game.is_sleeping()).is_true()
		while _game.is_sleeping():
			_game.tick(TICK)
		_game.chick.position = WOLF + Vector2.LEFT * 1.6
		GameFixture.run(_game, 2.8)
		assert_array(_seen).contains([&"wolf_growled"]).not_contains([&"bitten"])
		GameFixture.run(_game, 1.0)
		assert_array(_seen).contains([&"bitten"])


## Vlk na Juli zavrčí i na cestu, ale nikde na ní na ni nedosáhne (H114).
func test_the_path_around_the_wolf_is_safe_for_both() -> void:
	for id in CHICKS:
		for side: float in [-0.55, 0.0, 0.55]:
			_open(id, &"wolf_forest")
			var path := _game.map.path.duplicate()
			_game.chick.position = Vector2(-17.4, 0.3)
			_walk_along(path, side)
			path.reverse()
			_walk_along(path, side)
			assert_array(_seen).not_contains([&"bitten"])
			assert_int(_game.chick.hearts.value).is_equal(3)


func _walk_along(path: PackedVector2Array, side: float) -> void:
	for i in range(1, path.size() - 1):
		var aside := path[i - 1].direction_to(path[i + 1]).orthogonal() * side
		for _step in 400:
			var gap := path[i] + aside - _game.chick.position
			if gap.length() < 0.1:
				break
			_game.tick(TICK, gap.normalized())
			assert_float(_game.chick.position.distance_to(WOLF)).is_greater(3.4)
		assert_float(_game.chick.position.distance_to(path[i] + aside)).is_less(0.1)


## Kousnutá Juli odletí tak daleko, že na ni vlk už nedosáhne, ať přišla odkudkoli.
func test_bitten_juli_lands_out_of_reach() -> void:
	var checked := 0
	for i in 24:
		_open(JULI, &"wolf_forest")
		_stand_by_wolf(2.5, Vector2.from_angle(TAU * i / 24.0))
		var walkable := Walkable.new(_game.map)
		if not walkable.is_free(_game.chick.position, 0.4, _forest().obstacles()):
			continue
		checked += 1
		GameFixture.run(_game, 8.0)
		var place := _game.chick.position
		var message := "Směr %d, dopadla na %s" % [i, place]
		assert_int(_game.chick.hearts.value).override_failure_message(message).is_equal(2)
		assert_float(place.distance_to(WOLF)).override_failure_message(message).is_greater(3.9)
		assert_bool(walkable.is_free(place, 0.4, _forest().obstacles())).is_true()
	assert_int(checked).is_greater(18)


func test_juli_has_less_time_to_tap_when_the_fish_bites() -> void:
	var seconds: Dictionary[StringName, Array] = {
		JULI: [0.7, 0.7, 1.0, 1.0, 1.4, 1.4], MAJA: [0.9, 0.9, 1.3, 1.3, 1.8, 1.8]
	}
	for id in CHICKS:
		_open(id, &"wolf_forest")
		var fishing := _forest().fishing
		fishing.cast(Vector2.ZERO)
		for wanted: float in seconds[id]:
			while not fishing.is_biting():
				fishing.tick(0.01)
			var passed := 0.0
			while fishing.is_biting():
				fishing.tick(0.01)
				passed += 0.01
			assert_float(passed).is_equal_approx(wanted, 0.02)


func test_walking_tires_juli_a_fifth_more() -> void:
	var spent: Dictionary[StringName, float] = {JULI: 0.028, MAJA: 0.0233}
	for id in CHICKS:
		_open(id)
		_game.chick.position = Vector2(-4, 1.2)
		for i in 150:
			_game.tick(TICK, Vector2.RIGHT if i % 30 < 15 else Vector2.LEFT)
		assert_float(1.0 - _game.chick.energy.value).is_equal_approx(spent[id], 0.0005)


## Pohladí a počká, až se kuřátko doraduje. Vrátí, kolik energie tím přibylo.
func _pet() -> float:
	var before := _game.chick.energy.value
	_seen.clear()
	_game.pet()
	assert_array(_seen).contains([&"petted"])
	assert_str(String(_game.chick.action())).is_equal("enjoy")
	var added := _game.chick.energy.value - before
	GameFixture.run(_game, 2.0)
	return added


func test_petting_adds_five_percent_three_times_a_day() -> void:
	for id in CHICKS:
		_open(id)
		_game.chick.energy.value = 0.4
		for added: float in [0.05, 0.05, 0.05, 0.0, 0.0]:
			assert_float(_pet()).is_equal_approx(added, 0.0001)


## Sytému kuřátku není co přidat, pohlazení mu zůstane na potom.
func test_petting_a_full_chick_does_not_count() -> void:
	_open(MAJA)
	assert_float(_pet()).is_equal(0.0)
	_game.chick.energy.value = 0.4
	for added: float in [0.05, 0.05, 0.05, 0.0]:
		assert_float(_pet()).is_equal_approx(added, 0.0001)


func test_petting_helps_again_every_morning_wherever_the_chick_slept() -> void:
	for id in CHICKS:
		for sleeps_at_home: bool in [true, false]:
			_open(id)
			_game.chick.energy.value = 0.2
			for _i in 4:
				_pet()
			_game.chick.position = GameFixture.nest(_game) if sleeps_at_home else _game.map.door
			_game.clock.time = DayClock.NIGHT
			GameFixture.run(_game, Game.SLEEP_SECONDS + 0.5)
			assert_int(_game.clock.day).is_equal(2)
			_game.chick.energy.value = 0.2
			for added: float in [0.05, 0.05, 0.05, 0.0]:
				assert_float(_pet()).is_equal_approx(added, 0.0001)


func test_petting_during_the_hatching_does_not_count() -> void:
	_open(MAJA)
	_game.hatch()
	while _game.hatching:
		_game.pet()
		_game.tick(TICK)
	_game.chick.energy.value = 0.4
	for added: float in [0.05, 0.05, 0.05, 0.0]:
		assert_float(_pet()).is_equal_approx(added, 0.0001)


## Přidání je vidět: ikona energie povyroste. Když pohlazení nic nepřidá, nehne se.
func test_added_energy_is_seen_on_the_bar() -> void:
	var hud: Hud = auto_free(Hud.new())
	hud._process(TICK)
	hud.energy = 0.4
	hud._process(TICK)
	assert_float(hud.joy()).is_equal(0.0)
	hud.energy = 0.45
	hud._process(TICK)
	hud._process(0.35)
	assert_float(hud.joy()).is_greater(0.9)
	hud._process(1.0)
	assert_float(hud.joy()).is_equal(0.0)
