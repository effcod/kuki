extends GdUnitTestSuite
## Chytání ryby skutečnými událostmi dotyku a klávesnice v celé scéně,
## podle zadání docs/specs/015-rod-and-fish.md.

const BY_POND := Vector2(-4.6, 5.4)
const EMPTY := Vector2(300, 480)

var _main: Main
var _game: Game
var _level: ForestLevel
var _seen: Array[StringName] = []


func before_test() -> void:
	GameFixture.forget_save()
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
	_game.visit(&"wolf_forest")
	_main._show_map()
	_level = _game.level as ForestLevel
	_game.chick.things = [&"rod"]
	_game.chick.remember(&"branch_cut")
	_game.chick.position = BY_POND
	_seen.clear()
	_game.happened.connect(func(event: WorldEvent) -> void: _seen.append(event.kind))
	_step()


func after() -> void:
	GameFixture.forget_save()


func _controls() -> Controls:
	return _main.get_node("Ui/Controls") as Controls


func _step(seconds: float = GameFixture.TICK) -> void:
	for _i in ceili(seconds / GameFixture.TICK):
		_main._process(GameFixture.TICK)


func _wait_for_bite() -> void:
	for _i in 200:
		if _level.fishing.is_biting():
			return
		_step()
	fail("Záběr nepřišel")


