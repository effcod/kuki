extends PassageSuite
## Zadání 041: nejdřív tma, potom stavba mapy, a při dlouhé stavbě stopy.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]


func test_old_picture_darkens_first_and_only_then_the_map_is_built() -> void:
	_open_and_light()
	var old := _main._meadow
	_leave()
	# Se soubory v paměti by stavba mohla začít hned. Bez toho by ji zdrželo jejich čtení.
	while not Ahead.is_ready():
		OS.delay_msec(1)
	assert_object(_main._meadow).is_same(old)
	_frame(0.1)
	assert_float(_main._hud.travel_shade).is_equal_approx(0.1 / 0.15, 0.001)
	assert_object(_main._meadow).is_same(old)
	assert_bool(old.is_queued_for_deletion()).is_false()
	# V tomhle snímku se tma teprve kreslí.
	_frame(0.05)
	assert_float(_main._hud.travel_shade).is_equal(1.0)
	assert_float(_main._passage._waited).is_equal(0.0)
	assert_object(_main._meadow).is_same(old)
	assert_bool(old.is_queued_for_deletion()).is_false()
	_finish()
	assert_object(_main._meadow).is_not_same(old)
	assert_float(_main._hud.travel_shade).is_equal(1.0)


func test_dark_and_light_take_together_seven_tenths() -> void:
	_open_and_light()
	_leave()
	_frame(0.15)
	_finish()
	assert_float(_main._passage.shade).is_equal(1.0)
	_frame(0.1)
	assert_float(_main._passage.shade).is_less(1.0)
	for _i in 4:
		_frame(0.1)
	assert_float(_main._passage.shade).is_greater(0.0)
	_frame(0.051)
	assert_float(_main._passage.shade).is_equal(0.0)


## Kdo se po stavbě vrátí do hry až za chvíli nebo se mu obraz zasekne, uvidí celé rozednění.
func test_a_stuck_frame_does_not_skip_the_light() -> void:
	_open_and_light()
	_leave()
	_frame(0.15)
	_finish()
	_frame(60.0)
	assert_float(_main._passage.shade).is_greater(0.8)


## Tma, ve které se nic nestaví, je bez stop, i když předchozí stavba byla dlouhá. Rozednění má
## pokaždé celých 0,7 vteřiny.
func test_dark_without_building_has_no_steps() -> void:
	for lit: float in [0.1, 0.3, 0.6, 2.0]:
		var passage := Passage.new()
		passage.shade = 0.0
		var part: Array[Callable] = [func() -> void: pass]
		passage.begin(part)
		passage.tick(1.0)
		passage._waited = 1.0
		passage.tick(0.0)
		assert_bool(passage.is_building()).is_false()
		var left := lit
		while left > 0.0:
			passage.tick(minf(left, 0.1))
			left -= 0.1
		passage.shade = 1.0
		assert_float(passage.steps()).is_equal(0.0)
		for _i in 6:
			passage.tick(0.1)
			assert_float(passage.steps()).is_equal(0.0)
		assert_float(passage.shade).is_greater(0.0)
		passage.tick(0.101)
		assert_float(passage.shade).is_equal(0.0)


## Nic nečeká: co se stihne v jednom snímku, je v jednom snímku hotové.
func test_quick_parts_are_built_in_one_frame_and_slow_ones_each_in_its_own() -> void:
	var passage := Passage.new()
	var quick: Array[Callable] = [
		func() -> void: pass, func() -> void: pass, func() -> bool: return true
	]
	passage.begin(quick)
	passage.tick(FRAME)
	assert_bool(passage.is_building()).is_false()
	# Dokud nejsou stopy vidět, kreslí se jen občas. Potom po každém pomalém kusu.
	var work := func() -> void: OS.delay_msec(Passage.BUDGET_WITH_STEPS_USEC / 1000 + 1)
	var slow: Array[Callable] = [work, work, work]
	passage.begin(slow.duplicate())
	passage.tick(0.0)
	assert_bool(passage.is_building()).is_false()
	passage.begin(slow)
	passage._waited = 0.6
	for left: int in [2, 1, 0]:
		passage.tick(FRAME)
		assert_int(passage._parts.size()).is_equal(left)


func test_steps_are_seen_only_after_half_a_second() -> void:
	for frames: int in [5, 6]:
		_open()
		_slow(frames)
		for _i in frames:
			_frame(0.1)
			assert_bool(_main._passage.is_building()).is_true()
		# Půl vteřiny přesně ještě ne.
		assert_bool(_main._footsteps.strength > 0.0).is_equal(frames > 5)
		_main.free()


