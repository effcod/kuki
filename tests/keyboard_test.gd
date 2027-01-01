extends GdUnitTestSuite
## Klávesnice a tlačítko zpět na telefonu. Události jdou celou hrou jako od hráče.

const MEADOW := Vector2(-4, 1.2)

var _main: Main
var _game: Game


func before_test() -> void:
	GameFixture.forget_save()
	_main = _open_main()
	_game = _main.game
	_game.chick.position = MEADOW


func after() -> void:
	GameFixture.forget_save()


func _open_main() -> Main:
	var scene: PackedScene = load("res://world/main.tscn")
	var main: Main = auto_free(scene.instantiate())
	main.save_path = SaveFile.NOWHERE
	main.opens_with_hatching = false
	main.opens_menu = false
	add_child(main)
	GameFixture.keep_assets()
	# Čas posouvá test, na rychlosti počítače pak nezáleží.
	main.set_process(false)
	return main


func _step(seconds: float) -> void:
	for _i in ceili(seconds / GameFixture.TICK):
		_main._process(GameFixture.TICK)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_arrows_and_wasd_steer_while_they_are_held() -> void:
	var ways: Dictionary[Key, Vector2] = {
		KEY_LEFT: Vector2.LEFT,
		KEY_A: Vector2.LEFT,
		KEY_RIGHT: Vector2.RIGHT,
		KEY_D: Vector2.RIGHT,
		KEY_UP: Vector2.UP,
		KEY_W: Vector2.UP,
		KEY_DOWN: Vector2.DOWN,
		KEY_S: Vector2.DOWN,
	}
	for code in ways:
		var key := OS.get_keycode_string(code)
		_game.chick.position = MEADOW
		_key(code, true)
		_step(0.4)
		_key(code, false)
		var stop := _game.chick.position
		assert_float(stop.distance_to(MEADOW)).override_failure_message(key).is_greater(0.4)
		assert_vector(MEADOW.direction_to(stop)).override_failure_message(key).is_equal_approx(
			ways[code], Vector2.ONE * 0.01
		)
		_step(0.2)
		assert_vector(_game.chick.position).override_failure_message(key).is_equal(stop)


func test_every_key_does_its_own_thing() -> void:
	var actions: Dictionary[Key, StringName] = {
		KEY_SPACE: &"jump",
		KEY_SHIFT: &"jump",
		KEY_E: &"dig",
		KEY_ENTER: &"dig",
		KEY_KP_ENTER: &"dig",
		KEY_H: &"enjoy",
		KEY_Q: &"enjoy",
	}
	for code in actions:
		_game.chick.leap.land()
		_game.chick.brain.stop()
		assert_str(String(_game.chick.action())).is_equal("idle")
		_key(code, true)
		_key(code, false)
		(
			assert_str(String(_game.chick.action()))
			. override_failure_message(OS.get_keycode_string(code))
			. is_equal(String(actions[code]))
		)


## Na telefonu vede zpět do úvodní obrazovky a rozehraný den počká, stejně jako Esc.
func test_back_button_on_the_phone_leaves_to_menu() -> void:
	_main.propagate_notification(NOTIFICATION_WM_GO_BACK_REQUEST)
	assert_object(_open_main().game).is_same(_game)
