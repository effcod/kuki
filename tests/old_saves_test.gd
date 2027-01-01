extends OldSavesSuite
## Uložené hry z verze 0.1.2 se načtou, nic se v nich neztratí a dají se dohrát
## (docs/specs/040-safety-net.md). Vyrobila je sama hra 0.1.2, viz tools/make_old_saves.sh.


func before() -> void:
	_version = "0.1.2"


func test_start() -> void:
	_load("1_start", &"red", DifficultyData.HARD)
	_check(&"meadow", 1, [], 0)
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"sickle_found")).is_true()


func test_middle_of_level_2() -> void:
	_load("2_level_2", &"rainbow", DifficultyData.EASY)
	_check(&"web_meadow", 2, [&"sickle", &"key"], 2)
	assert_str(_bot.game.chick.nickname).is_equal("Bublinka")
	assert_int(_bot.game.level.song.verses).is_equal(1)
	# Spí se v hnízdě, tak se tam i začíná.
	assert_vector(_bot.at()).is_equal(Vector2(-11.8, 9.1))
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"mouse_freed")).is_false()


func test_after_the_trap() -> void:
	_load("3_after_trap", &"red", DifficultyData.EASY)
	# Píšťalku mu vlk dát nestihl, po načtení ji má.
	_check(&"wolf_forest", 2, [&"whistle"], 7)
	assert_bool(_bot.game.friend.is_out()).is_true()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"rod_made")).is_false()


func test_before_the_finale() -> void:
	_load("4_before_finale", &"rainbow", DifficultyData.HARD)
	_check(&"bear_forest", 2, [&"whistle", &"feather"], 10)
	assert_bool((_bot.game.level as BearLevel).bear.is_gone()).is_true()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"family_met")).is_true()


func test_right_before_the_finale() -> void:
	_load("5_finale", &"rainbow", DifficultyData.EASY)
	assert_object(_bot.game.finale).is_not_null()
	assert_array(_bot.game.chick.things).is_equal([&"whistle"])
	assert_int(_bot.game.chick.hearts.value).is_equal(4)
	_finish()
	assert_bool(_bot.has_seen(&"photo_flashed")).is_true()


func test_after_the_finale() -> void:
	_load("6_after_finale", &"red", DifficultyData.HARD)
	_check(&"meadow", 3, [&"whistle"], 12)
	assert_str(_bot.game.chick.nickname).is_equal("Žofka")
	assert_bool(_bot.game.meadow.mother.is_home()).is_true()
	_save_again()
	_finish()
	assert_bool(_bot.has_seen(&"photo_flashed")).is_false()
