extends GdUnitTestSuite
## Kdy hlavní tlačítko (docs/specs/042-main-button.md) pulzuje a že si s malým skokem a bublinou se
## šipkou u okraje (docs/specs/044-who-needs-me.md) nepřekážejí.

const TICK := GameFixture.TICK
const SCREENS: Array[Vector2i] = [Vector2i(1280, 720), Vector2i(1600, 720)]

var _main: Main


func after_test() -> void:
	GameFixture.forget_everything()
	await get_tree().process_frame


func _open(map: StringName, size: Vector2i) -> void:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = size
	add_child(viewport)
	_main = (load("res://world/main.tscn") as PackedScene).instantiate()
	_main.save_path = SaveFile.NOWHERE
	_main.opens_menu = false
	_main.opens_with_hatching = false
	viewport.add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)
	if map != &"meadow":
		_main.game.visit(map)
		_main._show_map()
	_main._passage.shade = 0.0
	_main._show_world(TICK)


## Kuřátko i kamera jsou hned na místě a bubliny dojely, kam mají.
func _look_from(at: Vector2) -> void:
	_main.game.chick.position = at
	_main._chick.position = Vector3(at.x, 0, at.y)
	_main._camera.jump_to(at)
	_main._show_ui(1.0)


func _pointing() -> Array[HeadIcon]:
	var those: Array[HeadIcon] = []
	for icon: HeadIcon in _main._animal_icons.get_children():
		if icon.is_pointing():
			those.append(icon)
	return those


## Když se objeví činnost a s ní malý skok, bublina se ani nehne a žádné tlačítko nezakrývá (042).
func test_bubble_stays_where_it_is_when_an_activity_appears() -> void:
	for size in SCREENS:
		var in_the_corner := 0
		for map: StringName in [&"meadow", &"wolf_forest"]:
			_open(map, size)
			var controls := _main._controls
			var soils := _main.game.map.soils
			# Hlína po celé mapě nabídne hrabání, ať kuřátko stojí kdekoli.
			var everywhere := PackedVector3Array([Vector3(0, 0, 100)])
			var half := _main.game.map.half_size - Vector2.ONE
			for i in 300:
				var column := i % 20 / 19.0
				var row := floorf(i / 20.0) / 14.0
				_main.game.map.soils = soils
				_look_from(half * (2.0 * Vector2(column, row) - Vector2.ONE))
				var was_offered := controls.small_action() == Controls.JUMP
				var before := _pointing()
				if before.is_empty() or was_offered:
					continue
				var at := before[0].position
				_main.game.map.soils = everywhere
				_main._show_ui(TICK)
				# Ve vodě a na kameni hrabat nejde.
				if controls.small_action() != Controls.JUMP:
					continue
				_main._show_ui(1.0)
				assert_vector(before[0].position).is_equal(at)
				for button: Vector3 in [
					Vector3(controls.main_center().x, controls.main_center().y, 74.0),
					Vector3(controls.small_center().x, controls.small_center().y, 44.0),
					Vector3(controls.peep_center().x, controls.peep_center().y, 40.0),
				]:
					var gap := at.distance_to(Vector2(button.x, button.y)) - button.z
					assert_float(gap).is_greater(HeadIcon.RADIUS)
				var corner := Vector2(size) - Vector2(400, 420)
				in_the_corner += 1 if at.x > corner.x and at.y > corner.y else 0
		# Aby zkouška nehlídala míň, než vypadá.
		assert_int(in_the_corner).is_greater(10)


## Velké tlačítko pulzuje, jen když je na něm to, co hráč potřebuje, ne vedle toho.
func test_big_button_beats_only_for_what_is_on_it() -> void:
	var controls: Controls = auto_free(Controls.new())
	for row: Array in [
		[&"", false, true, true],
		[&"", true, false, false],
		[&"dig", true, true, false],
		[&"whistle", true, false, true],
		[&"whistle", false, true, false],
	]:
		controls.action_icon = row[0]
		controls.hints_whistle = row[1]
		controls.hints_jump = row[2]
		var expected: bool = row[3]
		assert_bool(controls.is_main_hinted()).override_failure_message(str(row)).is_equal(expected)
