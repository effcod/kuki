extends GdUnitTestSuite
## Celý příběh bez jediného spánku, docs/specs/061-night-without-sleep.md: nikde se nečeká na
## ráno po spánku, stačí, že se rozední.

const LONGEST := 1500.0
## Kratší den, ať příběh projde víc nocí a každá mapa zažije svítání. Nejkratší je zastávka ve
## vlčím lese, asi 43 vteřin, den proto musí být ještě kratší.
const SHORT_DAY := 40.0

var _bot: StoryBot


func after() -> void:
	GameFixture.forget_save()


func test_red_chick_finishes_the_hard_game_without_sleep() -> void:
	_finish(&"red", DifficultyData.HARD)


func test_rainbow_chick_finishes_the_easy_game_without_sleep() -> void:
	_finish(&"rainbow", DifficultyData.EASY)


func _finish(chick: StringName, difficulty: StringName) -> void:
	GameFixture.forget_save()
	_bot = StoryBot.new()
	_bot.limit = LONGEST
	_bot.never_sleeps = true
	_bot.on_open = func() -> void: _bot.game.clock.day_seconds = SHORT_DAY
	var dawns: Dictionary[StringName, int] = {}
	var days: Array[int] = [1]
	_bot.after_tick = func() -> void:
		if _bot.game.clock.day > days[0]:
			days[0] = _bot.game.clock.day
			dawns[_bot.where()] = dawns.get(_bot.where(), 0) + 1
	_bot.open(chick, difficulty, GameFixture.save_path())
	_bot.play(func() -> bool: return _bot.game.chick.deeds.has(Letter.ENDED))
	assert_str(_bot.trouble).is_empty()
	assert_dict(_bot.nights).is_empty()
	assert_array(dawns.keys()).contains(StoryBot.MAPS)
