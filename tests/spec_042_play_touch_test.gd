extends MainButtonPlaySuite
## Celá hra ve skutečné scéně jen prstem na obrazovce 20 : 9 (docs/specs/042-main-button.md)
## s devíti věcmi najednou (docs/specs/043-things-in-hand.md).
## Mezerníkem a šipkami ji projde spec_042_play_test.gd, vlastní soubor je kvůli délce,
## viz verify.sh.


func test_whole_game_with_fingers_only_on_a_wide_phone() -> void:
	get_tree().root.size = WIDE
	await _play(SceneBot.Plays.TOUCH, &"rainbow", DifficultyData.EASY, KEEPSAKES)
	assert_int(_bot.most_things).is_equal(9)
