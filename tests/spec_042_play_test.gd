extends MainButtonPlaySuite
## Celá hra ve skutečné scéně jen mezerníkem a šipkami (docs/specs/042-main-button.md).
## Každou věc si přitom vezme do křídla (docs/specs/043-things-in-hand.md).
## Prstem ji projde spec_042_play_touch_test.gd.


func test_whole_game_with_space_and_arrows_only() -> void:
	await _play(SceneBot.Plays.KEYS, &"red", DifficultyData.HARD)
	assert_int(_bot.most_things).is_equal(3)
