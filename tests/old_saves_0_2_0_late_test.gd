extends OldSavesSuite
## Uložené hry z verze 0.2.0 z levelů 3 a 4 a dohraná hra se načtou, nic se v nich neztratí a dají
## se dohrát. Vyrobila je sama hra 0.2.0 v nepříjemných chvílích, viz tools/old_saves/0.2.0/make.gd.
## Dřívější má old_saves_0_2_0_early_test.gd.


func before() -> void:
	_version = "0.2.0"


## Píšťalku dostalo, zrovna když únavou usínalo. Nemá energii a zbývá mu jediné srdíčko.
func test_asleep_by_the_wolf() -> void:
	_load("4_wolf_asleep", &"red", DifficultyData.HARD)
	_check(&"wolf_forest", 1, [&"whistle"], 7)
	assert_float(_bot.game.chick.energy.value).is_equal(0.0)
	assert_int(_bot.game.chick.hearts.value).is_equal(1)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"trap_opened")).is_false()


## Večer ho medvěd připravil o všechna srdíčka, unavené začíná znovu u vchodu.
func test_after_a_defeat_by_the_bear() -> void:
	_load("5_bear_defeat", &"rainbow", DifficultyData.HARD)
	_check(&"bear_forest", 2, [&"whistle"], 7)
	_check_trained()
	assert_str(_bot.game.chick.nickname).is_equal("Bublinka")
	assert_int(_bot.game.nights_outside).is_equal(1)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"family_met")).is_true()


## Dohraná hra zůstane dohraná: závěr se neopakuje, všude se dá chodit a doma se spí.
func test_finished() -> void:
	_load("6_finished", &"red", DifficultyData.EASY)
	_check(&"meadow", 2, [&"whistle", &"feather_green"], 15)
	_check_trained()
	assert_object(_bot.game.finale).is_null()
	assert_bool(_bot.game.meadow.mother.is_home()).is_true()
	_save_again()
	_finish()
	GameFixture.stand_by_nest(_bot.game)
	assert_str(_bot.offered()).is_equal(&"sleep")
	_bot.press(&"act")
	_bot.wait(Night.SLEEP_SECONDS + 0.5)
	assert_bool(_bot.game.is_sleeping()).is_false()
	for kind: StringName in [&"photo_flashed", &"family_met", Letter.FOUND, Letter.ENDED]:
		assert_bool(_bot.has_seen(kind)).override_failure_message(kind).is_false()
