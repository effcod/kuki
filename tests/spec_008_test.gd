extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/008-key-instead-of-iron.md.

const BY_WEB := Vector2(3.05, -5.3)
const CHICKS: Array[String] = ["red", "rainbow"]


func after() -> void:
	GameFixture.forget_save()


func _open(chick: String) -> Game:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % chick)
	return GameFixture.open(data)


func _free_mouse(game: Game) -> void:
	game.chick.position = BY_WEB
	for _i in WebLevel.WEB_CUTS:
		assert_bool((game.level as WebLevel).is_mouse_free()).is_false()
		game.act()
		GameFixture.run(game, Level.CUT_SECONDS + 0.1)
	assert_bool((game.level as WebLevel).is_mouse_free()).is_true()


func _follow_mouse(game: Game) -> void:
	var level := game.level as WebLevel
	for _i in 1800:
		if level.nest_shown:
			return
		# Klíč dá kuřátku hned u pavučiny, cestou nic nenese.
		var carried := &"" if level.key_given else &"key"
		assert_str(String(level.mouse.carrying)).is_equal(String(carried))
		var gap := level.mouse.position - game.chick.position
		game.tick(GameFixture.TICK, gap.normalized() if gap.length() > 1.6 else Vector2.ZERO)


func test_both_chicks_get_the_key_keep_the_sickle_and_the_save_remembers() -> void:
	for chick in CHICKS:
		GameFixture.forget_save()
		var game := _open(chick)
		GameFixture.go_to_second_map(game)
		game.clock.day_seconds = 100000.0
		_free_mouse(game)
		assert_array(game.chick.things).contains_exactly([&"sickle"])
		GameFixture.run(game, 1.5)
		assert_array(game.chick.things).contains_exactly([&"sickle", &"key"])
		assert_str(String(game.chick.icon())).is_equal("key")
		_follow_mouse(game)
		assert_str(String((game.level as WebLevel).mouse.carrying)).is_empty()
		game.chick.position = game.map.places[&"bed"]
		game.act()
		GameFixture.run(game, Game.SLEEP_SECONDS + 0.3)
		var again := _open(chick)
		assert_array(again.chick.things).contains_exactly([&"sickle", &"key"])
		assert_bool((again.level as WebLevel).key_given).is_true()
