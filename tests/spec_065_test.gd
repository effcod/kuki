extends MainButtonSuite
## Bílá pírka (docs/specs/065-white-feathers.md): kdo na které dosáhne a že se neztratí.

const OLD_SAVE := "res://tests/saves/0.2.0/trained.json"
## Od kud k pírku se zkouší vzlétnout, v metrech, a po kolika krocích mávnout.
const DAY := 0.2
const RUNS := 12
const FLAPS: Array[int] = [7, 14, 21, 28, 35, 42]


func _feathers() -> int:
	return _chick().leap.feathers


func _spot() -> Vector2:
	var at := _game.map.white_feather
	return Vector2(at.x, at.y)


## Kde na obrazovce pírko je.
func _on_screen() -> Vector2:
	return _main._camera.unproject_position(_main._story.white_feather_at())


func _wait_until(happens: Callable, seconds: float = 12.0) -> bool:
	for _i in ceili(seconds / TICK):
		if happens.call():
			return true
		_step()
	return false


func _has_arrived() -> bool:
	return not _game.is_going and not _chick().leap.is_airborne()


## Hned potom je zase den: v noci by kuřátko venku usnulo a let by se nedoletěl.
func _jump(time: float) -> void:
	_game.clock.time = time
	_game.jump()
	_game.clock.time = DAY


## Vzlétne away metrů před pírkem a po flap krocích mávne. Vrátí, jestli ho sebralo.
func _flies_for_it(skill: float, away: float, flap: int, time: float) -> bool:
	_chick().leap.land()
	_chick().brain.stop()
	_chick().energy.value = 1.0
	_chick().position = _spot() + Vector2.LEFT * away
	_chick().facing = Vector2.RIGHT
	_chick().leap.flight_skill = skill
	_chick().leap.running = 10.0
	_jump(time)
	assert_bool(_chick().leap.flying).is_true()
	for i in 200:
		if i == flap:
			_jump(time)
		_game.tick(TICK, Vector2.ZERO)
		if not _chick().leap.is_airborne():
			break
	return _chick().deeds.has(WhiteFeather.deed(_game.map))


func _ever_gets_it(skill: float, feathers: int, time: float = DAY) -> bool:
	_chick().leap.feathers = feathers
	for away in range(1, RUNS):
		for flap in FLAPS:
			if _flies_for_it(skill, away, flap, time):
				return true
			if feathers == 0:
				break
	return false


## Ťuknutím ode dveří. Hned potom hra spadne a po načtení je všechno, jak bylo.
func test_first_feather_is_taken_on_foot_and_saved_at_once(
	id: StringName, _test_parameters := [[&"red"], [&"rainbow"]]
) -> void:
	GameFixture.open(load("res://content/chicks/%s/chick.tres" % id) as CharacterData)._save()
	_open(LOADED, id)
	_put(_game.map.door)
	_step(1.0)
	assert_float(_main._hud.feathers.width()).is_equal(0.0)
	_tap(_on_screen())
	assert_bool(_wait_until(func() -> bool: return _feathers() == 1)).is_true()
	assert_int(_seen.count(WhiteFeather.FOUND)).is_equal(1)
	assert_str(_doing()).is_equal(&"enjoy")
	_open(LOADED, id)
	assert_int(_feathers()).is_equal(1)
	_put(_spot())
	_step(1.0)
	assert_int(_feathers()).is_equal(1)
	assert_array(_seen).not_contains([WhiteFeather.FOUND])
	assert_bool(_main._story._white_feather.visible and _game.level.offers_white_feather).is_false()
	# Patří jen tomuhle kuřátku a s novým začátkem zmizí.
	GameFixture.forget_save()
	_open(LOADED, id)
	assert_int(_feathers()).is_equal(0)
	assert_bool(_game.level.offers_white_feather).is_true()


