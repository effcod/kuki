extends GdUnitTestSuite
## Od prostředního říznutí drží jen půlka pavučiny (zadání 076). Počet říznutí je v Tuning.WEB_CUTS.

const BY_WEB := Vector2(3.05, -5.3)


func after_test() -> void:
	Game.rocks_dice = func() -> int: return GameFixture.ROCKS_SEED
	GameFixture.forget_save()


func test_half_holds_from_the_middle_cut_and_loading_keeps_its_side() -> void:
	var sides: Array[float] = []
	for number: int in [70, 71]:
		Game.rocks_dice = func() -> int: return number
		var game := GameFixture.new_game()
		GameFixture.go_to_second_map(game)
		game.chick.position = BY_WEB
		var level := game.level as WebLevel
		sides.append(level.loose_side)
		for cuts in range(1, WebLevel.WEB_CUTS):
			game.act()
			GameFixture.run(game, Level.CUT_SECONDS + 0.1)
			assert_bool(level.is_mouse_free()).is_false()
			assert_bool(level.is_web_half()).is_equal(cuts >= WebLevel.WEB_CUTS / 2.0)
			game._save()
			var loaded := GameFixture.load_game().level as WebLevel
			assert_bool(loaded.is_web_half()).is_equal(level.is_web_half())
			assert_float(loaded.loose_side).is_equal(level.loose_side)
		game.act()
		GameFixture.run(game, Level.CUT_SECONDS + 0.1)
		assert_bool(level.is_mouse_free()).is_true()
		assert_bool(level.is_web_half()).is_false()
	assert_array(sides).contains_exactly_in_any_order([-1.0, 1.0])
