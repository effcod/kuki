extends OldSavesSuite
## Uložené hry z verze 0.3.1 z rozdělané vody, kamene s dřívkem a pavučiny. Od 0.3.2 je toho
## potřeba míň, rozdělané se ale nesmí zaseknout ani samo přeskočit to, co v příběhu následuje.
## Vyrobila je sama hra 0.3.1, viz tools/old_saves/0.3.1/make.gd. Další má
## old_saves_0_3_1_middle_test.gd a old_saves_0_3_1_late_test.gd.


func before() -> void:
	_version = "0.3.1"


## Veverka má dvě vody ze tří, kuřátko noc probdělo a pod kamenem našlo duhovou žížalku.
func test_two_waters() -> void:
	_load("1_two_waters", &"red", DifficultyData.HARD)
	assert_int(int(_saved_number("water_cups"))).is_equal(2)
	_check(&"meadow", 2, [], 2)
	assert_str(_bot.game.chick.nickname).is_equal("Žofka")
	assert_bool(_bot.game.chick.energy.is_rainbow).is_true()
	_save_again()
	_finish()
	# Dvě vody z dřívějška na první úkol stačí.
	assert_bool(_bot.has_seen(&"thirst_gone")).is_false()
	assert_bool(_bot.has_seen(&"stone_rolled")).is_true()


## Kámen s dřívkem má pět strčení z osmi. Neodvalí se sám a dřívko pod ním zůstane.
func test_stone_pushed_five_times() -> void:
	_load("2_stone_pushed", &"rainbow", DifficultyData.EASY)
	assert_int(int(_saved_number("stone_tries"))).is_equal(5)
	_check(&"meadow", 1, [], 2)
	assert_bool(_bot.game.meadow.stone_quest.solved).is_false()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"thirst_gone")).is_false()
	assert_bool(_bot.has_seen(&"stone_rolled")).is_true()
	assert_bool(_bot.has_seen(&"stick_given")).is_true()


## Do pavučiny řízlo dvakrát ze tří. Myška v ní pořád visí a musí ji vysvobodit kuřátko.
func test_web_cut_twice() -> void:
	_load("3_web_cut", &"red", DifficultyData.EASY)
	assert_int(int(_saved_number("web_cuts"))).is_equal(2)
	_check(&"web_meadow", 1, [&"sickle"], 2)
	assert_bool((_bot.game.level as WebLevel).is_mouse_free()).is_false()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"mouse_freed")).is_true()
	assert_bool(_bot.has_seen(&"key_given")).is_true()
