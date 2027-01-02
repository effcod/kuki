extends GdUnitTestSuite
## Prázdný důlek po odvaleném kameni zaroste, zadání docs/specs/074-rocks-and-holes.md.

const DAYS := Tuning.HOLE_GONE_AFTER_DAYS

var _game: Game


func before_test() -> void:
	_game = GameFixture.new_game()


func after_test() -> void:
	WormRocks.returns_dice = func() -> float: return 1.0


func after() -> void:
	GameFixture.forget_save()


func _rocks() -> WormRocks:
	return _game.level.rocks


## Odvalí kámen a nechá pod ním, co říká found: nic, nebo snědenou či čekající žížalku.
func _roll(index: int, found: String) -> void:
	_deed(WormRocks.ROLLED % [_rocks()._names[index], 0])
	if not found.is_empty():
		_deed(found % _rocks()._names[index])
	_rocks().restore(_game.chick.deeds)


func _deed(what: String) -> void:
	_game.chick.remember(StringName(what))


## Nový den pro kuřátko, které noc probdělo.
func _morning() -> void:
	var day := _game.clock.day
	_game.clock.time = 1.0 - 0.5 / _game.clock.day_seconds
	GameFixture.run(_game, 1.0)
	assert_int(_game.clock.day).is_equal(day + 1)
	assert_bool(_game.is_sleeping()).is_false()


func _reload() -> void:
	_game._save()
	_game = GameFixture.load_game()


func _deeds_of(rock: String) -> Array[StringName]:
	return _game.chick.deeds.filter(
		func(deed: StringName) -> bool: return deed.begins_with("rock_%s_" % rock)
	)


## Každé ráno je menší, uložením ani načtením se to nezmění. Skutků přitom nepřibývá.
func test_an_empty_hole_is_gone_after_as_many_mornings_as_tuning_says() -> void:
	for found: String in [WormRocks.EMPTY, WormRocks.EATEN]:
		_game = GameFixture.new_game()
		_roll(0, found)
		var left := 1.0
		assert_float(_rocks().hole_left(0)).is_equal(left)
		for _i in DAYS - 1:
			_morning()
			_reload()
			assert_float(_rocks().hole_left(0)).is_between(0.01, left - 0.01)
			assert_int(_deeds_of("0").size()).is_equal(3)
			left = _rocks().hole_left(0)
		# Poslední ráno už by se žížalka neměla kam vrátit.
		WormRocks.returns_dice = func() -> float: return 0.0
		for _i in 3:
			_morning()
			_reload()
			assert_float(_rocks().hole_left(0)).is_equal(0.0)
			assert_bool(_rocks().is_rolled(0)).is_true()
			assert_bool(_rocks().is_worm_out(0)).is_false()
			assert_int(_deeds_of("0").size()).is_equal(2)
			_game.chick.position = _rocks().rocks[0].worm
			assert_int(_rocks().worm_here()).is_equal(-1)
		WormRocks.returns_dice = func() -> float: return 1.0


func test_a_waiting_worm_keeps_the_hole_and_the_days_count_from_eating_it() -> void:
	_roll(0, "")
	for _i in DAYS + 2:
		_morning()
	assert_float(_rocks().hole_left(0)).is_equal(1.0)
	assert_bool(_rocks().is_worm_out(0)).is_true()
	_rocks().eat(0)
	for _i in DAYS - 1:
		_morning()
	assert_float(_rocks().hole_left(0)).is_greater(0.0)
	_morning()
	assert_float(_rocks().hole_left(0)).is_equal(0.0)


## Vrátit se může, jen dokud důlek je. Kdo ji pak sní znovu, má celý počet rán před sebou.
func test_a_returned_worm_opens_the_hole_and_the_days_start_again() -> void:
	if DAYS < 2:
		return
	_roll(0, WormRocks.EATEN)
	for _i in DAYS - 2:
		_morning()
	WormRocks.returns_dice = func() -> float: return 0.0
	_morning()
	assert_bool(_rocks().is_worm_out(0)).is_true()
	assert_float(_rocks().hole_left(0)).is_equal(1.0)
	assert_int(_deeds_of("0").size()).is_equal(1)
	WormRocks.returns_dice = func() -> float: return 1.0
	_rocks().eat(0)
	for _i in DAYS - 1:
		_morning()
	assert_float(_rocks().hole_left(0)).is_greater(0.0)


## Na mapách, kde kuřátko není, i na těch, které tahle hra ještě neotevřela.
func test_holes_grow_over_on_the_other_maps_too() -> void:
	_roll(2, WormRocks.EMPTY)
	_deed(WormRocks.ROLLED % ["bear_forest_3", 1])
	_deed(WormRocks.EMPTY % "bear_forest_3")
	_game.visit(&"web_meadow")
	for _i in DAYS:
		_morning()
	assert_array(_deeds_of("bear_forest_3")).contains_exactly_in_any_order(
		[&"rock_bear_forest_3_rolled_1", StringName(WormRocks.GONE % "bear_forest_3")]
	)
	_game.visit(&"meadow")
	assert_float(_rocks().hole_left(2)).is_equal(0.0)


## Hra uložená s jiným číslem v ladění: co zarostlo, zůstane, a rozdělané nejpozději doroste.
func test_changing_the_number_of_days_does_not_break_a_saved_game() -> void:
	_roll(0, WormRocks.GONE)
	_roll(1, WormRocks.EMPTY)
	_deed(WormRocks.GROWING % ["1", 9])
	_roll(3, WormRocks.EATEN)
	_deed(WormRocks.GROWING % ["3", DAYS])
	for i: int in [0, 1, 3]:
		assert_float(_rocks().hole_left(i)).is_between(0.0, 0.99)
	for _i in maxi(1, DAYS - 9):
		_morning()
	for i: int in [0, 1, 3]:
		assert_float(_rocks().hole_left(i)).is_equal(0.0)
		assert_int(_deeds_of(str(i)).size()).is_equal(2)


## Kdo u důlku stojí vzhůru, vidí ho zarůstat pomalu.
func test_the_picture_does_not_jump() -> void:
	var view: HollowView = auto_free(HollowView.new(_rocks().rocks[0], 1.0))
	add_child(view)
	for wanted: float in [0.5, 0.0]:
		while view.left > wanted:
			var before := view.left
			view.refresh(wanted, GameFixture.TICK)
			assert_float(before - view.left).is_less(0.02)
	assert_bool(view._soil.visible).is_false()