func test_quick_passage_never_shows_the_steps() -> void:
	_open_and_light()
	_leave()
	_frame(0.2)
	_slow(20)
	for _i in 20:
		_frame(FRAME)
		assert_float(_main._footsteps.strength).is_equal(0.0)
	_finish(0.0)
	assert_float(_main._passage._waited).is_equal_approx(0.4, 0.001)
	_light()
	assert_float(_main._footsteps.strength).is_equal(0.0)


## První louka po instalaci: snímky trvají přes dvě desetiny a hra z nich dostane sotva půlku.
func test_long_frames_show_the_steps_by_the_real_time() -> void:
	_open()
	_slow(5)
	for lasts: float in [0.11, 0.22, 0.1]:
		_frame(0.1, lasts)
		assert_float(_main._footsteps.strength).is_equal(0.0)
	# Hra dostala jen 0,4 vteřiny, tma je ale vidět 0,6.
	_frame(0.1, 0.17)
	assert_bool(_main._passage.is_building()).is_true()
	assert_float(_main._footsteps.strength).is_equal_approx(0.5, 0.01)


## Při focení a měření běží hra rychleji než hodiny. Rozhoduje, co by čekal hráč.
func test_game_time_alone_does_not_show_the_steps() -> void:
	_open()
	_slow(20)
	for _i in 20:
		_frame(0.1, 0.02)
		assert_float(_main._footsteps.strength).is_equal(0.0)


## Zatmívání se do čekání nepočítá, i když se v něm obraz zasekne.
func test_darkening_is_not_waiting() -> void:
	_open_and_light()
	_leave()
	_slow(3)
	_frame(0.05, 0.4)
	_frame(0.1, 0.4)
	assert_float(_main._passage.shade).is_equal(1.0)
	_frame(0.1)
	assert_float(_main._passage._waited).is_equal_approx(0.1, 0.001)
	assert_float(_main._footsteps.strength).is_equal(0.0)


func test_steps_go_away_with_the_dark_at_once() -> void:
	_open()
	_slow(6)
	for _i in 6:
		_frame(0.1)
	assert_float(_main._footsteps.strength).is_greater(0.0)
	_finish(0.0)
	# Na dokreslení stop se nečeká, rozední se hned.
	_frame(FRAME)
	assert_float(_main._passage.shade).is_less(1.0)
	# V prvním snímku, kde je vidět nový svět, už nejsou. Ležely by přes kuřátko.
	assert_float(_main._footsteps.strength).is_equal(0.0)
	_light()
	assert_float(_main._footsteps.strength).is_equal(0.0)


func test_steps_go_where_the_chick_goes() -> void:
	for side: float in [-1.0, 1.0]:
		_open_and_light()
		_main.game.chick.facing = Vector2(side, 0)
		_main.game.travelled.emit()
		_frame(0.2)
		assert_bool(_main._footsteps.goes_left).is_equal(side < 0.0)
		_main.free()


## Každý kus stavby je tady pomalejší než snímek. Kolik jich je, test neví: stavba je smí přidávat.
func test_steps_move_between_all_parts_of_a_slow_build() -> void:
	for map: StringName in MAPS:
		_open_and_light()
		var game := _main.game
		if map == &"bear_forest":
			BearLevel.prepare(game.chick)
		game.visit(map)
		game.travelled.emit()
		_frame(0.2)
		_main._passage._waited = 1.0
		var steps := _main._footsteps
		var parts: Array[int] = []
		var slowed := Callable()
		var built := 0
		while _main._passage.is_building():
			var part: Callable = _main._passage._parts[0]
			if part != slowed:
				built += 1
				slowed = func() -> Variant:
					parts.append(1)
					var result: Variant = part.call()
					OS.delay_msec(Passage.BUDGET_WITH_STEPS_USEC / 1000 + 1)
					return result
				_main._passage._parts[0] = slowed
			var before := steps._time
			_frame(0.1)
			steps._process(0.1)
			assert_int(parts.size()).is_equal(1)
			assert_bool(steps.visible).is_true()
			assert_float(steps._time).is_greater(before)
			parts.clear()
		# Louka nesmí být jeden dlouhý kus, při něm by se stopy zastavily.
		var meadow: Meadow = auto_free(Meadow.new())
		assert_int(built).is_greater(meadow.build_steps(game.map).size())
		_main.free()


