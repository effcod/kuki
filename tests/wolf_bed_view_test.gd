extends GdUnitTestSuite
## Vlčí pelíšek ve skutečné scéně bez okna: obrázky, spící vlk a co z toho ukáže kamera.

const BED := Vector2(-10.2, 0.3)
## Obrazovka počítače a nejširší telefon, se kterým hra počítá.
const COMPUTER := 16.0 / 9.0
const WIDEST := 20.0 / 9.0

var _main: Main


func before_test() -> void:
	GameFixture.forget_save()
	var scene: PackedScene = load("res://world/main.tscn")
	_main = auto_free(scene.instantiate())
	_main.save_path = SaveFile.NOWHERE
	_main.opens_with_hatching = false
	add_child(_main)
	GameFixture.keep_assets()
	_main.set_process(false)


func after() -> void:
	GameFixture.forget_save()


func _step(seconds: float = GameFixture.TICK, way: Vector2 = Vector2.ZERO) -> void:
	for _i in roundi(seconds / GameFixture.TICK):
		_main.game.tick(GameFixture.TICK, way)
		_main._show_world(GameFixture.TICK)
	_main._show_ui()


func _be_friends(map: StringName = &"meadow") -> void:
	_main.game.clock.day_seconds = 100000.0
	_main.game.chick.deeds = [&"mouse_free", &"branch_cut", &"trap_open", Friend.FREE, &"wolf_free"]
	_main.game.chick.things = [&"whistle"]
	_go_to(map)


func _go_to(map: StringName) -> void:
	_main.game.visit(map)
	_main._show_map()
	_step()


func _view() -> FreeWolfView:
	return _main._company._wolf


func _body() -> WolfBody:
	return _view()._body


func _bed_view() -> WolfBedView:
	return (_main._story as MeadowStory)._bed


## Vidí kamera tenhle bod?
func _is_in_picture(point: Vector3, wide: float) -> bool:
	var camera := _main._camera
	var most := tan(deg_to_rad(camera.fov / 2.0))
	var seen := camera.basis.inverse() * (point - camera.position)
	return absf(seen.y) < -seen.z * most and absf(seen.x) < -seen.z * most * wide


## Rohy obrázku pelíšku a vršek vlka v něm.
func _bed_points() -> Array[Vector3]:
	var points: Array[Vector3] = [Vector3(BED.x, 0, BED.y + 1.2), Vector3(BED.x, 1.4, BED.y)]
	points.append_array([Vector3(BED.x - 1.45, 0.4, BED.y), Vector3(BED.x + 1.45, 0.4, BED.y)])
	return points


func test_bed_appears_only_when_the_wolf_is_free() -> void:
	_step()
	assert_bool(_bed_view().visible).is_false()
	assert_bool(_view().visible).is_false()
	_be_friends()
	assert_bool(_bed_view().visible).is_true()
	assert_bool(_view().visible).is_true()


func test_sleeping_wolf_lies_on_the_straw_with_closed_eyes_and_breathes() -> void:
	_be_friends()
	var least := INF
	var most := -INF
	for _i in 100:
		_step()
		var place := _body().position
		assert_float(Vector2(place.x, place.z).distance_to(BED)).is_less(0.01)
		assert_float(place.y).is_between(0.2, 0.6)
		assert_str(String(_body()._action)).is_equal("sleep")
		assert_vector(_body()._lids).is_equal_approx(Vector2.ONE, Vector2.ONE * 0.05)
		var breath: float = _body()._material.get_shader_parameter("breath")
		least = minf(least, breath)
		most = maxf(most, breath)
	assert_float(most - least).is_greater(0.05)


