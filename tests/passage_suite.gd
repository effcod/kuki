class_name PassageSuite
extends GdUnitTestSuite
## Společný základ testů zadání 041. Mapa se staví ve tmě jako ve hře, snímky dává test sám,
## na skutečný čas se nečeká, i hodiny jsou podstrčené. Jen soubory se opravdu čtou ve vláknech.

const MAIN: PackedScene = preload("res://world/main.tscn")
const FRAME := 0.02

var _main: Main
var _now: int = 0


func before_test() -> void:
	GameFixture.forget_everything()
	Passage.is_instant = false
	Passage.clock = func() -> int: return _now
	WorldView._drawn.clear()


func after_test() -> void:
	if is_instance_valid(_main):
		_main.free()
	Passage.is_instant = true
	Passage.clock = Time.get_ticks_usec
	GameFixture.forget_everything()


func _open(path: String = SaveFile.NOWHERE, hatches: bool = false) -> void:
	_main = MAIN.instantiate()
	_main.save_path = path
	_main.opens_menu = false
	_main.opens_with_hatching = hatches
	add_child(_main)
	_main.set_process(false)


## Jeden snímek. Dlouhý trvá ve skutečnosti déle (lasts), než kolik času z něj hra dostane.
func _frame(delta: float, lasts: float = delta) -> void:
	_now += roundi(lasts * 1000000.0)
	_main._process(delta)


## Dostaví mapu. Vrátí, kolik snímků to trvalo.
func _finish(delta: float = FRAME) -> int:
	for i in 2000:
		if not _main._passage.is_building():
			return i
		_frame(delta)
		OS.delay_msec(1)
	fail("Mapa se nedostavěla.")
	return -1


func _open_and_light() -> void:
	_open()
	_finish()
	_light()


func _light() -> void:
	for _i in 60:
		_frame(FRAME)
	assert_float(_main._passage.shade).is_equal(0.0)


## Projde průchodem na konci louky.
func _leave() -> void:
	GameFixture.go_to_second_map(_main.game)


## Kus stavby, který je hotový až napodruhé, napotřetí...
func _slow(frames: int) -> void:
	var left := [frames]
	var part := func() -> bool:
		left[0] -= 1
		return left[0] < 0
	_main._passage._parts.push_front(part)


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.pressed = true
	_main.get_viewport().push_input(event, true)


func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = pressed
	_main.get_viewport().push_input(event, true)


## Položí prst a táhne s ním doprava.
func _steer_right() -> void:
	_touch(Vector2(300, 400), true)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(400, 400)
	_main.get_viewport().push_input(drag, true)
