extends TapWalkSuite
## Zadání docs/specs/049-tap-to-walk.md bez obrazu: kudy kuřátko za ťuknutím jde.
## Čísla jsou schválně napsaná doslova. Náhodné ťukání po mapách je ve spec_049_random_test.gd.


func test_chick_walks_to_the_tapped_place_and_stops() -> void:
	var to := _game.map.door + Vector2(2.0, 1.0)
	_go(to)
	_arrive()
	assert_float(_game.chick.position.distance_to(to)).is_less_equal(0.1)
	assert_bool(_stands_still()).is_true()


func test_chick_goes_around_a_tree() -> void:
	_game.chick.position = Vector2(6, -2)
	_go(Vector2(6, -6))
	_arrive()
	assert_float(_game.chick.position.distance_to(Vector2(6, -6))).is_less_equal(0.1)


func test_where_it_can_not_get_it_stops_as_near_as_possible() -> void:
	_game.chick.position = Vector2(6, -2)
	# Doprostřed stromu.
	_go(Vector2(6, -4))
	_arrive()
	assert_float(_game.chick.position.distance_to(Vector2(6, -4))).is_less(1.5)
	assert_bool(_stands_still()).is_true()


func test_place_behind_the_lake_leads_to_the_shore() -> void:
	_open(&"web_meadow")
	_game.chick.position = Vector2(6, 0)
	_go(Vector2(20, 0))
	_arrive()
	assert_float(_game.chick.position.x).is_between(9.0, 10.5)
	assert_bool(_game.map.is_dry(_game.chick.position, _game.chick.data.radius)).is_true()
	assert_bool(_stands_still()).is_true()


func test_straight_row_of_pads_leads_over_the_lake_and_back() -> void:
	_open(&"web_meadow")
	_game.level.song.verses = 3
	_game.chick.position = Vector2(6, 0)
	for to: Vector2 in [Vector2(20, 0), Vector2(6, 0)]:
		_go(to)
		_arrive()
		assert_float(_game.chick.position.distance_to(to)).is_less_equal(0.1)


## Za šera s poslední energií dělá kuřátko krátké kroky a roh cesty nesmí uříznout, sklouzlo by
## z leknínu jinam.
func test_tired_chick_leaves_the_pads_at_dusk() -> void:
	_open(&"web_meadow")
	_game.level.song.verses = 3
	_game.clock.time = DayClock.DUSK + 0.01
	for x: float in [10.0, 10.25, 10.5]:
		for y: float in [-3.6, -3.0, -2.4, -1.8, -1.2]:
			_game._walk.put(Vector2(16.87, 0.06))
			_game.chick.energy.value = 0.0
			_go(Vector2(x, y))
			while _game.is_going:
				_game.chick.energy.value = 0.0
				_game.tick(GameFixture.TICK)
			var rest := _game.chick.position.distance_to(Vector2(x, y))
			assert_float(rest).override_failure_message("%.2f, %.2f" % [x, y]).is_less(0.8)


## V těžší hře jsou mezi lekníny mezery, dál se jen skáče. Kuřátko dojde na kraj prvního.
func test_pads_with_gaps_lead_only_to_the_first_one() -> void:
	_open(&"web_meadow", &"red")
	_game.level.song.verses = 3
	_game.chick.position = Vector2(6, 0)
	_go(Vector2(20, 0))
	_arrive()
	assert_float(_game.chick.position.distance_to(Vector2(10.75, 0.05))).is_less(0.8)
	assert_bool(_stands_still()).is_true()
	assert_bool(_game.is_in_water()).is_false()


func test_chick_does_not_cross_to_another_map_on_the_way() -> void:
	_open(&"wolf_forest")
	var here := _game.map
	# Rovně by to bylo přes přechod, zabírá celou šířku cesty.
	_game.chick.position = Vector2(-18.9, -2.0)
	_go(Vector2(-18.9, 3.1))
	_arrive()
	assert_bool(_game.map == here).is_true()
	assert_float(_game.chick.position.distance_to(Vector2(-18.9, 3.1))).is_less(0.6)


func test_chick_walks_into_the_house_and_out_without_going_to_sleep() -> void:
	_game.chick.position = Vector2(-3, 1)
	_go(GameFixture.nest(_game))
	_arrive()
	assert_float(_game.chick.position.distance_to(GameFixture.nest(_game))).is_less_equal(0.1)
	GameFixture.run(_game, 1.0)
	assert_bool(_game.is_sleeping()).is_false()
	_go(Vector2(-3, 1))
	_arrive()
	assert_float(_game.chick.position.distance_to(Vector2(-3, 1))).is_less_equal(0.1)


## Stejně rychle a stejně draze jako s joystickem, i za šera a po špičkách u medvěda.
func test_tapped_walk_is_as_fast_and_tiring_as_the_joystick() -> void:
	for place: String in ["day", "dusk", "bear"]:
		var walked: Array[float] = []
		var spent: Array[float] = []
		for is_tapped: bool in [false, true]:
			_open(&"bear_forest" if place == "bear" else &"meadow")
			if place == "bear":
				_bear()
			if place == "dusk":
				_game.clock.time = DayClock.DUSK + 0.01
			_game.chick.position = Vector2(-5, 0.6) if place == "bear" else Vector2(-3, 1)
			_game.tick(GameFixture.TICK)
			var from := _game.chick.position
			var energy := _game.chick.energy.value
			if is_tapped:
				_go(from + Vector2.LEFT * 4.0 if place == "bear" else from + Vector2.RIGHT * 4.0)
			var way := Vector2.LEFT if place == "bear" else Vector2.RIGHT
			GameFixture.run(_game, 1.0, Vector2.ZERO if is_tapped else way)
			walked.append(_game.chick.position.distance_to(from))
			spent.append(energy - _game.chick.energy.value)
		assert_float(walked[1]).override_failure_message(place).is_equal_approx(walked[0], 0.02)
		assert_float(spent[1]).override_failure_message(place).is_equal_approx(spent[0], 0.0005)


func test_way_leads_around_the_sleeping_bear_but_a_tap_on_him_leads_to_him() -> void:
	_open(&"bear_forest")
	var bear := _bear()
	_game.chick.position = Vector2(-5, -1.3)
	_go(Vector2(5, -1.3))
	assert_float(_arrive(bear.character.position)).is_greater(2.9)
	assert_float(_game.chick.position.distance_to(Vector2(5, -1.3))).is_less_equal(0.1)
	_go(bear.character.position)
	_arrive()
	assert_float(_game.chick.position.distance_to(bear.character.position)).is_less(2.0)


func test_way_leads_around_the_sleeping_spider() -> void:
	_open(&"web_meadow")
	var level := _game.level as WebLevel
	level.repair.phase = &"asleep"
	_game.chick.position = Vector2(4.6, -5)
	assert_array(NextStep.foes(level, _game.chick)).is_not_empty()
	_go(Vector2(8, -1.6))
	assert_float(_arrive(Vector2(8, -5))).is_greater(2.6)
