extends GdUnitTestSuite
## Prst po líhnutí ze zadání docs/specs/046-long-day-and-finger.md. Dotyky a klávesy jdou celou
## hrou jako od hráče.

const OLD_SAVES := "res://tests/saves/0.1.2/"
const PLACE := Rect2(190, 430, 280, 260)
const DRAG := Vector2(90, 0)

var _main: Main


func after_test() -> void:
	for key: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		_key(key, false)
	WalkHint.uses_fingers = OS.has_feature("mobile")
	GameFixture.forget_everything()


func _open() -> void:
	if is_instance_valid(_main):
		_main.free()
	_main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	_main.save_path = GameFixture.save_path()
	_main.arguments = PackedStringArray()
	_main.opens_menu = false
	add_child(_main)
	GameFixture.keep_assets()
	# Čas posouvá test, na rychlosti počítače pak nezáleží.
	_main.set_process(false)
	_hint().set_process(false)
	_step(0.1)


func _hatched() -> void:
	GameFixture.forget_everything()
	_open()
	_main._skip_story()
	_step(0.5)


func _hint() -> WalkHint:
	return _main.get_node("Ui/WalkHint") as WalkHint


func _step(seconds: float) -> void:
	for _i in ceili(seconds / GameFixture.TICK):
		_main._process(GameFixture.TICK)
		_hint()._process(GameFixture.TICK)


func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _on_window(at: Vector2) -> Vector2:
	return _main.get_viewport().get_final_transform() * at


