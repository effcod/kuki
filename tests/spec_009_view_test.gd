extends GdUnitTestSuite
## Zadání 009 na obrazovce: ťukání na vajíčko, velikost kuřátka a záběry kamery.

const MAIN: PackedScene = preload("res://world/main.tscn")
const TICK := 1.0 / 30.0
## Nejvýš takový díl výšky obrazovky smí vajíčko zabrat (H133).
const EGG_SHARE := 0.36
## Kolik z obrázku fotky zabírá dřevěný rám.
const FRAME_SHARE := 0.1


func before_test() -> void:
	GameFixture.forget_save()


func after_test() -> void:
	Main._paused.clear()
	GameFixture.forget_save()


func _open_main() -> Main:
	var main: Main = auto_free(MAIN.instantiate())
	main.save_path = GameFixture.save_path()
	main.opens_menu = false
	add_child(main)
	GameFixture.keep_assets()
	return main


## Ťuknutí na vajíčko, kousek vedle i klávesou: vždy přibude prasklina a vajíčko sebou škubne.
func test_mouse_and_keys_crack_the_egg() -> void:
	var main := _open_main()
	while main.game.hatching.step() != &"crack":
		main._process(TICK)
	var controls := main.get_node("Ui/Controls") as Controls
	var hint := controls.tap_hint
	assert_bool(main.get_viewport().get_visible_rect().has_point(hint)).is_true()
	var inputs: Array[InputEvent] = [_touch(hint), _touch(hint + Vector2(130, 90)), _key(KEY_E)]
	for i in inputs.size():
		for _wait in 30:
			main._process(TICK)
		assert_float(absf(main._hatching._egg.rotation.z)).is_less(0.04)
		main.get_viewport().push_input(inputs[i], true)
		assert_int(main.game.hatching.cracks).is_equal(i + 1)
		var swing := 0.0
		for _wait in 6:
			main._process(TICK)
			swing = maxf(swing, absf(main._hatching._egg.rotation.z))
		assert_float(swing).is_greater(0.05 if i < 2 else 0.02)
	assert_str(String(main.game.hatching.step())).is_equal("peek")
	# Není na co ťukat, ukazováček zmizí.
	assert_bool(controls.tap_hint.is_finite()).is_false()


func _touch(at: Vector2) -> InputEventScreenTouch:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = true
	return touch


func _key(code: Key) -> InputEventKey:
	var key := InputEventKey.new()
	key.physical_keycode = code
	key.pressed = true
	return key


## Od vykouknutí po odchod z domečku nesmí kuřátko na obrazovce růst, zmenšovat se ani cuknout.
## Velikosti i záběry mají obě kuřátka společné.
func test_chick_looks_the_same_size_all_the_time() -> void:
	var main := _open_main()
	var body := main.get_node("Chick") as ChickBody
	var camera := main.get_node("Camera") as Camera3D
	var sizes: Array[float] = []
	while main.game.hatching:
		main.game.help()
		main._process(TICK)
		if main.game.hatching and main.game.hatching.has_reached(&"peek"):
			var distance := camera.global_position.distance_to(body.global_position)
			sizes.append(body.scale.x / distance)
	var smallest := sizes[0]
	var biggest := sizes[0]
	var jump := 0.0
	for i in range(1, sizes.size()):
		smallest = minf(smallest, sizes[i])
		biggest = maxf(biggest, sizes[i])
		jump = maxf(jump, absf(sizes[i] / sizes[i - 1] - 1.0))
	assert_float(biggest / smallest).is_less(1.25)
	assert_float(jump).is_less(0.03)


func test_chick_hatches_small_and_grows_up_smoothly_in_its_sleep() -> void:
	var main := _open_main()
	var body := main.get_node("Chick") as ChickBody
	main._process(TICK)
	var newborn := body.scale.x
	assert_float(newborn).is_less(0.7)
	var size := newborn
	var biggest_step := 0.0
	while main.game.hatching and not main.game.hatching.has_reached(&"dawn"):
		main.game.help()
		main._process(TICK)
		if not main.game.hatching.has_reached(&"sleep"):
			assert_float(body.scale.x).is_equal(newborn)
		biggest_step = maxf(biggest_step, absf(body.scale.x - size))
		size = body.scale.x
	assert_float(biggest_step).is_less(0.02)
	assert_float(size).is_equal_approx(1.0, 0.001)


## Večer kamera jen přejíždí po pokoji, nepřibližuje se a nevzdaluje.
func test_evening_shots_are_equally_far() -> void:
	for step in HatchingView.SHOTS:
		assert_float(HatchingView.SHOTS[step].w).is_equal_approx(HatchingView.EVENING, 0.001)