## Bez prvního pírka ani s nejlepším tréninkem, s jedním mávnutím ano.
func test_second_feather_needs_exactly_one_flap(
	id: StringName, _test_parameters := [[&"red"], [&"rainbow"]]
) -> void:
	_open(&"web_meadow", id)
	for skill: float in [0.0, 0.5, 0.75, 1.0]:
		assert_bool(_ever_gets_it(skill, 0)).is_false()
	# V noci na něj nedosáhne. Ať pod ním usne, nebo ne, zase odejde.
	assert_bool(_ever_gets_it(1.0, 1, DayClock.NIGHT)).is_false()
	_put(_spot())
	_game.clock.time = DayClock.NIGHT
	_step()
	assert_bool(_wait_until(func() -> bool: return not _game.is_sleeping(), 30.0)).is_true()
	_game.clock.time = DAY
	_key(KEY_RIGHT, true)
	_step(1.0)
	_key(KEY_RIGHT, false)
	assert_float(_chick().position.x).is_greater(_spot().x + 1.0)
	assert_bool(_ever_gets_it(0.6, 1)).is_false()
	assert_bool(_ever_gets_it(0.8, 1)).is_true()
	assert_int(_feathers()).is_equal(2)
	# Porážka vrátí kuřátko na začátek levelu, pírka mu nevezme a druhé už tam není.
	_game._come_back()
	assert_int(_feathers()).is_equal(2)
	assert_bool(_game.level.offers_white_feather).is_false()


## K pírku ve vzduchu se dojde pod něj a dál se musí vyletět.
func test_tap_leads_under_the_high_feather() -> void:
	_open(&"web_meadow")
	_put(_spot() + Vector2(-3.0, 0.0))
	_step(2.0)
	_tap(_on_screen())
	assert_bool(_game.is_going).is_true()
	assert_bool(_wait_until(_has_arrived)).is_true()
	assert_float(_chick().position.distance_to(_spot())).is_less(0.3)
	assert_int(_feathers()).is_equal(0)


func test_row_dims_after_a_flap_and_lights_up_after_landing() -> void:
	_open(&"meadow")
	_chick().leap.feathers = 2
	var row := _main._hud.feathers
	var lit := func() -> Array[float]:
		_step()
		row.tick(1.0)
		return row._lit
	assert_array(lit.call()).is_equal([1.0, 1.0])
	_chick().leap.flight_skill = 1.0
	_put(Vector2(-3.0, 1.2), Vector2.RIGHT)
	_step()
	_chick().leap.running = 10.0
	_press(KEY_SPACE)
	_step(0.5)
	_press(KEY_SPACE)
	assert_array(lit.call()).is_equal([1.0, 0.0])
	assert_bool(_wait_until(func() -> bool: return not _chick().leap.is_airborne())).is_true()
	assert_array(lit.call()).is_equal([1.0, 1.0])


## Tlačítko napoví první mávnutí, potom už ne, a když žádné nezbývá, zešedne.
func test_button_teaches_the_first_flap_and_dims_when_none_is_left() -> void:
	_open(&"meadow")
	var button := _main._controls
	# Bez pírka, potom poprvé s ním a podruhé.
	for turn in 3:
		var feathers := mini(turn, 1)
		_chick().leap.feathers = feathers
		_put(Vector2(-3.0, 1.2), Vector2.RIGHT)
		_step()
		assert_bool(button.hints_flap or button.is_flap_spent).is_false()
		_chick().leap.running = 10.0
		_press(KEY_SPACE)
		_step(0.5)
		assert_bool(_chick().leap.flying).is_true()
		assert_bool(button.hints_flap).is_equal(turn == 1)
		assert_bool(button.is_flap_spent).is_false()
		_press(KEY_SPACE)
		_step()
		assert_bool(button.hints_flap).is_false()
		assert_bool(button.is_flap_spent).is_equal(feathers > 0)
		_step(0.5)
		_press(KEY_SPACE)
		assert_bool(button._pressed_glow[&"main"] > 0.9).is_equal(feathers == 0)
		assert_bool(_wait_until(func() -> bool: return not _chick().leap.is_airborne())).is_true()
		assert_bool(button.is_flap_spent).is_false()


## Hru z 0.2.0 vyrobila verze 0.2.0 sama.
func test_game_from_0_2_0_has_no_feathers_but_keeps_its_training() -> void:
	DirAccess.copy_absolute(OLD_SAVE, GameFixture.save_path())
	_open(LOADED, &"rainbow")
	assert_int(_feathers()).is_equal(0)
	assert_float(_chick().leap.jump_skill).is_equal_approx(0.6, 0.001)
	assert_float(_chick().leap.flight_skill).is_equal_approx(0.85, 0.001)
	assert_bool(_game.level.offers_white_feather).is_true()
