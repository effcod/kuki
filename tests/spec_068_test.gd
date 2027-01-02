extends MainButtonSuite
## Řádky tabulky ze zadání docs/specs/068-dig-in-grass.md, pravidla a tlačítko.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
const PATH := Vector2(-4, -0.4)
## Jak daleko od jídla smí kuřátko na kterékoli mapě nejvýš být.
const FARTHEST := 7.0


func _set_luck(chance: float) -> void:
	_game.level.dug.luck = func() -> float: return chance


func _in_grass(map: StringName = &"meadow") -> void:
	_open(map)
	_put(FoodFixture.grass(_game))
	_step(0.5)


func _small() -> StringName:
	return _controls()._small if _controls()._small_size > 0.0 else &""


## Zmáčkne malé tlačítko a počká, až kuřátko dohrabe.
func _dig() -> void:
	_seen.clear()
	_tap(_controls().small_center())
	_step(Game.DIG_SECONDS + 1.5)


func test_small_button_digs_and_the_big_one_still_jumps() -> void:
	for map in MAPS:
		for way: String in ["malé tlačítko", "E"]:
			_in_grass(map)
			assert_str(String(_small())).override_failure_message(map).is_equal("dig")
			assert_str(String(_controls()._shown_main)).is_equal("jump")
			# I v běhu: zastaví se a hrabe.
			_key(KEY_RIGHT, true)
			_step(0.3)
			_press_main_by(way)
			_step()
			var at := _chick().position
			_step(0.5)
			_key(KEY_RIGHT, false)
			assert_str(String(_doing())).override_failure_message(map + way).is_equal("dig")
			assert_vector(_chick().position).is_equal(at)
			_step(1.0)
			assert_array(_seen).override_failure_message(map + way).contains([&"grass_dug"])
	_in_grass()
	_press(KEY_SPACE)
	assert_bool(_chick().leap.is_airborne()).is_true()
	_step()
	assert_str(String(_game.nearby)).is_empty()


func test_worm_is_never_first_and_then_it_is_luck() -> void:
	_in_grass()
	_chick().energy.value = 0.2
	_set_luck(0.0)
	_dig()
	assert_array(_seen).contains([&"grass_dug"]).not_contains([&"worm_found"])
	# Bez pojistky: kdo nemá štěstí, hrabe pořád.
	_set_luck(Tuning.DUG_WORM_CHANCE)
	for _i in 8:
		_dig()
		assert_array(_seen).contains([&"grass_dug"]).not_contains([&"worm_found"])
	_set_luck(Tuning.DUG_WORM_CHANCE - 0.01)
	_dig()
	assert_array(_seen).contains([&"worm_found"])
	var expected := 0.2 + Tuning.WORM_ENERGY - 10.0 * Tuning.DIG_ENERGY
	assert_float(_chick().energy.value).is_equal_approx(expected, 0.01)
	assert_bool(_game.has_eaten).is_true()
	# Odsud je žížalka venku. Než místo zaroste, hrabat se tu nedá.
	assert_str(String(_small())).is_empty()
	_step(Tuning.DUG_OVERGROWS_AFTER_WORM + DugSpot.OVERGROWS_IN + 1.0)
	assert_str(String(_small())).is_equal("dig")


func test_rainbow_worm_can_be_in_the_grass() -> void:
	FoodSpot.rainbow_dice = func() -> float: return 0.0
	_in_grass()
	_set_luck(0.0)
	_dig()
	_dig()
	FoodSpot.rainbow_dice = func() -> float: return 1.0
	assert_array(_seen).contains([&"rainbow_worm_found"])
	assert_bool(_chick().energy.is_rainbow).is_true()


func test_digging_is_not_offered_elsewhere() -> void:
	_open(&"meadow")
	var thing := _game.map.obstacles[0]
	for at: Vector2 in [
		PATH,
		_game.map.nest(),
		_game.map.bowl + Vector2(0, 0.9),
		_game.map.food_logs[0] + Vector2(0, 0.95),
		_game.map.gates[0].place + Vector2(-1.0, 0),
		thing.position + Vector2(0, thing.radius + 0.4),
	]:
		_put(at)
		_step()
		assert_bool(_controls().offers_dig).override_failure_message(str(at)).is_false()
	_open(&"web_meadow")
	for pad in _game.map.pads:
		_put(Vector2(pad.x, pad.y))
		_step()
		assert_bool(_controls().offers_dig).override_failure_message(str(pad)).is_false()
	# Na břehu s leknínem na dosah se hrabe, jen když se na něj kuřátko nedívá.
	var shore := Vector2(_game.map.pads[12].x, _game.map.pads[12].y)
	while _game.level.dug.room(_game.level, shore) < 0.2:
		shore.x -= 0.1
	for faces: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
		_put(shore)
		_chick().facing = faces
		_step()
		assert_bool(_controls().offers_dig).is_equal(faces == Vector2.LEFT)
	_in_grass(&"bear_forest")
	var bear := (_game.level as BearLevel).bear
	bear._wake(bear._news)
	_step()
	assert_bool(_game.level.is_hunted).is_true()
	assert_str(String(_game.nearby)).is_empty()


