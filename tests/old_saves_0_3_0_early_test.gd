extends OldSavesSuite
## Uložené hry z verze 0.3.0 z levelů 1 a 2 se načtou, nic se v nich neztratí, dají se dohrát
## a z pírek v nich zbude jedno. Vyrobila je sama hra 0.3.0, viz tools/old_saves/0.3.0/make.gd.
## Travnatý domeček má old_saves_0_3_0_house_test.gd, pozdější hry old_saves_0_3_0_late_test.gd.


func before() -> void:
	_version = "0.3.0"


## Má jen pírko z louky a už s ním mávlo, v bříšku duhovou žížalku a noc probdělo.
func test_only_the_meadow_feather() -> void:
	_load("1_meadow_feather", &"red", DifficultyData.HARD)
	_check(&"meadow", 2, [], 4)
	assert_str(_bot.game.chick.nickname).is_equal("Žofka")
	assert_bool(_bot.game.chick.energy.is_rainbow).is_true()
	assert_int(_bot.game.chick.leap.feathers).is_equal(1)
	_save_again()
	_finish()
	_visit_the_feather(true)


## Našlo obě pírka a všechno natrénovalo. Začíná v travnatém domečku, klíč už má.
func test_both_feathers() -> void:
	_load("3_both_feathers", &"red", DifficultyData.EASY)
	_check(&"web_meadow", 2, [&"sickle", &"key"], 3)
	_check_trained()
	assert_int(_bot.game.chick.leap.feathers).is_equal(1)
	_save_again()
	_finish()
	_visit_the_feather(true)
