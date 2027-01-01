extends OldSavesSuite
## Uložené hry z verze 0.3.0 z levelů 3 a 4 a dohraná hra se načtou, nic se v nich neztratí, dají se
## dohrát a z pírek v nich zbude jedno. Vyrobila je sama hra 0.3.0, viz
## tools/old_saves/0.3.0/make.gd. Dřívější má old_saves_0_3_0_early_test.gd.


func before() -> void:
	_version = "0.3.0"


## U vlka v pasti s prutem, bez energie a s jediným srdíčkem. Pírko má z louky a ještě nemávlo.
func test_tired_by_the_trapped_wolf() -> void:
	_load("4_wolf_trapped", &"rainbow", DifficultyData.HARD)
	_check(&"wolf_forest", 1, [&"key", &"rod"], 6)
	assert_float(_bot.game.chick.energy.value).is_equal(0.0)
	assert_int(_bot.game.chick.hearts.value).is_equal(1)
	assert_int(_bot.game.chick.leap.feathers).is_equal(1)
	_save_again()
	_finish()
	_visit_the_feather(true)


## Dvě noci spalo venku, potom ho medvěd připravil o všechna srdíčka. Našlo obě pírka.
func test_after_a_defeat_by_the_bear() -> void:
	_load("5_bear_defeat", &"red", DifficultyData.HARD)
	_check(&"bear_forest", 3, [&"whistle"], 9)
	_check_trained()
	assert_int(_bot.game.nights_outside).is_equal(2)
	assert_int(_bot.game.chick.leap.feathers).is_equal(1)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"family_met")).is_true()
	_visit_the_feather(true)


## Dohraná hra bez pírka zůstane dohraná a pro pírko se kuřátko může vrátit.
func test_finished_without_a_feather() -> void:
	_load("6_finished", &"rainbow", DifficultyData.EASY)
	_check(&"meadow", 2, [&"whistle", &"feather_green"], 15)
	assert_object(_bot.game.finale).is_null()
	assert_bool(_bot.game.meadow.mother.is_home()).is_true()
	assert_int(_bot.game.chick.leap.feathers).is_equal(0)
	_save_again()
	_finish()
	for kind: StringName in [&"photo_flashed", &"family_met", Letter.FOUND, Letter.ENDED]:
		assert_bool(_bot.has_seen(kind)).override_failure_message(kind).is_false()
	_visit_the_feather(false)
