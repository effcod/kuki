extends TapThingsSuite
## Brouček (docs/specs/067-beetle.md a 072-smarter-beetles.md): běhá po cestě, utíká a kuřátko
## ho může chytit a sníst. Dva nejvzácnější druhy mu po delší honičce utečou.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]
## Kolikrát se na každé mapě honí, každý druh ťuknutím i směrem, a za jak dlouho musí
## honička skončit, i když dítě jen drží směr.
const CHASES := 8
const ENDS_WITHIN := 30.0


func before() -> void:
	Game.beetles_on_map = 1


func after() -> void:
	Game.beetles_on_map = 0
	GameFixture.forget_save()


## Mapa, na které je brouček už venku.
func _open_with_beetle(map: StringName, dice: int = 1) -> Beetle:
	_open(map)
	if map == &"bear_forest":
		BearLevel.prepare(_chick())
		_game.visit(map)
		(_game.level as BearLevel).bear._random.seed = dice
	elif map == &"meadow":
		_chick().position = _game.map.door
	_beetle().random.seed = dice
	_run(TICK)
	assert_bool(_beetle().is_out()).override_failure_message("%s: není venku" % map).is_true()
	return _beetle()


func _beetle() -> Beetle:
	return _game.beetles[0]


func _is_eaten() -> bool:
	return _seen.has(Beetle.EATEN)


func _is_over() -> bool:
	return _is_eaten() or _seen.has(Beetle.HID)


## Popis toho, co je na místě broučka špatně, prázdné znamená nic.
func _trouble() -> String:
	if not _beetle().is_out():
		return ""
	var at := _beetle().character.position
	if not Walkable.new(_game.map).is_free(at, 0.15, _game.level.obstacles()):
		return "je v překážce nebo mimo mapu na %s" % at
	# Kdo umí uskočit, smí kuřátku proběhnout i kusem louky.
	var most := 10.0 if Tuning.BEETLE_JUMPS[_beetle().kind] > 0.0 else 6.0
	return "zaběhl od cesty na %s" % at if _beetle()._from_path(at) > most else ""


## Druhy vylézají tak často, jak říkají váhy v Tuning, a žádný nechybí.
func test_kinds_take_turns_by_their_weights() -> void:
	var beetle := _open_with_beetle(&"meadow")
	var seen: Dictionary[StringName, int] = {}
	for _i in 1000:
		beetle.enter(_game.level)
		beetle.tick(TICK, true)
		seen[beetle.kind] = seen.get(beetle.kind, 0) + 1
	var whole := 0
	for kind in Tuning.BEETLE_WEIGHTS:
		whole += Tuning.BEETLE_WEIGHTS[kind]
	for kind in Tuning.BEETLE_WEIGHTS:
		var share := float(Tuning.BEETLE_WEIGHTS[kind]) / whole
		var message := "%s: %s" % [kind, seen]
		assert_float(seen.get(kind, 0) / 1000.0).override_failure_message(message).is_equal_approx(
			share, 0.05
		)


func test_every_chase_ends_on_every_map_by_tap_and_by_direction() -> void:
	for map in MAPS:
		for dice in CHASES:
			var is_by_tap := dice % 2 == 0
			var beetle := _open_with_beetle(map, dice)
			beetle.kind = Beetle.KINDS[dice / 2]
			# Nejdřív si běhá sám.
			_run(5.0)
			if is_by_tap:
				_tap(&"beetle")
			var left := ENDS_WITHIN
			var trouble := ""
			while left > 0.0 and not _is_over() and trouble.is_empty():
				var way := Vector2.ZERO
				if not is_by_tap and beetle.is_out():
					way = _chick().position.direction_to(beetle.character.position)
				_game.tick(TICK, way)
				left -= TICK
				trouble = _trouble()
			var message := "%s, %s, náhoda %d: %s" % [map, beetle.kind, dice, trouble]
			assert_str(trouble).override_failure_message(message).is_empty()
			assert_bool(_is_over()).override_failure_message(message + " neskončilo to").is_true()
			if Tuning.BEETLE_HIDES_AFTER[beetle.kind] == 0.0:
				assert_bool(_is_eaten()).override_failure_message(message + " utekl").is_true()
			assert_bool(_game.is_going).override_failure_message(message).is_false()


func test_runs_away_when_the_chick_comes_close() -> void:
	var beetle := _open_with_beetle(&"meadow")
	_chick().position = beetle.character.position + Vector2(1.8, 0)
	var before := beetle.distance()
	_run(1.0)
	assert_float(beetle.distance()).is_greater(before + 0.5)
	# Kuřátko stojí, brouček se uklidní a nechytá se sám.
	_run(5.0)
	assert_bool(_is_eaten()).is_false()


