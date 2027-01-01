class_name KeyButtonSuite
extends GdUnitTestSuite
## Společná příprava sad key_button_*: celá scéna, prst na obrazovce a tlačítka.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const TRAP := Vector2(3.2, -1.5)
const FINGER := Vector2(300, 480)

var _main: Main
var _game: Game
var _finder: Pathfinder
var _finder_map: MapData


func after_test() -> void:
	Main.chosen = &"red"
	Main._paused.clear()
	GameFixture.forget_save()


func _open(id: StringName) -> void:
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	Main._paused.clear()
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = GameFixture.save_path()
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	# Čas posouvá test, na rychlosti počítače pak nezáleží.
	_main.set_process(false)
	_game = _main.game
	_game.clock.day_seconds = 100000.0
	_step()


func _travel(map: StringName) -> void:
	_game.visit(map)
	_main._show_map()
	_step()


func _step(seconds: float = GameFixture.TICK) -> void:
	for _i in ceili(seconds / GameFixture.TICK):
		_main._process(GameFixture.TICK)


func _controls() -> Controls:
	return _main.get_node("Ui/Controls") as Controls


## Skutečné události okna, projdou celou hrou jako od hráče.
func _touch(at: Vector2, pressed: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = _main.get_viewport().get_final_transform() * at
	event.pressed = pressed
	event.index = finger
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _drag(to: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = _main.get_viewport().get_final_transform() * to
	event.index = 0
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _press_action() -> void:
	_touch(_controls().main_center(), true, 1)
	_touch(_controls().main_center(), false, 1)
	_step()


## Drží prst směrem k místu, dokud tam kuřátko není, nepřejde na jinou mapu, nedojde čas
## nebo se neukáže tlačítko.
func _steer(to: Vector2, near: float, seconds: float, button: StringName = &"") -> bool:
	var level := _game.level
	var finger := FINGER
	_touch(FINGER, true)
	for _i in roundi(seconds / GameFixture.TICK):
		var gap := to - _game.chick.position
		var is_offered := not button.is_empty() and _controls().action_icon == button
		if gap.length() <= near or is_offered or _game.level != level:
			break
		var pull := FINGER + gap.normalized() * 85.0
		if pull.distance_to(finger) > 1.0:
			finger = pull
			_drag(finger)
		_step()
	_touch(FINGER, false)
	_step()
	return _game.chick.position.distance_to(to) <= near


## Dojde na místo kolem překážek. Když se cestou ukáže tlačítko, zastaví.
func _walk(to: Vector2, button: StringName = &"") -> void:
	if _finder_map != _game.map:
		_finder_map = _game.map
		_finder = Pathfinder.new(_game.map, _game.chick.data.radius + 0.05)
	_game.chick.energy.value = 1.0
	# Bez snímků enginu by se nahromadila práce za celou hru a její úklid trval déle než test.
	await get_tree().process_frame
	for point in _finder.path(_game.chick.position, to, _game.level.obstacles()):
		_steer(point, 0.15, 12.0, button)
		if not button.is_empty() and _controls().action_icon == button:
			return


func _wait(happens: Callable, seconds: float) -> bool:
	for _i in roundi(seconds / GameFixture.TICK):
		if happens.call():
			return true
		_step()
	return happens.call()


func _button() -> String:
	return String(_controls().action_icon)


func _open_trap(message: String) -> void:
	_steer(TRAP, 0.1, 6.0, &"key")
	assert_str(_button()).override_failure_message("tlačítko: " + message).is_equal("key")
	_press_action()
	var is_open := _wait(func() -> bool: return _game.chick.deeds.has(&"trap_open"), 2.0)
	assert_bool(is_open).override_failure_message("past: " + message).is_true()
