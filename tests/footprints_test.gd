extends AdviceViewSuite
## Zářící stopy na zemi, které při radě ukazují směr (docs/specs/053-glowing-footprints.md).


## Šikmo i shora musí být znát, kam míří: prsty jsou na obrazovce od patky tím směrem.
func test_footprint_shows_its_direction_in_all_sixteen_ways() -> void:
	_open_wide(1280)
	_play(0.5)
	var from := _game.chick.position
	for i in 16:
		var way := Vector2.from_angle(TAU * i / 16.0)
		_lead(from, way * 9.0)
		var prints := _prints()
		assert_int(prints.size()).is_equal(3)
		for step in prints:
			var heel := _main._camera.unproject_position(step.position)
			var toes := _main._camera.unproject_position(step.position + step.basis.y * 0.4)
			var there := step.position + Vector3(way.x, 0.0, way.y) * 0.4
			var wanted := heel.direction_to(_main._camera.unproject_position(there))
			var aim := heel.direction_to(toes).dot(wanted)
			assert_float(aim).override_failure_message("směr %d: %f" % [i, aim]).is_greater(0.95)


## Svítí pořád všechny tři, jen každá chvíli víc a chvíli míň. Rozzařují se směrem od kuřátka.
func test_footprints_pulse_and_never_go_out() -> void:
	_run(0.1)
	_lead(_game.chick.position, Vector2(9.0, 0.0))
	var brightest: Array[float] = [0.0, 0.0, 0.0]
	var when: Array[int] = [0, 0, 0]
	var dimmest := 1.0
	for tick in roundi(1.5 / TICK):
		_view.refresh(TICK, false)
		for i in 3:
			var shine := _view._prints[i].modulate.b
			dimmest = minf(dimmest, shine)
			assert_float(_view._prints[i].modulate.a).is_greater(0.85)
			if shine > brightest[i]:
				brightest[i] = shine
				when[i] = tick
	assert_float(dimmest).is_less(0.75)
	for i in 3:
		assert_float(brightest[i]).is_greater(0.97)
		var later := posmod(when[(i + 1) % 3] - when[i], roundi(1.5 / TICK)) * TICK
		assert_float(later).is_equal_approx(0.3 if i < 2 else 0.9, 0.08)


## Kdo stojí kousek před cílem a tlačítko ještě nemá, vidí aspoň jednu stopu tím směrem.
func test_short_way_still_has_a_footprint() -> void:
	_run(0.1)
	for length: float in [0.3, 0.8, 1.3]:
		var from := _game.chick.position
		_lead(from, Vector2(length, 0))
		assert_int(_prints().size()).is_equal(1)
		assert_float(_heading(_prints()[0]).x).is_greater(0.9)
		assert_float(_prints()[0].position.x).is_greater(from.x + 0.8)
		assert_bool(_prints()[0].no_depth_test).is_true()
		# Kdo tlačítko už má, nikam jít nemusí.
		_lead(from, Vector2(length, 0), true)
		assert_array(_prints()).is_empty()


## Cíl za zády kuřátka: stopy nejsou za jeho tělem ani za bublinou, a to na žádné vzdálenosti.
func test_chick_and_its_bubble_never_hide_the_whole_way() -> void:
	for width: int in [1280, 1600]:
		_open_wide(width)
		_game.chick.position = Vector2(-3, 5)
		_main._camera.jump_to(_game.chick.position)
		_wait_for_advice()
		_play(1.0)
		assert_bool(_main._chick_icon.visible).is_true()
		var bubble := _main._chick_icon.area()
		var feet := _main._camera.unproject_position(_main._chick.position)
		var body := Rect2(feet - Vector2(40, 110), Vector2(80, 115))
		for tenths in range(3, 80):
			for aside: float in [-0.4, 0.0, 0.4]:
				_lead(_game.chick.position, Vector2(aside, -tenths / 10.0))
				var seen := 0
				for step in _prints():
					var at := _main._camera.unproject_position(step.position)
					seen += int(not bubble.has_point(at) and not body.has_point(at))
				var note := "%d dm nahoru, %.1f stranou" % [tenths, aside]
				assert_int(seen).override_failure_message(note).is_greater(0)


