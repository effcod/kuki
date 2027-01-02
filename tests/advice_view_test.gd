extends AdviceViewSuite
## Co z rady hráč uvidí ve skutečné scéně bez okna (docs/specs/045-advice.md): stopy, kruh
## u cíle, oříšek nebo světluška, ikona v bublině a pulzující tlačítko.

const BY_THE_POND := Vector2(6.8, 2.3)


func test_three_footprints_lead_from_the_chick_towards_the_step() -> void:
	assert_array(_prints()).is_empty()
	_wait_for_advice()
	_run(3.0)
	var prints := _prints()
	assert_int(prints.size()).is_equal(3)
	var way := _game.advice.way
	var at := _game.chick.position
	assert_float(_ground(prints[0]).distance_to(at)).is_less(1.5)
	assert_float(_ground(prints[2]).distance_to(at)).is_less(4.0)
	for step in prints:
		assert_float(_heading(step).dot(way[0].direction_to(way[1]))).is_greater(0.9)
		assert_float(_ground(step).distance_to(at)).is_greater(1.0)
	assert_bool(_view._ring.visible).is_true()
	assert_vector(_ground(_view._ring)).is_equal_approx(_game.advice.step.place, Vector2(0.3, 0.3))


func test_acorn_flies_from_the_squirrel_and_stays_until_the_step_is_done() -> void:
	_wait_for_advice()
	_run(0.1)
	assert_bool(_view._acorn.visible).is_true()
	assert_bool(_view._firefly.visible).is_false()
	assert_float(_ground(_view._acorn).distance_to(_game.map.tree)).is_less(4.0)
	_run(12.0)
	assert_array(_prints()).is_empty()
	var place := _game.advice.step.place
	assert_bool(_view._acorn.visible).is_true()
	assert_vector(_ground(_view._acorn)).is_equal_approx(place, Vector2(0.3, 0.3))
	_game.meadow.water.cups += 1
	_run(1.0)
	assert_bool(_view._acorn.visible).is_false()


func test_firefly_shows_the_way_in_other_levels_and_leaves_with_the_footprints() -> void:
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	_main._show_map()
	_wait_for_advice()
	_run(1.0)
	assert_bool(_view._firefly.visible).is_true()
	assert_bool(_view._acorn.visible).is_false()
	assert_int(_prints().size()).is_greater(1)
	_run(AdviceView.LASTS)
	assert_bool(_view._firefly.visible).is_false()
	assert_array(_prints()).is_empty()


## Esc na úvodní obrazovku a zpátky: stopy, kruh i oříšek jsou tam, kde by byly bez odchodu.
func test_advice_goes_on_after_a_visit_to_the_menu() -> void:
	_wait_for_advice()
	for waits: float in [2.5, 8.0]:
		_run(waits)
		var prints := _prints().size()
		assert_bool(prints == 0).is_equal(waits == 8.0)
		var acorn := _view._acorn.position
		_leave_and_come_back()
		assert_object(_game.advice.step).is_not_null()
		assert_int(_prints().size()).is_equal(prints)
		assert_bool(_view._acorn.visible).is_true()
		assert_vector(_view._acorn.position).is_equal_approx(acorn, Vector3.ONE * 0.3)
	_game.meadow.water.cups += 1
	_run(1.0)
	_leave_and_come_back()
	assert_bool(_view._acorn.visible).is_false()


func _leave_and_come_back() -> void:
	_main.opens_menu = false
	_main.leave_to_menu()
	_main.free()
	_open(self)
	_main._process(TICK)


func test_nothing_from_the_advice_stays_on_another_map() -> void:
	_wait_for_advice()
	_run(1.0)
	assert_int(_prints().size()).is_greater(0)
	BearLevel.prepare(_game.chick)
	_game.visit(&"bear_forest")
	_main._show_map()
	assert_array(_prints()).is_empty()
	assert_bool(_view._acorn.visible).is_false()
	assert_bool(_view._ring.visible).is_false()


## Kdo už u cíle stojí a neví, co dělat, tomu pulzuje tlačítko.
func test_button_beats_when_the_chick_stands_at_the_step() -> void:
	_game.chick.position = BY_THE_POND
	_run(1.0)
	assert_str(String(_main._controls.action_icon)).is_equal("drink")
	assert_bool(_main._controls.hints_action).is_false()
	_wait_for_advice()
	_run(0.1)
	assert_bool(_main._controls.hints_action).is_true()
	assert_bool(_main._controls.is_main_hinted()).is_true()
	_run(1.0, Vector2(-1, -1))
	assert_bool(_main._controls.hints_action).is_false()


func test_chick_stretches_towards_the_step() -> void:
	_run(1.0)
	var calm: float = _main._chick._wanted_pose(0.2).get(&"lean", 0.0)
	_wait_for_advice()
	var showing: float = _main._chick._wanted_pose(0.2).get(&"lean", 0.0)
	assert_float(showing).is_greater(calm + 0.1)