func _touch(at: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = _on_window(at)
	event.pressed = pressed
	_send(event)


func _drag_to(at: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = _on_window(at)
	_send(event)


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = _on_window(at)
		event.pressed = pressed
		_send(event)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = pressed
	_send(event)


func test_hint_comes_after_hatching_not_during_it() -> void:
	GameFixture.forget_everything()
	_open()
	while not _main.game.hatching.can_pet():
		_main.game.help()
		_step(0.2)
		assert_bool(_hint().visible).is_false()
		assert_array(_hint().taken()).is_empty()
	_main._skip_story()
	_step(0.5)
	assert_bool(_hint().visible).is_true()
	assert_float(_hint().modulate.a).is_equal(1.0)


## Tažení začne přímo na nápovědě, nesmí mu překážet.
func test_first_drag_makes_the_chick_walk_and_hides_the_hint() -> void:
	_hatched()
	var from := _main.game.chick.position
	var at := _hint().area().get_center()
	_touch(at, true)
	_step(0.5)
	assert_bool(_hint().visible).is_true()
	_drag_to(at + DRAG)
	_step(0.5)
	assert_float(_main.game.chick.position.distance_to(from)).is_greater(0.5)
	assert_bool(_hint().visible).is_false()
	_touch(at + DRAG, false)
	_step(5.0)
	assert_bool(_hint().visible).is_false()


func test_first_key_step_hides_the_hint() -> void:
	_hatched()
	_key(KEY_RIGHT, true)
	_step(0.5)
	assert_bool(_hint().visible).is_false()


## Kdo jen skáče, píská nebo ťuká, chodit ještě neumí.
func test_hint_stays_until_the_first_step() -> void:
	_hatched()
	_key(KEY_SPACE, true)
	_step(2.0)
	_key(KEY_C, true)
	_step(30.0)
	assert_bool(_hint().visible).is_true()


## Vykročit jde i ťuknutím nebo klepnutím myší (049).
func test_hint_is_gone_after_walking_by_a_tap() -> void:
	_hatched()
	_step(1.5)
	assert_bool(_hint().visible).is_true()
	_click(Vector2(640, 600))
	_step(2.0)
	assert_bool(_hint().visible).is_false()


func test_hint_is_gone_after_loading_once_the_chick_has_walked() -> void:
	_hatched()
	# Kdo hru vypne dřív, než vykročí, tomu se ukáže znovu.
	_open()
	assert_object(_main.game.hatching).is_null()
	_step(1.5)
	assert_bool(_hint().visible).is_true()
	_key(KEY_RIGHT, true)
	_step(0.2)
	_key(KEY_RIGHT, false)
	# Nic dalšího se neuložilo, kuřátko je zase ráno doma.
	_open()
	_step(1.5)
	assert_int(_main.game.clock.day).is_equal(1)
	assert_bool(_hint().visible).is_false()


func test_older_games_never_show_the_hint() -> void:
	for file in DirAccess.get_files_at(OLD_SAVES):
		GameFixture.forget_everything()
		DirAccess.copy_absolute(OLD_SAVES + file, GameFixture.save_path())
		_open()
		assert_bool(_main.game.is_new).is_false()
		for _i in 20:
			_step(0.1)
			assert_bool(_hint().visible).override_failure_message(file).is_false()


## Na počítači šipky, na telefonu prst. Kdo se dotkne obrazovky nebo klávesy, změní to.
func test_hint_shows_what_the_player_uses() -> void:
	_hatched()
	assert_bool(WalkHint.uses_fingers).is_equal(OS.has_feature("mobile"))
	_touch(Vector2(640, 600), true)
	_touch(Vector2(640, 600), false)
	assert_bool(WalkHint.uses_fingers).is_true()
	# Tlačítka telefonu nejsou klávesnice.
	for phone: Key in [KEY_VOLUMEUP, KEY_VOLUMEDOWN, KEY_BACK]:
		_key(phone, true)
		assert_bool(WalkHint.uses_fingers).is_true()
	_key(KEY_SPACE, true)
	assert_bool(WalkHint.uses_fingers).is_false()
	# Klepnutí myší prst není, i když ho hra bere jako dotyk.
	_click(Vector2(640, 600))
	assert_bool(WalkHint.uses_fingers).is_false()


## Kdo odejde na úvodní obrazovku a vrátí se, má pořád to, čím hrál.
func test_finger_or_keys_stay_after_a_visit_to_the_menu() -> void:
	_hatched()
	for is_finger: bool in [true, false]:
		if is_finger:
			_touch(Vector2(640, 600), true)
			_touch(Vector2(640, 600), false)
		else:
			_key(KEY_SPACE, true)
		_main.leave_to_menu()
		_open()
		assert_bool(WalkHint.uses_fingers).is_equal(is_finger)


func test_hint_waits_until_the_map_is_lit() -> void:
	_hatched()
	_open()
	var hud := _main.get_node("Ui/Hud") as Hud
	var darkened := 0
	while hud.travel_shade > 0.0:
		assert_bool(_hint().visible).is_false()
		darkened += 1
		_step(GameFixture.TICK)
	assert_int(darkened).is_greater(5)
	_step(0.5)
	assert_bool(_hint().visible).is_true()


func test_bubbles_and_name_tags_keep_out_of_the_hint() -> void:
	_hatched()
	_step(0.5)
	var bubble := _main.get_node("Ui/ChickIcon") as HeadIcon
	_main.game.chick.wish = &"worm"
	_look_so_that_the_chick_is_under(_hint().area().get_center())
	_main._show_ui(1.0)
	assert_bool(bubble.visible).is_true()
	assert_bool(bubble.area().grow(-1.0).intersects(_hint().area())).is_false()
	assert_array(_main._taken()).contains([_hint().area()])


## Posune kameru tak, aby bublina kuřátka vyšla na dané místo obrazovky.
func _look_so_that_the_chick_is_under(at: Vector2) -> void:
	var camera := _main._camera
	var head := _main._chick.position + _main._chick.above_head()
	for _i in 20:
		var gap := at - camera.unproject_position(head)
		var side := camera.global_basis.x
		var up := camera.global_basis.y
		var meter := camera.unproject_position(head + side).x - camera.unproject_position(head).x
		camera.global_position += (up * gap.y - side * gap.x) / meter
	assert_float(camera.unproject_position(head).distance_to(at)).is_less(2.0)


func test_hint_has_its_own_place_on_both_screens() -> void:
	_hatched()
	_main.game.chick.things = [&"sickle", &"key", &"rod", &"fish", &"whistle"]
	var hud := _main.get_node("Ui/Hud") as Hud
	var controls := _main.get_node("Ui/Controls") as Controls
	for width: float in [1280.0, 1600.0]:
		for one: Control in [_hint(), hud, controls]:
			one.set_anchors_preset(Control.PRESET_TOP_LEFT)
			one.size = Vector2(width, 720)
		_step(0.1)
		assert_that(_hint().area()).is_equal(PLACE)
		assert_array(_hint().taken()).is_equal([PLACE])
		for other: Rect2 in hud.taken() + controls.taken():
			assert_bool(other.intersects(PLACE)).override_failure_message(str(other)).is_false()


func test_hint_hides_while_the_chick_sleeps() -> void:
	_hatched()
	_main.game.clock.time = DayClock.NIGHT
	_step(1.0)
	assert_bool(_main.game.is_sleeping()).is_true()
	assert_bool(_hint().visible).is_false()
	_step(5.0)
	assert_int(_main.game.clock.day).is_equal(2)
	assert_bool(_hint().visible).is_true()
