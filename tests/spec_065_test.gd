extends MainButtonSuite
## Řádka bílých pírek a tlačítko, které učí mávnout (docs/specs/065-white-feathers.md). Kde pírko
## leží a že se neztratí, hlídá spec_071_test.gd.

const OLD_SAVE := "res://tests/saves/0.2.0/trained.json"


func _feathers() -> int:
	return _chick().leap.feathers


func _wait_until(happens: Callable, seconds: float = 12.0) -> bool:
	for _i in ceili(seconds / TICK):
		if happens.call():
			return true
		_step()
	return false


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
	_game.visit(&"web_meadow")
	assert_bool(_game.level.offers_white_feather).is_true()
