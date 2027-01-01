extends OldSavesSuite
## Uložené hry z verze 0.2.0 z levelů 1 a 2 se načtou, nic se v nich neztratí a dají se dohrát.
## Vyrobila je sama hra 0.2.0 v nepříjemných chvílích, viz tools/old_saves/0.2.0/make.gd.
## Pozdější má old_saves_0_2_0_late_test.gd.


func before() -> void:
	_version = "0.2.0"


## Vylíhlo se a hráč s ním ještě nevykročil.
func test_first_morning() -> void:
	_load("1_first_morning", &"red", DifficultyData.EASY)
	_check(&"meadow", 1, [], 1)
	_save_again()
	assert_array(_bot.game.chick.deeds).not_contains([Progress.NOT_WALKED])
	_finish()
	assert_bool(_bot.has_seen(&"sickle_found")).is_true()


## Natrénovaný skok i let, vyjedené záhony, dřívko v zobáčku a snědená duhová žížalka.
func test_evening_on_the_meadow() -> void:
	_load("2_meadow_evening", &"red", DifficultyData.HARD)
	_check(&"meadow", 1, [], 2)
	_check_trained()
	assert_bool(_bot.game.chick.energy.is_rainbow).is_true()
	assert_str(_bot.game.chick.carrying).is_equal(&"stick")
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"stick_given")).is_true()
	assert_bool(_bot.has_seen(&"stone_rolled")).is_false()


## Uprostřed žabí písničky a skoro bez energie, začíná v hnízdě.
func test_tired_in_level_2() -> void:
	_load("3_web_tired", &"rainbow", DifficultyData.EASY)
	_check(&"web_meadow", 2, [&"sickle", &"key"], 4)
	_check_trained()
	assert_float(_bot.game.chick.energy.value).is_less(0.05)
	assert_int(_bot.game.level.song.verses).is_equal(1)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"mouse_freed")).is_false()
