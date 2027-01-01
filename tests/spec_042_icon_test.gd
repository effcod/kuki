extends MainButtonSuite
## Co je na tlačítku nakreslené, to se stane, ať kuřátko běhá kdekoli
## (docs/specs/042-main-button.md). Zbytek je ve spec_042_test.gd, vlastní soubor je kvůli délce,
## viz verify.sh.


## Projde každou mapu po půl metru, ve stavu příběhu každého místa z PLACES. Co hra opravdu
## nabídne, musí se na té mapě i zkoušet, ať je to v kódu napsané jakkoli.
func test_every_offer_met_on_the_maps_is_tried() -> void:
	var met: Dictionary[StringName, bool] = {}
	var missing: Array[String] = []
	for place: Array in Offers.PLACES:
		var map: StringName = place[0]
		var name: StringName = place[1]
		_open(map)
		_set_up(name)
		var half := Vector2i(_game.map.half_size * 2.0)
		for x in range(-half.x, half.x + 1):
			for y in range(-half.y, half.y + 1):
				_chick().position = Vector2(x, y) * 0.5
				var offer := _game.context()
				if not offer.is_empty():
					met[offer] = true
					var lack := Offers.missing(map, offer)
					if not lack.is_empty() and not missing.has(lack):
						missing.append(lack)
	assert_array(missing).is_empty()
	# Aby zkouška nehlídala míň, než vypadá.
	assert_int(met.size()).is_greater(12)


## Hráč běhá sem a tam a pořád mačká. Co je na tlačítku nakreslené, to se pokaždé stane.
func test_what_is_drawn_happens_wherever_the_chick_runs() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 42
	var pressed: Dictionary[StringName, int] = {}
	for id in CHICKS:
		for map: StringName in [&"meadow", &"web_meadow", &"wolf_forest", &"bear_forest"]:
			_open(map, id)
			_chick().things = [&"sickle", &"rod", &"whistle"]
			var places: Array[Vector2] = [Vector2(-4.6, 5.4), MEADOW]
			places.append_array(_game.map.places.values())
			for i in 260:
				if i % 13 == 0:
					_chick().brain.stop()
					_put(_game.level.nearest_shore(places[(i / 13) % places.size()]))
				_chick().energy.value = 1.0
				_chick().hearts.refill()
				var way := Vector2.from_angle(random.randf() * TAU)
				for _j in random.randi_range(1, 40):
					_game.tick(TICK, way)
				_main._show_ui(TICK)
				_controls()._process(TICK)
				if _game.is_sleeping() or _game.is_defeated() or _controls().wants_taps:
					continue
				var icon := _controls()._shown_main
				pressed[icon] = pressed.get(icon, 0) + 1
				var wrong := _press_and_see(icon)
				(
					assert_str(wrong)
					. override_failure_message("%s %s: %s" % [id, map, wrong])
					. is_empty()
				)
				var late := "" if icon in [&"jump", &"fly"] else _wait_until_done(icon, way)
				assert_str(late).override_failure_message("%s %s: %s" % [id, map, late]).is_empty()
	# Aby zkouška nehlídala míň, než vypadá.
	assert_array(pressed.keys()).contains([&"jump", &"fly", &"dig", &"push", &"cut", &"rod"])


## Zmáčkne mezerník a vrátí, co se stalo jinak, než slibovala ikona.
func _press_and_see(icon: StringName) -> String:
	var leap := _chick().leap
	var was_flying := leap.is_airborne()
	var was_busy := _chick().brain.is_holding()
	var was_wet := _game.is_in_water() and _game.map.has_current
	_seen.clear()
	_press(KEY_SPACE)
	var actions := _game._actions
	var is_right := false
	if icon in [&"jump", &"fly"]:
		var event := &"jumped" if icon == &"jump" else &"took_off"
		is_right = was_flying or was_wet or _seen.has(event)
		is_right = is_right or (was_busy and actions._pressed == &"jump")
	else:
		is_right = _seen.has(&"whistled") if icon == &"whistle" else actions._doing == icon
		is_right = is_right or actions._pressed == icon
		is_right = is_right and _seen.count(&"jumped") + _seen.count(&"took_off") == 0
	var now := "%s, dělá %s, čeká %s, stalo se %s" % [icon, _doing(), actions._pressed, _seen]
	return "" if is_right else "%s na %s" % [now, _chick().position]


