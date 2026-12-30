extends GdUnitTestSuite
## Píšťalka: tlačítko, klávesa a kdy je ji slyšet.

var _main: Main
var _game: Game
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = GameFixture.save_path()
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_game = _main.game
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	await await_idle_frame()


func after() -> void:
	GameFixture.forget_save()


func _controls() -> Controls:
	return _main.get_node("Ui/Controls") as Controls


## Pošle skutečnou událost okna, projde tedy celou hrou jako od hráče.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await await_idle_frame()


func _send_touch(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventScreenTouch.new()
		# Okno testů má jiné rozměry než plátno hry, dotyk se posílá v bodech okna.
		event.position = _main.get_viewport().get_final_transform() * at
		event.pressed = pressed
		await _send(event)


func _send_key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = code
		event.pressed = pressed
		await _send(event)


func test_whistle_works_by_touch_and_by_key_only_when_the_chick_has_it() -> void:
	var expected := Vector2(_controls().size.x - 345, _controls().size.y - 80)
	assert_vector(_controls().whistle_center()).is_equal(expected)
	await _send_touch(expected)
	await _send_key(KEY_P)
	assert_array(_seen).not_contains([&"whistled"])
	_game.chick.things.append(&"whistle")
	await await_idle_frame()
	await _send_touch(expected)
	assert_int(_seen.count(&"whistled")).is_equal(1)
	await _send_key(KEY_P)
	assert_int(_seen.count(&"whistled")).is_equal(2)


func test_whistle_button_touches_no_other_button() -> void:
	var controls := _controls()
	var whistle := controls.whistle_center()
	assert_float(whistle.distance_to(controls.pet_center())).is_greater(46.0 + 46.0)
	assert_float(whistle.distance_to(controls.jump_center())).is_greater(46.0 + 60.0)
	assert_float(whistle.distance_to(controls.action_center())).is_greater(46.0 + 66.0)


func test_whistle_is_not_in_the_row_of_things() -> void:
	var hud := _main.get_node("Ui/Hud") as Hud
	_game.chick.things = [&"sickle", &"whistle", &"key"]
	await await_idle_frame()
	assert_array(hud.row_things()).is_equal([&"sickle", &"key"])


func test_whistle_is_heard_only_when_the_chick_has_it_and_is_awake() -> void:
	_main.set_process(false)
	_game.whistle()
	assert_array(_seen).is_empty()
	_game.chick.things.append(&"whistle")
	_game.whistle()
	assert_array(_seen).is_equal([&"whistled"])
	_game.clock.time = DayClock.NIGHT
	_game.tick(GameFixture.TICK)
	assert_bool(_game.is_sleeping()).is_true()
	_game.whistle()
	assert_array(_seen).is_equal([&"whistled"])


func test_whistle_is_silent_during_hatching() -> void:
	_main.set_process(false)
	_game.chick.things.append(&"whistle")
	_game.hatch()
	_game.whistle()
	assert_array(_seen).not_contains([&"whistled"])
