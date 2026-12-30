extends GdUnitTestSuite
## Řádky tabulky ze zadání docs/specs/008-key-instead-of-iron.md.

const BY_WEB := Vector2(3.05, -5.3)
const CHICKS: Array[String] = ["red", "rainbow"]


func after() -> void:
	GameFixture.forget_save()


func _open(chick: String) -> Game:
	var data: CharacterData = load("res://content/chicks/%s/chick.tres" % chick)
	return Game.new(data, SaveFile.new(GameFixture.save_path()))


func _free_mouse(game: Game) -> void:
	game.chick.position = BY_WEB
	for _i in 3:
		assert_bool((game.level as WebLevel).is_mouse_free()).is_false()
		game.act()
		GameFixture.run(game, Level.CUT_SECONDS + 0.1)
	assert_bool((game.level as WebLevel).is_mouse_free()).is_true()


func _follow_mouse(game: Game) -> void:
	var level := game.level as WebLevel
	for _i in 1800:
		if level.key_given:
			return
		# Klíč má myška až od hnízda, cestou nic nenese.
		var carried := &"key" if level.nest_shown else &""
		assert_str(String(level.mouse.carrying)).is_equal(String(carried))
		var gap := level.mouse.position - game.chick.position
		game.tick(GameFixture.TICK, gap.normalized() if gap.length() > 1.6 else Vector2.ZERO)


## Uložená hra z verze 6, ve které je myška už volná.
func _old_save(iron_given: bool, things: Array[String]) -> SaveData:
	var source := SaveData.new().to_dictionary()
	source.erase("key_given")
	source.merge(
		{
			"version": 6,
			"sickle_taken": true,
			"meadow_cuts": 3,
			"web_cuts": 3,
			"nest_shown": iron_given,
			"iron_given": iron_given,
			"things": things
		},
		true
	)
	return SaveData.from_dictionary(source)


func test_both_chicks_get_the_key_keep_the_sickle_and_the_save_remembers() -> void:
	for chick in CHICKS:
		GameFixture.forget_save()
		var game := _open(chick)
		GameFixture.go_to_second_map(game)
		game.clock.day_seconds = 100000.0
		_free_mouse(game)
		assert_array(game.chick.things).contains_exactly([&"sickle"])
		_follow_mouse(game)
		assert_array(game.chick.things).contains_exactly([&"sickle", &"key"])
		assert_str(String(game.chick.icon())).is_equal("key")
		assert_str(String((game.level as WebLevel).mouse.carrying)).is_empty()
		GameFixture.run(game, 3.5)
		game.chick.position = game.map.places[&"bed"]
		game.act()
		GameFixture.run(game, Game.SLEEP_SECONDS + 0.3)
		var again := _open(chick)
		assert_array(again.chick.things).contains_exactly([&"sickle", &"key"])
		assert_bool((again.level as WebLevel).key_given).is_true()


func test_older_save_changes_iron_to_a_key_and_returns_the_sickle() -> void:
	var data := _old_save(true, ["iron"])
	assert_array(data.things).contains_exactly([&"sickle", &"key"])
	assert_bool(data.key_given).is_true()


func test_older_save_with_a_running_mouse_still_leads_to_the_key() -> void:
	var data := _old_save(false, [])
	assert_array(data.things).contains_exactly([&"sickle"])
	assert_bool(data.key_given).is_false()
	GameFixture.forget_save()
	SaveFile.new(GameFixture.save_path()).write(data)
	var game := _open("red")
	game.chick.position = game.map.gates[0].place
	game.tick(GameFixture.TICK)
	game.clock.day_seconds = 100000.0
	_follow_mouse(game)
	assert_array(game.chick.things).contains_exactly([&"sickle", &"key"])


func test_older_save_from_before_the_web_is_left_alone() -> void:
	var source := SaveData.new().to_dictionary()
	source["version"] = 6
	assert_array(SaveData.from_dictionary(source).things).is_empty()
