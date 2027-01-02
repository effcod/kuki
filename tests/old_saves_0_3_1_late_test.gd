extends OldSavesSuite
## Uložené hry z verze 0.3.1 z levelu 4 a dohraná hra se načtou, nic se v nich neztratí a dají se
## dohrát. Vyrobila je sama hra 0.3.1, viz tools/old_saves/0.3.1/make.gd. Dřívější má
## old_saves_0_3_1_early_test.gd a old_saves_0_3_1_middle_test.gd.


func before() -> void:
	_version = "0.3.1"


## Dvě noci spalo venku, potom ho medvěd připravil o všechna srdíčka.
func test_after_a_defeat_by_the_bear() -> void:
	_load("7_bear_defeat", &"red", DifficultyData.HARD)
	_check(&"bear_forest", 3, [&"whistle"], 8)
	_check_trained()
	assert_int(_bot.game.nights_outside).is_equal(2)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"family_met")).is_true()
	_visit_the_feather(true)


## Medvěda vyhnaly včely, máma je ještě za kládou. Přivítání proběhne celé a přidá srdíčko.
func test_right_before_the_mother() -> void:
	_load("8_before_mother", &"rainbow", DifficultyData.HARD)
	_check(&"bear_forest", 1, [&"whistle", &"feather"], 12)
	var level := _bot.game.level as BearLevel
	assert_bool(level.bear.is_gone()).is_true()
	assert_bool(level.trunk.is_there()).is_true()
	assert_int(_bot.game.chick.hearts.most).is_equal(3)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"bear_left")).is_false()
	assert_bool(_bot.has_seen(&"family_met")).is_true()
	assert_int(_bot.game.chick.hearts.most).is_equal(Hearts.MOST)
	assert_array(_bot.game.chick.things).not_contains([Reunion.FEATHER])


## Dohraná hra bez pírka zůstane dohraná a pro pírko se kuřátko může vrátit.
func test_finished_without_a_feather() -> void:
	_load("9_finished", &"rainbow", DifficultyData.EASY)
	_check(&"meadow", 2, [&"whistle", &"feather_green"], 15)
	assert_object(_bot.game.finale).is_null()
	assert_bool(_bot.game.meadow.mother.is_home()).is_true()
	assert_int(_bot.game.chick.leap.feathers).is_equal(0)
	_save_again()
	_finish()
	for kind: StringName in [&"photo_flashed", &"family_met", Letter.FOUND, Letter.ENDED]:
		assert_bool(_bot.has_seen(kind)).override_failure_message(kind).is_false()
	_visit_the_feather(false)