## Po zaseknutém snímku jdou stopy dál, neskočí o několik najednou.
func test_a_stuck_frame_moves_the_steps_by_one() -> void:
	var steps: Footsteps = auto_free(Footsteps.new())
	steps.strength = 1.0
	steps._process(3.0)
	assert_float(steps._time).is_equal(Footsteps.STEP_SECONDS)


func test_first_map_is_built_in_the_dark() -> void:
	_open(SaveFile.NOWHERE, true)
	assert_object(_main._meadow).is_null()
	assert_float(_main._hud.travel_shade).is_equal(1.0)
	assert_bool(_main._controls.visible).is_false()
	_finish()
	assert_object(_main._meadow).is_not_null()
	assert_object(_main._hatching).is_not_null()
	assert_bool(_main._controls.visible).is_true()
	# Rozednění má celých 0,7 vteřiny.
	for _i in 6:
		_frame(0.1)
	assert_float(_main._passage.shade).is_greater(0.0)
	_frame(0.101)
	assert_float(_main._passage.shade).is_equal(0.0)


func test_saved_game_is_built_in_the_dark() -> void:
	var game := GameFixture.new_game()
	GameFixture.go_to_second_map(game)
	Main.chosen = &"rainbow"
	_open(GameFixture.save_path())
	assert_object(_main._meadow).is_null()
	assert_float(_main._hud.travel_shade).is_equal(1.0)
	_finish()
	assert_bool(_main._story is WebStory).is_true()
	_light()


## Po porážce už tma je, podruhé se nezatmívá.
func test_defeat_builds_the_map_in_the_dark_that_is_already_there() -> void:
	_open_and_light()
	var old := _main._meadow
	_main.game._defeat._left = 0.08
	_frame(0.05)
	assert_float(_main._hud.travel_shade).is_equal(1.0)
	_frame(0.05)
	assert_bool(_main._passage.is_building()).is_true()
	assert_float(_main._passage.shade).is_equal(1.0)
	assert_object(_main._meadow).is_same(old)
	_finish()
	assert_object(_main._meadow).is_not_same(old)
	for _i in 6:
		_frame(0.1)
	assert_float(_main._passage.shade).is_greater(0.0)


func test_finale_goes_home_through_the_dark() -> void:
	_open_and_light()
	var game := _main.game
	BearLevel.prepare(game.chick)
	game.visit(&"bear_forest")
	game.travelled.emit()
	_finish()
	_light()
	Finale.prepare(game.chick)
	for _i in 2000:
		_frame(0.05)
		if _main._passage.is_building():
			break
	assert_bool(_main._passage.is_building()).is_true()
	assert_object(game.level).is_same(game.meadow)
	assert_float(_main._passage.shade).is_greater(0.9)
	_slow(8)
	_finish(0.1)
	assert_float(_main._footsteps.strength).is_greater(0.0)
	_frame(FRAME)
	assert_object(_main._finale).is_not_null()
	# Po závěru je taky tma, ale nic se v ní nestaví.
	_light()
	_main._controls.skip_pressed.emit()
	_frame(FRAME)
	assert_object(_main._finale).is_null()
	assert_float(_main._hud.travel_shade).is_equal(1.0)
	while _main._passage.shade > 0.0:
		assert_float(_main._footsteps.strength).is_equal(0.0)
		_frame(FRAME)


## Mapa postavená po kusech je stejná jako ta naráz, nic na ní nezůstane schované.
func test_map_built_in_parts_is_the_same() -> void:
	for map: StringName in MAPS:
		var looks: Array[Array] = []
		# Poprvé se odkrývá po dávkách, podruhé celá, a potom naráz.
		for way in 3:
			Passage.is_instant = way == 2
			_open()
			var game := _main.game
			if map == &"bear_forest":
				BearLevel.prepare(game.chick)
			game.visit(map)
			game.travelled.emit()
			_finish()
			_frame(0.0)
			assert_bool(_main._chick.visible).is_true()
			looks.append(_look(_main._meadow) + _look(_main._story))
			_main.free()
			Main._paused.clear()
		assert_array(looks[0]).is_equal(looks[2])
		assert_array(looks[1]).is_equal(looks[2])


func _look(root: Node3D) -> Array:
	var look := [root.visible]
	for thing in root.get_children():
		var solid := thing as Node3D
		if solid:
			look.append(
				[solid.get_class(), solid.visible, solid.position.snapped(Vector3.ONE * 0.01)]
			)
	return look