func test_wolf_opens_his_eyes_and_wags_his_tail_at_the_chick() -> void:
	_be_friends()
	_main.game.chick.position = BED + Vector2(2.4, 0.0)
	_step(0.7)
	var left := INF
	var right := -INF
	for _i in 45:
		_step()
		assert_vector(_body()._lids).is_equal_approx(Vector2.ZERO, Vector2.ONE * 0.05)
		left = minf(left, _body()._pose[&"tail_2"].y)
		right = maxf(right, _body()._pose[&"tail_2"].y)
	assert_float(right - left).is_greater(15.0)
	_step(3.0)
	assert_vector(_body()._lids).is_equal_approx(Vector2.ONE, Vector2.ONE * 0.05)


## Vlk má jediné tělo. Když je u kuřátka, v pelíšku po něm zůstane jen sláma.
func test_the_same_wolf_leaves_the_bed_empty() -> void:
	_be_friends()
	var body := _body()
	_main.game.chick.position = Vector2(-3.0, 1.0)
	_step()
	_main.game.whistle()
	_step(5.0)
	assert_str(String(_main.game.wolf.phase)).is_equal("staying")
	assert_object(_body()).is_same(body)
	assert_int(_main.find_children("*", "WolfBody", true, false).size()).is_equal(1)
	assert_float(Vector2(body.position.x, body.position.z).distance_to(BED)).is_greater(1.7)
	assert_float(body.position.y).is_equal(0.0)
	assert_bool(_bed_view().visible).is_true()


## Kdo se vrátí na louku, vidí vlka už stočeného, ne jak si teprve lehá.
func test_wolf_is_already_curled_up_when_the_chick_comes_home() -> void:
	_be_friends(&"web_meadow")
	_main.game.whistle()
	_step(5.0)
	_main.game.wolf._vanish()
	_step()
	assert_bool(_view().visible).is_false()
	_go_to(&"meadow")
	assert_float(_body()._share).is_equal(1.0)
	assert_vector(_body()._lids).is_equal_approx(Vector2.ONE, Vector2.ONE * 0.05)


## Od dveří domečku je na počítači i na telefonu vidět celý pelíšek.
func test_whole_bed_is_seen_from_the_door() -> void:
	_be_friends()
	_main._camera.jump_to(_main.game.map.door)
	for point in _bed_points():
		for wide: float in [COMPUTER, WIDEST]:
			(
				assert_bool(_is_in_picture(point, wide))
				. override_failure_message("%s není vidět" % point)
				. is_true()
			)


## Kamera se za běžícím a letícím kuřátkem opožďuje. Ani tak nesmí být vidět, jak vlk z pelíšku
## zmizí, když vybíhá z okraje obrazovky.
func test_wolf_never_disappears_from_a_bed_in_the_picture() -> void:
	_be_friends()
	var from_edge := 0
	for y: float in [-2.0, 0.5, 7.0]:
		for i in 14:
			_main.game.wolf._vanish()
			_main.game.chick.position = Vector2(-1.0, y)
			_main.game.friend.arrive()
			_main._camera.jump_to(_main.game.chick.position)
			for _step_right in 24 + i * 4:
				if _step_right % 30 == 29:
					_main.game.jump()
				_main.game.tick(GameFixture.TICK, Vector2.RIGHT)
				_main._camera.follow(_main.game.chick.position, GameFixture.TICK)
			_main.game.whistle()
			if _main.game.wolf.character.position.distance_to(BED) < 0.01:
				continue
			from_edge += 1
			for point in _bed_points():
				(
					assert_bool(_is_in_picture(point, WIDEST))
					. override_failure_message(
						"Zmizel před očima, kuřátko je na %s" % _main.game.chick.position
					)
					. is_false()
				)
	# Obojí se opravdu stalo, jinak by test nic nehlídal.
	assert_int(from_edge).is_between(10, 32)


func test_nothing_grows_through_the_bed() -> void:
	for picture in _main._meadow._plants.crowds:
		for plant in _main._meadow._plants.crowds[picture]:
			var gap := Vector2(plant.x, plant.y).distance_to(BED)
			assert_float(gap).override_failure_message(picture).is_greater(1.3)