## Dlouhá cesta zůstane na zemi, stromy i zvířata jsou před ní. Krátká je vidět vždycky.
func test_long_way_lies_behind_trees_and_animals() -> void:
	_run(0.1)
	for length: float in [2.4, 3.8, 5.0, 6.0]:
		_lead(_game.chick.position, Vector2(length, 0))
		for step in _view._prints:
			assert_bool(step.no_depth_test).is_equal(length < 4.6)


## Kdo po stopách jde, má před sebou pořád nejvýš tři a ty, ke kterým došel, zhasnou.
func test_footprints_stay_ahead_of_the_walking_chick() -> void:
	_run(0.1)
	var from := _game.chick.position
	_lead(from, Vector2(12.0, 0.0))
	for tick in roundi(4.0 / TICK):
		_view.walker.x += 2.5 * TICK
		_view.refresh(TICK, false)
		var prints := _prints()
		assert_int(prints.size()).is_between(1, 3)
		assert_float(prints[-1].position.x).is_greater(_view.walker.x)
	assert_float(_prints()[-1].position.x).is_greater(from.x + 11.0)


## Kolik stop svítí před kuřátkem, které jde doprava. Měří se každé půl vteřiny.
func _ahead_of_walker(turn: float, aside: float, thrown_from: Vector2) -> Array[int]:
	var from := Vector2(-9.0, 5.0)
	_view.lead(
		PackedVector2Array([from, from + Vector2(17.0, 0.0)]), _main._meadow, false, thrown_from
	)
	var counts: Array[int] = []
	for tick in range(1, roundi(4.5 / TICK) + 1):
		var gone := tick * TICK * 2.8
		_view.walker = from + Vector2(gone, -minf(aside, gone) - gone * tan(turn))
		_view.refresh(TICK, false)
		if tick % roundi(0.5 / TICK) == 0:
			var is_ahead := func(step: Sprite3D) -> bool:
				return step.visible and step.position.x > _view.walker.x
			counts.append(_view._prints.filter(is_ahead).size())
	return counts


## Dítě nejde přesně po stopách a na klávesnici má jen osm směrů. Kdo stopu mine, vidí další.
func test_footprints_stay_ahead_of_who_walks_beside_them() -> void:
	_run(0.1)
	for aside: float in [0.0, 0.7, -0.7, 1.2]:
		var counts := _ahead_of_walker(0.0, aside, Vector2.INF)
		assert_int(counts.min()).override_failure_message("%.1f %s" % [aside, counts]).is_greater(0)
	for degrees: float in [15.0, -15.0]:
		var counts := _ahead_of_walker(deg_to_rad(degrees), 0.0, Vector2.INF)
		assert_int(counts.min()).override_failure_message("%.0f %s" % [degrees, counts]).is_greater(
			0
		)


## Na louce letí nejdřív oříšek. Kdo při radě už jde, nesmí vlnu předběhnout.
func test_footprints_stay_ahead_of_who_walks_before_the_acorn_lands() -> void:
	_run(0.1)
	var counts := _ahead_of_walker(0.0, 0.0, Vector2(5.0, -5.0))
	assert_int(counts.min()).override_failure_message(str(counts)).is_greater(0)
	assert_int(counts[2]).override_failure_message(str(counts)).is_equal(3)