## Zdálky rada vede dál, ale ne kolem medvěda, který nespí.
func test_no_footprint_leads_by_the_bear_who_is_awake() -> void:
	BearLevel.prepare(_game.chick)
	_game.chick.remember(FamilyFeather.FOUND)
	_game.visit(&"bear_forest")
	_main._show_map()
	var bear := (_game.level as BearLevel).bear
	_game.chick.position = bear.character.position + Vector2(-11, 0)
	_wait_for_advice()
	bear.settle()
	_run(2.4)
	var asleep := _near(bear)
	assert_int(asleep).is_greater(0)
	bear._enter(&"watching")
	bear._until_change = 1.0
	_run(0.1)
	assert_object(_game.advice.step).is_not_null()
	assert_int(_near(bear)).is_equal(0)
	_game.chick.position = bear.character.position + Vector2(-7, 0)
	_run(0.1)
	assert_bool(_view.is_leading()).is_false()


func _near(bear: Bear) -> int:
	var near := 0
	for step in _prints():
		var gap := _ground(step).distance_to(bear.character.position)
		near += int(gap <= BearLevel.BEAR_WORRIES_AT)
	return near


## Kdo po vylíhnutí jen stojí, vidí nápovědu, čím se chodí, a k ní radu, kam. Nesmí se překrýt.
func test_advice_does_not_cover_the_hint_how_to_walk() -> void:
	for width: int in [1280, 1600]:
		_open_wide(width)
		_game.chick.position = GameFixture.nest(_game)
		_main._camera.jump_to(_game.chick.position)
		_game.chick.remember(Progress.NOT_WALKED)
		for _i in roundi(35.0 / TICK):
			if _game.advice.step == null:
				_main._process(TICK)
		assert_bool(_main._walk_hint.is_wanted).is_true()
		var hint := _main._walk_hint.area()
		assert_float(hint.position.y).is_greater(300.0)
		var most := 0
		for _i in roundi(AdviceView.LASTS / 0.2):
			for _j in 6:
				_main._process(TICK)
			var prints := _prints()
			most = maxi(most, prints.size())
			for step in prints:
				for corner: Vector2 in [Vector2.ONE, Vector2(-1, 1), Vector2(1, -1), -Vector2.ONE]:
					var edge := corner * AdviceView.WIDTH * 0.4
					_check_outside(hint, step.to_global(Vector3(edge.x, edge.y, 0.0)))
			_check_outside(hint, _view._acorn.position)
		assert_int(most).is_equal(3)
		assert_bool(_main._chick_icon.area().intersects(hint)).is_false()


## Kdo něco chce a není vidět, má u okraje svou šipku. Když vede rada, je na obrazovce jen ta její,
## na louce ani jinde nevede každá jinam.
func test_only_the_advice_points_while_it_leads() -> void:
	var from: Dictionary[StringName, Vector2] = {
		&"meadow": Vector2(-9, 5), &"wolf_forest": Vector2(-8.5, -4)
	}
	for width: int in [1280, 1600]:
		for map in from:
			_open_wide(width)
			if map != &"meadow":
				_game.visit(map)
				_main._show_map()
			_game.chick.position = from[map]
			_main._camera.jump_to(from[map])
			_play(5.0)
			assert_int(_edge_bubbles()).is_equal(1)
			for _i in roundi(35.0 / TICK):
				if not _view.is_leading():
					_main._process(TICK)
			_play(0.5)
			assert_bool(_view.is_leading()).is_true()
			while _view.is_leading():
				assert_int(_edge_bubbles()).is_equal(0)
				_main._process(TICK)
			assert_object(_game.advice.step).is_not_null()
			_play(0.5)
			assert_int(_edge_bubbles()).is_equal(1)


func test_animal_points_again_as_soon_as_the_step_is_done() -> void:
	_open_wide(1280)
	_game.chick.position = Vector2(-9, 5)
	_main._camera.jump_to(_game.chick.position)
	for _i in roundi(35.0 / TICK):
		if not _view.is_leading():
			_main._process(TICK)
	_play(0.5)
	assert_int(_edge_bubbles()).is_equal(0)
	_game.chick.carrying = &"water"
	_play(1.5)
	assert_bool(_view.is_leading()).is_false()
	assert_int(_edge_bubbles()).is_equal(1)


func _edge_bubbles() -> int:
	var count := 0
	for icon: HeadIcon in _main._animal_icons.get_children():
		count += int(icon.is_pointing())
	return count


func _check_outside(hint: Rect2, place: Vector3) -> void:
	var there := _main._camera.unproject_position(place)
	assert_bool(hint.has_point(there)).override_failure_message(str(there)).is_false()
