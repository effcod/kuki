extends GdUnitTestSuite
## Vajíčko, které prasklo samo: kuřátko má první ráno hlad (H250, H251).

const TICK := GameFixture.TICK

var _game: Game


func before_test() -> void:
	_game = GameFixture.new_game()
	_game.hatch()


func after_test() -> void:
	Main._paused.clear()
	Main.chosen = &"red"
	GameFixture.forget_save()


## Dohraje líhnutí a po cestě ťukne tolikrát, kolikrát má. Zbylé praskliny přibudou samy.
func _hatch(taps: int) -> void:
	while _game.hatching:
		if _game.hatching.wants_taps() and _game.hatching.taps < taps:
			_game.act()
		_game.tick(TICK)


func test_egg_that_cracked_by_itself_means_a_hungry_morning() -> void:
	for chick: StringName in Main.SAVES:
		for taps: int in [0, 2, 3]:
			GameFixture.forget_save()
			var data: CharacterData = load(Main.CHICK % chick)
			_game = Game.new(data, SaveFile.new(GameFixture.save_path()))
			_game.hatch()
			_hatch(taps)
			var expected := Energy.FULL if taps == 3 else 0.3
			assert_float(_game.chick.energy.value).is_equal_approx(expected, 0.001)
			assert_int(_game.clock.day).is_equal(1)
			# Uloženo je totéž, zavřená hra o hlad nepřijde.
			var saved := GameFixture.load_game()
			assert_float(saved.chick.energy.value).is_equal_approx(expected, 0.001)


func test_skipped_story_never_means_hunger() -> void:
	_game.hatching.skip()
	_hatch(0)
	assert_float(_game.chick.energy.value).is_equal(Energy.FULL)
	# Ani když už se vajíčko samo otevřelo.
	_game = GameFixture.new_game()
	_game.hatch()
	while not _game.hatching.has_reached(&"call"):
		_game.tick(TICK)
	_game.hatching.skip()
	_hatch(0)
	assert_float(_game.chick.energy.value).is_equal(Energy.FULL)


## Ťukání do vajíčka, které se ještě neklube, praskliny nedělá, a tak ani nepomáhá.
func test_tapping_too_early_does_not_count() -> void:
	_game.act()
	_game.act()
	assert_int(_game.hatching.taps).is_equal(0)


func test_hungry_chick_asks_for_food_and_easily_gets_it() -> void:
	for soil in _game.map.soils.size():
		_game = GameFixture.new_game()
		_game.hatch()
		_hatch(0)
		_game.tick(TICK)
		assert_str(String(_game.chick.icon())).is_equal("worm")
		assert_bool(GameFixture.walk_to(_game, _game.map.soil_center(soil))).is_true()
		# Ke třem záhonům ze čtyř dojde dřív, než píská hlady. K nejvzdálenějšímu dojde také.
		var is_far := _game.map.door.distance_to(_game.map.soil_center(soil)) > 10.0
		var least := 0.05 if is_far else Hunger.STARVES_BELOW
		assert_float(_game.chick.energy.value).is_greater(least)
		var before := _game.chick.energy.value
		_game.act()
		GameFixture.run(_game, 4.0)
		assert_float(_game.chick.energy.value).is_greater(before)


## Odchod do menu uprostřed úvodu nic nezmění: ani ťuknutí se neztratí, ani hlad nezmizí.
func test_leaving_to_menu_does_not_change_the_morning() -> void:
	for taps: int in [0, 3]:
		Main._paused.clear()
		GameFixture.forget_save()
		var main := _open_main()
		_game = main.game
		while not _game.hatching.has_reached(&"call"):
			if _game.hatching.wants_taps() and _game.hatching.taps < taps:
				_game.act()
			_game.tick(TICK)
		main.leave_to_menu()
		_game = _open_main().game
		assert_object(_game.hatching).is_not_null()
		_hatch(taps)
		var expected := Energy.FULL if taps == 3 else 0.3
		assert_float(_game.chick.energy.value).is_equal_approx(expected, 0.001)


func _open_main() -> Main:
	var main: Main = auto_free((load("res://world/main.tscn") as PackedScene).instantiate())
	main.save_path = GameFixture.save_path()
	main.saves_to_disk = true
	main.opens_menu = false
	add_child(main)
	main.set_process(false)
	GameFixture.keep_assets()
	return main