## Skutečná událost okna, projde celou hrou jako od hráče.
func _send(event: InputEvent) -> void:
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func _touch(at: Vector2, pressed: bool, finger: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = _main.get_viewport().get_final_transform() * at
	event.pressed = pressed
	event.index = finger
	_send(event)


func _drag(to: Vector2, finger: int = 0) -> void:
	var event := InputEventScreenDrag.new()
	event.position = _main.get_viewport().get_final_transform() * to
	event.index = finger
	_send(event)


func _key(code: Key, pressed: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = pressed
	_send(event)


func _click(at: Vector2) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = _main.get_viewport().get_final_transform() * at
		event.pressed = pressed
		_send(event)


## Řada tří rybek nad kuřátkem.
func _row() -> HeadIcon:
	for icon: HeadIcon in _main.get_node("Ui/AnimalIcons").get_children():
		if icon._total > 0:
			return icon
	return null


func _cast() -> void:
	_touch(_controls().action_center(), true)
	_touch(_controls().action_center(), false)
	_step(0.8)
	assert_bool(_level.is_fishing()).is_true()


## Prst zůstane na obrazovce déle, než na co stačí obyčejné klepnutí. Platí už jeho dotek.
func test_touch_anywhere_catches_the_fish_even_with_a_slow_finger() -> void:
	_cast()
	for tug in 3:
		_wait_for_bite()
		_step(0.6)
		_touch(EMPTY, true)
		_step(0.5)
		_touch(EMPTY, false)
		_step()
	assert_array(_seen).not_contains([&"fish_missed"])
	assert_array(_game.chick.things).contains_exactly([&"rod", &"fish"])


## Takhle hrál zadavatel: myší pořád dokola na místo, kde bylo tlačítko s prutem.
func test_steady_clicking_on_the_button_catches_the_fish() -> void:
	for pause: float in [0.15, 0.4, 0.7, 1.0, 1.5, 2.0]:
		_level._random.seed = 11
		_game.chick.brain.stop()
		_game.chick.things = [&"rod"]
		_step()
		var passed := 0.0
		while passed < 45.0 and not _game.chick.things.has(&"fish"):
			_click(_controls().action_center())
			_step(pause)
			passed += pause
		var message := "každých %s s" % pause
		assert_array(_game.chick.things).override_failure_message(message).contains([&"fish"])


## Tlačítko se objeví až se záběrem, ať je jasné, kdy klepnout. Hra na klepnutí čeká celou dobu.
func test_button_is_seen_only_during_the_bite() -> void:
	var controls := _controls()
	assert_str(String(controls.action_icon)).is_equal("rod")
	_cast()
	for tug in 2:
		controls._process(0.5)
		assert_bool(_level.fishing.is_biting()).is_false()
		assert_float(controls._action_size).is_equal(0.0)
		assert_bool(controls.wants_taps).is_true()
		_wait_for_bite()
		controls._process(0.5)
		assert_float(controls._action_size).is_equal(1.0)
		assert_str(String(controls._shown_action)).is_equal("bite")
		_click(controls.action_center())
		_step()


func test_coloured_fish_over_the_chick_match_the_good_taps() -> void:
	_cast()
	for tug in 3:
		_step()
		assert_int(_row()._total).is_equal(3)
		assert_int(_row()._done).is_equal(tug)
		_step(0.6)
		_click(EMPTY)
		_step()
		assert_int(_row()._done).is_equal(tug)
		_wait_for_bite()
		_click(EMPTY)
	for _i in 60:
		_step()
		await await_idle_frame()
	assert_bool(_row().visible).is_false()
	# Nové nahození začíná zase od tří bledých.
	_game.chick.things = [&"rod"]
	_game.chick.brain.stop()
	_step()
	_cast()
	_step()
	assert_int(_row()._done).is_equal(0)


## Rybky se nekryjí s prutem, splávkem ani s bublinou, a to ani při škubnutí prutem.
## Test běží v jinak vysokém okně než hra, proto se přepočítává na širokou obrazovku a tablety.
func test_fish_row_hides_neither_the_rod_nor_the_float() -> void:
	var chick := _main.get_node("Chick") as ChickBody
	var camera := _main.get_node("Camera") as FollowCamera
	var view := (_main._story as ForestStory)._fishing
	var test_height := _main.get_viewport().get_visible_rect().size.y
	for place: Vector2 in [BY_POND, Vector2(-4.4, 10.35), Vector2(-0.9, 7.6), Vector2(-8.2, 7.9)]:
		_game.chick.brain.stop()
		_game.chick.position = place
		camera.jump_to(place)
		_step()
		_cast()
		for _i in 200:
			_step()
			if _level.fishing.is_biting() and _level.fishing.tugs < 2:
				_game.help()
			var row := _row()
			row._size = 1.0
			assert_float(row.row_area().end.y).is_less(-HeadIcon.RADIUS)
			for point: Vector3 in [chick.rod_tip(), view._bobber.position]:
				var away := (camera.unproject_position(point) - row.position) / test_height
				for height: float in [720.0, 800.0, 960.0]:
					var message := "z %s při výšce %d: %s" % [place, height, away * height]
					var is_hidden := row.row_area().has_point(away * height)
					assert_bool(is_hidden).override_failure_message(message).is_false()


func test_every_button_and_key_counts_as_a_tap() -> void:
	_cast()
	var controls := _controls()
	var chick := _main.get_node("Chick") as ChickBody
	var camera := _main.get_node("Camera") as Camera3D
	for at: Vector2 in [
		controls.action_center(),
		controls.jump_center(),
		controls.pet_center(),
		camera.unproject_position(chick.position + Vector3(0, 0.6, 0)),
	]:
		_level.fishing.tugs = 0
		_wait_for_bite()
		_touch(at, true)
		_touch(at, false)
		assert_int(_level.fishing.tugs).override_failure_message(str(at)).is_equal(1)
	for code: Key in [KEY_SPACE, KEY_E, KEY_ENTER, KEY_H]:
		_level.fishing.tugs = 0
		_wait_for_bite()
		_key(code, true)
		_key(code, false)
		assert_int(_level.fishing.tugs).override_failure_message(str(code)).is_equal(1)
	assert_bool(_level.is_fishing()).is_true()
	assert_bool(_game.chick.leap.is_airborne()).is_false()


func test_keyboard_alone_casts_and_catches() -> void:
	_key(KEY_E, true)
	_key(KEY_E, false)
	_step(0.8)
	for tug in 3:
		_wait_for_bite()
		_key(KEY_SPACE, true)
		_key(KEY_SPACE, false)
	_step()
	assert_array(_game.chick.things).contains_exactly([&"rod", &"fish"])


func test_second_finger_taps_while_the_first_rests_on_the_screen() -> void:
	_cast()
	_wait_for_bite()
	_touch(EMPTY, true)
	_wait_for_bite()
	_touch(EMPTY + Vector2(200, 0), true, 1)
	assert_int(_level.fishing.tugs).is_equal(2)
	_touch(EMPTY + Vector2(200, 0), false, 1)
	_touch(EMPTY, false)
	assert_int(_level.fishing.tugs).is_equal(2)


func test_dragging_a_finger_leaves_the_pond_and_the_joystick_still_works() -> void:
	_cast()
	# Prst při klepání ujede, to ještě není odchod.
	_touch(EMPTY, true)
	_drag(EMPTY + Vector2(-30, 0))
	_step(0.3)
	assert_bool(_level.is_fishing()).is_true()
	_drag(EMPTY + Vector2(0, -90))
	_step(0.6)
	assert_bool(_level.is_fishing()).is_false()
	assert_float(_game.chick.position.y).is_less(4.6)
	assert_array(_game.chick.things).contains_exactly([&"rod"])
	_touch(EMPTY + Vector2(0, -90), false)
	var before := _game.chick.position
	_step(0.3)
	assert_vector(_game.chick.position).is_equal(before)
	# Mimo chytání stačí jako dřív kousek.
	_touch(EMPTY, true)
	_drag(EMPTY + Vector2(20, 0))
	_step(0.3)
	assert_float(_game.chick.position.x).is_greater(before.x + 0.1)
	_touch(EMPTY + Vector2(20, 0), false)


func test_arrow_key_leaves_the_pond() -> void:
	_cast()
	_key(KEY_UP, true)
	_step(0.6)
	_key(KEY_UP, false)
	assert_bool(_level.is_fishing()).is_false()
	assert_float(_game.chick.position.y).is_less(4.6)


## Kdo při stisku prutu ještě drží směr, tomu chytání hned neskončí.
func test_finger_that_still_steers_does_not_end_the_fishing() -> void:
	_touch(EMPTY, true)
	_drag(EMPTY + Vector2(0, 80))
	_step(0.2)
	_touch(_controls().action_center(), true, 1)
	_touch(_controls().action_center(), false, 1)
	_drag(EMPTY + Vector2(-80, 0))
	_step(1.0)
	assert_bool(_level.is_fishing()).is_true()
	_touch(EMPTY + Vector2(-80, 0), false)


## Mimo chytání platí klepnutí jako dřív až při zvednutí prstu, jinak by tažení kuřátko hladilo.
func test_touch_outside_of_fishing_pets_only_when_released() -> void:
	var chick := _main.get_node("Chick") as ChickBody
	var camera := _main.get_node("Camera") as Camera3D
	_step(0.5)
	var at := camera.unproject_position(chick.position + Vector3(0, 0.6, 0))
	_touch(at, true)
	assert_array(_seen).not_contains([&"petted"])
	_touch(at, false)
	assert_array(_seen).contains([&"petted"])


func test_bite_is_seen_and_heard() -> void:
	var view := (_main._story as ForestStory)._fishing
	assert_bool(view.visible).is_false()
	_cast()
	_step(0.3)
	assert_bool(view.visible).is_true()
	var floating := view._bobber.position.y
	var sounds := _main.get_node("Sounds") as Sounds
	var played := sounds.played
	_wait_for_bite()
	_step(0.3)
	assert_float(view._bobber.position.y).is_less(floating - 0.2)
	assert_int(sounds.played).is_greater(played)
	assert_array(Sounds.EVENTS[&"fish_bites"]).contains(["forest/float_plop.wav"])
	assert_str(String(_controls().action_icon)).is_equal("bite")
	(
		assert_int(view._rings.filter(func(ring: Node3D) -> bool: return ring.visible).size())
		. is_equal(3)
	)


func test_rod_and_fish_are_shown_on_the_chick() -> void:
	var chick := _main.get_node("Chick") as ChickBody
	assert_bool(chick._rod.visible).is_false()
	_cast()
	assert_bool(chick._rod.visible).is_true()
	assert_bool(chick._fish.visible).is_false()
	for tug in 3:
		_wait_for_bite()
		_game.help()
	_step(1.0)
	assert_bool(chick._rod.visible).is_false()
	assert_bool(chick._fish.visible).is_true()
	assert_bool((_main._story as ForestStory)._fishing.visible).is_false()


func test_cut_bush_and_new_branch_are_shown() -> void:
	var story := _main._story as ForestStory
	assert_array([story._bush.visible, story._cut_bush.visible]).is_equal([false, true])
	assert_bool(story._branch.visible).is_false()
	# Tak vypadá starší uložená hra, prut se v ní ztratil a keř zůstal uříznutý.
	_game.chick.things.erase(&"rod")
	_step()
	assert_bool(story._branch.visible).is_true()
	_game.chick.deeds.erase(&"branch_cut")
	_step()
	assert_array([story._bush.visible, story._cut_bush.visible]).is_equal([true, false])
	assert_bool(story._branch.visible).is_false()
