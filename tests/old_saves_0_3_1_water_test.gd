extends OldSavesSuite
## V uložených hrách z verze 0.3.1 dostane veverka po pár dnech znovu žízeň a kuřátko jí vodu
## donese (docs/specs/075-squirrel-water.md). Vyrobila je sama hra 0.3.1, viz
## tools/old_saves/0.3.1/make.gd.


func before() -> void:
	_version = "0.3.1"


## Z první žízně zbyly dvě vody ze tří. O další si veverka řekne, až má kuřátko srp.
func test_asks_again_after_the_story() -> void:
	_load("1_two_waters", &"red", DifficultyData.HARD)
	assert_bool(_is_asking()).is_false()
	_finish()
	_sleep_until_she_asks()
	_give_her_water(1)
	_sleep_until_she_asks()
	_give_her_water(2)


## V dohrané hře má korýtko plné, hned po načtení nic nechce.
func test_asks_again_in_a_finished_game() -> void:
	_load("9_finished", &"rainbow", DifficultyData.EASY)
	assert_bool(_is_asking()).is_false()
	_sleep_until_she_asks()
	assert_int(_bot.game.clock.day).is_between(
		2 + Tuning.THIRSTY_AFTER_DAYS.x, 2 + Tuning.THIRSTY_AFTER_DAYS.y
	)
	# Že má žízeň, se uložilo ráno po spánku.
	_bot.restart()
	assert_bool(_is_asking()).is_true()
	_give_her_water(1)


func _is_asking() -> bool:
	return _bot.game.meadow.squirrel.wish == &"thirsty"


func _sleep_until_she_asks() -> void:
	for _i in Tuning.THIRSTY_AFTER_DAYS.y + 1:
		if _is_asking():
			break
		_bot._sleep_at_home()
		_bot.wait_for(_bot.is_free, 20.0)
		_bot._leave_home()
	assert_bool(_is_asking()).override_failure_message("O vodu si neřekla.").is_true()


func _give_her_water(time: int) -> void:
	for _i in WaterQuest.NEEDED * 10:
		if _bot.game.meadow.water.is_full():
			break
		_bot.bring_water()
	_bot.wait(SquirrelErrands.TOSS_AFTER + 1.0)
	assert_str(_bot.trouble).is_empty()
	assert_bool(_is_asking()).is_false()
	assert_int(_bot.seen.get(&"acorn_tossed", 0)).is_greater_equal(time)
