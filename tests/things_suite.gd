extends GdUnitTestSuite
## Společné pro sady o věcech u kuřátka (docs/specs/043-things-in-hand.md): skutečná scéna, prst
## i klávesnice.

const TICK := GameFixture.TICK
const CHICKS: Array[StringName] = [&"red", &"rainbow"]
const NINE: Array[StringName] = [
	&"sickle", &"key", &"rod", &"fish", &"whistle", &"feather", &"feather_green", &"leaf", &"hive"
]
const PLACES: Array[Vector2] = [
	Vector2(56, 132),
	Vector2(56, 212),
	Vector2(56, 292),
	Vector2(56, 372),
	Vector2(56, 452),
	Vector2(56, 532),
	Vector2(56, 612),
	Vector2(140, 132),
	Vector2(140, 212)
]
const MEADOW := Vector2(-4, 1.2)

var _main: Main
var _game: Game
var _seen: Array[StringName] = []


func after_test() -> void:
	for key: Key in [KEY_1, KEY_P]:
		_key(key, false)
	WalkHint.uses_fingers = OS.has_feature("mobile")
	GameFixture.forget_everything()


func _open(id: StringName, things: Array[StringName], map: StringName = &"meadow") -> void:
	_start(id, SaveFile.NOWHERE)
	_game.clock.day_seconds = 100000.0
	if map != &"meadow":
		_game.visit(map)
		_main._show_map()
	else:
		_game._appear_at(MEADOW)
	_chick().things.assign(things)
	# Je světlo a věci už stojí na svých místech, nic nepřilétá.
	_main._passage.shade = 0.0
	_column().hide()
	_step()


func _start(id: StringName, path: String) -> void:
	if is_instance_valid(_main):
		_main.free()
	Main.chosen = id
	Main.difficulty = GameFixture.difficulty_of(id)
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = path
	_main.opens_menu = false
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	for part: Node in [_main, _main._controls, _main._hud]:
		part.set_process(false)
	_game = _main.game
	_seen.clear()
	if not _game.happened.is_connected(_note):
		_game.happened.connect(_note)


func _note(event: WorldEvent) -> void:
	_seen.append(event.kind)


func _step(seconds: float = TICK) -> void:
	for _i in ceili(seconds / TICK):
		_main._process(TICK)
		_main._controls._process(TICK)
		_main._hud._process(TICK)


func _chick() -> Character:
	return _game.chick


func _column() -> ThingColumn:
	return _main._hud.column


## Co je v křídle opravdu vidět.
func _in_wing() -> StringName:
	var held := _main._chick._held_thing
	return held.thing if held.visible else &""


func _key(code: Key, is_down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = is_down
	_send(event)


func _press(code: Key) -> void:
	_key(code, true)
	_key(code, false)


func _touch(at: Vector2, is_down: bool, finger: int = 1) -> void:
	var event := InputEventScreenTouch.new()
	event.position = _main.get_viewport().get_final_transform() * at
	event.pressed = is_down
	event.index = finger
	_send(event)


func _drag(to: Vector2, finger: int = 1) -> void:
	var event := InputEventScreenDrag.new()
	event.position = _main.get_viewport().get_final_transform() * to
	event.index = finger
	_send(event)


func _tap(index: int) -> void:
	_touch(PLACES[index], true)
	_touch(PLACES[index], false)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _is(thing: StringName, message: String = "") -> void:
	assert_str(String(_chick().in_wing)).override_failure_message(message).is_equal(String(thing))
