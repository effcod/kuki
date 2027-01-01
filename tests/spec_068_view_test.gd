extends MainButtonSuite
## Hnědá půda v trávě, jak ji je vidět, zadání docs/specs/068-dig-in-grass.md.

const MAPS: Array[StringName] = [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]


func _dig(luck: float) -> void:
	_game.level.dug.luck = func() -> float: return luck
	_game._announce(_game.level.dug.dig(_chick().position))


## Co o půdě ví zem a co rostliny, které na ní přestanou růst.
func _drawn() -> PackedVector4Array:
	var drawn: PackedVector4Array = _main._meadow.holes
	for paint: ShaderMaterial in [_main._meadow._ground] + _main._meadow._growing:
		var sent: PackedVector4Array = paint.get_shader_parameter("holes")
		assert_int(sent.size()).is_equal(DugView.MOST)
		assert_array(sent.slice(0, drawn.size())).is_equal(drawn)
		assert_int(paint.get_shader_parameter("hole_count")).is_equal(drawn.size())
	return drawn


func test_every_dig_shows_more_soil_and_the_grass_closes_it_slowly() -> void:
	for map in MAPS:
		_open(map)
		var at := FoodFixture.grass(_game)
		_put(at)
		_step()
		assert_array(_main._meadow._growing).is_not_empty()
		var was := -1.0
		for i in 3:
			_dig(1.0)
			_step(1.0)
			var hole := _drawn()[0]
			assert_vector(Vector2(hole.x, hole.y)).is_equal_approx(at, Vector2.ONE * 0.001)
			assert_float(hole.z).is_equal(1.0)
			assert_float(hole.w).is_greater(was)
			was = hole.w
		var open := 1.0
		_game.level.dug.spots[0].overgrow()
		while not _main._meadow.holes.is_empty():
			_step()
			var now := 0.0 if _main._meadow.holes.is_empty() else _drawn()[0].z
			assert_float(open - now).is_between(-0.001, 0.05)
			open = now
		_drawn()


func test_chick_pulls_the_worm_out_of_the_soil_and_eats_it() -> void:
	for is_rainbow: bool in [false, true]:
		FoodSpot.rainbow_dice = func() -> float: return 0.0 if is_rainbow else 1.0
		_open(&"meadow")
		var at := FoodFixture.grass(_game)
		_put(at)
		_dig(1.0)
		_step(0.5)
		var worm := _main._story._dug._worm
		assert_bool(worm.visible).is_false()
		_dig(0.0)
		_step(0.3)
		assert_bool(worm.visible).is_true()
		assert_bool(worm.is_rainbow).is_equal(is_rainbow)
		var foot := Vector2(worm.position.x, worm.position.z)
		assert_float(foot.distance_to(at)).is_less(Tuning.DUG_RADIUS)
		_step(DugView.EATEN)
		assert_bool(worm.visible).is_false()
	FoodSpot.rainbow_dice = func() -> float: return 1.0


## Obě délky pole jsou v shaderech napsané číslem. Zarůstajících míst je chvíli víc než osm.
func test_shaders_have_room_for_all_the_soil() -> void:
	assert_int(DugView.MOST).is_greater(Tuning.DUG_SPOTS_MAX)
	for path: String in ["res://world/ground.gdshader", "res://world/plants.gdshader"]:
		var shader: Shader = load(path)
		assert_str(shader.code).contains("holes[%d]" % DugView.MOST)
	var ground: Shader = load("res://world/ground.gdshader")
	assert_str(ground.code).contains("HOLE_RADIUS = %s;" % Tuning.DUG_RADIUS)
