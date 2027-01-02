extends OldSavesSuite
## Uložené hry z verze 0.3.1 z travnatého domečku a od vlka se načtou, nic se v nich neztratí a dají
## se dohrát. Vyrobila je sama hra 0.3.1, viz tools/old_saves/0.3.1/make.gd. Dřívější má
## old_saves_0_3_1_early_test.gd, pozdější old_saves_0_3_1_late_test.gd.


func before() -> void:
	_version = "0.3.1"


## V travnatém domečku usnulo dřív, než mu myška dala klíč.
func test_asleep_before_the_key() -> void:
	_load("4_grass_house", &"rainbow", DifficultyData.EASY)
	_check(&"web_meadow", 2, [&"sickle"], 1)
	assert_str(_bot.game.chick.nickname).is_equal("Bublinka")
	assert_vector(_bot.at()).is_equal(_bot.place(WebLevel.BED))
	assert_bool((_bot.game.level as WebLevel).key_given).is_false()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"mouse_freed")).is_false()
	assert_bool(_bot.has_seen(&"key_given")).is_true()
	_visit_the_feather(false)


## Našlo bílé pírko, mávlo a všechno natrénovalo. Začíná v travnatém domečku.
func test_white_feather() -> void:
	_load("5_white_feather", &"red", DifficultyData.EASY)
	_check(&"web_meadow", 2, [&"sickle", &"key"], 4)
	_check_trained()
	assert_int(_bot.game.chick.leap.feathers).is_equal(1)
	_save_again()
	_finish()
	_visit_the_feather(true)


## U vlka v pasti s prutem, bez energie a s jediným srdíčkem. V důlku po kameni čeká žížalka.
func test_tired_by_the_trapped_wolf() -> void:
	_load("6_wolf_trapped", &"rainbow", DifficultyData.HARD)
	_check(&"wolf_forest", 1, [&"key", &"rod"], 6)
	assert_float(_bot.game.chick.energy.value).is_equal(0.0)
	assert_int(_bot.game.chick.hearts.value).is_equal(1)
	var rocks := _bot.game.level.rocks
	assert_bool(range(rocks.rocks.size()).any(rocks.is_worm_out)).is_true()
	_save_again()
	_finish()
	_visit_the_feather(true)
