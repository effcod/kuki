extends ReunionFinaleSuite
## Tlačítko přeskočení při přivítání ve skutečné scéně bez okna (077): prstem i klávesou N.

var _reunion: Reunion


func _begin(id: StringName) -> void:
	_open(id)
	_reunion = (_main.game.level as BearLevel).reunion
	_run_until(func() -> bool: return _reunion.is_on(), 20.0)


func _wait(seconds: float) -> void:
	for _i in roundi(seconds / TICK):
		_step()


func _touch(at: Vector2, is_down: bool = true) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = is_down
	_main._controls._input(touch)


func _key(code: Key) -> void:
	for is_down: bool in [true, false]:
		var key := InputEventKey.new()
		key.physical_keycode = code
		key.pressed = is_down
		_main._controls._input(key)


func _press_skip(by_key: bool) -> void:
	if by_key:
		_key(KEY_N)
		return
	_touch(_main._controls.skip_center())
	_touch(_main._controls.skip_center(), false)


func test_finger_and_key_skip_to_the_finale_and_then_the_finale() -> void:
	for id in CHICKS:
		for by_key: bool in [false, true]:
			_begin(id)
			_press_skip(by_key)
			assert_bool(_reunion.is_on()).is_true()
			_wait(1.1)
			# Z tlačítek zůstalo jen přeskočení a na jeho místě už není denní doba.
			assert_bool(_main._controls.is_story).is_true()
			assert_float(_main._controls.modulate.a).is_equal(1.0)
			assert_bool(_main._hud.shows_day).is_false()
			_press_skip(by_key)
			_press_skip(by_key)
			_step()
			assert_bool(_reunion.is_over()).is_true()
			assert_str(String(_main.game.finale.step())).is_equal("evening")
			assert_int(_mothers()).is_equal(1)
			_wait(1.1)
			assert_object(_main.game.finale).is_not_null()
			_press_skip(by_key)
			_step()
			assert_object(_main.game.finale).is_null()
			_step()
			assert_bool(_main._controls.is_story).is_false()
			assert_bool(_main._hud.shows_day).is_true()


## Mezerník, Enter, ostatní klávesy a ťukání všude jinde než na tlačítko nic nepřeskočí.
func test_nothing_else_skips_the_reunion() -> void:
	for id in CHICKS:
		_begin(id)
		var controls := _main._controls
		var places: Array[Vector2] = [
			controls.main_center(),
			controls.small_center(),
			controls.pet_center(),
			controls.peep_center(),
			controls.size / 2.0,
			controls.skip_center() + Vector2(-90, 0),
			controls.skip_center() + Vector2(0, 90)
		]
		while _reunion.is_on():
			for at in places:
				_touch(at)
				_touch(at, false)
			for code: Key in [KEY_SPACE, KEY_ENTER, KEY_E, KEY_SHIFT, KEY_H, KEY_P, KEY_C, KEY_1]:
				_key(code)
			var passed := _reunion.passed
			var step := _reunion.step()
			_step(LONG_TICK)
			if _reunion.step() == step:
				assert_float(_reunion.passed - passed).is_equal_approx(LONG_TICK, 0.0001)


## Klávesa ve hře nic nedělá, když se nic nepřeskakuje.
func test_key_does_nothing_while_the_player_walks() -> void:
	_open(&"red")
	var pressed := [false]
	_main._controls.skip_pressed.connect(func() -> void: pressed[0] = true)
	_key(KEY_N)
	assert_bool(pressed[0]).is_false()
