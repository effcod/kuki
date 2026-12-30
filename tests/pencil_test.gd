extends GdUnitTestSuite
## Tužka u jména kuřátka: klepnutí na ni vždycky otevře přejmenování a nikdy nespustí hru (H256).

const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720), Vector2i(1280, 960)]
const LONG := "Příšerňoučká"
const CHICKS: Array[StringName] = [&"red", &"rainbow"]


func after_test() -> void:
	GameFixture.forget_everything()


## Bez zadané velikosti je v okně testu, kam chodí i události myši.
func _open(size: Vector2i = Vector2i.ZERO) -> Choose:
	var choose: Choose = auto_free((load("res://world/choose.tscn") as PackedScene).instantiate())
	choose.opens_game = false
	var parent: Node = self
	if size != Vector2i.ZERO:
		var screen: SubViewport = auto_free(SubViewport.new())
		screen.size = size
		add_child(screen)
		parent = screen
	parent.add_child(choose)
	choose.set_process(false)
	GameFixture.keep_assets()
	return choose


## Střed tužky a body po celém jejím nakresleném obvodu.
func _points(choose: Choose, chick: StringName, beyond: float = 0.0) -> Array[Vector2]:
	var pencil := choose.pencil_circle(chick)
	var center := Vector2(pencil.x, pencil.y)
	var points: Array[Vector2] = [center]
	for i in 8:
		points.append(center + Vector2.from_angle(TAU * i / 8.0) * (pencil.z - 0.5 + beyond))
	return points


func _touch(choose: Choose, at: Vector2) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = true
	choose.get_viewport().push_input(event, true)


## Levé tlačítko jde stejnou cestou jako ve hře, dotek z něj dělá až Godot.
func _click(choose: Choose, at: Vector2) -> void:
	for is_down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = choose.get_viewport().get_final_transform() * at
		event.global_position = event.position
		event.pressed = is_down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


func _assert_renames(choose: Choose, chick: StringName, at: Vector2) -> void:
	var what := "%s, tepe %s, %s" % [choose.name_of(chick), choose._focused, at]
	assert_str(String(choose.chosen)).override_failure_message(what).is_empty()
	assert_bool(choose._field.visible).override_failure_message(what).is_true()
	assert_str(String(choose._renamed)).override_failure_message(what).is_equal(String(chick))
	choose._field.cancel()
	choose._renamed = &""
	choose._joy_left = 0.0
	choose.chosen = &""


func test_touching_the_pencil_always_opens_the_field() -> void:
	for size in SCREENS:
		var choose := _open(size)
		for text: String in ["", "Q", LONG, "WWWWWWWWWWWW"]:
			for chick in CHICKS:
				Main.rename(chick, text)
			for chick in CHICKS:
				for focused in CHICKS:
					# Celé jedno tepnutí, sin(4t) má periodu 1,57 s.
					for beat in 8:
						for beyond: float in [0.0, 14.0]:
							choose._focused = focused
							choose._time = beat * TAU / 32.0
							for at in _points(choose, chick, beyond):
								choose._focused = focused
								_touch(choose, at)
								_assert_renames(choose, chick, at)


func test_clicking_the_pencil_with_a_mouse_opens_the_field() -> void:
	var choose := _open()
	await await_idle_frame()
	for chick in CHICKS:
		for focused in CHICKS:
			for beat: float in [0.0, TAU / 16.0, 3.0 * TAU / 16.0]:
				choose._focused = focused
				choose._time = beat
				for at in _points(choose, chick):
					choose._focused = focused
					_click(choose, at)
					_assert_renames(choose, chick, at)


## Klepnutí na kuřátko dál vybírá: na hlavu, na bříško, na křídla i na nohy.
func test_touching_the_chick_still_chooses_it() -> void:
	for size in SCREENS:
		var choose := _open(size)
		for text: String in ["", "Q", LONG]:
			for chick in CHICKS:
				Main.rename(chick, text)
				# Rozehraná hra se otevře hned, bez otázky na náročnost.
				choose._games[chick] = &"easy"
				for focused in CHICKS:
					var middle := choose.center_of(chick)
					# Kuřátko je na každé obrazovce jinak velké, měří se od středu k nohám.
					var tall := choose._feet_of(chick).y - middle.y
					for gap: Vector2 in [
						Vector2(0, -1.15),
						Vector2.ZERO,
						Vector2(-0.85, 0.2),
						Vector2(0.85, 0.2),
						Vector2(0, 1.1)
					]:
						choose._focused = focused
						_touch(choose, middle + gap * tall)
						assert_str(String(choose.chosen)).is_equal(String(chick))
						assert_bool(choose._field.visible).is_false()
						choose.chosen = &""
						choose._joy_left = 0.0


## Přepsané tepání by šlo jinam než klepání: obojí musí vycházet z jednoho výpočtu.
func test_name_area_covers_the_biggest_name_and_never_the_other_one() -> void:
	for size in SCREENS:
		var choose := _open(size)
		for text: String in ["", "Q", LONG, "WWWWWWWWWWWW"]:
			for chick in CHICKS:
				Main.rename(chick, text)
			(
				assert_bool(choose.name_area(&"red").intersects(choose.name_area(&"rainbow")))
				. is_false()
			)
			for chick in CHICKS:
				choose._focused = chick
				choose._time = TAU / 16.0
				var pencil := choose.pencil_circle(chick)
				var drawn := Rect2(Vector2(pencil.x, pencil.y), Vector2.ZERO).grow(pencil.z)
				assert_bool(choose.name_area(chick).grow(0.1).encloses(drawn)).is_true()