func test_chick_hops_over_the_edge_of_the_nest() -> void:
	var main := _open_main()
	var body := main.get_node("Chick") as ChickBody
	while main.game.hatching.step() != &"to_floor":
		main.game.help()
		main._process(TICK)
	var highest := 0.0
	while main.game.hatching.step() == &"to_floor":
		var floor_at := main._meadow.stand_at(main.game.chick.position)
		highest = maxf(highest, body.position.y - floor_at.y)
		main._process(TICK)
	assert_float(highest).is_greater(0.25)


## Záběry jsou v obraze zapsané čísly. Když se domeček na mapě posune, musí se posunout s ním.
func test_camera_looks_at_the_places_in_the_house() -> void:
	var shots: Dictionary[StringName, Vector4] = {
		&"room_nest": HatchingView.NEST,
		&"room_left": HatchingView.ROOM,
		&"room_photo": HatchingView.PHOTO,
		&"room_door": HatchingView.DOOR,
	}
	for place in shots:
		_looks_at(shots[place], place)
	# Celý domeček zabírá kamera přes střed místnosti.
	_looks_at(HatchingView.HOUSE, &"room_left")


func _looks_at(shot: Vector4, place: StringName) -> void:
	var map := GameFixture.new_game().map
	assert_float(shot.x).override_failure_message(place).is_equal_approx(map.places[place].x, 0.3)
	# Obrázek domečku je zakloněný. Kamera se dívá asi metr před něj, tam kuřátko chodí.
	var from_home := Vector3(shot.x, shot.y, shot.z) - Vector3(map.home.x, 0.0, map.home.y)
	var before := from_home.dot(Picture.toward())
	assert_float(before).override_failure_message(place).is_equal_approx(1.0, 0.3)


func test_egg_does_not_fill_the_screen() -> void:
	var main := _open_main()
	var biggest := 0.0
	while not main.game.hatching.has_reached(&"to_floor"):
		main.game.help()
		main._process(TICK)
		biggest = maxf(biggest, _height_on_screen(main, main._hatching._egg))
	assert_str(String(main.game.hatching.step())).is_equal("to_floor")
	assert_float(biggest).is_between(0.2, EGG_SHARE)


## Jaký díl výšky obrazovky zabírá celé vajíčko.
func _height_on_screen(main: Main, egg: EggBody) -> float:
	var camera := main.get_node("Camera") as Camera3D
	var top := INF
	var bottom := -INF
	for turn in 8:
		for down in 13:
			var point := egg.global_transform * EggBody._point(turn / 8.0, PI * down / 12.0)
			var height := camera.unproject_position(point).y
			top = minf(top, height)
			bottom = maxf(bottom, height)
	return (bottom - top) / main.get_viewport().get_visible_rect().size.y


## Nikdo se neozval: smutný smajlík je vidět celý a nezakrývá kuřátko ani fotku v rámu.
func test_lonely_chick_has_a_sad_bubble() -> void:
	var seen: Dictionary[StringName, bool] = {}
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1600, 720)]:
		seen.clear()
		var screen: SubViewport = auto_free(SubViewport.new())
		screen.size = size
		add_child(screen)
		var main: Main = auto_free(MAIN.instantiate())
		main.save_path = GameFixture.save_path()
		main.opens_menu = false
		screen.add_child(main)
		main.set_process(false)
		GameFixture.keep_assets()
		while true:
			main._process(TICK)
			var step := main.game.hatching.step()
			if step == &"fright":
				break
			var is_waiting := step in [&"listen_left", &"listen_right", &"look_out"]
			if not is_waiting:
				assert_str(String(main.game.chick.icon())).is_empty()
				continue
			assert_str(String(main.game.chick.icon())).is_equal("sad")
			if main.game.hatching.passed < 0.5:
				continue
			seen[step] = true
			var area := main._chick_icon.area()
			assert_bool(main._chick_icon.visible).is_true()
			assert_bool(Rect2(Vector2.ZERO, size).encloses(area)).is_true()
			var head := main._camera.unproject_position(main._chick._head.global_position)
			assert_bool(area.has_point(head)).is_false()
			assert_bool(area.intersects(_photo_area(main))).is_false()
		assert_int(seen.size()).is_equal(3)


func _photo_area(main: Main) -> Rect2:
	var photo := main._hatching._photo
	var rect := photo.get_item_rect()
	var corners: Array[Vector2] = []
	for corner: Vector2 in [rect.position, rect.end]:
		var at := photo.to_global(Vector3(corner.x, corner.y, 0) * photo.pixel_size)
		corners.append(main._camera.unproject_position(at))
	var area := Rect2(corners[0], Vector2.ZERO).expand(corners[1])
	return area.grow_individual(
		-area.size.x * FRAME_SHARE,
		-area.size.y * FRAME_SHARE,
		-area.size.x * FRAME_SHARE,
		-area.size.y * FRAME_SHARE
	)