func test_fills_the_chick_and_the_next_one_comes_later() -> void:
	var beetle := _open_with_beetle(&"meadow")
	beetle.kind = &"chafer"
	_chick().energy.value = 0.05
	_chick().position = beetle.character.position + Vector2(0, 1.0)
	_run(TICK)
	assert_str(_game.main_action).is_equal(Beetle.OFFER)
	_game.act()
	_run(TICK)
	assert_bool(_is_eaten()).is_true()
	assert_str(_chick().brain.current.kind).is_equal(&"eat")
	assert_float(_chick().energy.value).is_equal_approx(
		0.05 + Tuning.BEETLE_ENERGY[&"chafer"], 0.02
	)
	assert_bool(_game.has_eaten).is_true()
	assert_bool(beetle.is_out()).is_false()
	_run(Tuning.BEETLE_RETURNS_AFTER - 2.0)
	assert_bool(beetle.is_out()).is_false()
	_run(3.0)
	assert_bool(beetle.is_out()).is_true()


## Zalézá do trávy, ne pod prstem tomu, kdo ho má na dosah tlačítka. Není to jídlo a jiný přijde
## dřív než po snědeném.
func test_a_rare_one_hides_in_the_grass_after_a_long_chase() -> void:
	var beetle := _open_with_beetle(&"meadow")
	beetle.kind = &"dark"
	beetle._chase.lasts = Tuning.BEETLE_HIDES_AFTER[&"dark"]
	for _i in 120:
		_chick().position = beetle.character.position + Vector2(1.2, 0)
		_run(TICK)
		assert_bool(beetle.is_out()).is_true()
		beetle._chase.lasts = Tuning.BEETLE_HIDES_AFTER[&"dark"]
	var last := beetle.character.position
	var left := 10.0
	while beetle.is_out() and left > 0.0:
		last = beetle.character.position
		_chick().position = last + last.direction_to(_chick().position) * 2.0
		_run(TICK)
		left -= TICK
	assert_bool(_seen.has(Beetle.HID)).is_true()
	assert_float(beetle._grass_around(last)).is_greater_equal(Beetle.INTO_GRASS)
	assert_bool(_game.has_eaten).is_false()
	_run(Tuning.BEETLE_RETURNS_AFTER_HIDING - 1.0)
	assert_bool(beetle.is_out()).is_false()
	_run(2.0)
	assert_bool(beetle.is_out()).is_true()


## Kuřátko doběhlo na dosah právě v tomhle kroku, honička o tom ještě neví.
func test_does_not_hide_from_the_chick_that_has_just_come_within_reach() -> void:
	var beetle := _open_with_beetle(&"meadow")
	beetle.kind = &"dark"
	beetle._chase.lasts = Tuning.BEETLE_HIDES_AFTER[&"dark"] + Beetle.SEEKS_GRASS_FOR + 1.0
	_chick().position = beetle.character.position + Vector2(Beetle.CATCH_WITHIN - 0.1, 0)
	assert_bool(beetle._chase.may_hide()).is_true()
	assert_bool(beetle._is_hidden()).is_false()
	_chick().position = beetle.character.position + Vector2(Beetle.CATCH_WITHIN + 0.1, 0)
	assert_bool(beetle._is_hidden()).is_true()


## Každý druh si drží svůj odstup už od chvíle, kdy vyleze (H697). Brouček, který se objevil těsně
## u medvěda, by šel dovnitř a honička by medvěda vzbudila.
func test_no_kind_appears_where_the_bear_would_wake_up() -> void:
	var beetle := _open_with_beetle(&"bear_forest")
	var bear := (_game.level as BearLevel).bear
	var seen: Dictionary[StringName, bool] = {}
	for dice in 200:
		beetle.random.seed = dice
		beetle.enter(_game.level)
		beetle._away = 0.0
		beetle.tick(TICK, true)
		if not beetle.is_out():
			continue
		seen[beetle.kind] = true
		var keeps := bear.data.sneak_within + beetle._keeps_from_walls()
		var gap := beetle.character.position.distance_to(bear.character.position)
		var message := "%s, náhoda %d: %.2f m od medvěda" % [beetle.kind, dice, gap]
		assert_float(gap).override_failure_message(message).is_greater_equal(keeps - 0.01)
	assert_int(seen.size()).is_equal(Beetle.KINDS.size())


func test_hides_at_dusk_and_from_the_hunting_bear() -> void:
	var beetle := _open_with_beetle(&"meadow")
	_game.clock.time = DayClock.DUSK
	_run(TICK)
	assert_bool(beetle.is_out()).is_false()
	beetle = _open_with_beetle(&"bear_forest")
	(_game.level as BearLevel).bear._enter(&"chasing")
	_run(TICK)
	assert_bool(beetle.is_out()).is_false()
