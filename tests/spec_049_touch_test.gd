extends GdUnitTestSuite
## Zadání docs/specs/049-tap-to-walk.md v celé scéně: co je ťuknutí a co joystick.
## Čísla jsou schválně napsaná doslova.

const EMPTY := Vector2(860, 420)

var _main: Main


func before_test() -> void:
	GameFixture.forget_everything()
	_open()


func after_test() -> void:
	GameFixture.forget_everything()


func _open(is_hatching: bool = false) -> void:
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = is_hatching
	add_child(_main)
	GameFixture.keep_assets()
	# Čas posouvá test, na rychlosti počítače pak nezáleží.
	_main.set_process(false)
	_controls().set_process(false)
	_main.game.clock.day_seconds = 100000.0
	_step(0.5)


func _controls() -> Controls:
	return _main.get_node("Ui/Controls") as Controls


func _step(seconds: float) -> void:
	for _i in ceili(seconds / GameFixture.TICK):
		_main._process(GameFixture.TICK)
		_controls()._process(GameFixture.TICK)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _on_window(at: Vector2) -> Vector2:
	return _main.get_viewport().get_final_transform() * at


func _touch(at: Vector2, pressed: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = _on_window(at)
	event.pressed = pressed
	event.index = finger
	_send(event)


func _drag(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = _on_window(at)
	_send(event)


func _tap(at: Vector2) -> void:
	_touch(at, true)
	_step(0.1)
	_touch(at, false)


func _tap_with(finger: int) -> void:
	_touch(EMPTY, true, finger)
	_step(0.1)
	_touch(EMPTY, false, finger)


## Prst tolik vteřin na obrazovce, který mezitím ujede a na konci je tam, kde pustí.
func _is_tap(seconds: float, slips: float, lifts: float) -> bool:
	_main.game._tap_walk.stop()
	_touch(EMPTY, true)
	if slips > 0.0:
		_drag(EMPTY + Vector2(slips, 0))
	_step(seconds)
	if lifts != slips:
		_drag(EMPTY + Vector2(lifts, 0))
	_touch(EMPTY + Vector2(lifts, 0), false)
	return _main.game.is_going


func test_tap_on_the_grass_leads_the_chick_under_the_finger() -> void:
	var to := TapFinder.ground(EMPTY, _main._camera)
	_tap(EMPTY)
	assert_bool(_main.game.is_going).is_true()
	assert_bool(_main._tap_mark.visible).is_true()
	assert_float(_main._tap_mark.position.x).is_equal_approx(to.x, 0.01)
	_step(1.0)
	assert_bool(_main._tap_mark.visible).is_false()
	_step(4.0)
	assert_float(_main.game.chick.position.distance_to(to)).is_less_equal(0.1)


func test_mouse_click_is_a_tap() -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = _on_window(EMPTY)
		event.pressed = pressed
		_send(event)
	assert_bool(_main.game.is_going).is_true()


func test_childs_finger_may_slip_or_stay_longer() -> void:
	assert_bool(_is_tap(0.1, 0.0, 0.0)).is_true()
	assert_bool(_is_tap(1.4, 0.0, 0.0)).is_true()
	assert_bool(_is_tap(0.4, 25.0, 25.0)).is_true()
	assert_bool(_is_tap(0.2, 40.0, 40.0)).is_true()


## Kdo táhl joystickem, toho kuřátko po puštění zůstane stát, i když prst vrátil, kde začal.
func test_dragging_is_never_a_tap() -> void:
	assert_bool(_is_tap(0.1, 85.0, 85.0)).is_false()
	assert_bool(_is_tap(0.1, 85.0, 0.0)).is_false()
	assert_bool(_is_tap(0.5, 20.0, 20.0)).is_false()
	assert_bool(_is_tap(0.5, 20.0, 0.0)).is_false()
	assert_bool(_is_tap(0.4, 40.0, 40.0)).is_false()
	assert_bool(_is_tap(1.7, 0.0, 0.0)).is_false()


## Než prst obrazovku pustí, kamera s kuřátkem popojede. Platí, na co hráč ukázal.
func test_tap_while_walking_means_the_place_under_the_finger_when_it_landed() -> void:
	# Bílé pírko u cesty by kuřátko zastavilo.
	_main.game.chick.remember(WhiteFeather.deed(_main.game.map))
	_main.game.go(TapGoal.new(_main.game.chick.position + Vector2(9, 0)))
	_step(1.2)
	var meant := TapFinder.ground(EMPTY, _main._camera)
	_touch(EMPTY, true)
	_step(0.5)
	assert_float(TapFinder.ground(EMPTY, _main._camera).distance_to(meant)).is_greater(1.0)
	_touch(EMPTY, false)
	assert_float(_main.game._tap_walk.goal.at().distance_to(meant)).is_less(0.01)


## Zrušit dotek umí telefon sám, třeba při gestu zpět.
func test_canceled_touch_is_not_a_tap() -> void:
	for finger: int in [0, 1]:
		if finger == 1:
			_touch(Vector2(150, 600), true, 0)
			_step(1.6)
		_touch(EMPTY, true, finger)
		_step(0.1)
		var event := InputEventScreenTouch.new()
		event.position = _on_window(EMPTY)
		event.index = finger
		event.canceled = true
		_send(event)
		assert_bool(_main.game.is_going).is_false()
	_touch(Vector2(150, 600), false, 0)


func test_thumb_resting_on_the_screen_does_not_silence_the_other_finger() -> void:
	var thumb := Vector2(150, 600)
	_touch(thumb, true, 0)
	_step(1.6)
	_tap_with(1)
	assert_bool(_main.game.is_going).is_true()
	_touch(thumb, false, 0)
	assert_bool(_main.game.is_going).is_true()


func test_tap_does_not_interrupt_a_thumb_on_the_joystick() -> void:
	var thumb := Vector2(150, 600)
	_touch(thumb, true, 0)
	_drag(thumb + Vector2(0, 85))
	_step(0.1)
	_tap_with(1)
	assert_bool(_main.game.is_going).is_false()
	assert_bool(_main._tap_mark.visible).is_false()
	_touch(thumb, false, 0)


func test_chick_waits_after_a_visit_to_the_menu() -> void:
	_tap(EMPTY)
	_step(0.2)
	assert_bool(_main.game.is_going).is_true()
	_main.opens_menu = false
	_main.leave_to_menu()
	_main.free()
	_open()
	assert_bool(_main.game.is_going).is_false()


func test_joystick_answers_as_soon_as_before() -> void:
	_touch(EMPTY, true)
	_drag(EMPTY + Vector2(13, 0))
	assert_vector(_controls().direction()).is_equal(Vector2.ZERO)
	_drag(EMPTY + Vector2(15, 0))
	assert_float(_controls().direction().x).is_equal_approx(15.0 / 90.0, 0.001)
	_touch(EMPTY + Vector2(15, 0), false)


func test_joystick_takes_the_chick_over() -> void:
	_tap(EMPTY)
	_step(0.2)
	_touch(EMPTY, true)
	_step(0.1)
	assert_bool(_main.game.is_going).is_true()
	_drag(EMPTY + Vector2(-90, 0))
	_step(0.1)
	assert_bool(_main.game.is_going).is_false()
	assert_float(_main.game.chick.facing.x).is_less(-0.9)
	_touch(EMPTY + Vector2(-90, 0), false)


func test_tap_on_the_chick_only_pets_it() -> void:
	var on_chick := _main._camera.unproject_position(_main._chick.position + Vector3(0, 0.6, 0))
	# Na hlavu, prst míří na ni.
	_tap(on_chick + Vector2(0, -70))
	assert_bool(_main.game.is_going).is_false()
	assert_str(String(_main.game.chick.action())).is_equal("enjoy")
	_step(3.0)
	# Hned vedle něj už hráč ukazuje, kam jít.
	_tap(on_chick + Vector2(80, 0))
	assert_bool(_main.game.is_going).is_true()


## I kousek vedle kulatého tlačítka, v jeho rohu.
func test_buttons_and_indicators_do_not_send_the_chick_anywhere() -> void:
	var places: Array[Vector2] = []
	for area: Rect2 in _main._hud.taken() + _controls().taken():
		places.append(area.get_center())
		places.append(area.position + Vector2(2, 2))
	assert_array(places).is_not_empty()
	for place in places:
		_tap(place)
		assert_bool(_main.game.is_going).override_failure_message(str(place)).is_false()
		_step(1.5)


func test_tap_in_the_dark_does_nothing() -> void:
	_main._passage.is_dark = true
	_main._on_tapped(EMPTY)
	assert_bool(_main.game.is_going).is_false()
	assert_bool(_main._tap_mark.visible).is_false()
	_main._passage.is_dark = false


## Hráč ťukl a kuřátko stojí, ať je vidět proč.
func test_chick_waiting_for_the_bear_shows_an_exclamation_mark() -> void:
	_main.game.visit(&"bear_forest")
	_main._show_map()
	_main.game.chick.position = Vector2(-5, 0.6)
	_step(1.0)
	var bear := (_main.game.level as BearLevel).bear
	bear._open_eye(false)
	bear._until_change = 4.0
	_step(2.0)
	assert_bool(_shows_alert()).is_false()
	_main.game.go(TapGoal.new(Vector2(-7, 4)))
	_step(1.0)
	assert_bool(_shows_alert()).is_true()
	_step(3.0)
	assert_bool(_shows_alert()).is_false()


func _shows_alert() -> bool:
	return _main._chick_icon._is_seen() and _main._chick_icon._kind == &"alert"


func test_tap_during_hatching_still_belongs_to_the_egg() -> void:
	_main.free()
	_open(true)
	assert_object(_main.game.hatching).is_not_null()
	_tap(Vector2(1100, 200))
	assert_bool(_main.game.is_going).is_false()
	assert_bool(_main._tap_mark.visible).is_false()


## Nápověda k chůzi ze zadání 046 zmizí i tomu, kdo joystick ještě nezkusil.
func test_walk_hint_leaves_after_the_first_tapped_steps() -> void:
	_main.game.chick.remember(Progress.NOT_WALKED)
	_step(1.0)
	assert_bool(_main._walk_hint.is_wanted).is_true()
	_tap(EMPTY)
	_step(0.3)
	assert_bool(_main._walk_hint.is_wanted).is_false()
	assert_bool(_main.game.chick.deeds.has(Progress.NOT_WALKED)).is_false()
