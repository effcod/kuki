extends GdUnitTestSuite
## Snazší lekníny v lehčí hře (docs/specs/048-easier-pads.md): nepřesný hráč a skutečná scéna.
## Jednotlivá pravidla jsou ve spec_048_test.gd.

const CHICKS: Array[StringName] = [&"red", &"rainbow"]


func after() -> void:
	GameFixture.forget_save()


## Dvacet čtyři dětí, které skáčou, kdy je napadne: do stran a zpátky, z rozběhu, bez směru
## i mačkáním.
## Obě kuřátka, oba břehy, písnička v každé podobě, i trénované, unavené, s kamarádem a přes noc.
func test_clumsy_players_never_lose_a_verse_or_end_ashore() -> void:
	var falls := 0
	for number in 24:
		var bot := StoryBot.new()
		GameFixture.forget_save()
		bot.open(CHICKS[number % 2], DifficultyData.EASY, GameFixture.save_path())
		@warning_ignore("integer_division")
		var verses := number / 2 % 4
		LakeMoves.start(bot, verses, 1 if verses == 3 and number % 3 == 0 else 0)
		var watch := LakeWatch.new(bot, number)
		_have_a_habit(bot.game, number)
		var moves := LakeMoves.new(bot, number)
		for i in 40:
			moves.play()
			if bot.where() != &"web_meadow":
				LakeMoves.start(bot, 3, 1)
			if i == 20 and number % 7 == 0:
				bot.game.clock.time = DayClock.NIGHT
				bot.game.chick.energy.value = StoryBot.TIRED
				bot.wait(Night.DOZES_AFTER + 0.5)
		falls += watch.falls_from_pads
		assert_str(watch.trouble).is_empty()
		assert_str(bot.trouble).is_empty()
	assert_int(falls).is_greater(100)


func _have_a_habit(game: Game, number: int) -> void:
	if number % 5 == 0:
		game.chick.leap.flight_skill = 1.0
		game.chick.leap.jump_skill = 1.0
	if number % 3 == 0:
		game.chick.remember(Friend.JOINS_AFTER)
	if number % 4 == 0:
		game.chick.energy.value = 0.2


## Potopený leknín se vynoří hned, jak kuřátko vyhoupne zpátky, ne až za vteřinu a půl.
func test_sunk_pad_comes_up_with_the_chick() -> void:
	GameFixture.forget_everything()
	var bot := SceneBot.new(self, SceneBot.Plays.KEYS)
	bot.open(&"rainbow", DifficultyData.EASY, GameFixture.save_path())
	LakeMoves.start(bot, 1, 0)
	var home := Vector2(bot.game.map.pads[8].x, bot.game.map.pads[8].y)
	bot.main._show_map()
	bot.game._appear_at(home)
	bot.step()
	bot.game.chick.facing = Vector2.RIGHT
	_press_jump(bot, "shift")
	var pads := (bot.main._story as WebStory)._pads
	var wait := func(kind: StringName) -> void:
		for _i in 60:
			if bot.has_seen(kind):
				return
			bot.step(Vector2.RIGHT)
	wait.call(&"pad_sank")
	assert_bool(bot.has_seen(&"pad_sank")).is_true()
	wait.call(&"bounced_back")
	assert_float(pads._scales[9]).is_less(0.3)
	while bot.game.chick.leap.is_airborne():
		bot.step(Vector2.RIGHT)
	assert_vector(bot.at()).is_equal(home)
	assert_float(pads._scales[9]).is_greater(0.6)
	bot.close()
	await get_tree().process_frame
	GameFixture.forget_everything()


## Shift, mezerník i velké tlačítko na telefonu: přejde tam i zpátky a nikdy není ve vodě.
func test_both_jump_keys_and_the_big_button_cross_the_row() -> void:
	for how: String in ["shift", "space", "touch"]:
		GameFixture.forget_everything()
		var plays := SceneBot.Plays.TOUCH if how == "touch" else SceneBot.Plays.KEYS
		var bot := SceneBot.new(self, plays)
		bot.open(&"rainbow", DifficultyData.EASY, GameFixture.save_path())
		LakeMoves.start(bot, 3, 0)
		for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
			var is_across := func() -> bool:
				return bot.at().x > 19.3 if way.x > 0.0 else bot.at().x < 9.8
			for i in 300:
				if is_across.call():
					break
				if i % 12 == 11:
					_press_jump(bot, how)
				bot.step(way)
			assert_bool(is_across.call()).override_failure_message("%s %s" % [how, way]).is_true()
		assert_int(bot.seen.get(&"jumped", 0)).is_greater(6)
		assert_str(bot.trouble).is_empty()
		assert_bool(bot.has_seen(&"splashed")).is_false()
		bot.close()
		await get_tree().process_frame
	GameFixture.forget_everything()


func _press_jump(bot: SceneBot, how: String) -> void:
	if how == "shift":
		bot._key(KEY_SHIFT, true)
		bot._key(KEY_SHIFT, false)
	else:
		bot._press_main()