## Přes vodu vede cesta po leknínech a stopa nesvítí na hladině mezi nimi.
func test_footprints_over_the_lake_lie_on_the_pads() -> void:
	_game.chick.things.append(&"sickle")
	_game.visit(&"web_meadow")
	_main._show_map()
	var pads := _game.map.pads
	var row := PackedVector2Array([Vector2(8.0, 0.0)])
	for i in range(6, 12):
		row.append(Vector2(pads[i].x, pads[i].y))
	var over_water := 0
	for start in row.size() - 1:
		_view.lead(row.slice(start), _main._meadow)
		assert_int(_view._spots.size()).is_greater(0)
		for spot in _view._spots:
			if not _game.map.is_dry(spot, 0.0):
				over_water += 1
				var is_on_pad := func(pad: Vector3) -> bool:
					return spot.distance_to(Vector2(pad.x, pad.y)) < 0.7
				assert_bool(Array(pads).any(is_on_pad)).is_true()
	assert_int(over_water).is_greater(5)


## První rada po instalaci by hru na chvíli zasekla. Všechno z ní se proto poprvé nakreslí ve tmě
## s první mapou a než se rozední, zase zmizí.
func test_everything_from_the_advice_is_drawn_in_the_dark_first() -> void:
	WorldView._drawn.clear()
	Passage.is_instant = false
	_main.free()
	_open(self)
	_view = null
	var seen: Dictionary[String, bool] = {}
	for _i in 2000:
		if not _main._passage.is_building():
			break
		_main._process(TICK)
		_view = _main._way_view
		if _view == null:
			continue
		for part: String in ["_ring", "_firefly", "_acorn"]:
			var thing: Node3D = _view.get(part)
			if thing.visible:
				seen[part] = true
		for step in _view._prints:
			if step.visible:
				seen["přes" if step.no_depth_test else "na zemi"] = true
		OS.delay_msec(2)
	Passage.is_instant = true
	assert_array(seen.keys()).contains(["_ring", "_firefly", "_acorn", "přes", "na zemi"])
	assert_float(_main._passage.shade).is_equal(1.0)
	assert_array(_prints()).is_empty()
	for part: Node3D in [_view._ring, _view._firefly, _view._acorn]:
		assert_bool(part.visible).is_false()


## Za šera a v přítmí lesa svítí stopy nad vrstvou, která všechno ztmaví. Ve dne není potřeba.
func test_footprints_glow_above_the_dusk() -> void:
	for hour: float in [0.3, 0.76]:
		_game.clock.time = hour
		_run(0.1)
		_lead(_game.chick.position, Vector2(9.0, 0.0))
		_main._show_lights()
		assert_bool(_view._glow.visible).is_equal(hour > 0.5)
	assert_int(_view._glow.get_child_count()).is_equal(3)
	for shine: Polygon2D in _view._glow.get_children():
		assert_float(shine.modulate.a).is_greater(0.6)
	# Ve stejné vrstvě je navrchu to, co je ve scéně později.
	assert_int(_view._glow.layer).is_equal(_main._daylight.layer)
	assert_int(_view.get_index()).is_greater(_main._daylight.get_index())
	_view.refresh(AdviceView.LASTS, false)
	_main._show_lights()
	assert_bool(_view._glow.visible).is_false()


## Kamera při chůzi jede za kuřátkem. Záře leží přesně na stopě, ne o snímek vedle.
func test_glow_stays_on_the_footprint_while_the_camera_moves() -> void:
	_open_wide(1280)
	_play(0.5)
	_game.clock.time = 0.72
	_lead(_game.chick.position, Vector2(9.0, 0.0))
	_game.advice.step = NextStep.find(_game.level, _game.chick, _game.wolf)
	_main._camera.position.x += 3.0
	_play(TICK)
	assert_bool(_view._glow.visible).is_true()
	for i in 3:
		var middle := _main._camera.unproject_position(_view._prints[i].position)
		var shine: Polygon2D = _view._glow.get_child(i)
		var sum := Vector2.ZERO
		for corner in shine.polygon:
			sum += corner / 4.0
		assert_float(sum.distance_to(middle)).is_less(2.0)


## Medvědí les je v přítmí i ve dne.
func test_footprints_glow_in_the_gloomy_forest() -> void:
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	_main._show_map()
	_run(0.1)
	_lead(_game.chick.position, Vector2(5.0, 0.0))
	_main._show_lights()
	assert_bool(_view._glow.visible).is_true()