## Medvěd se jen vrtí, kouká nebo hledá: hladové kuřátko se nají a hrabáním ho nevzbudí.
func test_restless_bear_does_not_stop_the_digging() -> void:
	for phase: StringName in [&"stirring", &"watching", &"searching"]:
		_in_grass(&"bear_forest")
		var bear := (_game.level as BearLevel).bear
		bear.character.position = _chick().position + Vector2(4, 0)
		bear._enter(phase)
		bear._until_change = 60.0
		bear.data = bear.data.duplicate() as BearData
		bear.data.searches_for = 60.0
		_step()
		assert_bool(_game.level.is_alarmed).is_true()
		for _i in 2:
			_set_luck(0.0)
			_dig()
		assert_array(_seen).override_failure_message(phase).contains([&"worm_found"])
		assert_str(String(bear.phase)).is_equal(String(phase))


## Krok tam a zpátky na kraji cesty tlačítkem nebliká.
func test_button_does_not_flicker_at_the_edge_of_the_grass() -> void:
	_open(&"meadow")
	var edge := 0.0
	while _game.level.dug.room(_game.level, PATH + Vector2(0, edge)) < 0.0:
		edge += 0.01
	var offered: Array[bool] = []
	for away: float in [0.05, 0.1, 0.2, 0.05, 0.1, 0.02, -0.05, 0.1]:
		_put(PATH + Vector2(0, edge + away))
		_game.tick(0.0001)
		offered.append(_game.nearby == ChickActions.GRASS)
	assert_array(offered).is_equal([false, false, true, true, true, true, false, false])


## Ťuknutím na vodu kuřátko přijde z trávy až na břeh a může chytat. Kdo už rybu nese, hrabe dál.
func test_tap_on_the_water_leads_to_the_fish_and_else_to_digging() -> void:
	# Mapa, co je na ní navíc, a co má břeh nabídnout.
	for shore: String in [
		"meadow,,dunk",
		"wolf_forest,,dunk",
		"wolf_forest,fish,dig_grass",
	]:
		var parts := shore.split(",")
		_open(StringName(parts[0]))
		_game.meadow.water.cups = WaterQuest.NEEDED
		if not parts[1].is_empty():
			_chick().things.append(StringName(parts[1]))
		var is_water := func(goal: TapGoal) -> bool: return goal.what == &"water"
		var water: TapGoal = _game.tap_things.filter(is_water)[0]
		var away := Vector2(-5, 0) if parts[0] == "meadow" else Vector2(0, -5)
		_put(_game.level.nearest_shore(water.place + away))
		_step(0.5)
		assert_str(String(_game.nearby)).is_equal("dig_grass")
		water.settle()
		assert_bool(_game.go(water)).is_true()
		_step(4.0)
		(
			assert_str(String(_game.nearby))
			. override_failure_message(shore + " " + _game.nearby)
			. is_equal(parts[2])
		)


## Ani kdo se pořád vrací k nejstaršímu místu, nemá rozhrabanou celou louku.
func test_only_a_few_places_stay_dug() -> void:
	var dug := DugGround.new(RandomNumberGenerator.new())
	dug.luck = func() -> float: return 1.0
	for i in 30:
		dug.dig(Vector2(i * 2.0, 0))
		dug.dig(dug.spots[0].position)
		var open := dug.spots.filter(func(spot: DugSpot) -> bool: return not spot.is_overgrowing())
		assert_int(open.size()).is_less_equal(Tuning.DUG_SPOTS_MAX + 1)
		dug.tick(1.0)