## Vlka je v levelu 4 potřeba, ale píšťalku nabízí hlavní tlačítko jen u klády. Jinde skáče (H437).
func test_whistle_is_on_the_big_button_only_by_the_log() -> void:
	_open(&"bear_forest")
	_set_up(&"tried_log")
	assert_str(String(_controls()._shown_main)).is_equal("whistle")
	for place: StringName in [&"burrow_6", &"burrow_3", &"wolf_from"]:
		_put(_game.map.places[place])
		_step()
		assert_bool(_controls().hints_whistle).is_true()
		assert_str(String(_controls()._shown_main)).override_failure_message(place).is_equal("jump")


## Krok po kroku přes okraj dosahu kmene. Ikona se změní hned a ve stejném kroku platí.
func test_icon_on_the_edge_of_the_log_is_always_true() -> void:
	_open(&"meadow")
	var wood := _game.map.food_logs[0]
	var seen: Array[StringName] = []
	for i in 40:
		_chick().brain.stop()
		_chick().leap.land()
		_put(wood + Vector2(0, 2.1 - i * 0.03), Vector2.UP)
		_step()
		var icon := _controls()._shown_main
		assert_str(String(icon)).is_equal(String(_controls().main_icon()))
		_game.level.food.spots[0].digs = 0
		if not seen.has(icon):
			seen.append(icon)
		assert_str(_press_and_see(icon)).is_empty()
	assert_array(seen).is_equal([&"jump", &"dig"])


## Hrabání zmizí až kousek za místem, kde se objevilo, a po celou tu dobu opravdu hrabe.
func test_digging_does_not_flicker_on_the_edge_of_the_log() -> void:
	_open(&"meadow")
	var wood := _game.map.food_logs[0]
	var edge := wood.y + FoodSpot.RADIUS + FoodSpot.REACH + _chick().data.radius
	var icons: Array[StringName] = []
	for away: float in [0.3, 0.1, -0.05, 0.1, 0.2, 0.3, 0.1]:
		_put(Vector2(wood.x, edge + away), Vector2.UP)
		_step()
		icons.append(_controls()._shown_main)
	assert_array(icons).is_equal([&"jump", &"jump", &"dig", &"dig", &"dig", &"jump", &"jump"])
	for away: float in [-0.05, 0.2]:
		_put(Vector2(wood.x, edge + away), Vector2.UP)
		_step()
	_game.level.food.luck = func() -> float: return 0.0
	_game.level.food.spots[0].digs = 1
	_press(KEY_SPACE)
	_step(1.2)
	assert_array(_seen).contains([&"worm_found"])


## Když se objeví nebo zmizí činnost, ikona povyroste a do třetiny vteřiny je zase klidná.
func test_icon_hops_when_it_changes() -> void:
	_open(&"meadow")
	_put(MEADOW)
	_step(1.0)
	assert_float(_controls()._pop_left).is_equal(0.0)
	for place: Vector2 in [_game.map.food_logs[0] + Vector2(0, 0.95), MEADOW]:
		_put(place)
		_step()
		assert_float(_controls()._pop_left).is_equal(0.3)
		_step(0.35)
		assert_float(_controls()._pop_left).is_equal(0.0)
	# Rozběh ani zastavení ji nerozhopsají, mění se jen skok a let.
	_put(MEADOW, Vector2.RIGHT)
	var icons: Array[StringName] = []
	for is_running: bool in [true, false]:
		_key(KEY_RIGHT, is_running)
		for _i in 45:
			_step()
			assert_float(_controls()._pop_left).is_equal(0.0)
			if not icons.has(_controls()._shown_main):
				icons.append(_controls()._shown_main)
	assert_array(icons).is_equal([&"jump", &"fly"])


## Tlačítka se nikdy nepřekryjí, ani když velké nejvíc povyroste, a nesahají do ukazatelů.
func test_buttons_do_not_touch_each_other_on_any_screen() -> void:
	for screen: Vector2 in [Vector2(1280, 720), Vector2(1600, 720)]:
		var controls: Controls = auto_free(Controls.new())
		controls.size = screen
		controls.offers_peep = true
		var buttons: Array[Vector3] = []
		for button: Array in [
			[controls.main_center(), 74.0 * 1.13],
			[controls.small_center(), 44.0],
			[controls.pet_center(), 46.0],
			[controls.peep_center(), 40.0],
		]:
			var center: Vector2 = button[0]
			var radius: float = button[1]
			for other in buttons:
				var gap := center.distance_to(Vector2(other.x, other.y)) - radius - other.z
				assert_float(gap).override_failure_message("%s %s" % [center, other]).is_greater(
					0.0
				)
			buttons.append(Vector3(center.x, center.y, radius))
			assert_bool(Rect2(Vector2.ZERO, screen).grow(-radius).has_point(center)).is_true()
			assert_float(center.y - radius).is_greater(Hud.BADGE_BOTTOM)
		assert_int(controls.taken().size()).is_equal(4)