## Kdo mířil na hrabání, nesmí skočit, a kdo na skok, nesmí hrabat.
func test_swapped_button_never_does_the_other_thing() -> void:
	for is_grass_first: bool in [true, false]:
		_open(&"meadow")
		var grass := FoodFixture.grass(_game)
		var by_log := _game.map.food_logs[0] + Vector2(0, 0.95)
		var old := &"dig" if is_grass_first else &"jump"
		_put(grass if is_grass_first else by_log)
		_step(0.5)
		assert_str(String(_small())).is_equal(String(old))
		_put(by_log if is_grass_first else grass)
		var seconds := 0.0
		var silent := 0.0
		while true:
			_step()
			seconds += TICK
			var shown := _small()
			_chick().brain.stop()
			_chick().leap.land()
			_game._actions.forget_press()
			_game._actions._doing = &""
			_tap(_controls().small_center())
			var did := &"jump" if _chick().leap.is_airborne() else _doing()
			_chick().leap.land()
			_chick().brain.stop()
			assert_bool(_controls()._stick_finger == Controls.NO_FINGER).is_true()
			if shown.is_empty():
				silent += TICK
			if did != old and not did.is_empty():
				break
			assert_float(seconds).is_less(1.0)
		# Mezi starým a novým je chvíle, kdy tlačítko nedělá nic.
		assert_float(silent).is_greater(0.3)


func test_tap_on_the_soil_digs_once_and_on_the_grass_only_walks() -> void:
	_open(&"meadow")
	_set_luck(1.0)
	var at := FoodFixture.worm(_game)
	_set_luck(1.0)
	_put(at + Vector2(3, 0))
	var is_soil := func(goal: TapGoal) -> bool: return goal.what == TapThings.DUG
	var soil: TapGoal = _game.tap_things.filter(is_soil)[0]
	soil.settle()
	assert_bool(_game.go(soil)).is_true()
	_step(6.0)
	assert_int(_seen.count(&"grass_dug")).is_equal(1)
	assert_int(_game.level.dug.spots[0].digs).is_equal(2)
	_game.go(TapGoal.new(at + Vector2(3, 0.5)))
	_step(6.0)
	assert_int(_seen.count(&"grass_dug")).is_equal(1)
	assert_int(_game.level.dug.spots.size()).is_equal(1)


## Hladové kuřátko si o žížalku říká a tlačítko, kterým ji najde, pulzuje.
func test_button_beats_for_the_hungry_chick() -> void:
	_in_grass()
	assert_bool(_controls().hints_dig).is_false()
	_chick().energy.value = 0.2
	var has_beaten := false
	for _i in roundi(12.0 / TICK):
		_step()
		has_beaten = has_beaten or _controls().hints_dig
	assert_bool(has_beaten).is_true()


## Hladové kuřátko nikde neuvázne: odkudkoli, kam se dostane, vede rada k jídlu, které je blízko
## a dojde se k němu. V cíli pak hrabání opravdu jde, místo nenabízí nic jiného. Se srpem a prutem
## je nabídek nejvíc.
func test_there_is_food_near_every_place_on_every_map() -> void:
	for map in MAPS:
		var game := GameFixture.new_game()
		game.visit(map)
		game.chick.things.append_array([&"sickle", &"rod"] as Array[StringName])
		var cells := GameFixture.reachable(game, game.map.door, game.level.obstacles())
		var tried := 0
		for cell: Vector2i in cells:
			if cell.x % 3 != 0 or cell.y % 3 != 0:
				continue
			tried += 1
			game.chick.position = Vector2(cell) * GameFixture.CELL
			var message := "%s %s" % [map, game.chick.position]
			var step := NextStep.food(game.level, game.chick)
			assert_object(step).override_failure_message(message).is_not_null()
			var gap := step.place.distance_to(game.chick.position)
			assert_float(gap).override_failure_message(message).is_less(FARTHEST)
			if step.action == ChickActions.GRASS:
				var is_there := _is_near(cells, step.place)
				assert_bool(is_there).override_failure_message(message).is_true()
				game.chick.look_at(step.place)
				game.chick.position = step.place
				if game.level is BearLevel:
					# Pod úlem se jen skáče, všimne si toho až další krok hry.
					(game.level as BearLevel)._give_hints()
				var offered := String(game.nearby)
				message += " -> %s" % step.place
				assert_str(offered).override_failure_message(message + offered).is_equal(
					"dig_grass"
				)
		assert_int(tried).is_greater(300)


func _is_near(cells: Dictionary, at: Vector2) -> bool:
	var middle := Vector2i((at / GameFixture.CELL).round())
	for i in 9:
		if cells.has(middle + Vector2i(i % 3 - 1, floori(i / 3.0) - 1)):
			return true
	return false
